extends RefCounted
## Küçük çizim bileşenleri: nesil grafiği, beynin kararı (çubuklar ve ağ), akademi yol haritası.

const UI := preload("res://academy/ui.gd")


## Nesillere göre pistte ilerleme: en iyi (turuncu) ve ortalama (mavi)
class GenChart extends Control:
	var best := PackedFloat32Array()
	var mean := PackedFloat32Array()
	var budget := 30

	func _ready() -> void:
		custom_minimum_size = Vector2(240, 120)

	func _draw() -> void:
		var font := UI.font()
		var w := size.x
		var h := size.y
		var left := 34.0
		var bottom := h - 16.0
		var top := 6.0
		var ymax := 1.0
		for v in best:
			ymax = maxf(ymax, v)
		ymax = ceilf(ymax * 2.0) / 2.0
		for g: float in [0.0, 0.5, 1.0, 2.0, 3.0]:
			if g > ymax + 0.01:
				continue
			var y := bottom - (bottom - top) * g / ymax
			draw_line(Vector2(left, y), Vector2(w, y), Color("1f2b3a"), 1.0)
			draw_string(font, Vector2(0, y + 4), "%d%%" % int(g * 100), HORIZONTAL_ALIGNMENT_LEFT, left - 4, 10, UI.DIM)
		var n := maxi(budget, best.size())
		var dx := (w - left - 6) / maxf(n - 1, 1)
		for series in [[mean, UI.SKY], [best, UI.ORANGE]]:
			var data: PackedFloat32Array = series[0]
			var pts := PackedVector2Array()
			for i in data.size():
				pts.append(Vector2(left + i * dx, bottom - (bottom - top) * clampf(data[i], 0.0, ymax) / ymax))
			if pts.size() >= 2:
				draw_polyline(pts, series[1], 2.0, true)
			for p in pts:
				draw_circle(p, 2.2, series[1])
		draw_string(font, Vector2(left, h - 2), "1. nesil", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UI.DIM)
		draw_string(font, Vector2(w - 60, h - 2), "%d. nesil" % n, HORIZONTAL_ALIGNMENT_RIGHT, 60, 10, UI.DIM)


## Beynin kararı: direksiyon ve gaz/fren çubukları, altında küçük ağ (canlı aktivasyonlar)
class BrainView extends Control:
	var action := PackedFloat32Array([0.0, 0.0])
	var layers := PackedInt32Array()
	var acts := PackedFloat32Array()
	## Vurgulanan girdi (en etkili), yoksa −1
	var focus := -1
	## Karar çubukları (garajda yalnızca ağın yapısı gösterilir)
	var show_bars := true

	func _ready() -> void:
		custom_minimum_size = Vector2(240, 150)

	func _bar(y: float, title: String, v: float, lo_text: String, hi_text: String) -> void:
		var font := UI.font()
		var w := size.x
		draw_string(font, Vector2(0, y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UI.MUTED)
		var r := Rect2(0, y + 6, w, 10)
		draw_rect(r, Color("1c2734"))
		var mid := w * 0.5
		var x1 := mid + clampf(v, -1.0, 1.0) * mid
		var col := UI.ORANGE if v >= 0.0 else UI.SKY
		draw_rect(Rect2(minf(mid, x1), y + 6, absf(x1 - mid), 10), col)
		draw_line(Vector2(mid, y + 3), Vector2(mid, y + 19), UI.TEXT2, 1.0)
		draw_string(font, Vector2(0, y + 32), lo_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UI.DIM)
		draw_string(font, Vector2(w - 80, y + 32), hi_text, HORIZONTAL_ALIGNMENT_RIGHT, 80, 10, UI.DIM)

	func _draw() -> void:
		var top := 4.0
		if show_bars:
			var steer := action[0] if action.size() > 0 else 0.0
			var thr := action[1] if action.size() > 1 else 0.0
			# Direksiyonda + sola demek; ekranda sol solda dursun diye işareti çeviriyoruz
			_bar(12, "Direksiyon", -steer, "sola", "sağa")
			_bar(60, "Gaz / fren", thr, "fren", "gaz")
			top = 100.0
		if layers.size() < 2 or acts.size() == 0:
			return
		var h := size.y - top - 4
		if h < 30:
			return
		var starts := []
		var acc := 0
		for l in layers.size():
			starts.append(acc)
			acc += layers[l]
		var w := size.x
		var nl := layers.size()
		var pos := []
		for l in nl:
			var shown := mini(layers[l], 24)
			var col := []
			for i in shown:
				var x := 10.0 + (w - 20.0) * l / float(nl - 1)
				var y := top + h * (i + 0.5) / float(shown)
				col.append(Vector2(x, y))
			pos.append(col)
		# Bağlantılar (yalnızca soluk bir iz)
		var link := Color(0.3, 0.4, 0.55, 0.06 if show_bars else 0.14)
		for l in nl - 1:
			for a in pos[l]:
				for b in pos[l + 1]:
					draw_line(a, b, link, 1.0)
		for l in nl:
			var shown: int = pos[l].size()
			for i in shown:
				var idx := int(i * layers[l] / float(shown))
				var a := acts[starts[l] + idx]
				var c := UI.ORANGE if a > 0.0 else UI.SKY
				c.a = clampf(absf(a), 0.12, 1.0)
				if not show_bars:
					c = UI.SKY_L if l == 0 else (UI.ORANGE_L if l == nl - 1 else UI.TEXT2)
				var p: Vector2 = pos[l][i]
				var rad := 3.4 if l > 0 else 2.6
				draw_circle(p, rad + 0.8, Color("0b1118"))
				draw_circle(p, rad, c)
				if l == 0 and idx == focus:
					draw_arc(p, rad + 3.5, 0, TAU, 16, UI.STAR, 1.5)


## Akademi haritası: kıvrılan yol üstünde 8 seviye; tıklanınca `picked` sinyali
class RoadMap extends Control:
	signal picked(index: int)
	## [{number, title, stars, locked, next}]
	var nodes: Array = []
	var selected := 0

	func _ready() -> void:
		custom_minimum_size = Vector2(400, 300)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _node_pos(i: int) -> Vector2:
		var n := maxi(nodes.size(), 1)
		var cols := 4
		var row := i / cols
		var k := i % cols
		if row % 2 == 1:
			k = cols - 1 - k
		var x := size.x * (0.1 + 0.66 * k / float(cols - 1))
		var rows := ceili(n / float(cols))
		var y := size.y * (0.24 + 0.48 * row / float(maxi(rows - 1, 1)))
		return Vector2(x, y)

	func _draw() -> void:
		var font := UI.font()
		var bold := UI.bold()
		var n := nodes.size()
		if n == 0:
			return
		# Yol
		var pts := PackedVector2Array()
		for i in n:
			pts.append(_node_pos(i))
		var curve := PackedVector2Array()
		for i in n - 1:
			var a := pts[i]
			var b := pts[i + 1]
			if absf(a.y - b.y) < 1.0:
				curve.append(a)
			else:
				var r := (b.y - a.y) * 0.5
				var side := 1.0 if a.x > size.x * 0.5 else -1.0
				for k in 13:
					var t := k / 12.0
					var ang := -PI * 0.5 + PI * t
					curve.append(Vector2(a.x + side * r * cos(ang) * 0.9, (a.y + b.y) * 0.5 + r * sin(ang)))
		curve.append(pts[n - 1])
		draw_polyline(curve, Color("1f2b3a"), 30.0, true)
		draw_polyline(curve, Color("2e3d50"), 2.0, true)
		for i in n:
			var p := pts[i]
			var nd: Dictionary = nodes[i]
			var locked: bool = nd.get("locked", false)
			var stars: int = nd.get("stars", 0)
			var is_next: bool = nd.get("next", false)
			if i == selected:
				draw_circle(p, 40, Color(0.22, 0.74, 0.97, 0.18))
				draw_arc(p, 38, 0, TAU, 48, UI.SKY, 2.0)
			var fill := Color("121b25")
			var ring := Color("2e3d50")
			var txt := UI.DIM
			if stars > 0:
				fill = UI.ORANGE
				ring = UI.ORANGE_L
				txt = UI.ORANGE_DARK
			elif is_next:
				fill = Color("1c2734")
				ring = UI.ORANGE
				txt = UI.ORANGE_XL
			draw_circle(p, 30, ring)
			draw_circle(p, 27, fill)
			if locked:
				var lc := Color("6b7c90")
				draw_rect(Rect2(p + Vector2(-9, -3), Vector2(18, 13)), lc)
				draw_arc(p + Vector2(0, -4), 6, PI, TAU, 12, lc, 2.5)
			else:
				var s := str(int(nd["number"]))
				draw_string(bold, p + Vector2(-20, 8), s, HORIZONTAL_ALIGNMENT_CENTER, 40, 22, txt)
			var title: String = nd["title"]
			draw_string(bold, p + Vector2(-80, 52), title, HORIZONTAL_ALIGNMENT_CENTER, 160, 15, UI.TEXT if not locked else UI.DIM)
			var sx := p.x - 24
			for k in 3:
				draw_string(font, Vector2(sx + k * 16, p.y + 72), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UI.STAR if k < stars else Color("2e3d50"))
			if is_next and stars == 0:
				draw_string(font, p + Vector2(-60, -40), "Sıradaki", HORIZONTAL_ALIGNMENT_CENTER, 120, 12, UI.ORANGE_L)

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			for i in nodes.size():
				if _node_pos(i).distance_to(ev.position) < 36:
					picked.emit(i)
					accept_event()
					return
