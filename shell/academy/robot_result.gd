extends Control
## Robot Laboratuvarı'nın sınav sonucu. Çerçevesi sonuc.gd'de (yıldızlar, hedefler, kademeli ipucu, kavram,
## ustalık, tahmin); burada sınav yürüyüşünün izi (laboratuvarın üstten haritası), ölçüleri ve hikâyesi.

const UI := preload("res://academy/ui.gd")
const RobotCharts := preload("res://academy/robot_charts.gd")
const Kesif := preload("res://academy/kesif.gd")
const Egitim := preload("res://academy/egitim.gd")
const Sonuc := preload("res://academy/sonuc.gd")
const Training := preload("res://academy/robot_training.gd")

const HEADLINES := ["Henüz olmadı", "İlk yıldız! Ama daha iyisi var", "İyi yürüyüş, ama henüz usta değil", "Usta robotçu!"]
const LEARN := {"yavas": "yavaş", "orta": "orta", "hizli": "hızlı"}

var app
## Sınav raporu: {stars, star_ok, hint, hint_observe, hint_question, hint_when, eval, end_label, best_round}
var res: Dictionary = {}
var path := PackedVector3Array()
## Ders planı satırı: [başlık, metin] (plan yoksa boş)
var _lesson_row: Array = []


func open(args: Dictionary) -> void:
	var lab = app.robotlab
	res = args.get("report", {})
	path = args.get("path", PackedVector3Array())
	var def: Dictionary = app.level_def(app.level_id)
	var ev: Dictionary = res.get("eval", {})
	var flags: Array = res.get("star_ok", [false, false, false])
	var lj = JSON.parse_string(lab.lab_json(true))
	var layout: Dictionary = lj if lj is Dictionary else {}
	var sj = JSON.parse_string(lab.setup_json())
	var su: Dictionary = sj if sj is Dictionary else {}
	var br: Dictionary = su.get("brain", {})
	var end := String(ev.get("end", ""))
	var label := String(res.get("end_label", ""))
	if label == "":
		label = RobotCharts.end_text(end)
	var curve := {}
	var hist = JSON.parse_string(lab.history_json())
	if hist is Array and not hist.is_empty():
		var chart := RobotCharts.RoundChart.new()
		chart.rounds = hist
		chart.budget = int(lab.budget())
		chart.goals = def.get("goals", {})
		chart.setup = su
		curve = {"title": "Eğitim · deneme yürüyüşleri", "chart": chart,
			"legend": [[UI.GREEN, "yürüdü"], [UI.RED, "düştü"], [UI.SKY, "yerinde durdu"]]}
	# Ders planı: dersler ve eğitimin sonunda son derste kaç robot vardı
	var lessons: Array = su.get("lessons", []) if bool(def.get("limits", {}).get("lesson_option", false)) else []
	if not lessons.is_empty() and hist is Array and not hist.is_empty():
		var c: Array = hist[hist.size() - 1].get("lessons", [])
		if not c.is_empty():
			_lesson_row = ["Dersler", "%s, sonunda %d robot son derste" % [RobotCharts.lessons_text(lessons), int(c[c.size() - 1])]]
	Sonuc.build(self, app, {
		"res": res, "stars": int(res.get("stars", 0)), "flags": flags, "replay": bool(args.get("replay", false)),
		"details": Egitim.goal_parts(def, ev, su, Training.METRICS),
		"headlines": HEADLINES, "what": what_happened(ev, flags, def),
		"chips": ["%d / %d tur" % [int(ev.get("rounds_used", lab.generation())), int(lab.budget())],
			"En iyi deneme %d. tur" % int(res.get("best_round", 0)),
			"%d robot · %d × %d · %s" % [int(su.get("robots", 0)), int(br.get("layers", 0)), int(br.get("neurons", 0)), LEARN.get(String(su.get("learning", "")), "?")]],
		"trace_title": "Sınav izi · üstten", "end": [label, "kotu" if end == "fallen" else "iyi"],
		"fill": _trace.bind(def, ev, layout, end), "ev": ev, "setup": su, "curve": curve})


## Sol kart: üstten harita ve ölçüler
func _trace(box: VBoxContainer, def: Dictionary, ev: Dictionary, layout: Dictionary, end: String) -> void:
	var lm := RobotCharts.LabMap.new()
	lm.goals = def.get("goals", {})
	lm.planks = layout.get("planks", [])
	lm.trails = [{"points": path, "color": UI.LINE, "end": end}]
	box.add_child(Sonuc.grow(lm, Vector2(260, 190)))
	box.add_child(Sonuc.stats(stat_rows(ev) + ([_lesson_row] if not _lesson_row.is_empty() else [])))
	box.add_child(Sonuc.watch_button("Yürüyüşü izle", _watch))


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
