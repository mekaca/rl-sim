extends Control
## Uzay Üssü'nün brifingi: hikâye, yeni özellik, roketin yandan şeması ve neyi hissedip neyi
## hissetmediği, "roket inmeyi bilmiyor", tahmin sorusu, iniş sahasının üstten haritası (iniş alanı,
## eğitimin başlangıç bölgesi, sınavın başlangıcı, üs binaları), eğitimin ve sınavın gezegeni,
## hedefler, kurallar ve bütçe. Robot Laboratuvarı'nın brifingiyle aynı düzen.
## Önce keşif (kesif.gd): tahmin kaydedilir, cevabı ve açıklaması ilk sınavdan sonra gelir; seviyenin
## kavramı seviye geçilince açılır (o zamana dek "Kavram: seviyeyi geçince açılır").

const UI := preload("res://academy/ui.gd")
const Kesif := preload("res://academy/kesif.gd")
const UzayCharts := preload("res://academy/uzay_charts.gd")
const UzayView := preload("res://academy/uzay_view.gd")
const Brifing := preload("res://academy/brifing.gd")

const PLANET_TEXT := {
	"ay": "yerçekimi 1,62 m/s², hava yok: roket yalnızca motoruyla yavaşlar",
	"mars": "yerçekimi 3,71 m/s² (Ay'ın 2,3 katı), ince hava: roket çok daha hızlı düşer",
	"ikisi": "her denemede Ay ya da Mars",
}
const PLANET_CHIP := {"ay": "AY · g 1,62 m/s² · HAVA YOK", "mars": "MARS · g 3,71 m/s² · İNCE HAVA"}

var app


func open(_args: Dictionary) -> void:
	var lab = app.spaceport
	var d: Dictionary = app.level_def(app.level_id)
	var lim: Dictionary = d["limits"]
	var cost = JSON.parse_string(lab.cost_json(lab.setup_json()))
	if not cost is Dictionary:
		cost = {}
	var sx = JSON.parse_string(lab.site_json(true))
	var exam_site: Dictionary = sx if sx is Dictionary else {}
	var st = JSON.parse_string(lab.site_json(false))
	var train_site: Dictionary = st if st is Dictionary else {}

	# İniş sahasının üstten çizimi
	var sm := UzayCharts.SiteMap.new()
	sm.custom_minimum_size = Vector2(240, 240)
	sm.pad_radius = float(exam_site.get("pad_radius", 10.0))
	sm.start_offset = float(train_site.get("start_offset", d.get("start", {}).get("offset", 40.0)))
	var es = exam_site.get("start", null)
	if es is Array and es.size() >= 3:
		sm.exam_start = Vector3(float(es[0]), float(es[1]), float(es[2]))
	var ev = d.get("exam_start", {}).get("vel", null)
	if ev is Array and ev.size() >= 2:
		sm.exam_vel = Vector2(float(ev[0]), -float(ev[1]))
	var props: Array = []
	for p in UzayView.site_props(String(exam_site.get("planet", "ay")), sm.pad_radius):
		props.append([p[0], p[1]])
	sm.props = props

	# Gezegen rozetleri
	var tp := String(cost.get("planets", d.get("planet", "ay")))
	var xp := String(d.get("exam_planet", "ay"))
	var chips: Array = []
	chips.append(UI.chip("EĞİTİM: " + UI.upper(UzayCharts.planet_name(tp)), UI.ORANGE_L if tp == "mars" else UI.TEXT, UI.PANEL2))
	chips.append(UI.chip("SINAV: " + UI.upper(UzayCharts.planet_name(xp)), UI.ORANGE_L if xp == "mars" else UI.TEXT, UI.PANEL2))
	for pl in ["ay", "mars"]:
		if tp == pl or xp == pl or tp == "ikisi":
			chips.append(UI.chip(String(PLANET_CHIP[pl]), UI.MUTED, UI.PANEL2))
	if tp != xp and tp != "ikisi":
		chips.append(UI.chip("Dikkat: sınav eğitimden başka bir gezegende", UI.CONE, Color("3A2413")))

	# Roketin yandan şeması (sensörler bölümünde)
	var dg := UzayCharts.RocketDiagram.new()
	dg.velocity = bool(cost.get("velocity_sensor", true))
	dg.gravity = bool(cost.get("gravity_sensor", false))
	dg.control = String(cost.get("control", "bilgisayar"))
	dg.custom_minimum_size = Vector2(280, 170)

	Brifing.build(self, app, {
		"visual": sm,
		"visual_title": "İniş sahası · üstten",
		"visual_extra": chips,
		"senses": [["Roket", dg], ["Roket ne hisseder?", senses_text(cost, lim)],
			["Neyi bilmiyor?", "İlk denemelerde beyin gazı ve yanal komutları rastgele verir. Neyin iyi olduğunu ona yalnızca ödül söyler; hakem yalnızca inip inmediğini, nereye ve ne hızla değdiğini ölçer."]],
		"rules": rules(d, exam_site),
		"budget": ["%d TUR" % int(lim["rounds"]), "%d PARALEL ROKET" % int(lim.get("max_rockets", 32)),
			"BEYİN ≤ %d NÖRON" % int(lim["max_neurons"]), "TUR = ROKET BAŞINA 12,8 SN"],
	})


## Roketin hissettikleri (garajdaki kuruluma göre: hız ve yerçekimi sensörü kapalı olabilir)
static func senses_text(cost: Dictionary, lim: Dictionary) -> String:
	var vel := bool(cost.get("velocity_sensor", true))
	var grav := bool(cost.get("gravity_sensor", false))
	var out := "Her zaman: iniş alanına göre nerede olduğunu (yatay konumu ve ayaklarının yerden yüksekliği), gövdesinin duruşunu ve dönüş hızını, kalan yakıtını, kaç ayağının yere değdiğini ve motorunun itkisini."
	if vel:
		out += " Hız sensörüyle (Doppler radar) ne hızla ve ne yöne gittiğini."
	else:
		out += " Hız sensörü (Doppler radar) kapalı."
	if grav:
		out += " Yerçekimi sensörüyle gezegenin çekimini: Ay'da mı Mars'ta mı olduğunu."
	elif bool(lim.get("gravity_option", false)):
		out += " Yerçekimi sensörü kapalı."
	out += " İniş alanını görmez: kamerası yok, yalnızca konumunu bilir."
	return out


## Kuralların metinleri (sonuç ekranı da kullanır). `exam_site`: `NnsimSpaceport.site_json(true)`.
static func rules(d: Dictionary, exam_site: Dictionary) -> Array:
	var out: Array = []
	var s: Dictionary = d.get("start", {})
	var alt: Array = s.get("alt", [90, 130])
	var vz: Array = s.get("vz", [-10, -5])
	out.append("Eğitimde roket iniş alanının üstünde bir yerde, alçalırken başlar: %d–%d m yükseklikte, alandan en çok %d m uzakta, %d–%d m/s hızla düşerken." % [int(alt[0]), int(alt[1]), int(s.get("offset", 40)), int(absf(float(vz[1]))), int(absf(float(vz[0])))])
	var es: Dictionary = d.get("exam_start", {})
	var ep: Array = es.get("pos", [0, 0, 100])
	out.append("Sınavda hep aynı yerden başlar: %d m yükseklikte, iniş alanının merkezinden %d m uzakta." % [int(float(ep[2])), int(round(Vector2(float(ep[0]), float(ep[1])).length()))])
	out.append("İniş: en az üç ayağı yerde, dik ve kıpırtısız 1 saniye durmak. İniş alanının yarıçapı %d m." % int(float(exam_site.get("pad_radius", 10.0))))
	out.append("Ayak yere 3,5 m/s'den hızlı değerse kırılır; gövdenin altı yere değerse ya da roket yerde devrilirse kaza.")
	out.append("İniş alanından 150 m uzaklaşan ya da başladığı yerin 100 m üstüne çıkan roket kaybolur.")
	out.append("Bir deneme en fazla %d saniye; yakıt (%d kg) bitince motor durur." % [int(float(d.get("episode_s", 60))), int(round(float(exam_site.get("fuel_kg", 600.0))))])
	out.append("Sınava, eğitim boyunca deneme inişlerinde ödülünden en çok puanı toplayan beyin girer, keşif gürültüsü olmadan.")
	return out
