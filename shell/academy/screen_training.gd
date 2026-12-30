extends Control
## Eğitim ekranı (üç kip):
## - "train": nesiller gerçek zamanlı (1× = saniyede 30 adım) ya da Hızlı ileri; anlatıcı (ortalama
##   uygunluk belirgin biçimde artıp arabalar pistte ilerlemiyorsa bir kez "ödül hackleniyor olabilir"
##   der; kesif.gd), grafik.
## - "exam": eğitilmiş en iyi sürücünün sınav sürüşü (gerçek zamanlı), sonra sonuç ekranı.
## - "manual": Ajan ol: oyuncu klavyeyle sürer, yalnızca sensörlerle görmeyi dener.
## Her kipte: 3D görünüm, arabanın gözü (kamera + LIDAR), beynin kararı.

const UI := preload("res://academy/ui.gd")
const Ayarlar := preload("res://academy/ayarlar.gd")
const Egitim := preload("res://academy/egitim.gd")
const WorldView := preload("res://academy/world_view.gd")
const CarEye := preload("res://academy/car_eye.gd")
const Charts := preload("res://academy/charts.gd")
const Kesif := preload("res://academy/kesif.gd")
const OdulEditoru := preload("res://academy/odul_editoru.gd")

const SPEEDS := [[0.0, "Duraklat"], [0.5, "0,5×"], [1.0, "1×"], [2.0, "2×"], [4.0, "4×"]]
const STEPS_PER_S := 30.0
const FF_GENS := 5

var app
var mode := "train"
var args: Dictionary = {}
var def: Dictionary = {}
var _setup: Dictionary = {}
var speed := 1.0
var acc := 0.0
var cars_prev := PackedFloat32Array()
var cars_cur := PackedFloat32Array()
var sel := 0
var follow_leader := true
var pause_left := 0.0
var finished := false
var _shown_world := -1
var _world_dirty := true
## Ajan ol kipinde oyuncunun o anki direksiyonu ve gazı (beynin kararı paneli bunları gösterir)
var manual_act := PackedFloat32Array([0.0, 0.0])
var _frame := 0

var world: WorldView
var eye: CarEye
var big_eye: CarEye
var blind: Control
var brain
var chart
var sel_label: Label
var sel_info: Label
var banner: PanelContainer
var banner_title: Label
var banner_text: Label
var ff_btn: Button
var exam_btn: Button
var speed_buttons: Array = []
var cam_btn: Button
var infl_label: Label
var reward_rows: VBoxContainer
var term_info: Array = []
var ff_panel: PanelContainer
var ff_label: Label
var ff_bar: ProgressBar
var lines: Array = []
## Ortak çerçeve (egitim.gd), ağın etkinliği, sınavda anlatılan olaylar ve sınavın raporu
var ui
var net
var _said := {}
var _report = null
## Ödül hackleme uyarısı söylendi mi (eğitim başına bir kez)
var _hack_said := false
var hack_note: Label


func open(a: Dictionary) -> void:
	args = a
	mode = a.get("mode", "train")
	def = app.level_def(app.level_id)
	var lim: Dictionary = def["limits"]

	ui = Egitim.build(self, app, {
		"mode": mode,
		"back": _back,
		"back_text": "←  Garaj" if mode == "train" else "←  Geri",
		"speeds": SPEEDS if mode != "manual" else [],
		"set_speed": _set_speed,
		"watch": [_prev_car, _toggle_follow, _next_car],
		"curve": "Öğrenme eğrisi · pistte ilerleme",
		"exam_note": "Ödül yok, öğrenme yok. Hakem yalnızca turu ve kuralları izler; araba bu dünyayı eğitimde hiç görmedi.",
	})
	speed_buttons = ui.speed_buttons
	sel_label = ui.sel_label
	sel_info = ui.sel_info
	banner = ui.banner
	banner_title = ui.banner_title
	banner_text = ui.banner_text
	ff_panel = ui.ff_panel
	ff_label = ui.ff_label
	ff_bar = ui.ff_bar
	ui.ff_note.text = "Görüntüsüz eğitiliyor. Her nesil bütçeden düşer."
	world = WorldView.new()
	ui.set_view(world)

	# Görünümün düğmeleri
	cam_btn = Egitim.view_button("Kamera: takip", _cycle_cam)
	ui.tools.add_child(cam_btn)
	var rays_btn := Egitim.view_button("Işınlar", _toggle_rays, true)
	rays_btn.button_pressed = true
	ui.tools.add_child(rays_btn)

	# Yalnızca sensörler (Ajan ol)
	blind = PanelContainer.new()
	blind.add_theme_stylebox_override("panel", UI.box(UI.CODE_BG, Color(0, 0, 0, 0), 12, 0, 24))
	var blv := UI.vbox(8)
	blv.add_child(UI.label("Şimdi arabanın gördüğü kadarını görüyorsun", 18, UI.ORANGE_L, true))
	big_eye = CarEye.new()
	big_eye.big = true
	big_eye.size_flags_vertical = Control.SIZE_EXPAND_FILL
	blv.add_child(big_eye)
	blind.add_child(blv)
	blind.visible = false
	ui.stack.add_child(blind)
	ui.stack.move_child(blind, 1)
	blind.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Alt çubuk
	if mode == "train":
		ff_btn = UI.button("Hızlı ileri: %d nesil" % FF_GENS, "", _fast_forward)
		ff_btn.tooltip_text = "Görüntüsüz eğitir; nesil bütçesinden düşer."
		ui.controls.add_child(ff_btn)
		exam_btn = UI.button("Sınava geç  →", "Primary", _go_exam)
		exam_btn.custom_minimum_size.x = 150
		ui.controls.add_child(exam_btn)
		chart = Charts.GenChart.new()
		chart.budget = int(lim["generations"])
		Egitim.put_chart(ui, chart)
		ui.set_legend([[UI.ORANGE, "en iyi araba", "cizgi"], [UI.SKY, "ortalama", "cizgi"]])
	elif mode == "manual":
		ui.controls.add_child(UI.button("Yeniden başla", "", _restart_manual))
		var bt := UI.button("Yalnızca sensörlerle sür", "Toggle", _toggle_blind)
		bt.toggle_mode = true
		ui.controls.add_child(bt)
	else:
		ui.controls.add_child(UI.button("Sonuca dön  →" if args.get("replay", false) else "Sonucu göster  →", "Primary", _finish_exam))

	# Sağ sütun: canlı şema ya da hakem kaydı ve arabanın gözü
	var ev: VBoxContainer = ui.block("sensors", "Sensörler" if mode == "train" else "Arabanın gözü")
	eye = CarEye.new()
	eye.custom_minimum_size = Vector2(360, 196)
	eye.camera_allowed = bool(lim.get("camera", false))
	eye.night = bool(def.get("night", false))
	big_eye.camera_allowed = eye.camera_allowed
	big_eye.night = eye.night
	var su = JSON.parse_string(app.acad.setup_json())
	_setup = su if su is Dictionary else {}
	if su is Dictionary:
		var cc = su.get("camera", null)
		var lidar_setup = su.get("lidar", {})
		for e in [eye, big_eye]:
			e.setup_cam_cols = int(cc) if cc != null else 0
			e.setup_rays = int(lidar_setup.get("rays", 0)) if lidar_setup is Dictionary else 0
	ev.add_child(eye)
	var leg := UI.hbox(16)
	for it in [["yaya", UI.PED], ["engel", UI.ORANGE], ["yol kenarı", Color("94a3b8")], ["yol", Color("6b7380")]]:
		var lh := UI.hbox(6)
		var sw := ColorRect.new()
		sw.color = it[1]
		sw.custom_minimum_size = Vector2(10, 10)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lh.add_child(sw)
		lh.add_child(UI.label(it[0], 14, UI.MUTED))
		leg.add_child(lh)
	ev.add_child(leg)
	if mode != "exam":
		var bv: VBoxContainer = ui.block("brain", "Beyin", "%d giriş" % Egitim.inputs_of(app.acad) if mode == "train" else "ölçümler")
		if mode == "train":
			net = Egitim.Ag.new()
			bv.add_child(net)
		infl_label = UI.para("", 14, UI.TEXT)
		bv.add_child(infl_label)
	var mv: VBoxContainer = ui.block("motors", "Motorlar" if mode != "exam" else "Beynin komutları", "2 komut")
	brain = Egitim.Komutlar.new()
	mv.add_child(brain)
	if mode == "train":
		var rv: VBoxContainer = ui.block("reward", "Hakem · ödül" + (" · düzenlenmiş kod" if su is Dictionary and OdulEditoru.edited(su) else ""), "dünya · olaylar")
		# Ödül hackleme uyarısı burada kalıcı (anlatıcıda bir kez söylenir)
		hack_note = Kesif.hack_note()
		rv.add_child(hack_note)
		reward_rows = Egitim.scroll_rows(rv)
	elif mode == "manual":
		var hv: VBoxContainer = ui.block("help", "Nasıl sürülür?", "tuşların")
		hv.add_child(UI.para("↑ ya da W: gaz\n↓ ya da S: fren\n← → ya da A D: direksiyon", 16, UI.TEXT))
		hv.add_child(UI.para("\"Yalnızca sensörlerle sür\" düğmesi 3B görüntüyü kapatır: araban dünyayı böyle görüyor. Bu sensörlerle sürebiliyor musun?", 16))
	else:
		ui.hakem.event(0.0, "Sınav başladı: hiç görmediği bir dünya")

	world.build(app.acad, def)
	_set_speed(clampi(int(app.opts.get("speed-index", Ayarlar.speed_index(SPEEDS, mode != "train"))), 0, SPEEDS.size() - 1))
	for k in int(app.opts.get("cam", "0")):
		_cycle_cam()
	match mode:
		"train":
			if int(args.get("warmup", 0)) > 0:
				app.acad.fast_forward(int(args["warmup"]))
				ff_panel.visible = true
			else:
				_begin_generation()
		"exam":
			app.acad.exam_begin(int(args.get("which", 0)))
			world.build(app.acad, def)
			_world_dirty = true
		"manual":
			_restart_manual()
	_refresh_top()


# ------------------------------------------------------------------ düğmeler

func _back() -> void:
	app.acad.ff_cancel()
	match mode:
		"train":
			app.go("garage")
		"exam":
			app.acad.solo_end()
			if args.get("replay", false):
				app.go("result", {"report": args.get("report", {}), "replay": true, "which": int(args.get("which", 0))})
			else:
				app.go("garage")
		_:
			app.acad.solo_end()
			app.go(args.get("back", "garage"))


func _set_speed(i: int) -> void:
	speed = SPEEDS[i][0]
	for k in speed_buttons.size():
		(speed_buttons[k] as Button).button_pressed = k == i


func _cycle_cam() -> void:
	var m := world.cycle_camera()
	cam_btn.text = ["Kamera: takip", "Kamera: genel", "Kamera: üstten", "Kamera: yandan"][m]


func _toggle_rays() -> void:
	world.show_rays = not world.show_rays


func _toggle_follow() -> void:
	follow_leader = not follow_leader


func _prev_car() -> void:
	follow_leader = false
	var n := cars_cur.size() / 7
	if n > 0:
		sel = (sel - 1 + n) % n


func _next_car() -> void:
	follow_leader = false
	var n := cars_cur.size() / 7
	if n > 0:
		sel = (sel + 1) % n


func _toggle_blind() -> void:
	blind.visible = not blind.visible


func _fast_forward() -> void:
	if app.acad.ff_running():
		return
	banner.visible = false
	pause_left = 0.0
	if app.acad.fast_forward(FF_GENS):
		ff_panel.visible = true


func _go_exam() -> void:
	app.acad.ff_cancel()
	while app.acad.ff_running():
		app.acad.ff_poll()
		OS.delay_msec(10)
	if app.acad.generation() < 1:
		return
	app.go("training", {"mode": "exam", "which": 0})


func _restart_manual() -> void:
	finished = false
	banner.visible = false
	app.acad.manual_begin(int(Time.get_ticks_msec() % 100000))
	world.build(app.acad, def)
	_world_dirty = true
	cars_prev = PackedFloat32Array()


func _finish_exam() -> void:
	if args.get("replay", false):
		app.acad.solo_end()
		app.go("result", {"report": args.get("report", {}), "replay": true, "which": int(args.get("which", 0))})
		return
	var rep = _report if _report != null else JSON.parse_string(app.acad.exam_report_json())
	app.acad.solo_end()
	if rep is Dictionary:
		app.record_result(app.level_id, rep)
		app.go("result", {"report": rep})


func _begin_generation() -> void:
	if app.acad.live_begin():
		_world_dirty = true
		cars_prev = PackedFloat32Array()
		finished = false
	else:
		finished = true
		if app.acad.generation() >= app.acad.budget():
			_show_banner("Eğitim bütçesi bitti", "%d neslin hepsi kullanıldı. Şimdi sınav zamanı: en iyi sürücün hiç görmediği bir dünyada sürecek." % app.acad.budget())


func _show_banner(title: String, text: String) -> void:
	banner_title.text = title
	banner_text.text = text
	banner.visible = true


# ------------------------------------------------------------------ her kare

func _process(delta: float) -> void:
	_frame += 1
	if mode == "train":
		_process_train(delta)
	elif mode == "exam":
		_process_exam(delta)
	else:
		_process_manual(delta)
	_render(delta)
	if _frame % 2 == 0:
		_update_panels()


func _process_train(delta: float) -> void:
	if app.acad.ff_running():
		var got: int = app.acad.ff_poll()
		var st: PackedInt32Array = app.acad.ff_status()
		if st.size() == 2:
			ff_label.text = "Hızlı ileri: %d / %d nesil" % [st[0], st[1]]
			ff_bar.max_value = st[1]
			ff_bar.value = st[0]
		if got > 0:
			_after_generations(got)
		if not app.acad.ff_running():
			ff_panel.visible = false
			if args.has("then"):
				var then: String = args["then"]
				args.erase("then")
				if then == "result":
					# Test kısayolu: sınav sürüşünü izlemeden doğrudan sonuç
					var rep = JSON.parse_string(app.acad.exam_report_json())
					if rep is Dictionary:
						app.record_result(app.level_id, rep)
						app.go("result", {"report": rep})
					return
				if then == "exam":
					_go_exam()
					return
			_begin_generation()
		return
	if pause_left > 0.0:
		pause_left -= delta
		if pause_left <= 0.0:
			banner.visible = false
			_begin_generation()
		return
	if finished or not app.acad.live_active():
		return
	acc += delta * speed * STEPS_PER_S
	var n := int(acc)
	if n <= 0:
		return
	acc -= n
	n = mini(n, 12)
	if n > 1:
		if app.acad.live_step(n - 1):
			_generation_done()
			return
	cars_prev = app.acad.cars()
	if app.acad.live_step(1):
		_generation_done()
		return
	cars_cur = app.acad.cars()


func _generation_done() -> void:
	cars_cur = PackedFloat32Array()
	_after_generations(1)
	Egitim.Ses.play("nesil")
	var s = JSON.parse_string(app.acad.last_summary_json())
	if s is Dictionary:
		_show_banner("%d. nesil bitti" % (int(s["gen"]) + 1), _narrate(s) + " En iyi %d%% seçildi: yeni nesil onların biraz değiştirilmiş kopyaları." % 20)
	pause_left = 2.6 if speed <= 1.0 else 1.4
	if app.acad.generation() >= app.acad.budget():
		pause_left = 0.0
		finished = true
		_show_banner("Eğitim bütçesi bitti", "%d neslin hepsi kullanıldı. Şimdi sınav zamanı: en iyi sürücün hiç görmediği bir dünyada sürecek." % app.acad.budget())


func _after_generations(count: int) -> void:
	var hist = JSON.parse_string(app.acad.history_json())
	if not hist is Array:
		return
	var best := PackedFloat32Array()
	var mean := PackedFloat32Array()
	for h in hist:
		best.append(float(h["best_progress"]))
		mean.append(float(h["mean_progress"]))
	if chart != null:
		chart.best = best
		chart.mean = mean
		chart.queue_redraw()
	for k in range(maxi(0, hist.size() - count), hist.size()):
		lines.append("[b]%d. nesil:[/b] %s" % [int(hist[k]["gen"]) + 1, _narrate(hist[k])])
	_hack_check(hist)
	if not lines.is_empty():
		ui.say(lines)
	if not hist.is_empty():
		var last: Dictionary = hist[hist.size() - 1]
		ui.chart_stat.text = "%d. nesil: en iyisi %%%d" % [int(last["gen"]) + 1, int(round(float(last["best_progress"]) * 100.0))]
	_refresh_top()


## Ödül hackleme uyarısı (bir kez): son ~10 neslin ortalama uygunluğu (ödülü) eğitimin başındakinden
## belirgin biçimde yüksek ama arabalar pistte ilerlemedi (en iyi arabanın ilerlemesi; 1 = tur)
func _hack_check(hist: Array) -> void:
	if _hack_said or mode != "train" or hist.size() < 10:
		return
	var rw: Array = []
	var gl: Array = []
	for h in hist:
		rw.append(float(h.get("mean_fitness", 0.0)))
		gl.append(minf(float(h.get("best_progress", 0.0)), 1.0))
	if Kesif.reward_hacking(rw, gl, 1.0, int(app.acad.budget())):
		_hack_said = true
		lines.append(Kesif.hack_line())
		if hack_note != null:
			hack_note.visible = true


func _process_exam(delta: float) -> void:
	if finished:
		if pause_left > 0.0:
			pause_left -= delta
			if pause_left <= 0.0:
				_finish_exam()
		return
	acc += delta * speed * STEPS_PER_S
	var n := mini(int(acc), 12)
	if n <= 0:
		return
	acc -= n
	if n > 1:
		app.acad.solo_step(n - 1, 0.0, 0.0)
	cars_prev = app.acad.cars()
	var done: bool = app.acad.solo_step(1, 0.0, 0.0)
	cars_cur = app.acad.cars()
	if done:
		finished = true
		var st = JSON.parse_string(app.acad.solo_state_json())
		if st is Dictionary:
			if st["end"] == "lap":
				_show_banner("Tur tamamlandı", "Tur süresi %s sn." % UI.num(float(st["lap_time"])))
			else:
				_show_banner("Sınav bitti: %s" % st["end_label"], "Pistin %%%d'i gidildi." % int(float(st["progress"]) * 100))
			_exam_verdict(st)
		pause_left = 2.5 if not args.get("replay", false) else 1e9


func _process_manual(delta: float) -> void:
	if finished:
		return
	var steer := 0.0
	var thr := 0.0
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		steer += 1.0
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		steer -= 1.0
	if Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W):
		thr += 1.0
	if Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S):
		thr -= 1.0
	manual_act = PackedFloat32Array([steer, thr])
	acc += delta * STEPS_PER_S
	var n := mini(int(acc), 6)
	if n <= 0:
		return
	acc -= n
	if n > 1:
		app.acad.solo_step(n - 1, steer, thr)
	cars_prev = app.acad.cars()
	var done: bool = app.acad.solo_step(1, steer, thr)
	cars_cur = app.acad.cars()
	if done:
		finished = true
		var st = JSON.parse_string(app.acad.solo_state_json())
		if st is Dictionary:
			if st["end"] == "lap":
				_show_banner("Tur tamamlandı!", "Tur süresi %s sn. Şimdi bunu bir sinir ağına öğretmeye ne dersin?" % UI.num(float(st["lap_time"])))
			else:
				_show_banner("Deneme bitti: %s" % st["end_label"], "Pistin %%%d'i gidildi. \"Yeniden başla\" ile tekrar dene." % int(float(st["progress"]) * 100))


func _render(delta: float) -> void:
	if cars_cur.size() == 0:
		cars_cur = app.acad.cars()
	if _world_dirty and cars_cur.size() > 0:
		_world_dirty = false
		world.set_world(JSON.parse_string(app.acad.world_json(false)))
	var n := cars_cur.size() / 7
	if n == 0:
		return
	if mode == "train" and follow_leader:
		var lead: int = app.acad.leader()
		if sel >= n or cars_cur[sel * 7 + 4] < 0.5 or lead != sel and cars_cur[lead * 7 + 5] > cars_cur[sel * 7 + 5] + 5.0 / maxf(app.acad.track_length(), 1.0):
			sel = lead
	sel = clampi(sel, 0, n - 1)
	var alpha := clampf(acc, 0.0, 1.0)
	var cam: PackedFloat32Array = app.acad.camera_info()
	var lid: PackedFloat32Array = app.acad.lidar_info()
	var act: PackedFloat32Array = manual_act if mode == "manual" else app.acad.action(sel)
	world.hero_brake = act.size() > 1 and act[1] < -0.15
	world.update_view(cars_prev, cars_cur, alpha, sel, app.acad.walkers(sel), app.acad.ray_angles(),
		app.acad.lidar(sel), cam[2] if cam.size() >= 4 else 0.0, cam[3] if cam.size() >= 4 else 0.0, delta)
	if lid.size() >= 3:
		eye.lidar_range = lid[2]
		big_eye.lidar_range = lid[2]


func _update_panels() -> void:
	var n := cars_cur.size() / 7
	if n == 0:
		return
	var k := sel * 7
	var v := cars_cur[k + 3]
	var prog := cars_cur[k + 5]
	var t: float = app.acad.view_time_s()
	var act: PackedFloat32Array = manual_act if mode == "manual" else app.acad.action(sel)
	var thr := act[1] if act.size() > 1 else 0.0
	var pedal := "gaz" if thr > 0.15 else ("fren" if thr < -0.15 else "boşta")
	if mode == "train":
		var alive: int = app.acad.alive_count()
		sel_label.text = "Canlı · araba %d%s" % [sel + 1, " · öndeki" if sel == app.acad.leader() else ""]
		ui.watch_label.text = "izlenen: araba %d" % (sel + 1)
		ui.info("Bu deneme %s sn · pistin %%%d'i · %s km/sa (%s) · yarışta %d/%d" % [UI.num(t, 0), int(prog * 100), int(v * 3.6), pedal, alive, n])
	else:
		var st = JSON.parse_string(app.acad.solo_state_json())
		var what := "Sen sürüyorsun" if mode == "manual" else ("Sınav sürüşü · tekrar · %s" if args.get("replay", false) else "Sınav sürüşü · %s") % (st["name"] if st is Dictionary else "")
		sel_label.text = what
		ui.info("%s sn · pistin %%%d'i · %s km/sa (%s)" % [UI.num(t, 1), int(prog * 100), int(v * 3.6), pedal])
	# Arabanın gözü
	for e in [eye, big_eye]:
		e.cam_info = app.acad.camera_info()
		e.cam_cols = app.acad.camera_columns(sel)
		e.objects = app.acad.camera_objects(sel)
		e.lidar = app.acad.lidar(sel)
		e.ray_angles = app.acad.ray_angles()
		e.queue_redraw()
	# Beynin kararı
	brain.rows = _commands(act)
	if mode == "manual":
		infl_label.text = "Şu an beyin sensin: kararı sen veriyorsun."
	elif mode == "exam":
		_exam_watch(t, prog, v)
	else:
		net.layers = app.acad.brain_layers()
		net.acts = app.acad.brain_activations(sel)
		var inf: PackedFloat32Array = app.acad.top_influence(sel)
		net.focus = int(inf[0]) if inf.size() == 2 else -1
		infl_label.text = "En çok etkileyen girdi: " + _input_name(net.focus) if inf.size() == 2 and inf[1] > 0.02 else "Karar şu an hiçbir girdiye belirgin biçimde bağlı değil."
		net.queue_redraw()
	# Ödül dökümü
	if mode == "train" and reward_rows != null and _frame % 6 == 0:
		_update_reward()
	if mode == "train":
		_refresh_top()


## Komut çubukları: direksiyon (çekirdekte + sola; ekranda sol solda) ve gaz ya da fren
func _commands(a: PackedFloat32Array) -> Array:
	var steer := -a[0] if a.size() > 0 else 0.0
	var thr := a[1] if a.size() > 1 else 0.0
	return [
		{"ad": "Direksiyon", "v": steer, "orta": true, "yazi": "sağa" if steer > 0.08 else ("sola" if steer < -0.08 else "düz")},
		{"ad": "Gaz / fren", "v": thr, "orta": true, "yazi": "gaz" if thr > 0.15 else ("fren" if thr < -0.15 else "boşta")},
	]


# ------------------------------------------------------------------ sınavda hakem

## Üçüncü yıldızın koşulu sürerken: ek sınavlar sonuçta yapılır; nesil ve ışın sayısı baştan bellidir
func _third_note() -> String:
	var third: Dictionary = def.get("goals", {}).get("third", {})
	match String(third.get("kind", "")):
		"max_generations":
			return "%d nesil eğitildi" % app.acad.generation()
		"max_rays":
			return "%d LIDAR ışını" % int(_setup.get("lidar", {}).get("rays", 0))
	return "ek sınav sonuçta yapılır"


## Sınav sürüşü sürerken: hedeflerin canlı durumu ve olaylar (pistin çeyrekleri)
func _exam_watch(t: float, prog: float, v: float) -> void:
	var limit := float(def.get("goals", {}).get("lap_time_s", 60.0))
	ui.progress("%s sn" % UI.num(t, 1), clampf(prog, 0.0, 1.0), 1.0, "turun %%%d'i" % int(prog * 100.0))
	if finished or ui.hakem.closed:
		return
	ui.hakem.goal(0, "izleniyor", "turun %%%d'i · çarpma yok" % int(prog * 100.0))
	ui.hakem.goal(1, "izleniyor", "%s / %s sn" % [UI.num(t, 0), UI.num(limit, 0)])
	ui.hakem.goal(2, "izleniyor", _third_note())
	for q in [25, 50, 75]:
		if prog * 100.0 >= q and not _said.has(q):
			_said[q] = true
			ui.hakem.event(t, "Turun %%%d'i: %d km/sa" % [q, int(v * 3.6)])


## Sınav bitti: hakem kaydı raporun gerçek sonucuyla kapanır (ek sınavlar da burada hesaplanır)
func _exam_verdict(st: Dictionary) -> void:
	_report = args.get("report", {}) if args.get("replay", false) else JSON.parse_string(app.acad.exam_report_json())
	var lap := String(st["end"]) == "lap"
	ui.hakem.event(float(st["t"]), "Tur tamamlandı" if lap else "Bitti: " + String(st["end_label"]))
	if _report is Dictionary and _report.get("report", null) is Dictionary:
		ui.hakem.finish(Egitim.flags_of(_report["report"]), [
			"turu bitirdi" if lap else "turun %%%d'i" % int(float(st["progress"]) * 100.0),
			"%s sn" % UI.num(float(st["lap_time"]), 1) if lap else "tur bitmedi", _third_note() if String(def["goals"].get("third", {}).get("kind", "")) != "tests" else "ek sınavlar"])


func _refresh_top() -> void:
	if mode != "train":
		return
	var g: int = app.acad.generation()
	var b: int = app.acad.budget()
	ui.progress("Nesil %d / %d" % [mini(g + 1, b), b], g, b, "bu nesil: %s sn" % UI.num(app.acad.view_time_s(), 0))
	if exam_btn != null:
		exam_btn.disabled = g < 1
		exam_btn.tooltip_text = "" if g >= 1 else "Önce en az bir nesil eğit."
	if ff_btn != null:
		ff_btn.disabled = g >= b or app.acad.ff_running()


func _update_reward() -> void:
	if term_info.size() == 0:
		var ti = JSON.parse_string(app.acad.term_info_json())
		if ti is Array:
			term_info = ti
	var vals: PackedFloat32Array = app.acad.term_values(sel)
	for c in reward_rows.get_children():
		c.queue_free()
	var total := 0.0
	var merged := {}
	var order: Array = []
	for i in mini(vals.size(), term_info.size()):
		var name := _term_name(String(term_info[i]["label"]))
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
		row.add_child(UI.label(("+" if v > 0.0 else "") + UI.num(v, 0), 15, UI.GREEN if v > 0.0 else (UI.RED if v < 0.0 else UI.MUTED), true))
		reward_rows.add_child(row)
	ui.note("reward", "toplam %s" % UI.num(total, 0), "Uygunluk: arabanın bu denemede topladığı puan. Nesil sonunda en yüksekler seçilir.")


static func _term_name(label: String) -> String:
	var l := label.to_lower()
	if l.contains("checkpoint_progress") or l.contains("ilerleme"):
		return "Pist boyunca ilerleme"
	if l.contains("yaya") and not l.contains("yakin"):
		return "Yaya cezası"
	if l.contains("yakin_hiz") or l.contains("speed_near"):
		return "Yaya yakınında hız"
	if l.contains("carpma") or l.contains("wall") or l.contains("obstacle"):
		return "Çarpma cezası"
	if l.contains("bekleme") or l.contains("stopped"):
		return "Uzun bekleme"
	if l.contains("asim"):
		return "Hız sınırını aşma"
	if l.contains("forward_velocity") or l.contains("hiz"):
		return "Hız"
	if l.contains("time_alive") or l.contains("hayatta") or l.contains("dt"):
		return "Hayatta kalma"
	return label


func _input_name(idx: int) -> String:
	var rays: PackedFloat32Array = app.acad.ray_angles()
	var r := rays.size()
	if idx < 0:
		return "-"
	if idx < r:
		var deg := int(round(rad_to_deg(rays[idx])))
		var side := "tam önde" if absi(deg) < 5 else ("%d° solda" % deg if deg > 0 else "%d° sağda" % -deg)
		var lid: PackedFloat32Array = app.acad.lidar(sel)
		var dist := lid[idx] if idx < lid.size() else 0.0
		return "LIDAR, %s ışın (%s m)" % [side, UI.num(dist, 0)]
	var cam: PackedFloat32Array = app.acad.camera_info()
	if cam.size() >= 4 and idx < r + 12:
		var j := (idx - r) / 4
		var objs: PackedFloat32Array = app.acad.camera_objects(sel)
		var what := "nesne yok"
		if j * 3 + 2 < objs.size():
			var cls := int(objs[j * 3 + 2])
			if cls == 3:
				what = "yaya, %s m" % UI.num(objs[j * 3], 0)
			elif cls == 2:
				what = "engel, %s m" % UI.num(objs[j * 3], 0)
			elif cls == 1:
				what = "yol kenarı"
		return "kamera, %d. nesne (%s)" % [j + 1, what]
	return "kendi hızı"


## Bir neslin özeti için anlatıcı cümlesi
static func _narrate(s: Dictionary) -> String:
	var pop := int(s["population"])
	var e: Dictionary = s["ends"]
	var causes := [["wall", "kenara çarptı"], ["obstacle", "engele çarptı"], ["pedestrian", "yayaya çarptı"],
		["pedestrian_danger", "yayanın yakınından hızla geçti"], ["stuck", "takılıp kaldı"],
		["timeout", "süre dolana kadar sürdü"], ["wrong_way", "ters yöne gitti"]]
	causes.sort_custom(func(a, b): return int(e.get(a[0], 0)) > int(e.get(b[0], 0)))
	var parts := []
	for c in causes:
		var k := int(e.get(c[0], 0))
		if k > 0 and parts.size() < 3:
			parts.append("%d'%s %s" % [k, _poss(k), c[1]])
	var out := "%d arabadan " % pop + (", ".join(parts) if parts.size() > 0 else "hiçbiri elenmedi") + "."
	var laps := int(s["laps"])
	if laps > 0:
		out += " %d araba turu tamamladı (en hızlısı %s sn)." % [laps, UI.num(float(s["best_lap_time"]))]
	else:
		out += " Henüz tur atan yok."
	out += " En iyi araba pistte %%%d ilerledi." % int(round(float(s["best_progress"]) * 100))
	return out


## Sayıdan sonra iyelik eki: 1'i, 2'si, 6'sı, 10'u, 40'ı, 100'ü
static func _poss(n: int) -> String:
	if n == 0:
		return "ı"
	if n % 10 != 0:
		return ["", "i", "si", "ü", "ü", "i", "sı", "si", "i", "u"][n % 10]
	if n % 100 != 0:
		return ["", "u", "si", "u", "ı", "si", "ı", "i", "i", "ı"][(n / 10) % 10]
	if n % 1000 != 0:
		return "ü"
	return "i"
