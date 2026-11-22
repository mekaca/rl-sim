extends Control
## Akademi haritasının altındaki seviye şeridi: her seviye bir kart (numara, ad, ortam simgesi,
## yıldızlar, kilit). Seçili kart vurgu renginde çerçeveyle yükselir, fare üstündeki hafifçe kalkar;
## sıradaki seviyenin üstünde "SIRADAKİ" rozeti nabız gibi atar. Kartları birleştiren çizgi geçilen
## seviyelerde vurgu rengindedir (ilerleme yolu).

signal picked(index: int)

const UI := preload("res://academy/ui.gd")
const Ikon := preload("res://academy/ikon.gd")
const Ses := preload("res://academy/ses.gd")

const GAP := 14.0
const LIFT := 9.0
const TOP := 16.0
const MAX_W := 250.0

## {number, title, stars, locked, next, icon}
var nodes: Array = []
var selected := -1
var _hover := -1
var _lift := PackedFloat32Array()
var _t := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	if custom_minimum_size.y < 1.0:
		custom_minimum_size.y = 128


func set_nodes(list: Array) -> void:
	nodes = list
	_lift.resize(nodes.size())
	queue_redraw()


func _rects() -> Array:
	var out: Array = []
	var n := nodes.size()
	if n == 0:
		return out
	var w := minf((size.x - GAP * (n - 1)) / n, MAX_W)
	var h := size.y - TOP
	for i in n:
		out.append(Rect2(i * (w + GAP), TOP, w, h))
	return out


## Kartın ortası (yerel koordinat; oyuncu botu buraya tıklar)
func _node_pos(i: int) -> Vector2:
	var rs := _rects()
	if i < 0 or i >= rs.size():
		return Vector2.ZERO
	var rr: Rect2 = rs[i]
	return rr.get_center()


func _hit(p: Vector2) -> int:
	var rs := _rects()
	for i in rs.size():
		var rr: Rect2 = rs[i]
		if rr.grow(4).has_point(p):
			return i
	return -1


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		var i := _hit(ev.position)
		if i != _hover:
			_hover = i
			if i >= 0:
				Ses.play("uzerinde")
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if i >= 0 else CURSOR_ARROW
			queue_redraw()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var i := _hit(ev.position)
		if i >= 0:
			Ses.play("secim")
			picked.emit(i)
			accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _hover != -1:
		_hover = -1
		queue_redraw()
	elif what == NOTIFICATION_RESIZED:
		queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	var k := 1.0 - exp(-delta * 12.0)
	for i in _lift.size():
		var want := 1.0 if i == selected else (0.55 if i == _hover else 0.0)
		_lift[i] = lerpf(_lift[i], want, k)
	queue_redraw()


func _draw() -> void:
	var rs := _rects()
	if rs.is_empty():
		return
	# İlerleme yolu: kartların ortasından geçen çizgi
	for i in rs.size() - 1:
		var a: Rect2 = rs[i]
		var b: Rect2 = rs[i + 1]
		var y := a.position.y + a.size.y * 0.5
		var done := int(nodes[i]["stars"]) > 0
		draw_line(Vector2(a.end.x, y), Vector2(b.position.x, y), UI.accent if done else Color(1, 1, 1, 0.14), 3.0, true)
	for i in rs.size():
		_draw_card(i, rs[i])


func _draw_card(i: int, base: Rect2) -> void:
	var nd: Dictionary = nodes[i]
	var locked := bool(nd.get("locked", false))
	var sel := i == selected
	var hov := i == _hover
	var lift: float = _lift[i] if i < _lift.size() else 0.0
	var r := base
	r.position.y -= lift * LIFT
	# Seçili: vurgu renginde parıltı
	if sel:
		var glow := StyleBoxFlat.new()
		glow.bg_color = Color(UI.accent.r, UI.accent.g, UI.accent.b, 0.0)
		glow.set_corner_radius_all(14)
		glow.shadow_color = Color(UI.accent.r, UI.accent.g, UI.accent.b, 0.32)
		glow.shadow_size = 18
		draw_style_box(glow, r)
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(13)
	sb.anti_aliasing = true
	var bg_a := 0.9 if sel else (0.86 if hov else 0.78)
	sb.bg_color = Color(0.055, 0.075, 0.105, bg_a) if not sel else Color(0.07, 0.09, 0.12, 0.94)
	if sel:
		sb.border_color = UI.accent
		sb.set_border_width_all(2)
	else:
		sb.border_color = Color(1, 1, 1, 0.1 if hov else 0.06)
		sb.set_border_width_all(1)
	draw_style_box(sb, r)
	# Seçili kartın üst kenarında vurgu şeridi
	if sel:
		draw_rect(Rect2(r.position.x + 14, r.position.y + 2, r.size.x - 28, 3), UI.accent)

	var pad := 14.0
	var dim := Color(1, 1, 1, 0.35)
	# Numara (büyük, dar)
	var num_col := UI.accent_l if sel else (UI.TEXT if not locked else UI.DIM)
	draw_string(UI.display(), r.position + Vector2(pad, 40), "%02d" % int(nd.get("number", i + 1)), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, num_col)
	# Ortam simgesi ya da kilit (sağ üst)
	var ic := Rect2(r.end.x - pad - 20, r.position.y + 15, 20, 20)
	if locked:
		Ikon.draw(self, "kilit", ic, UI.DIM)
	else:
		Ikon.draw(self, String(nd.get("icon", "gunes")), ic, Color(UI.TEXT2.r, UI.TEXT2.g, UI.TEXT2.b, 0.85))
	# Ad (sığmazsa küçülür)
	var title := UI.upper(String(nd.get("title", "")))
	var tf := UI.cond()
	var fs := 18
	var maxw := r.size.x - pad * 2
	while fs > 12 and tf.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > maxw:
		fs -= 1
	draw_string(tf, r.position + Vector2(pad, 68), title, HORIZONTAL_ALIGNMENT_LEFT, maxw, fs, UI.TEXT if not locked else dim)
	# Yıldızlar
	var stars := int(nd.get("stars", 0))
	var sy := r.end.y - 30
	if sy > r.position.y + 74:
		for s in 3:
			Ikon.draw(self, "yildiz", Rect2(r.position.x + pad + s * 19, sy, 16, 16), UI.STAR if s < stars else (UI.STAR_OFF if not locked else Color(UI.STAR_OFF.r, UI.STAR_OFF.g, UI.STAR_OFF.b, 0.5)))
	# Sıradaki: üst kenarda nabız gibi atan rozet
	if bool(nd.get("next", false)) and not locked:
		var txt := "SIRADAKİ"
		var bf := UI.cond()
		var tw := bf.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var pr := Rect2(r.position.x + pad, r.position.y - 11, tw + 16, 20)
		var pulse := 0.75 + 0.25 * sin(_t * 4.0)
		var pb := StyleBoxFlat.new()
		pb.bg_color = Color(UI.accent.r, UI.accent.g, UI.accent.b, pulse)
		pb.set_corner_radius_all(5)
		pb.skew = Vector2(0.18, 0)
		draw_style_box(pb, pr)
		draw_string(bf, pr.position + Vector2(8, 15), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UI.accent_ink)
