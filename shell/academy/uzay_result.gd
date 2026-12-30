extends Control
## Uzay Üssü'nün sınav sonucu. Çerçevesi sonuc.gd'de (yıldızlar, hedefler, kademeli ipucu, kavram, ustalık,
## tahmin); burada sınav inişinin izi (iniş sahasının üstten haritası, yükseklik–süre grafiği), ölçüleri
## (bitiş nedeni, değme hızı, iniş alanına uzaklık, kalan yakıt, yere değiş sayısı, havada asılı geçen süre)
## ve hikâyesi. Sınav raporunda `also_planet` varsa aynı beynin öteki gezegendeki inişi de.

const UI := preload("res://academy/ui.gd")
const UzayCharts := preload("res://academy/uzay_charts.gd")
const Kesif := preload("res://academy/kesif.gd")
const Egitim := preload("res://academy/egitim.gd")
const Sonuc := preload("res://academy/sonuc.gd")
const Training := preload("res://academy/uzay_training.gd")

const HEADLINES := ["Henüz olmadı", "İlk yıldız! Ama daha iyisi var", "İyi iniş, ama henüz usta değil", "Usta pilot!"]
const LEARN := {"yavas": "yavaş", "orta": "orta", "hizli": "hızlı"}

var app
## Sınav raporu: {stars, star_ok, hint, hint_observe, hint_question, hint_when, eval, end_label, best_round}
var res: Dictionary = {}
var path := PackedVector3Array()


func open(args: Dictionary) -> void:
	var lab = app.spaceport
	res = args.get("report", {})
	path = args.get("path", PackedVector3Array())
	var def: Dictionary = app.level_def(app.level_id)
	var ev: Dictionary = res.get("eval", {})
	var flags: Array = res.get("star_ok", [false, false, false])
	var sx = JSON.parse_string(lab.site_json(true))
	var site: Dictionary = sx if sx is Dictionary else {}
	var sj = JSON.parse_string(lab.setup_json())
	var su: Dictionary = sj if sj is Dictionary else {}
	var br: Dictionary = su.get("brain", {})
	var end := String(ev.get("end", ""))
	var label := String(res.get("end_label", ""))
	if label == "":
		label = UzayCharts.end_text(end)
	if end == "landed" and not bool(ev.get("on_pad", false)):
		label += " · alanın dışına"
	var curve := {}
	var hist = JSON.parse_string(lab.history_json())
	if hist is Array and not hist.is_empty():
		var chart := UzayCharts.RoundChart.new()
		chart.rounds = hist
		chart.budget = int(lab.budget())
		chart.goals = def.get("goals", {})
		chart.setup = su
		curve = {"title": "Eğitim · her turda %d denemeden kaçı indi" % UzayCharts.RoundChart.flights(hist), "chart": chart,
			"legend": [[UI.GREEN, "iniş alanına"], [UI.CONE, "alanın dışına"], [UI.RED, "inen yok"], [UI.STAR, "yıldızlı"]]}
	Sonuc.build(self, app, {
		"res": res, "stars": int(res.get("stars", 0)), "flags": flags, "replay": bool(args.get("replay", false)),
		"details": Egitim.goal_parts(def, ev, su, Training.METRICS),
		"headlines": HEADLINES, "what": what_happened(ev, flags, def),
		"chips": ["%d / %d tur" % [int(ev.get("rounds_used", lab.generation())), int(lab.budget())],
			"En iyi deneme %d. tur" % int(res.get("best_round", 0)),
			"%d roket · %d × %d · %s" % [int(su.get("rockets", 0)), int(br.get("layers", 0)), int(br.get("neurons", 0)), LEARN.get(String(su.get("learning", "")), "?")]],
		"trace_title": "Sınav izi · " + UzayCharts.planet_name(String(ev.get("planet", site.get("planet", "ay")))),
		"end": [label, "iyi" if end == "landed" else ("kotu" if UzayCharts.Yardim.crashed(end) else "notr")],
		"fill": _trace.bind(def, ev, site, end), "ev": ev, "setup": su, "curve": curve})


## Sol kart: üstten harita, yükseklik–süre grafiği, ölçüler
func _trace(box: VBoxContainer, def: Dictionary, ev: Dictionary, site: Dictionary, end: String) -> void:
	var sm := UzayCharts.SiteMap.new()
	sm.pad_radius = float(site.get("pad_radius", 10.0))
	sm.start_offset = 0.0
	var es = site.get("start", null)
	if es is Array and es.size() >= 3:
		sm.exam_start = Vector3(float(es[0]), float(es[1]), float(es[2]))
	sm.trails = [{"points": path, "color": UI.LINE, "end": end}]
	sm.goal_ring = Kesif.mastery_limit(def, "pad_distance")
	sm.caption = "üstten"
	box.add_child(Sonuc.grow(sm, Vector2(260, 150), 1.7))
	var pf := UzayCharts.Profile.new()
	pf.points = path
	pf.leg_drop = float(site.get("leg_drop", 2.1))
	pf.end = end
	pf.color = UI.LINE
	box.add_child(Sonuc.grow(pf, Vector2(260, 104)))
	box.add_child(Sonuc.stats(stat_rows(ev)))
	box.add_child(Sonuc.watch_button("İnişi izle", _watch))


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
static func what_happened(ev: Dictionary, flags: Array, def: Dictionary) -> String:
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
