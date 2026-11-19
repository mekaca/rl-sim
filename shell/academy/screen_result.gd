extends Control
## Sınav sonucu: yıldızlar, eğitim pistindeki ve (varsa) hiç görmediği pistteki sürüş, "Ne
## oldu?", hedefler, kullanılan bütçe ve öğrenilen kavram.

const UI := preload("res://academy/ui.gd")
const TrackMap := preload("res://academy/track_map.gd")

const HEADLINES := ["Henüz olmadı", "Tur tamam! Ama daha iyisi var", "İyi sürüş, ama henüz usta değil", "Usta sürücü!"]

var app
var res: Dictionary = {}


func open(args: Dictionary) -> void:
	res = args.get("report", {})
	var def: Dictionary = app.level_def(app.level_id)
	var rep: Dictionary = res.get("report", {})
	var stars := int(res.get("stars", 0))
	var main: Dictionary = rep.get("main", {})
	var tests: Array = rep.get("tests", [])
	var star_flags: Array = rep.get("stars", [false, false, false])

	var root := UI.vbox(14)
	var m := UI.margin(root, 28, 18, 28, 20)
	add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var top := UI.hbox(16)
	var tv := UI.vbox(2)
	tv.add_child(UI.label("Seviye %d · %s · Sınav" % [int(def["number"]), def["title"]], 13, UI.MUTED))
	tv.add_child(UI.label(HEADLINES[clampi(stars, 0, 3)], 32, UI.TEXT, true))
	top.add_child(tv)
	top.add_child(UI.spacer())
	top.add_child(UI.stars(stars, 46))
	root.add_child(top)

	var body := UI.hbox(18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	# ---------------------------------------------------------------- sol: sürüşler
	var left := UI.vbox(14)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.35
	body.add_child(left)
	var drives := UI.hbox(14)
	drives.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(drives)
	drives.add_child(_drive_card("Eğitim pisti", main, 0, true))
	var level_tests: Array = JSON.parse_string(app.acad.level_json()).get("tests", [])
	for k in level_tests.size():
		var r: Dictionary = tests[k] if k < tests.size() else {}
		drives.add_child(_drive_card(String(level_tests[k]["name"]), r, k + 1, not r.is_empty()))

	var wc: Array = UI.card("NE OLDU?", "", 8)
	var hints: Array = rep.get("hints", [])
	var what := _what_happened(main, star_flags, def)
	wc[1].add_child(UI.para(what, 15, UI.TEXT))
	if hints.size() > 0:
		wc[1].add_child(UI.label("Denenebilecekler", 14, UI.ORANGE_L, true))
		for h in hints:
			wc[1].add_child(UI.para("→  " + String(h), 15, UI.TEXT2))
	left.add_child(wc[0])

	# ---------------------------------------------------------------- sağ: hedefler ve bütçe
	var right := UI.vbox(14)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var g: Array = UI.card("HEDEFLER", "", 8)
	var texts: Array = def["goals"]["texts"]
	for k in 3:
		var row := UI.hbox(10)
		var sl := UI.label(UI.stars_text(k + 1, k + 1), 15, UI.STAR)
		sl.custom_minimum_size.x = 52
		row.add_child(sl)
		var t := UI.para(texts[k], 15, UI.TEXT)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(t)
		var ok: bool = k < star_flags.size() and bool(star_flags[k])
		row.add_child(UI.chip("tamam" if ok else "olmadı", UI.GREEN if ok else UI.RED, Color("12301F") if ok else Color("3A1616")))
		g[1].add_child(row)
	right.add_child(g[0])
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	for item in [["Kullanılan nesil", "%d / %d" % [int(res.get("used_generations", 0)), int(res.get("budget", 0))]],
			["En iyi nesil", "%d." % int(res.get("best_gen", 0))],
			["Sensör puanı", UI.num(float(res.get("sensor_points", 0)))]]:
		var c: Array = UI.card("", "Card2", 2)
		c[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c[1].add_child(UI.label(item[0], 12, UI.MUTED))
		c[1].add_child(UI.label(item[1], 20, UI.TEXT, true))
		grid.add_child(c[0])
	right.add_child(grid)
	var lc: Array = UI.card("", "Callout", 6)
	var concept_head := "Öğrendiğin kavram: " if stars >= 1 else "Bu seviyenin kavramı: "
	lc[1].add_child(UI.label(concept_head + String(def["concept"]).to_lower(), 16, UI.ORANGE_L, true))
	var nf = def.get("new_feature", null)
	lc[1].add_child(UI.para(String(nf["text"]) if nf is Dictionary else String(def["story"]), 14, Color("D9C3AE")))
	right.add_child(lc[0])
	right.add_child(UI.spacer())

	var bottom := UI.hbox(12)
	bottom.add_child(UI.button("Garaja dön ve dene", "", _garage))
	bottom.add_child(UI.button("Akademiye dön", "", _map))
	bottom.add_child(UI.spacer())
	var nxt: String = app.next_after(app.level_id)
	if nxt != "" and app.stars_of(app.level_id) > 0:
		var nb := UI.button("Sonraki: %s  →" % app.level_def(nxt)["title"], "Primary", _next.bind(nxt))
		nb.custom_minimum_size.x = 260
		bottom.add_child(nb)
	root.add_child(bottom)


func _drive_card(title: String, r: Dictionary, which: int, ran: bool) -> PanelContainer:
	var c: Array = UI.card("", "", 8)
	c[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := UI.hbox(8)
	var tl := UI.label(title, 17, UI.TEXT, true)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(tl)
	if not ran:
		h.add_child(UI.chip("denenmedi", UI.MUTED))
	elif bool(r.get("lap", false)):
		h.add_child(UI.chip("geçti", UI.GREEN, Color("12301F")))
	else:
		h.add_child(UI.chip("kaldı", UI.RED, Color("3A1616")))
	c[1].add_child(h)
	if not ran:
		c[1].add_child(UI.para("Bu sınav ikinci yıldızdan sonra yapılır.", 14, UI.DIM))
		return c[0]
	# Haritada sürüşün yolu (sınav pisti başka olabilir: görünümü o piste geçirip okuyoruz)
	app.acad.exam_begin(which)
	var tm := TrackMap.new()
	tm.custom_minimum_size = Vector2(240, 200)
	tm.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tm.show_zones = false
	tm.set_track(app.acad.track_left(), app.acad.track_right(), app.acad.track_center(), JSON.parse_string(app.acad.world_json(false)))
	var pts := PackedVector2Array()
	var xs: Array = r.get("xs", [])
	var ys: Array = r.get("ys", [])
	for i in mini(xs.size(), ys.size()):
		pts.append(Vector2(float(xs[i]), float(ys[i])))
	tm.trails = [{"points": pts, "color": UI.ORANGE, "end": r.get("end", "")}]
	app.acad.solo_end()
	c[1].add_child(tm)
	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 16)
	var rows := []
	if r.get("lap_time", null) != null:
		rows.append(["Tur süresi", "%s sn" % UI.num(float(r["lap_time"]))])
	else:
		rows.append(["Tamamlanan", "%%%d" % int(minf(float(r.get("progress", 0)), 1.0) * 100)])
		rows.append(["Sonuç", UI.end_text(String(r.get("end", "")))])
	if float(r.get("max_speed_near_pedestrian", 0)) > 0.0:
		rows.append(["Yaya yakınında en yüksek hız", "%s m/s" % UI.num(float(r["max_speed_near_pedestrian"]))])
	for row in rows:
		stats.add_child(UI.label(row[0], 14, UI.MUTED))
		stats.add_child(UI.label(row[1], 15, UI.TEXT, true))
	c[1].add_child(stats)
	c[1].add_child(UI.button("Sürüşü izle", "", _watch.bind(which)))
	return c[0]


func _what_happened(main: Dictionary, flags: Array, def: Dictionary) -> String:
	if main.is_empty():
		return "Sınav sonucu yok."
	if not bool(main.get("lap", false)):
		var end := UI.end_text(String(main.get("end", "")))
		return "Araban eğitimde hiç görmediği dünyada pistin %%%d'ini gitti ve %s. Eğitimdeki denemelerden öğrendiği, bu yeni durumda yetmedi." % [int(minf(float(main.get("progress", 0)), 1.0) * 100), end]
	if flags.size() > 1 and not bool(flags[1]):
		return "Tur tamamlandı (%s sn), ama hedef süre %s sn. Araban fazla temkinli ya da yavaş." % [UI.num(float(main["lap_time"])), UI.num(float(def["goals"]["lap_time_s"]), 0)]
	if flags.size() > 2 and not bool(flags[2]):
		return "Tur hem kazasız hem de yeterince hızlı. Üçüncü yıldızın koşulu henüz sağlanmadı: %s." % String(def["goals"]["texts"][2]).to_lower()
	return "Üç yıldız! Araban yalnızca sensörleriyle, hiç görmediği koşullarda da sürebiliyor."


func _watch(which: int) -> void:
	app.go("training", {"mode": "exam", "which": which, "replay": true, "report": res})


func _garage() -> void:
	app.go("garage")


func _map() -> void:
	app.go("map")


func _next(id: String) -> void:
	app.select_level(id)
	app.go("briefing")
