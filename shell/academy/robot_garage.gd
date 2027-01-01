extends Control
## Robot Laboratuvarı'nın garajı: robot ve sensörler (yandan şema; gövde yüksekliği, gövde hızı ve
## eklem açıları her zaman açık; seviye izin veriyorsa denge sensörü (IMU) ve eklem hızı sensörleri,
## motor gücü, "Düşünce denemeyi bitir" ve henüz hiçbir seviyenin açmadığı eğitim seçenekleri), beyin
## ve öğrenme (girdilerin sayısı `cost_json`'dan, katman, nöron, öğrenme hızı, seviye izin veriyorsa
## keşif ve ufuk, paralel robot sayısı), ödül (seviyenin ödül kartları, kaydırıcılar, "Kodu göster").
## Seviye izin veriyorsa (`lesson_option`) en üstte ders planı: her dersin tahta yüksekliği (yandan,
## ölçekli çizimle) ve dersi geçmek için yürünecek yol.
## Nöron göstergesi canlı.
## İlk eğitim (seviye hiç sınanmadıysa): bütün denetimler kapalı, hazır kurulum eğitilir; garaj ilk
## sınavdan sonra açılır (kesif.gd).

const UI := preload("res://academy/ui.gd")
const Garaj := preload("res://academy/garaj.gd")
const Kesif := preload("res://academy/kesif.gd")
const OdulEditoru := preload("res://academy/odul_editoru.gd")
const RobotCharts := preload("res://academy/robot_charts.gd")
const RobotVitrin := preload("res://academy/robot_vitrin.gd")

const LEARNING := [
	["yavas", "Yavaş", "Küçük adımlar: kararlı, ama çok tur ister."],
	["orta", "Orta", "Dengeli adımlar: daha çabuk öğrenir, ama beyin bazen öğrendiğini bozar."],
	["hizli", "Hızlı", "Büyük adımlar: çabuk değişir, ama beyin sık sık zıplar ve unutur."],
]
const EXPLORATION := [
	["az", "Az", "σ 0,25: beyin kararlarına az rastgelelik katar. Robotlar düzgün oynar, ama yeni hareketleri geç keşfeder."],
	["orta", "Orta", "σ 0,5: dengeli. Eğitim ilerledikçe beyin gürültüyü kendisi azaltır."],
	["cok", "Çok", "σ 1: her eklemi büyük bir rastgelelikle oynatır. Başta robotlar sarsılır, ama yürümeyi bulmak için çok şey dener."],
]
const HORIZON := [
	["kisa", "Kısa", "γ 0,9: beyin yaklaşık 0,2 saniye ilerisini düşünür."],
	["orta", "Orta", "γ 0,97: yaklaşık 0,7 saniye ilerisini düşünür."],
	["uzun", "Uzun", "γ 0,99: yaklaşık 2 saniye ilerisini düşünür."],
]
const MOTORS := [
	["zayif", "Zayıf · 8 Nm", "Her eklemde en çok 8 Nm tork. Ucuz ve hafif."],
	["orta", "Orta · 15 Nm", "Her eklemde en çok 15 Nm tork."],
	["guclu", "Güçlü · 25 Nm", "Her eklemde en çok 25 Nm tork."],
]

var app
## Atölye ajan şeması (garaj.gd)
var sema
var lab
var setup: Dictionary = {}
var def: Dictionary = {}
var m_neurons: Array
var vitrin
var robot_label: Label
var net
var inputs_label: Label
var learn_buttons: Array = []
var learn_text: Label
var expl_buttons: Array = []
var expl_text: Label
var hor_buttons: Array = []
var hor_text: Label
var motor_buttons: Array = []
var motor_text: Label
var fall_btn: Button
var fall_text: Label
var imu_btn: Button
var speed_btn: Button
var scanner_btn: Button
var compass_btn: Button
var terrain_btn: Button
var push_btn: Button
var payload_btn: Button
## Ders planı: derslerin çizimleri ve kuralın metni
var lesson_sketches: Array = []
var lesson_text: Label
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
	lab = app.robotlab
	def = app.level_def(app.level_id)
	setup = JSON.parse_string(lab.setup_json())
	var lim: Dictionary = def["limits"]

	var gj: Dictionary = Garaj.build(self, app)
	var root: VBoxContainer = gj["root"]
	sema = gj["sema"]
	sema.summary_fn = func() -> Dictionary: return Garaj.summary(self, "robot")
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

	if bool(lim.get("lesson_option", false)):
		_lesson_section(_column(body, "DERS PLANI"))

	# ---------------------------------------------------------------- robot ve sensörler
	var sc := _column(body, "ROBOT VE SENSÖRLER")
	# Dönen robot (IMU açıksa sırtında modülü) ve donanımın özeti
	var vp := PanelContainer.new()
	vp.add_theme_stylebox_override("panel", UI.box(Color("08101F"), UI.BORDER, 10, 1, 0))
	vp.clip_contents = true
	vitrin = RobotVitrin.new()
	vitrin.custom_minimum_size = Vector2(260, 156)
	vp.add_child(vitrin)
	sc.add_child(vp)
	robot_label = UI.label("", 12, UI.MUTED)
	sc.add_child(robot_label)
	if bool(lim.get("sensor_option", false)):
		sc.add_child(_fixed_sensor("Gövde ve eklem açıları", UI.SKY_L, "Gövdenin yerden yüksekliği ve hızı (4 giriş), sekiz eklemin açısı (8 giriş)."))
		var srow := UI.hbox(6)
		imu_btn = _toggle(srow, "Denge sensörü (IMU)", _toggle_key.bind("imu"))
		imu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		speed_btn = _toggle(srow, "Eklem hızı sensörleri", _toggle_key.bind("joint_speed"))
		speed_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(srow)
		sc.add_child(UI.para("IMU: gövdenin öne, arkaya, yana ne kadar eğik olduğu ve ne hızla döndüğü (6 giriş). Eklem hızı: her eklemin ne hızla döndüğü (8 giriş). Kapalı sensörün girişleri hep 0.", 13, UI.MUTED))
	else:
		sc.add_child(_fixed_sensor("Bütün sensörler", UI.SKY_L, "Gövdenin yüksekliği ve hızı (4 giriş), denge sensörü (IMU: gövdenin eğimi ve dönüş hızı, 6 giriş), sekiz eklemin açısı ve hızı (8 + 8 giriş)."))
	if bool(lim.get("compass_option", false)):
		compass_btn = _toggle(sc, "Pusula", _toggle_key.bind("compass"))
		sc.add_child(UI.para("Gövdenin yola göre ne yana baktığı: 2 giriş. Pusulası olmayan robot döndüğünü hisseder ama ne kadar döndüğünü bilmez.", 13, UI.MUTED))
	if bool(lim.get("scanner_option", false)):
		scanner_btn = _toggle(sc, "Yükseklik tarayıcısı", _toggle_key.bind("scanner"))
		sc.add_child(UI.para("Gövdenin 0,2–1 m önündeki beş noktada zeminin yüksekliği: 5 giriş. Engel tahtalarını önceden görür.", 13, UI.MUTED))
	if bool(lim.get("motor_option", false)):
		sc.add_child(HSeparator.new())
		sc.add_child(UI.label("Motorlar (her eklemde)", 14, UI.TEXT2))
		var mrow := UI.hbox(6)
		for opt in MOTORS:
			var b := UI.button(opt[1], "Toggle")
			b.toggle_mode = true
			b.custom_minimum_size = Vector2(0, 36)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.pressed.connect(_set_choice.bind("motors", String(opt[0])))
			motor_buttons.append([String(opt[0]), b])
			mrow.add_child(b)
		sc.add_child(mrow)
		motor_text = UI.para("", 13, UI.MUTED)
		sc.add_child(motor_text)
	if bool(lim.get("fall_option", false)):
		sc.add_child(HSeparator.new())
		fall_btn = _toggle(sc, "Düşünce denemeyi bitir", _toggle_key.bind("end_on_fall"))
		fall_text = UI.para("", 13, UI.MUTED)
		sc.add_child(fall_text)
	if bool(lim.get("terrain_option", false)):
		terrain_btn = _toggle(sc, "Eğitimde engel tahtaları", _toggle_key.bind("terrain_training"))
		sc.add_child(UI.para("Açıksa eğitimde de yolun üstünde rastgele aralıklı alçak tahtalar olur.", 13, UI.MUTED))
	if bool(lim.get("push_option", false)):
		push_btn = _toggle(sc, "Eğitimde itmeler", _toggle_key.bind("push_training"))
		sc.add_child(UI.para("Açıksa robotlar eğitimde ara sıra itilir.", 13, UI.MUTED))
	if bool(lim.get("payload_option", false)):
		payload_btn = _toggle(sc, "Eğitimde yük", _toggle_key.bind("payload_training"))
		sc.add_child(UI.para("Açıksa robotların sırtına eğitimde rastgele ağırlıkta yük konur.", 13, UI.MUTED))

	# ---------------------------------------------------------------- beyin ve öğrenme
	var bcol := _column(body, "BEYİN VE ÖĞRENME")
	net = RobotCharts.NetSketch.new()
	net.custom_minimum_size = Vector2(260, 200)
	bcol.add_child(net)
	if bool(lim.get("sensor_option", false)):
		# Sensör seçeneği varsa girişlerin yazısı uzar ("kapalı: hep 0"): şema biraz kısalır, sütun taşmasın
		# (NetSketch._ready boyunu ezdiği için ağaca girdikten sonra)
		net.custom_minimum_size = Vector2(260, 166)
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
	var mrow2 := UI.hbox(6)
	var ga := UI.button("Evrim", "Toggle")
	ga.disabled = true
	ga.tooltip_text = "Sürüş Akademisi'nde"
	ga.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mrow2.add_child(ga)
	var ppo := UI.button("PPO (pekiştirmeli)", "Toggle")
	ppo.toggle_mode = true
	ppo.button_pressed = true
	ppo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mrow2.add_child(ppo)
	bcol.add_child(mrow2)
	bcol.add_child(UI.label("Öğrenme hızı", 14, UI.TEXT2))
	var lrow := UI.hbox(6)
	for opt in LEARNING:
		var b := UI.button(opt[1], "Toggle")
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 36)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_set_choice.bind("learning", String(opt[0])))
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
			b.pressed.connect(_set_choice.bind("exploration", String(opt[0])))
			expl_buttons.append([String(opt[0]), b])
			xrow.add_child(b)
		bcol.add_child(xrow)
		expl_text = UI.para("", 13, UI.MUTED)
		bcol.add_child(expl_text)
	if bool(lim.get("horizon_option", false)):
		bcol.add_child(UI.label("Ufuk (beyin ne kadar ilerisini düşünür)", 14, UI.TEXT2))
		var hrow := UI.hbox(6)
		for opt in HORIZON:
			var b := UI.button(opt[1], "Toggle")
			b.toggle_mode = true
			b.custom_minimum_size = Vector2(0, 36)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.pressed.connect(_set_choice.bind("horizon", String(opt[0])))
			hor_buttons.append([String(opt[0]), b])
			hrow.add_child(b)
		bcol.add_child(hrow)
		hor_text = UI.para("", 13, UI.MUTED)
		bcol.add_child(hor_text)
	bcol.add_child(UI.slider_row("Paralel robot", 4, int(lim.get("max_robots", 64)), 4, int(setup.get("robots", 64)),
		func(x: float) -> String: return "%d robot" % int(x),
		_set_robots)[0])
	bcol.add_child(UI.para("Tek bir beyin var; paralel robotlar onun kopyalarıyla aynı anda yürür. Her turda hepsinin deneyimi (robot başına 2,56 sn) toplanır ve beyin bir kez güncellenir: çok robot, tur başına çok deneyim.", 13, UI.MUTED))

	# ---------------------------------------------------------------- ödül
	var rcol := _column(body, "ÖDÜL")
	reward_box = UI.vbox(6)
	rcol.add_child(reward_box)
	# Kaydırıcılar ve düzenlenebilir kod paneli (kullan → değiştir → yarat; odul_editoru.gd)
	editor = OdulEditoru.new()
	editor.garage = self
	editor.core = lab
	editor.to_json = app.robot_setup_json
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


## Ders planı: her dersin zemini (yandan) ve tahta yüksekliği, dersi geçme yolu
func _lesson_section(col: VBoxContainer) -> void:
	var lp: Dictionary = def.get("lesson_plan", {})
	var hs: Array = setup.get("lessons", [])
	for k in hs.size():
		var row := UI.hbox(16)
		var sk := RobotCharts.LessonSketch.new()
		sk.low = float(lp.get("low", 0.8))
		sk.tint = RobotCharts.LESSON_TINTS[k % RobotCharts.LESSON_TINTS.size()]
		sk.cm = float(hs[k])
		lesson_sketches.append(sk)
		row.add_child(sk)
		var sr: Array = UI.slider_row("%d. ders" % (k + 1), 0, float(lp.get("max_cm", 12.0)), 1, float(hs[k]),
			func(x: float) -> String: return "düz zemin" if x < 0.5 else "%d cm tahtalar" % int(x),
			_set_lesson.bind(k))
		sr[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sr[0].size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(sr[0])
		col.add_child(row)
	var pr: Array = lp.get("pass_range", [1.0, 10.0])
	col.add_child(UI.slider_row("Dersi geçmek için yürünecek yol", float(pr[0]), float(pr[1]), 1, float(setup.get("pass_m", 4.0)),
		func(x: float) -> String: return "%d m" % int(x),
		_set_pass)[0])
	lesson_text = UI.para("", 14, UI.MUTED)
	col.add_child(lesson_text)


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


## Açılıp kapanan seçenek düğmesi
func _toggle(parent: Control, title: String, cb: Callable) -> Button:
	var b := UI.button(title, "Toggle", cb)
	b.toggle_mode = true
	b.custom_minimum_size.y = 40
	parent.add_child(b)
	return b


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
	var text: String = app.robot_setup_json(setup)
	var cost = JSON.parse_string(lab.cost_json(text))
	if not cost is Dictionary:
		cost = {}
	UI.set_meter(m_neurons, float(cost.get("neurons", 0)), float(cost.get("max_neurons", 1)),
		"%d / %d nöron" % [int(cost.get("neurons", 0)), int(cost.get("max_neurons", 0))])
	var err: String = cost.get("error", "")
	err_label.text = "" if err == "" else "Bütçeye uymuyor: " + err
	start_btn.disabled = err != ""
	# Robotun şeması ve beyin: girdiler gruplarıyla (kapalı sensör soluk)
	var imu := bool(cost.get("imu", setup.get("imu", true)))
	var js := bool(cost.get("joint_speed", setup.get("joint_speed", true)))
	var inputs := int(cost.get("inputs", 26))
	var scan := bool(cost.get("scanner", false))
	var comp := bool(cost.get("compass", false))
	vitrin.set_options(imu, bool(setup.get("payload_training", false)), comp)
	robot_label.text = "8 kg · 8 motor, en çok %s Nm · IMU %s · eklem hızı %s" % [UI.num(float(cost.get("max_torque", 25.0)), 0), "açık" if imu else "kapalı", "açık" if js else "kapalı"]
	if compass_btn != null:
		robot_label.text += " · pusula " + ("açık" if comp else "kapalı")
	var groups: Array = [["gövde", 4, true, UI.SKY_L], ["IMU", 6, imu, UI.GREEN], ["eklem açısı", 8, true, UI.SKY_L], ["eklem hızı", 8, js, UI.GREEN]]
	if scan:
		groups.append(["tarayıcı", 5, true, UI.ORANGE_L])
	if comp:
		groups.append(["pusula", 2, true, UI.ORANGE_L])
	net.groups = groups
	var hl := PackedInt32Array()
	for i in layers:
		hl.append(int(setup["brain"]["neurons"]))
	net.hidden_layers = hl
	net.queue_redraw()
	var parts: Array = ["gövde 4", "IMU 6" + ("" if imu else " (kapalı: hep 0)"), "eklem açıları 8", "eklem hızları 8" + ("" if js else " (kapalı: hep 0)")]
	if scan:
		parts.append("tarayıcı 5")
	if comp:
		parts.append("pusula 2")
	var hs := Array(hl).map(func(x): return str(x))
	inputs_label.text = "%d giriş (%s) → %s → 8 çıkış: her bacakta kalça ve diz motorunun hedef açısı" % [inputs, ", ".join(parts), " → ".join(hs)]
	if imu_btn != null:
		imu_btn.button_pressed = bool(setup.get("imu", true))
	if speed_btn != null:
		speed_btn.button_pressed = bool(setup.get("joint_speed", true))
	if scanner_btn != null:
		scanner_btn.button_pressed = bool(setup.get("scanner", false))
	if compass_btn != null:
		compass_btn.button_pressed = bool(setup.get("compass", false))
	if terrain_btn != null:
		terrain_btn.button_pressed = bool(setup.get("terrain_training", false))
	if push_btn != null:
		push_btn.button_pressed = bool(setup.get("push_training", false))
	if payload_btn != null:
		payload_btn.button_pressed = bool(setup.get("payload_training", false))
	if fall_btn != null:
		var on := bool(setup.get("end_on_fall", true))
		fall_btn.button_pressed = on
		if on:
			fall_text.text = "Açık: gövdesi yere değen ya da devrilen robotun denemesi biter, yeni deneme baştan başlar."
		else:
			fall_text.text = "Kapalı: düşen robotun denemesi bitmez, robot yerde devam eder. Sınavda düşen robotun denemesi yine biter."
	if lesson_text != null:
		var pass_m := float(setup.get("pass_m", 4.0))
		var fail_v = cost.get("fail_m", null)
		var fail_m := float(fail_v) if fail_v != null else 0.5 * pass_m
		lesson_text.text = RobotCharts.lesson_rule(def, pass_m, fail_m)
	_mark(learn_buttons, learn_text, LEARNING, String(setup.get("learning", "orta")))
	_mark(expl_buttons, expl_text, EXPLORATION, String(setup.get("exploration", "orta")))
	_mark(hor_buttons, hor_text, HORIZON, String(setup.get("horizon", "uzun")))
	_mark(motor_buttons, motor_text, MOTORS, String(setup.get("motors", "guclu")))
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


func _set_lesson(x: float, k: int) -> void:
	setup["lessons"][k] = x
	lesson_sketches[k].cm = x
	lesson_sketches[k].queue_redraw()
	_changed(false)


func _set_pass(x: float) -> void:
	setup["pass_m"] = x
	_changed(false)


func _set_robots(x: float) -> void:
	setup["robots"] = int(x)
	_changed(false)


func _set_choice(key: String, value: String) -> void:
	setup[key] = value
	_changed(false)


func _toggle_key(key: String) -> void:
	var default_on := key in ["end_on_fall", "imu", "joint_speed"]
	setup[key] = not bool(setup.get(key, default_on))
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
	var err: String = lab.set_setup_json(app.robot_setup_json(setup))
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
