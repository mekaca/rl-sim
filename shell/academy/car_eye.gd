extends Control
## "Arabanın gözü": kameranın düşük çözünürlüklü görüntüsü (görüntü işlemenin sınıfladığı
## pikseller ve tespit edilen nesneler) ve LIDAR ışınları (üstten). Araba dünyayı yalnızca
## bunlarla görür.

const UI := preload("res://academy/ui.gd")

const C_SKY := Color("1b2f45")
const C_SKY_NIGHT := Color("070c14")
const C_ROAD := Color("3a414c")
const C_EDGE := Color("94a3b8")
const C_OBS := Color("fb923c")
const C_PED := Color("e879f9")
const CLASS_NAMES := ["", "yol kenarı", "engel", "yaya"]

## [uzaklık, sınıf] × sütun
var cam_cols := PackedFloat32Array()
## [sütun, satır, görüş açısı°, menzil]
var cam_info := PackedFloat32Array()
## [uzaklık, açı, sınıf] × k
var objects := PackedFloat32Array()
var lidar := PackedFloat32Array()
var ray_angles := PackedFloat32Array()
var lidar_range := 30.0
var night := false
var camera_allowed := true
var big := false
## Garaj kurulumundaki kamera sütunu ve ışın sayısı: canlı sürüş yokken (ör. bütçe bitince)
## başlıkta ve iletide bunlar kullanılır ("Kamera kapalı" yanlış olurdu)
var setup_cam_cols := 0
var setup_rays := 0


func _ready() -> void:
	custom_minimum_size = Vector2(300, 180)


func refresh() -> void:
	queue_redraw()


func _class_color(c: int) -> Color:
	match c:
		1: return C_EDGE
		2: return C_OBS
		3: return C_PED
	return C_ROAD


func _draw() -> void:
	var font := UI.font()
	var has_cam := cam_info.size() >= 4 and cam_cols.size() > 0
	var w := size.x
	var h := size.y
	var cam_rect := Rect2(0, 18, w * 0.58 - 8, h - 18)
	var lid_rect := Rect2(w * 0.58 + 8, 18, w * 0.42 - 8, h - 18)
	if big:
		cam_rect = Rect2(0, 18, w, h * 0.62 - 26)
		lid_rect = Rect2(w * 0.2, h * 0.62 + 10, w * 0.6, h * 0.38 - 10)

	# ---------------------------------------------------------------- kamera
	draw_rect(cam_rect, Color("08101F"))
	if has_cam:
		var cols := int(cam_info[0])
		var rows := int(cam_info[1])
		var fov := deg_to_rad(cam_info[2])
		var rng := cam_info[3]
		draw_string(font, Vector2(0, 13), "kamera · %d × %d · %d m" % [cols, rows, int(rng)], HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(12), UI.MUTED)
		var pw := cam_rect.size.x / cols
		var ph := cam_rect.size.y / rows
		var hz := rows * 0.45
		var f := rows * 0.9
		var cam_h := 1.2
		for k in cols:
			var d := maxf(cam_cols[k * 2], 0.3)
			var cls := int(cam_cols[k * 2 + 1])
			var hgt := 1.0
			match cls:
				1: hgt = 1.1
				2: hgt = 1.0
				3: hgt = 1.75
			var top := hz - (hgt - cam_h) * f / d
			var bottom := hz + cam_h * f / d
			var shade := clampf(1.15 - d / maxf(rng, 1.0) * 0.6, 0.4, 1.0)
			for r in rows:
				var yc := r + 0.5
				var col: Color
				if cls != 0 and yc >= top and yc <= bottom:
					col = _class_color(cls) * shade
					col.a = 1.0
				elif yc < hz:
					col = C_SKY_NIGHT if night else C_SKY
				else:
					col = C_ROAD
				draw_rect(Rect2(cam_rect.position + Vector2(k * pw + 0.5, r * ph + 0.5), Vector2(pw - 1.0, ph - 1.0)), col)
		# Tespit edilen nesneler (beyne giden). Etiketleri üst üste binenler birleşir:
		# "3 yaya · 10 m" (en yakınınki; nesneler yakından uzağa sıralı)
		var tags: Array = []
		for j in objects.size() / 3:
			var d := objects[j * 3]
			var a := objects[j * 3 + 1]
			var cls := int(objects[j * 3 + 2])
			if cls == 0:
				continue
			var kc := (0.5 * fov - a) * cols / fov - 0.5
			var x0 := cam_rect.position.x + (kc - 1.0) * pw
			var bw := pw * 3.0
			var hgt := 1.75 if cls == 3 else 1.0
			var top := clampf(hz - (hgt - cam_h) * f / maxf(d, 0.3), 0, rows) * ph
			var bot := clampf(hz + cam_h * f / maxf(d, 0.3), 0, rows) * ph
			var r := Rect2(Vector2(x0, cam_rect.position.y + top - 2), Vector2(bw, bot - top + 4))
			draw_rect(r, Color.WHITE, false, 2.0)
			var kind := "yaya" if cls == 3 else "engel"
			var label_rect := Rect2(r.position + Vector2(0, -14), Vector2(64, 13))
			var merged := false
			for t in tags:
				if t["name"] == kind and Rect2(t["rect"]).intersects(label_rect):
					t["count"] += 1
					merged = true
					break
			if not merged:
				tags.append({"name": kind, "count": 1, "d": d, "rect": label_rect, "col": C_PED if cls == 3 else C_OBS})
		for t in tags:
			var n: int = t["count"]
			var tag := "%s %d m" % [t["name"], int(round(float(t["d"])))] if n == 1 else "%d %s · %d m" % [n, t["name"], int(round(float(t["d"])))]
			draw_string(font, Rect2(t["rect"]).position + Vector2(0, 11), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(12), Color(t["col"]).lightened(0.3))
	elif setup_cam_cols > 0:
		# Kamera açık ama şu an görüntü yok (canlı sürüş yok)
		draw_string(font, Vector2(0, 13), "kamera · %d sütun" % setup_cam_cols, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(12), UI.MUTED)
		draw_string(font, cam_rect.position + Vector2(12, cam_rect.size.y * 0.5), "Şu an sürüş yok", HORIZONTAL_ALIGNMENT_LEFT, cam_rect.size.x - 24, UI.dz(14), UI.DIM)
	else:
		draw_string(font, Vector2(0, 13), "kamera", HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(12), UI.MUTED)
		var msg := "Kamera kapalı" if camera_allowed else "Bu seviyede kamera yok"
		draw_string(font, cam_rect.position + Vector2(12, cam_rect.size.y * 0.5), msg, HORIZONTAL_ALIGNMENT_LEFT, cam_rect.size.x - 24, UI.dz(14), UI.DIM)
		if camera_allowed:
			draw_string(font, cam_rect.position + Vector2(12, cam_rect.size.y * 0.5 + 20), "Garajdan açabilirsin.", HORIZONTAL_ALIGNMENT_LEFT, cam_rect.size.x - 24, UI.dz(12), UI.DIM)

	# ---------------------------------------------------------------- LIDAR
	var n_rays := ray_angles.size() if ray_angles.size() > 0 else setup_rays
	draw_string(font, Vector2(lid_rect.position.x, 13), "LIDAR · %d ışın · %d m" % [n_rays, int(lidar_range)], HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(12), UI.MUTED)
	draw_rect(lid_rect, Color("08101F"))
	var origin := Vector2(lid_rect.position.x + lid_rect.size.x * 0.5, lid_rect.end.y - 14)
	var radius := minf(lid_rect.size.x * 0.48, lid_rect.size.y - 22)
	for q in [0.33, 0.66, 1.0]:
		draw_arc(origin, radius * q, -PI, 0, 32, Color("1D3457"), 1.0)
	var rng_l := maxf(lidar_range, 1.0)
	for r in mini(ray_angles.size(), lidar.size()):
		var a := ray_angles[r]
		var dir := Vector2(-sin(a), -cos(a))
		draw_line(origin, origin + dir * radius, Color("0E2140"), 1.0)
		var d := clampf(lidar[r] / rng_l, 0.0, 1.0)
		var near := d < 0.35
		var col := Color("fb7a4a") if near else UI.SKY
		draw_line(origin, origin + dir * radius * d, col, 2.0)
		if d < 0.999:
			draw_circle(origin + dir * radius * d, 3.0, col)
	draw_rect(Rect2(origin - Vector2(4, 7), Vector2(8, 14)), UI.STAR)
