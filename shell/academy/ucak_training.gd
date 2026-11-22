extends Control
## Uçak Akademisi'nin eğitim ekranı (iki kip):
## - "train": pekiştirmeli öğrenme turları gerçek zamanlı (1× = gerçek zaman: saniyede 25 ortam adımı,
##   bir adım 0,04 sn; 2×, 4×, 8×) ya da Hızlı ileri (arka planda; ekran donmaz: izlenen uçak en yeni
##   deneme uçuşunu kayıttan tekrar uçar, kalabalık gizlenir). Bir tur her uçak için 128 adımdır
##   (5,12 sn); turun sonunda beyin güncellenir ve gürültüsüz bir deneme uçuşu yapılır. Güncelleme
##   arka planda yapılır (Hızlı ileri'nin iş parçacığıyla); görüntü bu sırada önceden hesaplanmış
##   adımlardan akmaya devam eder. Biten denemeler çekirdeğin bitiş kodlarından (`last_ends`): kazada
##   enkaz ve duman, rotayı bitiren ya da pistte duran uçak bir an yeşil. Anlatıcı her turun deneme
##   uçuşunu, sürünün o turdaki bitişlerini ve dikkat çeken davranışları (havalanmadan taksi, durmadan
##   tırmanma, acele iniş, kanat ucu kazaları…) anlatır: nedenini değil, davranışı (teşhis oyuncunun).
##   Ortalama ödül belirgin biçimde artıp deneme uçuşu hedefe yaklaşmıyorsa bir kez "ödül hackleniyor
##   olabilir" der (kesif.gd). Bütçe bitince en iyi beyin deneme uçuşlarını tekrar tekrar uçar.
## - "exam": en iyi beynin sınav uçuşu (gerçek zamanlı), sonra sonuç ekranı. "replay": aynı uçuşu
##   yeniden izlemek (sonuç ekranından).
## Her kipte: 3D görünüm (ucak_view.gd), uçağın göstergeleri (birincil uçuş ekranı gibi), beynin kararı
## (irtifa dümeni, kanatçık, istikamet dümeni, gaz) ve keşif gürültüsü σ.
##
## Geliştirme kısayolları: --speed-index=0..4, --cam=0..4 (takip, pilot gözü, kule, yandan, genel),
## --fps (kare hızını yazar), --kamera-turu=/klasör (ısınmadan sonra her kameradan bir ekran görüntüsü
## alıp kapanır).

const UI := preload("res://academy/ui.gd")
const Kesif := preload("res://academy/kesif.gd")
const OdulEditoru := preload("res://academy/odul_editoru.gd")
const UcakView := preload("res://academy/ucak_view.gd")
const UcakCharts := preload("res://academy/ucak_charts.gd")
const Ayarlar := preload("res://academy/ayarlar.gd")

const SPEEDS := [[0.0, "Duraklat"], [1.0, "1×"], [2.0, "2×"], [4.0, "4×"], [8.0, "8×"]]
const STEPS_PER_S := 25.0
const DT := 0.04
## PPO: uçak başına tur başına adım (çekirdekteki PLANE_ROLLOUT_STEPS)
const ROLLOUT := 128
const FF_ROUNDS := 10
const POSE := 16
## Önceden hesaplanan görüntünün süresi (sn): turun sonundaki güncellemeyi (~0,3 sn) örter
const BUFFER_S := 0.5

var app
var airfield
var mode := "train"
var args: Dictionary = {}
var def: Dictionary = {}
var route: Dictionary = {}
var landing := false
var wps: Array = []
var finish_wp := 0
var episode_s := 60.0
var rest_h := 1.0
var rw_start := Vector3.ZERO
var rw_dir := Vector3(1, 0, 0)
var rw_left := Vector3(0, 0, -1)
var rw_len := 800.0
var aim_m := 250.0
var glide := 3.0
var aim_pos := Vector3.ZERO
var top_wp := 0.0
var speed := 1.0
var acc := 0.0
## Önceden hesaplanmış adımlar: her biri [pozlar, olaylar]
var queue: Array = []
var shown_prev := PackedFloat32Array()
var shown_cur := PackedFloat32Array()
var head := PackedFloat32Array()
var head_prev := PackedFloat32Array()
## Her uçağın bu denemesinde geçen adım, havalanıp havalanmadığı ve teker koyma dumanı
var ep_steps := PackedInt32Array()
var ep_air := PackedByteArray()
var ep_td := PackedByteArray()
var step_in_round := 0
var updating := false
var user_ff := false
var _ff_pending := false
var solo_done := false
var sel := 0
var follow_leader := true
var _sel_reset := false
var lines: Array = []
var _frame := 0
var practice := false
var _practice_wait := 0.0
var _flight_over := false
var _end_wait := 0.0
var _ghost_t := 0.0
var _best_score := -INF
## Ödül hackleme uyarısı söylendi mi (eğitim başına bir kez)
var _hack_said := false
var hack_note: Label
## Yıldız koşulu "en çok N turda" ise N ve o yıldızın sırası (1–3); yoksa 0 (üst çubukta bütçenin yanında;
## oyuncu botu da okur)
var _round_goal := 0
var _round_goal_star := 0
var _fps_t := 0.0
var _reward_file := ""
var _observe_t := 0.0
var _remark_cool := {}
var _setup: Dictionary = {}
## Çekirdeğin her uçak için son bitişleri (`last_ends`: kod, biten deneme sayısı, x, y, z); sayı
## artınca o uçağın bir denemesi bitmiştir
var ends_prev := PackedFloat32Array()
var _has_ends := false
## Bu turda ve son gözlemden beri sürüde biten denemeler: bitiş kodu → sayı
var _round_ends := {}
var _obs_ends := {}
## Hızlı ileride en yeni deneme uçuşunun tekrarı (izlenen uçakla, gerçek zamanlı)
var replay_path := PackedVector3Array()
var replay_round := 0
var replay_end := ""
var replay_t := 0.0
## Tekrarın başından beri geçen gerçek süre (yeniye geçmek için: hız düğmesinden bağımsız)
var replay_wall := 0.0
var replay_hold := 0.0
var replay_reached := 0
var replay_over := false
var _replay_bank := 0.0
var _replay_fwd := Vector3(1, 0, 0)
var _replay_vel := Vector3.ZERO
var _replay_ground := true
var _pending_path := PackedVector3Array()
var _pending_round := 0
var _pending_end := ""
## Hızlı ileride tekrar en az bu kadar (gerçek saniye) oynar, sonra daha yeni deneme uçuşuna geçer
const REPLAY_MIN_S := 5.0

var view
var pfd
var brain
var chart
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
var pfd_note: Label


func open(a: Dictionary) -> void:
	args = a
	mode = a.get("mode", "train")
	airfield = app.airfield
	def = app.level_def(app.level_id)
	_find_round_goal()
	var lim: Dictionary = def["limits"]
	route = JSON.parse_string(airfield.route_json(mode == "exam"))
	landing = route.get("landing", null) is Dictionary
	wps = []
	for w in route.get("waypoints", []):
		wps.append(UcakView._v3(w))
		top_wp = maxf(top_wp, float(w[1]))
	finish_wp = int(route.get("finish_waypoints", 0))
	episode_s = float(def.get("episode_s", 60.0))
	rest_h = float(route.get("rest_height", 1.0))
	var rw: Dictionary = route.get("runway", {})
	rw_start = UcakView._v3(rw.get("start", [0, 0, 0]))
	var e := UcakView._v3(rw.get("end", [800, 0, 0]))
	rw_dir = Vector3(e.x - rw_start.x, 0, e.z - rw_start.z).normalized()
	rw_left = Vector3.UP.cross(rw_dir)
	rw_len = float(rw.get("length", 800.0))
	if landing:
		aim_m = float(route["landing"].get("aim_m", 250.0))
		glide = float(route["landing"].get("glide_deg", 3.0))
		aim_pos = UcakView._v3(route["landing"]["aim"])
	var su = JSON.parse_string(airfield.setup_json())
	_setup = su if su is Dictionary else {}
	_reward_file = String(_setup.get("reward", ""))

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
		sub = "Sınav uçuşu: en iyi beyin, gürültüsüz" + (", rüzgârda" if route.get("exam_wind", null) is Dictionary else "")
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
	view = UcakView.new()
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
		tools.add_child(UI.button("◀", "", _prev_plane))
		var fl := UI.button("Öndekini izle", "Toggle", _toggle_follow)
		fl.toggle_mode = true
		fl.button_pressed = true
		tools.add_child(fl)
		tools.add_child(UI.button("▶", "", _next_plane))
	cam_btn = UI.button("Kamera: takip", "", _cycle_cam)
	tools.add_child(cam_btn)
	var gh := UI.button("Hayalet", "Toggle", _toggle_ghost)
	gh.toggle_mode = true
	gh.button_pressed = true
	gh.tooltip_text = "Son deneme uçuşunun yolu" if mode == "train" else "Uçuşun yolu"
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

	# Bütçe sonu / uçuş sonu bandı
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

	# Hızlı ileri paneli
	ff_panel = PanelContainer.new()
	ff_panel.add_theme_stylebox_override("panel", UI.box(Color(0.04, 0.07, 0.1, 0.9), UI.BORDER2, 12, 1, 22))
	ff_panel.custom_minimum_size = Vector2(440, 0)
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
	# Altta: Hızlı ileride tekrar oynatılan uçağı kapatmasın
	UI.pin(ff_panel, "center_bottom", 0, 18)

	# Alt: anlatıcı ve deneme uçuşları
	if mode == "train":
		var under := UI.hbox(12)
		under.custom_minimum_size.y = 150
		var nc: Array = UI.card("ANLATICI", "", 6)
		nc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		narrator = UI.rich("", 15)
		narrator.fit_content = false
		# En yeni satırlar sığdığı kadar bütün gösterilir (üstte yarım satır kalmaz; _snap_narrator).
		# Kaydırma açık kalır: kapalıyken etiket içeriği kadar uzayıp alt satırı ekrandan taşırıyor.
		narrator.scroll_active = true
		narrator.scroll_following = false
		narrator.resized.connect(_snap_narrator)
		narrator.size_flags_vertical = Control.SIZE_EXPAND_FILL
		nc[1].add_child(narrator)
		under.add_child(nc[0])
		var gc: Array = UI.card("DENEME UÇUŞLARI · HEDEFLERE GÖRE ★", "", 4)
		gc[0].custom_minimum_size.x = 430
		chart = UcakCharts.RoundChart.new()
		chart.budget = int(lim["rounds"])
		chart.goals = def.get("goals", {})
		chart.setup = _setup
		chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
		gc[1].add_child(chart)
		var lg := UI.hbox(12)
		lg.add_child(UI.label("■ %s" % ("indi, durdu" if landing else "bitirdi"), 12, UI.GREEN))
		lg.add_child(UI.label("■ kaza", 12, UI.RED))
		lg.add_child(UI.label("■ süre doldu", 12, UI.SKY))
		lg.add_child(UI.label("— ortalama ödül", 12, UI.TEXT2))
		gc[1].add_child(lg)
		under.add_child(gc[0])
		left.add_child(under)

	# ---------------------------------------------------------------- sağ sütun
	var right := UI.vbox(12)
	right.custom_minimum_size.x = 440
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var ec: Array = UI.card("UÇAĞIN GÖSTERGELERİ", "", 6)
	pfd = UcakCharts.Pfd.new()
	pfd.landing = landing
	pfd.custom_minimum_size = Vector2(380, 236)
	ec[1].add_child(pfd)
	pfd_note = UI.label("", 12, UI.DIM)
	ec[1].add_child(pfd_note)
	right.add_child(ec[0])

	var bc: Array = UI.card("BEYNİN KARARI", "", 6)
	brain = UcakCharts.PlaneBrain.new()
	brain.landing = landing
	brain.custom_minimum_size = Vector2(380, 196)
	bc[1].add_child(brain)
	infl_label = UI.para("", 13, UI.TEXT2)
	bc[1].add_child(infl_label)
	sigma_label = UI.label("", 12, UI.MUTED)
	bc[1].add_child(sigma_label)
	right.add_child(bc[0])

	if mode == "train":
		var rc: Array = UI.card("ÖDÜL · BU DENEME" + (" · DÜZENLENMİŞ KOD" if OdulEditoru.edited(_setup) else ""), "", 4)
		rc[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
		# Ödül hackleme uyarısı burada kalıcı (anlatıcıda bir kez söylenir)
		hack_note = Kesif.hack_note()
		rc[1].add_child(hack_note)
		# Terimler kaydırılabilir: sağ sütun pencereden uzayıp alttaki anlatıcıyı ve grafiği taşırmasın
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
		xc[1].add_child(UI.para("Sınava, eğitim boyunca deneme uçuşlarında en iyi sonucu alan beyin girer, keşif gürültüsü olmadan. Hakem yalnızca rotayı, süreyi ve kuralları izler; ödül yok, öğrenme yok.", 14))
		right.add_child(xc[0])

	view.build(def, route)
	_set_speed(clampi(int(app.opts.get("speed-index", "1")), 0, SPEEDS.size() - 1))
	for k in int(app.opts.get("cam", "0")):
		_cycle_cam()
	match mode:
		"train":
			_after_rounds(0)
			if int(args.get("warmup", 0)) > 0 and airfield.fast_forward(int(args["warmup"])):
				user_ff = true
				ff_panel.visible = true
				view.drift = true
			elif airfield.training_finished():
				_start_practice()
			else:
				_reset_display()
		_:
			airfield.exam_begin(0)
			_reset_display()
	ff_panel_text(false)
	_refresh_top()
	if app.opts.has("kamera-turu"):
		_camera_tour(String(app.opts["kamera-turu"]))


# ------------------------------------------------------------------ düğmeler

## Başka ekrana geçerken: bu ekran kare sonunda silinene dek bir kez daha işlenmesin (yoksa turun
## sonundaki güncellemeyi arka planda yeniden başlatabilir; sınav ekranı onu beklerken takılırdı)
func _leave() -> void:
	set_process(false)
	_stop_background()


func _back() -> void:
	_leave()
	airfield.solo_end()
	if mode == "exam" and args.get("replay", false):
		app.go("result", {"report": args.get("report", {}), "path": args.get("path", PackedVector3Array()), "replay": true})
	else:
		app.go("garage")


func _stop_background() -> void:
	airfield.ff_cancel()
	while airfield.ff_running():
		airfield.ff_poll()
		OS.delay_msec(5)


func _set_speed(i: int) -> void:
	speed = SPEEDS[i][0]
	for k in speed_buttons.size():
		(speed_buttons[k] as Button).button_pressed = k == i


func _cycle_cam() -> void:
	view.cycle_camera()
	cam_btn.text = "Kamera: " + view.camera_name()


func _toggle_ghost() -> void:
	view.set_show_ghost(not view.show_ghost)


func _toggle_follow() -> void:
	follow_leader = not follow_leader


func _plane_count() -> int:
	return shown_cur.size() / POSE


func _prev_plane() -> void:
	follow_leader = false
	var n := _plane_count()
	if n > 0:
		sel = (sel - 1 + n) % n


func _next_plane() -> void:
	follow_leader = false
	var n := _plane_count()
	if n > 0:
		sel = (sel + 1) % n


func _fast_forward() -> void:
	if user_ff or practice or airfield.training_finished():
		return
	if updating:
		# Tur sonundaki güncelleme bitince başlar
		_ff_pending = true
		return
	banner.visible = false
	if airfield.fast_forward(FF_ROUNDS):
		user_ff = true
		ff_panel.visible = true
		view.drift = true
		_refresh_top()


func _go_exam() -> void:
	_stop_background()
	if airfield.generation() < 1:
		return
	_leave()
	airfield.solo_end()
	app.go("training", {"mode": "exam"})


## Sınavın sonucu: uçuş sürüyorsa görüntüsüz bitirilir; tekrar izlemede sonuca geri dönülür
func _finish_exam() -> void:
	if args.get("replay", false):
		_leave()
		airfield.solo_end()
		app.go("result", {"report": args.get("report", {}), "path": args.get("path", PackedVector3Array()), "replay": true})
		return
	var guard := 0
	while airfield.solo_step(250) and guard < 400:
		guard += 1
	var path: PackedVector3Array = airfield.ghost()
	var rep = JSON.parse_string(airfield.exam_report_json())
	airfield.solo_end()
	if rep is Dictionary and rep.has("stars"):
		app.record_result(app.level_id, rep)
		_leave()
		app.go("result", {"report": rep, "path": path})


# ------------------------------------------------------------------ adımlar ve görüntü

func _reset_display() -> void:
	queue.clear()
	head = airfield.poses()
	head_prev = head
	shown_prev = head
	shown_cur = head
	acc = 0.0
	solo_done = false
	_flight_over = false
	var n := head.size() / POSE
	ep_steps.resize(n)
	ep_air.resize(n)
	ep_td.resize(n)
	for i in n:
		var st = JSON.parse_string(airfield.plane_state_json(i))
		ep_steps[i] = int(round(float(st.get("time", 0.0)) / DT)) if st is Dictionary else 0
		ep_air[i] = 1 if st is Dictionary and not bool(st.get("on_ground", true)) else 0
		ep_td[i] = 0
	view.hero_hidden = false
	view.focus_wreck = {}
	view.coast = false
	_has_ends = airfield.has_method("last_ends")
	ends_prev = _last_ends()
	if mode == "exam" or practice:
		view.set_ghost(PackedVector3Array(), Color(0.98, 0.57, 0.24, 0.75))


func _last_ends() -> PackedFloat32Array:
	if not _has_ends or mode != "train" or practice:
		return PackedFloat32Array()
	return airfield.last_ends()


func _push_current() -> void:
	var p: PackedFloat32Array = airfield.poses()
	if p.is_empty():
		return
	var events := _detect(head, p, _last_ends())
	head_prev = head
	head = p
	queue.push_back([p, events])


## Bir uçağın pozundan: konum, hız (önceki adımdan), sıradaki hedef
func _pos(p: PackedFloat32Array, k: int) -> Vector3:
	return Vector3(p[k], p[k + 1], p[k + 2])


func _target(p: PackedFloat32Array, k: int) -> Vector3:
	if landing or wps.is_empty():
		return aim_pos
	return wps[int(p[k + 11]) % wps.size()]


## İki ardışık adım arasında: biten denemeler (çekirdeğin `last_ends`'inden: kaza, kaybolma, pist
## dışı, süre, rotayı bitirme, pistte durma; yeri bitişin gerçek yeri), teker koyma ve tek uçaklı
## uçuşun bitişi
func _detect(a: PackedFloat32Array, b: PackedFloat32Array, ends: PackedFloat32Array) -> Array:
	var events: Array = []
	var n := b.size() / POSE
	if ep_steps.size() != n:
		ep_steps.resize(n)
		ep_steps.fill(0)
		ep_air.resize(n)
		ep_air.fill(0)
		ep_td.resize(n)
		ep_td.fill(0)
	if a.size() != b.size():
		ends_prev = ends
		return events
	var solo := mode == "exam" or practice
	var have_ends := ends.size() == n * 5 and ends_prev.size() == ends.size()
	for i in n:
		var k := i * POSE
		var pa := _pos(a, k)
		var pb := _pos(b, k)
		if solo:
			if a[k + 9] > 0.5 and b[k + 9] < 0.5:
				events.append(["end", i])
			elif a[k + 15] < 0.5 and b[k + 15] > 0.5 and ep_td[i] == 0 and pa.y > rest_h + 0.2:
				ep_td[i] = 1
				events.append(["touchdown", i, UcakView.pose_tf(b, k), maxf(0.0, -(pb.y - pa.y) / DT)])
			continue
		ep_steps[i] += 1
		var ended := false
		if have_ends:
			ended = int(ends[i * 5 + 1]) > int(ends_prev[i * 5 + 1])
		else:
			# Eski çekirdek (last_ends yok): yalnızca yeniden başlamayı sez
			ended = pa.distance_to(pb) > 30.0 or b[k + 11] < a[k + 11]
		if not ended:
			if b[k + 15] < 0.5 and pb.y > rest_h + 1.0:
				ep_air[i] = 1
			if a[k + 15] < 0.5 and b[k + 15] > 0.5 and ep_air[i] == 1 and ep_td[i] == 0:
				ep_td[i] = 1
				events.append(["touchdown", i, UcakView.pose_tf(b, k), maxf(0.0, -(pb.y - pa.y) / DT)])
			continue
		if have_ends:
			# Deneme bitti, uçak başa döndü: bitişin nedeni ve yeri çekirdekten; duruşu önceki adımdan
			var code := int(ends[i * 5])
			var at := Vector3(ends[i * 5 + 2], ends[i * 5 + 3], ends[i * 5 + 4])
			var tf := UcakView.pose_tf(a, k)
			tf.origin = at
			var vel := (at - pa) / DT if at.distance_to(pa) < 30.0 else Vector3.ZERO
			match code:
				1, 2, 3, 5:
					events.append(["wreck", i, tf, vel])
				4:
					# Kaybolan uçak havada uçup gider: yere yakınsa enkaz, değilse hiçbir şey
					if at.y < rest_h + 5.0:
						events.append(["wreck", i, tf, vel])
				7:
					events.append(["done", i, tf, vel, false])
				8:
					events.append(["done", i, tf, Vector3.ZERO, true])
			if code > 0:
				_round_ends[code] = int(_round_ends.get(code, 0)) + 1
				_obs_ends[code] = int(_obs_ends.get(code, 0)) + 1
		events.append(["reset", i])
		ep_steps[i] = 0
		ep_air[i] = 0
		ep_td[i] = 0
	ends_prev = ends
	return events


## Kuyruğu dolu tutar: eğitimde canlı adım (turun son adımı ve güncelleme arka planda), sınavda ve
## denemede tek uçağın adımı
func _produce() -> void:
	if airfield.ff_running() or _flight_over:
		return
	var target := int(ceil(maxf(8.0, speed * STEPS_PER_S * BUFFER_S)))
	var guard := 24
	while queue.size() < target and guard > 0:
		guard -= 1
		if mode == "train" and not practice:
			if airfield.training_finished():
				_budget_done()
				return
			if step_in_round >= ROLLOUT - 1:
				if airfield.fast_forward(1):
					updating = true
				return
			var got: int = airfield.live_step(1)
			step_in_round += 1
			if got > 0:
				step_in_round = 0
				_after_rounds(got)
		else:
			if solo_done:
				return
			if not airfield.solo_step(1):
				solo_done = true
		_push_current()


func _consume(delta: float) -> float:
	acc += delta * speed * STEPS_PER_S
	var popped := 0
	while acc >= 1.0 and not queue.is_empty():
		var item: Array = queue.pop_front()
		shown_prev = shown_cur
		shown_cur = item[0]
		for ev in item[1]:
			_event(ev)
		acc -= 1.0
		popped += 1
	if queue.is_empty() and acc > 1.0:
		acc = 1.0
	return delta * speed if popped > 0 or acc < 1.0 else 0.0


## Öndeki uçak (görüntü için): rotada en çok noktaya varan, eşitlikte sıradaki noktaya en yakın;
## inişte nişan noktasına en yakın
func _score(i: int) -> float:
	var k := i * POSE
	var p := _pos(shown_cur, k)
	if landing:
		return -p.distance_to(aim_pos)
	return shown_cur[k + 11] * 3000.0 - p.distance_to(_target(shown_cur, k)) + (300.0 if shown_cur[k + 15] < 0.5 else 0.0)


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
		"wreck":
			view.spawn_wreck(ev[2], ev[3])
		"done":
			view.spawn_done(ev[2], ev[3], bool(ev[4]))
		"touchdown":
			view.touchdown_fx(ev[2], float(ev[3]))
		"reset":
			if int(ev[1]) == sel:
				_sel_reset = true
		"end":
			_flight_end()


## Tek uçaklı uçuşun sonu (sınav ya da bütçe sonrası deneme)
func _flight_end() -> void:
	_flight_over = true
	var st = JSON.parse_string(airfield.plane_state_json(0))
	if not st is Dictionary:
		st = {}
	var end := String(st.get("end", ""))
	var vel := Vector3.ZERO
	if shown_prev.size() == shown_cur.size() and shown_cur.size() >= POSE:
		vel = (_pos(shown_cur, 0) - _pos(shown_prev, 0)) / DT
	if end in ["nose", "wing_tip", "hard_landing"] and shown_cur.size() >= POSE:
		view.focus_wreck = view.spawn_wreck(UcakView.pose_tf(shown_cur, 0), vel)
		view.hero_hidden = true
	elif not bool(st.get("on_ground", false)) and end != "landed" and end != "off_runway":
		view.start_coast(vel)
	view.set_ghost(airfield.ghost(), Color(0.98, 0.57, 0.24, 0.75))
	var t := float(st.get("time", 0.0))
	if practice:
		_show_banner("Eğitim bütçesi bitti", "%d turun hepsi kullanıldı. En iyi beyin deneme uçuşunda: %s. Hazırsan sınava geç." % [airfield.budget(), _flight_summary(st)])
		_practice_wait = 2.5
		return
	if end == "finished":
		_show_banner("Rota bitti", "%s sn · %d nokta." % [UI.num(t), int(st.get("waypoints", 0))])
	elif end == "landed":
		_show_banner("İndi ve durdu", _flight_summary(st) + ".")
	else:
		_show_banner("Sınav bitti: %s" % String(st.get("end_label", UcakCharts.end_text(end))), _flight_summary(st) + ".")
	_end_wait = 2.5 if not args.get("replay", false) else 1e9


func _flight_summary(st: Dictionary) -> String:
	var end := String(st.get("end", ""))
	var t := float(st.get("time", 0.0))
	var label := String(st.get("end_label", ""))
	if label == "":
		label = UcakCharts.end_text(end)
	if landing:
		var sink = st.get("touchdown_sink", null)
		if sink == null:
			return "%s, %s sn, teker koymadı" % [label, UI.num(t)]
		return "%s, %s sn, teker koyma %s m/s" % [label, UI.num(t), UI.num(float(sink), 1)]
	return "%s, %d nokta, %s sn" % [label, int(st.get("waypoints", 0)), UI.num(t)]


func _budget_done() -> void:
	if practice:
		return
	_start_practice()


## Bütçe bitince en iyi beyin eğitim rotasında deneme uçuşu yapar (tekrar tekrar)
func _start_practice() -> void:
	practice = true
	updating = false
	view.drift = false
	airfield.exam_begin(1)
	_reset_display()
	_show_banner("Eğitim bütçesi bitti", "%d turun hepsi kullanıldı. Şimdi en iyi beyin bir deneme uçuşu yapıyor. Hazırsan sınava geç." % airfield.budget())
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
			print("FPS %d · %d uçak · kalite %s · kamera %s" % [Engine.get_frames_per_second(), _plane_count(), Ayarlar.quality, view.camera_name()])
	var sim_dt := 0.0
	if mode == "train":
		sim_dt = _process_train(delta)
	else:
		sim_dt = _process_flight(delta)
	_render(delta, sim_dt)
	if _frame % 2 == 0:
		_update_panels()
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.0:
			toast.visible = false


func _process_train(delta: float) -> float:
	if airfield.ff_running():
		var got: int = airfield.ff_poll()
		if user_ff:
			var st: PackedInt32Array = airfield.ff_status()
			if st.size() == 2:
				ff_label.text = "Hızlı ileri: %d / %d tur" % [st[0], st[1]]
				ff_bar.max_value = st[1]
				ff_bar.value = st[0]
		if got > 0:
			_after_rounds(got)
			if user_ff:
				_offer_replay()
		if not airfield.ff_running():
			step_in_round = 0
			if user_ff:
				user_ff = false
				ff_panel.visible = false
				view.drift = false
				_end_replay()
				if args.has("then"):
					var then: String = args["then"]
					args.erase("then")
					if then == "result":
						# Test kısayolu: sınav uçuşunu izlemeden doğrudan sonuç
						airfield.exam_begin(0)
						_finish_exam()
						return 0.0
					if then == "exam":
						_go_exam()
						return 0.0
				if airfield.training_finished():
					_start_practice()
				else:
					_reset_display()
			else:
				updating = false
				_push_current()
				if _ff_pending:
					_ff_pending = false
					_fast_forward()
		if user_ff:
			return _process_replay(delta)
	var sim_dt := 0.0
	if practice:
		sim_dt = _process_flight(delta)
	else:
		sim_dt = _consume(delta)
		_produce()
		_observe_t += sim_dt
		if _observe_t >= 4.0:
			_observe_t = 0.0
			_observe()
	return sim_dt


# ------------------------------------------------------------------ Hızlı ileride tekrar

## Hızlı ileride yeni bir tur bitti: en yeni deneme uçuşunun yolu (ghost) sıradaki tekrar olur. Tekrar
## en az REPLAY_MIN_S sürmüşse ya da bittiyse hemen ona geçilir (turlar saniyede birkaç tane biter;
## her yenisinde baştan başlasa uçak hiç ilerleyemezdi).
func _offer_replay() -> void:
	var p: PackedVector3Array = airfield.ghost()
	if p.size() < 2:
		return
	var lr = JSON.parse_string(airfield.last_round_json())
	_pending_path = p
	_pending_round = int(lr.get("round", 0)) if lr is Dictionary else 0
	_pending_end = String(lr.get("eval", {}).get("end", "")) if lr is Dictionary else ""
	if replay_path.size() < 2 or replay_wall >= REPLAY_MIN_S or replay_over:
		_start_replay()


func _start_replay() -> void:
	if _pending_path.size() < 2:
		return
	replay_path = _pending_path
	replay_round = _pending_round
	replay_end = _pending_end
	_pending_path = PackedVector3Array()
	replay_t = 0.0
	replay_wall = 0.0
	replay_hold = 0.0
	replay_reached = 0
	replay_over = false
	_replay_bank = 0.0
	var d := replay_path[1] - replay_path[0]
	_replay_fwd = d.normalized() if d.length() > 0.01 else rw_dir
	_replay_ground = replay_path[0].y < rest_h + 0.35
	view.hero_hidden = false
	view.focus_wreck = {}
	view.coast = false
	view.drift = false
	view._cam_ready = false
	sel = 0
	shown_cur = _replay_pose(0.0, 0.0)
	shown_prev = shown_cur


## Hızlı ileri bitti: tekrar biter, eğitimin uçakları geri gelir
func _end_replay() -> void:
	replay_path = PackedVector3Array()
	_pending_path = PackedVector3Array()
	replay_over = false
	view.hero_hidden = false
	view.focus_wreck = {}
	view.coast = false
	view._cam_ready = false
	_sel_reset = true
	ff_panel_text(false)


## Tekrarın bir karesi: yol boyunca gerçek zamanlı (hız düğmeleriyle), bitişte kaza ya da süzülme,
## kısa bir bekleme, sonra en yeni deneme uçuşu (yoksa aynısı) baştan
func _process_replay(delta: float) -> float:
	if replay_path.size() < 2:
		# Henüz deneme uçuşu yok: uçaklar durur, kamera yavaşça döner
		view.drift = true
		return 0.0
	ff_panel_text(true)
	var dt := delta * speed
	var dur := (replay_path.size() - 1) * 0.2
	replay_wall += delta
	if not replay_over:
		replay_t = minf(replay_t + dt, dur)
		var pose := _replay_pose(replay_t, dt)
		shown_cur = pose
		shown_prev = pose
		var ground := pose[15] > 0.5
		if ground and not _replay_ground and _replay_vel.y < -0.3:
			view.touchdown_fx(UcakView.pose_tf(pose, 0), -_replay_vel.y)
		_replay_ground = ground
		if replay_t >= dur - 1e-4:
			replay_over = true
			replay_hold = 2.0
			_replay_finish()
		elif _pending_path.size() >= 2 and replay_wall >= REPLAY_MIN_S:
			_start_replay()
	else:
		replay_hold -= delta
		if replay_hold <= 0.0:
			if _pending_path.size() < 2:
				_pending_path = replay_path
				_pending_round = replay_round
				_pending_end = replay_end
			_start_replay()
	return dt


## Tekrar edilen uçuşun sonu: kazaysa enkaz ve duman, havada bittiyse uçak süzülerek uzaklaşır
func _replay_finish() -> void:
	var tf := UcakView.pose_tf(shown_cur, 0)
	if replay_end in ["nose", "wing_tip", "hard_landing"]:
		view.focus_wreck = view.spawn_wreck(tf, _replay_vel)
		view.hero_hidden = true
	elif shown_cur[15] < 0.5 and replay_end != "landed" and replay_end != "off_runway":
		view.start_coast(_replay_vel)


## Deneme uçuşunun yolundan uçağın pozu: yol 0,2 sn'de bir nokta; yön yolun teğetinden, yatış dönüş
## hızından (koordineli dönüş: tan φ = v·ω/g), yunuslama tırmanma açısından. Kumandalar ortada.
func _replay_pose(t: float, dt: float) -> PackedFloat32Array:
	var n := replay_path.size()
	var f := clampf(t / 0.2, 0.0, float(n - 1) - 0.0001)
	var i := int(f)
	var u := f - float(i)
	var i1 := mini(i + 1, n - 1)
	var p := replay_path[i].lerp(replay_path[i1], u)
	var tan := replay_path[mini(i + 2, n - 1)] - replay_path[maxi(i - 1, 0)]
	if tan.length() > 0.3:
		var k := 1.0 - exp(-dt * 6.0) if dt > 0.0 else 1.0
		_replay_fwd = _replay_fwd.lerp(tan.normalized(), k).normalized()
	var seg := replay_path[i1] - replay_path[i]
	_replay_vel = seg / 0.2
	var prev_seg := replay_path[i] - replay_path[maxi(i - 1, 0)]
	var h1 := atan2(-seg.z, seg.x)
	var h0 := atan2(-prev_seg.z, prev_seg.x) if prev_seg.length() > 0.05 else h1
	var turn := wrapf(h1 - h0, -PI, PI) / 0.2
	var ground := p.y < rest_h + 0.35
	var v := Vector2(_replay_vel.x, _replay_vel.z).length()
	var bank := 0.0 if ground or seg.length() < 0.05 else clampf(atan(v * turn / 9.81), -1.1, 1.1)
	if dt > 0.0:
		_replay_bank = lerpf(_replay_bank, bank, 1.0 - exp(-dt * 3.0))
	var fwd := _replay_fwd
	var up0 := (Vector3.UP - fwd * fwd.dot(Vector3.UP)).normalized()
	# Sola dönüşte (+) sol kanat aşağı: yukarı yönü uçağın soluna yatar
	var up := up0.rotated(fwd, -_replay_bank)
	if not wps.is_empty():
		var nxt: Vector3 = wps[replay_reached % wps.size()]
		if p.distance_to(nxt) <= float(route.get("radius", 40.0)):
			replay_reached += 1
	var eng := 0.0 if replay_over and replay_end in ["nose", "wing_tip", "hard_landing"] else 0.75
	return PackedFloat32Array([p.x, p.y, p.z, fwd.x, fwd.y, fwd.z, up.x, up.y, up.z, 1.0, eng,
		float(replay_reached), 0.0, 0.0, 0.0, 1.0 if ground else 0.0])


## Hızlı ileri panelinin metni: tekrar oynarken panel altta, uçağı kapatmaz
func ff_panel_text(replaying: bool) -> void:
	if ff_note == null:
		return
	ff_note.text = "Uçaklar arka planda uçuyor, beyin her turda güncelleniyor. Görüntüde en yeni deneme uçuşu (%d. tur) tekrar oynatılıyor." % replay_round if replaying else "Görüntüsüz eğitiliyor: uçaklar arka planda uçuyor, beyin her turda güncelleniyor. Her tur bütçeden düşer."


## Tek uçaklı uçuş (sınav, tekrar izleme ya da bütçe sonrası deneme)
func _process_flight(delta: float) -> float:
	# Sınavda arka planda kalmış bir güncelleme varsa bitmesini al (yoksa adım üretilemez); eğitimde ve
	# bütçe sonrası denemede bunu _process_train yapar
	if mode != "train" and airfield.ff_running():
		airfield.ff_poll()
		return 0.0
	if _flight_over and queue.is_empty():
		if practice:
			_practice_wait -= delta
			if _practice_wait <= 0.0:
				airfield.exam_begin(1)
				_reset_display()
			return delta * maxf(speed, 1.0)
		if _end_wait > 0.0:
			_end_wait -= delta
			if _end_wait <= 0.0:
				_finish_exam()
		return delta * maxf(speed, 1.0)
	var sim_dt := _consume(delta)
	_produce()
	_ghost_t += delta
	if _ghost_t > 0.25 and not _flight_over:
		_ghost_t = 0.0
		view.set_ghost(airfield.ghost(), Color(0.98, 0.57, 0.24, 0.75))
	return sim_dt


func _render(delta: float, sim_dt: float) -> void:
	var n := _plane_count()
	if n == 0:
		return
	_pick_sel(n)
	var alpha := clampf(acc, 0.0, 1.0)
	var wind := Vector3.ZERO
	if not airfield.ff_running():
		var w: PackedFloat32Array = airfield.wind(sel)
		if w.size() == 3:
			wind = Vector3(w[0], w[1], w[2])
	var next := int(shown_cur[sel * POSE + 11]) % maxi(wps.size(), 1) if not wps.is_empty() else -1
	view.update_view(shown_prev, shown_cur, alpha, sel, next, wind, sim_dt, delta)


func _pick_sel(n: int) -> void:
	if mode != "train" or practice:
		sel = 0
		return
	sel = clampi(sel, 0, n - 1)
	if follow_leader:
		var lead := _leader(n)
		var margin := 1e9 if landing else 1500.0
		if lead != sel and (_sel_reset or _score(lead) > _score(sel) + margin):
			sel = lead
	_sel_reset = false


# ------------------------------------------------------------------ paneller

## Hızlı ileride tekrar oynatılan deneme uçuşunun göstergeleri (yoldan; motor gücü kayıtlı değil)
func _update_replay_panels() -> void:
	var iv := _instrument_values(0, {}, _replay_vel)
	iv["engine"] = -1.0
	iv["sink"] = null
	pfd.values = iv
	pfd.queue_redraw()
	sel_label.text = "Hızlı ileri · en yeni deneme uçuşu (%d. tur) · tekrar" % replay_round
	var line := "%s sn · %s m/s · %s m irtifa" % [UI.num(replay_t, 1), UI.num(_replay_vel.length(), 0), UI.num(float(iv["altitude"]), 0)]
	if landing:
		line = "nişana %s m · %s" % [UI.num(float(iv["aim_dist"]), 0), line]
	else:
		line = "%d nokta · %s" % [replay_reached, line]
	if replay_over:
		line += "\n" + UcakCharts.end_text(replay_end)
	sel_info.text = line
	pfd_note.text = "Göstergeler deneme uçuşunun kaydından hesaplanıyor (motor gücü kayıtlı değil)."
	infl_label.text = "Hızlı ileri: beyin arka planda eğitiliyor; burada en yeni deneme uçuşunu görüyorsun. Eğitim bitince beynin canlı kararları geri gelir."


## İzlenen uçağın göstergeleri, gösterilen pozlardan (3D görünümle aynı an). `vel_override`: hız
## dışarıdan (Hızlı ileride tekrar)
func _instrument_values(k: int, st: Dictionary, vel_override: Vector3 = Vector3.INF) -> Dictionary:
	var pos := _pos(shown_cur, k)
	var fwd := Vector3(shown_cur[k + 3], shown_cur[k + 4], shown_cur[k + 5])
	var up := Vector3(shown_cur[k + 6], shown_cur[k + 7], shown_cur[k + 8])
	var right := fwd.cross(up)
	var vel := Vector3.ZERO
	if vel_override != Vector3.INF:
		vel = vel_override
	elif shown_prev.size() == shown_cur.size():
		var pv := _pos(shown_prev, k)
		if pv.distance_to(pos) < 30.0:
			vel = (pos - pv) / DT
	var wind := Vector3.ZERO
	if not airfield.ff_running():
		var w: PackedFloat32Array = airfield.wind(sel)
		if w.size() == 3:
			wind = Vector3(w[0], w[1], w[2])
	var v := {
		"airspeed": (vel - wind).length(),
		"altitude": maxf(pos.y - rest_h, 0.0),
		"vs": vel.y,
		"pitch": rad_to_deg(asin(clampf(fwd.y, -1.0, 1.0))),
		"roll": rad_to_deg(atan2(-right.y, up.y)),
		"heading": fposmod(90.0 - rad_to_deg(atan2(-fwd.z, fwd.x)), 360.0),
		"engine": shown_cur[k + 10],
		"on_ground": shown_cur[k + 15] > 0.5,
		"stalled": bool(st.get("stalled", false)) and shown_cur[k + 15] < 0.5,
	}
	var tg := _target(shown_cur, k)
	var d := tg - pos
	var yaw_p := atan2(-fwd.z, fwd.x)
	var yaw_t := atan2(-d.z, d.x)
	v["target_bearing"] = wrapf(rad_to_deg(yaw_p - yaw_t), -180.0, 180.0)
	v["target_dist"] = d.length()
	if landing:
		var rel := pos - rw_start
		var along := rel.dot(rw_dir)
		var ad := aim_m - along
		v["glide_err"] = (pos.y - rest_h) - maxf(ad, 0.0) * tan(deg_to_rad(glide))
		v["centerline"] = rel.dot(rw_left)
		v["aim_dist"] = ad
		v["target_name"] = "nişan noktasına"
		v["sink"] = st.get("touchdown_sink", null)
	else:
		v["target_name"] = "%d. noktaya" % (int(shown_cur[k + 11]) % maxi(wps.size(), 1) + 1)
	if not landing:
		v.erase("sink")
	v["vel"] = vel
	return v


func _update_panels() -> void:
	var n := _plane_count()
	if n == 0:
		return
	if airfield.ff_running():
		if user_ff and replay_path.size() >= 2:
			_update_replay_panels()
		return
	var k := sel * POSE
	var st = JSON.parse_string(airfield.plane_state_json(sel))
	if not st is Dictionary:
		st = {}
	var iv := _instrument_values(k, st)
	var t := float(ep_steps[sel]) * DT if sel < ep_steps.size() and mode == "train" and not practice else float(st.get("time", 0.0))
	var spd := (iv["vel"] as Vector3).length()
	var line := ""
	if landing:
		var ge := float(iv["glide_err"])
		var gtxt := "süzülüş yolunda" if absf(ge) < 3.0 else ("süzülüş yolunun %s m %s" % [UI.num(absf(ge), 0), "üstünde" if ge > 0.0 else "altında"])
		if bool(iv["on_ground"]):
			gtxt = "pistte" if absf(float(iv["centerline"])) < rw_len else "yerde"
		line = "nişana %s m · %s\n%s sn · %s m/s · %s m irtifa" % [UI.num(float(iv["aim_dist"]), 0), gtxt, UI.num(t, 1), UI.num(spd, 0), UI.num(float(iv["altitude"]), 0)]
	else:
		var reached := int(shown_cur[k + 11])
		line = "%s gidiyor · %d nokta\n%s sn · %s m/s · %s m irtifa" % [String(iv["target_name"]), reached, UI.num(t, 1), UI.num(spd, 0), UI.num(float(iv["altitude"]), 0)]
		if bool(iv["on_ground"]):
			line += " · yerde"
	if _flight_over and String(st.get("end", "")) != "":
		line = _flight_summary(st)
	if mode == "train" and not practice:
		sel_label.text = "İzlenen: uçak %d%s" % [sel + 1, " · öndeki" if sel == _leader(n) else ""]
		sel_info.text = line + " · %d uçak" % n
	elif practice:
		sel_label.text = "Deneme uçuşu · en iyi beyin"
		sel_info.text = line
	else:
		sel_label.text = "Sınav uçuşu" if not args.get("replay", false) else "Sınav uçuşu · tekrar"
		sel_info.text = line
	# Göstergeler
	pfd.values = iv
	pfd.queue_redraw()
	var note := "Pusula: %s %s m" % [String(iv["target_name"]), UI.num(float(iv["target_dist"]), 0)]
	var ws := float(st.get("wind_speed", 0.0))
	if ws > 0.3:
		note += " · rüzgâr %s m/s (uçak ölçmez, savrulunca anlar)" % UI.num(ws, 1)
	pfd_note.text = note
	# Beynin kararı
	var act: PackedFloat32Array = airfield.action(sel)
	brain.action = act
	brain.engine = shown_cur[k + 10]
	brain.on_ground = bool(iv["on_ground"])
	brain.layers = airfield.brain_layers()
	brain.acts = airfield.brain_activations(sel)
	brain.queue_redraw()
	infl_label.text = _describe(act, iv)
	if _frame % 10 == 0:
		if mode == "train" and not practice:
			sigma_label.text = "Keşif gürültüsü σ = %s: eğitimde beyin her karara bu kadar rastgelelik katar, öğrendikçe azaltır." % UI.num(airfield.exploration(), 2)
		else:
			sigma_label.text = "Keşif gürültüsü yok: beyin her durumda en iyi bildiği kararı verir."
	if mode == "train" and reward_rows != null and _frame % 6 == 0 and not practice:
		_update_reward()
	if mode == "train":
		_refresh_top()


## Beynin şu anki kararını sözle anlatır
func _describe(act: PackedFloat32Array, iv: Dictionary) -> String:
	if act.size() < 4:
		return ""
	var parts: Array = []
	var thr := 0.5 * (act[3] + 1.0)
	if thr > 0.8:
		parts.append("tam gaza yakın")
	elif thr < 0.2:
		parts.append("gazı kısmış" + (", tekerlekleri frenliyor" if landing and bool(iv.get("on_ground", false)) and act[3] < -0.2 else ""))
	else:
		parts.append("gaz %%%d" % int(round(thr * 100)))
	if act[0] > 0.25:
		parts.append("burnu kaldırıyor")
	elif act[0] < -0.25:
		parts.append("burnu indiriyor")
	if act[1] > 0.25:
		parts.append("sağa yatıyor")
	elif act[1] < -0.25:
		parts.append("sola yatıyor")
	if act[2] > 0.3:
		parts.append("burnu sağa çeviriyor")
	elif act[2] < -0.3:
		parts.append("burnu sola çeviriyor")
	return "Şu an: " + ", ".join(parts) + "."


## Seviyenin yıldız koşullarında "rounds" (sınava girilene dek eğitilen tur, en çok N): N ve yıldızın sırası
## (kesif.gd; Uzay Üssü'ndeki gibi)
func _find_round_goal() -> void:
	var rg := Kesif.round_goal(def)
	_round_goal = int(rg[0])
	_round_goal_star = int(rg[1])


func _refresh_top() -> void:
	if round_label == null:
		return
	var g: int = airfield.generation()
	var b: int = airfield.budget()
	round_label.text = "Tur %d / %d" % [mini(g + (0 if airfield.training_finished() else 1), b), b]
	Kesif.round_goal_label(round_label, g, _round_goal, _round_goal_star)
	if practice or airfield.training_finished():
		time_label.text = "bütçe bitti"
	elif updating:
		time_label.text = "beyin güncelleniyor…"
	else:
		time_label.text = "bu tur: %s / 5,1 sn deneyim" % UI.num(step_in_round * DT, 1)
	if exam_btn != null:
		exam_btn.disabled = g < 1
		exam_btn.tooltip_text = "" if g >= 1 else "Önce en az bir tur eğit."
	if ff_btn != null:
		ff_btn.disabled = g >= b or user_ff or practice


func _reward_labels() -> void:
	var ti = JSON.parse_string(airfield.term_info_json())
	term_info = ti if ti is Array else []
	term_names.clear()
	var labels := {}
	# Düzenlenmiş kodun kaydırıcıları ve satırları (odul_editoru.gd); yoksa kartın dosyası
	var params = OdulEditoru.setup_params(airfield, _setup)
	if params is Array:
		for p in params:
			labels[String(p["name"])] = String(p["label"])
	var src: PackedStringArray = OdulEditoru.setup_source(airfield, _setup).split("\n")
	for t in term_info:
		var lab := String(t["label"]).strip_edges()
		var key := lab.split(" ")[0]
		var name := ""
		if labels.has(key):
			name = labels[key]
		else:
			var line := int(t.get("line", 0))
			var ctx := src[line - 2].to_lower() if line >= 2 and line - 2 < src.size() else ""
			if ctx.contains("crashed"):
				name = "Kaza cezası"
			elif ctx.contains("waypoint_reached"):
				name = "Rota noktasına varış"
			elif ctx.contains("touchdown"):
				name = "Teker koyma"
			elif ctx.contains("landed"):
				name = "Pistte durma"
			else:
				name = lab
		var cut := name.find(" (")
		if cut > 0:
			name = name.substr(0, cut)
		term_names.append(name)


func _update_reward() -> void:
	if term_info.is_empty():
		_reward_labels()
	var vals: PackedFloat32Array = airfield.term_values(sel)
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
		var digits := 1 if absf(v) < 10.0 else 0
		row.add_child(UI.label(("+" if v > 0.0 else "") + UI.num(v, digits), 15, UI.GREEN if v > 0.0 else (UI.RED if v < 0.0 else UI.MUTED), true))
		reward_rows.add_child(row)
	reward_rows.add_child(HSeparator.new())
	var tr := UI.hbox(8)
	var tl := UI.label("Bu denemede toplam", 14, UI.TEXT, true)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.add_child(tl)
	tr.add_child(UI.label(UI.num(total, 1), 16, UI.ORANGE_L, true))
	reward_rows.add_child(tr)
	reward_rows.add_child(UI.para("Beyin, toplam ödülü artıran hareketleri güçlendirir.", 12, UI.DIM))


# ------------------------------------------------------------------ anlatıcı

## Biten turlar: grafik, anlatıcı, hayalet ve bildirim
func _after_rounds(count: int) -> void:
	var hist = JSON.parse_string(airfield.history_json())
	if not hist is Array:
		return
	if chart != null:
		chart.rounds = hist
		chart.queue_redraw()
	for j in range(maxi(0, hist.size() - count), hist.size()):
		var r: Dictionary = hist[j]
		var text := _narrate(r)
		var sc := float(r.get("eval", {}).get("score", 0.0))
		if sc > _best_score + 0.01 and j > 0:
			text += " [color=#facc15]Yeni en iyi![/color]"
		_best_score = maxf(_best_score, sc)
		if j == hist.size() - 1 and not user_ff and not _round_ends.is_empty():
			text += " " + _swarm_text(_round_ends)
		lines.append("[b]%d. tur:[/b] %s" % [int(r["round"]), text])
		if j == hist.size() - 1 and count > 0 and not user_ff:
			toast_label.text = "%d. tur bitti · beyin güncellendi · deneme uçuşu: %s" % [int(r["round"]), _short(r)]
			toast.visible = true
			_toast_t = 2.6
	_hack_check(hist)
	if count > 0:
		_round_ends.clear()
	_show_lines()
	if count > 0 or hist.size() > 0:
		view.set_ghost(airfield.ghost())
	_refresh_top()


## Ödül hackleme uyarısı (bir kez): son ~10 turun ortalama ödülü eğitimin başındakinden belirgin
## biçimde yüksek ama deneme uçuşu hedefe yaklaşmadı (rotada varılan nokta, inişte pistte durmak)
func _hack_check(hist: Array) -> void:
	if _hack_said or mode != "train" or hist.size() < 10:
		return
	var rw: Array = []
	var gl: Array = []
	for r in hist:
		var e: Dictionary = r.get("eval", {})
		var end := String(e.get("end", ""))
		rw.append(float(r.get("mean_return", 0.0)))
		if landing:
			gl.append(1.0 if end == "landed" else (0.5 if e.get("touchdown_sink", null) != null else 0.0))
		else:
			gl.append(float(e.get("waypoints", 0)) + (1.0 if end == "finished" else 0.0))
	var full := 1.0
	if not landing:
		full = float(finish_wp if finish_wp > 0 else route.get("waypoints", []).size()) + 1.0
	if Kesif.reward_hacking(rw, gl, full, int(airfield.budget())):
		_hack_said = true
		lines.append(Kesif.hack_line())
		if hack_note != null:
			hack_note.visible = true


func _show_lines() -> void:
	if narrator != null:
		narrator.text = "\n".join(lines.slice(maxi(0, lines.size() - 40)))
		_snap_narrator.call_deferred()


## Anlatıcıda en yeni satırlar, sığdığı kadar ve bütün olarak: üstten tam paragraflar atılır (kaydırma
## içeriğin sonunu geçemediği için satır sınırına kaydırmak üstte yarım satır bırakırdı)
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


## Sürünün bu turdaki bitişleri (çekirdeğin bitiş kodlarından)
func _swarm_text(ends: Dictionary) -> String:
	var c := func(code: int) -> int: return int(ends.get(code, 0))
	var parts: Array = []
	var crash: int = c.call(1) + c.call(2) + c.call(3)
	if crash > 0:
		var kinds: Array = []
		for item in [[1, "burun"], [2, "kanat ucu"], [3, "sert iniş"]]:
			if c.call(item[0]) > 0:
				kinds.append("%d %s" % [c.call(item[0]), item[1]])
		parts.append("%d kaza (%s)" % [crash, ", ".join(kinds)])
	if c.call(5) > 0:
		parts.append("%d pist dışı" % c.call(5))
	if c.call(4) > 0:
		parts.append("%d kayboldu" % c.call(4))
	if c.call(7) > 0:
		parts.append("%d rotayı bitirdi" % c.call(7))
	if c.call(8) > 0:
		parts.append("%d indi ve durdu" % c.call(8))
	if c.call(6) > 0:
		parts.append("%d süre doldu" % c.call(6))
	if parts.is_empty():
		return ""
	return "[color=#9fb0c2]Sürüde bu tur: %s.[/color]" % ", ".join(parts)


func _short(r: Dictionary) -> String:
	var e: Dictionary = r.get("eval", {})
	var end := String(e.get("end", ""))
	var stars := UcakCharts.stars_of(e, def.get("goals", {}), _setup)
	var st := " · " + "★".repeat(stars) if stars > 0 else ""
	if landing:
		if e.get("touchdown_sink", null) != null:
			return "%s, teker koyma %s m/s%s" % [UcakCharts.END_SHORT.get(end, end), UI.num(float(e["touchdown_sink"]), 1), st]
		return "%s%s" % [UcakCharts.END_SHORT.get(end, end), st]
	if end == "finished":
		return "bitirdi, %s sn%s" % [UI.num(float(e.get("time_s", 0.0))), st]
	return "%d nokta, %s%s" % [int(e.get("waypoints", 0)), UcakCharts.END_SHORT.get(end, end), st]


## Bir turun deneme uçuşu için anlatıcı cümlesi
func _narrate(r: Dictionary) -> String:
	var e: Dictionary = r.get("eval", {})
	var end := String(e.get("end", ""))
	var t := float(e.get("time_s", 0.0))
	var out := ""
	if landing:
		var sink = e.get("touchdown_sink", null)
		if sink == null:
			if end == "timeout":
				out = "Deneme uçuşu %s sn boyunca hiç teker koymadı." % UI.num(t)
			else:
				out = "Deneme uçuşu teker koymadan %s (%s sn)." % [UcakCharts.end_text(end), UI.num(t)]
		else:
			var td := float(e.get("touchdown_s", t))
			var dd := float(e.get("touchdown_along", 0.0)) - float(e.get("aim_m", aim_m))
			out = "Deneme uçuşu %s sn'de teker koydu: %s m/s alçalma, nişanın %d m %s, eksenden %s m." % [UI.num(td), UI.num(float(sink), 1), int(round(absf(dd))), "ötesinde" if dd > 0.0 else "önünde", UI.num(float(e.get("touchdown_offset", 0.0)), 0)]
			var nominal := float(route["landing"].get("start_dist", 1000.0)) / float(route["landing"].get("speed", 33.0))
			if td < nominal * 0.72:
				out += " Acele etti: süzülüş hızıyla yaklaşma yaklaşık %s sn sürerdi." % UI.num(nominal, 0)
			if end == "landed":
				out += " Pistte durdu!"
			elif end != "":
				out += " Sonra %s." % UcakCharts.end_text(end)
	else:
		var lo = e.get("liftoff_s", null)
		var la = e.get("liftoff_along", null)
		var wp := int(e.get("waypoints", 0))
		if end == "finished":
			out = "Deneme uçuşu rotayı %s sn'de bitirdi!" % UI.num(t)
		elif lo == null:
			var travel := float(e.get("travel_m", 0.0))
			if travel < 60.0:
				out = "Deneme uçuşunda uçak pistin başında bekledi."
			else:
				out = "Deneme uçuşu hiç havalanmadı: yerde %d m taksi yaptı." % int(round(travel))
		else:
			if la != null and float(la) > float(e.get("runway_m", rw_len)):
				out = "Deneme uçuşu pistin sonunu geçip çimde havalandı"
			else:
				out = "Deneme uçuşu %s sn'de havalandı" % UI.num(float(lo))
			out += "; %s" % ("hiçbir noktaya varamadı" if wp == 0 else "%d noktaya vardı" % wp)
			if float(e.get("max_alt", 0.0)) > top_wp + 60.0:
				out += ", %d m'ye tırmandı" % int(round(float(e.get("max_alt", 0.0))))
			out += ", sonra %s (%s sn)." % [UcakCharts.end_text(end), UI.num(t)]
	out += " Ortalama ödül %s." % UI.num(float(r.get("mean_return", 0.0)))
	return out


## Sürüye bakıp dikkat çeken bir davranışı anlatır (aynı gözlem en erken 40 sn sonra tekrarlanır).
## Anlatıcı davranışı söyler, nedenini değil: teşhis oyuncunun (kesif.gd).
func _observe() -> void:
	var n := _plane_count()
	if n == 0 or shown_prev.size() != shown_cur.size():
		return
	var counts := {"taxi": 0, "idle": 0, "climb": 0, "rush": 0, "high": 0, "overrun": 0}
	for i in n:
		var k := i * POSE
		var p := _pos(shown_cur, k)
		var v := (p - _pos(shown_prev, k)) / DT
		if v.length() > 120.0:
			continue
		var gs := Vector2(v.x, v.z).length()
		var ground := shown_cur[k + 15] > 0.5
		var along := (p - rw_start).dot(rw_dir)
		if landing:
			var ad := aim_m - along
			var ge := (p.y - rest_h) - maxf(ad, 0.0) * tan(deg_to_rad(glide))
			if not ground and v.length() > 42.0:
				counts["rush"] += 1
			if not ground and ge > 25.0 and ad < 400.0:
				counts["high"] += 1
			if ground and along > rw_len - 200.0 and gs > 15.0:
				counts["overrun"] += 1
		else:
			if ground and gs > 12.0 and along > rw_len * 0.6:
				counts["taxi"] += 1
			if ground and gs < 1.5 and i < ep_steps.size() and ep_steps[i] > 100:
				counts["idle"] += 1
			if not ground and p.y - rest_h > top_wp + 80.0:
				counts["climb"] += 1
	var texts := {
		"taxi": "Uçakların bir kısmı (%d / %d) havalanmadan pistin sonuna doğru hızla gidiyor: yerde kalıyorlar.",
		"idle": "Uçakların bir kısmı (%d / %d) pistin başında bekliyor, hiç kıpırdamıyor.",
		"climb": "Uçakların bir kısmı (%d / %d) en yüksek rota noktasının çok üstüne tırmandı ve yükselmeye devam ediyor.",
		"rush": "Uçakların bir kısmı (%d / %d) 42 m/s'den hızlı yaklaşıyor (yaklaşma hızı 33 m/s): acele ediyorlar.",
		"high": "Uçakların bir kısmı (%d / %d) piste yakınken süzülüş yolunun çok üstünde: inmeyi geciktiriyorlar.",
		"overrun": "Uçakların bir kısmı (%d / %d) pistte hızla pistin sonuna doğru gidiyor, duramıyorlar.",
	}
	# Son gözlemden beri biten denemeler (çekirdeğin bitiş kodları): oranları sürünün kendisine göre
	var ended := 0
	for code in _obs_ends:
		ended += int(_obs_ends[code])
	var ends_texts := {
		"e_wing": [2, "Biten denemelerin çoğu (%d / %d) kanat ucunun yere değmesiyle bitiyor: uçaklar yere yakınken yatıyor."],
		"e_nose": [1, "Biten denemelerin çoğu (%d / %d) burnun yere vurmasıyla bitiyor."],
		"e_hard": [3, "Biten denemelerin bir kısmı (%d / %d) sert inişle bitiyor: uçaklar yere hızla alçalarak değiyor."],
		"e_off": [5, "Biten denemelerin bir kısmı (%d / %d) pistin dışına teker koyarak bitiyor."],
		"e_lost": [4, "Biten denemelerin bir kısmı (%d / %d) rotadan uzaklaşarak bitiyor: uçaklar noktayı ıskalayıp uçup gidiyor."],
		"e_landed": [8, "Biten denemelerin bir kısmı (%d / %d) artık pistte durarak bitiyor: iniş oturuyor."],
		"e_finished": [7, "Biten denemelerin bir kısmı (%d / %d) rotayı bitirerek bitiyor."],
	}
	var best := ""
	var best_c := 0
	var best_of := n
	var best_ratio := 0.0
	for key in counts:
		var c: int = counts[key]
		if c >= maxi(3, int(n * 0.2)) and float(c) / n > best_ratio and float(_remark_cool.get(key, -1e9)) < _sim_clock() - 40.0:
			best = key
			best_c = c
			best_of = n
			best_ratio = float(c) / n
	if ended >= 4:
		for key in ends_texts:
			var c := int(_obs_ends.get(int(ends_texts[key][0]), 0))
			var need := 0.5 if key in ["e_wing", "e_nose"] else 0.3
			if c >= 3 and float(c) / ended >= need and float(c) / ended > best_ratio and float(_remark_cool.get(key, -1e9)) < _sim_clock() - 40.0:
				best = key
				best_c = c
				best_of = ended
				best_ratio = float(c) / ended
	_obs_ends.clear()
	if best == "":
		return
	_remark_cool[best] = _sim_clock()
	var txt: String = String(texts[best]) if texts.has(best) else String(ends_texts[best][1])
	lines.append("[color=#7dd3fc]Gözlem:[/color] " + txt % [best_c, best_of])
	_show_lines()


func _sim_clock() -> float:
	return airfield.generation() * ROLLOUT * DT + step_in_round * DT


# ------------------------------------------------------------------ ekran görüntüleri

## --kamera-turu=/klasör: ısınma bittikten sonra her kameradan bir görüntü alır ve kapanır
func _camera_tour(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	while user_ff or airfield.ff_running():
		await get_tree().process_frame
	await get_tree().create_timer(float(app.opts.get("tur-bekle", "6"))).timeout
	for i in UcakView.CAM_NAMES.size():
		view.set_camera(i)
		cam_btn.text = "Kamera: " + view.camera_name()
		await get_tree().create_timer(3.0).timeout
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if img != null:
			var name := "%s_%d_%s.png" % [app.level_id, i, String(view.camera_name()).replace(" ", "_").replace("ö", "o").replace("ü", "u")]
			img.save_png(dir.path_join(name))
			print("kamera turu: ", dir.path_join(name))
	get_tree().quit()
