extends Control
## Uçuş Akademisi'nin brifingi: hikâye, drone'un neyi bilip neyi bilmediği (pusula, uçuş bilgisayarı,
## varsa mesafe sensörü), "drone parkuru bilmiyor", tahmin sorusu, üstten parkur haritası, hedefler,
## kurallar ve bütçe. Sürüş Akademisi'nin brifingiyle aynı düzen.

const UI := preload("res://academy/ui.gd")
const UcusCharts := preload("res://academy/ucus_charts.gd")

var app


func open(_args: Dictionary) -> void:
	var hangar = app.hangar
	var d: Dictionary = app.level_def(app.level_id)
	var lim: Dictionary = d["limits"]
	var course: Dictionary = JSON.parse_string(hangar.course_json(false))
	var hover: bool = course.get("gates", []).is_empty()

	var root := UI.vbox(16)
	var m := UI.margin(root, 28, 18, 28, 22)
	add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var top := UI.hbox(14)
	top.add_child(UI.button("←  Akademi", "Ghost", func() -> void: app.go("map")))
	var tt := UI.vbox(0)
	tt.add_child(UI.label("Uçuş Akademisi · Seviye %d / %d · Brifing" % [int(d["number"]), app.flight_levels.size()], 13, UI.MUTED))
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
	var pc: Array = UI.card("PUSULA NE SÖYLER?", "Card2", 6)
	pc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if hover:
		pc[1].add_child(UI.para("Hedef noktanın drone'a göre nerede olduğunu: ileride mi, solda mı, yukarıda mı, ne kadar uzakta. Yerin nerede olduğunu söylemez.", 14))
	else:
		pc[1].add_child(UI.para("Sıradaki iki kapının drone'a göre nerede olduğunu ve sıradaki kapıdan hangi yönde geçileceğini. Kapının çerçevesini, ağaçları ya da yeri göstermez.", 14))
	sensors.add_child(pc[0])
	var fc: Array
	if int(lim.get("max_rays", 0)) > 0:
		fc = UI.card("MESAFE SENSÖRÜ NE GÖRÜR?", "Card2", 6)
		fc[1].add_child(UI.para("Burnun önünde yelpaze gibi açılan ışınlar en yakın engelin uzaklığını ölçer, bir ışın da yere bakar. Neye çarptığını bilmez: ağaç da çerçeve de yalnızca \"bir şey\".", 14))
	else:
		fc = UI.card("UÇUŞ BİLGİSAYARI NE ÖLÇER?", "Card2", 6)
		fc[1].add_child(UI.para("Drone'un kendi hızını, ne kadar yatık durduğunu ve ne hızla döndüğünü. Yerden yüksekliğini ve rüzgârı ölçmez: rüzgârı ancak savrulunca anlar.", 14))
	fc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sensors.add_child(fc[0])
	left.add_child(sensors)

	var warn: Array = UI.card("", "Callout", 6)
	warn[1].add_child(UI.label("Drone parkuru bilmiyor", 16, UI.ORANGE_L, true))
	warn[1].add_child(UI.para("Bu haritayı yalnızca sen görüyorsun. Drone dünyayı pusulası ve uçuş bilgisayarıyla bilir. Neyin iyi olduğunu ona yalnızca ödül söyler: hakem parkuru bilir, ödülü o verir.", 14, Color("D9C3AE")))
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
	var right := UI.vbox(14)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var mapc: Array = UI.card("PARKUR", "", 6)
	mapc[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(mapc[0])
	var cm := UcusCharts.CourseMap.new()
	cm.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cm.custom_minimum_size = Vector2(300, 250)
	cm.set_course(course)
	mapc[1].add_child(cm)
	var legend := UI.hbox(14)
	legend.add_child(UI.label(_course_info(course, d), 13, UI.MUTED))
	legend.add_child(UI.spacer())
	if not course.get("obstacles", []).is_empty():
		legend.add_child(UI.label("● ağaç", 13, UI.GREEN))
	if not hover:
		legend.add_child(UI.label("▬ kapı, ok geçiş yönü", 13, UI.ORANGE_L))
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
	for r in _rules(d, course):
		rc[1].add_child(UI.para("• " + r, 13))
	row2.add_child(rc[0])
	var bc: Array = UI.card("BÜTÇE", "Card2", 4)
	bc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pts := float(lim.get("sensor_points", 0))
	for item in [["Eğitim", "%d tur" % int(lim["rounds"])],
			["Sensör puanı", "en çok %s" % UI.num(pts, 0) if pts > 0.0 else "yok"],
			["Beyin", "en çok %d nöron" % int(lim["max_neurons"])],
			["Paralel drone", "en çok %d" % int(lim.get("max_drones", 64))]]:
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


static func _course_info(course: Dictionary, d: Dictionary) -> String:
	var gates: Array = course.get("gates", [])
	if gates.is_empty():
		var hv: Dictionary = course.get("hover", {})
		return "asılı kalma hedefi · %s m yükseklikte" % UI.num(float(hv.get("pos", [0, 0, 0])[1]))
	var laps := int(d.get("finish_laps", 1))
	var length := UcusCharts.course_length(course)
	if UcusCharts.Yardim.is_loop(course):
		return "%d kapılı halka · tur %d m%s" % [gates.size(), int(round(length)), " · %d tur" % laps if laps > 1 else ""]
	return "%d kapı · %d m" % [gates.size(), int(round(length))]


func _rules(d: Dictionary, course: Dictionary) -> Array:
	var out: Array = []
	var gates: Array = course.get("gates", [])
	var things := ["yere"]
	if not course.get("obstacles", []).is_empty():
		things.append("ağaca")
	if not gates.is_empty() and float(course.get("frame", 0.0)) > 0.0:
		things.append("kapının çerçevesine")
	var who: String = things[0]
	if things.size() > 1:
		who = ", ".join(things.slice(0, things.size() - 1)) + " ya da " + String(things[-1])
	out.append("%s değen drone o denemeyi bitirir." % (who.substr(0, 1).to_upper() + who.substr(1)))
	if gates.is_empty():
		var hv: Dictionary = course.get("hover", {})
		out.append("Hedef, kalkış pistinin üstünde %s m yarıçaplı bir küre: drone onun içinde durmalı." % UI.num(float(hv.get("radius", 0.5))))
	else:
		out.append("Kapılardan sırayla ve oklu yönden geçilir; %s m genişliğindeki açıklığın ortasından." % UI.num(float(course.get("half", 1.0)) * 2.0))
		var laps := int(d.get("finish_laps", 1))
		if laps > 1:
			out.append("Parkur %d tur: bütün kapılardan sırayla geçince bir tur." % laps)
	out.append("Sıradaki hedeften 40 m'den fazla uzaklaşan drone kaybolmuş sayılır.")
	out.append("Bir deneme en fazla %d saniye." % int(d.get("episode_s", 30)))
	var w = d.get("exam_wind", null)
	if w is Dictionary:
		var mean: Array = w.get("mean", [0, 0])
		var sp := Vector2(float(mean[0]), float(mean[1])).length()
		out.append("Sınavda rüzgâr var: ortalama %s m/s, esintilerle %s m/s'ye kadar." % [UI.num(sp), UI.num(sp + float(w.get("gust", 0.0)))])
	if float(d.get("battery_j", 0.0)) > 0.0:
		out.append("Pil küçük: itki enerji harcar (güç itkinin karesiyle artar), hızlı uçuşta hava direnci de. Pil bitince motorlar durur.")
	var moving := false
	for o in course.get("obstacles", []):
		if float(o.get("jitter", 0.0)) > 0.0:
			moving = true
	if moving:
		out.append("Taralı bölgelerdeki ağaçların yeri her denemede değişir.")
	return out
