extends Control
## Uzay Üssü'nün brifingi: hikâye, yeni özellik, roketin yandan şeması ve neyi hissedip neyi
## hissetmediği, "roket inmeyi bilmiyor", tahmin sorusu, iniş sahasının üstten haritası (iniş alanı,
## eğitimin başlangıç bölgesi, sınavın başlangıcı, üs binaları), eğitimin ve sınavın gezegeni,
## hedefler, kurallar ve bütçe. Robot Laboratuvarı'nın brifingiyle aynı düzen.

const UI := preload("res://academy/ui.gd")
const UzayCharts := preload("res://academy/uzay_charts.gd")
const UzayView := preload("res://academy/uzay_view.gd")

const PLANET_TEXT := {
	"ay": "yerçekimi 1,62 m/s², hava yok: roket yalnızca motoruyla yavaşlar",
	"mars": "yerçekimi 3,71 m/s² (Ay'ın 2,3 katı), ince hava: roket çok daha hızlı düşer",
	"ikisi": "her denemede Ay ya da Mars",
}

var app


func open(_args: Dictionary) -> void:
	var lab = app.spaceport
	var d: Dictionary = app.level_def(app.level_id)
	var lim: Dictionary = d["limits"]
	var su = JSON.parse_string(lab.setup_json())
	var setup: Dictionary = su if su is Dictionary else {}
	var cost = JSON.parse_string(lab.cost_json(lab.setup_json()))
	if not cost is Dictionary:
		cost = {}
	var sx = JSON.parse_string(lab.site_json(true))
	var exam_site: Dictionary = sx if sx is Dictionary else {}
	var st = JSON.parse_string(lab.site_json(false))
	var train_site: Dictionary = st if st is Dictionary else {}

	var root := UI.vbox(16)
	var m := UI.margin(root, 28, 18, 28, 22)
	add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var top := UI.hbox(14)
	top.add_child(UI.button("←  Akademi", "Ghost", func() -> void: app.go("map")))
	var tt := UI.vbox(0)
	tt.add_child(UI.label("Uzay Üssü · Seviye %d / %d · Brifing" % [int(d["number"]), app.space_levels.size()], 13, UI.MUTED))
	tt.add_child(UI.label(d["title"], 30, UI.TEXT, true))
	top.add_child(tt)
	top.add_child(UI.spacer())
	top.add_child(UI.stars(app.stars_of(app.level_id), 20))
	root.add_child(top)

	var body := UI.hbox(18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	# ---------------------------------------------------------------- sol sütun
	var ls := ScrollContainer.new()
	ls.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ls.size_flags_stretch_ratio = 1.1
	body.add_child(ls)
	var left := UI.vbox(14)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ls.add_child(left)
	left.add_child(UI.para(d["story"], 18, UI.TEXT))
	var nf = d.get("new_feature", null)
	if nf is Dictionary:
		var c: Array = UI.card("", "Callout", 6)
		c[1].add_child(UI.label("Yeni: " + String(nf["title"]), 16, UI.ORANGE_L, true))
		c[1].add_child(UI.para(nf["text"], 14, Color("D9C3AE")))
		left.add_child(c[0])

	var sensors := UI.hbox(12)
	var dc: Array = UI.card("ROKET", "Card2", 6)
	dc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var dg := UzayCharts.RocketDiagram.new()
	dg.velocity = bool(cost.get("velocity_sensor", true))
	dg.gravity = bool(cost.get("gravity_sensor", false))
	dg.control = String(cost.get("control", "bilgisayar"))
	dg.custom_minimum_size = Vector2(280, 170)
	dc[1].add_child(dg)
	sensors.add_child(dc[0])
	var fc: Array = UI.card("ROKET NE HİSSEDER?", "Card2", 6)
	fc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fc[1].add_child(UI.para(senses_text(cost, lim), 14))
	sensors.add_child(fc[0])
	left.add_child(sensors)

	var warn: Array = UI.card("", "Callout", 6)
	warn[1].add_child(UI.label("Roket inmeyi bilmiyor", 16, UI.ORANGE_L, true))
	warn[1].add_child(UI.para("İlk denemelerde beyin gazı ve yanal komutları rastgele verir: roket ya taş gibi düşer ya da havada savrulur. Neyin iyi olduğunu ona yalnızca ödül söyler; hakem yalnızca inip inmediğini, nereye ve ne hızla değdiğini ölçer.", 14, Color("D9C3AE")))
	left.add_child(warn[0])

	var pred = d.get("prediction", null)
	if pred is Dictionary:
		var qc: Array = UI.card("TAHMİN ET: EĞİTİMDE NE OLACAK?", "", 8)
		qc[1].add_child(UI.para(pred["question"], 15, UI.TEXT))
		var answer_label := UI.para("", 14, UI.TEXT2)
		var buttons: Array = []
		var opts: Array = pred["options"]
		for k in opts.size():
			var b := UI.button(opts[k], "Toggle")
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size.y = 38
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			buttons.append(b)
			qc[1].add_child(b)
		qc[1].add_child(answer_label)
		for k in buttons.size():
			(buttons[k] as Button).pressed.connect(_on_predict.bind(k, buttons, pred, answer_label))
		left.add_child(qc[0])

	# ---------------------------------------------------------------- sağ sütun
	var rs := ScrollContainer.new()
	rs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(rs)
	var right := UI.vbox(14)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rs.add_child(right)
	var row1 := UI.hbox(12)
	row1.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var mapc: Array = UI.card("İNİŞ SAHASI", "", 6)
	mapc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mapc[0].size_flags_stretch_ratio = 1.4
	var sm := UzayCharts.SiteMap.new()
	sm.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sm.custom_minimum_size = Vector2(240, 200)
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
	mapc[1].add_child(sm)
	row1.add_child(mapc[0])
	var pc: Array = UI.card("GEZEGEN", "Card2", 8)
	pc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tp := String(cost.get("planets", d.get("planet", "ay")))
	var xp := String(d.get("exam_planet", "ay"))
	for item in [["Eğitim", tp], ["Sınav", xp]]:
		pc[1].add_child(UI.label(String(item[0]), 12, UI.MUTED))
		pc[1].add_child(UI.label(UzayCharts.planet_name(String(item[1])), 20, UI.ORANGE_L if item[1] == "mars" else UI.SKY_L, true))
		pc[1].add_child(UI.para(String(PLANET_TEXT.get(String(item[1]), "")), 12, UI.TEXT2))
	if tp != xp and tp != "ikisi":
		pc[1].add_child(UI.para("Dikkat: sınav eğitimden başka bir gezegende.", 12, UI.CONE))
	row1.add_child(pc[0])
	right.add_child(row1)

	var g: Array = UI.card("HEDEFLER", "Card2", 6)
	var texts: Array = d["goals"]["texts"]
	for k in 3:
		var row := UI.hbox(10)
		var sl := UI.label(UI.stars_text(k + 1, k + 1), 15, UI.STAR)
		sl.custom_minimum_size.x = 52
		row.add_child(sl)
		var t := UI.para(texts[k], 15, UI.TEXT)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(t)
		g[1].add_child(row)
	right.add_child(g[0])

	var row2 := UI.hbox(12)
	var rc: Array = UI.card("KURALLAR", "Card2", 4)
	rc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rc[0].size_flags_stretch_ratio = 1.6
	for r in rules(d, exam_site):
		rc[1].add_child(UI.para("• " + r, 12))
	row2.add_child(rc[0])
	var bc: Array = UI.card("BÜTÇE", "Card2", 4)
	bc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for item in [["Eğitim", "%d tur" % int(lim["rounds"])],
			["Beyin", "en çok %d nöron" % int(lim["max_neurons"])],
			["Paralel roket", "en çok %d" % int(lim.get("max_rockets", 32))],
			["Bir tur", "roket başına 12,8 sn"]]:
		var h := UI.hbox(6)
		var a := UI.label(item[0], 13, UI.MUTED)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(a)
		h.add_child(UI.label(item[1], 14, UI.TEXT, true))
		bc[1].add_child(h)
	row2.add_child(bc[0])
	right.add_child(row2)

	var bottom := UI.hbox(12)
	bottom.add_child(UI.spacer())
	var gb := UI.button("Garaja git  →", "Primary", func() -> void: app.go("garage"))
	gb.custom_minimum_size.x = 220
	bottom.add_child(gb)
	root.add_child(bottom)


func _on_predict(k: int, buttons: Array, pred: Dictionary, answer_label: Label) -> void:
	var right := int(pred["answer"])
	var opts: Array = pred["options"]
	for j in buttons.size():
		var bj: Button = buttons[j]
		bj.disabled = true
		if j == right:
			bj.add_theme_color_override("font_disabled_color", UI.GREEN)
		elif j == k:
			bj.add_theme_color_override("font_disabled_color", UI.RED)
	var head := "Doğru tahmin! " if k == right else "Aslında: %s. " % opts[right]
	answer_label.text = head + String(pred["explain"])


## Roketin hissettikleri (garajdaki kuruluma göre: hız ve yerçekimi sensörü kapalı olabilir)
static func senses_text(cost: Dictionary, lim: Dictionary) -> String:
	var vel := bool(cost.get("velocity_sensor", true))
	var grav := bool(cost.get("gravity_sensor", false))
	var out := "Her zaman: iniş alanına göre nerede olduğunu (yatay konumu ve ayaklarının yerden yüksekliği), gövdesinin duruşunu ve dönüş hızını, kalan yakıtını, kaç ayağının yere değdiğini ve motorunun itkisini."
	if vel:
		out += " Hız sensörüyle (Doppler radar) ne hızla ve ne yöne gittiğini."
	else:
		out += " Hız sensörü yok: ne kadar hızlı düştüğünü bilmiyor."
	if grav:
		out += " Yerçekimi sensörüyle gezegenin çekimini: Ay'da mı Mars'ta mı olduğunu."
	elif bool(lim.get("gravity_option", false)):
		out += " Yerçekimi sensörü kapalı: Ay'da mı Mars'ta mı olduğunu bilmiyor."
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
