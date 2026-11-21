extends Control
## Uzay Üssü'nün garajı: roket ve sensörler (dönen roket vitrini; her zaman açık sensörler; seviye izin
## veriyorsa hız sensörü (Doppler radar), yerçekimi sensörü, denetim kipi "Uçuş bilgisayarı" ya da
## "Elle (yalpa)" ve eğitimin gezegeni Ay, Mars ya da ikisi), beyin ve öğrenme (girişlerin ve
## çıkışların sayısı `cost_json`'dan, katman, nöron, öğrenme hızı, seviye izin veriyorsa keşif ve
## ufuk, paralel roket sayısı), ödül (seviyenin ödül kartları; seviye kart vermiyorsa başlangıç ve
## çözüm kurulumlarının ödülleri, adları ödül dosyasının ilk satırından; kaydırıcılar, "Kodu göster").
## Nöron göstergesi canlı.
## İlk eğitim (seviye hiç sınanmadıysa): bütün denetimler kapalı, hazır kurulum eğitilir; garaj ilk
## sınavdan sonra açılır (kesif.gd).

const UI := preload("res://academy/ui.gd")
const Kesif := preload("res://academy/kesif.gd")
const UzayCharts := preload("res://academy/uzay_charts.gd")
const UzayVitrin := preload("res://academy/uzay_vitrin.gd")

const LEARNING := [
	["yavas", "Yavaş", "Küçük adımlar: kararlı, ama çok tur ister."],
	["orta", "Orta", "Dengeli adımlar: daha çabuk öğrenir, ama beyin bazen öğrendiğini bozar."],
	["hizli", "Hızlı", "Büyük adımlar: çabuk değişir, ama beyin sık sık zıplar ve unutur."],
]
const EXPLORATION := [
	["az", "Az", "σ 0,25: beyin kararlarına az rastgelelik katar. Roketler düzgün uçar, ama yeni hareketleri geç keşfeder."],
	["orta", "Orta", "σ 0,5: dengeli. Eğitim ilerledikçe beyin gürültüyü kendisi azaltır."],
	["cok", "Çok", "σ 1: gazı ve yanal komutları büyük bir rastgelelikle oynatır. Başta roketler savrulur, ama çok şey dener."],
]
const HORIZON := [
	["kisa", "Kısa", "γ 0,9: beyin yaklaşık 1 saniye ilerisini düşünür."],
	["orta", "Orta", "γ 0,97: yaklaşık 3 saniye ilerisini düşünür."],
	["uzun", "Uzun", "γ 0,99: yaklaşık 10 saniye ilerisini düşünür."],
]
const CONTROL := [
	["bilgisayar", "Uçuş bilgisayarı", "Beyin roketin ne yana ne kadar eğileceğini söyler; uçuş bilgisayarı motorun yalpasını ve RCS'yi kullanarak gövdeyi o eğime getirir ve tutar. Gerçek iniş araçlarında güdüm ile denetim böyle ayrılır."],
	["elle", "Elle (yalpa)", "Beyin motorun yalpa açılarını doğrudan verir: gövdeyi dik tutmak da yön vermek de onun işi. Motor çalışmıyorsa gövde döndürülemez."],
]
const PLANETS := [
	["ay", "Ay", "Eğitim Ay'da: yerçekimi 1,62 m/s², hava yok."],
	["mars", "Mars", "Eğitim Mars'ta: yerçekimi 3,71 m/s² (Ay'ın 2,3 katı), ince hava."],
	["ikisi", "İkisi", "Her denemede gezegen rastgele: roketlerin yarısı Ay'da, yarısı Mars'ta iner."],
]

var app
var lab
var setup: Dictionary = {}
var def: Dictionary = {}
var m_neurons: Array
var vitrin
var rocket_label: Label
var net
var inputs_label: Label
var learn_buttons: Array = []
var learn_text: Label
var expl_buttons: Array = []
var expl_text: Label
var hor_buttons: Array = []
var hor_text: Label
var control_buttons: Array = []
var control_text: Label
var planet_buttons: Array = []
var planet_text: Label
var vel_btn: Button
var grav_btn: Button
var err_label: Label
var start_btn: Button
var reward_box: VBoxContainer
var params_box: VBoxContainer
var code_view: CodeEdit
var neuron_slider: HSlider
var reward_cards: Array = []
var _last_reward := ""


func open(_args: Dictionary) -> void:
	lab = app.spaceport
	def = app.level_def(app.level_id)
	setup = JSON.parse_string(lab.setup_json())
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

	# ---------------------------------------------------------------- roket ve sensörler
	var sc := _column(body, "ROKET VE SENSÖRLER")
	var vp := PanelContainer.new()
	vp.add_theme_stylebox_override("panel", UI.box(Color("0a1017"), UI.BORDER, 10, 1, 0))
	vp.clip_contents = true
	vitrin = UzayVitrin.new()
	vitrin.custom_minimum_size = Vector2(260, 170)
	vp.add_child(vitrin)
	sc.add_child(vp)
	rocket_label = UI.label("", 12, UI.MUTED)
	rocket_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sc.add_child(rocket_label)
	var fixed := "İniş alanına göre konum ve ayakların yerden yüksekliği (3 giriş), gövdenin duruşu (6), dönüş hızı (3), kalan yakıt, yere değen ayaklar ve motorun itkisi (birer giriş)."
	if not bool(lim.get("sensor_option", false)):
		fixed += " Hız sensörü (Doppler radar): hız üç eksende (3)."
	sc.add_child(_fixed_sensor("Her zaman açık", UI.SKY_L, fixed))
	if bool(lim.get("sensor_option", false)):
		vel_btn = _toggle(sc, "Hız sensörü (Doppler radar)", _toggle_key.bind("velocity_sensor"))
		sc.add_child(UI.para("Roketin hızını üç eksende ölçer (3 giriş). Kapalıyken bu girişler hep 0.", 13, UI.MUTED))
	if bool(lim.get("gravity_option", false)):
		grav_btn = _toggle(sc, "Yerçekimi sensörü", _toggle_key.bind("gravity_sensor"))
		sc.add_child(UI.para("Gezegenin yerçekimini ölçer (1 giriş). Kapalıyken bu giriş hep 0.", 13, UI.MUTED))
	if bool(lim.get("control_option", false)):
		sc.add_child(HSeparator.new())
		sc.add_child(UI.label("Denetim", 14, UI.TEXT2))
		var crow := UI.hbox(6)
		for opt in CONTROL:
			var b := UI.button(opt[1], "Toggle")
			b.toggle_mode = true
			b.custom_minimum_size = Vector2(0, 36)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.pressed.connect(_set_choice.bind("control", String(opt[0])))
			control_buttons.append([String(opt[0]), b])
			crow.add_child(b)
		sc.add_child(crow)
		control_text = UI.para("", 13, UI.MUTED)
		sc.add_child(control_text)
	if bool(lim.get("planet_option", false)):
		sc.add_child(HSeparator.new())
		sc.add_child(UI.label("Eğitimin gezegeni", 14, UI.TEXT2))
		var prow := UI.hbox(6)
		for opt in PLANETS:
			var b := UI.button(opt[1], "Toggle")
			b.toggle_mode = true
			b.custom_minimum_size = Vector2(0, 36)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.pressed.connect(_set_choice.bind("planets", String(opt[0])))
			planet_buttons.append([String(opt[0]), b])
			prow.add_child(b)
		sc.add_child(prow)
		planet_text = UI.para("", 13, UI.MUTED)
		sc.add_child(planet_text)

	# ---------------------------------------------------------------- beyin ve öğrenme
	var bcol := _column(body, "BEYİN VE ÖĞRENME")
	net = UzayCharts.NetSketch.new()
	net.custom_minimum_size = Vector2(260, 200)
	bcol.add_child(net)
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
	learn_buttons = _choice_row(bcol, LEARNING, "learning")
	learn_text = UI.para("", 13, UI.MUTED)
	bcol.add_child(learn_text)
	if bool(lim.get("exploration_option", false)):
		bcol.add_child(UI.label("Keşif (eğitimin başındaki rastgelelik)", 14, UI.TEXT2))
		expl_buttons = _choice_row(bcol, EXPLORATION, "exploration")
		expl_text = UI.para("", 13, UI.MUTED)
		bcol.add_child(expl_text)
	if bool(lim.get("horizon_option", false)):
		bcol.add_child(UI.label("Ufuk (beyin ne kadar ilerisini düşünür)", 14, UI.TEXT2))
		hor_buttons = _choice_row(bcol, HORIZON, "horizon")
		hor_text = UI.para("", 13, UI.MUTED)
		bcol.add_child(hor_text)
	bcol.add_child(UI.slider_row("Paralel roket", 2, int(lim.get("max_rockets", 32)), 2, int(setup.get("rockets", 32)),
		func(x: float) -> String: return "%d roket" % int(x),
		_set_rockets)[0])
	bcol.add_child(UI.para("Tek bir beyin var; paralel roketler onun kopyalarıyla aynı anda iner. Her turda hepsinin deneyimi (roket başına 12,8 sn) toplanır ve beyin bir kez güncellenir: çok roket, tur başına çok deneyim.", 13, UI.MUTED))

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


## Seçenek düğmeleri satırı: [[değer, düğme], …]
func _choice_row(parent: Control, options: Array, key: String) -> Array:
	var out: Array = []
	var row := UI.hbox(6)
	for opt in options:
		var b := UI.button(opt[1], "Toggle")
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 36)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_set_choice.bind(key, String(opt[0])))
		out.append([String(opt[0]), b])
		row.add_child(b)
	parent.add_child(row)
	return out


## Her zaman açık sensörlerin kartı
func _fixed_sensor(title: String, col: Color, text: String) -> Control:
	var c: Array = UI.card("", "Card2", 4)
	var h := UI.hbox(8)
	var t := UI.label(title, 15, col, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	h.add_child(UI.chip("sensörler", UI.MUTED))
	c[1].add_child(h)
	c[1].add_child(UI.para(text, 13))
	return c[0]


## Açılıp kapanan seçenek düğmesi
func _toggle(parent: Control, title: String, cb: Callable) -> Button:
	var b := UI.button(title, "Toggle", cb)
	b.toggle_mode = true
	b.custom_minimum_size.y = 40
	parent.add_child(b)
	return b


## Ödül kartları: seviyenin kartları; yoksa başlangıç ve çözüm kurulumlarının ödülleri (adları ve
## açıklamaları ödül dosyasının ilk yorum satırlarından)
func _rewards() -> Array:
	var out: Array = []
	for c in def.get("rewards", []):
		out.append([String(c["file"]), String(c["title"]), String(c.get("text", ""))])
	if out.is_empty():
		var seen := {}
		for f in [String(def.get("garage", {}).get("reward", "")), String(def.get("solution", {}).get("reward", "")), String(setup.get("reward", ""))]:
			if f == "" or seen.has(f):
				continue
			seen[f] = true
			var meta := reward_meta(String(lab.reward_source(f)), f)
			out.append([f, meta[0], meta[1]])
	return out


## Ödül dosyasının başlığı ve açıklaması: ilk yorum satırlarındaki `"Ad": açıklama`
static func reward_meta(src: String, file: String) -> Array:
	var head := ""
	for line in src.split("\n"):
		var l := String(line).strip_edges()
		if not l.begins_with("#"):
			break
		head += " " + l.substr(1).strip_edges()
	var re := RegEx.new()
	re.compile("[\"“]([^\"”]+)[\"”]\\s*:\\s*(.*)")
	var mt := re.search(head)
	if mt == null:
		return [file.get_basename(), head.strip_edges()]
	var text := mt.get_string(2).strip_edges()
	var dot := text.find(". ")
	if dot > 0:
		text = text.substr(0, dot + 1)
	return [mt.get_string(1), text]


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
		b.text = "%s — %s" % [opt[1], opt[2]] if String(opt[2]) != "" else String(opt[1])
		b.custom_minimum_size.y = 44
		var file: String = opt[0]
		b.pressed.connect(_set_reward.bind(file))
		reward_cards.append([file, b])
		reward_box.add_child(b)


func _build_params() -> void:
	for c in params_box.get_children():
		c.queue_free()
	var params = JSON.parse_string(lab.reward_params_json(setup["reward"]))
	code_view.text = lab.reward_source(setup["reward"])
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
	var text: String = app.space_setup_json(setup)
	var cost = JSON.parse_string(lab.cost_json(text))
	if not cost is Dictionary:
		cost = {}
	UI.set_meter(m_neurons, float(cost.get("neurons", 0)), float(cost.get("max_neurons", 1)),
		"%d / %d nöron" % [int(cost.get("neurons", 0)), int(cost.get("max_neurons", 0))])
	var err: String = cost.get("error", "")
	err_label.text = "" if err == "" else "Bütçeye uymuyor: " + err
	start_btn.disabled = err != ""
	var vel := bool(cost.get("velocity_sensor", true))
	var grav := bool(cost.get("gravity_sensor", false))
	var control := String(cost.get("control", "bilgisayar"))
	var inputs := int(cost.get("inputs", 19))
	var outputs := int(cost.get("outputs", 3))
	vitrin.set_options(vel, grav)
	rocket_label.text = "1 200 kg kuru + 600 kg yakıt · 18 kN motor, ±8° yalpa · RCS · 4 ayak · %s · eğitim: %s, sınav: %s" % [
		"uçuş bilgisayarı" if control != "elle" else "elle denetim",
		UzayCharts.planet_name(String(cost.get("planets", "ay"))), UzayCharts.planet_name(String(cost.get("exam_planet", "ay")))]
	var groups: Array = [["konum", 3, true, UI.SKY_L], ["hız", 3, vel, UI.GREEN], ["duruş", 6, true, UI.SKY_L],
		["dönüş hızı", 3, true, UI.SKY_L], ["yakıt, ayak, itki", 3, true, UI.SKY_L], ["yerçekimi", 1, grav, UI.GREEN]]
	var listed := 0
	for g in groups:
		listed += int(g[1])
	if inputs != listed:
		groups.append(["diğer", inputs - listed, true, UI.ORANGE_L])
	net.groups = groups
	net.outputs = ["gaz", "yan x", "yan z"] if outputs == 3 else range(outputs).map(func(x): return str(x))
	var hl := PackedInt32Array()
	for i in layers:
		hl.append(int(setup["brain"]["neurons"]))
	net.hidden_layers = hl
	net.queue_redraw()
	var parts: Array = ["konum 3", "hız 3" + ("" if vel else " (kapalı: hep 0)"), "duruş 6", "dönüş hızı 3", "yakıt 1", "ayaklar 1", "itki 1", "yerçekimi 1" + ("" if grav else " (kapalı: hep 0)")]
	var hs := Array(hl).map(func(x): return str(x))
	var outs := "gaz ve iki yanal komut (istenen eğim: uçuş bilgisayarı gövdeyi çevirir)" if control != "elle" else "gaz ve motorun iki yalpa açısı (gövdeyi beyin dengeler)"
	inputs_label.text = "%d giriş (%s) → %s → %d çıkış: %s" % [inputs, ", ".join(parts), " → ".join(hs), outputs, outs]
	if vel_btn != null:
		vel_btn.button_pressed = bool(setup.get("velocity_sensor", true))
	if grav_btn != null:
		grav_btn.button_pressed = bool(setup.get("gravity_sensor", false))
	_mark(learn_buttons, learn_text, LEARNING, String(setup.get("learning", "orta")))
	_mark(expl_buttons, expl_text, EXPLORATION, String(setup.get("exploration", "orta")))
	_mark(hor_buttons, hor_text, HORIZON, String(setup.get("horizon", "uzun")))
	_mark(control_buttons, control_text, CONTROL, String(setup.get("control", "bilgisayar")))
	var pl := String(setup.get("planets", ""))
	if pl == "":
		pl = String(def.get("planet", "ay"))
	_mark(planet_buttons, planet_text, PLANETS, pl)
	if planet_text != null:
		planet_text.text += " Sınav: %s." % UzayCharts.planet_name(String(def.get("exam_planet", "ay")))
	for rc in reward_cards:
		(rc[1] as Button).button_pressed = rc[0] == setup["reward"]
	if rebuild_params or _last_reward != setup["reward"]:
		_last_reward = setup["reward"]
		_build_params()


## Seçenek düğmelerinden seçili olanı işaretler, açıklamasını yazar
func _mark(buttons: Array, text: Label, options: Array, value: String) -> void:
	for b in buttons:
		(b[1] as Button).button_pressed = b[0] == value
	if text != null:
		for opt in options:
			if opt[0] == value:
				text.text = opt[2]


func _set_brain(x: float, key: String) -> void:
	setup["brain"][key] = int(x)
	_changed(false)


func _set_rockets(x: float) -> void:
	setup["rockets"] = int(x)
	_changed(false)


func _set_choice(key: String, value: String) -> void:
	setup[key] = value
	_changed(false)


func _toggle_key(key: String) -> void:
	var default_on := key == "velocity_sensor"
	setup[key] = not bool(setup.get(key, default_on))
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
	var err: String = lab.set_setup_json(app.space_setup_json(setup))
	if err != "":
		err_label.text = err
		return false
	app.remember_setup(setup)
	return true


func _start() -> void:
	if not _apply():
		return
	if lab.start_training(app.attempt_seed(app.level_id)):
		app.go("training", {"mode": "train"})
	else:
		err_label.text = lab.last_error()
