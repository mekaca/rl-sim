extends Control
## Akademi haritasının arkasındaki canlı 3D vitrin: seçili seviyenin kendi dünyası (saat, hava, kır ya
## da şehir). Sürüşte başlangıç çizgisinin gerisinde dizilmiş arabalar (öndeki sarı: oyuncunun sürücüsü),
## uçuşta kalkış pistinin üstünde süzülen drone'lar. Kamera yavaşça dolaşır. Seviye değişince ekran kısa
## bir an kararır, yeni dünya kurulur ve açılır (kurulum bir kare sürer; kararma takılmayı gizler).
##
## Görünümler eğitim ekranındakilerle aynıdır (world_view.gd, ucus_view.gd); kamera burada sürülür.

const UI := preload("res://academy/ui.gd")
const WorldView := preload("res://academy/world_view.gd")
const UcusView := preload("res://academy/ucus_view.gd")

## Seviye seçimi değiştikten sonra kurmadan önce beklenen süre (art arda tıklamalarda boşuna kurmasın)
const SETTLE_S := 0.3
const FADE_OUT_S := 0.16
const FADE_IN_S := 0.7

var app
## WorldView ya da UcusView (ikisinin ortak bir türü yok; yöntemleri adla çağrılır)
var view
var kind := ""
var level_id := ""
## Kompozisyon: kahraman ekranın sağında görünsün (solda bilgi paneli var). Kamera yerel X'te kayar.
var shift := -2.4
var _want := ""
var _wait := 0.0
var _t := 0.0
var _cars := PackedFloat32Array()
var _drones := PackedFloat32Array()
var _drone_base := PackedFloat32Array()
var _hero := Vector3.ZERO
var _fwd := Vector3.RIGHT
## Uçuşta kalkış pistinin yeri
var _pad := Vector3.ZERO
## Sürüşte pistin orta çizgisi ve yarı genişliği (kamera yolda kalır)
var _center := PackedVector2Array()
var _half := 4.0
var _curtain: ColorRect


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_curtain = ColorRect.new()
	_curtain.color = UI.BG
	_curtain.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_curtain)
	_curtain.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


## Seviyeyi göster (kısa bir beklemeden sonra kurulur)
func show_level(id: String) -> void:
	if id == "" or (id == level_id and view != null and _want == ""):
		return
	_want = id
	_wait = SETTLE_S if view != null else 0.0


func _process(delta: float) -> void:
	_t += delta
	if _want != "":
		_wait -= delta
		if _wait <= 0.0:
			if view != null and _curtain.modulate.a < 0.999:
				_curtain.modulate.a = minf(1.0, _curtain.modulate.a + delta / FADE_OUT_S)
				return
			var id := _want
			_want = ""
			_build(id)
			_t = 0.0
	elif _curtain.modulate.a > 0.0:
		_curtain.modulate.a = maxf(0.0, _curtain.modulate.a - delta / FADE_IN_S)
	if view == null or level_id == "":
		return
	if kind == "ucus":
		_animate_flight(delta)
	else:
		_animate_drive(delta)


func _build(id: String) -> void:
	var def: Dictionary = app.level_def(id)
	if def.is_empty():
		return
	var flight: bool = app.is_flight(id)
	if flight and app.hangar == null:
		return
	var k := "ucus" if flight else "surus"
	if view == null or kind != k:
		if view != null:
			view.queue_free()
		view = UcusView.new() if flight else WorldView.new()
		view.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(view)
		move_child(view, 0)
		view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		kind = k
	level_id = id
	if flight:
		app.hangar.load_level(id)
		var course = JSON.parse_string(app.hangar.course_json(false))
		if not course is Dictionary:
			return
		view.build(def, course)
		_setup_drones(course)
	else:
		# Engeller, park etmiş araçlar ve yayalar konmaz: vitrin başlangıç çizgisini gösterir, kamera yolda
		# serbestçe dolaşır
		app.acad.load_level(id)
		view.build(app.acad, def)
		view.show_rays = false
		_setup_cars()


# ------------------------------------------------------------------ sürüş

## Pistin orta çizgisinde başlangıçtan `s` metre ileride (eksi: geride): [konum, ileri yön] (2D çekirdek
## koordinatı)
static func _track_at(center: PackedVector2Array, s: float) -> Array:
	if s < 0.0:
		return _behind_start(center, -s)
	var n := center.size()
	var acc := 0.0
	for i in n:
		var a := center[i]
		var b := center[(i + 1) % n]
		var seg := a.distance_to(b)
		if seg > 0.001 and acc + seg >= s:
			return [a.lerp(b, (s - acc) / seg), (b - a).normalized()]
		acc += seg
	return [center[0], (center[1] - center[0]).normalized()]


## Pistin orta çizgisinde başlangıçtan `d` metre geride: [konum, ileri yön] (2D çekirdek koordinatı)
static func _behind_start(center: PackedVector2Array, d: float) -> Array:
	var n := center.size()
	var acc := 0.0
	for i in n:
		var a := center[(n - i) % n]
		var b := center[(n - i - 1) % n]
		var seg := a.distance_to(b)
		if seg > 0.001 and acc + seg >= d:
			return [a.lerp(b, (d - acc) / seg), (a - b).normalized()]
		acc += seg
	return [center[0], (center[1] - center[0]).normalized()]


## Başlangıç çizgisinin gerisinde bir grid: öndeki oyuncunun (sarı), arkadakiler kalabalık (turuncu)
func _setup_cars() -> void:
	var center: PackedVector2Array = app.acad.track_center()
	var left: PackedVector2Array = app.acad.track_left()
	var right: PackedVector2Array = app.acad.track_right()
	_cars = PackedFloat32Array()
	if center.size() < 3 or left.is_empty() or right.is_empty():
		return
	var half := left[0].distance_to(right[0]) * 0.5
	_center = center
	_half = half
	# [başlangıçtan geri (m), yanal (yol yarı genişliğinin oranı)]
	var slots := [[5.5, 0.0], [13.0, -0.45], [13.0, 0.45], [20.5, -0.45], [20.5, 0.45], [28.0, 0.0], [35.5, -0.45]]
	_cars.resize(slots.size() * 7)
	for i in slots.size():
		var at := _behind_start(center, float(slots[i][0]))
		var dir: Vector2 = at[1]
		var pos: Vector2 = at[0] + Vector2(-dir.y, dir.x) * float(slots[i][1]) * half
		var k := i * 7
		_cars[k] = pos.x
		_cars[k + 1] = pos.y
		_cars[k + 2] = atan2(dir.y, dir.x)
		_cars[k + 3] = 0.0
		_cars[k + 4] = 1.0
		_cars[k + 5] = 0.0
		_cars[k + 6] = 0.0
	var hero_at := _behind_start(center, 5.5)
	_hero = Vector3(hero_at[0].x, 0.0, -hero_at[0].y)
	var f2: Vector2 = hero_at[1]
	_fwd = Vector3(f2.x, 0.0, -f2.y).normalized()


func _animate_drive(delta: float) -> void:
	if _cars.is_empty():
		return
	var empty := PackedFloat32Array()
	view.update_view(_cars, _cars, 1.0, 0, empty, empty, empty, 0.0, 0.0, delta)
	# Kamera hep yolun üstünde kalır (pistin orta çizgisini izler, yanal en çok yarı genişliğin %65'i):
	# lambalar, ağaçlar ve binalar kaldırımda, kameraya giremez.
	# Gündüz arabanın 8 m önünden geriye, gride bakar; yavaşça bir yandan öbür yana süzülür.
	# Gece arkadan bakar: farlar kameraya dönükse hacimsel sis ışığı saçar ve sahne pembe bir pusa
	# boğulur. Arkadan farların aydınlattığı cadde görünür; kamera gridin üstündedir (araba 1,16 m).
	var night := bool(view.night)
	var at := _track_at(_center, -18.0 if night else 2.6 + sin(_t * 0.067) * 0.8)
	var p2: Vector2 = at[0]
	var d2: Vector2 = at[1]
	p2 += Vector2(-d2.y, d2.x) * sin(_t * 0.1) * _half * 0.65
	var lift := 1.55 + sin(_t * 0.083) * 0.3 + (1.6 if night else 0.0)
	var cam: Camera3D = view.cam
	cam.position = Vector3(p2.x, lift, -p2.y)
	var look := _hero + Vector3(0, 0.7, 0)
	if night:
		var ahead := _track_at(_center, 8.0)
		look = Vector3(ahead[0].x, 0.9, -ahead[0].y)
	else:
		look -= _fwd * 2.5
	cam.look_at(look, Vector3.UP)
	cam.h_offset = shift
	cam.fov = 50.0


# ------------------------------------------------------------------ uçuş

static func _v3(a) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2])) if a is Array and a.size() >= 3 else Vector3.ZERO


## Kalkış pistinin yanında süzülen bir sürü: öndeki oyuncunun drone'u, çevresinde beş drone. Sürü pistin
## 3,6 m yanında: kamera drone'a yakın dolaşırken pist, hedef ve kapılar arkada görünür.
func _setup_drones(course: Dictionary) -> void:
	var st: Dictionary = course.get("start", {})
	var s := _v3(st.get("pos", [0, 0, 0]))
	var yaw := float(st.get("yaw", PI * 0.5))
	var f := Vector3(cos(yaw), 0.0, -sin(yaw))
	var side := Vector3(-f.z, 0.0, f.x)
	_pad = Vector3(s.x, 0.0, s.z)
	_hero = Vector3(s.x, 1.35, s.z) - side * 3.6
	_fwd = f
	# [ileri, yukarı, yan] kahramana göre
	var offs := [[0.0, 0.0, 0.0], [-1.7, -0.5, 1.4], [-1.5, 0.35, -1.6], [-3.2, 0.7, -0.4], [-2.9, -0.2, 2.6], [-4.6, 1.1, 1.3]]
	_drone_base = PackedFloat32Array()
	_drone_base.resize(offs.size() * 12)
	for i in offs.size():
		var o: Array = offs[i]
		var p := _hero + f * float(o[0]) + Vector3(0, float(o[1]), 0) + side * float(o[2])
		var k := i * 12
		_drone_base[k] = p.x
		_drone_base[k + 1] = p.y
		_drone_base[k + 2] = p.z
		_drone_base[k + 3] = f.x
		_drone_base[k + 4] = 0.0
		_drone_base[k + 5] = f.z
		_drone_base[k + 6] = 0.0
		_drone_base[k + 7] = 1.0
		_drone_base[k + 8] = 0.0
		_drone_base[k + 9] = 1.0
		_drone_base[k + 10] = 0.34
		_drone_base[k + 11] = 0.0
	_drones = _drone_base.duplicate()
	view.settle = true


func _animate_flight(delta: float) -> void:
	if _drone_base.is_empty():
		return
	# Sürüdeki drone'lar hafifçe süzülür
	for i in range(1, _drone_base.size() / 12):
		_drones[i * 12 + 1] = _drone_base[i * 12 + 1] + sin(_t * 1.7 + i * 1.3) * 0.06
	view.update_view(_drones, _drones, 1.0, 0, 0, PackedFloat32Array(), 10.0, Vector3.ZERO, delta, delta)
	# Kamera drone'un pistten uzak yanında, ±50° yay üstünde salınır: drone önde, pist ve hedef arkada
	var c := _hero + Vector3(0, 0.04, 0)
	var away := Vector3(c.x - _pad.x, 0.0, c.z - _pad.z)
	away = away.normalized() if away.length() > 0.01 else Vector3(1, 0, 0)
	var r := 1.85 + sin(_t * 0.09) * 0.15
	var dir := away.rotated(Vector3.UP, sin(_t * 0.1) * 0.85)
	var cam: Camera3D = view.cam
	cam.position = c + dir * r + Vector3(0, 0.32 + sin(_t * 0.17) * 0.12, 0)
	cam.look_at(c, Vector3.UP)
	cam.h_offset = -0.27 * r
	cam.fov = 52.0
