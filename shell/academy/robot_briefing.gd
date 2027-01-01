extends Control
## Robot Laboratuvarı'nın brifingi: hikâye, yeni özellik, robotun neyi hissedip neyi hissetmediği
## (yandan şema: eklemler, motorlar, IMU), "robot yürümeyi bilmiyor", tahmin sorusu, laboratuvarın
## üstten haritası (başlangıç çizgisi, metre çizgileri, hedeflerin yol eşikleri), hedefler, kurallar
## ve bütçe. Uçak Akademisi'nin brifingiyle aynı düzen.
## Önce keşif (kesif.gd): tahmin kaydedilir, cevabı ve açıklaması ilk sınavdan sonra gelir; seviyenin
## kavramı burada söylenmez, geçen sınavın sonucunda açılır.

const UI := preload("res://academy/ui.gd")
const Kesif := preload("res://academy/kesif.gd")
const RobotCharts := preload("res://academy/robot_charts.gd")
const Brifing := preload("res://academy/brifing.gd")

var app


func open(_args: Dictionary) -> void:
	var lab = app.robotlab
	var d: Dictionary = app.level_def(app.level_id)
	var lim: Dictionary = d["limits"]
	var su = JSON.parse_string(lab.setup_json())
	var setup: Dictionary = su if su is Dictionary else {}
	var cost = JSON.parse_string(lab.cost_json(lab.setup_json()))
	if not cost is Dictionary:
		cost = {}
	var layout = JSON.parse_string(lab.lab_json(true))
	if not layout is Dictionary:
		layout = {}

	# Laboratuvarın üstten haritası
	var lm := RobotCharts.LabMap.new()
	lm.custom_minimum_size = Vector2(300, 200)
	lm.goals = d.get("goals", {})
	lm.planks = layout.get("planks", [])

	# Robotun yandan şeması (sensörler bölümünde)
	var dg := RobotCharts.RobotDiagram.new()
	dg.imu = bool(cost.get("imu", setup.get("imu", true)))
	dg.joint_speed = bool(cost.get("joint_speed", setup.get("joint_speed", true)))
	dg.compass = bool(cost.get("compass", false))
	dg.torque = float(cost.get("max_torque", 25.0))
	dg.custom_minimum_size = Vector2(260, 150)

	Brifing.build(self, app, {
		"visual": lm,
		"visual_title": "Laboratuvar · üstten",
		"visual_extra": [UI.chip("Robot başlangıç çizgisinde, ayakta başlar; yol ileri gidilen metredir", UI.MUTED, UI.PANEL2),
			UI.chip("★ yol hedefleri", UI.STAR, UI.PANEL2)],
		"senses": [["Robot", dg], ["Robot ne hisseder?", senses_text(cost, setup, not (layout.get("planks", []) as Array).is_empty())], ["Neyi bilmiyor?", "Robot ilk denemede bacaklarını rastgele oynatır: ne ayakta durmayı ne yürümeyi bilir, ileriyi de bilmez. Neyin iyi olduğunu ona yalnızca ödül söyler; hakem yalnızca ne kadar yürüdüğünü ve düşüp düşmediğini ölçer."]],
		"rules": rules(d, layout),
		"budget": ["%d TUR" % int(lim["rounds"]), "%d PARALEL ROBOT" % int(lim.get("max_robots", 64)),
			"BEYİN ≤ %d NÖRON" % int(lim["max_neurons"]), "TUR = ROBOT BAŞINA 2,56 SN"],
	})


## Robotun hissettikleri (garajdaki kuruluma göre: IMU ve eklem hızı sensörleri kapalı olabilir)
static func senses_text(cost: Dictionary, setup: Dictionary, planks: bool = false) -> String:
	var imu := bool(cost.get("imu", setup.get("imu", true)))
	var js := bool(cost.get("joint_speed", setup.get("joint_speed", true)))
	var out := "Her zaman: gövdesinin yerden yüksekliğini, gövdesinin hızını ve sekiz ekleminin açısını."
	if imu:
		out += " Denge sensörüyle (IMU) gövdesinin ne yana eğildiğini ve ne hızla döndüğünü."
	else:
		out += " Denge sensörü (IMU) kapalı."
	if js:
		out += " Eklem hızı sensörleriyle her eklemin ne hızla döndüğünü."
	else:
		out += " Eklem hızı sensörleri kapalı."
	if bool(setup.get("scanner", false)):
		out += " Yükseklik tarayıcısıyla önündeki zemini."
	if bool(setup.get("compass", false)):
		out += " Pusulasıyla gövdesinin yola göre ne yana baktığını."
	out += " Laboratuvarı, çizgileri ya da hedefi görmez: kamerası yok."
	if planks and not bool(setup.get("scanner", false)):
		out += " Yoldaki tahtaları da görmez: birine ayağı takılınca ya da basınca, ancak gövdesinden ve eklemlerinden hisseder."
	return out


## Kuralların metinleri (sonuç ekranı da kullanır). `layout`: `NnsimRobotLab.lab_json(true)`.
static func rules(d: Dictionary, layout: Dictionary) -> Array:
	var out: Array = []
	var lim: Dictionary = d.get("limits", {})
	if bool(lim.get("compass_option", false)):
		out.append("Robot başlangıç çizgisinde, ayakta ve ileri bakarak başlar. Bacakları yalnızca ileri geri sallanır: yana adım atamaz, yönünü ancak bir yandaki bacaklarını ötekilerden çok iterek düzeltir.")
	else:
		out.append("Robot başlangıç çizgisinde, ayakta ve ileri bakarak başlar. Bacakları yalnızca ileri geri sallanır: dönemez, yalnızca düz yürüyebilir.")
	out.append("Gövde 0,2 m'nin altına inerse ya da 72°'den çok eğilirse robot düşmüş sayılır; sınavda düşen robotun denemesi biter.")
	if bool(lim.get("fall_option", false)):
		out.append("Eğitimde düşünce deneme bitsin mi, garajda seçilir (\"Düşünce denemeyi bitir\"). Sınavda her zaman biter.")
	out.append("Yol, gövdenin ileri gittiği metredir; yana kayma sayılmaz.")
	out.append("Bir deneme en fazla %d saniye." % int(d.get("episode_s", 20)))
	var planks: Array = layout.get("planks", [])
	if planks.size() > 0:
		var lo := INF
		var hi := 0.0
		for q in planks:
			lo = minf(lo, float(q[2]) * 100.0)
			hi = maxf(hi, float(q[2]) * 100.0)
		var tall := "%s–%s" % [UI.num(lo, 0), UI.num(hi, 0)] if roundi(lo) != roundi(hi) else UI.num(hi, 0)
		out.append("Sınavda yolun üstünde %d engel tahtası var: %s cm yüksekliğinde, yaklaşık her %s metrede bir." % [planks.size(), tall, UI.num(_spacing(planks), 1)])
	if bool(lim.get("lesson_option", false)):
		out.append("Eğitim derslere bölünmüş: her robot 1. dersten başlar, dersini geçtikçe bir üst derse çıkar, kaldıkça bir alt derse iner. Derslerin zeminini garajda sen seçersin.")
	if bool(layout.get("pushes", false)):
		out.append("Sınavda robot ara sıra itilir.")
	if float(layout.get("payload_kg", 0.0)) > 0.0:
		out.append("Sınavda robotun sırtında %s kg yük var." % UI.num(float(layout["payload_kg"]), 1))
	out.append("Sınava, eğitim boyunca deneme yürüyüşlerinde en iyi sonucu alan beyin girer, keşif gürültüsü olmadan.")
	return out


## Tahtaların ortalama aralığı (m)
static func _spacing(planks: Array) -> float:
	if planks.size() < 2:
		return float(planks[0][0]) if planks.size() == 1 else 0.0
	return (float(planks[planks.size() - 1][0]) - float(planks[0][0])) / float(planks.size() - 1)
