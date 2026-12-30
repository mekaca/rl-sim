extends Control
## Üstten pist haritası: pist, yaya geçitleri, engeller ya da yeri değişen engellerin bölgeleri,
## başlangıç ve sürüş yolları. Brifing ve sınav sonucu ekranlarında kullanılır.

const UI := preload("res://academy/ui.gd")

var left := PackedVector2Array()
var right := PackedVector2Array()
var center := PackedVector2Array()
var world: Dictionary = {}
## Yeri değişen engellerin bölgeleri için pist boyunca konum: Callable(s) → [x, y, tx, ty]
var pose_at: Callable
## [{points: PackedVector2Array, color: Color, end: String}]
var trails: Array = []
var show_objects := true
var show_zones := true
var _lo := Vector2.ZERO
var _hi := Vector2.ONE
var _sc := 1.0
var _off := Vector2.ZERO


func set_track(l: PackedVector2Array, r: PackedVector2Array, c: PackedVector2Array, w: Dictionary) -> void:
	left = l
	right = r
	center = c
	world = w
	custom_minimum_size = Vector2(200, 160)
	queue_redraw()


func _fit() -> void:
	_lo = Vector2(INF, INF)
	_hi = Vector2(-INF, -INF)
	for p in left + right:
		_lo = Vector2(minf(_lo.x, p.x), minf(_lo.y, p.y))
		_hi = Vector2(maxf(_hi.x, p.x), maxf(_hi.y, p.y))
	var ext := (_hi - _lo).max(Vector2(1, 1))
	var pad := 14.0
	_sc = minf((size.x - 2 * pad) / ext.x, (size.y - 2 * pad) / ext.y)
	_off = Vector2(size.x - ext.x * _sc, size.y - ext.y * _sc) * 0.5


func to_screen(p: Vector2) -> Vector2:
	return _off + Vector2(p.x - _lo.x, _hi.y - p.y) * _sc


func _draw() -> void:
	if left.size() < 3:
		return
	_fit()
	var n := left.size()
	# Pist yüzeyi
	for i in n:
		var j := (i + 1) % n
		var quad := PackedVector2Array([to_screen(left[i]), to_screen(left[j]), to_screen(right[j]), to_screen(right[i])])
		draw_colored_polygon(quad, Color("27313d"))
	var lp := PackedVector2Array()
	var rp := PackedVector2Array()
	for i in n + 1:
		lp.append(to_screen(left[i % n]))
		rp.append(to_screen(right[i % n]))
	draw_polyline(lp, Color("7F9CC0"), 1.5, true)
	draw_polyline(rp, Color("7F9CC0"), 1.5, true)

	# Yeri değişen engellerin bölgeleri
	if show_zones and pose_at.is_valid():
		for z in world.get("zones", []):
			var col := UI.CONE if z["kind"] == "cone" else (UI.PURPLE if z["kind"] == "parked_car" else UI.RED)
			col.a = 0.28
			var sides := [1.0, -1.0] if bool(z.get("mirror", false)) else [1.0]
			for sgn: float in sides:
				var poly := PackedVector2Array()
				var s0 := float(z["s"][0])
				var s1 := float(z["s"][1])
				var d0 := float(z["d"][0]) * sgn
				var d1 := float(z["d"][1]) * sgn
				var steps := 8
				for k in steps + 1:
					var pose: PackedFloat32Array = pose_at.call(lerpf(s0, s1, k / float(steps)))
					var p := Vector2(pose[0], pose[1])
					var nrm := Vector2(-pose[3], pose[2])
					poly.append(to_screen(p + nrm * d0))
				for k in range(steps, -1, -1):
					var pose: PackedFloat32Array = pose_at.call(lerpf(s0, s1, k / float(steps)))
					var p := Vector2(pose[0], pose[1])
					var nrm := Vector2(-pose[3], pose[2])
					poly.append(to_screen(p + nrm * d1))
				draw_colored_polygon(poly, col)

	# Yaya geçitleri
	var sidewalk := float(world.get("sidewalk_m", 2.0))
	for cw in world.get("crosswalks", []):
		var c := Vector2(float(cw["x"]), float(cw["y"]))
		var a := Vector2(float(cw["ax"]), float(cw["ay"]))
		var t := Vector2(-a.y, a.x)
		var road := float(cw["half_len"]) - sidewalk
		var k := -road + 0.6
		while k < road - 0.3:
			var p := c + a * k
			draw_line(to_screen(p - t * 1.6), to_screen(p + t * 1.6), Color("e5e7eb"), maxf(1.5, 0.55 * _sc))
			k += 1.0
		for sgn in [-1.0, 1.0]:
			draw_circle(to_screen(c + a * sgn * (road + sidewalk * 0.5)), maxf(3.0, 0.9 * _sc), UI.PED)

	# Engeller (örnek dünya)
	if show_objects:
		for o in world.get("obstacles", []):
			var p := to_screen(Vector2(float(o["x"]), float(o["y"])))
			match String(o["kind"]):
				"cone":
					draw_circle(p, maxf(2.5, 0.5 * _sc), UI.CONE)
				"barrel":
					draw_circle(p, maxf(3.0, 0.6 * _sc), Color("fb7185"))
				_:
					var ang := float(o["angle"])
					var hl := float(o["half_len"])
					var hw := float(o["half_wid"])
					var al := Vector2(cos(ang), sin(ang))
					var ac := Vector2(-al.y, al.x)
					var q := Vector2(float(o["x"]), float(o["y"]))
					var poly := PackedVector2Array([
						to_screen(q + al * hl + ac * hw), to_screen(q - al * hl + ac * hw),
						to_screen(q - al * hl - ac * hw), to_screen(q + al * hl - ac * hw)])
					draw_colored_polygon(poly, UI.PURPLE if o["kind"] == "parked_car" else UI.RED)

	# Başlangıç ve yön
	var s0 := to_screen(left[0])
	var s1 := to_screen(right[0])
	draw_line(s0, s1, Color.WHITE, 3.0)
	if center.size() > 3:
		var a0 := to_screen(center[0])
		var a1 := to_screen(center[3])
		var dir := (a1 - a0).normalized()
		var tip := a0 + dir * 16.0
		draw_line(a0, tip, UI.TEXT, 2.0)
		draw_line(tip, tip - dir.rotated(0.5) * 7.0, UI.TEXT, 2.0)
		draw_line(tip, tip - dir.rotated(-0.5) * 7.0, UI.TEXT, 2.0)

	# Sürüş yolları
	for tr in trails:
		var pts: PackedVector2Array = tr["points"]
		if pts.size() < 2:
			continue
		var sp := PackedVector2Array()
		for p in pts:
			sp.append(to_screen(p))
		var col: Color = tr.get("color", UI.ORANGE)
		draw_polyline(sp, col, 2.5, true)
		var last := sp[sp.size() - 1]
		var end: String = tr.get("end", "")
		if end != "" and end != "lap":
			draw_line(last + Vector2(-6, -6), last + Vector2(6, 6), UI.RED, 3.0)
			draw_line(last + Vector2(-6, 6), last + Vector2(6, -6), UI.RED, 3.0)
		elif end == "lap":
			draw_circle(last, 5.0, UI.GREEN)
