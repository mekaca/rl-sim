extends Control
## Robot Laboratuvarı'nın brifingi: hikâye, yeni özellik, robotun neyi hissedip neyi hissetmediği
## (yandan şema: eklemler, motorlar, IMU), "robot yürümeyi bilmiyor", tahmin sorusu, laboratuvarın
## üstten haritası (başlangıç çizgisi, metre çizgileri, hedeflerin yol eşikleri), hedefler, kurallar
## ve bütçe. Uçak Akademisi'nin brifingiyle aynı düzen.

const UI := preload("res://academy/ui.gd")
const RobotCharts := preload("res://academy/robot_charts.gd")

var app


func open(_args: Dictionary) -> void:
	var lab = app.robotlab
	var d: Dictionary = app.level_def(app.level_id)
	var lim: Dictionary = d["limits"]
	var su = JSON.parse_string(lab.setup_json())
	var setup: Dictionary = su if su is Dictionary else {}
	var cost = JSON.parse_string(lab.cost_json(lab.setup_json()))
	if not cost is Dictionary:
		cost = {}
	var layout = JSON.parse_string(lab.lab_json(true))
	if not layout is Dictionary:
		layout = {}

	var root := UI.vbox(16)
	var m := UI.margin(root, 28, 18, 28, 22)
	add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var top := UI.hbox(14)
	top.add_child(UI.button("←  Akademi", "Ghost", func() -> void: app.go("map")))
	var tt := UI.vbox(0)
	tt.add_child(UI.label("Robot Laboratuvarı · Seviye %d / %d · Brifing" % [int(d["number"]), app.robot_levels.size()], 13, UI.MUTED))
	tt.add_child(UI.label(d["title"], 30, UI.TEXT, true))
	top.add_child(tt)
	top.add_child(UI.spacer())
	top.add_child(UI.stars(app.stars_of(app.level_id), 20))
	root.add_child(top)

	var body := UI.hbox(18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	# ---------------------------------------------------------------- sol sütun
	var ls := ScrollContainer.new()
	ls.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ls.size_flags_stretch_ratio = 1.1
	body.add_child(ls)
	var left := UI.vbox(14)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ls.add_child(left)
	left.add_child(UI.para(d["story"], 18, UI.TEXT))
	var nf = d.get("new_feature", null)
	if nf is Dictionary:
		var c: Array = UI.card("", "Callout", 6)
		c[1].add_child(UI.label("Yeni: " + String(nf["title"]), 16, UI.ORANGE_L, true))
		c[1].add_child(UI.para(nf["text"], 14, Color("D9C3AE")))
		left.add_child(c[0])

	var sensors := UI.hbox(12)
	var dc: Array = UI.card("ROBOT", "Card2", 6)
	dc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var dg := RobotCharts.RobotDiagram.new()
	dg.imu = bool(cost.get("imu", setup.get("imu", true)))
	dg.joint_speed = bool(cost.get("joint_speed", setup.get("joint_speed", true)))
	dg.torque = float(cost.get("max_torque", 25.0))
	dg.custom_minimum_size = Vector2(260, 150)
	dc[1].add_child(dg)
	sensors.add_child(dc[0])
	var fc: Array = UI.card("ROBOT NE HİSSEDER?", "Card2", 6)
	fc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fc[1].add_child(UI.para(senses_text(cost, setup), 14))
	sensors.add_child(fc[0])
	left.add_child(sensors)

	var warn: Array = UI.card("", "Callout", 6)
	warn[1].add_child(UI.label("Robot yürümeyi bilmiyor", 16, UI.ORANGE_L, true))
	warn[1].add_child(UI.para("Robot ilk denemede bacaklarını rastgele oynatır: ne ayakta durmayı ne yürümeyi bilir, ileriyi de bilmez. Neyin iyi olduğunu ona yalnızca ödül söyler; hakem yalnızca ne kadar yürüdüğünü ve düşüp düşmediğini ölçer.", 14, Color("D9C3AE")))
	left.add_child(warn[0])

	var pred = d.get("prediction", null)
	if pred is Dictionary:
		var qc: Array = UI.card("TAHMİN ET: EĞİTİMDE NE OLACAK?", "", 8)
		qc[1].add_child(UI.para(pred["question"], 15, UI.TEXT))
		var answer_label := UI.para("", 14, UI.TEXT2)
		var buttons: Array = []
		var opts: Array = pred["options"]
		for k in opts.size():
			var b := UI.button(opts[k], "Toggle")
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size.y = 38
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			buttons.append(b)
			qc[1].add_child(b)
		qc[1].add_child(answer_label)
		for k in buttons.size():
			(buttons[k] as Button).pressed.connect(_on_predict.bind(k, buttons, pred, answer_label))
		left.add_child(qc[0])

	# ---------------------------------------------------------------- sağ sütun
	var rs := ScrollContainer.new()
	rs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(rs)
	var right := UI.vbox(14)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rs.add_child(right)
	var mapc: Array = UI.card("LABORATUVAR", "", 6)
	mapc[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(mapc[0])
	var lm := RobotCharts.LabMap.new()
	lm.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lm.custom_minimum_size = Vector2(300, 170)
	lm.goals = d.get("goals", {})
	lm.planks = layout.get("planks", [])
	mapc[1].add_child(lm)
	var legend := UI.hbox(14)
	legend.add_child(UI.label("Robot başlangıç çizgisinde, ayakta başlar; yol ileri gidilen metredir.", 13, UI.MUTED))
	legend.add_child(UI.spacer())
	legend.add_child(UI.label("★ yol hedefleri", 13, UI.STAR))
	mapc[1].add_child(legend)

	var g: Array = UI.card("HEDEFLER", "Card2", 6)
	var texts: Array = d["goals"]["texts"]
	for k in 3:
		var row := UI.hbox(10)
		var sl := UI.label(UI.stars_text(k + 1, k + 1), 15, UI.STAR)
		sl.custom_minimum_size.x = 52
		row.add_child(sl)
		var t := UI.para(texts[k], 15, UI.TEXT)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(t)
		g[1].add_child(row)
	right.add_child(g[0])

	var row2 := UI.hbox(12)
	var rc: Array = UI.card("KURALLAR", "Card2", 4)
	rc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rc[0].size_flags_stretch_ratio = 1.6
	for r in rules(d, layout):
		rc[1].add_child(UI.para("• " + r, 12))
	row2.add_child(rc[0])
	var bc: Array = UI.card("BÜTÇE", "Card2", 4)
	bc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for item in [["Eğitim", "%d tur" % int(lim["rounds"])],
			["Beyin", "en çok %d nöron" % int(lim["max_neurons"])],
			["Paralel robot", "en çok %d" % int(lim.get("max_robots", 64))],
			["Bir tur", "robot başına 2,56 sn"]]:
		var h := UI.hbox(6)
		var a := UI.label(item[0], 13, UI.MUTED)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(a)
		h.add_child(UI.label(item[1], 14, UI.TEXT, true))
		bc[1].add_child(h)
	row2.add_child(bc[0])
	right.add_child(row2)

	var bottom := UI.hbox(12)
	bottom.add_child(UI.spacer())
	var gb := UI.button("Garaja git  →", "Primary", func() -> void: app.go("garage"))
	gb.custom_minimum_size.x = 220
	bottom.add_child(gb)
	root.add_child(bottom)


func _on_predict(k: int, buttons: Array, pred: Dictionary, answer_label: Label) -> void:
	var right := int(pred["answer"])
	var opts: Array = pred["options"]
	for j in buttons.size():
		var bj: Button = buttons[j]
		bj.disabled = true
		if j == right:
			bj.add_theme_color_override("font_disabled_color", UI.GREEN)
		elif j == k:
			bj.add_theme_color_override("font_disabled_color", UI.RED)
	var head := "Doğru tahmin! " if k == right else "Aslında: %s. " % opts[right]
	answer_label.text = head + String(pred["explain"])


## Robotun hissettikleri (garajdaki kuruluma göre: IMU ve eklem hızı sensörleri kapalı olabilir)
static func senses_text(cost: Dictionary, setup: Dictionary) -> String:
	var imu := bool(cost.get("imu", setup.get("imu", true)))
	var js := bool(cost.get("joint_speed", setup.get("joint_speed", true)))
	var out := "Her zaman: gövdesinin yerden yüksekliğini, gövdesinin hızını ve sekiz ekleminin açısını."
	if imu:
		out += " Denge sensörüyle (IMU) gövdesinin ne yana eğildiğini ve ne hızla döndüğünü."
	else:
		out += " Denge sensörü (IMU) yok: gövdesinin öne mi arkaya mı eğildiğini bilmiyor."
	if js:
		out += " Eklem hızı sensörleriyle her eklemin ne hızla döndüğünü."
	else:
		out += " Eklem hızı sensörleri kapalı."
	if bool(setup.get("scanner", false)):
		out += " Yükseklik tarayıcısıyla önündeki zemini."
	out += " Laboratuvarı, çizgileri ya da hedefi görmez: kamerası yok."
	return out


## Kuralların metinleri (sonuç ekranı da kullanır). `layout`: `NnsimRobotLab.lab_json(true)`.
static func rules(d: Dictionary, layout: Dictionary) -> Array:
	var out: Array = []
	var lim: Dictionary = d.get("limits", {})
	out.append("Robot başlangıç çizgisinde, ayakta ve ileri bakarak başlar. Bacakları yalnızca ileri geri sallanır: dönemez, yalnızca düz yürüyebilir.")
	out.append("Gövde 0,2 m'nin altına inerse ya da 72°'den çok eğilirse robot düşmüş sayılır; sınavda düşen robotun denemesi biter.")
	if bool(lim.get("fall_option", false)):
		out.append("Eğitimde düşünce deneme bitsin mi, garajda seçilir (\"Düşünce denemeyi bitir\"). Sınavda her zaman biter.")
	out.append("Yol, gövdenin ileri gittiği metredir; yana kayma sayılmaz.")
	out.append("Bir deneme en fazla %d saniye." % int(d.get("episode_s", 20)))
	var planks: Array = layout.get("planks", [])
	if planks.size() > 0:
		out.append("Sınavda yolun üstünde %d engel tahtası var." % planks.size())
	if bool(layout.get("pushes", false)):
		out.append("Sınavda robot ara sıra itilir.")
	if float(layout.get("payload_kg", 0.0)) > 0.0:
		out.append("Sınavda robotun sırtında %s kg yük var." % UI.num(float(layout["payload_kg"]), 1))
	out.append("Sınava, eğitim boyunca deneme yürüyüşlerinde en iyi sonucu alan beyin girer, keşif gürültüsü olmadan.")
	return out
