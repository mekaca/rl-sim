extends Control
## Uçak Akademisi'nin sınav sonucu: yıldızlar, sınav uçuşunun yolu (üstten harita ve yan kesit) ve
## göreve göre ölçüleri (rotada kalkış anı ve yeri, varılan nokta, bitirme süresi; inişte teker koyma
## hızı, nişan noktasına ve eksene göre yeri, durduğu yer), bitiş nedeni, "Ne oldu?" ve ipucu,
## hedefler, kullanılan bütçe, eğitimdeki deneme uçuşları ve öğrenilen kavram. Uçuş Akademisi'nin
## sonuç ekranıyla aynı düzen.

const UI := preload("res://academy/ui.gd")
const UcakCharts := preload("res://academy/ucak_charts.gd")

const HEADLINES := ["Henüz olmadı", "İlk yıldız! Ama daha iyisi var", "İyi uçuş, ama henüz usta değil", "Usta pilot!"]

var app
## Sınav raporu: {stars, star_ok, hint, eval, end_label, best_round}
var res: Dictionary = {}
var path := PackedVector3Array()


func open(args: Dictionary) -> void:
	var airfield = app.airfield
	res = args.get("report", {})
	path = args.get("path", PackedVector3Array())
	var def: Dictionary = app.level_def(app.level_id)
	var stars := int(res.get("stars", 0))
	var ev: Dictionary = res.get("eval", {})
	var flags: Array = res.get("star_ok", [false, false, false])
	var route: Dictionary = JSON.parse_string(airfield.route_json(true))
	var landing: bool = String(def.get("task", "route")) == "landing"

	var root := UI.vbox(14)
	var m := UI.margin(root, 28, 18, 28, 20)
	add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var top := UI.hbox(16)
	var tv := UI.vbox(2)
	tv.add_child(UI.label("Uçak Akademisi · Seviye %d · %s · Sınav" % [int(def["number"]), def["title"]], 13, UI.MUTED))
	tv.add_child(UI.label(HEADLINES[clampi(stars, 0, 3)], 32, UI.TEXT, true))
	top.add_child(tv)
	top.add_child(UI.spacer())
	top.add_child(UI.stars(stars, 46))
	root.add_child(top)

	var body := UI.hbox(18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	# ---------------------------------------------------------------- sol: uçuş
	var left := UI.vbox(14)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.35
	body.add_child(left)
	var fc: Array = UI.card("", "", 8)
	fc[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
	var h := UI.hbox(8)
	var tl := UI.label("Sınav uçuşu", 17, UI.TEXT, true)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(tl)
	var end := String(ev.get("end", ""))
	var label := String(res.get("end_label", UcakCharts.end_text(end)))
	if label == "":
		label = UcakCharts.end_text(end)
	if end == "finished" or end == "landed":
		h.add_child(UI.chip(label, UI.GREEN, Color("12301F")))
	elif end == "timeout":
		h.add_child(UI.chip(label, UI.SKY_L, Color("10202A")))
	else:
		h.add_child(UI.chip(label, UI.RED, Color("3A1616")))
	fc[1].add_child(h)
	var split := UI.hbox(14)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fc[1].add_child(split)
	var maps := UI.vbox(8)
	maps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	maps.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(maps)
	var rm := UcakCharts.RouteMap.new()
	rm.custom_minimum_size = Vector2(300, 170)
	rm.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rm.show_heights = false
	rm.trails = [{"points": path, "color": UI.ORANGE, "end": end}]
	rm.set_route(route)
	maps.add_child(rm)
	var pf := UcakCharts.Profile.new()
	pf.custom_minimum_size = Vector2(300, 100)
	pf.trails = [{"points": path, "color": UI.ORANGE, "end": end}]
	pf.set_route(route)
	maps.add_child(pf)
	var sv := UI.vbox(8)
	sv.custom_minimum_size.x = 290
	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 14)
	stats.add_theme_constant_override("v_separation", 6)
	for row in stat_rows(ev, route, def):
		stats.add_child(UI.label(row[0], 14, UI.MUTED))
		var v := UI.label(row[1], 15, UI.TEXT, true)
		v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.custom_minimum_size.x = 160
		stats.add_child(v)
	sv.add_child(stats)
	sv.add_child(UI.spacer())
	sv.add_child(UI.button("Uçuşu izle", "", _watch))
	split.add_child(sv)
	left.add_child(fc[0])

	var wc: Array = UI.card("NE OLDU?", "", 8)
	wc[1].add_child(UI.para(what_happened(ev, flags, def, route), 15, UI.TEXT))
	var hint = res.get("hint", null)
	if hint != null and String(hint) != "" and stars < 3:
		wc[1].add_child(UI.label("Denenebilecekler", 14, UI.ORANGE_L, true))
		wc[1].add_child(UI.para("→  " + String(hint), 15, UI.TEXT2))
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
		var ok: bool = k < flags.size() and bool(flags[k])
		row.add_child(UI.chip("tamam" if ok else "olmadı", UI.GREEN if ok else UI.RED, Color("12301F") if ok else Color("3A1616")))
		g[1].add_child(row)
	right.add_child(g[0])
	var su = JSON.parse_string(airfield.setup_json())
	if not su is Dictionary:
		su = {}
	var learn := {"yavas": "yavaş", "orta": "orta", "hizli": "hızlı"}
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	for item in [["Kullanılan tur", "%d / %d" % [int(airfield.generation()), int(airfield.budget())]],
			["En iyi deneme", "%d. tur" % int(res.get("best_round", 0))],
			["Kurulum", "%d uçak · %s" % [int(su.get("planes", 0)), learn.get(String(su.get("learning", "")), "?")]]]:
		var c: Array = UI.card("", "Card2", 2)
		c[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c[1].add_child(UI.label(item[0], 12, UI.MUTED))
		c[1].add_child(UI.label(item[1], 19, UI.TEXT, true))
		grid.add_child(c[0])
	right.add_child(grid)
	# Eğitimdeki deneme uçuşları: beyin turlar boyunca nasıl değişti
	var hist = JSON.parse_string(airfield.history_json())
	if hist is Array and not hist.is_empty():
		var rc: Array = UI.card("EĞİTİMDE DENEME UÇUŞLARI · HEDEFLERE GÖRE ★", "", 4)
		rc[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
		var chart := UcakCharts.RoundChart.new()
		chart.rounds = hist
		chart.budget = int(airfield.budget())
		chart.goals = def.get("goals", {})
		chart.setup = su
		chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
		chart.custom_minimum_size.y = 110
		rc[1].add_child(chart)
		var lg := UI.hbox(12)
		lg.add_child(UI.label("■ %s" % ("indi, durdu" if landing else "bitirdi"), 12, UI.GREEN))
		lg.add_child(UI.label("■ kaza", 12, UI.RED))
		lg.add_child(UI.label("■ süre doldu", 12, UI.SKY))
		lg.add_child(UI.label("En iyisi sınava girdi: %d. tur" % int(res.get("best_round", 0)), 12, UI.TEXT2))
		rc[1].add_child(lg)
		right.add_child(rc[0])
	var lc: Array = UI.card("", "Callout", 6)
	var concept_head := "Öğrendiğin kavram: " if stars >= 1 else "Bu seviyenin kavramı: "
	lc[1].add_child(UI.label(concept_head + String(def["concept"]).to_lower(), 16, UI.ORANGE_L, true))
	var nf = def.get("new_feature", null)
	lc[1].add_child(UI.para(String(nf["text"]) if nf is Dictionary else String(def["story"]), 14, Color("D9C3AE")))
	right.add_child(lc[0])

	var bottom := UI.hbox(12)
	bottom.add_child(UI.button("Garaja dön ve dene", "", func() -> void: app.go("garage")))
	bottom.add_child(UI.button("Akademiye dön", "", func() -> void: app.go("map")))
	bottom.add_child(UI.spacer())
	var nxt: String = app.next_after(app.level_id)
	if nxt != "" and app.stars_of(app.level_id) > 0:
		var nb := UI.button("Sonraki: %s  →" % app.level_def(nxt)["title"], "Primary", _next.bind(nxt))
		nb.custom_minimum_size.x = 260
		bottom.add_child(nb)
	root.add_child(bottom)


## Göreve göre ölçüler: [ad, değer]
static func stat_rows(ev: Dictionary, route: Dictionary, def: Dictionary) -> Array:
	var rows: Array = []
	rows.append(["Süre", "%s sn" % UI.num(float(ev.get("time_s", 0.0)))])
	if String(def.get("task", "route")) == "landing":
		var sink = ev.get("touchdown_sink", null)
		rows.append(["Teker koyma", "%s m/s alçalma" % UI.num(float(sink), 1) if sink != null else "yok"])
		var ta = ev.get("touchdown_along", null)
		var am = ev.get("aim_m", null)
		if ta != null and am != null:
			var dd := float(ta) - float(am)
			rows.append(["Nişan noktası", "%d m %s" % [int(round(absf(dd))), "ötesinde" if dd > 0.0 else "önünde"]])
		var off = ev.get("touchdown_offset", null)
		if off != null:
			rows.append(["Eksenden", "%s m" % UI.num(float(off), 1)])
		var stop = ev.get("stop_along", null)
		rows.append(["Durduğu yer", "%d m (pist başından)" % int(round(float(stop))) if stop != null else "-"])
	else:
		var lo = ev.get("liftoff_s", null)
		var la = ev.get("liftoff_along", null)
		if lo == null:
			rows.append(["Kalkış", "havalanmadı"])
		elif la != null and float(la) > float(ev.get("runway_m", 800.0)):
			rows.append(["Kalkış", "%s sn · pistin sonunu geçip çimde" % UI.num(float(lo))])
		else:
			rows.append(["Kalkış", "%s sn, pistin %d. m'sinde" % [UI.num(float(lo)), int(round(float(la) if la != null else 0.0))]])
		var wps: Array = route.get("waypoints", [])
		var need := int(def.get("finish_waypoints", 0))
		rows.append(["Varılan nokta", "%d / %d" % [int(ev.get("waypoints", 0)), need if need > 0 else wps.size()]])
		rows.append(["Rotayı bitirme", "%s sn" % UI.num(float(ev.get("time_s", 0.0))) if String(ev.get("end", "")) == "finished" else "-"])
		rows.append(["En yüksek irtifa", "%d m" % int(round(float(ev.get("max_alt", 0.0))))])
	return rows


## Sınav uçuşunun hikâyesi
static func what_happened(ev: Dictionary, flags: Array, def: Dictionary, route: Dictionary) -> String:
	if ev.is_empty():
		return "Sınav sonucu yok."
	var end := String(ev.get("end", ""))
	var t := float(ev.get("time_s", 0.0))
	var texts: Array = def["goals"]["texts"]
	var out := ""
	if String(def.get("task", "route")) == "landing":
		var sink = ev.get("touchdown_sink", null)
		if sink == null:
			if end == "timeout":
				out = "Uçak süre dolana kadar (%s sn) hiç teker koymadı: havada kaldı." % UI.num(t)
			else:
				out = "Uçak teker koymadan %s (%s sn)." % [UcakCharts.end_text(end), UI.num(t)]
		else:
			var dd := float(ev.get("touchdown_along", 0.0)) - float(ev.get("aim_m", 250.0))
			var where := "nişan noktasının %d m %s" % [int(round(absf(dd))), "ötesinde" if dd > 0.0 else "önünde"]
			out = "Uçak %s sn'de, saniyede %s m alçalarak, %s ve eksenin %s m yanında teker koydu." % [UI.num(float(ev.get("touchdown_s", t))), UI.num(float(sink), 1), where, UI.num(float(ev.get("touchdown_offset", 0.0)), 1)]
			match end:
				"landed":
					out += " Sonra frenleyip pist başından %d m'de durdu." % int(round(float(ev.get("stop_along", 0.0))))
				"hard_landing":
					out += " Bu çok sert: iniş takımı dayanamadı."
				"off_runway":
					out += " Ama pistin dışına çıktı."
				"timeout":
					out += " Ama süre dolana kadar duramadı."
				_:
					if end != "":
						out += " Sonra %s." % UcakCharts.end_text(end)
	else:
		var lo = ev.get("liftoff_s", null)
		var la = ev.get("liftoff_along", null)
		var wp := int(ev.get("waypoints", 0))
		if lo == null:
			var travel := float(ev.get("travel_m", 0.0))
			if travel < 60.0:
				out = "Uçak pistin başında bekledi, hiç kalkmadı."
			else:
				out = "Uçak hiç havalanmadı: yerde %d m gitti. Taksi yapmak da noktaya yaklaştırıyor; ödül uçmayı mı istiyor, yaklaşmayı mı?" % int(round(travel))
		elif la != null and float(la) > float(ev.get("runway_m", 800.0)):
			out = "Uçak pistin sonunu geçip çimde havalandı (%d m'de)." % int(round(float(la)))
		else:
			out = "Uçak %s sn'de, pistin %d. metresinde havalandı." % [UI.num(float(lo)), int(round(float(la) if la != null else 0.0))]
		if lo != null:
			var top := 0.0
			for w in route.get("waypoints", []):
				top = maxf(top, float(w[1]))
			if end == "finished":
				out += " Rotayı %s sn'de bitirdi." % UI.num(t)
			elif wp == 0:
				out += " Hiçbir rota noktasına varamadı"
			else:
				out += " %d noktaya vardı" % wp
			if end != "finished":
				if float(ev.get("max_alt", 0.0)) > top + 60.0:
					out += "; %d m'ye kadar tırmandı, noktaların çok üstünden geçti" % int(round(float(ev.get("max_alt", 0.0))))
				out += ", sonra %s (%s sn)." % [UcakCharts.end_text(end), UI.num(t)]
	if end == "finished" or end == "landed":
		for k in 3:
			if k < flags.size() and not bool(flags[k]):
				return out + " Sıradaki yıldızın koşulu: %s." % String(texts[k]).to_lower()
		return out + " Üç yıldız! Beyin bunu gürültüsüz, tek denemede yapabiliyor."
	if UcakCharts.failed(end):
		out += " Eğitimdeki deneme uçuşlarından öğrendiği, sınavda yetmedi."
	return out


func _watch() -> void:
	app.go("training", {"mode": "exam", "replay": true, "report": res, "path": path})


func _next(id: String) -> void:
	app.select_level(id)
	app.go("briefing")
