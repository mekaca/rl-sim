extends Control
## Uzay Üssü'nün sınav sonucu: yıldızlar, sınav inişinin yolu (iniş sahasının üstten haritasında) ve
## yükseklik–süre grafiği, ölçüler (bitiş nedeni, değme hızı, iniş alanına uzaklık, kalan yakıt, süre,
## yere değiş sayısı, havada asılı geçen süre, gezegen), "Ne oldu?" ve ipucu, hedefler, kullanılan
## bütçe, eğitimdeki deneme inişleri grafiği (her turun deneme inişlerinden kaçı indi, kaçı iniş alanına) ve
## öğrenilen kavram. Robot Laboratuvarı'nın sonuç ekranıyla aynı düzen.
## Önce keşif (kesif.gd): ipucu kademeli (gözlem, soru, çözüm; "İpucunun devamını göster"), seviyenin ilk
## sınavından sonra "Tahminin" kartı, kavram yalnızca geçen sınavda ("Öğrendiğin kavram"). Ustalık
## yıldızlarının denemesi: seviyenin `goals.histogram`ı varsa öteki eğitimlerin sonuçlarının histogramı ve
## oyuncunun yeri; sınav raporunda `also_planet` varsa aynı beynin öteki gezegendeki inişi.

const UI := preload("res://academy/ui.gd")
const UzayCharts := preload("res://academy/uzay_charts.gd")
const Kesif := preload("res://academy/kesif.gd")

const HEADLINES := ["Henüz olmadı", "İlk yıldız! Ama daha iyisi var", "İyi iniş, ama henüz usta değil", "Usta pilot!"]

var app
## Sınav raporu: {stars, star_ok, hint, hint_observe, hint_question, hint_when, eval, end_label, best_round}
var res: Dictionary = {}
var path := PackedVector3Array()


func open(args: Dictionary) -> void:
	var lab = app.spaceport
	res = args.get("report", {})
	path = args.get("path", PackedVector3Array())
	var def: Dictionary = app.level_def(app.level_id)
	var stars := int(res.get("stars", 0))
	var ev: Dictionary = res.get("eval", {})
	var flags: Array = res.get("star_ok", [false, false, false])
	var sx = JSON.parse_string(lab.site_json(true))
	var site: Dictionary = sx if sx is Dictionary else {}
	var su = JSON.parse_string(lab.setup_json())
	if not su is Dictionary:
		su = {}
	var co = JSON.parse_string(lab.cost_json(lab.setup_json()))
	var cost: Dictionary = co if co is Dictionary else {}

	var root := UI.vbox(14)
	var m := UI.margin(root, 28, 18, 28, 20)
	add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var top := UI.hbox(16)
	var tv := UI.vbox(2)
	tv.add_child(UI.label("Uzay Üssü · Seviye %d · %s · Sınav" % [int(def["number"]), def["title"]], 13, UI.MUTED))
	tv.add_child(UI.label(HEADLINES[clampi(stars, 0, 3)], 32, UI.TEXT, true))
	top.add_child(tv)
	top.add_child(UI.spacer())
	top.add_child(UI.stars(stars, 46))
	root.add_child(top)

	var body := UI.hbox(18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	# ---------------------------------------------------------------- sol: iniş
	var left := Kesif.column(body, 1.35)
	var fc: Array = UI.card("", "", 8)
	fc[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
	var h := UI.hbox(8)
	var tl := UI.label("Sınav inişi · %s" % UzayCharts.planet_name(String(ev.get("planet", site.get("planet", "ay")))), 17, UI.TEXT, true)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(tl)
	var end := String(ev.get("end", ""))
	var label := String(res.get("end_label", ""))
	if label == "":
		label = UzayCharts.end_text(end)
	if end == "landed":
		h.add_child(UI.chip(label + (" · iniş alanına" if bool(ev.get("on_pad", false)) else " · alanın dışına"), UI.GREEN, Color("12301F")))
	elif UzayCharts.Yardim.crashed(end):
		h.add_child(UI.chip(label, UI.RED, Color("3A1616")))
	else:
		h.add_child(UI.chip(label, UI.SKY_L, Color("10202A")))
	fc[1].add_child(h)
	var split := UI.hbox(14)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fc[1].add_child(split)
	var maps := UI.vbox(8)
	maps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	maps.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(maps)
	var sm := UzayCharts.SiteMap.new()
	sm.custom_minimum_size = Vector2(260, 170)
	sm.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sm.pad_radius = float(site.get("pad_radius", 10.0))
	sm.start_offset = 0.0
	var es = site.get("start", null)
	if es is Array and es.size() >= 3:
		sm.exam_start = Vector3(float(es[0]), float(es[1]), float(es[2]))
	sm.trails = [{"points": path, "color": UI.ORANGE, "end": end}]
	sm.caption = "üstten · sınav inişinin yolu"
	maps.add_child(sm)
	var pf := UzayCharts.Profile.new()
	pf.custom_minimum_size = Vector2(260, 110)
	pf.points = path
	pf.leg_drop = float(site.get("leg_drop", 2.1))
	pf.end = end
	maps.add_child(pf)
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
	sv.add_child(UI.button("İnişi izle", "", _watch))
	split.add_child(sv)
	left.add_child(fc[0])

	var wc: Array = UI.card("NE OLDU?", "", 8)
	var what := what_happened(ev, flags, def, cost)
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
			["Kurulum", "%d roket · %d × %d · %s" % [int(su.get("rockets", 0)), int(br.get("layers", 0)), int(br.get("neurons", 0)), learn.get(String(su.get("learning", "")), "?")]]]:
		var c: Array = UI.card("", "Card2", 2)
		c[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c[1].add_child(UI.label(item[0], 12, UI.MUTED))
		c[1].add_child(UI.label(item[1], 19, UI.TEXT, true))
		grid.add_child(c[0])
	right.add_child(grid)
	# Eğitimdeki deneme inişleri: beyin turlar boyunca nasıl değişti
	var hist = JSON.parse_string(lab.history_json())
	if hist is Array and not hist.is_empty():
		var rc: Array = UI.card("EĞİTİMDE DENEME İNİŞLERİ · HER TURDA %d İNİŞTEN KAÇI İNDİ" % UzayCharts.RoundChart.flights(hist), "", 4)
		rc[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
		var chart := UzayCharts.RoundChart.new()
		chart.rounds = hist
		chart.budget = int(lab.budget())
		chart.goals = def.get("goals", {})
		chart.setup = su
		chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
		# İlk sınavda üstte "Tahminin" kartı da var: grafik biraz kısalır, sütun taşmasın
		chart.custom_minimum_size.y = 76 if pc != null else 110
		rc[1].add_child(chart)
		var lg := UI.hbox(12)
		lg.add_child(UI.label("■ iniş alanına", 12, UI.GREEN))
		lg.add_child(UI.label("■ alanın dışına", 12, UI.CONE))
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


## Sınavın ölçüleri: [ad, değer]
static func stat_rows(ev: Dictionary) -> Array:
	var rows: Array = []
	var end := String(ev.get("end", ""))
	rows.append(["Bitiş", "%s · %s sn" % [UzayCharts.end_text(end), UI.num(float(ev.get("time_s", 0.0)), 1)]])
	var ts := float(ev.get("touchdown_speed", -1.0))
	rows.append(["Değme hızı", "%s m/s" % UI.num(ts, 2) if ts >= 0.0 else "yere değmedi"])
	if float(ev.get("max_impact", 0.0)) > ts + 0.05 and ts >= 0.0:
		rows.append(["En sert değme", "%s m/s" % UI.num(float(ev["max_impact"]), 2)])
	rows.append(["İniş alanına", "%s m%s" % [UI.num(float(ev.get("pad_distance", 0.0)), 1), " (içinde)" if bool(ev.get("on_pad", false)) else ""]])
	rows.append(["Kalan yakıt", "%%%s · %s kg harcandı" % [UI.num(float(ev.get("fuel_left", 0.0)), 0), UI.num(float(ev.get("fuel_used", 0.0)), 0)]])
	var td := int(ev.get("touchdowns", 0))
	rows.append(["Yere değiş", "%d kez" % td if td != 1 else "1 kez"])
	if float(ev.get("hover_s", 0.0)) > 0.5:
		rows.append(["Havada asılı", "%s sn" % UI.num(float(ev["hover_s"]), 1)])
	rows.append(["En yüksek", "%s m" % UI.num(float(ev.get("max_alt", 0.0)), 0)])
	if bool(ev.get("fuel_out", false)):
		rows.append(["Yakıt", "bitti"])
	# Seviye isterse çekirdek sınavdan sonra aynı beyinle öteki gezegende de iner
	var ap = ev.get("also_planet", null)
	if ap != null and String(ap) != "":
		rows.append(["Aynı beyin " + UzayCharts.planet_loc(String(ap)), also_text(ev)])
	return rows


## Aynı beynin öteki gezegendeki inişi: "indi · 0,8 m/s · merkeze 1,2 m" ya da bitiş nedeni
static func also_text(ev: Dictionary) -> String:
	var ts := float(ev.get("also_touchdown_speed", -1.0))
	if bool(ev.get("also_landed", false)):
		var where := "indi" if bool(ev.get("also_on_pad", false)) else "alanın dışına indi"
		return "%s · %s m/s · merkeze %s m" % [where, UI.num(ts, 1), UI.num(float(ev.get("also_pad_distance", 0.0)), 1)]
	var out := UzayCharts.end_text(String(ev.get("also_end", "")))
	if ts >= 0.0:
		out += " · %s m/s" % UI.num(ts, 1)
	return out


## Sınav inişinin hikâyesi
static func what_happened(ev: Dictionary, flags: Array, def: Dictionary, _cost: Dictionary) -> String:
	if ev.is_empty():
		return "Sınav sonucu yok."
	var end := String(ev.get("end", ""))
	var t := float(ev.get("time_s", 0.0))
	var ts := float(ev.get("touchdown_speed", -1.0))
	var pd := float(ev.get("pad_distance", 0.0))
	var td := int(ev.get("touchdowns", 0))
	var hv := float(ev.get("hover_s", 0.0))
	var texts: Array = def["goals"]["texts"]
	var out := ""
	match end:
		"landed":
			out = "Roket %s sn'de %s: yere %s m/s ile değdi, iniş alanının merkezine %s m uzakta durdu." % [UI.num(t, 0), "iniş alanına indi" if bool(ev.get("on_pad", false)) else "iniş alanının dışına indi", UI.num(ts, 1), UI.num(pd, 1)]
			if td >= 2:
				out += " Durmadan önce %d kez yere değdi." % td
		"leg_break":
			out = "Roket %s sn sonra yere %s m/s ile değdi: ayak 3,5 m/s'ye dayanır, kırıldı." % [UI.num(t, 0), UI.num(float(ev.get("max_impact", ts)), 1)]
		"belly":
			out = "Roket %s sn sonra gövdesinin altıyla (motor çanıyla) yere vurdu." % UI.num(t, 0)
		"tip_over":
			out = "Roket %s sn sonra yere değdi, ama dik duramadı ve devrildi." % UI.num(t, 0)
		"lost":
			out = "Roket iniş alanından fazla uzaklaştı ve kayboldu (%s sn)." % UI.num(t, 0)
		_:
			if td >= 2:
				out = "Roket %d sn boyunca inmedi: iniş alanında %d kez yere değip yeniden havalandı (zıpladı)." % [int(round(t)), td]
			elif hv > 10.0:
				out = "Roket %d sn boyunca inmedi: %d sn havada asılı kaldı." % [int(round(t)), int(round(hv))]
			else:
				out = "Roket %d sn boyunca inmedi." % int(round(t))
	if bool(ev.get("fuel_out", false)):
		out += " Yakıtı bitti."
	var ap = ev.get("also_planet", null)
	if ap != null and String(ap) != "":
		out += " Aynı beyin %s: %s." % [UzayCharts.planet_loc(String(ap)), also_text(ev)]
	if end == "landed":
		# Sıradaki yıldızın koşulu (ustalık yıldızında "Ustalık yıldızı için: …"; kesif.gd)
		var nxt := Kesif.next_star_line(texts, flags)
		return out + (nxt if nxt != "" else " Üç yıldız! Beyin bunu gürültüsüz, tek denemede yapabiliyor.")
	return out + " Eğitimdeki deneme inişlerinden öğrendiği, sınavda yetmedi."


func _watch() -> void:
	app.go("training", {"mode": "exam", "replay": true, "report": res, "path": path})


func _next(id: String) -> void:
	app.select_level(id)
	app.go("briefing")
