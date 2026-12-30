extends RefCounted
## Sınav sonucunun kutlaması: yıldızlar sırayla gelir (her yıldız büyüyerek yerine oturur, çan sesinin
## perdesi yükselir), ardından altın konfeti; üç yıldızda bir de başarı sesi.

const UI := preload("res://academy/ui.gd")
const Ikon := preload("res://academy/ikon.gd")
const Ses := preload("res://academy/ses.gd")

const FIRST_DELAY := 0.45
const STEP := 0.34


## Üç yıldız: kazanılanlar sarı, ötekiler soluk. `animate`: sırayla gelsinler (bot ve ekran görüntüsü
## koşularında, tekrar izlemeden dönünce hemen görünürler).
static func stars_row(stars: int, px: float, animate: bool) -> HBoxContainer:
	var sb := UI.hbox(6)
	sb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in 3:
		var s := Ikon.rect("yildiz", px, UI.STAR if i < stars else UI.STAR_OFF)
		s.pivot_offset = Vector2(px, px) * 0.5
		if animate and i < stars:
			s.scale = Vector2.ZERO
		sb.add_child(s)
	if animate and stars > 0:
		sb.ready.connect(_play.bind(sb, stars), CONNECT_ONE_SHOT)
	return sb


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
	p.direction = Vector2(0.35, -1)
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
	init.set_color(1, UI.ORANGE_L)
	init.add_point(0.5, Color("FFF4D6"))
	p.color_initial_ramp = init
	box.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
