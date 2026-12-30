extends Control
## Sürüş Akademisi'nin sınav sonucu. Çerçevesi sonuc.gd'de (yıldızlar, hedefler, kademeli ipucu, kavram,
## tahmin); burada sınav sürüşünün izi, ölçüleri ve hikâyesi. Seviyenin hiç görmediği pistlerde ek
## sınavları varsa haritanın üstündeki sekmelerle gezilir (ek sınavlar ikinci yıldızdan sonra yapılır).

const UI := preload("res://academy/ui.gd")
const TrackMap := preload("res://academy/track_map.gd")
const Charts := preload("res://academy/charts.gd")
const Kesif := preload("res://academy/kesif.gd")
const Sonuc := preload("res://academy/sonuc.gd")

const HEADLINES := ["Henüz olmadı", "Tur tamam! Ama daha iyisi var", "İyi sürüş, ama henüz usta değil", "Usta sürücü!"]

var app
## Sınav raporu: {report: {main, tests, stars, …}, stars, hints…, used_generations, budget, best_gen, sensor_points}
var res: Dictionary = {}
## Sınavlar: [[ad, sürüş raporu], …]; ilki ana sınav
var _drives: Array = []
var _box: VBoxContainer
var _tabs: Array = []


func open(args: Dictionary) -> void:
	res = args.get("report", {})
	var def: Dictionary = app.level_def(app.level_id)
	var rep: Dictionary = res.get("report", {})
	var main: Dictionary = rep.get("main", {})
	var tests: Array = rep.get("tests", [])
	var flags: Array = rep.get("stars", [false, false, false])
	_drives = [["Eğitim pisti", main]]
	var level_tests: Array = JSON.parse_string(app.acad.level_json()).get("tests", [])
	for k in level_tests.size():
		_drives.append([String(level_tests[k]["name"]), tests[k] if k < tests.size() else {}])
	var sj = JSON.parse_string(app.acad.setup_json())
	var su: Dictionary = sj if sj is Dictionary else {}
	var br: Dictionary = su.get("brain", {})
	var curve := {}
	var hist = JSON.parse_string(app.acad.history_json())
	if hist is Array and not hist.is_empty():
		var chart := Charts.GenChart.new()
		for h in hist:
			chart.best.append(float(h["best_progress"]))
			chart.mean.append(float(h["mean_progress"]))
		chart.budget = int(res.get("budget", hist.size()))
		curve = {"title": "Eğitim · pistte ilerleme", "chart": chart,
			"legend": [[UI.ORANGE, "neslin en iyisi"], [UI.SKY, "neslin ortalaması"]]}
	Sonuc.build(self, app, {
		"res": res, "stars": int(res.get("stars", 0)), "flags": flags, "replay": bool(args.get("replay", false)),
		"details": _details(def, main, su, tests, level_tests.size()),
		"headlines": HEADLINES, "what": _what_happened(main, flags, def),
		"chips": ["%d / %d nesil" % [int(res.get("used_generations", 0)), int(res.get("budget", 0))],
			"En iyi %d. nesil" % int(res.get("best_gen", 0)),
			"Sensör %s puan · %d × %d" % [UI.num(float(res.get("sensor_points", 0))), int(br.get("layers", 0)), int(br.get("neurons", 0))]],
		"trace_title": "Sınav izi · üstten", "fill": _trace.bind(clampi(int(args.get("which", 0)), 0, _drives.size() - 1)),
		"ev": {}, "setup": su, "curve": curve})


## Üç hedefin sınavda ölçülen değeri: her hedef için [[metin, tuttu mu], …]. Üçüncü yıldız ikincisiz
## verilmez: kendi koşulu tuttuğu hâlde yıldız yoksa nedeni yazılır.
func _details(def: Dictionary, main: Dictionary, su: Dictionary, tests: Array, total: int) -> Array:
	var flags: Array = res.get("report", {}).get("stars", [false, false, false])
	var lap := bool(main.get("lap", false))
	var third: Dictionary = def.get("goals", {}).get("third", {})
	var limit := int(third.get("value", 0))
	var last := []
	match String(third.get("kind", "")):
		"max_generations":
			var used := int(res.get("used_generations", 0))
			last = [["%d nesil eğitildi" % used, used <= limit]]
		"max_rays":
			var rays := int(su.get("lidar", {}).get("rays", 0))
			last = [["%d LIDAR ışını" % rays, rays <= limit]]
		_:
			if not tests.is_empty():
				var ok := tests.filter(func(t: Dictionary) -> bool: return bool(t.get("lap", false))).size()
				last = [["%d ek sınavdan %d'%s geçti" % [total, ok, Kesif.ek_si(ok)], ok == total]]
	if not bool(flags[1]):
		last.append(["önce ikinci yıldız gerekli", false])
	return [
		[["turu bitirdi" if lap else "turun %%%d'i · %s" % [int(minf(float(main.get("progress", 0)), 1.0) * 100), UI.end_text(String(main.get("end", "")))], lap]],
		[["%s sn" % UI.num(float(main["lap_time"])) if lap and main.get("lap_time", null) != null else "tur bitmedi", bool(flags[1])]],
		last]


## Sol kart: ek sınav varsa sekmeler; altında seçili sürüşün haritası ve ölçüleri
func _trace(box: VBoxContainer, which: int) -> void:
	if _drives.size() > 1:
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 6)
		row.add_theme_constant_override("v_separation", 6)
		for k in _drives.size():
			var r: Dictionary = _drives[k][1]
			var mark := "" if r.is_empty() else ("✓ " if bool(r.get("lap", false)) else "✗ ")
			var b := UI.button(mark + String(_drives[k][0]), "Toggle", _show.bind(k))
			b.toggle_mode = true
			_tabs.append(b)
			row.add_child(b)
		box.add_child(row)
	_box = UI.vbox(10)
	_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_box)
	_show(which)


func _show(which: int) -> void:
	for k in _tabs.size():
		_tabs[k].set_pressed_no_signal(k == which)
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var r: Dictionary = _drives[which][1]
	if r.is_empty():
		var note := UI.para("Bu sınav ikinci yıldızdan sonra yapılır: araban burayı hiç görmedi." if which > 0 else "Sınav sonucu yok.", 16, UI.MUTED)
		note.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_box.add_child(note)
		return
	# Haritada sürüşün yolu (ek sınavın pisti başka olabilir: görünümü o piste geçirip okuyoruz)
	app.acad.exam_begin(which)
	var tm := TrackMap.new()
	tm.show_zones = false
	tm.set_track(app.acad.track_left(), app.acad.track_right(), app.acad.track_center(), JSON.parse_string(app.acad.world_json(false)))
	var pts := PackedVector2Array()
	var xs: Array = r.get("xs", [])
	var ys: Array = r.get("ys", [])
	for i in mini(xs.size(), ys.size()):
		pts.append(Vector2(float(xs[i]), float(ys[i])))
	tm.trails = [{"points": pts, "color": UI.LINE, "end": r.get("end", "")}]
	app.acad.solo_end()
	_box.add_child(Sonuc.grow(tm, Vector2(260, 220)))
	_box.add_child(Sonuc.stats(_stats(r)))
	_box.add_child(Sonuc.watch_button("Sürüşü izle", _watch.bind(which)))


func _stats(r: Dictionary) -> Array:
	var rows: Array = [["Sonuç", UI.end_text(String(r.get("end", "")))]]
	if r.get("lap_time", null) != null:
		rows.append(["Tur süresi", "%s sn" % UI.num(float(r["lap_time"]))])
	else:
		rows.append(["Tamamlanan", "%%%d" % int(minf(float(r.get("progress", 0)), 1.0) * 100)])
	if float(r.get("max_speed_near_pedestrian", 0)) > 0.0:
		rows.append(["Yaya yakınında en yüksek hız", "%s m/s" % UI.num(float(r["max_speed_near_pedestrian"]))])
	return rows


func _what_happened(main: Dictionary, flags: Array, def: Dictionary) -> String:
	if main.is_empty():
		return "Sınav sonucu yok."
	if not bool(main.get("lap", false)):
		var end := UI.end_text(String(main.get("end", "")))
		return "Araban eğitimde hiç görmediği dünyada pistin %%%d'ini gitti ve %s. Eğitimdeki denemelerden öğrendiği, bu yeni durumda yetmedi." % [int(minf(float(main.get("progress", 0)), 1.0) * 100), end]
	if flags.size() > 1 and not bool(flags[1]):
		return "Tur tamamlandı (%s sn), ama hedef süre %s sn. Araban fazla temkinli ya da yavaş." % [UI.num(float(main["lap_time"])), UI.num(float(def["goals"]["lap_time_s"]), 0)]
	if flags.size() > 2 and not bool(flags[2]):
		return "Tur hem kazasız hem de yeterince hızlı. Üçüncü yıldızın koşulu henüz sağlanmadı: %s." % String(def["goals"]["texts"][2]).to_lower()
	return "Üç yıldız! Araban yalnızca sensörleriyle, hiç görmediği koşullarda da sürebiliyor."


func _watch(which: int) -> void:
	app.go("training", {"mode": "exam", "which": which, "replay": true, "report": res})
