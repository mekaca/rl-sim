extends Control
## Uçuş Akademisi'nin sınav sonucu. Çerçevesi sonuc.gd'de (yıldızlar, hedefler, kademeli ipucu, kavram,
## ustalık, tahmin); burada sınav uçuşunun izi (parkurun üstten haritası), ölçüleri ve hikâyesi.

const UI := preload("res://academy/ui.gd")
const UcusCharts := preload("res://academy/ucus_charts.gd")
const Kesif := preload("res://academy/kesif.gd")
const Egitim := preload("res://academy/egitim.gd")
const Sonuc := preload("res://academy/sonuc.gd")
const Training := preload("res://academy/ucus_training.gd")

const HEADLINES := ["Henüz olmadı", "İlk yıldız! Ama daha iyisi var", "İyi uçuş, ama henüz usta değil", "Usta pilot!"]
const LEARN := {"yavas": "yavaş", "orta": "orta", "hizli": "hızlı"}

var app
## Sınav raporu: {stars, star_ok, hint, hint_observe, hint_question, hint_when, eval, end_label, best_round}
var res: Dictionary = {}
var path := PackedVector3Array()


func open(args: Dictionary) -> void:
	var hangar = app.hangar
	res = args.get("report", {})
	path = args.get("path", PackedVector3Array())
	var def: Dictionary = app.level_def(app.level_id)
	var ev: Dictionary = res.get("eval", {})
	var flags: Array = res.get("star_ok", [false, false, false])
	var course: Dictionary = JSON.parse_string(hangar.course_json(true))
	var hover: bool = course.get("gates", []).is_empty()
	var sj = JSON.parse_string(hangar.setup_json())
	var su: Dictionary = sj if sj is Dictionary else {}
	var end := String(ev.get("end", ""))
	var end_chip: Array = [String(res.get("end_label", UcusCharts.end_text(end))), "kotu"]
	if end == "finished":
		end_chip = ["bitirdi", "iyi"]
	elif hover and end == "timeout":
		end_chip = ["havada kaldı", "iyi"]
	var curve := {}
	var hist = JSON.parse_string(hangar.history_json())
	if hist is Array and not hist.is_empty():
		var chart := UcusCharts.RoundChart.new()
		chart.rounds = hist
		chart.budget = int(hangar.budget())
		chart.hover = hover
		chart.full = maxi(course.get("gates", []).size() * maxi(int(def.get("finish_laps", 1)), 1), 1)
		curve = {"title": "Eğitim · " + ("hedefte geçen süre" if hover else "geçilen kapı"), "chart": chart,
			"legend": UcusCharts.legend(hist, hover)}
	Sonuc.build(self, app, {
		"res": res, "stars": int(res.get("stars", 0)), "flags": flags, "replay": bool(args.get("replay", false)),
		"details": Egitim.goal_parts(def, ev, su, Training.METRICS),
		"headlines": HEADLINES, "what": _what_happened(ev, flags, def, course),
		"chips": ["%d / %d tur" % [int(ev.get("rounds_used", hangar.generation())), int(hangar.budget())],
			"En iyi deneme %d. tur" % int(res.get("best_round", 0)),
			"%d drone · %s" % [int(su.get("drones", 0)), LEARN.get(String(su.get("learning", "")), "?")]],
		"trace_title": "Sınav izi · üstten", "end": end_chip,
		"fill": _trace.bind(def, ev, course, end), "ev": ev, "setup": su, "curve": curve})


## Sol kart: üstten harita ve ölçüler
func _trace(box: VBoxContainer, def: Dictionary, ev: Dictionary, course: Dictionary, end: String) -> void:
	var cm := UcusCharts.CourseMap.new()
	cm.show_heights = false
	cm.trails = [{"points": path, "color": UI.LINE, "end": end}]
	cm.set_course(course)
	box.add_child(Sonuc.grow(cm, Vector2(260, 220)))
	box.add_child(Sonuc.stats(_stats(ev, course, def)))
	box.add_child(Sonuc.watch_button("Uçuşu izle", _watch))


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
