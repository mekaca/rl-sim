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
		var left := 46.0 + UI.grow * 1.5
		var bottom := h - 20.0
		var top := 8.0
		var ymax := 1.0
		for v in best:
			ymax = maxf(ymax, v)
		ymax = ceilf(ymax * 2.0) / 2.0
		for g: float in [0.0, 0.5, 1.0, 2.0, 3.0]:
			if g > ymax + 0.01:
				continue
			var y := bottom - (bottom - top) * g / ymax
			draw_line(Vector2(left, y), Vector2(w, y), Color("1D3457"), 1.0)
			draw_string(font, Vector2(0, y + 5), "%%%d" % int(g * 100), HORIZONTAL_ALIGNMENT_RIGHT, left - 8, UI.dz(14), UI.MUTED)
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
		draw_string(font, Vector2(left, h - 3), "1. nesil", HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(14), UI.MUTED)
		draw_string(font, Vector2(w - 90, h - 3), "%d. nesil" % n, HORIZONTAL_ALIGNMENT_RIGHT, 90, UI.dz(14), UI.MUTED)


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
		draw_string(font, Vector2(0, y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(12), UI.MUTED)
		var r := Rect2(0, y + 6, w, 10)
		draw_rect(r, Color("0E2140"))
		var mid := w * 0.5
		var x1 := mid + clampf(v, -1.0, 1.0) * mid
		var col := UI.ORANGE if v >= 0.0 else UI.SKY
		draw_rect(Rect2(minf(mid, x1), y + 6, absf(x1 - mid), 10), col)
		draw_line(Vector2(mid, y + 3), Vector2(mid, y + 19), UI.TEXT2, 1.0)
		draw_string(font, Vector2(0, y + 32), lo_text, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(12), UI.DIM)
		draw_string(font, Vector2(w - 80, y + 32), hi_text, HORIZONTAL_ALIGNMENT_RIGHT, 80, UI.dz(12), UI.DIM)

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
				draw_circle(p, rad + 0.8, Color("0A1730"))
				draw_circle(p, rad, c)
				if l == 0 and idx == focus:
					draw_arc(p, rad + 3.5, 0, TAU, 16, UI.STAR, 1.5)


## Akademi haritası (Atölye): mavi kâğıt üstünde numaralı rota. Geçilen seviyelerden çıkan yol düz
## camgöbeği, öteki yollar kesik çizgi; satır sonlarında yol dışarıdan dolaşır (adların üstünden geçmez).
## Sıradaki seviyenin üstünde "SIRADAKİ", isteğe bağlı seviyenin üstünde "İSTEĞE BAĞLI" yazar; `tag`
## verilmişse yıldızların altında durur ("SINAV MARS'TA"). Tıklanınca `picked` sinyali.
class RoadMap extends Control:
	signal picked(index: int)
	## [{number, title, stars, locked, next, optional, tag}]
	var nodes: Array = []
	var selected := 0
	## Akademinin vurgu rengi (isteğe bağlı seviye)
	var accent := Color("C4B5FD")
	const R := 32.0
	const COLS := 4
	const LOCKED := Color("4A6A93")

	func _ready() -> void:
		custom_minimum_size = Vector2(400, 300)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _rows() -> int:
		return ceili(maxi(nodes.size(), 1) / float(COLS))

	func _node_pos(i: int) -> Vector2:
		var row := i / COLS
		var k := i % COLS
		if row % 2 == 1:
			k = COLS - 1 - k
		var left := 120.0
		var right := maxf(size.x - 160.0, left + 10.0)
		var x := left + (right - left) * k / float(COLS - 1)
		var rows := _rows()
		var top := 120.0
		var bottom := maxf(size.y - 112.0, top)
		var y := top if rows <= 1 else top + (bottom - top) * row / float(rows - 1)
		return Vector2(x, y)

	func _seg(a: Vector2, b: Vector2, solid: bool) -> void:
		if solid:
			draw_line(a, b, UI.LINE, 2.5, true)
		else:
			draw_dashed_line(a, b, LOCKED, 2.0, 6.0, true, true)

	func _draw() -> void:
		var n := nodes.size()
		if n == 0:
			return
		# Yollar
		for i in n - 1:
			var a := _node_pos(i)
			var b := _node_pos(i + 1)
			var solid: bool = int(nodes[i].get("stars", 0)) > 0
			if absf(a.y - b.y) < 1.0:
				var dir := signf(b.x - a.x)
				_seg(a + Vector2(dir * R, 0), b - Vector2(dir * R, 0), solid)
			else:
				var side := 1.0 if a.x > size.x * 0.5 else -1.0
				var p1 := a + Vector2(side * R, 0)
				var p2 := Vector2(a.x + side * 80.0, a.y)
				var p3 := Vector2(a.x + side * 80.0, b.y)
				var p4 := b + Vector2(side * R, 0)
				_seg(p1, p2, solid)
				_seg(p2, p3, solid)
				_seg(p3, p4, solid)
		# Seviyeler
		for i in n:
			var p := _node_pos(i)
			var nd: Dictionary = nodes[i]
			var locked: bool = nd.get("locked", false)
			var stars: int = nd.get("stars", 0)
			var is_next: bool = nd.get("next", false)
			var optional: bool = nd.get("optional", false)
			if i == selected:
				draw_arc(p, R + 8.0, 0, TAU, 64, UI.SKY_L, 2.0, true)
			var num_col := UI.TEXT
			if stars > 0:
				draw_circle(p, R, UI.RAISED)
				draw_arc(p, R - 1.0, 0, TAU, 64, UI.LINE, 2.0, true)
				num_col = Color.WHITE
			elif is_next:
				draw_circle(p, R + 6.0, Color(0.98, 0.57, 0.24, 0.18))
				draw_circle(p, R, UI.PANEL2)
				draw_arc(p, R - 1.5, 0, TAU, 64, UI.ORANGE, 3.0, true)
				num_col = Color.WHITE
			elif locked:
				var ring := accent if optional else LOCKED
				for k in 24:
					var a0 := k * TAU / 24.0
					draw_arc(p, R - 1.0, a0, a0 + TAU / 24.0 * 0.55, 6, ring, 1.5, true)
				num_col = accent if optional else UI.MUTED
			else:
				draw_circle(p, R, UI.PANEL2)
				draw_arc(p, R - 1.0, 0, TAU, 64, accent if optional else UI.BORDER2, 2.0, true)
			draw_string(UI.cond(), p + Vector2(-R, 7), "%02d" % int(nd["number"]), HORIZONTAL_ALIGNMENT_CENTER, R * 2.0, UI.dz(20), num_col)
			draw_string(UI.semi(), Vector2(p.x - 100.0, p.y + R + 28.0), String(nd["title"]), HORIZONTAL_ALIGNMENT_CENTER, 200, UI.dz(16), UI.MUTED if locked else Color.WHITE)
			if not locked:
				for k in 3:
					draw_string(UI.font(), Vector2(p.x - 25.0 + k * 17.0, p.y + R + 52.0), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(16), UI.STAR if k < stars else UI.STAR_OFF)
			var above := ""
			var above_col := UI.ORANGE_L
			if optional:
				above = "İSTEĞE BAĞLI"
				above_col = accent
			elif is_next and stars == 0:
				above = "SIRADAKİ"
			if above != "":
				draw_string(UI.caps(), Vector2(p.x - 100.0, p.y - R - 14.0), above, HORIZONTAL_ALIGNMENT_CENTER, 200, UI.dz(14), above_col)
			var tag := String(nd.get("tag", ""))
			if tag != "":
				draw_string(UI.caps(), Vector2(p.x - 100.0, p.y + R + (74.0 if not locked else 52.0)), tag, HORIZONTAL_ALIGNMENT_CENTER, 200, UI.dz(14), Color("FCA5A5"))

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			for i in nodes.size():
				if _node_pos(i).distance_to(ev.position) < R + 6.0:
					picked.emit(i)
					accept_event()
					return
