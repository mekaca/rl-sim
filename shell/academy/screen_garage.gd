extends Control
## Garaj: sensörler (araba üstten, ışınlar ve kamera alanı canlı), beyin (katman, nöron,
## popülasyon), ödül (program kartları, kaydırıcılar, "Kodu göster"). Bütçe göstergeleri canlı.
## İlk eğitim (seviye hiç sınanmadıysa): bütün denetimler kapalı, hazır kurulum eğitilir; garaj ilk
## sınavdan sonra açılır (kesif.gd).

const UI := preload("res://academy/ui.gd")
const Kesif := preload("res://academy/kesif.gd")
const Charts := preload("res://academy/charts.gd")

const REWARD_CARDS := [
	["akademi_hayatta_kal.py", "Hayatta kal", "Her saniye için ödül, çarpınca ceza."],
	["akademi_hiz.py", "Hız", "Ne kadar hızlıysan o kadar ödül."],
	["akademi_ilerleme.py", "İlerleme", "Pist boyunca gidilen her metre için ödül."],
	["akademi_guvenli.py", "Güvenli sürüş", "İlerleme ödülü; çarpma, yaya ve bekleme cezaları, hız sınırı."],
]

var app
var setup: Dictionary = {}
var def: Dictionary = {}
var m_points: Array
var m_neurons: Array
var preview: Control
var brain_view
var inputs_label: Label
var cam_text: Label
var cam_buttons: Array = []
var err_label: Label
var start_btn: Button
var reward_box: VBoxContainer
var params_box: VBoxContainer
var code_view: CodeEdit
var neuron_slider: HSlider
var reward_cards: Array = []


## Arabayı üstten, LIDAR ışınları ve kamera alanıyla çizen önizleme
class SensorPreview extends Control:
	var rays := 5
	var fov := 120.0
	var rng := 30.0
	var cam_on := false
	var cam_fov := 70.0
	var cam_rng := 25.0

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, size.y - 34)
		var scale := (size.y - 60) / 60.0
		draw_rect(Rect2(Vector2.ZERO, size), Color("0a1017"))
		for r in [10, 20, 30, 40, 50, 60]:
			draw_arc(c, r * scale, PI, TAU, 40, Color("16212c"), 1.0)
		if cam_on:
			var pts := PackedVector2Array([c])
			for k in 21:
				var a := deg_to_rad(-cam_fov * 0.5 + cam_fov * k / 20.0)
				pts.append(c + Vector2(sin(a), -cos(a)) * cam_rng * scale)
			draw_colored_polygon(pts, Color(0.91, 0.47, 0.98, 0.16))
			draw_polyline(pts + PackedVector2Array([c]), Color(0.91, 0.47, 0.98, 0.6), 1.0)
		for k in rays:
			var a := 0.0 if rays == 1 else deg_to_rad(-fov * 0.5 + fov * k / float(rays - 1))
			if fov >= 359.0 and rays > 1:
				a = deg_to_rad(-180.0 + 360.0 * k / float(rays))
			var dir := Vector2(sin(a), -cos(a))
			draw_line(c, c + dir * rng * scale, Color(0.22, 0.74, 0.97, 0.8), 1.5)
			draw_circle(c + dir * rng * scale, 2.5, UI.SKY)
		draw_rect(Rect2(c - Vector2(9, 14), Vector2(18, 28)), UI.STAR)
		draw_rect(Rect2(c - Vector2(7, 6), Vector2(14, 8)), Color("2a3542"))
		draw_string(UI.font(), Vector2(8, 18), "üstten görünüş · halkalar 10 m", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.DIM)


func open(_args: Dictionary) -> void:
	def = app.level_def(app.level_id)
	setup = JSON.parse_string(app.acad.setup_json())
	var lim: Dictionary = def["limits"]

	var root := UI.vbox(14)
	var m := UI.margin(root, 28, 18, 28, 20)
	add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var top := UI.hbox(18)
	var back_btn := UI.button("←  Brifing", "Ghost", func() -> void: app.go("briefing"))
	top.add_child(back_btn)
	var tt := UI.vbox(0)
	tt.add_child(UI.label("Seviye %d · %s" % [int(def["number"]), def["title"]], 13, UI.MUTED))
	tt.add_child(UI.label("Garaj", 30, UI.TEXT, true))
	top.add_child(tt)
	top.add_child(UI.spacer())
	m_points = UI.meter("Sensör puanı")
	m_points[0].custom_minimum_size.x = 210
	top.add_child(m_points[0])
	m_neurons = UI.meter("Beyin")
	m_neurons[0].custom_minimum_size.x = 210
	top.add_child(m_neurons[0])
	root.add_child(top)

	var body := UI.hbox(16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	# ---------------------------------------------------------------- sensörler
	var sc := _column(body, "SENSÖRLER")
	preview = SensorPreview.new()
	preview.custom_minimum_size = Vector2(260, 210)
	sc.add_child(preview)
	sc.add_child(UI.label("LIDAR", 16, UI.SKY_L, true))
	var lidar: Dictionary = setup["lidar"]
	sc.add_child(UI.slider_row("Işın sayısı", 1, int(lim.get("max_rays", 32)), 1, int(lidar["rays"]),
		func(x: float) -> String: return "%d" % int(x),
		_set_lidar.bind("rays"))[0])
	sc.add_child(UI.slider_row("Görüş açısı", 30, 360, 10, float(lidar["fov_deg"]),
		func(x: float) -> String: return "%d°" % int(x),
		_set_lidar.bind("fov_deg"))[0])
	sc.add_child(UI.slider_row("Menzil", 5, 60, 1, float(lidar["range_m"]),
		func(x: float) -> String: return "%d m" % int(x),
		_set_lidar.bind("range_m"))[0])
	sc.add_child(UI.label("ışın başına 0,5 puan", 12, UI.DIM))
	sc.add_child(HSeparator.new())
	sc.add_child(UI.label("Kamera ve görüntü işleme", 16, UI.PED, true))
	if bool(lim.get("camera", false)):
		var row := UI.hbox(6)
		for opt in [[0, "Kapalı"], [16, "16 × 6"], [24, "24 × 8"], [32, "32 × 12"]]:
			var b := UI.button(opt[1], "Toggle")
			b.toggle_mode = true
			b.custom_minimum_size = Vector2(0, 34)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var cols: int = opt[0]
			b.pressed.connect(_set_camera.bind(cols))
			cam_buttons.append([cols, b])
			row.add_child(b)
		sc.add_child(row)
		cam_text = UI.para("", 13)
		sc.add_child(cam_text)
	else:
		sc.add_child(UI.para("Bu seviyede kamera yok. Araba yalnızca LIDAR ve kendi hızıyla görüyor.", 13, UI.DIM))

	# ---------------------------------------------------------------- beyin
	var bcol := _column(body, "BEYİN")
	brain_view = Charts.BrainView.new()
	brain_view.show_bars = false
	brain_view.custom_minimum_size = Vector2(240, 200)
	bcol.add_child(brain_view)
	inputs_label = UI.para("", 13)
	bcol.add_child(inputs_label)
	var brain: Dictionary = setup["brain"]
	bcol.add_child(UI.slider_row("Gizli katman", 1, 3, 1, int(brain["layers"]),
		func(x: float) -> String: return "%d" % int(x),
		_set_brain.bind("layers"))[0])
	var nr: Array = UI.slider_row("Katmandaki nöron", 2, int(lim["max_neurons"]), 1, int(brain["neurons"]),
		func(x: float) -> String: return "%d" % int(x),
		_set_brain.bind("neurons"))
	neuron_slider = nr[1]
	bcol.add_child(nr[0])
	bcol.add_child(UI.label("Öğrenme yöntemi", 14, UI.TEXT2))
	var mrow := UI.hbox(6)
	var ga := UI.button("Evrim", "Toggle")
	ga.toggle_mode = true
	ga.button_pressed = true
	ga.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mrow.add_child(ga)
	var ppo := UI.button("PPO (yakında)", "Toggle")
	ppo.disabled = true
	ppo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mrow.add_child(ppo)
	bcol.add_child(mrow)
	bcol.add_child(UI.slider_row("Popülasyon", 10, int(lim.get("max_population", 200)), 10, int(setup["population"]),
		func(x: float) -> String: return "%d araba" % int(x),
		_set_population)[0])
	bcol.add_child(UI.para("Evrim: her nesilde bütün arabalar dener; en iyileri seçilir, yeni nesil onların biraz değiştirilmiş kopyalarıdır.", 13, UI.MUTED))

	# ---------------------------------------------------------------- ödül
	var rcol := _column(body, "ÖDÜL")
	reward_box = UI.vbox(6)
	rcol.add_child(reward_box)
	params_box = UI.vbox(8)
	rcol.add_child(params_box)
	var code_btn := UI.button("Kodu göster", "")
	rcol.add_child(code_btn)
	code_view = CodeEdit.new()
	code_view.editable = false
	code_view.custom_minimum_size = Vector2(0, 260)
	code_view.visible = false
	code_view.gutters_draw_line_numbers = true
	rcol.add_child(code_view)
	code_btn.pressed.connect(_toggle_code.bind(code_btn))

	# ---------------------------------------------------------------- alt çubuk
	var bottom := UI.hbox(12)
	err_label = UI.label("", 15, UI.RED)
	err_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(err_label)
	var manual_btn := UI.button("Bu sensörlerle önce sen sür", "", _manual)
	bottom.add_child(manual_btn)
	start_btn = UI.button("Eğitime başla  →", "Primary", _start)
	start_btn.custom_minimum_size.x = 240
	bottom.add_child(start_btn)
	root.add_child(bottom)

	_build_reward_cards()
	_changed()
	# İlk eğitim olduğu gibi: seviye hiç sınanmadıysa denetimler kapalı, hazır kurulum eğitilir; garaj
	# ilk sınavdan sonra açılır (kesif.gd)
	if app.first_training(app.level_id):
		Kesif.lock_garage(root, [back_btn, start_btn, code_btn, manual_btn])


func _column(parent: Control, title: String) -> VBoxContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(s)
	var v := UI.vbox(10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(v)
	v.add_child(UI.label(title, 13, UI.MUTED, true))
	return v


func _reward_options() -> Array:
	var choices: Array = def.get("reward_choices", [])
	if choices.size() > 0:
		var out := []
		for c in choices:
			out.append([c["file"], c["title"], c["text"]])
		return out
	return REWARD_CARDS


func _build_reward_cards() -> void:
	for c in reward_box.get_children():
		c.queue_free()
	reward_cards.clear()
	reward_box.add_child(UI.label("Ödül programı", 14, UI.TEXT2))
	for opt in _reward_options():
		var b := Button.new()
		b.theme_type_variation = "Toggle"
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.text = "%s — %s" % [opt[1], opt[2]]
		b.custom_minimum_size.y = 44
		var file: String = opt[0]
		b.pressed.connect(_set_reward.bind(file))
		reward_cards.append([file, b])
		reward_box.add_child(b)


func _build_params() -> void:
	for c in params_box.get_children():
		c.queue_free()
	var params = JSON.parse_string(app.acad.reward_params_json(setup["reward"]))
	if not params is Array:
		return
	if params.size() > 0:
		params_box.add_child(UI.label("Kaydırıcılar", 14, UI.TEXT2))
	var cur: Dictionary = setup.get("params", {})
	for p in params:
		var name: String = p["name"]
		var lo := float(p["min"])
		var hi := float(p["max"])
		var val := float(cur.get(name, p["default"]))
		var step := 0.1 if hi - lo <= 10.0 else (1.0 if hi - lo <= 300.0 else 10.0)
		var title: String = p["label"] if String(p["label"]) != "" else name
		var fmt := _fmt_fine if step < 1.0 else _fmt_int
		params_box.add_child(UI.slider_row(title, lo, hi, step, val, fmt, _set_param.bind(name))[0])
	code_view.text = app.acad.reward_source(setup["reward"])


var _last_reward := ""


func _changed(rebuild_params: bool = true) -> void:
	var lim: Dictionary = def["limits"]
	var layers := int(setup["brain"]["layers"])
	neuron_slider.max_value = maxi(2, int(lim["max_neurons"]) / layers)
	if int(setup["brain"]["neurons"]) > neuron_slider.max_value:
		neuron_slider.value = neuron_slider.max_value
	var cost: Dictionary = JSON.parse_string(app.acad.cost_json(UI.setup_to_json(setup)))
	UI.set_meter(m_points, float(cost.get("points", 0)), float(cost.get("max_points", 1)),
		"%s / %s" % [UI.num(float(cost.get("points", 0))), UI.num(float(cost.get("max_points", 0)), 0)])
	UI.set_meter(m_neurons, float(cost.get("neurons", 0)), float(cost.get("max_neurons", 1)),
		"%d / %d nöron" % [int(cost.get("neurons", 0)), int(cost.get("max_neurons", 0))])
	var err: String = cost.get("error", "")
	err_label.text = "" if err == "" else "Bütçeye uymuyor: " + err
	start_btn.disabled = err != ""
	# Önizleme
	preview.rays = int(setup["lidar"]["rays"])
	preview.fov = float(setup["lidar"]["fov_deg"])
	preview.rng = float(setup["lidar"]["range_m"])
	var cam = setup.get("camera", null)
	preview.cam_on = cam != null
	preview.cam_rng = float(lim.get("camera_range_m", 25))
	preview.queue_redraw()
	for cb in cam_buttons:
		var b: Button = cb[1]
		b.button_pressed = (cam == null and cb[0] == 0) or (cam != null and int(cam) == cb[0])
	if cam_text != null:
		if cam == null:
			cam_text.text = "Kamera kapalı."
		else:
			var pts := {16: 3, 24: 4, 32: 5}
			cam_text.text = "%d puan · menzil %d m. Beyne giden: en yakın 3 nesnenin uzaklığı, yönü ve türü (12 giriş). Pist bilgisi yok." % [pts.get(int(cam), 4), int(lim.get("camera_range_m", 25))]
	# Beyin şeması
	var sizes := PackedInt32Array([int(cost.get("inputs", 1))])
	for i in layers:
		sizes.append(int(setup["brain"]["neurons"]))
	sizes.append(2)
	brain_view.layers = sizes
	var zeros := PackedFloat32Array()
	for s in sizes:
		for i in s:
			zeros.append(0.0)
	brain_view.acts = zeros
	brain_view.queue_redraw()
	var parts := ["%d LIDAR ışını" % int(setup["lidar"]["rays"])]
	if cam != null:
		parts.append("12 kamera değeri")
	parts.append("hız")
	inputs_label.text = "%d giriş (%s) → %s → 2 çıkış: direksiyon, gaz/fren" % [int(cost.get("inputs", 0)), ", ".join(parts), " → ".join(Array(sizes.slice(1, sizes.size() - 1)).map(func(x): return str(x)))]
	for rc in reward_cards:
		(rc[1] as Button).button_pressed = rc[0] == setup["reward"]
	if rebuild_params or _last_reward != setup["reward"]:
		_last_reward = setup["reward"]
		_build_params()


func _set_lidar(x: float, key: String) -> void:
	setup["lidar"][key] = int(x) if key == "rays" else x
	_changed(false)


func _set_brain(x: float, key: String) -> void:
	setup["brain"][key] = int(x)
	_changed(false)


func _set_population(x: float) -> void:
	setup["population"] = int(x)
	_changed(false)


func _set_camera(cols: int) -> void:
	setup["camera"] = null if cols == 0 else cols
	_changed(false)


func _set_reward(file: String) -> void:
	if setup["reward"] != file:
		setup["reward"] = file
		setup["params"] = {}
	_changed()


func _set_param(x: float, name: String) -> void:
	if not setup.has("params") or not setup["params"] is Dictionary:
		setup["params"] = {}
	setup["params"][name] = x
	_changed(false)


func _fmt_fine(x: float) -> String:
	return UI.num(x, 1)


func _fmt_int(x: float) -> String:
	return UI.num(x, 0)


func _toggle_code(btn: Button) -> void:
	code_view.visible = not code_view.visible
	btn.text = "Kodu gizle" if code_view.visible else "Kodu göster"


func _manual() -> void:
	if _apply():
		app.go("training", {"mode": "manual", "back": "garage"})


func _apply() -> bool:
	var err: String = app.acad.set_setup_json(UI.setup_to_json(setup))
	if err != "":
		err_label.text = err
		return false
	app.remember_setup(setup)
	return true


func _start() -> void:
	if not _apply():
		return
	if app.acad.start_training(app.attempt_seed(app.level_id)):
		app.go("training", {"mode": "train"})
	else:
		err_label.text = app.acad.last_error()
