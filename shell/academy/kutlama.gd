extends RefCounted
## Sonuç ekranlarının ortak parçaları (Sürüş ve Uçuş): başlık ve yıldızların sırayla gelişi (her yıldız
## büyüyerek yerine oturur, çan sesi perdesi yükselir; en az bir yıldızda altın konfeti), hedef
## satırları (yıldız simgesi, metin, tamam ya da olmadı) ve simgeli gösterge şeridi.

const UI := preload("res://academy/ui.gd")
const Ikon := preload("res://academy/ikon.gd")
const Ses := preload("res://academy/ses.gd")

const FIRST_DELAY := 0.45
const STEP := 0.34


## Başlık: üstte seviye satırı, altında büyük başlık; sağda yıldızlar. `animate`: yıldızlar sırayla
## gelsin (bot ve ekran görüntüsü koşularında hemen görünür).
static func header(level_line: String, headline: String, stars: int, animate: bool) -> HBoxContainer:
	var top := UI.hbox(16)
	var tv := UI.vbox(0)
	var ll := Label.new()
	ll.text = UI.upper(level_line)
	ll.add_theme_font_override("font", UI.caps())
	ll.add_theme_font_size_override("font_size", 15)
	ll.add_theme_color_override("font_color", UI.accent_l)
	tv.add_child(ll)
	tv.add_child(UI.title(headline, 52, UI.TEXT, true))
	top.add_child(tv)
	top.add_child(UI.spacer())
	var sb := UI.hbox(8)
	sb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in 3:
		var s := Ikon.rect("yildiz", 58, UI.STAR if i < stars else UI.STAR_OFF)
		s.pivot_offset = Vector2(29, 29)
		if animate and i < stars:
			s.scale = Vector2.ZERO
		sb.add_child(s)
	top.add_child(sb)
	if animate and stars > 0:
		sb.ready.connect(_play.bind(sb, stars), CONNECT_ONE_SHOT)
	return top


static func _play(box: HBoxContainer, stars: int) -> void:
	for i in mini(stars, box.get_child_count()):
		var s: Control = box.get_child(i)
		var tw := s.create_tween()
		tw.tween_interval(FIRST_DELAY + i * STEP)
		tw.tween_callback(_sound.bind("yildiz", 1.0 + i * 0.125))
		tw.tween_property(s, "scale", Vector2(1.3, 1.3), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	var end := box.create_tween()
	end.tween_interval(FIRST_DELAY + (stars - 1) * STEP + 0.2)
	end.tween_callback(_confetti.bind(box, stars))
	if stars >= 3:
		end.tween_interval(0.15)
		end.tween_callback(_sound.bind("basari", 1.0))


static func _sound(name: String, pitch: float) -> void:
	Ses.play(name, pitch)


## Altın konfeti (yıldızların arkasından fışkırır)
static func _confetti(box: Control, stars: int) -> void:
	var p := CPUParticles2D.new()
	p.amount = 28 + stars * 14
	p.lifetime = 1.6
	p.one_shot = true
	p.explosiveness = 0.92
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.initial_velocity_min = 240.0
	p.initial_velocity_max = 460.0
	p.gravity = Vector2(0, 700)
	p.damping_min = 20.0
	p.damping_max = 60.0
	p.angular_velocity_min = -420.0
	p.angular_velocity_max = 420.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_min = 4.0
	p.scale_amount_max = 8.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(box.size.x * 0.45, 6.0)
	p.position = box.size * 0.5
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	ramp.add_point(0.7, Color(1, 1, 1, 0.9))
	p.color_ramp = ramp
	var init := Gradient.new()
	init.set_color(0, UI.STAR)
	init.set_color(1, UI.accent_l)
	init.add_point(0.5, Color("FFF4D6"))
	p.color_initial_ramp = init
	box.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Hedef satırları: [kart, içerik] olarak bölüm başlıklı kart
static func goals_card(texts: Array, flags: Array) -> PanelContainer:
	var g: Array = UI.card("Hedefler", "", 10)
	for k in 3:
		var row := UI.hbox(10)
		var st := UI.hbox(1)
		st.custom_minimum_size.x = 58
		for s in k + 1:
			st.add_child(UI.icon("yildiz", 16, UI.STAR))
		row.add_child(st)
		var ok: bool = k < flags.size() and bool(flags[k])
		var t := UI.para(String(texts[k]) if k < texts.size() else "", 15, UI.TEXT if ok else UI.TEXT2)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(t)
		row.add_child(UI.badge("onay" if ok else "carpi", "tamam" if ok else "olmadı", UI.GREEN if ok else UI.RED,
			Color(0.24, 0.84, 0.55, 0.12) if ok else Color(1, 0.39, 0.39, 0.1)))
		g[1].add_child(row)
	return g[0]


## Gösterge şeridi: [[simge, değer, açıklama], …]
static func stat_strip(items: Array) -> PanelContainer:
	var c: Array = UI.card("", "Card2", 0)
	var h := UI.hbox(22)
	for it in items:
		var s := UI.stat(String(it[0]), String(it[1]), String(it[2]))
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(s)
	c[1].add_child(h)
	return c[0]


## Öğrenilen kavram kutusu
static func concept_card(stars: int, concept: String, text: String) -> PanelContainer:
	var lc: Array = UI.card("", "Callout", 6)
	var head := "Öğrendiğin kavram" if stars >= 1 else "Bu seviyenin kavramı"
	var hl := Label.new()
	hl.text = UI.upper(head)
	hl.add_theme_font_override("font", UI.caps())
	hl.add_theme_font_size_override("font_size", 14)
	hl.add_theme_color_override("font_color", UI.accent_l)
	lc[1].add_child(hl)
	var cl := UI.para(concept, 20, UI.TEXT)
	cl.add_theme_font_override("font", UI.cond())
	lc[1].add_child(cl)
	lc[1].add_child(UI.para(text, 14, UI.TEXT2))
	return lc[0]
