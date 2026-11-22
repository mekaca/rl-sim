extends Control
## Uçak Akademisi'nin brifingi: hikâye, yeni özellik, uçağın neyi bilip neyi bilmediği (pusula ve uçuş
## göstergeleri), "uçak rotayı bilmiyor", tahmin sorusu, üstten rota haritası ve yan kesit (inişte
## süzülüş yolu), hedefler, kurallar ve bütçe. Uçuş Akademisi'nin brifingiyle aynı düzen.

const UI := preload("res://academy/ui.gd")
const UcakCharts := preload("res://academy/ucak_charts.gd")

var app


func open(_args: Dictionary) -> void:
	var airfield = app.airfield
	var d: Dictionary = app.level_def(app.level_id)
	var lim: Dictionary = d["limits"]
	var route: Dictionary = JSON.parse_string(airfield.route_json(false))
	var landing: bool = String(d.get("task", "route")) == "landing"

	var root := UI.vbox(16)
	var m := UI.margin(root, 28, 18, 28, 22)
	add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var top := UI.hbox(14)
	top.add_child(UI.button("←  Akademi", "Ghost", func() -> void: app.go("map")))
	var tt := UI.vbox(0)
	tt.add_child(UI.label("Uçak Akademisi · Seviye %d / %d · Brifing" % [int(d["number"]), app.plane_levels.size()], 13, UI.MUTED))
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
	if landing:
		pc[1].add_child(UI.para("Pistteki nişan noktasının ve pistin sonunun uçağa göre nerede olduğunu: ileride mi, solda mı, aşağıda mı, ne kadar uzakta. Süzülüş yolunu çizmez.", 14))
	else:
		pc[1].add_child(UI.para("Sıradaki iki rota noktasının uçağa göre nerede olduğunu: ileride mi, solda mı, yukarıda mı, ne kadar uzakta. Pisti, ağaçları ya da yeri göstermez.", 14))
	sensors.add_child(pc[0])
	var fc: Array = UI.card("GÖSTERGELER NE ÖLÇER?", "Card2", 6)
	fc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var inst := "Uçağın kendi hızını, ne kadar yatık ve eğik durduğunu, ne hızla döndüğünü, irtifasını, motorun gücünü ve tekerleklerin yere değip değmediğini."
	if landing:
		inst += " İnişte ayrıca radar irtifa, dikey hız ve ILS: pist ekseninden ve süzülüş yolundan ne kadar saptığı, burnunun pist yönünden ne kadar döndüğü."
	fc[1].add_child(UI.para(inst + " Rüzgârı ölçmez: ancak savrulunca anlar.", 14))
	sensors.add_child(fc[0])
	left.add_child(sensors)

	var warn: Array = UI.card("", "Callout", 6)
	warn[1].add_child(UI.label("Uçak rotayı bilmiyor", 16, UI.ORANGE_L, true))
	var warn_text := "Bu haritayı yalnızca sen görüyorsun. Uçak dünyayı pusulası ve göstergeleriyle bilir; uçmayı, kalkmayı, inmeyi hiç bilmiyor. Neyin iyi olduğunu ona yalnızca ödül söyler: hakem rotayı bilir, ödülü o verir."
	warn[1].add_child(UI.para(warn_text, 14, Color("D9C3AE")))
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
	var mapc: Array = UI.card("YAKLAŞMA VE PİST" if landing else "ROTA", "", 6)
	mapc[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(mapc[0])
	var rm := UcakCharts.RouteMap.new()
	rm.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rm.custom_minimum_size = Vector2(300, 160)
	rm.set_route(route)
	mapc[1].add_child(rm)
	var pf := UcakCharts.Profile.new()
	pf.custom_minimum_size = Vector2(300, 84)
	pf.set_route(route)
	mapc[1].add_child(pf)
	var legend := UI.hbox(14)
	legend.add_child(UI.label(_route_info(route, d), 13, UI.MUTED))
	legend.add_child(UI.spacer())
	if not landing:
		legend.add_child(UI.label("◯ rota noktası, yanında yüksekliği", 13, UI.SKY_L))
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
	for r in rules(d, route):
		rc[1].add_child(UI.para("• " + r, 12))
	row2.add_child(rc[0])
	var bc: Array = UI.card("BÜTÇE", "Card2", 4)
	bc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for item in [["Eğitim", "%d tur" % int(lim["rounds"])],
			["Beyin", "en çok %d nöron" % int(lim["max_neurons"])],
			["Paralel uçak", "en çok %d" % int(lim.get("max_planes", 64))],
			["Bir tur", "uçak başına 5,1 sn"]]:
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


static func _route_info(route: Dictionary, d: Dictionary) -> String:
	var rw: Dictionary = route.get("runway", {})
	var pist := "pist %d × %d m" % [int(rw.get("length", 800)), int(rw.get("width", 30))]
	var ld = route.get("landing", null)
	if ld is Dictionary:
		return "%s · yaklaşma %s km · süzülüş %s°" % [pist, UI.num(float(ld.get("start_dist", 1000.0)) / 1000.0, 1), UI.num(float(ld.get("glide_deg", 3.0)), 0)]
	var wps: Array = route.get("waypoints", [])
	var need := int(d.get("finish_waypoints", 0))
	var txt := "%s · %d rota noktası" % [pist, wps.size()]
	if need > wps.size():
		txt += " · %d noktaya var (döngü)" % need
	return txt


## Kuralların metinleri (sonuç ekranı da kullanır)
static func rules(d: Dictionary, route: Dictionary) -> Array:
	var out: Array = []
	var landing: bool = String(d.get("task", "route")) == "landing"
	var rw: Dictionary = route.get("runway", {})
	out.append("Burnu, pervanesi ya da kanat ucu yere değen uçak o denemeyi bitirir; tekerlekleri yere çok sert vurmak da kaza.")
	if landing:
		var ld: Dictionary = route.get("landing", {}) if route.get("landing", null) is Dictionary else {}
		out.append("Uçak pistin %s m gerisinde, %s m/s hızla, süzülüş yolunun üstünde başlar. Nişan noktası pist başından %d m ileride." % [UI.num(float(ld.get("start_dist", 1000.0)), 0), UI.num(float(ld.get("speed", 33.0)), 0), int(ld.get("aim_m", 250.0))])
		out.append("Pist %d m uzun, %d m geniş. Tekerlekler pistin dışında yere değerse deneme biter." % [int(rw.get("length", 800)), int(rw.get("width", 45))])
		out.append("Üç tekerlek de yerdeyken pistte 3 m/s'nin altına inen uçak \"indi\" sayılır. Gaz kolu yarının altındayken tekerlekler frenlenir.")
		var ea = d.get("exam_approach", null)
		if ea is Dictionary:
			var off: Array = ea.get("offset", [0, 0, 0])
			var parts: Array = []
			if absf(float(off[0])) > 0.5:
				parts.append("%s m %s" % [UI.num(absf(float(off[0])), 0), "solunda" if float(off[0]) > 0.0 else "sağında"])
			if absf(float(off[1])) > 0.5:
				parts.append("%s m %s" % [UI.num(absf(float(off[1])), 0), "yukarısında" if float(off[1]) > 0.0 else "aşağısında"])
			if parts.size() > 0:
				out.append("Sınavda uçak süzülüş yolunun %s başlar%s." % [" ve ".join(parts), (", burnu %s° yana dönük" % UI.num(absf(float(off[2])), 0)) if absf(float(off[2])) > 0.5 else ""])
		if bool(d.get("limits", {}).get("variety_option", false)):
			out.append("Garajda \"Çeşitli yaklaşmalar\" açıksa eğitim yaklaşmaları her seferinde biraz farklı yerden başlar.")
	else:
		var need := int(d.get("finish_waypoints", 0))
		out.append("Uçak pistin başında durur; pist %d m. Pistin bitiminden önce havalanmak gerekir." % int(rw.get("length", 800)))
		out.append("Rota noktalarına sırayla: noktanın %s m yakınından geçmek yeter (bir küre)." % UI.num(float(route.get("radius", 40.0)), 0))
		if need > 0:
			out.append("%d noktaya varınca rota biter." % need)
		out.append("Sıradaki noktadan 2,5 km uzaklaşan uçak kaybolmuş sayılır.")
	out.append("Bir deneme en fazla %d saniye." % int(d.get("episode_s", 60)))
	var w = d.get("exam_wind", null)
	if w is Dictionary:
		var mean: Array = w.get("mean", [0, 0])
		var sp := Vector2(float(mean[0]), float(mean[1])).length()
		out.append("Sınavda %s var: ortalama %s m/s, esintilerle %s m/s'ye kadar." % [wind_side(route, mean), UI.num(sp), UI.num(sp + float(w.get("gust", 0.0)))])
	if bool(d.get("always_wind", false)) and d.get("wind", null) is Dictionary:
		out.append("Eğitimde de rüzgâr esiyor.")
	return out


## Rüzgârın piste göre yönü (çekirdek düzleminde ortalama, estiği yön): "soldan yan rüzgâr" gibi
static func wind_side(route: Dictionary, mean: Array) -> String:
	var hd := float(route.get("runway", {}).get("heading", 0.0))
	var dir := Vector2(cos(hd), sin(hd))
	var left := Vector2(-dir.y, dir.x)
	var wv := Vector2(float(mean[0]), float(mean[1]))
	if wv.length() < 0.1:
		return "rüzgâr"
	# Rüzgâr nereden esiyor: estiği yönün tersi
	var from := -wv.normalized()
	var ahead := from.dot(dir)
	var side := from.dot(left)
	if absf(side) > absf(ahead):
		return "%s yan rüzgâr" % ("soldan" if side > 0.0 else "sağdan")
	return "karşıdan rüzgâr" if ahead > 0.0 else "arkadan rüzgâr"
