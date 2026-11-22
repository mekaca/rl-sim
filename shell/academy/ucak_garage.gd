extends Control
## Uçak Akademisi'nin garajı: uçağın bildikleri (pusula ve uçuş göstergeleri her zaman açık, inişte
## radar irtifa ve ILS; başlangıçtaki göstergelerin önizlemesi) ve eğitim seçenekleri (seviye izin
## veriyorsa müfredat, "Çeşitli yaklaşmalar" ve "Eğitimde rüzgâr"), beyin ve öğrenme (katman, nöron,
## öğrenme hızı, seviye izin veriyorsa keşif, paralel uçak sayısı), ödül (seviyenin ödül kartları,
## kaydırıcılar, "Kodu göster"). Bütçe göstergesi canlı.
## İlk eğitim (seviye hiç sınanmadıysa): bütün denetimler kapalı, hazır kurulum eğitilir; garaj ilk
## sınavdan sonra açılır (kesif.gd).

const UI := preload("res://academy/ui.gd")
const Kesif := preload("res://academy/kesif.gd")
const Charts := preload("res://academy/charts.gd")
const UcakCharts := preload("res://academy/ucak_charts.gd")

const LEARNING := [
	["yavas", "Yavaş", "Küçük adımlar: kararlı ama çok tur ister."],
	["orta", "Orta", "Orta büyüklükte adımlar."],
	["hizli", "Hızlı", "Büyük adımlar: çabuk öğrenir, ama beyin bazen zıplar ve unutur."],
]
const EXPLORATION := [
	["az", "Az", "σ 0,25: beyin kararlarına az rastgelelik katar. Uçuşlar düzgün, ama yeni hareketleri geç keşfeder."],
	["orta", "Orta", "σ 0,5: dengeli. Eğitim ilerledikçe beyin gürültüyü kendisi azaltır."],
	["cok", "Çok", "σ 1: her kararı büyük bir rastgelelikle dener. Başta uçaklar savrulur; ama tek başına bulamayacağı yolları bulabilir."],
]

var app
var airfield
var setup: Dictionary = {}
var def: Dictionary = {}
var route: Dictionary = {}
var landing := false
var m_neurons: Array
var brain_view
var inputs_label: Label
var learn_buttons: Array = []
var learn_text: Label
var expl_buttons: Array = []
var expl_text: Label
var wind_btn: Button
var variety_btn: Button
var variety_label: Label
var curr_label: Label
var err_label: Label
var start_btn: Button
var reward_box: VBoxContainer
var params_box: VBoxContainer
var code_view: CodeEdit
var neuron_slider: HSlider
var reward_cards: Array = []
var _last_reward := ""


func open(_args: Dictionary) -> void:
	airfield = app.airfield
	def = app.level_def(app.level_id)
	setup = JSON.parse_string(airfield.setup_json())
	route = JSON.parse_string(airfield.route_json(false))
	landing = String(def.get("task", "route")) == "landing"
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
	m_neurons = UI.meter("Beyin")
	m_neurons[0].custom_minimum_size.x = 210
	top.add_child(m_neurons[0])
	root.add_child(top)

	var body := UI.hbox(16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	# ---------------------------------------------------------------- uçak ve eğitim
	var sc := _column(body, "UÇAK VE EĞİTİM")
	sc.add_child(_fixed_sensor("Pusula", UI.GREEN,
		"Pistteki nişan noktasının ve pistin sonunun yeri, uçağa göre (ileri, sol, yukarı) ve uzaklığı." if landing else
		"Sıradaki iki rota noktasının yeri, uçağa göre (ileri, sol, yukarı) ve uzaklığı."))
	sc.add_child(_fixed_sensor("Uçuş göstergeleri", UI.SKY_L,
		"Kendi hızı, ne kadar yatık ve eğik durduğu, ne hızla döndüğü, irtifa, motorun gücü, tekerlekler yerde mi. Rüzgârı ölçmez."))
	if landing:
		sc.add_child(_fixed_sensor("İniş göstergeleri (ILS)", UI.ORANGE_L,
			"Radar irtifa (yere yakınken hassas) ve dikey hız; pist ekseninden sapma, süzülüş yolundan sapma ve burnun pist yönünden sapması."))
	if bool(lim.get("curriculum_option", false)):
		sc.add_child(HSeparator.new())
		var cr: Array = UI.slider_row("Müfredat", 0, 100, 5, roundf(float(setup.get("curriculum", 0.0)) * 100.0),
			func(x: float) -> String: return "%%%d kolay başlar" % int(x),
			_set_curriculum)
		sc.add_child(cr[0])
		curr_label = UI.para("", 13, UI.MUTED)
		sc.add_child(curr_label)
	if bool(lim.get("variety_option", false)):
		sc.add_child(HSeparator.new())
		variety_btn = UI.button("Çeşitli yaklaşmalar", "Toggle", _toggle_variety)
		variety_btn.toggle_mode = true
		variety_btn.custom_minimum_size.y = 40
		sc.add_child(variety_btn)
		variety_label = UI.para("", 13, UI.MUTED)
		sc.add_child(variety_label)
	if bool(lim.get("wind_option", false)):
		sc.add_child(HSeparator.new())
		wind_btn = UI.button("Eğitimde rüzgâr", "Toggle", _toggle_wind)
		wind_btn.toggle_mode = true
		wind_btn.custom_minimum_size.y = 40
		sc.add_child(wind_btn)
		sc.add_child(UI.para("Açıksa uçak eğitimde de seviyenin rüzgârıyla uçar.", 13, UI.MUTED))
	# Eğitimde uçağın göstergeleri böyle görünecek: başlangıçta. İniş seviyesinde "Çeşitli yaklaşmalar" ya
	# da "Eğitimde rüzgâr" da varsa sütun taşmasın diye önizleme yok (göstergeleri ILS kartı anlatıyor;
	# canlısı eğitim ekranında)
	if not (landing and (variety_btn != null or wind_btn != null)):
		sc.add_child(HSeparator.new())
		sc.add_child(UI.label("Uçağın göstergeleri (başlangıçta)", 14, UI.TEXT2))
		var demo := UcakCharts.Pfd.new()
		demo.custom_minimum_size = Vector2(300, 200)
		demo.landing = landing
		demo.values = _start_values()
		sc.add_child(demo)

	# ---------------------------------------------------------------- beyin ve öğrenme
	var bcol := _column(body, "BEYİN VE ÖĞRENME")
	brain_view = Charts.BrainView.new()
	brain_view.show_bars = false
	brain_view.custom_minimum_size = Vector2(240, 170)
	bcol.add_child(brain_view)
	# Keşif düğmeleri de sütundaysa sütun taşmasın: beyin şeması kısalır (BrainView._ready boyunu ezdiği
	# için ağaca girdikten sonra), öğrenme yönteminin başlığı düğmelerle aynı satırda
	var tight := bool(lim.get("exploration_option", false))
	if tight:
		brain_view.custom_minimum_size = Vector2(240, 96)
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
	var mrow := UI.hbox(6)
	if tight:
		mrow.add_child(UI.label("Öğrenme yöntemi", 14, UI.TEXT2))
	else:
		bcol.add_child(UI.label("Öğrenme yöntemi", 14, UI.TEXT2))
	var ga := UI.button("Evrim", "Toggle")
	ga.disabled = true
	ga.tooltip_text = "Sürüş Akademisi'nde"
	ga.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mrow.add_child(ga)
	var ppo := UI.button("PPO (pekiştirmeli)", "Toggle")
	ppo.toggle_mode = true
	ppo.button_pressed = true
	ppo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mrow.add_child(ppo)
	bcol.add_child(mrow)
	bcol.add_child(UI.label("Öğrenme hızı", 14, UI.TEXT2))
	var lrow := UI.hbox(6)
	for opt in LEARNING:
		var b := UI.button(opt[1], "Toggle")
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 36)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_set_learning.bind(String(opt[0])))
		learn_buttons.append([String(opt[0]), b])
		lrow.add_child(b)
	bcol.add_child(lrow)
	learn_text = UI.para("", 13, UI.MUTED)
	bcol.add_child(learn_text)
	if bool(lim.get("exploration_option", false)):
		bcol.add_child(UI.label("Keşif (eğitimin başındaki rastgelelik)", 14, UI.TEXT2))
		var xrow := UI.hbox(6)
		for opt in EXPLORATION:
			var b := UI.button(opt[1], "Toggle")
			b.toggle_mode = true
			b.custom_minimum_size = Vector2(0, 36)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.pressed.connect(_set_exploration.bind(String(opt[0])))
			expl_buttons.append([String(opt[0]), b])
			xrow.add_child(b)
		bcol.add_child(xrow)
		expl_text = UI.para("", 13, UI.MUTED)
		bcol.add_child(expl_text)
	bcol.add_child(UI.slider_row("Paralel uçak", 4, int(lim.get("max_planes", 64)), 4, int(setup.get("planes", 64)),
		func(x: float) -> String: return "%d uçak" % int(x),
		_set_planes)[0])
	bcol.add_child(UI.para("Tek bir beyin var; paralel uçaklar onun kopyalarıyla aynı anda uçar. Her turda hepsinin deneyimi (uçak başına 5,1 sn) toplanır ve beyin bir kez güncellenir: çok uçak, tur başına çok deneyim.", 13, UI.MUTED))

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
	start_btn = UI.button("Eğitime başla  →", "Primary", _start)
	start_btn.custom_minimum_size.x = 240
	bottom.add_child(start_btn)
	root.add_child(bottom)

	_build_reward_cards()
	_changed()
	# İlk eğitim olduğu gibi: seviye hiç sınanmadıysa denetimler kapalı, hazır kurulum eğitilir; garaj
	# ilk sınavdan sonra açılır (kesif.gd)
	if app.first_training(app.level_id):
		Kesif.lock_garage(root, [back_btn, start_btn, code_btn])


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


## Her zaman açık bir sensörün kartı
func _fixed_sensor(title: String, col: Color, text: String) -> Control:
	var c: Array = UI.card("", "Card2", 4)
	var h := UI.hbox(8)
	var t := UI.label(title, 15, col, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	h.add_child(UI.chip("her zaman açık", UI.MUTED))
	c[1].add_child(h)
	c[1].add_child(UI.para(text, 13))
	return c[0]


## Başlangıçtaki göstergeler: pistin başında duran uçak ya da süzülüş yolundaki uçak
func _start_values() -> Dictionary:
	var hd := float(route.get("runway", {}).get("heading", 0.0))
	var compass := fposmod(90.0 - rad_to_deg(hd), 360.0)
	var v := {"heading": compass, "engine": 0.0, "pitch": 0.0, "roll": 0.0, "vs": 0.0, "airspeed": 0.0, "altitude": 0.0, "on_ground": true}
	var ld = route.get("landing", null)
	if ld is Dictionary:
		var glide := deg_to_rad(float(ld.get("glide_deg", 3.0)))
		var spd := float(ld.get("speed", 33.0))
		v = {"heading": compass, "engine": 0.15, "pitch": 4.0, "roll": 0.0, "vs": -spd * sin(glide), "airspeed": spd,
			"altitude": float(ld.get("start_dist", 1000.0)) * tan(glide), "on_ground": false, "glide_err": 0.0,
			"centerline": 0.0, "target_bearing": 0.0, "target_dist": float(ld.get("start_dist", 1000.0)), "target_name": "nişan noktasına"}
		return v
	var wps: Array = route.get("waypoints", [])
	if not wps.is_empty():
		var s := UcakCharts.Yardim.v3(route["runway"]["start"])
		var w := UcakCharts.Yardim.v3(wps[0])
		var d := Vector3(w.x - s.x, 0, w.z - s.z)
		var brg := rad_to_deg(atan2(-d.z, d.x))
		v["target_bearing"] = wrapf(rad_to_deg(hd) - brg, -180.0, 180.0)
		v["target_dist"] = (w - s).length()
		v["target_name"] = "1. noktaya"
	return v


func _rewards() -> Array:
	var out: Array = []
	for c in def.get("rewards", []):
		out.append([String(c["file"]), String(c["title"]), String(c["text"])])
	if out.is_empty():
		out.append([String(setup["reward"]), String(setup["reward"]).get_basename(), ""])
	return out


func _build_reward_cards() -> void:
	for c in reward_box.get_children():
		c.queue_free()
	reward_cards.clear()
	reward_box.add_child(UI.label("Ödül programı", 14, UI.TEXT2))
	for opt in _rewards():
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
	var params = JSON.parse_string(airfield.reward_params_json(setup["reward"]))
	code_view.text = airfield.reward_source(setup["reward"])
	if not params is Array:
		return
	if params.size() > 0:
		params_box.add_child(UI.label("Kaydırıcılar", 14, UI.TEXT2))
	var cur: Dictionary = setup.get("params", {}) if setup.get("params", {}) is Dictionary else {}
	for p in params:
		var name: String = p["name"]
		var lo := float(p["min"])
		var hi := float(p["max"])
		var val := float(cur.get(name, p["default"]))
		# Adım aralığın yüzde biri ile binde biri arasında "yuvarlak" bir sayı (0,001 · 0,01 · 0,1 · 1)
		var span := maxf(hi - lo, 1e-6)
		var e := floori(log(span) / log(10.0) + 1e-4) - 2
		var step := pow(10.0, e)
		var title: String = p["label"] if String(p["label"]) != "" else name
		var digits := clampi(-e, 0, 4)
		var fmt := func(x: float) -> String: return UI.num(x, digits)
		params_box.add_child(UI.slider_row(title, lo, hi, step, val, fmt, _set_param.bind(name))[0])


func _changed(rebuild_params: bool = true) -> void:
	var lim: Dictionary = def["limits"]
	var layers := int(setup["brain"]["layers"])
	neuron_slider.max_value = maxi(2, int(lim["max_neurons"]) / layers)
	if int(setup["brain"]["neurons"]) > neuron_slider.max_value:
		neuron_slider.value = neuron_slider.max_value
	var text: String = app.plane_setup_json(setup)
	var cost = JSON.parse_string(airfield.cost_json(text))
	if not cost is Dictionary:
		cost = {}
	UI.set_meter(m_neurons, float(cost.get("neurons", 0)), float(cost.get("max_neurons", 1)),
		"%d / %d nöron" % [int(cost.get("neurons", 0)), int(cost.get("max_neurons", 0))])
	var err: String = cost.get("error", "")
	err_label.text = "" if err == "" else "Bütçeye uymuyor: " + err
	start_btn.disabled = err != ""
	# Beyin şeması: girdiler → gizli katmanlar → 4 çıkış
	var inputs := int(cost.get("inputs", 22 if landing else 20))
	var sizes := PackedInt32Array([inputs])
	for i in layers:
		sizes.append(int(setup["brain"]["neurons"]))
	sizes.append(4)
	brain_view.layers = sizes
	var zeros := PackedFloat32Array()
	for s in sizes:
		for i in s:
			zeros.append(0.0)
	brain_view.acts = zeros
	brain_view.queue_redraw()
	var hidden := Array(sizes.slice(1, sizes.size() - 1)).map(func(x): return str(x))
	var parts := "pusula 8, uçuş göstergeleri 12"
	if inputs > 20:
		# İnişte: radar irtifa, dikey hız ve ILS (eksenden ve süzülüş yolundan sapma, pist yönünden sapma)
		parts += ", iniş %d: radar irtifa, dikey hız, ILS: eksenden sapma, ILS: süzülüş yolundan sapma, pist yönünden sapma" % (inputs - 20)
	inputs_label.text = "%d giriş (%s) → %s → 4 çıkış: irtifa dümeni, kanatçık, istikamet dümeni, gaz" % [inputs, parts, " → ".join(hidden)]
	var lr := String(setup.get("learning", "orta"))
	for lb in learn_buttons:
		(lb[1] as Button).button_pressed = lb[0] == lr
	for opt in LEARNING:
		if opt[0] == lr:
			learn_text.text = opt[2]
	if expl_text != null:
		var ex := String(setup.get("exploration", "orta"))
		for xb in expl_buttons:
			(xb[1] as Button).button_pressed = xb[0] == ex
		for opt in EXPLORATION:
			if opt[0] == ex:
				expl_text.text = opt[2]
	if curr_label != null:
		var pc := int(round(float(setup.get("curriculum", 0.0)) * 100.0))
		if landing:
			curr_label.text = "Eğitim uçuşlarının %%%d'i piste yakın başlar (nişan noktasına 40 m ile 1 km arasında). Sınav her zaman yaklaşmanın başından başlar." % pc
		else:
			curr_label.text = "Eğitim uçuşlarının %%%d'i pistte değil, kalkıştan hemen sonra havada başlar (pistin 350 m ilerisinde, 25 m yükseklikte). Sınav her zaman pistten başlar." % pc
		if pc == 0:
			curr_label.text = "Kapalı: bütün eğitim uçuşları sınavdaki gibi %s başlar." % ("yaklaşmanın başından" if landing else "pistin başından")
	if wind_btn != null:
		wind_btn.button_pressed = bool(setup.get("wind_training", false))
	if variety_btn != null:
		var on := bool(setup.get("variety", true))
		variety_btn.button_pressed = on
		if on:
			variety_label.text = "Açık: her eğitim yaklaşması biraz farklı yerden başlar (eksenin 50 m'ye kadar sağı ya da solu, süzülüş yolunun ±10 m'si, burun ±8° yana dönük). Deneme uçuşları hizalı başlar; sınav pistin 45 m solundan."
		else:
			variety_label.text = "Kapalı: bütün eğitim yaklaşmaları süzülüş yolunun tam üstünde, pistle hizalı başlar. Deneme uçuşları da hizalı başlar; sınav pistin 45 m solundan."
	for rc in reward_cards:
		(rc[1] as Button).button_pressed = rc[0] == setup["reward"]
	if rebuild_params or _last_reward != setup["reward"]:
		_last_reward = setup["reward"]
		_build_params()


func _set_brain(x: float, key: String) -> void:
	setup["brain"][key] = int(x)
	_changed(false)


func _set_planes(x: float) -> void:
	setup["planes"] = int(x)
	_changed(false)


func _set_learning(which: String) -> void:
	setup["learning"] = which
	_changed(false)


func _set_exploration(which: String) -> void:
	setup["exploration"] = which
	_changed(false)


func _set_curriculum(x: float) -> void:
	setup["curriculum"] = x / 100.0
	_changed(false)


func _toggle_variety() -> void:
	setup["variety"] = not bool(setup.get("variety", true))
	_changed(false)


func _toggle_wind() -> void:
	setup["wind_training"] = not bool(setup.get("wind_training", false))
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


func _toggle_code(btn: Button) -> void:
	code_view.visible = not code_view.visible
	btn.text = "Kodu gizle" if code_view.visible else "Kodu göster"


func _apply() -> bool:
	var err: String = airfield.set_setup_json(app.plane_setup_json(setup))
	if err != "":
		err_label.text = err
		return false
	app.remember_setup(setup)
	return true


func _start() -> void:
	if not _apply():
		return
	if airfield.start_training(app.attempt_seed(app.level_id)):
		app.go("training", {"mode": "train"})
	else:
		err_label.text = airfield.last_error()
