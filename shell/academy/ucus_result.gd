extends Control
## Uçuş Akademisi'nin sınav sonucu: yıldızlar, sınav uçuşunun yolu (üstten harita) ve ölçüleri,
## "Ne oldu?" ve ipucu, hedefler, kullanılan bütçe ve öğrenilen kavram. Sürüş Akademisi'nin sonuç
## ekranıyla aynı düzen.
## Önce keşif (kesif.gd): ipucu kademeli (gözlem, soru, çözüm; "İpucunun devamını göster"), seviyenin ilk
## sınavından sonra "Tahminin" kartı, kavram yalnızca geçen sınavda ("Öğrendiğin kavram"). Ustalık
## yıldızları: seviyenin `goals.histogram`ı varsa öteki eğitimlerin sonuçlarının histogramı ve oyuncunun
## yeri (Uzay Üssü'ndeki gibi); "Ne oldu?"nun sonunda sıradaki yıldızın koşulu.

const UI := preload("res://academy/ui.gd")
const UcusCharts := preload("res://academy/ucus_charts.gd")
const Kesif := preload("res://academy/kesif.gd")

const HEADLINES := ["Henüz olmadı", "İlk yıldız! Ama daha iyisi var", "İyi uçuş, ama henüz usta değil", "Usta pilot!"]

var app
## Sınav raporu: {stars, star_ok, hint, hint_observe, hint_question, hint_when, eval, end_label, best_round}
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
	var su = JSON.parse_string(hangar.setup_json())
	if not su is Dictionary:
		su = {}

	var root := UI.vbox(14)
	var m := UI.margin(root, 28, 18, 28, 20)
	add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var top := UI.hbox(16)
	var tv := UI.vbox(2)
	tv.add_child(UI.label("Uçuş Akademisi · Seviye %d · %s · Sınav" % [int(def["number"]), def["title"]], 13, UI.MUTED))
	tv.add_child(UI.label(HEADLINES[clampi(stars, 0, 3)], 32, UI.TEXT, true))
	top.add_child(tv)
	top.add_child(UI.spacer())
	top.add_child(UI.stars(stars, 46))
	root.add_child(top)

	var body := UI.hbox(18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	# ---------------------------------------------------------------- sol: uçuş
	var left := Kesif.column(body, 1.35)
	var fc: Array = UI.card("", "", 8)
	fc[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
	var h := UI.hbox(8)
	var tl := UI.label("Sınav uçuşu", 17, UI.TEXT, true)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(tl)
	var end := String(ev.get("end", ""))
	if end == "finished":
		h.add_child(UI.chip("bitirdi", UI.GREEN, Color("0F3A2A")))
	elif hover and end == "timeout":
		h.add_child(UI.chip("havada kaldı", UI.SKY_L, Color("10304F")))
	else:
		h.add_child(UI.chip(String(res.get("end_label", UcusCharts.end_text(end))), UI.RED, Color("3A1616")))
	fc[1].add_child(h)
	var split := UI.hbox(14)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fc[1].add_child(split)
	var cm := UcusCharts.CourseMap.new()
	cm.custom_minimum_size = Vector2(300, 220)
	cm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cm.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cm.show_heights = false
	cm.trails = [{"points": path, "color": UI.ORANGE, "end": end}]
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
	# Ustalık: öteki eğitimlerin sonuçları (seviyenin goals.histogram'ı varsa) ve oyuncunun yeri; görev
	# yapıldıysa (en az bir yıldız)
	if stars >= 1:
		var hc := Kesif.histogram_card(def.get("goals", {}).get("histogram", null), ev, su)
		if hc != null:
			sv.custom_minimum_size.x = 270
			sv.add_child(hc)
	sv.add_child(UI.spacer())
	sv.add_child(UI.button("Uçuşu izle", "", _watch))
	split.add_child(sv)
	left.add_child(fc[0])

	var wc: Array = UI.card("NE OLDU?", "", 8)
	var what := _what_happened(ev, flags, def, course)
	wc[1].add_child(UI.para(what, 15, UI.TEXT))
	# Kademeli ipucu: gözlem, soru, çözüm
	wc[1].add_child(Kesif.hint_box(app, app.level_id, Kesif.hint_entries(res, def), what, stars))
	left.add_child(wc[0])

	# ---------------------------------------------------------------- sağ: hedefler ve bütçe
	var right := Kesif.column(body)
	# Seviyenin ilk sınavından sonra: brifingdeki tahmin, doğru muydu, açıklaması
	var pc := Kesif.prediction_result_card(app, app.level_id, def)
	if pc != null:
		right.add_child(pc)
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
		row.add_child(UI.chip("tamam" if ok else "olmadı", UI.GREEN if ok else UI.RED, Color("0F3A2A") if ok else Color("3A1616")))
		g[1].add_child(row)
	right.add_child(g[0])
	var learn := {"yavas": "yavaş", "orta": "orta", "hizli": "hızlı"}
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	var used := int(ev.get("rounds_used", hangar.generation()))
	for item in [["Kullanılan tur", "%d / %d" % [used, int(hangar.budget())]],
			["En iyi deneme", "%d. tur" % int(res.get("best_round", 0))],
			["Kurulum", "%d drone · %s" % [int(su.get("drones", 0)), learn.get(String(su.get("learning", "")), "?")]]]:
		var c: Array = UI.card("", "Card2", 2)
		c[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c[1].add_child(UI.label(item[0], 12, UI.MUTED))
		c[1].add_child(UI.label(item[1], 19, UI.TEXT, true))
		grid.add_child(c[0])
	right.add_child(grid)
	# Eğitimdeki deneme uçuşları: beyin turlar boyunca nasıl değişti
	var hist = JSON.parse_string(hangar.history_json())
	if hist is Array and not hist.is_empty():
		var rc: Array = UI.card("EĞİTİMDE DENEME UÇUŞLARI · " + ("HEDEFTE GEÇEN SÜRE" if hover else "GEÇİLEN KAPI"), "", 4)
		rc[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
		var chart := UcusCharts.RoundChart.new()
		chart.rounds = hist
		chart.budget = int(hangar.budget())
		chart.hover = hover
		chart.full = maxi(course.get("gates", []).size() * maxi(int(def.get("finish_laps", 1)), 1), 1)
		chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
		# İlk sınavda üstte "Tahminin" kartı da var: grafik biraz kısalır, sütun taşmasın
		chart.custom_minimum_size.y = 76 if pc != null else 110
		rc[1].add_child(chart)
		var lg := UI.hbox(12)
		lg.add_child(UI.label("■ bitirdi" if not hover else "■ havada kaldı", 12, UI.GREEN if not hover else UI.SKY))
		lg.add_child(UI.label("■ çarptı", 12, UI.RED))
		lg.add_child(UI.label("En iyisi sınava girdi: %d. tur" % int(res.get("best_round", 0)), 12, UI.TEXT2))
		rc[1].add_child(lg)
		right.add_child(rc[0])
	# Kavram seviye geçilince açılır
	var lc := Kesif.concept_card(app, app.level_id, def, stars)
	if lc != null:
		right.add_child(lc)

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
	if app.opts.has("sonuc-goruntusu"):
		_result_shot(String(app.opts["sonuc-goruntusu"]))


## --sonuc-goruntusu=/dosya.png: sonuç ekranının görüntüsünü alıp kapanır (geliştirme kısayolu)
func _result_shot(file: String) -> void:
	await get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(file)
		print("ekran görüntüsü: ", file)
	get_tree().quit()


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
			out += " Hedefin içine hiç girmedi."
		if flags.size() > 2 and bool(flags[0]) and bool(flags[1]) and bool(flags[2]):
			out += " Üç yıldız: hedefin tam ortasında, sakin."
		elif not UcusCharts.crashed(end):
			out += Kesif.next_star_line(texts, flags)
		return out
	if end == "finished":
		var out := "Drone parkuru %s sn'de bitirdi." % UI.num(t)
		# Sıradaki yıldızın koşulu (ustalık yıldızında "Ustalık yıldızı için: …"; kesif.gd)
		var nxt := Kesif.next_star_line(texts, flags)
		return out + (nxt if nxt != "" else " Üç yıldız! Beyin bu parkuru gürültüsüz, tek denemede uçabiliyor.")
	var why := {
		"frame": "kapının çerçevesine değdi",
		"obstacle": "bir ağaca çarptı",
		"ground": "yere düştü",
		"lost": "parkurdan 40 m'den fazla uzaklaştı",
		"battery": "pili bitti, motorlar durdu",
		"timeout": "süre doldu",
	}
	var head := "Drone hiçbir kapıdan geçemeden" if gates == 0 else "Drone %d kapıdan geçti, sonra" % gates
	var out := "%s %s (%s sn)." % [head, why.get(end, UcusCharts.end_text(end)), UI.num(t)]
	# Bitirmeden de yıldız aldıysa (ör. "1 tur", "en az 1 kapıdan geç") sıradaki yıldızın koşulu
	if flags.size() > 0 and bool(flags[0]):
		return out + Kesif.next_star_line(texts, flags)
	return out + " Eğitimdeki deneme uçuşlarından öğrendiği, sınavda yetmedi."


func _watch() -> void:
	app.go("training", {"mode": "exam", "replay": true, "report": res, "path": path})


func _next(id: String) -> void:
	app.select_level(id)
	app.go("briefing")
