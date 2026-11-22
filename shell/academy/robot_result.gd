extends Control
## Robot Laboratuvarı'nın sınav sonucu: yıldızlar, sınav yürüyüşünün yolu (laboratuvarın üstten
## haritasında), ölçüler (yol, ortalama hız, gövdenin ortalama ve en düşük yüksekliği, metre başına
## enerji, yana kayma, süre, düşüş ya da bitiş nedeni), "Ne oldu?" ve ipucu, hedefler, kullanılan
## bütçe, eğitimdeki deneme yürüyüşleri ve öğrenilen kavram. Uçak Akademisi'nin sonuç ekranıyla aynı
## düzen.
## Önce keşif (kesif.gd): ipucu kademeli (gözlem, soru, çözüm; "İpucunun devamını göster"), seviyenin ilk
## sınavından sonra "Tahminin" kartı, kavram yalnızca geçen sınavda ("Öğrendiğin kavram"). Ustalık
## yıldızları: seviyenin `goals.histogram`ı varsa öteki eğitimlerin sonuçlarının histogramı ve oyuncunun
## yeri (Uzay Üssü'ndeki gibi); "Ne oldu?"nun sonunda sıradaki yıldızın koşulu.

const UI := preload("res://academy/ui.gd")
const RobotCharts := preload("res://academy/robot_charts.gd")
const Kesif := preload("res://academy/kesif.gd")

const HEADLINES := ["Henüz olmadı", "İlk yıldız! Ama daha iyisi var", "İyi yürüyüş, ama henüz usta değil", "Usta robotçu!"]

var app
## Sınav raporu: {stars, star_ok, hint, hint_observe, hint_question, hint_when, eval, end_label, best_round}
var res: Dictionary = {}
var path := PackedVector3Array()


func open(args: Dictionary) -> void:
	var lab = app.robotlab
	res = args.get("report", {})
	path = args.get("path", PackedVector3Array())
	var def: Dictionary = app.level_def(app.level_id)
	var stars := int(res.get("stars", 0))
	var ev: Dictionary = res.get("eval", {})
	var flags: Array = res.get("star_ok", [false, false, false])
	var lj = JSON.parse_string(lab.lab_json(true))
	var layout: Dictionary = lj if lj is Dictionary else {}
	var su = JSON.parse_string(lab.setup_json())
	if not su is Dictionary:
		su = {}

	var root := UI.vbox(14)
	var m := UI.margin(root, 28, 18, 28, 20)
	add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var top := UI.hbox(16)
	var tv := UI.vbox(2)
	tv.add_child(UI.label("Robot Laboratuvarı · Seviye %d · %s · Sınav" % [int(def["number"]), def["title"]], 13, UI.MUTED))
	tv.add_child(UI.label(HEADLINES[clampi(stars, 0, 3)], 32, UI.TEXT, true))
	top.add_child(tv)
	top.add_child(UI.spacer())
	top.add_child(UI.stars(stars, 46))
	root.add_child(top)

	var body := UI.hbox(18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	# ---------------------------------------------------------------- sol: yürüyüş
	var left := Kesif.column(body, 1.35)
	var fc: Array = UI.card("", "", 8)
	fc[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
	var h := UI.hbox(8)
	var tl := UI.label("Sınav yürüyüşü", 17, UI.TEXT, true)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(tl)
	var end := String(ev.get("end", ""))
	var label := String(res.get("end_label", RobotCharts.end_text(end)))
	if label == "":
		label = RobotCharts.end_text(end)
	if end == "fallen":
		h.add_child(UI.chip(label, UI.RED, Color("3A1616")))
	else:
		h.add_child(UI.chip(label, UI.GREEN, Color("12301F")))
	fc[1].add_child(h)
	var split := UI.hbox(14)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fc[1].add_child(split)
	var lm := RobotCharts.LabMap.new()
	lm.custom_minimum_size = Vector2(300, 190)
	lm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lm.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lm.goals = def.get("goals", {})
	lm.planks = layout.get("planks", [])
	lm.trails = [{"points": path, "color": UI.ORANGE, "end": end}]
	split.add_child(lm)
	var sv := UI.vbox(8)
	sv.custom_minimum_size.x = 290
	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 14)
	stats.add_theme_constant_override("v_separation", 6)
	for row in stat_rows(ev):
		stats.add_child(UI.label(row[0], 14, UI.MUTED))
		var v := UI.label(row[1], 15, UI.TEXT, true)
		v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.custom_minimum_size.x = 150
		stats.add_child(v)
	sv.add_child(stats)
	# Ustalık: öteki eğitimlerin sonuçları (seviyenin goals.histogram'ı varsa) ve oyuncunun yeri; görev
	# yapıldıysa (en az bir yıldız)
	if stars >= 1:
		var hc := Kesif.histogram_card(def.get("goals", {}).get("histogram", null), ev, su)
		if hc != null:
			sv.add_child(hc)
	sv.add_child(UI.spacer())
	sv.add_child(UI.button("Yürüyüşü izle", "", _watch))
	split.add_child(sv)
	left.add_child(fc[0])

	var wc: Array = UI.card("NE OLDU?", "", 8)
	var what := what_happened(ev, flags, def)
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
		row.add_child(UI.chip("tamam" if ok else "olmadı", UI.GREEN if ok else UI.RED, Color("12301F") if ok else Color("3A1616")))
		g[1].add_child(row)
	right.add_child(g[0])
	var learn := {"yavas": "yavaş", "orta": "orta", "hizli": "hızlı"}
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	var br: Dictionary = su.get("brain", {})
	var used := int(ev.get("rounds_used", lab.generation()))
	for item in [["Kullanılan tur", "%d / %d" % [used, int(lab.budget())]],
			["En iyi deneme", "%d. tur" % int(res.get("best_round", 0))],
			["Kurulum", "%d robot · %d × %d · %s" % [int(su.get("robots", 0)), int(br.get("layers", 0)), int(br.get("neurons", 0)), learn.get(String(su.get("learning", "")), "?")]]]:
		var c: Array = UI.card("", "Card2", 2)
		c[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c[1].add_child(UI.label(item[0], 12, UI.MUTED))
		c[1].add_child(UI.label(item[1], 19, UI.TEXT, true))
		grid.add_child(c[0])
	right.add_child(grid)
	# Eğitimdeki deneme yürüyüşleri: beyin turlar boyunca nasıl değişti
	var hist = JSON.parse_string(lab.history_json())
	if hist is Array and not hist.is_empty():
		var rc: Array = UI.card("EĞİTİMDE DENEME YÜRÜYÜŞLERİ · HEDEFLERE GÖRE ★", "", 4)
		rc[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
		var chart := RobotCharts.RoundChart.new()
		chart.rounds = hist
		chart.budget = int(lab.budget())
		chart.goals = def.get("goals", {})
		chart.setup = su
		chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
		# İlk sınavda üstte "Tahminin" kartı da var: grafik biraz kısalır, sütun taşmasın
		chart.custom_minimum_size.y = 76 if pc != null else 110
		rc[1].add_child(chart)
		var lg := UI.hbox(12)
		lg.add_child(UI.label("■ yürüdü", 12, UI.GREEN))
		lg.add_child(UI.label("■ düştü", 12, UI.RED))
		lg.add_child(UI.label("■ yerinde durdu", 12, UI.SKY))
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
func _result_shot(path: String) -> void:
	await get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(path)
		print("ekran görüntüsü: ", path)
	get_tree().quit()


## Sınavın ölçüleri: [ad, değer]
static func stat_rows(ev: Dictionary) -> Array:
	var rows: Array = []
	var end := String(ev.get("end", ""))
	rows.append(["Yol", "%s m" % UI.num(float(ev.get("distance", 0.0)), 2)])
	rows.append(["Ortalama hız", "%s m/s" % UI.num(float(ev.get("speed", 0.0)), 2)])
	rows.append(["Gövde yüksekliği", "ortalama %s m, en düşük %s m" % [UI.num(float(ev.get("mean_height", 0.0)), 2), UI.num(float(ev.get("min_height", 0.0)), 2)]])
	if end == "fallen":
		rows.append(["Bitiş", "%s sn'de düştü" % UI.num(float(ev.get("time_s", 0.0)))])
	else:
		rows.append(["Bitiş", "%d sn ayakta, düşmedi" % int(round(float(ev.get("time_s", 0.0))))])
	var falls := int(ev.get("falls", 0))
	if falls > 1 or (falls == 1 and end != "fallen"):
		rows.append(["Düşüş", "%d" % falls])
	if float(ev.get("distance", 0.0)) > 0.5:
		rows.append(["Enerji", "%s J/m" % UI.num(float(ev.get("energy_per_m", 0.0)), 0)])
	else:
		rows.append(["Enerji", "%s J (yol yok)" % UI.num(float(ev.get("energy_j", 0.0)), 0)])
	rows.append(["Yana kayma", "%s m" % UI.num(absf(float(ev.get("drift", 0.0))), 2)])
	if int(ev.get("planks", 0)) > 0:
		rows.append(["Geçilen tahta", "%d" % int(ev["planks"])])
	if int(ev.get("pushes", 0)) > 0:
		rows.append(["İtme", "%d" % int(ev["pushes"])])
	if float(ev.get("payload", 0.0)) > 0.0:
		rows.append(["Yük", "%s kg" % UI.num(float(ev["payload"]), 1)])
	return rows


## Sınav yürüyüşünün hikâyesi
static func what_happened(ev: Dictionary, flags: Array, def: Dictionary) -> String:
	if ev.is_empty():
		return "Sınav sonucu yok."
	var end := String(ev.get("end", ""))
	var t := float(ev.get("time_s", 0.0))
	var d := float(ev.get("distance", 0.0))
	var texts: Array = def["goals"]["texts"]
	var out := ""
	if end == "fallen":
		if t < 1.5:
			out = "Robot daha ilk saniyede dengesini kaybetti ve düştü (%s m)." % UI.num(d, 2)
		else:
			out = "Robot %s sn yürüdü, %s m ilerledi, sonra düştü." % [UI.num(t), UI.num(d, 1)]
	elif absf(d) < 1.0:
		out = "Robot %d saniye boyunca ayakta kaldı, ama yerinden neredeyse hiç kıpırdamadı (%s m)." % [int(round(t)), UI.num(d, 2)]
	elif d < 0.0:
		out = "Robot %d saniye boyunca ayakta kaldı, ama geri geri gitti (%s m)." % [int(round(t)), UI.num(d, 1)]
	else:
		out = "Robot %d saniyede %s m yürüdü (ortalama %s m/s) ve düşmedi." % [int(round(t)), UI.num(d, 1), UI.num(float(ev.get("speed", 0.0)), 2)]
	if float(ev.get("mean_height", 0.4)) < 0.3:
		out += " Gövdesi alçakta kaldı (ortalama %s m): robot sürünür gibi." % UI.num(float(ev.get("mean_height", 0.0)), 2)
	if absf(float(ev.get("drift", 0.0))) > 2.0:
		out += " Yürürken %s m yana kaydı." % UI.num(absf(float(ev["drift"])), 1)
	if end != "fallen":
		# Sıradaki yıldızın koşulu (ustalık yıldızında "Ustalık yıldızı için: …"; kesif.gd)
		var nxt := Kesif.next_star_line(texts, flags)
		return out + (nxt if nxt != "" else " Üç yıldız! Beyin bunu gürültüsüz, tek denemede yapabiliyor.")
	return out + " Eğitimdeki deneme yürüyüşlerinden öğrendiği, sınavda yetmedi."


func _watch() -> void:
	app.go("training", {"mode": "exam", "replay": true, "report": res, "path": path})


func _next(id: String) -> void:
	app.select_level(id)
	app.go("briefing")
