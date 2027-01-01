extends Control
## Uçak Akademisi'nin garajı: uçağın bildikleri (pusula ve uçuş göstergeleri her zaman açık, inişte
## radar irtifa ve ILS; başlangıçtaki göstergelerin önizlemesi) ve eğitim seçenekleri (seviye izin
## veriyorsa müfredat, "Çeşitli yaklaşmalar" ve "Eğitimde rüzgâr"; meydan turunda eğitim uçuşlarının
## başladığı yerlerin payları), beyin ve öğrenme (katman, nöron,
## öğrenme hızı, seviye izin veriyorsa keşif, paralel uçak sayısı), ödül (seviyenin ödül kartları,
## kaydırıcılar, "Kodu göster"). Bütçe göstergesi canlı.
## İlk eğitim (seviye hiç sınanmadıysa): bütün denetimler kapalı, hazır kurulum eğitilir; garaj ilk
## sınavdan sonra açılır (kesif.gd).

const UI := preload("res://academy/ui.gd")
const Garaj := preload("res://academy/garaj.gd")
const Kesif := preload("res://academy/kesif.gd")
const OdulEditoru := preload("res://academy/odul_editoru.gd")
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

## Meydan turunda eğitim uçuşlarının başlayabildiği yerler (`setup.starts` sırasıyla)
const STARTS := ["Pist başı", "Rotanın ortası", "Son yaklaşma"]

var app
## Atölye ajan şeması (garaj.gd)
var sema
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
## Meydan turu: eğitim uçuşlarının nereden başlayacağı (pist başı, rota, son yaklaşma)
var circuit := false
var start_values: Array = []
var start_label: Label
var err_label: Label
var start_btn: Button
var reward_box: VBoxContainer
var params_box: VBoxContainer
var code_view: CodeEdit
## Ödül editörü: kaydırıcılar ve düzenlenebilir kod paneli (odul_editoru.gd)
var editor
var neuron_slider: HSlider
var reward_cards: Array = []
var _last_reward := ""


func open(_args: Dictionary) -> void:
	airfield = app.airfield
	def = app.level_def(app.level_id)
	setup = JSON.parse_string(airfield.setup_json())
	route = JSON.parse_string(airfield.route_json(false))
	landing = String(def.get("task", "route")) == "landing"
	circuit = String(def.get("task", "route")) == "circuit"
	var lim: Dictionary = def["limits"]

	var gj: Dictionary = Garaj.build(self, app)
	var root: VBoxContainer = gj["root"]
	sema = gj["sema"]
	sema.summary_fn = func() -> Dictionary: return Garaj.summary(self, "ucak")
	sema.locked = app.first_training(app.level_id)

	var top := UI.hbox(18)
	var back_btn := UI.button("←  Brifing", "Ghost", func() -> void: app.go("briefing"))
	top.add_child(back_btn)
	var tt := UI.vbox(0)
	tt.add_child(UI.label("Seviye %d · %s" % [int(def["number"]), def["title"]], 13, UI.MUTED))
	tt.add_child(UI.label("Garaj", 30, UI.TEXT, true))
	tt.queue_free()
	m_neurons = UI.meter("Beyin")
	m_neurons[0].custom_minimum_size.x = 210
	top.add_child(m_neurons[0])

	var body: VBoxContainer = gj["inspector"]

	# ---------------------------------------------------------------- uçak ve eğitim
	var sc := _column(body, "UÇAK VE EĞİTİM")
	sc.add_child(_fixed_sensor("Pusula", UI.GREEN,
		"Pistteki nişan noktasının ve pistin sonunun yeri, uçağa göre (ileri, sol, yukarı) ve uzaklığı." if landing else
		"Sıradaki iki rota noktasının yeri, uçağa göre (ileri, sol, yukarı) ve uzaklığı." + (" Son noktadan sonra nişan noktası ve pistin sonu." if circuit else "")))
	sc.add_child(_fixed_sensor("Uçuş göstergeleri", UI.SKY_L,
		"Kendi hızı, ne kadar yatık ve eğik durduğu, ne hızla döndüğü, irtifa, motorun gücü, tekerlekler yerde mi. Rüzgârı ölçmez."))
	if landing or circuit:
		sc.add_child(_fixed_sensor("İniş göstergeleri (ILS)", UI.ORANGE_L,
			"Radar irtifa (yere yakınken hassas) ve dikey hız; pist ekseninden sapma, süzülüş yolundan sapma ve burnun pist yönünden sapması."
			+ (" Üç sapma göstergesi yalnızca son noktadan sonra çalışır." if circuit else ""),
			"son yaklaşmada" if circuit else "her zaman açık"))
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

	# ---------------------------------------------------------------- dünya: başlangıç yerleri
	if bool(lim.get("starts_option", false)):
		var wc := _column(body, "DÜNYA · BAŞLANGIÇ YERLERİ")
		wc.add_child(UI.para("Eğitim uçuşlarının ne kadarı nereden başlasın? Her yere 0–4 pay ver: ikisine eşit pay verirsen uçuşlar yarı yarıya bölünür; payı 0 olan yerden hiçbir uçuş başlamaz.", 14, UI.TEXT2))
		var shares: Array = setup.get("starts", [1, 0, 0])
		for k in STARTS.size():
			var row: Array = UI.slider_row(STARTS[k], 0, 4, 1, float(shares[k]),
				func(_x: float) -> String: return "",
				_set_start.bind(k))
			start_values.append(row[2])
			wc.add_child(row[0])
		start_label = UI.para("", 13, UI.MUTED)
		wc.add_child(start_label)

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
	# Kaydırıcılar ve düzenlenebilir kod paneli (kullan → değiştir → yarat; odul_editoru.gd)
	editor = OdulEditoru.new()
	editor.garage = self
	editor.core = airfield
	editor.to_json = app.plane_setup_json
	rcol.add_child(editor)
	editor.build()
	params_box = editor.params_box
	code_view = editor.code_view

	# ---------------------------------------------------------------- alt çubuk
	var bottom := UI.hbox(12)
	bottom.add_child(top)
	err_label = UI.label("", 15, UI.RED)
	err_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(err_label)
	start_btn = UI.button("Eğitime başla  →", "Primary", _start)
	start_btn.custom_minimum_size.x = 240
	bottom.add_child(start_btn)
	root.add_child(bottom)

	_build_reward_cards()
	_changed()
	# "Ödülü Sen Yaz" seviyesi (free_garage): kod paneli ve alanlar açık gelir; kilit yok (app.first_training)
	if bool(def.get("free_garage", false)):
		editor.expand()
	# İlk eğitim olduğu gibi: seviye hiç sınanmadıysa denetimler kapalı, hazır kurulum eğitilir; garaj
	# ilk sınavdan sonra açılır (kesif.gd)
	if app.first_training(app.level_id):
		Kesif.lock_garage(root, [back_btn, start_btn] + editor.keep_controls())


func _column(parent: Control, title: String) -> VBoxContainer:
	return Garaj.section(parent, title)


## Her zaman açık bir sensörün kartı
func _fixed_sensor(title: String, col: Color, text: String, when := "her zaman açık") -> Control:
	var c: Array = UI.card("", "Card2", 4)
	var h := UI.hbox(8)
	var t := UI.label(title, 15, col, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	h.add_child(UI.chip(when, UI.MUTED))
	c[1].add_child(h)
	c[1].add_child(UI.para(text, 13))
	return c[0]


## Başlangıçtaki göstergeler: pistin başında duran uçak ya da süzülüş yolundaki uçak
func _start_values() -> Dictionary:
	var hd := float(route.get("runway", {}).get("heading", 0.0))
	var compass := fposmod(90.0 - rad_to_deg(hd), 360.0)
	var v := {"heading": compass, "engine": 0.0, "pitch": 0.0, "roll": 0.0, "vs": 0.0, "airspeed": 0.0, "altitude": 0.0, "on_ground": true}
	var ld = route.get("landing", null)
	if ld is Dictionary and not circuit:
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


## Kaydırıcılar ve kod kurulumun kartından ya da düzenlenmiş kodundan (odul_editoru.gd)
func _build_params() -> void:
	editor.load_from_setup()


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
		parts += ", iniş 5: radar irtifa, dikey hız, ILS: eksenden sapma, ILS: süzülüş yolundan sapma, pist yönünden sapma"
	if inputs > 25:
		parts += ", sıra inişte mi 1"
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
	if start_label != null:
		var pc: Array = start_percents(cost.get("starts", []))
		var own: Array = setup.get("starts", [1, 0, 0])
		for k in start_values.size():
			(start_values[k] as Label).text = "%d pay · %%%d" % [int(own[k]), int(pc[k])]
		if int(pc[0]) == 100:
			start_label.text = "Bütün eğitim uçuşları pist başından başlar, sınavdaki gibi."
		else:
			start_label.text = "Rotadan başlayan uçuş, noktalardan birinin yakınında ve havada başlar; son yaklaşmadan başlayan, pistin 1 km kadar gerisinde. Deneme uçuşları ve sınav her zaman pist başından."
	if wind_btn != null:
		wind_btn.button_pressed = bool(setup.get("wind_training", false))
	if variety_btn != null:
		var on := bool(setup.get("variety", true))
		variety_btn.button_pressed = on
		if on:
			variety_label.text = "Açık: her eğitim yaklaşması biraz farklı yerden başlar (eksenin 50 m'ye kadar sağı ya da solu, süzülüş yolunun ±10 m'si, burun ±8° yana dönük). Deneme uçuşları hizalı başlar; sınav pistin 45 m solundan."
		else:
			variety_label.text = "Kapalı: bütün eğitim yaklaşmaları süzülüş yolunun tam üstünde, pistle hizalı başlar. Deneme uçuşları da hizalı başlar; sınav pistin 45 m solundan."
	if rebuild_params or _last_reward != setup["reward"]:
		_last_reward = setup["reward"]
		_build_params()
	editor.mark_cards(reward_cards)
	# Ödül kodu derlenmiyorsa eğitim başlamaz (bütçe hatası önce yazılır)
	if err == "" and editor.has_error():
		err_label.text = editor.blocking_error()
		start_btn.disabled = true
	if sema != null:
		sema.refresh()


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


func _set_start(x: float, k: int) -> void:
	var s: Array = (setup.get("starts", [1, 0, 0]) as Array).duplicate()
	s[k] = x
	setup["starts"] = s
	_changed(false)


## Başlangıç payları (toplamı 1) → yüzdeler; toplamı 100 kalsın diye fark en büyüğe eklenir
static func start_percents(shares: Array) -> Array:
	if shares.size() != 3:
		return [100, 0, 0]
	var out: Array = shares.map(func(x) -> int: return int(round(float(x) * 100.0)))
	out[out.find(out.max())] += 100 - (out[0] + out[1] + out[2])
	return out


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
		# Başka karta geçmek koddaki düzenlemeyi atar (kartın ipucu söyler)
		setup.erase("reward_code")
	_changed()


func _apply() -> bool:
	editor.flush()
	if editor.has_error():
		err_label.text = editor.blocking_error()
		return false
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
