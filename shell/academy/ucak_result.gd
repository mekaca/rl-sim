extends Control
## Uçak Akademisi'nin sınav sonucu. Çerçevesi sonuc.gd'de (yıldızlar, hedefler, kademeli ipucu, kavram,
## ustalık, tahmin); burada sınav uçuşunun izi (rotanın üstten haritası, yandan yükseklik profili), ölçüleri
## ve hikâyesi.

const UI := preload("res://academy/ui.gd")
const UcakCharts := preload("res://academy/ucak_charts.gd")
const Kesif := preload("res://academy/kesif.gd")
const Egitim := preload("res://academy/egitim.gd")
const Sonuc := preload("res://academy/sonuc.gd")
const Training := preload("res://academy/ucak_training.gd")

const HEADLINES := ["Henüz olmadı", "İlk yıldız! Ama daha iyisi var", "İyi uçuş, ama henüz usta değil", "Usta pilot!"]
const LEARN := {"yavas": "yavaş", "orta": "orta", "hizli": "hızlı"}

var app
## Sınav raporu: {stars, star_ok, hint, hint_observe, hint_question, hint_when, eval, end_label, best_round}
var res: Dictionary = {}
var path := PackedVector3Array()


func open(args: Dictionary) -> void:
	var airfield = app.airfield
	res = args.get("report", {})
	path = args.get("path", PackedVector3Array())
	var def: Dictionary = app.level_def(app.level_id)
	var ev: Dictionary = res.get("eval", {})
	var flags: Array = res.get("star_ok", [false, false, false])
	var route: Dictionary = JSON.parse_string(airfield.route_json(true))
	var sj = JSON.parse_string(airfield.setup_json())
	var su: Dictionary = sj if sj is Dictionary else {}
	var end := String(ev.get("end", ""))
	var label := String(res.get("end_label", ""))
	if label == "":
		label = UcakCharts.end_text(end)
	var curve := {}
	var hist = JSON.parse_string(airfield.history_json())
	if hist is Array and not hist.is_empty():
		var chart := UcakCharts.RoundChart.new()
		chart.rounds = hist
		chart.budget = int(airfield.budget())
		chart.goals = def.get("goals", {})
		chart.setup = su
		curve = {"title": "Eğitim · deneme uçuşları", "chart": chart,
			"legend": UcakCharts.legend(hist)}
	Sonuc.build(self, app, {
		"res": res, "stars": int(res.get("stars", 0)), "flags": flags, "replay": bool(args.get("replay", false)),
		"details": Egitim.goal_parts(def, ev, su, Training.METRICS),
		"headlines": HEADLINES, "what": what_happened(ev, flags, def, route),
		"chips": ["%d / %d tur" % [int(ev.get("rounds_used", airfield.generation())), int(airfield.budget())],
			"En iyi deneme %d. tur" % int(res.get("best_round", 0)),
			"%d uçak · %s" % [int(su.get("planes", 0)), LEARN.get(String(su.get("learning", "")), "?")]],
		"trace_title": "Sınav izi · üstten ve yandan",
		"end": [label, "iyi" if end == "finished" or end == "landed" else ("notr" if end == "timeout" else "kotu")],
		"fill": _trace.bind(def, ev, route, end), "ev": ev, "setup": su, "curve": curve})


## Sol kart: üstten harita, yandan yükseklik profili, ölçüler
func _trace(box: VBoxContainer, def: Dictionary, ev: Dictionary, route: Dictionary, end: String) -> void:
	var rm := UcakCharts.RouteMap.new()
	rm.show_heights = false
	rm.trails = [{"points": path, "color": UI.LINE, "end": end}]
	rm.set_route(route)
	box.add_child(Sonuc.grow(rm, Vector2(260, 150), 1.7))
	var pf := UcakCharts.Profile.new()
	pf.trails = [{"points": path, "color": UI.LINE, "end": end}]
	pf.set_route(route)
	box.add_child(Sonuc.grow(pf, Vector2(260, 104)))
	box.add_child(Sonuc.stats(stat_rows(ev, route, def)))
	box.add_child(Sonuc.watch_button("Uçuşu izle", _watch))


static func stat_rows(ev: Dictionary, route: Dictionary, def: Dictionary) -> Array:
	var rows: Array = []
	rows.append(["Süre", "%s sn" % UI.num(float(ev.get("time_s", 0.0)))])
	if String(def.get("task", "route")) == "circuit":
		return rows + _circuit_rows(ev, route)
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


## Meydan turunda kalkış, rota ve iniş bir arada
static func _circuit_rows(ev: Dictionary, route: Dictionary) -> Array:
	var lo = ev.get("liftoff_s", null)
	var sink = ev.get("touchdown_sink", null)
	var rows: Array = [["Kalkış", "%s sn" % UI.num(float(lo)) if lo != null else "havalanmadı"]]
	rows.append(["Varılan nokta", "%d / %d" % [int(ev.get("waypoints", 0)), route.get("waypoints", []).size()]])
	rows.append(["En yüksek irtifa", "%d m" % int(round(float(ev.get("max_alt", 0.0))))])
	rows.append(["Teker koyma", "%s m/s alçalma, eksenden %s m" % [UI.num(float(sink), 1), UI.num(float(ev.get("touchdown_offset", 0.0)), 0)] if sink != null else "yok"])
	var stop = ev.get("stop_along", null)
	rows.append(["Durduğu yer", "%d m (pist başından)" % int(round(float(stop))) if stop != null else "-"])
	return rows


## İnişin hikâyesi: teker koyma yeri ve sonrası
static func _touchdown_story(ev: Dictionary, end: String, t: float) -> String:
	var dd := float(ev.get("touchdown_along", 0.0)) - float(ev.get("aim_m", 250.0))
	var where := "nişan noktasının %d m %s" % [int(round(absf(dd))), "ötesinde" if dd > 0.0 else "önünde"]
	var out := "Uçak %s sn'de, saniyede %s m alçalarak, %s ve eksenin %s m yanında teker koydu." % [UI.num(float(ev.get("touchdown_s", t))), UI.num(float(ev.get("touchdown_sink", 0.0)), 1), where, UI.num(float(ev.get("touchdown_offset", 0.0)), 1)]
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
	return out


## Sınav uçuşunun hikâyesi
static func what_happened(ev: Dictionary, flags: Array, def: Dictionary, route: Dictionary) -> String:
	if ev.is_empty():
		return "Sınav sonucu yok."
	var end := String(ev.get("end", ""))
	var t := float(ev.get("time_s", 0.0))
	var texts: Array = def["goals"]["texts"]
	var out := ""
	var need := (route.get("waypoints", []) as Array).size()
	if String(def.get("task", "route")) == "circuit" and int(ev.get("waypoints", 0)) >= need:
		out = "Uçak %d noktanın hepsinden geçti." % need
		if ev.get("touchdown_sink", null) != null:
			out += " " + _touchdown_story(ev, end, t)
		elif end == "timeout":
			out += " Ama süre dolana kadar teker koymadı."
		else:
			out += " Ama teker koymadan %s (%s sn)." % [UcakCharts.end_text(end), UI.num(t)]
	elif String(def.get("task", "route")) == "landing":
		var sink = ev.get("touchdown_sink", null)
		if sink == null:
			if end == "timeout":
				out = "Uçak süre dolana kadar (%s sn) hiç teker koymadı: havada kaldı." % UI.num(t)
			else:
				out = "Uçak teker koymadan %s (%s sn)." % [UcakCharts.end_text(end), UI.num(t)]
		else:
			out = _touchdown_story(ev, end, t)
	else:
		var lo = ev.get("liftoff_s", null)
		var la = ev.get("liftoff_along", null)
		var wp := int(ev.get("waypoints", 0))
		if lo == null:
			var travel := float(ev.get("travel_m", 0.0))
			if travel < 60.0:
				out = "Uçak pistin başında bekledi, hiç kalkmadı."
			else:
				out = "Uçak hiç havalanmadı: yerde %d m gitti." % int(round(travel))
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
		# Sıradaki yıldızın koşulu (ustalık yıldızında "Ustalık yıldızı için: …"; kesif.gd)
		var nxt := Kesif.next_star_line(texts, flags)
		return out + (nxt if nxt != "" else " Üç yıldız! Beyin bunu gürültüsüz, tek denemede yapabiliyor.")
	# Bitirmeden de yıldız aldıysa (ör. "ilk rota noktasına var") sıradaki yıldızın koşulu
	if flags.size() > 0 and bool(flags[0]):
		return out + Kesif.next_star_line(texts, flags)
	if UcakCharts.failed(end):
		out += " Eğitimdeki deneme uçuşlarından öğrendiği, sınavda yetmedi."
	return out


func _watch() -> void:
	app.go("training", {"mode": "exam", "replay": true, "report": res, "path": path})
