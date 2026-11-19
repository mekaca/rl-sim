extends Control
## Seviye brifingi: hikâye, LIDAR ve kamera ne görür, "araban pisti bilmiyor", tahmin sorusu,
## parkur haritası, hedefler, kurallar ve bütçe.

const UI := preload("res://academy/ui.gd")
const TrackMap := preload("res://academy/track_map.gd")

var app


func open(_args: Dictionary) -> void:
	var d: Dictionary = app.level_def(app.level_id)
	var e: Dictionary = app.level_entry(app.level_id)
	var world: Dictionary = JSON.parse_string(app.acad.world_json(true))
	var lim: Dictionary = d["limits"]

	var root := UI.vbox(16)
	var m := UI.margin(root, 28, 18, 28, 22)
	add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var top := UI.hbox(14)
	top.add_child(UI.button("←  Akademi", "Ghost", func() -> void: app.go("map")))
	var tt := UI.vbox(0)
	tt.add_child(UI.label("Seviye %d / %d · Brifing" % [int(d["number"]), app.levels.size()], 13, UI.MUTED))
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

	var sensors := UI.hbox(12)
	var lc: Array = UI.card("LIDAR NE GÖRÜR?", "Card2", 6)
	lc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lc[1].add_child(UI.para("Her ışın boyunca en yakın şeyin uzaklığını çok iyi ölçer, ama çarptığı şeyin ne olduğunu bilmez. Kenar, koni, yaya: hepsi yalnızca \"bir şey\".", 14))
	sensors.add_child(lc[0])
	var cc: Array
	if bool(lim.get("camera", false)):
		cc = UI.card("KAMERA NE GÖRÜR?", "Card2", 6)
		cc[1].add_child(UI.para("Kaba bir görüntü. Görüntü işleme her pikselin ne olduğunu söyler: yol, kenar, engel, yaya. Uzaktaki küçük bir nesne yalnızca birkaç piksel kaplar. Menzil: %d m." % int(lim.get("camera_range_m", 25)), 14))
	else:
		cc = UI.card("HAKEM NE GÖRÜR?", "Card2", 6)
		cc[1].add_child(UI.para("Ödül (hakem) pisti bilir: ne kadar ilerlediğini, çarpıp çarpmadığını ölçer. Araba bunları görmez; yalnızca ödülü alır.", 14))
	cc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sensors.add_child(cc[0])
	left.add_child(sensors)

	var warn: Array = UI.card("", "Callout", 6)
	warn[1].add_child(UI.label("Araban pisti bilmiyor", 16, UI.ORANGE_L, true))
	warn[1].add_child(UI.para("Bu haritayı yalnızca sen görüyorsun. Araba dünyayı sadece sensörleriyle görür. Pisti bilen tek şey hakem, yani ödül.", 14, Color("D9C3AE")))
	left.add_child(warn[0])

	var pred = d.get("prediction", null)
	if pred is Dictionary:
		var pc: Array = UI.card("TAHMİN ET: EĞİTİMİN BAŞINDA NE OLACAK?", "", 8)
		pc[1].add_child(UI.para(pred["question"], 15, UI.TEXT))
		var answer_label := UI.para("", 14, UI.TEXT2)
		var buttons: Array = []
		var opts: Array = pred["options"]
		for k in opts.size():
			var b := UI.button(opts[k], "Toggle")
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size.y = 38
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			buttons.append(b)
			pc[1].add_child(b)
		pc[1].add_child(answer_label)
		for k in buttons.size():
			var b: Button = buttons[k]
			b.pressed.connect(_on_predict.bind(k, buttons, pred, answer_label))
		left.add_child(pc[0])

	# ---------------------------------------------------------------- sağ sütun
	var right := UI.vbox(14)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var mapc: Array = UI.card("PARKUR", "", 6)
	mapc[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(mapc[0])
	var tm := TrackMap.new()
	tm.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tm.pose_at = func(s: float) -> PackedFloat32Array: return app.acad.track_pose(s)
	tm.set_track(app.acad.track_left(), app.acad.track_right(), app.acad.track_center(), world)
	tm.custom_minimum_size = Vector2(300, 250)
	mapc[1].add_child(tm)
	var cws: int = world.get("crosswalks", []).size()
	var info := "%s · %d m" % [String(d["track"]).replace("akademi_", "").capitalize(), int(e.get("track_length", 0))]
	if cws > 0:
		info += " · %d yaya geçidi" % cws
	var legend := UI.hbox(14)
	legend.add_child(UI.label(info, 13, UI.MUTED))
	legend.add_child(UI.spacer())
	if cws > 0:
		legend.add_child(UI.label("● yaya", 13, UI.PED))
	if world.get("zones", []).size() > 0:
		legend.add_child(UI.label("▮ engel bölgesi (her denemede yer değiştirir)", 13, UI.CONE))
	elif world.get("obstacles", []).size() > 0:
		legend.add_child(UI.label("▮ engel", 13, UI.PURPLE))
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
	for r in _rules(d, world):
		rc[1].add_child(UI.para("• " + r, 13))
	row2.add_child(rc[0])
	var bc: Array = UI.card("BÜTÇE", "Card2", 4)
	bc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for item in [["Eğitim", "%d nesil" % int(lim["generations"])],
			["Sensör puanı", "en çok %s" % UI.num(float(lim["sensor_points"]), 0)],
			["Beyin", "en çok %d nöron" % int(lim["max_neurons"])]]:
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
	bottom.add_child(UI.button("Önce sen sür: Ajan ol", "", _manual))
	var gb := UI.button("Garaja git  →", "Primary", _garage)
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


func _manual() -> void:
	app.go("training", {"mode": "manual", "back": "briefing"})


func _garage() -> void:
	app.go("garage")


func _rules(d: Dictionary, world: Dictionary) -> Array:
	var out := []
	var things := ["kenara"]
	if world.get("obstacles", []).size() > 0 or world.get("zones", []).size() > 0:
		things.append("engele")
	if world.get("crosswalks", []).size() > 0:
		things.append("yayaya")
	var who := ", ".join(things)
	out.append("%s değen araba o denemeyi bitirir. Yalnızca gerçek temas sayılır; yakından geçmek serbest." % (who.substr(0, 1).to_upper() + who.substr(1)))
	out.append("Bir deneme en fazla %d saniye." % int(d.get("episode_s", 90)))
	out.append("%d saniye boyunca ilerleyemeyen araba elenir." % int(d.get("stuck_window_s", 3)))
	var ps = d.get("pedestrian_safety", null)
	if ps is Dictionary:
		out.append("Yoldaki bir yayanın %s m yakınından %s m/s'den hızlı geçmek yasak: deneme biter." % [UI.num(float(ps["distance_m"])), UI.num(float(ps["speed_mps"]), 0)])
	if world.get("crosswalks", []).size() > 0:
		out.append("Yayalar her denemede farklı zamanlarda karşıya geçer.")
	var react := false
	var group := false
	var waiting := false
	for c in d.get("world", {}).get("crosswalks", []):
		if c.get("react_m", null) != null:
			react = true
			var g = c.get("react_group", [1, 1])
			if g is Array and g.size() == 2 and int(g[1]) > 1:
				group = true
			if c.get("react_wait_m", null) != null:
				waiting = true
	if waiting and group:
		out.append("Çocuklar kaldırımın kenarında gruplar hâlinde bekler; araba yaklaşınca peş peşe koşarak karşıya geçerler. LIDAR kaldırım kenarının arkasını göremez.")
	elif waiting:
		out.append("Çocuklar kaldırımın kenarında bekler; araba yaklaşınca koşarak karşıya geçerler. LIDAR kaldırım kenarının arkasını göremez.")
	elif group:
		out.append("Araba geçide yaklaşınca çocuklar gruplar hâlinde yola çıkar: arabanın tam önüne.")
	elif react:
		out.append("Araba geçide yaklaşınca bekleyen yaya, arabanın tam önüne çıkacak şekilde yola adım atar.")
	if world.get("zones", []).size() > 0:
		out.append("Engellerin yeri her denemede değişir.")
	var noise := float(d["limits"].get("lidar_noise_m", 0.0))
	if noise > 0.0:
		out.append("LIDAR ölçümlerinde yaklaşık ±%s m gürültü var." % UI.num(noise))
	return out
