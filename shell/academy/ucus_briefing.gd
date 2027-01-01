extends Control
## Uçuş Akademisi'nin brifingi: hikâye, drone'un neyi bilip neyi bilmediği (pusula, uçuş bilgisayarı,
## varsa mesafe sensörü), "drone parkuru bilmiyor", tahmin sorusu, üstten parkur haritası, hedefler,
## kurallar ve bütçe. Sürüş Akademisi'nin brifingiyle aynı düzen.
## Önce keşif (kesif.gd): tahmin kaydedilir, cevabı ve açıklaması ilk sınavdan sonra gelir; seviyenin
## kavramı burada söylenmez, geçen sınavın sonucunda açılır.

const UI := preload("res://academy/ui.gd")
const Kesif := preload("res://academy/kesif.gd")
const UcusCharts := preload("res://academy/ucus_charts.gd")
const Brifing := preload("res://academy/brifing.gd")

var app


func open(_args: Dictionary) -> void:
	var hangar = app.hangar
	var d: Dictionary = app.level_def(app.level_id)
	var lim: Dictionary = d["limits"]
	var course: Dictionary = JSON.parse_string(hangar.course_json(false))
	var hover: bool = course.get("gates", []).is_empty()
	var pts := float(lim.get("sensor_points", 0.0))

	# Üstten parkur haritası; orman seviyesinde yan yana örnek ormanlar
	var forest = d.get("forest", null)
	var cm: Control
	if forest is Dictionary:
		cm = _forests(hangar, course, forest)
		course["forest"] = forest
	else:
		cm = UcusCharts.CourseMap.new()
		cm.custom_minimum_size = Vector2(300, 260)
		cm.set_course(course)
	var extra: Array = [UI.chip(_course_info(course, d), UI.MUTED, UI.PANEL2)]
	if forest is Dictionary:
		extra.append(UI.chip("● ağaç: her ormanda başka yerde", UI.GREEN, UI.PANEL2))
		extra.append(UI.chip("▬ kapı: hep aynı yerde", UI.ORANGE_L, UI.PANEL2))
	if not course.get("obstacles", []).is_empty():
		extra.append(UI.chip("● ağaç", UI.GREEN, UI.PANEL2))
	if not hover and not forest is Dictionary:
		extra.append(UI.chip("▬ kapı, ok geçiş yönü", UI.ORANGE_L, UI.PANEL2))

	var senses: Array = []
	senses.append(["Pusula ne söyler?", "Hedef noktanın drone'a göre nerede olduğunu: ileride mi, solda mı, yukarıda mı, ne kadar uzakta. Yerin nerede olduğunu söylemez." if hover \
		else "Sıradaki iki kapının drone'a göre nerede olduğunu ve sıradaki kapıdan hangi yönde geçileceğini. Kapının çerçevesini, ağaçları ya da yeri göstermez."])
	if int(lim.get("max_rays", 0)) > 0:
		senses.append(["Mesafe sensörü ne görür?", "Burnun önünde yelpaze gibi açılan ışınlar, baktıkları yönde en yakın ağacın uzaklığını ölçer; bir ışın da yere bakar. Kapının çerçevesini görmezler: kapının yerini pusula söyler."])
	var nose: bool = forest is Dictionary and float(forest.get("nose_gain", 0.0)) > 0.0
	senses.append(["Uçuş bilgisayarı ne ölçer?", "Drone'un kendi hızını, ne kadar yatık durduğunu ve ne hızla döndüğünü."
		+ (" Burada burnu da o çevirir: drone ve ışınları hep sıradaki kapıya bakar." if nose else " Yerden yüksekliğini ve rüzgârı ölçmez: rüzgârı ancak savrulunca anlar.")])
	senses.append(["Neyi bilmiyor?", "Bu haritayı yalnızca sen görüyorsun. Drone dünyayı pusulası ve uçuş bilgisayarıyla bilir. Neyin iyi olduğunu ona yalnızca ödül söyler: hakem parkuru bilir, ödülü o verir."])

	var budget: Array = ["%d TUR" % int(lim["rounds"]), "%d PARALEL DRONE" % int(lim.get("max_drones", 64)),
		"BEYİN ≤ %d NÖRON" % int(lim["max_neurons"])]
	budget.append("SENSÖR PUANI ≤ %s" % UI.num(pts, 0) if pts > 0.0 else "SENSÖR PUANI YOK")

	Brifing.build(self, app, {
		"visual": cm,
		"visual_title": "Aynı parkur, başka ormanlar · üstten" if forest is Dictionary else "Parkur · üstten",
		"visual_extra": extra,
		"senses": senses,
		"rules": _rules(d, course),
		"budget": budget,
	})


## Örnek ormanlar yan yana: kapılar aynı yerde, ağaçlar başka yerde. Kutunun genişliğine sığdığı kadar.
static func _forests(hangar, course: Dictionary, area: Dictionary) -> Control:
	var row := UI.hbox(8)
	row.custom_minimum_size = Vector2(300, 260)
	for k in 6:
		var mp := UcusCharts.ForestMap.new()
		mp.course = course
		mp.area = area
		mp.trees = UcusCharts.map_trees(hangar.forest_sample(k))
		mp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(mp)
	return row


static func _course_info(course: Dictionary, d: Dictionary) -> String:
	var gates: Array = course.get("gates", [])
	if gates.is_empty():
		var hv: Dictionary = course.get("hover", {})
		return "asılı kalma hedefi · %s m yükseklikte" % UI.num(float(hv.get("pos", [0, 0, 0])[1]))
	var laps := int(d.get("finish_laps", 1))
	var length := UcusCharts.course_length(course)
	if UcusCharts.Yardim.is_loop(course):
		return "%d kapılı halka · tur %d m%s" % [gates.size(), int(round(length)), " · %d tur" % laps if laps > 1 else ""]
	return "%d kapı · %d m" % [gates.size(), int(round(length))]


func _rules(d: Dictionary, course: Dictionary) -> Array:
	var out: Array = []
	var gates: Array = course.get("gates", [])
	var things := ["yere"]
	if not course.get("obstacles", []).is_empty() or course.has("forest"):
		things.append("ağaca")
	if not gates.is_empty() and float(course.get("frame", 0.0)) > 0.0:
		things.append("kapının çerçevesine")
	var who: String = things[0]
	if things.size() > 1:
		who = ", ".join(things.slice(0, things.size() - 1)) + " ya da " + String(things[-1])
	out.append("%s değen drone o denemeyi bitirir." % (who.substr(0, 1).to_upper() + who.substr(1)))
	if gates.is_empty():
		var hv: Dictionary = course.get("hover", {})
		out.append("Hedef, kalkış pistinin üstünde %s m yarıçaplı bir küre: drone onun içinde durmalı." % UI.num(float(hv.get("radius", 0.5))))
	else:
		out.append("Kapılardan sırayla ve oklu yönden geçilir; %s m genişliğindeki açıklığın ortasından." % UI.num(float(course.get("half", 1.0)) * 2.0))
		var laps := int(d.get("finish_laps", 1))
		if laps > 1:
			out.append("Parkur %d tur: bütün kapılardan sırayla geçince bir tur." % laps)
	if course.has("forest"):
		out.append("Sınav %d yeni ormanda yapılır: kapılar aynı yerde, ağaçlar başka yerde. Drone bu ormanların hiçbirinde eğitilmemiştir." % int(course["forest"].get("exam_forests", 20)))
	out.append("Sıradaki hedeften 40 m'den fazla uzaklaşan drone kaybolmuş sayılır.")
	out.append("Bir deneme en fazla %d saniye." % int(d.get("episode_s", 30)))
	var w = d.get("exam_wind", null)
	if w is Dictionary:
		var mean: Array = w.get("mean", [0, 0])
		var sp := Vector2(float(mean[0]), float(mean[1])).length()
		out.append("Sınavda rüzgâr var: ortalama %s m/s, esintilerle %s m/s'ye kadar." % [UI.num(sp), UI.num(sp + float(w.get("gust", 0.0)))])
	if float(d.get("battery_j", 0.0)) > 0.0:
		out.append("Pil küçük: itki enerji harcar (güç itkinin karesiyle artar), hızlı uçuşta hava direnci de. Pil bitince motorlar durur.")
	var moving := false
	for o in course.get("obstacles", []):
		if float(o.get("jitter", 0.0)) > 0.0:
			moving = true
	if moving:
		out.append("Taralı bölgelerdeki ağaçların yeri her denemede değişir.")
	return out
