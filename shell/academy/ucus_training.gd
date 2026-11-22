extends Control
## Uçuş Akademisi'nin eğitim ekranı (iki kip):
## - "train": pekiştirmeli öğrenme turları gerçek zamanlı (1× = gerçek zaman: saniyede 50 ortam
##   adımı, bir adım 0,02 sn) ya da Hızlı ileri; anlatıcı (ortalama ödül belirgin biçimde artıp deneme
##   uçuşu hedefe yaklaşmıyorsa bir kez "ödül hackleniyor olabilir" der; kesif.gd), deneme uçuşları
##   grafiği. Bir tur her drone için 128 adımdır (2,56 sn); turun sonunda beyin güncellenir ve
##   gürültüsüz bir deneme uçuşu yapılır.
##   Güncelleme arka planda yapılır (Hızlı ileri'nin iş parçacığıyla); görüntü bu sırada önceden
##   hesaplanmış adımlardan akmaya devam eder, böylece ekran takılmaz. Bütçe bitince en iyi beyin
##   deneme uçuşlarını tekrar tekrar uçar.
## - "exam": en iyi beynin sınav uçuşu (gerçek zamanlı), sonra sonuç ekranı. "replay": aynı uçuşu
##   yeniden izlemek (sonuç ekranından).
## Her kipte: 3D görünüm, drone'un gözü (uçuş bilgisayarı, pusula, pil, rüzgâr), beynin kararı.
## Rüzgâr: parkurun `wind`i sınavın rüzgârıdır; eğitimde rüzgâr, seviyenin eğitim rüzgârı varsa
## (`training_wind`) ve kurulumda "Eğitimde rüzgâr" açıksa esler. Gözdeki rüzgâr göstergesi ve sınavın
## alt başlığı ("sert rüzgârda") buna göre.

const UI := preload("res://academy/ui.gd")
const Kesif := preload("res://academy/kesif.gd")
const OdulEditoru := preload("res://academy/odul_editoru.gd")
const UcusView := preload("res://academy/ucus_view.gd")
const UcusCharts := preload("res://academy/ucus_charts.gd")
const Ayarlar := preload("res://academy/ayarlar.gd")

const SPEEDS := [[0.0, "Duraklat"], [0.5, "0,5×"], [1.0, "1×"], [2.0, "2×"], [4.0, "4×"]]
const STEPS_PER_S := 50.0
const DT := 0.02
## PPO: drone başına tur başına adım (çekirdekteki ROLLOUT_STEPS)
const ROLLOUT := 128
const FF_ROUNDS := 5
const POSE := 12

var app
var hangar
var mode := "train"
var args: Dictionary = {}
var def: Dictionary = {}
var course: Dictionary = {}
var speed := 1.0
var acc := 0.0
## Önceden hesaplanmış adımlar: her biri [pozlar, olaylar]
var queue: Array = []
var shown_prev := PackedFloat32Array()
var shown_cur := PackedFloat32Array()
## Üreticinin son iki pozu (kuyruğun sonu)
var head := PackedFloat32Array()
var head_prev := PackedFloat32Array()
## Her drone'un bu denemesinde geçen adım (zaman aşımını kazadan ayırmak için)
var ep_steps := PackedInt32Array()
var step_in_round := 0
## Turun sonu: beyin arka planda güncelleniyor
var updating := false
## Oyuncunun Hızlı ileri'si sürüyor
var user_ff := false
var _ff_pending := false
var solo_done := false
var sel := 0
var follow_leader := true
var _sel_reset := false
## Her drone'un yavaş (takılmış) geçirdiği süre: öndekini seçerken takılan drone geride sayılır
var slow_t := PackedFloat32Array()
var lines: Array = []
var _frame := 0
## Bütçe bitti: en iyi beyin deneme uçuşunda (tekrar tekrar)
var practice := false
var _practice_wait := 0.0
## Uçuş bitti (sınav ya da deneme): sonuç bandı ve bekleme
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
var _gates_total := 0
var _finish_gates := 0
var _reward_file := ""
## Eğitilen kurulum (ödülün düzenlenmiş kodu `reward_code` dahil)
var _setup: Dictionary = {}
## Eğitim uçuşları rüzgârlı mı (seviyenin eğitim rüzgârı ve kurulumda "Eğitimde rüzgâr"; bütçe bitince
## deneme uçuşu da bu havada)
var _train_wind := false

var view
var eye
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
var toast: PanelContainer
var toast_label: Label
var _toast_t := 0.0
var infl_label: Label


func open(a: Dictionary) -> void:
	args = a
	mode = a.get("mode", "train")
	hangar = app.hangar
	def = app.level_def(app.level_id)
	_find_round_goal()
	var lim: Dictionary = def["limits"]
	course = JSON.parse_string(hangar.course_json(mode == "exam"))
	_gates_total = course.get("gates", []).size()
	_finish_gates = _gates_total * maxi(int(def.get("finish_laps", 1)), 1)
	var su = JSON.parse_string(hangar.setup_json())
	_reward_file = String(su.get("reward", "")) if su is Dictionary else ""
	_setup = su if su is Dictionary else {}
	_train_wind = bool(course.get("training_wind", false)) and su is Dictionary and (bool(su.get("wind_training", false)) or bool(def.get("always_wind", false)))
	# Drone'un gözünde rüzgâr: sınavda sınavın rüzgârı; eğitimde o ya da eğitimin rüzgârı
	var windy := bool(course.get("wind", false)) or (mode == "train" and _train_wind)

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
		sub = "Sınav uçuşu: en iyi beyin, gürültüsüz" + (", sert rüzgârda" if bool(course.get("wind", false)) else "")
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
		b.custom_minimum_size = Vector2(58 if i > 0 else 92, 36)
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
	view = UcusView.new()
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
		tools.add_child(UI.button("◀", "", _prev_drone))
		var fl := UI.button("Öndekini izle", "Toggle", _toggle_follow)
		fl.toggle_mode = true
		fl.button_pressed = true
		tools.add_child(fl)
		tools.add_child(UI.button("▶", "", _next_drone))
	cam_btn = UI.button("Kamera: takip", "", _cycle_cam)
	tools.add_child(cam_btn)
	var gh := UI.button("Hayalet", "Toggle", _toggle_ghost)
	gh.toggle_mode = true
	gh.button_pressed = true
	gh.tooltip_text = "Son deneme uçuşunun yolu" if mode == "train" else "Uçuşun yolu"
	tools.add_child(gh)
	if int(lim.get("max_rays", 0)) > 0:
		var rb := UI.button("Işınlar", "Toggle", _toggle_rays)
		rb.toggle_mode = true
		rb.button_pressed = true
		tools.add_child(rb)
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
	ff_panel.custom_minimum_size = Vector2(420, 0)
	var fv := UI.vbox(10)
	ff_label = UI.label("", 18, UI.TEXT, true)
	fv.add_child(ff_label)
	ff_bar = ProgressBar.new()
	ff_bar.show_percentage = false
	ff_bar.custom_minimum_size.y = 8
	ff_bar.add_theme_stylebox_override("background", UI.box(Color("243142"), Color(0, 0, 0, 0), 4, 0, 0))
	ff_bar.add_theme_stylebox_override("fill", UI.box(UI.ORANGE, Color(0, 0, 0, 0), 4, 0, 0))
	fv.add_child(ff_bar)
	fv.add_child(UI.para("Görüntüsüz eğitiliyor. Her tur bütçeden düşer.", 13, UI.MUTED))
	ff_panel.add_child(fv)
	ff_panel.visible = false
	stack.add_child(ff_panel)
	UI.pin(ff_panel, "center")

	# Alt: anlatıcı ve deneme uçuşları
	if mode == "train":
		var under := UI.hbox(12)
		under.custom_minimum_size.y = 150
		var nc: Array = UI.card("ANLATICI", "", 6)
		nc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		narrator = UI.rich("", 15)
		narrator.fit_content = false
		narrator.scroll_active = true
		narrator.scroll_following = true
		narrator.size_flags_vertical = Control.SIZE_EXPAND_FILL
		nc[1].add_child(narrator)
		under.add_child(nc[0])
		var hover := _gates_total == 0
		var gc: Array = UI.card("DENEME UÇUŞLARI · " + ("HEDEFTE GEÇEN SÜRE" if hover else "GEÇİLEN KAPI"), "", 4)
		gc[0].custom_minimum_size.x = 430
		chart = UcusCharts.RoundChart.new()
		chart.budget = int(lim["rounds"])
		chart.hover = hover
		chart.full = maxi(_finish_gates, 1)
		chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
		gc[1].add_child(chart)
		var lg := UI.hbox(12)
		lg.add_child(UI.label("■ bitirdi" if not hover else "■ havada kaldı", 12, UI.GREEN if not hover else UI.SKY))
		lg.add_child(UI.label("■ çarptı", 12, UI.RED))
		if not hover:
			lg.add_child(UI.label("■ süre doldu", 12, UI.SKY))
		lg.add_child(UI.label("— eğitimdeki ortalama ödül", 12, UI.TEXT2))
		gc[1].add_child(lg)
		under.add_child(gc[0])
		left.add_child(under)

	# ---------------------------------------------------------------- sağ sütun
	var right := UI.vbox(12)
	right.custom_minimum_size.x = 440
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var ec: Array = UI.card("DRONE'UN GÖZÜ", "", 6)
	eye = UcusCharts.DroneEye.new()
	eye.windy = windy
	# Boyu DroneEye._ready'de (320 × 210); pil ve rüzgâr satırları bu boyun içinde (sağ sütun pencereye sığsın)
	ec[1].add_child(eye)
	right.add_child(ec[0])

	var bc: Array = UI.card("BEYNİN KARARI", "", 6)
	brain = UcusCharts.DroneBrain.new()
	brain.custom_minimum_size = Vector2(380, 230)
	bc[1].add_child(brain)
	infl_label = UI.para("", 13, UI.TEXT2)
	bc[1].add_child(infl_label)
	right.add_child(bc[0])

	if mode == "train":
		var rc: Array = UI.card("ÖDÜL · BU DENEME" + (" · DÜZENLENMİŞ KOD" if OdulEditoru.edited(_setup) else ""), "", 4)
		rc[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
		# Ödül hackleme uyarısı burada kalıcı (anlatıcıda bir kez söylenir)
		hack_note = Kesif.hack_note()
		rc[1].add_child(hack_note)
		reward_rows = UI.vbox(4)
		rc[1].add_child(reward_rows)
		right.add_child(rc[0])
	else:
		var xc: Array = UI.card("SINAVDA", "", 4)
		xc[1].add_child(UI.para("Sınava, eğitim boyunca deneme uçuşlarında en iyi sonucu alan beyin girer. Hakem yalnızca kapıları, süreyi ve kuralları izler; ödül yok, öğrenme yok.", 14))
		right.add_child(xc[0])

	view.build(def, course)
	_set_speed(clampi(int(app.opts.get("speed-index", "2")), 0, SPEEDS.size() - 1))
	for k in int(app.opts.get("cam", "0")):
		_cycle_cam()
	match mode:
		"train":
			_after_rounds(0)
			if int(args.get("warmup", 0)) > 0 and hangar.fast_forward(int(args["warmup"])):
				user_ff = true
				ff_panel.visible = true
			elif hangar.training_finished():
				_start_practice()
			else:
				_reset_display()
		_:
			hangar.exam_begin(0)
			_reset_display()
	_refresh_top()


# ------------------------------------------------------------------ düğmeler

## Başka ekrana geçerken: bu ekran kare sonunda silinene dek bir kez daha işlenmesin (yoksa turun
## sonundaki güncellemeyi arka planda yeniden başlatabilir; sınav ekranı onu beklerken takılırdı)
func _leave() -> void:
	set_process(false)
	_stop_background()


func _back() -> void:
	_leave()
	hangar.solo_end()
	if mode == "exam" and args.get("replay", false):
		app.go("result", {"report": args.get("report", {}), "path": args.get("path", PackedVector3Array()), "replay": true})
	else:
		app.go("garage")


func _stop_background() -> void:
	hangar.ff_cancel()
	while hangar.ff_running():
		hangar.ff_poll()
		OS.delay_msec(5)


func _set_speed(i: int) -> void:
	speed = SPEEDS[i][0]
	for k in speed_buttons.size():
		(speed_buttons[k] as Button).button_pressed = k == i


func _cycle_cam() -> void:
	view.cycle_camera()
	cam_btn.text = "Kamera: " + view.camera_name()


func _toggle_rays() -> void:
	view.show_rays = not view.show_rays


func _toggle_ghost() -> void:
	view.set_show_ghost(not view.show_ghost)


func _toggle_follow() -> void:
	follow_leader = not follow_leader


func _drone_count() -> int:
	return shown_cur.size() / POSE


func _prev_drone() -> void:
	follow_leader = false
	var n := _drone_count()
	if n > 0:
		sel = (sel - 1 + n) % n


func _next_drone() -> void:
	follow_leader = false
	var n := _drone_count()
	if n > 0:
		sel = (sel + 1) % n


func _fast_forward() -> void:
	if user_ff or practice or hangar.training_finished():
		return
	if updating:
		# Tur sonundaki güncelleme bitince başlar
		_ff_pending = true
		return
	banner.visible = false
	if hangar.fast_forward(FF_ROUNDS):
		user_ff = true
		ff_panel.visible = true
		_refresh_top()


func _go_exam() -> void:
	_stop_background()
	if hangar.generation() < 1:
		return
	_leave()
	hangar.solo_end()
	app.go("training", {"mode": "exam"})


## Sınavın sonucu: uçuş sürüyorsa görüntüsüz bitirilir; tekrar izlemede sonuca geri dönülür
func _finish_exam() -> void:
	if args.get("replay", false):
		_leave()
		hangar.solo_end()
		app.go("result", {"report": args.get("report", {}), "path": args.get("path", PackedVector3Array()), "replay": true})
		return
	var guard := 0
	while hangar.solo_step(250) and guard < 400:
		guard += 1
	var path: PackedVector3Array = hangar.ghost()
	var rep = JSON.parse_string(hangar.exam_report_json())
	hangar.solo_end()
	if rep is Dictionary and rep.has("stars"):
		app.record_result(app.level_id, rep)
		_leave()
		app.go("result", {"report": rep, "path": path})


# ------------------------------------------------------------------ adımlar ve görüntü

## Görüntüyü çekirdeğin şimdiki durumuna getirir (kuyruk boşalır)
func _reset_display() -> void:
	queue.clear()
	head = hangar.poses()
	head_prev = head
	shown_prev = head
	shown_cur = head
	acc = 0.0
	solo_done = false
	_flight_over = false
	var n := head.size() / POSE
	ep_steps.resize(n)
	for i in n:
		var st = JSON.parse_string(hangar.drone_state_json(i))
		ep_steps[i] = int(round(float(st.get("time", 0.0)) / DT)) if st is Dictionary else 0
	view.hero_hidden = false
	view.focus_wreck = {}
	view.settle = false
	if mode == "exam" or practice:
		view.set_ghost(PackedVector3Array(), Color(0.98, 0.57, 0.24, 0.75))


## Kuyruğa çekirdeğin son adımını ekler (sıçrayan drone'lar için olaylarla)
func _push_current() -> void:
	var p: PackedFloat32Array = hangar.poses()
	if p.is_empty():
		return
	var events := _detect(head, p)
	head_prev = head
	head = p
	queue.push_back([p, events])


## İki ardışık adım arasında: yeniden başlayan drone (kaza, zaman aşımı ya da bitiş) ve tek drone'lu
## uçuşun bitişi
func _detect(a: PackedFloat32Array, b: PackedFloat32Array) -> Array:
	var events: Array = []
	var n := b.size() / POSE
	if ep_steps.size() != n:
		ep_steps.resize(n)
		ep_steps.fill(0)
	if a.size() != b.size():
		return events
	var solo := mode == "exam" or practice
	var episode_s := float(def.get("episode_s", 30.0))
	for i in n:
		var k := i * POSE
		ep_steps[i] += 1
		if solo:
			if a[k + 9] > 0.5 and b[k + 9] < 0.5:
				events.append(["end", i])
			continue
		var pa := Vector3(a[k], a[k + 1], a[k + 2])
		var pb := Vector3(b[k], b[k + 1], b[k + 2])
		if pa.distance_to(pb) < 0.55 and b[k + 11] >= a[k + 11]:
			continue
		# Deneme bitti, drone başa döndü
		var t := (ep_steps[i] - 1) * DT
		var done := _finish_gates > 0 and int(a[k + 11]) >= _finish_gates - 1
		var timeout := t >= episode_s - 0.05
		if not done and not timeout:
			var vel := Vector3.ZERO
			if head_prev.size() == a.size():
				vel = (pa - Vector3(head_prev[k], head_prev[k + 1], head_prev[k + 2])) / DT
				if vel.length() > 30.0:
					vel = Vector3.ZERO
			events.append(["wreck", i, UcusView.pose_tf(a, k), vel])
		events.append(["reset", i])
		ep_steps[i] = 1
	return events


## Kuyruğu dolu tutar: eğitimde canlı adım (turun son adımı ve güncelleme arka planda), sınavda ve
## denemede tek drone'un adımı
func _produce() -> void:
	if hangar.ff_running() or _flight_over:
		return
	var target := int(ceil(maxf(6.0, speed * STEPS_PER_S * 0.16)))
	var guard := 24
	while queue.size() < target and guard > 0:
		guard -= 1
		if mode == "train" and not practice:
			if hangar.training_finished():
				_budget_done()
				return
			if step_in_round >= ROLLOUT - 1:
				if hangar.fast_forward(1):
					updating = true
				return
			var got: int = hangar.live_step(1)
			step_in_round += 1
			if got > 0:
				step_in_round = 0
				_after_rounds(got)
		else:
			if solo_done:
				return
			if not hangar.solo_step(1):
				solo_done = true
		_push_current()


func _consume(delta: float) -> float:
	acc += delta * speed * STEPS_PER_S
	var popped := 0
	while acc >= 1.0 and not queue.is_empty():
		var item: Array = queue.pop_front()
		shown_prev = shown_cur
		shown_cur = item[0]
		_track_slow()
		for ev in item[1]:
			_event(ev)
		acc -= 1.0
		popped += 1
	if queue.is_empty() and acc > 1.0:
		acc = 1.0
	return delta * speed if popped > 0 or acc < 1.0 else 0.0


## Yavaş drone'ların süresi (bir adımda 1,6 cm'den az giden: 0,8 m/s'den yavaş)
func _track_slow() -> void:
	var n := shown_cur.size() / POSE
	if slow_t.size() != n:
		slow_t.resize(n)
		slow_t.fill(0.0)
	if shown_prev.size() != shown_cur.size():
		return
	for i in n:
		var k := i * POSE
		var d := Vector3(shown_cur[k], shown_cur[k + 1], shown_cur[k + 2]).distance_to(Vector3(shown_prev[k], shown_prev[k + 1], shown_prev[k + 2]))
		if d > 0.55:
			slow_t[i] = 0.0
		elif d < 0.016:
			slow_t[i] += DT
		else:
			slow_t[i] = 0.0


## Öndeki drone (görüntü için): en çok kapı geçen, eşitlikte sıradaki hedefe en yakın olan; uzun
## süredir takılı duran geride sayılır. Asılı kalmada hedefe en yakın olan.
func _score(i: int) -> float:
	var k := i * POSE
	var p := Vector3(shown_cur[k], shown_cur[k + 1], shown_cur[k + 2])
	if _gates_total == 0:
		return -p.distance_to(UcusView._v3(course["hover"]["pos"]))
	var g := int(shown_cur[k + 11])
	var target := UcusView._v3(course["gates"][g % _gates_total]["pos"])
	var stuck := 40.0 if i < slow_t.size() and slow_t[i] > 2.0 else 0.0
	return g * 100.0 - p.distance_to(target) - stuck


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
		"reset":
			if int(ev[1]) == sel:
				_sel_reset = true
		"end":
			_flight_end()


## Tek drone'lu uçuşun sonu (sınav ya da bütçe sonrası deneme): kazaysa drone düşer
func _flight_end() -> void:
	_flight_over = true
	var st = JSON.parse_string(hangar.drone_state_json(0))
	if not st is Dictionary:
		st = {}
	var end := String(st.get("end", ""))
	if UcusCharts.crashed(end) and shown_cur.size() >= POSE:
		var vel := Vector3.ZERO
		if shown_prev.size() == shown_cur.size():
			vel = (Vector3(shown_cur[0], shown_cur[1], shown_cur[2]) - Vector3(shown_prev[0], shown_prev[1], shown_prev[2])) / DT
		view.focus_wreck = view.spawn_wreck(UcusView.pose_tf(shown_cur, 0), vel)
		view.hero_hidden = true
	else:
		view.settle = true
		view._settle_t = 0.0
	view.set_ghost(hangar.ghost(), Color(0.98, 0.57, 0.24, 0.75))
	var t := float(st.get("time", 0.0))
	var gates := int(st.get("gates", 0))
	if practice:
		_show_banner("Eğitim bütçesi bitti", "%d turun hepsi kullanıldı. En iyi beyin deneme uçuşunda: %s (%s sn). Hazırsan sınava geç." % [hangar.budget(), _flight_summary(end, t, gates, st), UI.num(t)])
		_practice_wait = 2.5
		return
	if end == "finished":
		_show_banner("Parkur bitti", "%s sn." % UI.num(t))
	elif _gates_total == 0:
		_show_banner("Sınav bitti: %s" % UcusCharts.end_text(end), "%s sn havada; hedefin içinde %s sn." % [UI.num(t), UI.num(float(st.get("hover", 0.0)))])
	else:
		_show_banner("Sınav bitti: %s" % UcusCharts.end_text(end), "%d kapıdan geçti, %s sn." % [gates, UI.num(t)])
	_end_wait = 2.5 if not args.get("replay", false) else 1e9


func _flight_summary(end: String, t: float, gates: int, st: Dictionary) -> String:
	if _gates_total == 0:
		return "%s; hedefin içinde %s sn" % [UcusCharts.end_text(end), UI.num(float(st.get("hover", 0.0)))]
	return "%d kapı, %s" % [gates, UcusCharts.end_text(end)]


func _budget_done() -> void:
	if practice:
		return
	_start_practice()


## Bütçe bitince en iyi beyin eğitim parkurunda deneme uçuşu yapar (eğitimin havasında: "Eğitimde
## rüzgâr" açıksa rüzgârlı, değilse sakin), tekrar tekrar
func _start_practice() -> void:
	practice = true
	updating = false
	hangar.exam_begin(1)
	_reset_display()
	_show_banner("Eğitim bütçesi bitti", "%d turun hepsi kullanıldı. Şimdi en iyi beyin bir deneme uçuşu yapıyor. Hazırsan sınava geç." % hangar.budget())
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
			print("FPS %d · %d drone · kalite %s" % [Engine.get_frames_per_second(), _drone_count(), Ayarlar.quality])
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
	if hangar.ff_running():
		var got: int = hangar.ff_poll()
		if user_ff:
			var st: PackedInt32Array = hangar.ff_status()
			if st.size() == 2:
				ff_label.text = "Hızlı ileri: %d / %d tur" % [st[0], st[1]]
				ff_bar.max_value = st[1]
				ff_bar.value = st[0]
		if got > 0:
			_after_rounds(got)
		if not hangar.ff_running():
			step_in_round = 0
			if user_ff:
				user_ff = false
				ff_panel.visible = false
				if args.has("then"):
					var then: String = args["then"]
					args.erase("then")
					if then == "result":
						# Test kısayolu: sınav uçuşunu izlemeden doğrudan sonuç
						hangar.exam_begin(0)
						_finish_exam()
						return 0.0
					if then == "exam":
						_go_exam()
						return 0.0
				if hangar.training_finished():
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
			return 0.0
	var sim_dt := 0.0
	if practice:
		sim_dt = _process_flight(delta)
	else:
		sim_dt = _consume(delta)
		_produce()
	return sim_dt


## Tek drone'lu uçuş (sınav, tekrar izleme ya da bütçe sonrası deneme)
func _process_flight(delta: float) -> float:
	# Sınavda arka planda kalmış bir güncelleme varsa bitmesini al (yoksa adım üretilemez); eğitimde ve
	# bütçe sonrası denemede bunu _process_train yapar
	if mode != "train" and hangar.ff_running():
		hangar.ff_poll()
		return 0.0
	if _flight_over and queue.is_empty():
		if practice:
			_practice_wait -= delta
			if _practice_wait <= 0.0:
				hangar.exam_begin(1)
				_reset_display()
			return 0.0
		if _end_wait > 0.0:
			_end_wait -= delta
			if _end_wait <= 0.0:
				_finish_exam()
		# Düşen drone yine de yere insin
		return delta * maxf(speed, 1.0)
	var sim_dt := _consume(delta)
	_produce()
	_ghost_t += delta
	if _ghost_t > 0.25 and not _flight_over:
		_ghost_t = 0.0
		view.set_ghost(hangar.ghost(), Color(0.98, 0.57, 0.24, 0.75))
	return sim_dt


func _render(delta: float, sim_dt: float) -> void:
	var n := _drone_count()
	if n == 0:
		return
	_pick_sel(n)
	var alpha := clampf(acc, 0.0, 1.0)
	var sensors := PackedFloat32Array()
	var info: PackedFloat32Array = hangar.sensor_info() if not hangar.ff_running() else PackedFloat32Array()
	var wind := Vector3.ZERO
	if not hangar.ff_running():
		sensors = hangar.sensors(sel)
		var w: PackedFloat32Array = hangar.wind(sel)
		if w.size() == 3:
			wind = Vector3(w[0], w[1], w[2])
	var next := int(hangar.next_gate(sel)) if not hangar.ff_running() and _gates_total > 0 else -1
	view.update_view(shown_prev, shown_cur, alpha, sel, next, sensors, info[1] if info.size() >= 2 else 10.0, wind, sim_dt, delta)
	if not hangar.ff_running() and _frame % 15 == 0:
		view.set_obstacles(hangar.obstacles(sel))


func _pick_sel(n: int) -> void:
	if mode != "train" or practice:
		sel = 0
		return
	sel = clampi(sel, 0, n - 1)
	if follow_leader:
		var lead := _leader(n)
		# Eşik: kapı yarışında aşağı yukarı bir kapı ya da takılma, asılı kalmada 1 m
		var margin := 1.0 if _gates_total == 0 else 30.0
		if lead != sel and (_sel_reset or _score(lead) > _score(sel) + margin):
			sel = lead
	_sel_reset = false


# ------------------------------------------------------------------ paneller

func _update_panels() -> void:
	var n := _drone_count()
	if n == 0 or hangar.ff_running():
		return
	var k := sel * POSE
	var pos := Vector3(shown_cur[k], shown_cur[k + 1], shown_cur[k + 2])
	var fwd := Vector3(shown_cur[k + 3], shown_cur[k + 4], shown_cur[k + 5])
	var up := Vector3(shown_cur[k + 6], shown_cur[k + 7], shown_cur[k + 8])
	var left := up.cross(fwd)
	var vel := Vector3.ZERO
	if shown_prev.size() == shown_cur.size():
		var pv := Vector3(shown_prev[k], shown_prev[k + 1], shown_prev[k + 2])
		if pv.distance_to(pos) < 0.55:
			vel = (pos - pv) / DT
	var st = JSON.parse_string(hangar.drone_state_json(sel))
	if not st is Dictionary:
		st = {}
	var next := int(hangar.next_gate(sel)) if _gates_total > 0 else 0
	var gates := int(shown_cur[k + 11])
	var t := float(st.get("time", 0.0))
	var where := "hedefe" if _gates_total == 0 else "%d. kapıya" % (next + 1)
	var line := "%s gidiyor · %d kapı · %s sn · %s m/s · %s m yükseklik" % [where, gates, UI.num(t, 1), UI.num(vel.length(), 1), UI.num(pos.y, 1)]
	if _gates_total == 0:
		line = "hedefe %s m · hedefte %s sn · %s sn · %s m yükseklik" % [UI.num(pos.distance_to(UcusView._v3(course["hover"]["pos"])), 1), UI.num(float(st.get("hover", 0.0)), 1), UI.num(t, 1), UI.num(pos.y, 1)]
	if _flight_over and String(st.get("end", "")) != "":
		line = "%s · %d kapı · %s sn" % [UcusCharts.end_text(String(st["end"])), gates, UI.num(t, 1)]
		if _gates_total == 0:
			line = "%s · hedefte %s sn · %s sn" % [UcusCharts.end_text(String(st["end"])), UI.num(float(st.get("hover", 0.0)), 1), UI.num(t, 1)]
	if mode == "train" and not practice:
		sel_label.text = "İzlenen: drone %d%s" % [sel + 1, " · öndeki" if sel == _leader(n) else ""]
		sel_info.text = line + " · %d drone" % n
	elif practice:
		sel_label.text = "Deneme uçuşu · en iyi beyin (%s)" % ("rüzgârlı hava" if _train_wind else "sakin hava")
		sel_info.text = line
	else:
		sel_label.text = "Sınav uçuşu" if not args.get("replay", false) else "Sınav uçuşu · tekrar"
		sel_info.text = line
	# Drone'un gözü
	eye.rays = hangar.sensors(sel)
	var si: PackedFloat32Array = hangar.sensor_info()
	eye.ray_range = si[1] if si.size() >= 2 else 10.0
	eye.beacon = hangar.beacon(sel)
	eye.up_body = Vector3(fwd.y, left.y, up.y)
	eye.vel_body = Vector3(vel.dot(fwd), vel.dot(left), vel.y)
	eye.target_name = "hedef" if _gates_total == 0 else "%d. kapı" % (next + 1)
	eye.has_second = _gates_total > 1
	if eye.has_second:
		var g2 := UcusView._v3(course["gates"][(next + 1) % _gates_total]["pos"]) - pos
		eye.beacon2 = Vector3(g2.dot(fwd), g2.dot(left), g2.dot(up))
	eye.battery = float(st.get("battery", 1.0)) if bool(course.get("battery", false)) else -1.0
	if eye.windy:
		var w: PackedFloat32Array = hangar.wind(sel)
		if w.size() == 3:
			var wv := Vector3(w[0], 0.0, w[2])
			var fh := Vector3(fwd.x, 0, fwd.z).normalized()
			var lh := Vector3(fh.z, 0, -fh.x)
			eye.wind = Vector2(wv.dot(fh), wv.dot(lh))
	eye.queue_redraw()
	# Beynin kararı
	var act: PackedFloat32Array = hangar.action(sel)
	brain.action = act
	brain.thrust_now = shown_cur[k + 10]
	brain.layers = hangar.brain_layers()
	brain.acts = hangar.brain_activations(sel)
	brain.queue_redraw()
	infl_label.text = _describe(act, shown_cur[k + 10])
	if mode == "train" and reward_rows != null and _frame % 6 == 0 and not practice:
		_update_reward()
	if mode == "train":
		_refresh_top()


## Beynin şu anki kararını sözle anlatır
func _describe(act: PackedFloat32Array, thrust: float) -> String:
	if act.size() < 4:
		return ""
	var parts: Array = []
	if thrust < 0.24:
		parts.append("itkiyi kısmış: alçalıyor")
	elif thrust > 0.45:
		parts.append("tam gaza yakın: tırmanıyor ya da hızlanıyor")
	else:
		parts.append("itki asılı kalmaya yakın")
	if act[2] > 0.25:
		parts.append("burnu indiriyor (ileri)")
	elif act[2] < -0.25:
		parts.append("burnu kaldırıyor (fren)")
	if act[1] > 0.25:
		parts.append("sağa yatıyor")
	elif act[1] < -0.25:
		parts.append("sola yatıyor")
	if act[3] > 0.25:
		parts.append("sola dönüyor")
	elif act[3] < -0.25:
		parts.append("sağa dönüyor")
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
	var g: int = hangar.generation()
	var b: int = hangar.budget()
	round_label.text = "Tur %d / %d" % [mini(g + (0 if hangar.training_finished() else 1), b), b]
	Kesif.round_goal_label(round_label, g, _round_goal, _round_goal_star)
	if practice or hangar.training_finished():
		time_label.text = "bütçe bitti"
	elif updating:
		time_label.text = "beyin güncelleniyor…"
	else:
		time_label.text = "bu tur: %s / 2,6 sn deneyim" % UI.num(step_in_round * DT, 1)
	if exam_btn != null:
		exam_btn.disabled = g < 1
		exam_btn.tooltip_text = "" if g >= 1 else "Önce en az bir tur eğit."
	if ff_btn != null:
		ff_btn.disabled = g >= b or user_ff or practice


func _reward_labels() -> void:
	var ti = JSON.parse_string(hangar.term_info_json())
	term_info = ti if ti is Array else []
	term_names.clear()
	var labels := {}
	# Düzenlenmiş kodun kaydırıcıları ve satırları (odul_editoru.gd); yoksa kartın dosyası
	var params = OdulEditoru.setup_params(hangar, _setup)
	if params is Array:
		for p in params:
			labels[String(p["name"])] = String(p["label"])
	var src: PackedStringArray = OdulEditoru.setup_source(hangar, _setup).split("\n")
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
				name = "Çarpma cezası"
			elif ctx.contains("finished"):
				name = "Parkuru bitirme"
			elif ctx.contains("gate_passed"):
				name = "Kapıdan geçiş"
			elif ctx.contains("inside"):
				name = "Hedefin içinde"
			else:
				name = lab
		var cut := name.find(" (")
		if cut > 0:
			name = name.substr(0, cut)
		term_names.append(name)


func _update_reward() -> void:
	if term_info.is_empty():
		_reward_labels()
	var vals: PackedFloat32Array = hangar.term_values(sel)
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


## Biten turlar: grafik, anlatıcı, hayalet ve bildirim
func _after_rounds(count: int) -> void:
	var hist = JSON.parse_string(hangar.history_json())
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
		lines.append("[b]%d. tur:[/b] %s" % [int(r["round"]), text])
		if j == hist.size() - 1 and count > 0 and not user_ff:
			toast_label.text = "%d. tur bitti · beyin güncellendi · deneme uçuşu: %s" % [int(r["round"]), _short(r)]
			toast.visible = true
			_toast_t = 2.6
	_hack_check(hist)
	if narrator != null:
		narrator.text = "\n".join(lines.slice(maxi(0, lines.size() - 40)))
	if count > 0 or hist.size() > 0:
		view.set_ghost(hangar.ghost())
	_refresh_top()


## Ödül hackleme uyarısı (bir kez): son ~10 turun ortalama ödülü eğitimin başındakinden belirgin
## biçimde yüksek ama deneme uçuşu hedefe yaklaşmadı (geçilen kapı ve bitirilen tur; havada durmada
## hedefin içinde geçen süre)
func _hack_check(hist: Array) -> void:
	if _hack_said or mode != "train" or hist.size() < 10:
		return
	var rw: Array = []
	var gl: Array = []
	for r in hist:
		var e: Dictionary = r.get("eval", {})
		rw.append(float(r.get("mean_return", 0.0)))
		if _gates_total == 0:
			gl.append(float(e.get("hover_inside_s", 0.0)))
		else:
			gl.append(float(e.get("gates", 0)) + (1.0 if String(e.get("end", "")) == "finished" else 0.0))
	var full := Kesif.goal_value(def, "hover_inside", 8.0) if _gates_total == 0 else float(_finish_gates) + 1.0
	if Kesif.reward_hacking(rw, gl, full, int(hangar.budget())):
		_hack_said = true
		lines.append(Kesif.hack_line())
		if hack_note != null:
			hack_note.visible = true


func _short(r: Dictionary) -> String:
	var e: Dictionary = r.get("eval", {})
	var end := String(e.get("end", ""))
	if _gates_total == 0:
		return "hedefte %s sn, %s" % [UI.num(float(e.get("hover_inside_s", 0.0))), UcusCharts.END_SHORT.get(end, end)]
	if end == "finished":
		return "bitirdi, %s sn" % UI.num(float(e.get("time_s", 0.0)))
	return "%d kapı, %s" % [int(e.get("gates", 0)), UcusCharts.END_SHORT.get(end, end)]


## Bir turun deneme uçuşu için anlatıcı cümlesi
func _narrate(r: Dictionary) -> String:
	var e: Dictionary = r.get("eval", {})
	var end := String(e.get("end", ""))
	var t := float(e.get("time_s", 0.0))
	var out := ""
	if _gates_total == 0:
		if UcusCharts.crashed(end):
			out = "Deneme uçuşu %s sn sonra %s." % [UI.num(t), UcusCharts.end_text(end)]
		else:
			out = "Deneme uçuşu %s sn havada kaldı." % UI.num(t)
		var inside := float(e.get("hover_inside_s", 0.0))
		if inside > 0.05:
			out += " Hedefin içinde %s sn" % UI.num(inside)
			var err = e.get("hover_err", null)
			if err != null:
				out += ", ortalama sapma %s m." % UI.num(float(err), 2)
			else:
				out += "."
		else:
			out += " Hedefe hiç girmedi."
	else:
		var gates := int(e.get("gates", 0))
		if end == "finished":
			out = "Deneme uçuşu parkuru %s sn'de bitirdi!" % UI.num(t)
		elif gates == 0:
			out = "Deneme uçuşu hiçbir kapıdan geçemedi; %s sn sonra %s." % [UI.num(t), UcusCharts.end_text(end)]
		else:
			out = "Deneme uçuşu %d kapıdan geçti, sonra %s (%s sn)." % [gates, UcusCharts.end_text(end), UI.num(t)]
		if bool(course.get("battery", false)):
			out += " Pilin %%%d'i kaldı." % int(round(float(e.get("battery_left", 0.0)) * 100))
	out += " Ortalama ödül %s." % UI.num(float(r.get("mean_return", 0.0)))
	return out
