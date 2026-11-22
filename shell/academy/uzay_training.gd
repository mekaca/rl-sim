extends Control
## Uzay Üssü'nün eğitim ekranı (iki kip):
## - "train": pekiştirmeli öğrenme turları gerçek zamanlı (1× = gerçek zaman: saniyede 10 denetim
##   adımı, bir adım 0,1 sn; 2×, 4×, 8×) ya da Hızlı ileri (arka planda; ekran donmaz: izlenen roket en
##   yeni deneme inişini kayıttan tekrar iner, kalabalık gizlenir; bir iniş yaklaşık 7 saniyede
##   görünsün diye tekrar gerektiğinde hızlandırılır). Bir tur her roket için 128 adımdır (12,8 sn);
##   turun sonunda beyin güncellenir ve gürültüsüz deneme inişleri yapılır (sayısı turun kaydında,
##   `practice_flights`). Güncelleme arka planda
##   yapılır (Hızlı ileri'nin iş parçacığıyla); görüntü bu sırada önceden hesaplanmış adımlardan akmaya
##   devam eder. Biten denemeler çekirdeğin bitiş kayıtlarından (`last_ends`): inen roket bir an yerinde
##   durur ve altında yeşil halka söner, kaza yerinde parlama ve enkaz; izlenen roketin denemesi bitince
##   kamera bir an orada kalır, sonra öndeki rokete geçer. Anlatıcı her turun deneme inişini, sürünün o
##   turdaki bitişlerini ve dikkat çeken davranışları (havada asılı bekleyen roketler, iniş alanında
##   zıplayanlar, yere hızla yaklaşanlar, yan yatanlar, ilk yumuşak iniş, azalan yakıt) anlatır: nedenini
##   değil, davranışı (teşhis oyuncunun). Ortalama ödül belirgin biçimde artıp deneme inişleri hedefe
##   yaklaşmıyorsa bir kez "ödül hackleniyor olabilir" der (kesif.gd). Bütçe bitince en iyi beyin deneme
##   inişlerini tekrar tekrar yapar.
## - "exam": en iyi beynin sınav inişi (gerçek zamanlı), sonra sonuç ekranı. "replay": aynı inişi
##   yeniden izlemek (sonuç ekranından).
## Her kipte: 3D görünüm (uzay_view.gd), roketin göstergeleri (yükseklik, dikey hız, yatay hız, iniş
## alanına uzaklık, eğim ve yalpa, ayaklar, yakıt, gaz, gezegen), beynin kararı (gaz ve iki yanal
## komut, canlı ağ) ve keşif gürültüsü σ.
##
## Geliştirme kısayolları: --speed-index=0..4, --cam=0..4 (takip, iniş alanı, yandan, iniş kamerası,
## genel), --gezegen=ay|mars (eğitimde iki gezegen birden seçiliyse görünen gezegen), --fps (kare
## hızını yazar), --kamera-turu=/klasör (ısınmadan sonra her kameradan bir ekran görüntüsü alıp kapanır;
## --tur-bekle=6). --tur-hizli ile turun sonunda Hızlı ileriye basıp kayıttan tekrarın da görüntüsünü
## alır; --sinav-goruntusu=/dosya.png verilmişse kapanmak yerine sınava geçer, sınav inişinin
## görüntüsünü alır (sonuç ekranı da --sonuc-goruntusu=/dosya.png ile kendi görüntüsünü alıp kapanır).

const UI := preload("res://academy/ui.gd")
const UzayView := preload("res://academy/uzay_view.gd")
const UzayCharts := preload("res://academy/uzay_charts.gd")
const Ayarlar := preload("res://academy/ayarlar.gd")
const Kesif := preload("res://academy/kesif.gd")

const SPEEDS := [[0.0, "Duraklat"], [1.0, "1×"], [2.0, "2×"], [4.0, "4×"], [8.0, "8×"]]
const STEPS_PER_S := 10.0
const DT := 0.1
## PPO: roket başına tur başına adım (çekirdekteki SPACE_ROLLOUT_STEPS)
const ROLLOUT := 128
const FF_ROUNDS := 30
const FRAME := 15
## Önceden hesaplanan görüntünün süresi (sn): turun sonundaki güncellemeyi örter
const BUFFER_S := 0.6
## Bir karede adım hesaplamaya ayrılan en çok süre (µs)
const BUDGET_US := 9000
## Hızlı ileride bir deneme inişinin tekrarı yaklaşık bu kadar gerçek saniye sürer (gerekirse hızlanır)
const REPLAY_TARGET_S := 7.0
## İzlenen roketin denemesi bitince kamera bu kadar (simülasyon) saniye orada kalır
const HOLD_S := 1.6
const MAX_TILT := 0.5

var app
var lab
var mode := "train"
var args: Dictionary = {}
var def: Dictionary = {}
var site: Dictionary = {}
var episode_s := 60.0
var pad_radius := 10.0
var speed := 1.0
var acc := 0.0
var _alpha := 0.0
## Önceden hesaplanmış adımlar: her biri [pozlar, durumlar, olaylar, izlenenin eylemi, ağın
## etkinlikleri, izlenenin göstergeleri (JSON), izlenen]
var queue: Array = []
var shown_prev := PackedFloat32Array()
var shown_cur := PackedFloat32Array()
var shown_states := PackedFloat32Array()
var shown_act := PackedFloat32Array()
var shown_acts := PackedFloat32Array()
var shown_json := ""
var shown_json_sel := -1
var head := PackedFloat32Array()
## Her roketin bu denemesinde gösterilen adım sayısı ve yere değiş sayısı (zıplama gözlemi için)
var ep_steps := PackedInt32Array()
var hops := PackedInt32Array()
var _air := PackedByteArray()
var step_in_round := 0
var updating := false
var user_ff := false
var _ff_pending := false
var solo_done := false
var _solo_alive := true
var _walk_steps := 0
var sel := 0
var follow_leader := true
var _sel_reset := false
## İzlenen roketin denemesi bitti: kamera bir an orada kalır (poz, bitiş kodu, kalan süre)
var _hold_t := 0.0
var _hold_pose := PackedFloat32Array()
var _hold_label := ""
## Hızlı ileri arka planda bitti, ama tekrar oynatılan iniş henüz bitmedi: sonuna kadar oynar
var _ff_done := false
var lines: Array = []
var _frame := 0
var practice := false
var _practice_wait := 0.0
var _walk_over := false
var _end_wait := 0.0
var _ghost_t := 0.0
var _ghost_path := PackedVector3Array()
var _ghost_planet := ""
var _best_score := -INF
var _fps_t := 0.0
var _reward_file := ""
var _observe_t := 0.0
var _remark_cool := {}
var _first_said := false
var _planet_said := false
## Ödül hackleme uyarısı söylendi mi (eğitim başına bir kez)
var _hack_said := false
var hack_note: Label
## Yıldız koşulu "en çok N turda" ise N ve o yıldızın sırası (1–3); yoksa 0 (üst çubukta bütçenin yanında)
var _round_goal := 0
var _round_goal_star := 0
var _setup: Dictionary = {}
var _cost: Dictionary = {}
var _layout: Dictionary = {}
var _fuel_cap := 600.0
## Eğitimde iki gezegen birden ("ikisi") mi; öyleyse oyuncunun görmek istediği gezegen (Hızlı ileride
## tekrar edilen iniş başka gezegendeyse görünüm bir süre ona geçer, sonra buna döner)
var _both := false
var _user_planet := "ay"
var _vz_s := 0.0
## Gerçekleşen hız (bilgisayar yetişemezse istenenden düşük)
var _eff_sim := 0.0
var _eff_real := 0.0
var _eff_speed := -1.0
## Çekirdeğin her roket için son bitişleri (`last_ends`: kod, biten deneme sayısı, x, y, z)
var ends_prev := PackedFloat32Array()
## Bu turda ve son gözlemden beri sürüde biten denemeler: ad → sayı ("landed", "on_pad", "crash",
## "lost", "timeout")
var _round_ends := {}
var _obs_ends := {}
var _obs_on_pad := 0
## Hızlı ileride en yeni deneme inişinin tekrarı (izlenen roketle)
var replay := PackedFloat32Array()
var replay_dt := 0.1
var replay_round := 0
var replay_eval: Dictionary = {}
var replay_path := PackedVector3Array()
var replay_t := 0.0
var replay_rate := 1.0
## Tekrarın başından beri geçen gerçek süre
var replay_wall := 0.0
var replay_hold := 0.0
var replay_over := false
var _pending := PackedFloat32Array()
var _pending_dt := 0.1
var _pending_round := 0
var _pending_eval: Dictionary = {}
var _pending_path := PackedVector3Array()

var view
var gauges
var brain
var chart
var chart_title: Label
var round_label: Label
var time_label: Label
var sel_label: Label
var sel_info: Label
var narrator: RichTextLabel
var banner: PanelContainer
var banner_title: Label
var banner_text: Label
var ff_btn: Button
var exam_btn: Button
var speed_buttons: Array = []
var cam_btn: Button
var planet_btn: Button
var reward_rows: VBoxContainer
var term_info: Array = []
var term_names: Array = []
var ff_panel: PanelContainer
var ff_label: Label
var ff_bar: ProgressBar
var ff_note: Label
var toast: PanelContainer
var toast_label: Label
var _toast_t := 0.0
var infl_label: Label
var sigma_label: Label
var gauge_note: Label


func open(a: Dictionary) -> void:
	args = a
	mode = a.get("mode", "train")
	lab = app.spaceport
	def = app.level_def(app.level_id)
	var lim: Dictionary = def["limits"]
	var sj = JSON.parse_string(lab.site_json(mode == "exam"))
	site = sj if sj is Dictionary else {}
	episode_s = float(site.get("episode_s", def.get("episode_s", 60.0)))
	pad_radius = float(site.get("pad_radius", 10.0))
	var su = JSON.parse_string(lab.setup_json())
	_setup = su if su is Dictionary else {}
	_reward_file = String(_setup.get("reward", ""))
	var co = JSON.parse_string(lab.cost_json(lab.setup_json()))
	_cost = co if co is Dictionary else {}
	_layout = UzayView.rocket_layout()
	_both = mode == "train" and String(site.get("planet", "")) == "ikisi"
	_find_round_goal()

	var root := UI.vbox(12)
	var m := UI.margin(root, 20, 14, 20, 16)
	add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# ---------------------------------------------------------------- üst çubuk
	var top := UI.hbox(14)
	top.add_child(UI.button("←  Garaj" if mode == "train" else "←  Geri", "Ghost", _back))
	var tt := UI.vbox(0)
	var sub := "Hedef: " + String(def["goals"]["texts"][0])
	if mode == "exam":
		sub = "Sınav inişi: en iyi beyin, gürültüsüz · %s (g = %s m/s²)" % [UzayCharts.planet_name(String(site.get("planet", "ay"))), UI.num(float(site.get("gravity", 1.62)), 2)]
	tt.add_child(UI.label(String(def["title"]) + ("  ·  Sınav" if mode == "exam" else ""), 22, UI.TEXT, true))
	tt.add_child(UI.label(sub, 13, UI.MUTED))
	top.add_child(tt)
	top.add_child(UI.spacer())
	if mode == "train":
		var gb := UI.vbox(0)
		round_label = UI.label("", 18, UI.TEXT, true)
		gb.add_child(round_label)
		time_label = UI.label("", 12, UI.MUTED)
		gb.add_child(time_label)
		top.add_child(gb)
	var sp := UI.hbox(4)
	for i in SPEEDS.size():
		var b := UI.button(SPEEDS[i][1], "Toggle")
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(52 if i > 0 else 92, 36)
		b.pressed.connect(_set_speed.bind(i))
		speed_buttons.append(b)
		sp.add_child(b)
	top.add_child(sp)
	if mode == "train":
		ff_btn = UI.button("Hızlı ileri: %d tur" % FF_ROUNDS, "", _fast_forward)
		ff_btn.tooltip_text = "Görüntüsüz eğitir; tur bütçesinden düşer."
		top.add_child(ff_btn)
		exam_btn = UI.button("Sınava geç  →", "Primary", _go_exam)
		exam_btn.custom_minimum_size.x = 170
		top.add_child(exam_btn)
	elif args.get("replay", false):
		top.add_child(UI.button("Sonuca dön  →", "Primary", _finish_exam))
	else:
		top.add_child(UI.button("Sonucu göster  →", "Primary", _finish_exam))
	root.add_child(top)

	# ---------------------------------------------------------------- gövde
	var body := UI.hbox(14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	var left := UI.vbox(12)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 2.15
	body.add_child(left)

	var view_panel := PanelContainer.new()
	view_panel.add_theme_stylebox_override("panel", UI.box(Color("0a1017"), UI.BORDER, 12, 1, 0))
	view_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(view_panel)
	var stack := Control.new()
	stack.clip_contents = true
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view_panel.add_child(stack)
	view = UzayView.new()
	stack.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Görünüm üstü bilgi
	var info := PanelContainer.new()
	info.add_theme_stylebox_override("panel", UI.box(Color(0.04, 0.07, 0.1, 0.82), Color(0, 0, 0, 0), 10, 0, 10))
	info.position = Vector2(14, 14)
	var iv := UI.vbox(2)
	sel_label = UI.label("", 14, UI.STAR, true)
	iv.add_child(sel_label)
	sel_info = UI.label("", 14, UI.TEXT2)
	iv.add_child(sel_info)
	info.add_child(iv)
	stack.add_child(info)
	var tools := UI.hbox(6)
	if mode == "train":
		tools.add_child(UI.button("◀", "", _prev_rocket))
		var fl := UI.button("Öndekini izle", "Toggle", _toggle_follow)
		fl.toggle_mode = true
		fl.button_pressed = true
		tools.add_child(fl)
		tools.add_child(UI.button("▶", "", _next_rocket))
	if _both:
		planet_btn = UI.button("Gezegen: Ay", "", _toggle_planet)
		planet_btn.tooltip_text = "Eğitim iki gezegende birden: görünümde hangisi"
		tools.add_child(planet_btn)
	cam_btn = UI.button("Kamera: takip", "", _cycle_cam)
	tools.add_child(cam_btn)
	var gh := UI.button("Hayalet", "Toggle", _toggle_ghost)
	gh.toggle_mode = true
	gh.button_pressed = true
	gh.tooltip_text = "Son deneme inişinin yolu" if mode == "train" else "İnişin yolu"
	tools.add_child(gh)
	stack.add_child(tools)
	UI.pin(tools, "top_right")

	# Tur sonu bildirimi (sol alt)
	toast = PanelContainer.new()
	toast.add_theme_stylebox_override("panel", UI.box(Color(0.04, 0.07, 0.1, 0.86), UI.BORDER2, 10, 1, 10))
	toast_label = UI.label("", 14, UI.TEXT2)
	toast.add_child(toast_label)
	toast.visible = false
	stack.add_child(toast)
	toast.anchor_top = 1.0
	toast.anchor_bottom = 1.0
	toast.offset_left = 14
	toast.offset_top = -56
	toast.offset_bottom = -14
	toast.grow_vertical = Control.GROW_DIRECTION_BEGIN

	# Bütçe sonu / iniş sonu bandı
	banner = PanelContainer.new()
	banner.add_theme_stylebox_override("panel", UI.box(Color(0.06, 0.09, 0.13, 0.93), UI.ORANGE, 12, 2, 18))
	banner.custom_minimum_size = Vector2(620, 0)
	var bv := UI.vbox(4)
	banner_title = UI.label("", 20, UI.ORANGE_L, true)
	bv.add_child(banner_title)
	banner_text = UI.para("", 15, UI.TEXT)
	bv.add_child(banner_text)
	banner.add_child(bv)
	banner.visible = false
	stack.add_child(banner)
	UI.pin(banner, "center_bottom", 0, 18)

	# Hızlı ileri paneli (sol altta: tekrar oynatılan roketi kapatmasın)
	ff_panel = PanelContainer.new()
	ff_panel.add_theme_stylebox_override("panel", UI.box(Color(0.04, 0.07, 0.1, 0.9), UI.BORDER2, 12, 1, 18))
	ff_panel.custom_minimum_size = Vector2(360, 0)
	var fv := UI.vbox(10)
	ff_label = UI.label("", 18, UI.TEXT, true)
	fv.add_child(ff_label)
	ff_bar = ProgressBar.new()
	ff_bar.show_percentage = false
	ff_bar.custom_minimum_size.y = 8
	ff_bar.add_theme_stylebox_override("background", UI.box(Color("243142"), Color(0, 0, 0, 0), 4, 0, 0))
	ff_bar.add_theme_stylebox_override("fill", UI.box(UI.ORANGE, Color(0, 0, 0, 0), 4, 0, 0))
	fv.add_child(ff_bar)
	ff_note = UI.para("", 13, UI.MUTED)
	fv.add_child(ff_note)
	ff_panel.add_child(fv)
	ff_panel.visible = false
	stack.add_child(ff_panel)
	ff_panel.anchor_top = 1.0
	ff_panel.anchor_bottom = 1.0
	ff_panel.offset_left = 14
	ff_panel.offset_right = 374
	ff_panel.offset_top = -14
	ff_panel.offset_bottom = -14
	ff_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN

	# Alt: anlatıcı ve deneme inişleri
	if mode == "train":
		var under := UI.hbox(12)
		under.custom_minimum_size.y = 150
		var nc: Array = UI.card("ANLATICI", "", 6)
		nc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		narrator = UI.rich("", 15)
		narrator.fit_content = false
		# En yeni satırlar sığdığı kadar bütün gösterilir (üstte yarım satır kalmaz; _snap_narrator)
		narrator.scroll_active = true
		narrator.scroll_following = false
		narrator.resized.connect(_snap_narrator)
		narrator.size_flags_vertical = Control.SIZE_EXPAND_FILL
		nc[1].add_child(narrator)
		under.add_child(nc[0])
		var gc: Array = UI.card("DENEME İNİŞLERİ · HER TURDA KAÇI İNDİ", "", 4)
		gc[0].custom_minimum_size.x = 430
		chart_title = gc[1].get_child(0)
		chart = UzayCharts.RoundChart.new()
		chart.budget = int(lim["rounds"])
		chart.goals = def.get("goals", {})
		chart.setup = _setup
		chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
		gc[1].add_child(chart)
		var lg := UI.hbox(12)
		lg.add_child(UI.label("■ iniş alanına", 12, UI.GREEN))
		lg.add_child(UI.label("■ alanın dışına", 12, UI.CONE))
		lg.add_child(UI.label("● yıldızlı", 12, UI.STAR))
		lg.add_child(UI.label("— ortalama ödül", 12, UI.TEXT2))
		gc[1].add_child(lg)
		under.add_child(gc[0])
		left.add_child(under)

	# ---------------------------------------------------------------- sağ sütun
	var right := UI.vbox(12)
	right.custom_minimum_size.x = 440
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var ec: Array = UI.card("ROKETİN GÖSTERGELERİ", "", 6)
	gauges = UzayCharts.Instruments.new()
	gauges.custom_minimum_size = Vector2(380, 214)
	ec[1].add_child(gauges)
	gauge_note = UI.label("", 12, UI.DIM)
	gauge_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ec[1].add_child(gauge_note)
	right.add_child(ec[0])

	var bc: Array = UI.card("BEYNİN KARARI · GAZ VE YANAL KOMUTLAR", "", 6)
	brain = UzayCharts.RocketBrain.new()
	brain.control = String(_cost.get("control", "bilgisayar"))
	brain.custom_minimum_size = Vector2(380, 190)
	bc[1].add_child(brain)
	infl_label = UI.para("", 13, UI.TEXT2)
	bc[1].add_child(infl_label)
	sigma_label = UI.label("", 12, UI.MUTED)
	sigma_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bc[1].add_child(sigma_label)
	right.add_child(bc[0])

	if mode == "train":
		var rc: Array = UI.card("ÖDÜL · BU DENEME", "", 4)
		rc[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
		# Ödül hackleme uyarısı burada kalıcı (anlatıcıda bir kez söylenir)
		hack_note = Kesif.hack_note()
		rc[1].add_child(hack_note)
		# Terimler kaydırılabilir: sağ sütun pencereden uzayıp alttaki anlatıcıyı taşırmasın
		var rsc := ScrollContainer.new()
		rsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		rsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rsc.custom_minimum_size.y = 60
		rc[1].add_child(rsc)
		reward_rows = UI.vbox(4)
		reward_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rsc.add_child(reward_rows)
		right.add_child(rc[0])
	else:
		var xc: Array = UI.card("SINAVDA", "", 4)
		xc[1].add_child(UI.para("Sınava, eğitim boyunca deneme inişlerinde ödülünden en çok puanı toplayan beyin girer, keşif gürültüsü olmadan. Hakem yalnızca inip inmediğini, nereye ve ne hızla değdiğini ölçer; ödül yok, öğrenme yok.", 14))
		xc[1].add_child(UI.para("Sınavın gezegeni: %s · yerçekimi %s m/s²." % [UzayCharts.planet_name(String(site.get("planet", "ay"))), UI.num(float(site.get("gravity", 1.62)), 2)], 14, UI.SKY_L))
		right.add_child(xc[0])

	view.build(def, site)
	if _both and String(app.opts.get("gezegen", "")) == "mars":
		_show_planet("mars")
	_set_speed(clampi(int(app.opts.get("speed-index", "1")), 0, SPEEDS.size() - 1))
	view.set_camera(clampi(int(app.opts.get("cam", "0")), 0, UzayView.CAM_NAMES.size() - 1))
	cam_btn.text = "Kamera: " + view.camera_name()
	match mode:
		"train":
			_after_rounds(0)
			if int(args.get("warmup", 0)) > 0 and lab.fast_forward(int(args["warmup"])):
				user_ff = true
				ff_panel.visible = true
				view.drift = true
			elif lab.training_finished():
				_start_practice()
			else:
				_reset_display()
		_:
			lab.exam_begin(0)
			_reset_display()
	ff_panel_text(false)
	_refresh_top()
	if app.opts.has("kamera-turu") and mode == "train":
		_camera_tour(String(app.opts["kamera-turu"]))
	elif app.opts.has("sinav-goruntusu") and mode == "exam" and not args.get("replay", false):
		_exam_shot(String(app.opts["sinav-goruntusu"]))


# ------------------------------------------------------------------ düğmeler

## Başka ekrana geçerken: bu ekran kare sonunda silinene dek bir kez daha işlenmesin (yoksa turun
## sonundaki güncellemeyi arka planda yeniden başlatabilir)
func _leave() -> void:
	set_process(false)
	_stop_background()


func _back() -> void:
	_leave()
	lab.solo_end()
	if mode == "exam" and args.get("replay", false):
		app.go("result", {"report": args.get("report", {}), "path": args.get("path", PackedVector3Array()), "replay": true})
	else:
		app.go("garage")


func _stop_background() -> void:
	lab.ff_cancel()
	while lab.ff_running():
		lab.ff_poll()
		OS.delay_msec(5)


func _set_speed(i: int) -> void:
	speed = SPEEDS[i][0]
	_eff_sim = 0.0
	_eff_real = 0.0
	_eff_speed = -1.0
	for k in speed_buttons.size():
		(speed_buttons[k] as Button).button_pressed = k == i


func _cycle_cam() -> void:
	view.cycle_camera()
	cam_btn.text = "Kamera: " + view.camera_name()


func _toggle_ghost() -> void:
	view.set_show_ghost(not view.show_ghost)


func _toggle_follow() -> void:
	follow_leader = not follow_leader


func _rocket_count() -> int:
	return shown_cur.size() / FRAME


func _prev_rocket() -> void:
	follow_leader = false
	var n := _rocket_count()
	if n > 0:
		sel = (sel - 1 + n) % n
		_hold_t = 0.0
		_follow_planet()


func _next_rocket() -> void:
	follow_leader = false
	var n := _rocket_count()
	if n > 0:
		sel = (sel + 1) % n
		_hold_t = 0.0
		_follow_planet()


## İki gezegenli eğitimde görünen gezegeni değiştirir
func _toggle_planet() -> void:
	_show_planet("mars" if view.planet == "ay" else "ay")
	_sel_reset = true


func _show_planet(id: String) -> void:
	_user_planet = id
	view.set_planet(id)
	if planet_btn != null:
		planet_btn.text = "Gezegen: " + UzayCharts.planet_name(view.planet)
	_refresh_ghost()


## Elle seçilen roket öteki gezegendeyse görünüm onun gezegenine geçer
func _follow_planet() -> void:
	if not _both or shown_states.size() < (sel + 1) * 6:
		return
	var p := "mars" if shown_states[sel * 6 + 4] > 0.5 else "ay"
	if p != view.planet:
		_show_planet(p)


func _fast_forward() -> void:
	if user_ff or practice or lab.training_finished():
		return
	if updating:
		# Tur sonundaki güncelleme bitince başlar
		_ff_pending = true
		return
	banner.visible = false
	if lab.fast_forward(FF_ROUNDS):
		user_ff = true
		ff_panel.visible = true
		view.drift = true
		_refresh_top()


func _go_exam() -> void:
	_stop_background()
	if lab.generation() < 1:
		return
	_leave()
	lab.solo_end()
	app.go("training", {"mode": "exam"})


## Sınavın sonucu: iniş sürüyorsa görüntüsüz bitirilir; tekrar izlemede sonuca geri dönülür
func _finish_exam() -> void:
	if args.get("replay", false):
		_leave()
		lab.solo_end()
		app.go("result", {"report": args.get("report", {}), "path": args.get("path", PackedVector3Array()), "replay": true})
		return
	_leave()
	var guard := 0
	while lab.solo_step(200) and guard < 100:
		guard += 1
	var path: PackedVector3Array = lab.ghost()
	var rep = JSON.parse_string(lab.exam_report_json())
	lab.solo_end()
	if rep is Dictionary and rep.has("stars"):
		app.record_result(app.level_id, rep)
		app.go("result", {"report": rep, "path": path})


# ------------------------------------------------------------------ adımlar ve görüntü

func _reset_display() -> void:
	queue.clear()
	head = lab.poses()
	shown_prev = head
	shown_cur = head
	shown_states = lab.rocket_states()
	shown_act = PackedFloat32Array()
	shown_acts = PackedFloat32Array()
	shown_json = ""
	shown_json_sel = -1
	acc = 0.0
	solo_done = false
	_solo_alive = true
	_walk_steps = 0
	_walk_over = false
	_hold_t = 0.0
	var n := head.size() / FRAME
	ep_steps.resize(n)
	hops.resize(n)
	hops.fill(0)
	_air.resize(n)
	_air.fill(1)
	for i in n:
		var st = JSON.parse_string(lab.rocket_state_json(i)) if n <= 64 else null
		ep_steps[i] = int(round(float(st.get("time", 0.0)) / DT)) if st is Dictionary else 0
	view.hero_hidden = false
	view.set_focus(Vector3.INF)
	view.clear_effects()
	ends_prev = _last_ends()
	if mode == "exam" or practice:
		view.set_ghost(PackedVector3Array(), Color(0.98, 0.57, 0.24, 0.85))
		if n > 0:
			var st0 = JSON.parse_string(lab.rocket_state_json(0))
			if st0 is Dictionary:
				view.set_planet(String(st0.get("planet", "ay")))
				_fuel_cap = _cap_of(st0)


static func _cap_of(st: Dictionary) -> float:
	var pct := float(st.get("fuel_pct", 0.0))
	return float(st.get("fuel_kg", 0.0)) * 100.0 / pct if pct > 0.5 else 600.0


func _last_ends() -> PackedFloat32Array:
	if mode != "train" or practice:
		return PackedFloat32Array()
	return lab.last_ends()


func _push_current() -> void:
	var p: PackedFloat32Array = lab.poses()
	if p.is_empty():
		return
	var s: PackedFloat32Array = lab.rocket_states()
	var events := _detect(head, p, s, _last_ends())
	head = p
	var i := clampi(sel, 0, maxi(p.size() / FRAME - 1, 0))
	queue.push_back([p, s, events, lab.action(i), lab.brain_activations(i), String(lab.rocket_state_json(i)), i])


## İki ardışık adım arasında: biten denemeler (çekirdeğin `last_ends`'inden: bitiş kodu, son yeri;
## roketin bir önceki adımdaki pozu) ve tek roketli inişin bitişi
func _detect(a: PackedFloat32Array, b: PackedFloat32Array, states: PackedFloat32Array, ends: PackedFloat32Array) -> Array:
	var events: Array = []
	var n := b.size() / FRAME
	if mode == "exam" or practice:
		if states.size() >= 1 and states[0] < 0.5 and _solo_alive:
			_solo_alive = false
			events.append(["solo_end"])
		return events
	if a.size() != b.size():
		ends_prev = ends
		return events
	var have := ends.size() == n * 5 and ends_prev.size() == ends.size()
	if have:
		for i in n:
			if int(ends[i * 5 + 1]) <= int(ends_prev[i * 5 + 1]):
				continue
			var code := int(ends[i * 5])
			var pos := Vector3(ends[i * 5 + 2], ends[i * 5 + 3], ends[i * 5 + 4])
			var name: String = UzayCharts.END_CODES[code] if code >= 0 and code < UzayCharts.END_CODES.size() else ""
			var key := "crash" if UzayCharts.Yardim.crashed(name) else name
			if key != "":
				_round_ends[key] = int(_round_ends.get(key, 0)) + 1
				_obs_ends[key] = int(_obs_ends.get(key, 0)) + 1
			if name == "landed" and Vector2(pos.x, pos.z).length() <= pad_radius:
				_round_ends["on_pad"] = int(_round_ends.get("on_pad", 0)) + 1
				_obs_ends["on_pad"] = int(_obs_ends.get("on_pad", 0)) + 1
			events.append(["end", i, name, pos, a.slice(i * FRAME, (i + 1) * FRAME)])
	ends_prev = ends
	return events


## Kuyruğu dolu tutar: eğitimde canlı adım (turun son adımı ve güncelleme arka planda), sınavda ve
## denemede tek roketin adımı. Bir karede en çok BUDGET_US.
func _produce() -> void:
	if lab.ff_running() or _walk_over:
		return
	var target := int(ceil(maxf(10.0, speed * STEPS_PER_S * BUFFER_S)))
	var t0 := Time.get_ticks_usec()
	var guard := 400
	while queue.size() < target and guard > 0 and Time.get_ticks_usec() - t0 < BUDGET_US:
		guard -= 1
		if mode == "train" and not practice:
			if lab.training_finished():
				_budget_done()
				return
			if step_in_round >= ROLLOUT - 1:
				if lab.fast_forward(1):
					updating = true
				return
			var got: int = lab.live_step(1)
			step_in_round += 1
			if got > 0:
				step_in_round = 0
				_after_rounds(got)
		else:
			if solo_done:
				return
			if not lab.solo_step(1):
				solo_done = true
		_push_current()


func _consume(delta: float) -> float:
	acc += delta * speed * STEPS_PER_S
	var popped := 0
	while acc >= 1.0 and not queue.is_empty():
		var item: Array = queue.pop_front()
		shown_prev = shown_cur
		shown_cur = item[0]
		shown_states = item[1]
		shown_act = item[3]
		shown_acts = item[4]
		shown_json = item[5]
		shown_json_sel = int(item[6])
		var n := shown_cur.size() / FRAME
		if ep_steps.size() != n:
			ep_steps.resize(n)
			ep_steps.fill(0)
			hops.resize(n)
			hops.fill(0)
			_air.resize(n)
			_air.fill(1)
		for i in n:
			ep_steps[i] += 1
			# Yere değiş: havadayken (ayakların hepsi yerden kesik) bir ayak yere değdi
			var down := shown_cur[i * FRAME + 12] > 0.5
			if down and _air[i] == 1 and ep_steps[i] > 1:
				hops[i] += 1
			_air[i] = 0 if down else 1
		_walk_steps += 1
		for ev in item[2]:
			_event(ev)
		acc -= 1.0
		popped += 1
		if _hold_t > 0.0:
			_hold_t -= DT
			if _hold_t <= 0.0:
				_end_hold()
	if queue.is_empty() and acc > 1.0:
		acc = 1.0
	_alpha = clampf(acc, 0.0, 1.0)
	return delta * speed if popped > 0 or acc < 1.0 else 0.0


## Öndeki roket (görüntü için): denemesi süren, görünen gezegendeki roketler içinde inişe en yakın
## olan (yükseklik + iniş alanına uzaklık en az)
func _score(i: int) -> float:
	if shown_states.size() < (i + 1) * 6:
		return -1e6
	if shown_states[i * 6] < 0.5:
		return -1e6
	if _both and absf(shown_states[i * 6 + 4] - (1.0 if view.planet == "mars" else 0.0)) > 0.5:
		return -1e5
	return -(maxf(shown_states[i * 6 + 1], 0.0) + shown_states[i * 6 + 5])


func _leader(n: int) -> int:
	var best := 0
	var best_s := -INF
	for i in n:
		var sc := _score(i)
		if sc > best_s:
			best_s = sc
			best = i
	return best


func _event(ev: Array) -> void:
	match String(ev[0]):
		"end":
			var i := int(ev[1])
			var name := String(ev[2])
			var pos: Vector3 = ev[3]
			var pose: PackedFloat32Array = ev[4]
			if i < ep_steps.size():
				ep_steps[i] = 0
				hops[i] = 0
				_air[i] = 1
			var watched := i == sel
			if name == "landed":
				view.spawn_landed(pos, PackedFloat32Array() if watched else pose)
				if not _first_said:
					_first_said = true
					lines.append("[color=#4ade80]İlk yumuşak iniş![/color] Bir roket ayaklarının üstüne indi ve durdu%s: beyin yere yaklaşırken yavaşlamayı buluyor." % (" (iniş alanına)" if Vector2(pos.x, pos.z).length() <= pad_radius else ""))
					_show_lines()
			elif UzayCharts.Yardim.crashed(name):
				view.spawn_crash(pos, watched)
			if watched and mode == "train" and not practice:
				# Kamera bir an bitiş yerinde kalır; inen roket orada durur, kazada roket gizlenir;
				# göstergeler son değerlerinde donar
				_hold_t = HOLD_S
				_hold_label = UzayCharts.end_text(name)
				_hold_pose = pose.duplicate()
				if _hold_pose.size() == FRAME:
					_hold_pose[9] = 0.0
					_hold_pose[13] = 1.0
				if UzayCharts.Yardim.crashed(name) or name == "lost" or name == "timeout":
					view.hero_hidden = name != "timeout"
					if view.hero_hidden:
						view.set_focus(pos)
		"solo_end":
			_landing_end()


func _end_hold() -> void:
	_hold_t = 0.0
	_hold_pose = PackedFloat32Array()
	view.hero_hidden = false
	view.set_focus(Vector3.INF)
	_sel_reset = true


## Tek roketli inişin sonu (sınav ya da bütçe sonrası deneme)
func _landing_end() -> void:
	_walk_over = true
	var st = JSON.parse_string(lab.rocket_state_json(0))
	if not st is Dictionary:
		st = {}
	var path: PackedVector3Array = lab.ghost()
	view.set_ghost(path, Color(0.98, 0.57, 0.24, 0.85))
	var end := String(st.get("end", ""))
	var pos := path[path.size() - 1] if path.size() > 0 else Vector3(0, 2.1, 0)
	if UzayCharts.Yardim.crashed(end):
		view.spawn_crash(pos, true)
		view.hero_hidden = true
		view.set_focus(pos)
	elif end == "landed":
		view.spawn_landed(pos)
	if practice:
		_show_banner("Eğitim bütçesi bitti", "%d turun hepsi kullanıldı. En iyi beyin deneme inişinde: %s. Hazırsan sınava geç." % [lab.budget(), _landing_summary(st)])
		_practice_wait = 3.0
		return
	var title := "Sınav bitti: roket indi" if end == "landed" else "Sınav bitti: " + String(st.get("end_label", UzayCharts.end_text(end)))
	var text := _landing_summary(st) + "."
	if UzayCharts.Yardim.crashed(end) and String(_cost.get("planets", "")) == "ay" and String(site.get("planet", "")) == "mars":
		text += " Roket Mars'ta yere hızla yaklaştı ve yavaşlayamadı."
	_show_banner(title, text)
	_end_wait = 3.0 if not args.get("replay", false) else 1e9


func _landing_summary(st: Dictionary) -> String:
	var end := String(st.get("end", ""))
	var t := float(st.get("time", 0.0))
	var pd := float(st.get("pad_distance", 0.0))
	# İlk değmenin hızı (sınavın ölçüsü); yoksa en sert değme
	var imp := float(st.get("touchdown_speed", -1.0))
	if imp < 0.0:
		imp = float(st.get("max_impact", 0.0))
	var fuel := float(st.get("fuel_pct", 0.0))
	match end:
		"landed":
			var where := "iniş alanına indi" if bool(st.get("on_pad", pd <= pad_radius)) else "iniş alanının dışına indi"
			return "%s sn'de %s, %s m/s ile değdi, merkeze %s m; yakıtın %%%d%s kaldı" % [UI.num(t, 0), where, UI.num(imp, 1), UI.num(pd, 1), int(round(fuel)), UzayCharts.ek_i(int(round(fuel)))]
		"leg_break":
			return "%s sn'de yere %s m/s ile değdi, ayak kırıldı" % [UI.num(t, 0), UI.num(imp, 1)]
		"belly":
			return "%s sn'de gövdenin altı yere vurdu" % UI.num(t, 0)
		"tip_over":
			return "%s sn'de yere değdi ve devrildi" % UI.num(t, 0)
		"lost":
			return "%s sn'de iniş alanından fazla uzaklaştı, kayboldu" % UI.num(t, 0)
		"timeout":
			var hv := float(st.get("hover_s", 0.0))
			var td := int(st.get("touchdowns", 0))
			if td >= 2:
				return "%d sn boyunca inmedi: %d kez yere değip zıpladı" % [int(round(t)), td]
			if hv > 10.0:
				return "%d sn boyunca inmedi: %d sn havada asılı kaldı" % [int(round(t)), int(round(hv))]
			return "%d sn boyunca inmedi (yerden %s m yüksekte kaldı)" % [int(round(t)), UI.num(float(st.get("altitude", 0.0)), 0)]
	return "%s sn" % UI.num(t, 0)


func _budget_done() -> void:
	if practice:
		return
	_start_practice()


## Bütçe bitince en iyi beyin eğitim koşullarında deneme inişi yapar (tekrar tekrar)
func _start_practice() -> void:
	practice = true
	updating = false
	view.drift = false
	lab.exam_begin(1)
	_reset_display()
	_show_banner("Eğitim bütçesi bitti", "%d turun hepsi kullanıldı. Şimdi en iyi beyin bir deneme inişi yapıyor. Hazırsan sınava geç." % lab.budget())
	_refresh_top()


func _show_banner(title: String, text: String) -> void:
	banner_title.text = title
	banner_text.text = text
	banner.visible = true


# ------------------------------------------------------------------ her kare

func _process(delta: float) -> void:
	_frame += 1
	if app.opts.has("fps"):
		_fps_t += delta
		if _fps_t >= 2.0:
			_fps_t = 0.0
			print("FPS %d · %d roket · kalite %s · kamera %s · gezegen %s · hız %s" % [Engine.get_frames_per_second(), _rocket_count(), Ayarlar.quality, view.camera_name(), view.planet, UI.num(_eff_speed, 2) if _eff_speed >= 0.0 else "-"])
	var sim_dt := 0.0
	if mode == "train":
		sim_dt = _process_train(delta)
	else:
		sim_dt = _process_walk(delta)
	_render(delta, sim_dt)
	if _frame % 2 == 0:
		_update_panels()
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.0:
			toast.visible = false


## Gerçekleşen hızı ölçer (beyin güncellenirken ve Hızlı ileride sayılmaz)
func _measure(delta: float, sim_dt: float) -> void:
	if speed <= 0.0 or updating or lab.ff_running():
		return
	_eff_sim += sim_dt
	_eff_real += delta
	if _eff_real >= 1.5:
		_eff_speed = _eff_sim / _eff_real
		_eff_sim = 0.0
		_eff_real = 0.0


func _process_train(delta: float) -> float:
	if lab.ff_running():
		var got: int = lab.ff_poll()
		if user_ff:
			var st: PackedInt32Array = lab.ff_status()
			if st.size() == 2:
				ff_label.text = "Hızlı ileri: %d / %d tur" % [st[0], st[1]]
				ff_bar.max_value = st[1]
				ff_bar.value = st[0]
		if got > 0:
			_after_rounds(got)
			if user_ff:
				_offer_replay()
		if not lab.ff_running():
			step_in_round = 0
			if user_ff:
				# Arka plan bitti; tekrar oynatılan iniş sürüyorsa sonuna kadar oynar (yeni tekrar başlamaz)
				_ff_done = true
				ff_label.text = "Hızlı ileri bitti: %d tur" % lab.generation()
				ff_bar.value = ff_bar.max_value
				if replay.size() < FRAME * 2 or replay_over or args.has("then"):
					return _finish_ff()
			else:
				updating = false
				_push_current()
				if _ff_pending:
					_ff_pending = false
					_fast_forward()
		if user_ff:
			return _process_replay(delta)
	elif user_ff:
		return _process_replay(delta)
	var sim_dt := 0.0
	if practice:
		sim_dt = _process_walk(delta)
	else:
		sim_dt = _consume(delta)
		_produce()
		_measure(delta, sim_dt)
		_observe_t += sim_dt
		if _observe_t >= 4.0:
			_observe_t = 0.0
			_observe()
	return sim_dt


# ------------------------------------------------------------------ Hızlı ileride tekrar

## Hızlı ileri bitti (ve tekrar oynatılan iniş de bittiyse): tekrar biter, eğitimin roketleri geri gelir
## ya da bütçe bittiyse deneme inişleri başlar
func _finish_ff() -> float:
	user_ff = false
	_ff_done = false
	ff_panel.visible = false
	view.drift = false
	_end_replay()
	if args.has("then"):
		var then: String = args["then"]
		args.erase("then")
		if then == "result":
			# Test kısayolu: sınav inişini izlemeden doğrudan sonuç
			lab.exam_begin(0)
			_finish_exam()
			return 0.0
		if then == "exam":
			_go_exam()
			return 0.0
	if lab.training_finished():
		_start_practice()
	else:
		_reset_display()
	_refresh_top()
	return 0.0


## Hızlı ileride yeni bir tur bitti: en yeni deneme inişinin kaydı sıradaki tekrar olur. Tekrar
## bittiyse (ya da hiç yoksa) hemen ona geçilir; bitmediyse sonuna kadar oynar.
func _offer_replay() -> void:
	var r: PackedFloat32Array = lab.replay()
	if r.size() < FRAME * 2:
		return
	var lr = JSON.parse_string(lab.last_round_json())
	_pending = r
	_pending_dt = maxf(float(lab.replay_dt()), 0.01)
	_pending_round = int(lr.get("round", 0)) if lr is Dictionary else 0
	_pending_eval = lr.get("eval", {}) if lr is Dictionary else {}
	_pending_path = lab.ghost()
	if replay.size() < FRAME * 2:
		_start_replay()


func _start_replay() -> void:
	if _pending.size() < FRAME * 2:
		return
	replay = _pending
	replay_dt = _pending_dt
	replay_round = _pending_round
	replay_eval = _pending_eval
	replay_path = _pending_path
	_pending = PackedFloat32Array()
	replay_t = 0.0
	replay_wall = 0.0
	replay_hold = 0.0
	replay_over = false
	var dur := (replay.size() / FRAME - 1) * replay_dt
	replay_rate = maxf(1.0, dur / REPLAY_TARGET_S)
	view.hero_hidden = false
	view.set_focus(Vector3.INF)
	view.drift = false
	view._cam_ready = false
	view.clear_effects()
	view.set_planet(String(replay_eval.get("planet", view.planet)))
	view.set_ghost(replay_path)
	sel = 0
	shown_cur = _replay_frame(0)
	shown_prev = shown_cur
	shown_states = _replay_states(shown_cur)
	_vz_s = 0.0


## Hızlı ileri bitti: tekrar biter, eğitimin roketleri geri gelir
func _end_replay() -> void:
	replay = PackedFloat32Array()
	_pending = PackedFloat32Array()
	replay_over = false
	view.hero_hidden = false
	view.set_focus(Vector3.INF)
	view._cam_ready = false
	view.clear_effects()
	_sel_reset = true
	if _both:
		_show_planet(_user_planet)
	_refresh_ghost()
	ff_panel_text(false)


func _replay_frame(i: int) -> PackedFloat32Array:
	var n := replay.size() / FRAME
	var k := clampi(i, 0, n - 1)
	return replay.slice(k * FRAME, (k + 1) * FRAME)


## Tekrarın durum satırı (çekirdeğin `rocket_states` biçiminde): sürüyor, yükseklik, hız (bilinmiyor),
## yakıt (karenin son sayısı), gezegen, iniş alanına uzaklık
func _replay_states(p: PackedFloat32Array) -> PackedFloat32Array:
	var pc := 1.0 if String(replay_eval.get("planet", "ay")) == "mars" else 0.0
	var fuel := p[14] if p.size() > 14 else -1.0
	return PackedFloat32Array([1.0, p[1] - 2.1, -1.0, fuel, pc, Vector2(p[0], p[2]).length()])


## Tekrarın bir karesi: kayıt boyunca (gerekirse hızlanarak), sonunda kısa bir bekleme, sonra en yeni
## deneme inişi (yoksa aynısı) baştan
func _process_replay(delta: float) -> float:
	if replay.size() < FRAME * 2:
		# Henüz deneme inişi yok: kamera yavaşça döner
		view.drift = true
		return 0.0
	ff_panel_text(true)
	var rate := maxf(speed, replay_rate) if speed > 0.0 else 0.0
	var dt := delta * rate
	var frames := replay.size() / FRAME
	var dur := (frames - 1) * replay_dt
	replay_wall += delta
	if not replay_over:
		replay_t = minf(replay_t + dt, dur)
		var f := replay_t / replay_dt
		var i := int(f)
		shown_prev = _replay_frame(i)
		shown_cur = _replay_frame(i + 1)
		_alpha = clampf(f - float(i), 0.0, 1.0)
		shown_states = _replay_states(shown_cur)
		if replay_t >= dur - 1e-4:
			replay_over = true
			replay_hold = 2.0
			_alpha = 1.0
			var end := String(replay_eval.get("end", ""))
			var pos := Vector3(shown_cur[0], shown_cur[1], shown_cur[2])
			if UzayCharts.Yardim.crashed(end):
				view.spawn_crash(pos, true)
				view.hero_hidden = true
				view.set_focus(pos)
			elif end == "landed":
				view.spawn_landed(pos)
	else:
		replay_hold -= delta
		_alpha = 1.0
		if replay_hold <= 0.0:
			if _ff_done:
				_finish_ff()
				return 0.0
			if _pending.size() < FRAME * 2:
				_pending = replay
				_pending_dt = replay_dt
				_pending_round = replay_round
				_pending_eval = replay_eval
				_pending_path = replay_path
			_start_replay()
		return 0.0
	return dt


## Hızlı ileri panelinin metni: tekrar oynarken panel altta, roketi kapatmaz
func ff_panel_text(replaying: bool) -> void:
	if ff_note == null:
		return
	if replaying:
		var fast := "" if replay_rate <= 1.05 else " (%s× hızlı)" % UI.num(replay_rate, 1)
		if _ff_done:
			ff_note.text = "Hızlı ileri bitti; görüntüdeki deneme inişi (%d. tur) sonuna kadar oynatılıyor%s, sonra eğitim gerçek zamanlı sürer." % [replay_round, fast]
		else:
			ff_note.text = "Roketler arka planda iniyor, beyin her turda güncelleniyor. Görüntüde en yeni deneme inişi (%d. tur) kayıttan tekrar oynatılıyor%s." % [replay_round, fast]
	else:
		ff_note.text = "Görüntüsüz eğitiliyor: roketler arka planda iniyor, beyin her turda güncelleniyor. Her tur bütçeden düşer."


## Tek roketli iniş (sınav, tekrar izleme ya da bütçe sonrası deneme)
func _process_walk(delta: float) -> float:
	# Arka planda kalmış bir güncelleme varsa bitmesini al (yoksa adım üretilemez)
	if lab.ff_running():
		lab.ff_poll()
		return 0.0
	if _walk_over and queue.is_empty():
		if practice:
			_practice_wait -= delta
			if _practice_wait <= 0.0:
				lab.exam_begin(1)
				_reset_display()
			return 0.0
		if _end_wait > 0.0:
			_end_wait -= delta
			if _end_wait <= 0.0:
				_finish_exam()
		return 0.0
	var sim_dt := _consume(delta)
	_produce()
	_ghost_t += delta
	if _ghost_t > 0.25 and not _walk_over:
		_ghost_t = 0.0
		view.set_ghost(lab.ghost(), Color(0.98, 0.57, 0.24, 0.85))
	return sim_dt


func _render(delta: float, sim_dt: float) -> void:
	var n := _rocket_count()
	if n == 0:
		return
	_pick_sel(n)
	var prev := shown_prev
	var cur := shown_cur
	if _hold_t > 0.0 and _hold_pose.size() == FRAME and sel < n:
		cur = shown_cur.duplicate()
		prev = cur
		for j in FRAME:
			cur[sel * FRAME + j] = _hold_pose[j]
	view.fx_speed = (maxf(speed, replay_rate) if user_ff and speed > 0.0 else speed)
	view.update_view(prev, cur, shown_states, _alpha, sel, sim_dt, delta)


func _pick_sel(n: int) -> void:
	if mode != "train" or practice or user_ff:
		sel = 0
		return
	sel = clampi(sel, 0, n - 1)
	if _hold_t > 0.0:
		return
	if follow_leader:
		var lead := _leader(n)
		if lead != sel and (_sel_reset or _score(lead) > _score(sel) + 25.0):
			sel = lead
	elif _sel_reset:
		_follow_planet()
	_sel_reset = false


# ------------------------------------------------------------------ paneller

## İzlenen roketin göstergeleri, gösterilen pozlardan (3D görünümle aynı an) ve o adımın çekirdek
## göstergelerinden (JSON; tekrarda yok)
func _instrument_values(i: int) -> Dictionary:
	var k := i * FRAME
	var p := shown_cur
	if _hold_t > 0.0 and _hold_pose.size() == FRAME:
		p = _hold_pose
		k = 0
	var tf := UzayCharts.Yardim.pose_tf(p, k)
	var up := tf.basis.y.normalized()
	var st: Dictionary = {}
	if shown_json != "" and shown_json_sel == i and not user_ff and _hold_t <= 0.0:
		var d = JSON.parse_string(shown_json)
		if d is Dictionary:
			st = d
	var has := shown_states.size() >= (i + 1) * 6
	var alt := float(st.get("altitude", shown_states[i * 6 + 1] if has else tf.origin.y - 2.1))
	var vz := 0.0
	var hs := 0.0
	if st.has("vertical_speed"):
		vz = float(st["vertical_speed"])
		hs = float(st.get("horizontal_speed", 0.0))
	elif shown_prev.size() == shown_cur.size() and _hold_t <= 0.0:
		var pv := Vector3(shown_prev[k], shown_prev[k + 1], shown_prev[k + 2])
		var step := replay_dt if user_ff else DT
		var dv := (tf.origin - pv) / step
		if dv.length() < 80.0:
			_vz_s = lerpf(_vz_s, dv.y, 0.35)
			vz = _vz_s
			hs = Vector2(dv.x, dv.z).length()
	var gx := p[k + 10]
	var gy := p[k + 11]
	var gw := tf.basis * Vector3(sin(gx), 0.0, -sin(gy))
	var fuel_pct := float(st.get("fuel_pct", shown_states[i * 6 + 3] * 100.0 if has and shown_states[i * 6 + 3] >= 0.0 else -1.0))
	var rcs = st.get("rcs", null)
	var rv := Vector3(float(rcs[0]), float(rcs[1]), float(rcs[2])) if rcs is Array and rcs.size() >= 3 else Vector3.ZERO
	var t := 0.0
	if st.has("time"):
		t = float(st["time"])
	elif user_ff:
		t = replay_t
	elif mode == "train" and not practice:
		t = float(ep_steps[i]) * DT if i < ep_steps.size() else 0.0
	else:
		t = _walk_steps * DT
	var pl := String(st.get("planet", "mars" if has and shown_states[i * 6 + 4] > 0.5 else "ay"))
	return {
		"altitude": maxf(alt, 0.0),
		"vz": vz,
		"hspeed": hs,
		"pad_distance": float(st.get("pad_distance", shown_states[i * 6 + 5] if has else Vector2(tf.origin.x, tf.origin.z).length())),
		"pad_radius": pad_radius,
		"tilt": rad_to_deg(acos(clampf(up.y, -1.0, 1.0))),
		"tilt_dir": Vector2(up.x, up.z),
		"gimbal": Vector2(gw.x, gw.z),
		"gimbal_max": float(_layout.get("gimbal_max", 0.14)),
		"throttle": p[k + 9],
		"hover": float(st.get("hover_throttle", _hover(fuel_pct, pl))),
		"fuel_pct": fuel_pct,
		"fuel_kg": float(st.get("fuel_kg", fuel_pct * _fuel_cap / 100.0)),
		"feet": UzayCharts.Yardim.feet_from_pose(p, k, _layout.get("legs", UzayCharts.FEET)),
		"planet": pl,
		"gravity": float(st.get("gravity", 3.71 if pl == "mars" else 1.62)),
		"time": t,
		"rcs": rv,
		"alive": not has or shown_states[i * 6] > 0.5,
		"end_label": String(st.get("end_label", "")),
		"touchdowns": int(st.get("touchdowns", hops[i] if i < hops.size() and mode == "train" and not practice else 0)),
	}


func _update_panels() -> void:
	var n := _rocket_count()
	if n == 0:
		return
	if user_ff:
		if replay.size() >= FRAME * 2:
			_update_replay_panels()
		return
	if _hold_t > 0.0:
		# İzlenen roketin denemesi bitti: göstergeler son değerlerinde, bitişin adıyla
		var hv: Dictionary = gauges.values.duplicate()
		hv["end_label"] = _hold_label
		gauges.values = hv
		gauges.queue_redraw()
		sel_info.text = "Denemesi bitti (%s); sıradaki rokete geçiliyor…" % _hold_label
		return
	var iv := _instrument_values(sel)
	view.hero_rcs = iv["rcs"]
	var line := "%s m yükseklikte · %s m/s · alana %s m" % [UI.num(float(iv["altitude"]), 0), UI.num(float(iv["vz"]), 1), UI.num(float(iv["pad_distance"]), 0)]
	if mode == "train" and not practice:
		var lead := " · öndeki" if follow_leader and sel == _leader(n) else ""
		sel_label.text = "İzlenen: roket %d%s" % [sel + 1, lead]
		var extra := " · %d roket" % n
		if _both and shown_states.size() == n * 6:
			var mars := 0
			for j in n:
				mars += 1 if shown_states[j * 6 + 4] > 0.5 else 0
			extra = " · %d Ay'da, %d Mars'ta" % [n - mars, mars]
		sel_info.text = line + extra
	elif practice:
		sel_label.text = "Deneme inişi · en iyi beyin · %s" % UzayCharts.planet_name(String(iv["planet"]))
		sel_info.text = line
	else:
		sel_label.text = ("Sınav inişi · " if not args.get("replay", false) else "Sınav inişi · tekrar · ") + UzayCharts.planet_name(String(iv["planet"]))
		sel_info.text = line
	if _walk_over:
		var st = JSON.parse_string(lab.rocket_state_json(0))
		if st is Dictionary:
			sel_info.text = _landing_summary(st)
	gauges.values = iv
	gauges.queue_redraw()
	gauge_note.text = _gauge_note(iv)
	# Beynin kararı (gösterilen adımın kararı)
	brain.recorded = false
	brain.action = shown_act
	brain.layers = lab.brain_layers()
	brain.acts = shown_acts
	brain.queue_redraw()
	infl_label.text = _describe(shown_act, iv)
	if _frame % 10 == 0:
		if mode == "train" and not practice:
			sigma_label.text = "Keşif gürültüsü σ = %s: eğitimde beyin gaza ve yanal komutlara bu kadar rastgelelik katar, öğrendikçe azaltır." % UI.num(lab.exploration(), 2)
		else:
			sigma_label.text = "Keşif gürültüsü yok: beyin her durumda en iyi bildiği kararı verir."
	if mode == "train" and reward_rows != null and _frame % 6 == 0 and not practice:
		_update_reward()
	if mode == "train":
		_refresh_top()


func _gauge_note(iv: Dictionary) -> String:
	var alt := float(iv["altitude"])
	var down := maxf(0.0, -float(iv["vz"]))
	var limit := 1.0 + 0.15 * alt
	var s := ""
	if String(iv["end_label"]) != "":
		s = "Deneme bitti: %s." % String(iv["end_label"])
	elif alt < 0.3 and down < 0.3:
		s = "Roket yerde: %d ayak değiyor." % (iv["feet"] as Array).count(true)
	elif down > limit:
		s = "Güvenli hızdan hızlı düşüyor (%s > %s m/s): böyle değerse ayak kırılır." % [UI.num(down, 1), UI.num(limit, 1)]
	elif alt > 3.0 and absf(float(iv["vz"])) < 0.5:
		s = "Havada asılı duruyor: itki ağırlığı tam karşılıyor."
	else:
		s = "Ayaklar 3,5 m/s'den hızlı değerse kırılır; güvenli düşüş hızı yere yaklaştıkça azalır."
	var fp := float(iv["fuel_pct"])
	if fp >= 0.0 and fp < 20.0:
		s += " Yakıt azalıyor."
	return s


## Hızlı ileride tekrar oynatılan deneme inişinin göstergeleri (kayıttaki pozlardan; RCS kayıtlı
## değil, çubuklar beynin kararı değil kayıttaki itki ve eğim)
func _update_replay_panels() -> void:
	var iv := _instrument_values(0)
	view.hero_rcs = Vector3.ZERO
	gauges.values = iv
	gauges.queue_redraw()
	sel_label.text = "Hızlı ileri · en yeni deneme inişi (%d. tur) · tekrar · %s" % [replay_round, UzayCharts.planet_name(String(replay_eval.get("planet", "ay")))]
	var line := "%s m yükseklikte · %s m/s · %s sn" % [UI.num(float(iv["altitude"]), 0), UI.num(float(iv["vz"]), 1), UI.num(replay_t, 1)]
	if replay_over:
		line += "\n" + _round_end_text(replay_eval)
	sel_info.text = line
	gauge_note.text = "Göstergeler deneme inişinin kaydından hesaplanıyor (RCS kayıtlı değil)."
	var tf := UzayCharts.Yardim.pose_tf(shown_cur, 0)
	var up := tf.basis.y
	var a := PackedFloat32Array([shown_cur[9] * 2.0 - 1.0, 0.0, 0.0])
	if String(_cost.get("control", "bilgisayar")) == "elle":
		a[1] = clampf(shown_cur[10] / float(_layout.get("gimbal_max", 0.14)), -1.0, 1.0)
		a[2] = clampf(shown_cur[11] / float(_layout.get("gimbal_max", 0.14)), -1.0, 1.0)
	else:
		a[1] = clampf(atan2(up.x, maxf(up.y, 0.05)) / MAX_TILT, -1.0, 1.0)
		a[2] = clampf(-atan2(up.z, maxf(up.y, 0.05)) / MAX_TILT, -1.0, 1.0)
	brain.recorded = true
	brain.action = a
	brain.layers = PackedInt32Array()
	brain.acts = PackedFloat32Array()
	brain.queue_redraw()
	infl_label.text = "Hızlı ileri: beyin arka planda eğitiliyor; çubuklar kayıttaki itki ve eğim. Eğitim bitince beynin canlı kararları geri gelir."


## Askıda kalma gazı (çekirdekteki `hover_throttle` gibi): (kuru kütle + yakıt) · g / tam itki
func _hover(fuel_pct: float, pl: String) -> float:
	if fuel_pct < 0.0:
		return -1.0
	var g := 3.71 if pl == "mars" else 1.62
	return (1200.0 + fuel_pct * _fuel_cap / 100.0) * g / 18000.0


static func _round_end_text(e: Dictionary) -> String:
	var end := String(e.get("end", ""))
	if end == "landed":
		return ("iniş alanına indi" if bool(e.get("on_pad", false)) else "alanın dışına indi") + ", %s m/s ile değdi" % UI.num(float(e.get("touchdown_speed", 0.0)), 1)
	return UzayCharts.end_text(end)


## Beynin şu anki kararını sözle anlatır (eylem: gaz, yanal x, yanal y; −1…1)
func _describe(a: PackedFloat32Array, iv: Dictionary) -> String:
	if a.size() < 3:
		return ""
	var parts: Array = []
	var thr := (a[0] + 1.0) * 0.5
	var hover := float(iv.get("hover", -1.0))
	if thr < 0.05:
		parts.append("motoru kapatıyor, serbest düşüyor")
	elif hover > 0.0 and thr > hover * 1.15:
		parts.append("gazı askıda kalmanın üstüne açıyor (%%%d): yavaşlıyor" % int(round(thr * 100.0)))
	elif hover > 0.0 and thr < hover * 0.85:
		parts.append("gazı askıda kalmanın altında tutuyor (%%%d): hızlanarak alçalıyor" % int(round(thr * 100.0)))
	else:
		parts.append("gazı askıda kalma düzeyinde tutuyor (%%%d)" % int(round(thr * 100.0)))
	var side := Vector2(a[1], -a[2])
	if side.length() > 0.25:
		if String(_cost.get("control", "bilgisayar")) == "elle":
			parts.append("motoru yana yatırıyor (yalpa)")
		else:
			parts.append("roketi yana eğdiriyor: itkiyle yatay hızını değiştirecek")
	return "Şu an: " + ", ".join(parts) + "."


## Seviyenin yıldız koşullarında "rounds" (sınava girilene dek eğitilen tur, en çok N): N ve yıldızın sırası
func _find_round_goal() -> void:
	_round_goal = 0
	_round_goal_star = 0
	var stars = def.get("goals", {}).get("stars", [])
	if not stars is Array:
		return
	for k in stars.size():
		if not stars[k] is Array:
			continue
		for cnd in stars[k]:
			if cnd is Dictionary and String(cnd.get("metric", "")) == "rounds" and String(cnd.get("op", "<=")) in ["<=", "<"]:
				_round_goal = int(cnd.get("value", 0)) - (1 if String(cnd.get("op", "<=")) == "<" else 0)
				_round_goal_star = k + 1


func _refresh_top() -> void:
	if round_label == null:
		return
	var g: int = lab.generation()
	var b: int = lab.budget()
	round_label.text = "Tur %d / %d" % [mini(g + (0 if lab.training_finished() else 1), b), b]
	if _round_goal > 0:
		# Yıldız "en çok N turda": oyuncu o turdan önce de sınava geçebilir
		round_label.text += " · %s için en çok %d%s" % ["★".repeat(_round_goal_star), _round_goal, " (aşıldı)" if g > _round_goal else ""]
		round_label.add_theme_color_override("font_color", UI.RED if g > _round_goal else UI.TEXT)
		round_label.tooltip_text = "%s yıldız için sınava en çok %d turluk eğitimle girmelisin: \"Sınava geç\" her an basılabilir." % ["★".repeat(_round_goal_star), _round_goal]
	if practice or lab.training_finished():
		time_label.text = "bütçe bitti"
	elif user_ff:
		time_label.text = "Hızlı ileri"
	elif updating:
		time_label.text = "beyin güncelleniyor…"
	else:
		var t := "bu tur: %s / 12,8 sn deneyim" % UI.num(step_in_round * DT, 1)
		if _eff_speed >= 0.0 and speed > 0.0 and _eff_speed < speed * 0.85:
			t += " · gerçek hız %s×" % UI.num(_eff_speed, 1)
		time_label.text = t
	if exam_btn != null:
		exam_btn.disabled = g < 1
		exam_btn.tooltip_text = "" if g >= 1 else "Önce en az bir tur eğit."
	if ff_btn != null:
		ff_btn.disabled = g >= b or user_ff or practice


func _reward_labels() -> void:
	var ti = JSON.parse_string(lab.term_info_json())
	term_info = ti if ti is Array else []
	term_names.clear()
	var labels := {}
	var params = JSON.parse_string(lab.reward_params_json(_reward_file))
	if params is Array:
		for p in params:
			labels[String(p["name"])] = String(p["label"])
	var src: PackedStringArray = String(lab.reward_source(_reward_file)).split("\n")
	for t in term_info:
		var lab_text := String(t["label"]).strip_edges()
		var key := lab_text.split(" ")[0]
		var name := ""
		if labels.has(key):
			name = labels[key]
		else:
			var line := int(t.get("line", 0))
			var ctx := src[line - 2].to_lower() if line >= 2 and line - 2 < src.size() else ""
			if ctx.contains("crashed"):
				name = "Kaza cezası"
			elif ctx.contains("landed"):
				name = "İnip durma"
			elif ctx.contains("touchdown"):
				name = "Yere değme"
			else:
				name = lab_text
		var cut := name.find(" (")
		if cut > 0:
			name = name.substr(0, cut)
		term_names.append(name)


func _update_reward() -> void:
	if term_info.is_empty():
		_reward_labels()
	var vals: PackedFloat32Array = lab.term_values(sel)
	for c in reward_rows.get_children():
		c.queue_free()
	var total := 0.0
	var merged := {}
	var order: Array = []
	for i in mini(vals.size(), term_names.size()):
		var name: String = term_names[i]
		if not merged.has(name):
			merged[name] = 0.0
			order.append(name)
		merged[name] += vals[i]
		total += vals[i]
	for name in order:
		var row := UI.hbox(8)
		var l := UI.label(name, 14, UI.TEXT2)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var v: float = merged[name]
		var digits := 2 if absf(v) < 1.0 else 1
		row.add_child(UI.label(("+" if v > 0.0 else "") + UI.num(v, digits), 15, UI.GREEN if v > 0.0 else (UI.RED if v < 0.0 else UI.MUTED), true))
		reward_rows.add_child(row)
	reward_rows.add_child(HSeparator.new())
	var tr := UI.hbox(8)
	var tl := UI.label("Bu denemede toplam", 14, UI.TEXT, true)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.add_child(tl)
	tr.add_child(UI.label(UI.num(total, 2), 16, UI.ORANGE_L, true))
	reward_rows.add_child(tr)
	reward_rows.add_child(UI.para("Beyin, toplam ödülü artıran hareketleri güçlendirir.", 12, UI.DIM))


# ------------------------------------------------------------------ hayalet

## Son deneme inişinin yolu; iki gezegenli eğitimde yalnızca görünen gezegendeyse
func _refresh_ghost() -> void:
	if mode != "train" or practice or user_ff:
		return
	if _ghost_planet != "" and _ghost_planet != view.planet:
		view.set_ghost(PackedVector3Array())
	else:
		view.set_ghost(_ghost_path)


# ------------------------------------------------------------------ anlatıcı

## Biten turlar: grafik, anlatıcı, hayalet ve bildirim
func _after_rounds(count: int) -> void:
	var hist = JSON.parse_string(lab.history_json())
	if not hist is Array:
		return
	if chart != null:
		chart.rounds = hist
		chart.queue_redraw()
		if not hist.is_empty():
			chart_title.text = "DENEME İNİŞLERİ · HER TURDA %d İNİŞTEN KAÇI İNDİ" % UzayCharts.RoundChart.flights(hist)
	for j in range(maxi(0, hist.size() - count), hist.size()):
		var r: Dictionary = hist[j]
		var text := _narrate(r)
		var sc := float(r.get("practice_reward", r.get("eval", {}).get("reward_sum", 0.0)))
		if sc > _best_score + 0.01 and j > 0:
			text += " [color=#facc15]Yeni en iyi![/color]"
		_best_score = maxf(_best_score, sc)
		if j == hist.size() - 1 and not user_ff and not _round_ends.is_empty():
			text += " " + _swarm_text(_round_ends)
		lines.append("[b]%d. tur:[/b] %s" % [int(r["round"]), text])
		if j == hist.size() - 1 and count > 0 and not user_ff:
			toast_label.text = "%d. tur bitti · beyin güncellendi · deneme inişi: %s" % [int(r["round"]), _short(r)]
			toast.visible = true
			_toast_t = 2.6
		var e: Dictionary = r.get("eval", {})
		if not _first_said and String(e.get("end", "")) == "landed":
			_first_said = true
			lines.append("[color=#4ade80]İlk yumuşak iniş![/color] Deneme inişinde roket %s m/s ile değdi ve durdu: beyin yere yaklaşırken yavaşlamayı buldu." % UI.num(float(e.get("touchdown_speed", 0.0)), 1))
	_hack_check(hist)
	if count > 0:
		_round_ends.clear()
	if hist.is_empty() and lines.is_empty() and mode == "train":
		lines.append("[color=#9fb0c2]%d roket aynı beyinle iniyor. Her tur (roket başına 12,8 sn) sonunda beyin güncellenir ve gürültüsüz deneme inişleri yapar; anlatıcı onları anlatır.[/color]" % int(_setup.get("rockets", 32)))
	if not _planet_said and mode == "train" and String(_cost.get("planets", "")) != String(_cost.get("exam_planet", "")) and String(_cost.get("planets", "")) != "ikisi":
		_planet_said = true
		lines.append("[color=#7dd3fc]Not:[/color] Roketler %s eğitiliyor, sınav %s." % [UzayCharts.planet_loc(String(_cost.get("planets", "ay"))), UzayCharts.planet_loc(String(_cost.get("exam_planet", "mars")))])
	_show_lines()
	if count > 0 or hist.size() > 0:
		if hist.size() > 0:
			_ghost_planet = String(hist[hist.size() - 1].get("eval", {}).get("planet", ""))
		_ghost_path = lab.ghost()
		if not user_ff:
			_refresh_ghost()
	_refresh_top()


## Ödül hackleme uyarısı (bir kez): son ~10 turun ortalama ödülü (grafikteki çizgi) eğitimin
## başındakinden belirgin biçimde yüksek ama deneme inişleri hedefe yaklaşmadı (inen ve iniş alanına
## inen deneme sayısı)
func _hack_check(hist: Array) -> void:
	if _hack_said or mode != "train" or hist.size() < 10:
		return
	var rw: Array = []
	var gl: Array = []
	var full := 6.0
	for r in hist:
		rw.append(float(r.get("mean_return", 0.0)))
		gl.append(float(r.get("landed", 0)) + float(r.get("on_pad", 0)))
		full = 2.0 * float(r.get("practice_flights", 3))
	if Kesif.reward_hacking(rw, gl, full, int(lab.budget())):
		_hack_said = true
		lines.append(Kesif.hack_line())
		if hack_note != null:
			hack_note.visible = true


func _show_lines() -> void:
	if narrator != null:
		narrator.text = "\n".join(lines.slice(maxi(0, lines.size() - 40)))
		_snap_narrator.call_deferred()


## Anlatıcıda en yeni satırlar, sığdığı kadar ve bütün olarak (üstten tam paragraflar atılır)
func _snap_narrator() -> void:
	if narrator == null or not is_instance_valid(narrator):
		return
	var h := narrator.size.y
	if h < 4.0:
		return
	var shown: Array = lines.slice(maxi(0, lines.size() - 40))
	narrator.text = "\n".join(shown)
	var total := float(narrator.get_content_height())
	if total <= h + 0.5:
		return
	var cut := shown.size() - 1
	for p in shown.size():
		if total - narrator.get_paragraph_offset(p) <= h + 0.5:
			cut = p
			break
	narrator.text = "\n".join(shown.slice(cut))


## Sürünün bu turdaki bitişleri (çekirdeğin bitiş kayıtlarından)
func _swarm_text(ends: Dictionary) -> String:
	var parts: Array = []
	var l := int(ends.get("landed", 0))
	var op := int(ends.get("on_pad", 0))
	var c := int(ends.get("crash", 0))
	var lo := int(ends.get("lost", 0))
	var t := int(ends.get("timeout", 0))
	if l > 0:
		parts.append("%d roket indi (%d%s iniş alanına)" % [l, op, UzayCharts.ek_i(op)])
	if c > 0:
		parts.append("%d kaza" % c)
	if lo > 0:
		parts.append("%d roket kayboldu" % lo)
	if t > 0:
		parts.append("%d roketin süresi doldu" % t)
	if parts.is_empty():
		return ""
	return "[color=#9fb0c2]Sürüde bu tur: %s.[/color]" % ", ".join(parts)


func _short(r: Dictionary) -> String:
	var e: Dictionary = r.get("eval", {})
	var stars := UzayCharts.stars_of(e, def.get("goals", {}), _setup)
	var st := " · " + "★".repeat(stars) if stars > 0 else ""
	return "%s · %d/%d indi%s" % [_round_end_text(e), int(r.get("landed", 0)), int(r.get("practice_flights", 3)), st]


## Bir turun deneme inişi için anlatıcı cümlesi
func _narrate(r: Dictionary) -> String:
	var e: Dictionary = r.get("eval", {})
	var end := String(e.get("end", ""))
	var t := float(e.get("time_s", 0.0))
	var ts := float(e.get("touchdown_speed", -1.0))
	var pd := float(e.get("pad_distance", 0.0))
	var td := int(e.get("touchdowns", 0))
	var hv := float(e.get("hover_s", 0.0))
	var out := ""
	match end:
		"landed":
			out = "Deneme inişi: %s sn'de %s, %s m/s ile değdi (merkeze %s m)." % [UI.num(t, 0), "iniş alanına indi" if bool(e.get("on_pad", false)) else "iniş alanının dışına indi", UI.num(ts, 1), UI.num(pd, 0)]
			if td >= 2:
				out += " Durmadan önce %d kez yere değdi." % td
		"leg_break":
			out = "Deneme inişinde roket %s sn sonra yere %s m/s ile değdi, ayak kırıldı." % [UI.num(t, 0), UI.num(float(e.get("max_impact", ts)), 1)]
		"belly":
			out = "Deneme inişinde roket %s sn sonra gövdesinin altıyla yere vurdu." % UI.num(t, 0)
		"tip_over":
			out = "Deneme inişinde roket %s sn sonra yere değdi ve devrildi." % UI.num(t, 0)
		"lost":
			out = "Deneme inişinde roket iniş alanından uzaklaşıp kayboldu (%s sn)." % UI.num(t, 0)
		_:
			if td >= 2:
				out = "Deneme inişinde roket %d kez yere değip zıpladı, %d sn boyunca durmadı." % [td, int(round(t))]
			elif hv > 15.0:
				out = "Deneme inişinde roket %d sn havada asılı kaldı, hiç inmedi." % int(round(hv))
			else:
				out = "Deneme inişi: %d sn boyunca inmedi." % int(round(t))
	out += " %d / %d deneme indi, %d%s iniş alanına." % [int(r.get("landed", 0)), int(r.get("practice_flights", 3)), int(r.get("on_pad", 0)), UzayCharts.ek_i(int(r.get("on_pad", 0)))]
	var stars := UzayCharts.stars_of(e, def.get("goals", {}), _setup)
	if stars > 0:
		out += " " + "★".repeat(stars)
	out += " Ortalama ödül %s." % UI.num(float(r.get("mean_return", 0.0)))
	return out


## Sürüye bakıp dikkat çeken bir davranışı anlatır (aynı gözlem en erken 40 sn sonra tekrarlanır).
## Anlatıcı davranışı söyler, nedenini değil: teşhis oyuncunun (kesif.gd).
func _observe() -> void:
	var n := _rocket_count()
	if n == 0 or shown_states.size() != n * 6 or shown_prev.size() != shown_cur.size():
		return
	var c := {"hover": 0, "hover_mars": 0, "hop": 0, "alive": 0, "low_fast": 0, "tilt": 0}
	var tilt_cos := cos(deg_to_rad(30.0))
	for i in n:
		if shown_states[i * 6] < 0.5:
			continue
		c["alive"] += 1
		var alt := shown_states[i * 6 + 1]
		var vy := (shown_cur[i * FRAME + 1] - shown_prev[i * FRAME + 1]) / DT
		if absf(vy) > 50.0:
			continue
		if alt > 3.0 and absf(vy) < 0.6 and i < ep_steps.size() and ep_steps[i] > 150:
			c["hover"] += 1
			if shown_states[i * 6 + 4] > 0.5:
				c["hover_mars"] += 1
		if i < hops.size() and hops[i] >= 2:
			c["hop"] += 1
		if alt < 10.0 and -vy > 1.0 + 0.15 * alt + 1.5:
			c["low_fast"] += 1
		if alt > 2.0 and UzayCharts.Yardim.pose_tf(shown_cur, i * FRAME).basis.y.y < tilt_cos:
			c["tilt"] += 1
	var landed := int(_obs_ends.get("landed", 0))
	var crash := int(_obs_ends.get("crash", 0))
	var lost := int(_obs_ends.get("lost", 0))
	var ended := landed + crash + lost + int(_obs_ends.get("timeout", 0))
	_obs_on_pad = int(_obs_ends.get("on_pad", 0))
	_obs_ends.clear()
	var enough := ended >= maxi(6, int(n * 0.15))
	var crash_ratio := float(crash) / float(ended) if enough else 0.0
	var lost_ratio := float(lost) / float(ended) if enough else 0.0
	var many := func(k: int, frac: float) -> bool: return k >= maxi(3, int(n * frac))
	var cands: Array = []
	var on_pad := _obs_on_pad
	if many.call(c["hover"], 0.3):
		var where := ""
		if _both:
			where = " · %d Ay'da, %d Mars'ta" % [c["hover"] - c["hover_mars"], c["hover_mars"]]
		cands.append(["hover", "Roketler havada asılı bekliyor (%d / %d%s): alçalıyorlar ama yere inmiyorlar." % [c["hover"], n, where]])
	if landed >= 6 and float(on_pad) / float(landed) < 0.35:
		cands.append(["offpad", "Roketler iniyor ama iniş alanını kaçırıyor: son %d inişin yalnızca %d%s alanın içinde." % [landed, on_pad, UzayCharts.ek_i(on_pad)]])
	if many.call(c["hop"], 0.2):
		cands.append(["hop", "Roketler iniş alanında zıplıyor: %d roket bu denemesinde iki kez ya da daha çok yere değip yeniden havalandı." % c["hop"]])
	if many.call(c["low_fast"], 0.15):
		cands.append(["fast", "Roketler yere hızla yaklaşıyor: %d roket yere yakınken güvenli hızdan hızlı düşüyor." % c["low_fast"]])
	if many.call(c["tilt"], 0.2):
		cands.append(["tilt", "Roketler havada yan yatıyor: %d roket 30°'den fazla eğik%s." % [c["tilt"], " (%d / %d deneme kazayla bitti)" % [crash, ended] if enough else ""]])
	if enough and crash_ratio >= 0.6:
		cands.append(["crash", "Denemelerin çoğu (%d / %d) kazayla bitiyor." % [crash, ended]])
	if enough and lost_ratio >= 0.4:
		cands.append(["lost", "Roketler iniş alanından uzaklaşıp kayboluyor (%d / %d)." % [lost, ended]])
	var iv := _instrument_values(sel)
	var fp := float(iv["fuel_pct"])
	if fp >= 0.0 and fp < 20.0:
		cands.append(["fuel", "Yakıt azalıyor: izlenen roketin yakıtının %%%d%s kaldı; yakıt bitince motor durur ve roket düşer." % [int(round(fp)), UzayCharts.ek_i(int(round(fp)))]])
	for cand in cands:
		var key: String = cand[0]
		if float(_remark_cool.get(key, -1e9)) > _sim_clock() - 40.0:
			continue
		_remark_cool[key] = _sim_clock()
		lines.append("[color=#7dd3fc]Gözlem:[/color] " + String(cand[1]))
		_show_lines()
		return


func _sim_clock() -> float:
	return lab.generation() * ROLLOUT * DT + step_in_round * DT


# ------------------------------------------------------------------ ekran görüntüleri

## --kamera-turu=/klasör: ısınma bittikten sonra her kameradan bir görüntü alır ve kapanır
func _camera_tour(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	while user_ff or lab.ff_running():
		await get_tree().process_frame
	await get_tree().create_timer(float(app.opts.get("tur-bekle", "6"))).timeout
	for i in UzayView.CAM_NAMES.size():
		if i < 4:
			_tour_pick()
		view.set_camera(i)
		cam_btn.text = "Kamera: " + view.camera_name()
		await get_tree().create_timer(3.0).timeout
		var cname := String(view.camera_name()).replace(" ", "_").replace("ö", "o").replace("ü", "u").replace("ç", "c").replace("ş", "s").replace("ı", "i").replace("ğ", "g")
		await _save_shot(dir.path_join("%s_%s_%d_%s.png" % [app.level_id, view.planet, i, cname]))
	if app.opts.has("tur-hizli"):
		# Hızlı ileri: kayıttan tekrar (takip kamerasıyla)
		view.set_camera(0)
		cam_btn.text = "Kamera: " + view.camera_name()
		_fast_forward()
		while not (user_ff and replay.size() >= FRAME * 2 and replay_wall > 3.5):
			await get_tree().process_frame
		await _save_shot(dir.path_join("%s_hizli_ileri.png" % app.level_id))
	if app.opts.has("sinav-goruntusu"):
		_go_exam()
		return
	get_tree().quit()


## Kamera turunda roketi izleyen kameralar için inişin ortasındaki bir roket (yüksekliği 30 m'ye en yakın)
func _tour_pick() -> void:
	var n := _rocket_count()
	if mode != "train" or user_ff or practice or shown_states.size() != n * 6:
		return
	var best := -1
	var best_d := INF
	for i in n:
		if _score(i) < -1e4:
			continue
		var d := absf(shown_states[i * 6 + 1] - 30.0)
		if d < best_d:
			best_d = d
			best = i
	if best >= 0:
		follow_leader = false
		_hold_t = 0.0
		sel = best


func _save_shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(path)
		print("ekran görüntüsü: ", path)


## --sinav-goruntusu: sınav inişinin ortasında bir görüntü. --sonuc-goruntusu da verilmişse sınav
## sürer ve sonuç ekranı kendi görüntüsünü alır; verilmemişse burada kapanır.
func _exam_shot(path: String) -> void:
	await get_tree().create_timer(float(app.opts.get("tur-bekle", "6"))).timeout
	if is_inside_tree():
		await _save_shot(path)
		if not app.opts.has("sonuc-goruntusu"):
			get_tree().quit()
