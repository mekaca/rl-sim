extends Control
## Uçuş Akademisi'nin garajı: sensörler (pusula ve uçuş bilgisayarı her zaman açık; seviye izin
## veriyorsa mesafe sensörü: ışın sayısı, menzil ve üstten önizleme; seviyede seçenek varsa "Eğitimde
## rüzgâr": eğitim uçuşları seviyenin rüzgârlı ve hamleli havasında yapılır; sınav sakin havadaysa bu
## bir takastır, çözüm değil), beyin ve öğrenme (katman, nöron, öğrenme hızı, paralel drone sayısı),
## ödül (seviyenin ödül kartları, kaydırıcılar, "Kodu göster"). Bütçe göstergeleri canlı.
## Orman seviyesinde en üstte eğitimin kaç ayrı ormanda yapılacağı ve o ormanların küçük haritaları.
## İlk eğitim (seviye hiç sınanmadıysa): bütün denetimler kapalı, hazır kurulum eğitilir; garaj ilk
## sınavdan sonra açılır (kesif.gd).

const UI := preload("res://academy/ui.gd")
const Garaj := preload("res://academy/garaj.gd")
const Kesif := preload("res://academy/kesif.gd")
const OdulEditoru := preload("res://academy/odul_editoru.gd")
const Charts := preload("res://academy/charts.gd")
const UcusCharts := preload("res://academy/ucus_charts.gd")

const LEARNING := [
	["yavas", "Yavaş", "Küçük adımlar: kararlı ama çok tur ister."],
	["orta", "Orta", "Orta büyüklükte adımlar."],
	["hizli", "Hızlı", "Büyük adımlar: çabuk öğrenir, ama beyin bazen zıplar ve unutur."],
]
## Eğitimdeki ayrı orman sayısının seçenekleri (0 = her uçuşta yeni orman)
const FORESTS := [1, 3, 10, 30, 100, 0]
## Garajda en çok bu kadar ormanın haritası çizilir
const FOREST_MAPS := 10
const WIND_TEXT := "Açıksa eğitim uçuşları rüzgârlı ve hamleli havada yapılır: beyin savrulmaya alışır, ama daha zor öğrenir."

var app
## Atölye ajan şeması (garaj.gd)
var sema
var hangar
var setup: Dictionary = {}
var def: Dictionary = {}
var m_points: Array = []
var m_neurons: Array
var preview
var brain_view
var inputs_label: Label
var learn_buttons: Array = []
var learn_text: Label
var wind_btn: Button
## Eğitim ormanları: seçenek düğmeleri ([sayı, düğme]), haritalar ve açıklama
var forest_buttons: Array = []
var forest_maps: HBoxContainer
var forest_text: Label
var _forest_shown := -1
var _course: Dictionary = {}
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
	hangar = app.hangar
	def = app.level_def(app.level_id)
	setup = JSON.parse_string(hangar.setup_json())
	var lim: Dictionary = def["limits"]
	var cj = JSON.parse_string(hangar.course_json(false))
	var course: Dictionary = cj if cj is Dictionary else {}
	_course = course

	var gj: Dictionary = Garaj.build(self, app)
	var root: VBoxContainer = gj["root"]
	sema = gj["sema"]
	sema.summary_fn = func() -> Dictionary: return Garaj.summary(self, "ucus")
	sema.locked = app.first_training(app.level_id)

	var top := UI.hbox(18)
	var back_btn := UI.button("←  Brifing", "Ghost", func() -> void: app.go("briefing"))
	top.add_child(back_btn)
	var tt := UI.vbox(0)
	tt.add_child(UI.label("Seviye %d · %s" % [int(def["number"]), def["title"]], 13, UI.MUTED))
	tt.add_child(UI.label("Garaj", 30, UI.TEXT, true))
	tt.queue_free()
	if float(lim.get("sensor_points", 0)) > 0.0:
		m_points = UI.meter("Sensör puanı")
		m_points[0].custom_minimum_size.x = 210
		top.add_child(m_points[0])
	m_neurons = UI.meter("Beyin")
	m_neurons[0].custom_minimum_size.x = 210
	top.add_child(m_neurons[0])

	var body: VBoxContainer = gj["inspector"]

	if def.get("forest", null) is Dictionary:
		_forest_section(_column(body, "EĞİTİM ORMANLARI"))

	# ---------------------------------------------------------------- sensörler
	var sc := _column(body, "SENSÖRLER")
	var hover: bool = course.get("gates", []).is_empty()
	sc.add_child(_fixed_sensor("Pusula", UI.GREEN,
		"Sıradaki hedefin yeri (drone'a göre ileri, sol, yukarı)." if hover else
		"Sıradaki iki kapının yeri ve sıradakinden hangi yönde geçileceği, drone'a göre (ileri, sol, yukarı)."))
	sc.add_child(_fixed_sensor("Uçuş bilgisayarı", UI.SKY_L,
		"Kendi hızı, ne kadar yatık ve eğik durduğu, ne hızla döndüğü. Yerden yüksekliğini ve rüzgârı ölçmez."
		+ (" Burada burnu da o çevirir: drone hep sıradaki kapıya bakar." if _nose() else "")))
	sc.add_child(HSeparator.new())
	sc.add_child(UI.label("Mesafe sensörü", 16, UI.ORANGE_L, true))
	if int(lim.get("max_rays", 0)) > 0:
		preview = UcusCharts.SensorPreview.new()
		preview.custom_minimum_size = Vector2(260, 190)
		sc.add_child(preview)
		sc.add_child(UI.slider_row("Işın sayısı", 0, int(lim["max_rays"]), 1, int(setup.get("rays", 0)),
			func(x: float) -> String: return "%d" % int(x),
			_set_rays)[0])
		sc.add_child(UI.slider_row("Menzil", 4, 20, 1, float(setup.get("ray_range_m", 10)),
			func(x: float) -> String: return "%d m" % int(x),
			_set_range)[0])
		sc.add_child(UI.para("Işınlar burnun önünde 120°'lik bir yelpaze; bir ışın da yere bakar (yükseklik). Puan: ışın × menzil ÷ 10.", 12, UI.DIM))
	else:
		sc.add_child(UI.para("Bu seviyede mesafe sensörü yok: drone ağaçları ve kapının çerçevesini göremez, yalnızca pusulası ve uçuş bilgisayarıyla uçar.", 13, UI.DIM))
	# Eğitimde drone'un gözü böyle görünecek: kalkış pistinde, ilk hedefe dönük
	sc.add_child(HSeparator.new())
	sc.add_child(UI.label("Drone'un gözü (kalkışta)", 14, UI.TEXT2))
	var demo := UcusCharts.DroneEye.new()
	demo.custom_minimum_size = Vector2(300, 190)
	_demo_eye(demo, course)
	sc.add_child(demo)
	if bool(lim.get("wind_option", false)):
		# Rüzgâr seçeneği de sütunda: göz biraz kısalır, sütun taşmasın (DroneEye._ready boyunu ezdiği
		# için ağaca girdikten sonra)
		demo.custom_minimum_size = Vector2(300, 160)
		sc.add_child(HSeparator.new())
		wind_btn = UI.button("Eğitimde rüzgâr", "Toggle", _toggle_wind)
		wind_btn.toggle_mode = true
		wind_btn.custom_minimum_size.y = 40
		wind_btn.tooltip_text = WIND_TEXT
		sc.add_child(wind_btn)
		# Parkurun `wind`i sınavın rüzgârı: sınav sakin havadaysa rüzgârlı eğitim bir takas
		var exam_wind := bool(course.get("wind", false))
		sc.add_child(UI.para(WIND_TEXT + (" Sınav da rüzgârlı." if exam_wind else " Sınav sakin havada."), 13, UI.MUTED))

	# ---------------------------------------------------------------- beyin ve öğrenme
	var bcol := _column(body, "BEYİN VE ÖĞRENME")
	brain_view = Charts.BrainView.new()
	brain_view.show_bars = false
	brain_view.custom_minimum_size = Vector2(240, 180)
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
	bcol.add_child(UI.slider_row("Paralel drone", 4, int(lim.get("max_drones", 64)), 4, int(setup["drones"]),
		func(x: float) -> String: return "%d drone" % int(x),
		_set_drones)[0])
	bcol.add_child(UI.para("Tek bir beyin var; paralel drone'lar onun kopyalarıyla aynı anda uçar. Her turda hepsinin deneyimi toplanır ve beyin bir kez güncellenir: çok drone, tur başına çok deneyim.", 13, UI.MUTED))

	# ---------------------------------------------------------------- ödül
	var rcol := _column(body, "ÖDÜL")
	reward_box = UI.vbox(6)
	rcol.add_child(reward_box)
	# Kaydırıcılar ve düzenlenebilir kod paneli (kullan → değiştir → yarat; odul_editoru.gd)
	editor = OdulEditoru.new()
	editor.garage = self
	editor.core = hangar
	editor.to_json = app.flight_setup_json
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


## Orman seviyesinde burnu uçuş bilgisayarı mı çeviriyor (beynin sapma komutu kullanılmaz)
func _nose() -> bool:
	var f = def.get("forest", null)
	return f is Dictionary and float(f.get("nose_gain", 0.0)) > 0.0


## Eğitim kaç ayrı ormanda yapılacak: seçenekler, ilk on ormanın haritası ve ne demek olduğu
func _forest_section(col: VBoxContainer) -> void:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	for n: int in FORESTS:
		var b := UI.button("Her uçuşta yeni" if n == 0 else str(n), "Toggle", _set_forests.bind(n))
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(54, 38)
		b.tooltip_text = UcusCharts.forest_count_text(n)
		forest_buttons.append([n, b])
		row.add_child(b)
	col.add_child(row)
	forest_maps = UI.hbox(5)
	col.add_child(forest_maps)
	forest_text = UI.para("", 14, UI.MUTED)
	col.add_child(forest_text)


## Seçilen sayıya göre düğmeler, haritalar ve açıklama
func _show_forests() -> void:
	var n := int(setup.get("forests", 0))
	for fb in forest_buttons:
		(fb[1] as Button).button_pressed = fb[0] == n
	if n == _forest_shown:
		return
	_forest_shown = n
	for c in forest_maps.get_children():
		forest_maps.remove_child(c)
		c.queue_free()
	var shown := FOREST_MAPS if n == 0 else mini(n, FOREST_MAPS)
	var area: Dictionary = def["forest"]
	for k in FOREST_MAPS:
		var mp := UcusCharts.ForestMap.new()
		mp.course = _course
		mp.area = area
		if k < shown:
			mp.trees = UcusCharts.map_trees(hangar.forest_preview(k))
		else:
			mp.modulate.a = 0.0
		mp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mp.custom_minimum_size.y = 92
		forest_maps.add_child(mp)
	var total := int(area.get("exam_forests", 20))
	var text := "Her uçuş, ağaçları yeniden dizilmiş bir ormanda başlar."
	if n == 1:
		text = "Bütün drone'lar hep aynı ormanda uçar."
	elif n > 1:
		text = "Uçuşlar %d ayrı ormana dağılır." % n
	if n == 0 or n > FOREST_MAPS:
		text += " Burada ilk %d orman görünüyor." % FOREST_MAPS
	forest_text.text = text + " Kapıların yeri hep aynı, ağaçlarınki değil. Sınavın %d ormanı eğitimdekilerden farklı." % total


func _set_forests(n: int) -> void:
	setup["forests"] = n
	_changed(false)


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


## Kalkış anındaki pusula: ilk hedef, drone'un burnuna göre
func _demo_eye(e, course) -> void:
	if not course is Dictionary or not course.has("start"):
		return
	var s: Array = course["start"]["pos"]
	var yaw := float(course["start"].get("yaw", PI * 0.5))
	var fwd := Vector3(cos(yaw), 0.0, -sin(yaw))
	var left := Vector3.UP.cross(fwd)
	var p := Vector3(float(s[0]), float(s[1]), float(s[2]))
	var targets: Array = []
	for g in course.get("gates", []):
		targets.append(g["pos"])
	if course.get("hover", null) is Dictionary:
		targets.append(course["hover"]["pos"])
	if targets.is_empty():
		return
	var d := Vector3(float(targets[0][0]), float(targets[0][1]), float(targets[0][2])) - p
	e.beacon = PackedFloat32Array([d.dot(fwd), d.dot(left), d.y, d.length()])
	e.target_name = "hedef" if course.get("gates", []).is_empty() else "1. kapı"
	if targets.size() > 1:
		var d2 := Vector3(float(targets[1][0]), float(targets[1][1]), float(targets[1][2])) - p
		e.beacon2 = Vector3(d2.dot(fwd), d2.dot(left), d2.y)
		e.has_second = true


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
	var text: String = app.flight_setup_json(setup)
	var cost = JSON.parse_string(hangar.cost_json(text))
	if not cost is Dictionary:
		cost = {}
	if not m_points.is_empty():
		UI.set_meter(m_points, float(cost.get("points", 0)), float(cost.get("max_points", 1)),
			"%s / %s" % [UI.num(float(cost.get("points", 0))), UI.num(float(cost.get("max_points", 0)), 0)])
	UI.set_meter(m_neurons, float(cost.get("neurons", 0)), float(cost.get("max_neurons", 1)),
		"%d / %d nöron" % [int(cost.get("neurons", 0)), int(cost.get("max_neurons", 0))])
	var err: String = cost.get("error", "")
	err_label.text = "" if err == "" else "Bütçeye uymuyor: " + err
	start_btn.disabled = err != ""
	if preview != null:
		preview.rays = int(setup.get("rays", 0))
		preview.rng = float(setup.get("ray_range_m", 10))
		preview.queue_redraw()
	# Beyin şeması: girdiler → gizli katmanlar → 4 çıkış
	var rays := int(setup.get("rays", 0))
	var sizes := PackedInt32Array([int(cost.get("inputs", 18))])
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
	var parts := ["pusula 9", "uçuş bilgisayarı 9"]
	if rays > 0:
		parts.append("mesafe sensörü %d + yükseklik 1" % rays)
	var hidden := Array(sizes.slice(1, sizes.size() - 1)).map(func(x): return str(x))
	inputs_label.text = "%d giriş (%s) → %s → 4 çıkış: itki, yatış, yunuslama, sapma%s" % [int(cost.get("inputs", 18)), ", ".join(parts), " → ".join(hidden),
		" (sapmayı burada uçuş bilgisayarı yapar)" if _nose() else ""]
	var lr := String(setup.get("learning", "orta"))
	for lb in learn_buttons:
		(lb[1] as Button).button_pressed = lb[0] == lr
	for opt in LEARNING:
		if opt[0] == lr:
			learn_text.text = opt[2]
	if wind_btn != null:
		wind_btn.button_pressed = bool(setup.get("wind_training", false))
	if forest_maps != null:
		_show_forests()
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


func _set_rays(x: float) -> void:
	setup["rays"] = int(x)
	_changed(false)


func _set_range(x: float) -> void:
	setup["ray_range_m"] = x
	_changed(false)


func _set_brain(x: float, key: String) -> void:
	setup["brain"][key] = int(x)
	_changed(false)


func _set_drones(x: float) -> void:
	setup["drones"] = int(x)
	_changed(false)


func _set_learning(which: String) -> void:
	setup["learning"] = which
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
	var err: String = hangar.set_setup_json(app.flight_setup_json(setup))
	if err != "":
		err_label.text = err
		return false
	app.remember_setup(setup)
	return true


func _start() -> void:
	if not _apply():
		return
	if hangar.start_training(app.attempt_seed(app.level_id)):
		app.go("training", {"mode": "train"})
	else:
		err_label.text = hangar.last_error()
