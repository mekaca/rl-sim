extends Control
## Uçuş Akademisi'nin sınav sonucu. Çerçevesi sonuc.gd'de (yıldızlar, hedefler, kademeli ipucu, kavram,
## ustalık, tahmin); burada sınav uçuşunun izi (parkurun üstten haritası), ölçüleri ve hikâyesi. Orman
## seviyesinde iz, bütün sınav ormanlarının küçük haritalarıdır; tıklanan orman büyük çizilir.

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
## Sınav ormanlarının haritaları, büyük harita ve onun yazısı
var _maps: Array = []
var _big
var _big_text: Label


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
	var forest: bool = def.get("forest", null) is Dictionary
	if forest:
		var n := int(ev.get("forests", 0))
		var ok := int(ev.get("forests_passed", 0))
		end_chip = ["%d / %d orman" % [ok, n], "iyi" if flags.size() > 1 and bool(flags[1]) else ("notr" if flags.size() > 0 and bool(flags[0]) else "kotu")]
	var curve := {}
	var hist = JSON.parse_string(hangar.history_json())
	if forest and hist is Array and not hist.is_empty():
		var fc := UcusCharts.ForestChart.new()
		fc.rounds = hist
		fc.budget = int(hangar.budget())
		fc.best = int(res.get("best_round", 0))
		curve = {"title": "Eğitim · parkuru bitirme oranı", "chart": fc, "legend": UcusCharts.forest_legend()}
	elif hist is Array and not hist.is_empty():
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
			UcusCharts.forest_count_text(int(su.get("forests", 0))) if forest else
			"%d drone · %s" % [int(su.get("drones", 0)), LEARN.get(String(su.get("learning", "")), "?")]],
		"trace_title": "Sınav · yeni ormanlar, üstten" if forest else "Sınav izi · üstten", "end": end_chip,
		"fill": _forest_trace.bind(def, ev, course) if forest else _trace.bind(def, ev, course, end), "ev": ev, "setup": su, "curve": curve})


## Sol kart: üstten harita ve ölçüler
func _trace(box: VBoxContainer, def: Dictionary, ev: Dictionary, course: Dictionary, end: String) -> void:
	var cm := UcusCharts.CourseMap.new()
	cm.show_heights = false
	cm.trails = [{"points": path, "color": UI.LINE, "end": end}]
	cm.set_course(course)
	box.add_child(Sonuc.grow(cm, Vector2(260, 220)))
	box.add_child(Sonuc.stats(_stats(ev, course, def)))
	box.add_child(Sonuc.watch_button("Uçuşu izle", _watch))


## Sol kart (orman seviyesi): sınav ormanlarının küçük haritaları; altında seçilenin büyüğü ve ölçüler
func _forest_trace(box: VBoxContainer, def: Dictionary, ev: Dictionary, course: Dictionary) -> void:
	var fl: Array = res.get("flights", [])
	var area: Dictionary = def["forest"]
	var grid := GridContainer.new()
	grid.columns = 10
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	box.add_child(grid)
	# Açılışta geçilemeyen ilk orman büyük durur (hepsi geçildiyse ilki)
	var pick := 1
	for k in range(fl.size() - 1, -1, -1):
		if String(fl[k].get("end", "")) != "finished":
			pick = k + 1
	for k in fl.size():
		var mp := _forest_map(fl[k], area, course)
		mp.number = k + 1
		mp.tooltip_text = _flight_line(fl[k], k + 1)
		mp.picked.connect(_pick_forest)
		mp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mp.custom_minimum_size.y = 84
		grid.add_child(mp)
		_maps.append(mp)
	var row := UI.hbox(14)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(row)
	_big = UcusCharts.ForestMap.new()
	_big.course = course
	_big.area = area
	_big.custom_minimum_size = Vector2(150, 200)
	_big.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(_big)
	var v := UI.vbox(8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	_big_text = UI.para("", 16, UI.TEXT)
	v.add_child(_big_text)
	v.add_child(UI.para("Küçük haritalardan birine tıkla: o ormandaki uçuş burada büyür.", 14, UI.MUTED))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	var rows: Array = [["Yeni ormanlar", "%d / %d" % [int(ev.get("forests_passed", 0)), int(ev.get("forests", 0))]],
		["Eğitim ormanları", "%d / %d" % [int(ev.get("seen_passed", 0)), int(ev.get("seen", 0))]]]
	if int(ev.get("forests_passed", 0)) > 0:
		rows.append(["Ortalama süre", "%s sn" % UI.num(float(ev.get("time_s", 0.0)))])
	v.add_child(Sonuc.stats(rows))
	v.add_child(Sonuc.watch_button("Uçuşları izle", _watch))
	if not fl.is_empty():
		_pick_forest(pick)


func _forest_map(f: Dictionary, area: Dictionary, course: Dictionary) -> Control:
	var mp := UcusCharts.ForestMap.new()
	mp.course = course
	mp.area = area
	mp.trees = f.get("trees", [])
	mp.path = f.get("path", [])
	mp.end = String(f.get("end", ""))
	return mp


func _pick_forest(number: int) -> void:
	for mp in _maps:
		mp.selected = mp.number == number
		mp.queue_redraw()
	var f: Dictionary = res["flights"][number - 1]
	_big.trees = f.get("trees", [])
	_big.path = f.get("path", [])
	_big.end = String(f.get("end", ""))
	_big.queue_redraw()
	_big_text.text = _flight_line(f, number)


## "7. orman: 2. kapıya giderken ağaca çarptı (4,3 sn)."
static func _flight_line(f: Dictionary, number: int) -> String:
	var t := UI.num(float(f.get("time_s", 0.0)))
	var end := String(f.get("end", ""))
	if end == "finished":
		return "%d. orman: parkuru %s sn'de bitirdi." % [number, t]
	return "%d. orman: %d. kapıya giderken %s (%s sn)." % [number, int(f.get("gates", 0)) + 1, UcusCharts.end_text(end), t]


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
	if def.get("forest", null) is Dictionary:
		var n := int(ev.get("forests", 0))
		var ok := int(ev.get("forests_passed", 0))
		var out := "Drone %d yeni ormandan %d tanesinde parkuru bitirdi" % [n, ok]
		if ok == 0:
			out = "Drone %d yeni ormanın hiçbirinde parkuru bitiremedi: en sık %s." % [n, UcusCharts.end_text(end)]
		elif ok < n:
			out += "; ötekilerde en sık %s." % UcusCharts.end_text(end)
		else:
			out = "Drone %d yeni ormanın hepsinde parkuru bitirdi." % n
		return out + Kesif.next_star_line(texts, flags)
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
