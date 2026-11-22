extends Control
## Uçuş Akademisi'nin sınav sonucu: yıldızlar, sınav uçuşunun yolu (üstten harita) ve ölçüleri,
## "Ne oldu?" ve ipucu, hedefler, kullanılan bütçe ve öğrenilen kavram. Sürüş Akademisi'nin sonuç
## ekranıyla aynı düzen.

const UI := preload("res://academy/ui.gd")
const UcusCharts := preload("res://academy/ucus_charts.gd")
const Kutlama := preload("res://academy/kutlama.gd")

const HEADLINES := ["Henüz olmadı", "İlk yıldız! Ama daha iyisi var", "İyi uçuş, ama henüz usta değil", "Usta pilot!"]

var app
## Sınav raporu: {stars, star_ok, hint, eval, end_label, best_round}
var res: Dictionary = {}
var path := PackedVector3Array()


func open(args: Dictionary) -> void:
	var hangar = app.hangar
	res = args.get("report", {})
	path = args.get("path", PackedVector3Array())
	var def: Dictionary = app.level_def(app.level_id)
	var stars := int(res.get("stars", 0))
	var ev: Dictionary = res.get("eval", {})
	var flags: Array = res.get("star_ok", [false, false, false])
	var course: Dictionary = JSON.parse_string(hangar.course_json(true))
	var hover: bool = course.get("gates", []).is_empty()

	var root := UI.vbox(14)
	var m := UI.margin(root, 28, 18, 28, 20)
	add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var animate: bool = not (app.opts.has("bot") or app.opts.has("screenshot") or bool(args.get("replay", false)))
	root.add_child(Kutlama.header("Uçuş Akademisi · Seviye %d · %s · Sınav" % [int(def["number"]), def["title"]], HEADLINES[clampi(stars, 0, 3)], stars, animate))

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
	if end == "finished":
		h.add_child(UI.badge("onay", "bitirdi", UI.GREEN, Color(0.24, 0.84, 0.55, 0.12)))
	elif hover and end == "timeout":
		h.add_child(UI.badge("onay", "havada kaldı", UI.SKY_L, Color(0.25, 0.78, 0.95, 0.12)))
	else:
		h.add_child(UI.badge("carpi", String(res.get("end_label", UcusCharts.end_text(end))), UI.RED, Color(1, 0.39, 0.39, 0.1)))
	fc[1].add_child(h)
	var split := UI.hbox(14)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fc[1].add_child(split)
	var cm := UcusCharts.CourseMap.new()
	cm.custom_minimum_size = Vector2(300, 220)
	cm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cm.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cm.show_heights = false
	cm.trails = [{"points": path, "color": UI.accent, "end": end}]
	cm.set_course(course)
	split.add_child(cm)
	var sv := UI.vbox(8)
	sv.custom_minimum_size.x = 210
	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 14)
	stats.add_theme_constant_override("v_separation", 6)
	for row in _stats(ev, course, def):
		stats.add_child(UI.label(row[0], 14, UI.MUTED))
		stats.add_child(UI.label(row[1], 15, UI.TEXT, true))
	sv.add_child(stats)
	sv.add_child(UI.spacer())
	sv.add_child(UI.icon_button("Uçuşu izle", "oynat", "", _watch))
	split.add_child(sv)
	left.add_child(fc[0])

	var wc: Array = UI.card("Ne oldu?", "", 8)
	wc[1].add_child(UI.para(_what_happened(ev, flags, def, course), 15, UI.TEXT))
	var hint = res.get("hint", null)
	if hint != null and String(hint) != "" and stars < 3:
		wc[1].add_child(UI.label("Denenebilecekler", 15, UI.accent_l, true))
		wc[1].add_child(UI.para("→  " + String(hint), 15, UI.TEXT2))
	left.add_child(wc[0])

	# ---------------------------------------------------------------- sağ: hedefler ve bütçe
	var right := UI.vbox(14)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	right.add_child(Kutlama.goals_card(def["goals"]["texts"], flags))
	var su = JSON.parse_string(hangar.setup_json())
	if not su is Dictionary:
		su = {}
	var learn := {"yavas": "yavaş", "orta": "orta", "hizli": "hızlı"}
	right.add_child(Kutlama.stat_strip([
		["bayrak", "%d / %d" % [int(hangar.generation()), int(hangar.budget())], "kullanılan tur"],
		["kupa", "%d. tur" % int(res.get("best_round", 0)), "en iyi deneme"],
		["drone", "%d · %s" % [int(su.get("drones", 0)), learn.get(String(su.get("learning", "")), "?")], "drone · öğrenme hızı"]]))
	# Eğitimdeki deneme uçuşları: beyin turlar boyunca nasıl değişti
	var hist = JSON.parse_string(hangar.history_json())
	if hist is Array and not hist.is_empty():
		var rc: Array = UI.card("Eğitimde deneme uçuşları · " + ("hedefte geçen süre" if hover else "geçilen kapı"), "", 4)
		rc[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
		var chart := UcusCharts.RoundChart.new()
		chart.rounds = hist
		chart.budget = int(hangar.budget())
		chart.hover = hover
		chart.full = maxi(course.get("gates", []).size() * maxi(int(def.get("finish_laps", 1)), 1), 1)
		chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
		chart.custom_minimum_size.y = 110
		rc[1].add_child(chart)
		var lg := UI.hbox(12)
		lg.add_child(UI.label("■ bitirdi" if not hover else "■ havada kaldı", 12, UI.GREEN if not hover else UI.SKY))
		lg.add_child(UI.label("■ çarptı", 12, UI.RED))
		lg.add_child(UI.label("En iyisi sınava girdi: %d. tur" % int(res.get("best_round", 0)), 12, UI.TEXT2))
		rc[1].add_child(lg)
		right.add_child(rc[0])
	var nf = def.get("new_feature", null)
	right.add_child(Kutlama.concept_card(stars, String(def["concept"]), String(nf["text"]) if nf is Dictionary else String(def["story"])))

	var bottom := UI.hbox(12)
	bottom.add_child(UI.icon_button("Garaja dön ve dene", "anahtar", "", func() -> void: app.go("garage")))
	bottom.add_child(UI.icon_button("Akademiye dön", "bayrak", "", func() -> void: app.go("map")))
	bottom.add_child(UI.spacer())
	var nxt: String = app.next_after(app.level_id)
	if nxt != "" and app.stars_of(app.level_id) > 0:
		var nb := UI.button("Sonraki: %s  →" % app.level_def(nxt)["title"], "Primary", _next.bind(nxt))
		nb.custom_minimum_size.x = 260
		bottom.add_child(nb)
	root.add_child(bottom)


func _stats(ev: Dictionary, course: Dictionary, def: Dictionary) -> Array:
	var rows: Array = []
	var gates: Array = course.get("gates", [])
	rows.append(["Süre", "%s sn" % UI.num(float(ev.get("time_s", 0.0)))])
	if gates.is_empty():
		rows.append(["Hedefin içinde", "%s sn" % UI.num(float(ev.get("hover_inside_s", 0.0)))])
		var err = ev.get("hover_err", null)
		rows.append(["Ortalama sapma", "%s m" % UI.num(float(err), 2) if err != null else "-"])
	else:
		var total := gates.size() * maxi(int(def.get("finish_laps", 1)), 1)
		rows.append(["Geçilen kapı", "%d / %d" % [int(ev.get("gates", 0)), total]])
		var lap = ev.get("lap_time", null)
		if lap != null:
			rows.append(["Tur süresi", "%s sn" % UI.num(float(lap))])
		if bool(course.get("battery", false)):
			rows.append(["Kalan pil", "%%%d" % int(round(float(ev.get("battery_left", 0.0)) * 100))])
	return rows


func _what_happened(ev: Dictionary, flags: Array, def: Dictionary, course: Dictionary) -> String:
	if ev.is_empty():
		return "Sınav sonucu yok."
	var end := String(ev.get("end", ""))
	var t := float(ev.get("time_s", 0.0))
	var gates := int(ev.get("gates", 0))
	var texts: Array = def["goals"]["texts"]
	if course.get("gates", []).is_empty():
		var inside := float(ev.get("hover_inside_s", 0.0))
		var out := ""
		if UcusCharts.crashed(end):
			out = "Drone %s sn sonra %s." % [UI.num(t), UcusCharts.end_text(end)]
		else:
			out = "Drone %s sn boyunca düşmeden uçtu." % UI.num(t)
		if inside > 0.05:
			out += " Hedefin içinde %s sn kaldı." % UI.num(inside)
		else:
			out += " Hedefin içine hiç girmedi: ödül ona hedefin önemli olduğunu söylemedi mi?"
		if flags.size() > 2 and bool(flags[0]) and bool(flags[1]) and bool(flags[2]):
			out += " Üç yıldız: hedefin tam ortasında, sakin."
		return out
	if end == "finished":
		var out := "Drone parkuru %s sn'de bitirdi." % UI.num(t)
		for k in 3:
			if k < flags.size() and not bool(flags[k]):
				return out + " Sıradaki yıldızın koşulu: %s." % String(texts[k]).to_lower()
		return out + " Üç yıldız! Beyin bu parkuru gürültüsüz, tek denemede uçabiliyor."
	var why := {
		"frame": "kapının çerçevesine değdi",
		"obstacle": "bir ağaca çarptı",
		"ground": "yere düştü",
		"lost": "parkurdan 40 m'den fazla uzaklaştı",
		"battery": "pili bitti, motorlar durdu",
		"timeout": "süre doldu",
	}
	var head := "Drone hiçbir kapıdan geçemeden" if gates == 0 else "Drone %d kapıdan geçti, sonra" % gates
	return "%s %s (%s sn). Eğitimdeki deneme uçuşlarından öğrendiği, sınavda yetmedi." % [head, why.get(end, UcusCharts.end_text(end)), UI.num(t)]


func _watch() -> void:
	app.go("training", {"mode": "exam", "replay": true, "report": res, "path": path})


func _next(id: String) -> void:
	app.select_level(id)
	app.go("briefing")
