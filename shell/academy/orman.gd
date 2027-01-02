extends Node3D
## Sık orman (Uçuş Akademisi): tohumdan dizilen çamlar. İzlenen drone'un ormanı her uçuşta değişebilir;
## bu yüzden ağaç başına düğüm kurulmaz. Üç ayrıntı düzeyinin (yakın, orta, uzak) her biri tek bir
## MultiMesh'tir ve ağaçlar kameraya uzaklıklarına göre bunlara paylaştırılır: yeni orman yalnızca yeni
## dönüşümler demektir.
##
## "Genel" kamera yukarıdan bakar: taçlar drone'ları ve gövdeleri gizlemesin diye orada ağaçların yalnızca
## alt gövdesi çizilir.
##
## Çekirdekte gövdenin yarıçapı 0,2–0,3 m, ağaç modelininki 0,1 m: modelin gövdesi kalınlaştırılır ki
## drone'un çarptığı yer gördüğünüz yer olsun.

const Ayarlar := preload("res://academy/ayarlar.gd")
const WorldView := preload("res://academy/world_view.gd")
const M := "res://assets/modeller/"
const KIND := "agac_cam"
## Modelin gövdesi ve kalınlaştırılmış gövde (m, ölçek 1'de)
const MODEL_R := 0.1
const TRUNK_R := 0.25
## Genel görünümde gövdelerin boyu (m)
const CUT_H := 5.0
## Kamera gövdenin bu kadar yakınına girerse ağaç çizilmez (ekranı kaplamasın)
const CAM_GAP := 0.35
## Kamera ile drone'un arasına giren gövde de çizilmez: gövdenin kenarı ikisini birleştiren çizgiye bu
## kadar yakınsa ve drone'dan en az bu kadar gerideyse (drone'un yanındaki ağaç hep görünür)
const SIGHT_GAP := 0.12
const SIGHT_BACK := 0.7
## Takip kamerasının yanındaki gövde görüntünün yarısını kaplar: drone'dan geride olmak koşuluyla bu kadar
## yakını da çizilmez
const SIDE_GAP := 1.3
## Gövdeye çarpan drone'un son pozu gövdenin kenarına en çok bu kadar uzaktır (drone'un yarıçapı ve bir
## adımlık yol)
const HIT_GAP := 0.6

## Kalınlaştırılmış ağlar (yol → ağ); seviye yeniden açılınca bir daha hesaplanmaz
static var _thick_cache := {}

## Ağaç başına: konum, yarıçap, boy
var _pos := PackedVector3Array()
var _rad := PackedFloat32Array()
var _tfs: Array = []
var _lods: Array = []
var _stumps: MultiMeshInstance3D
var _levels := PackedByteArray()
var _tree_h := 18.934
var _near := 9.0
var _mid := 40.0


## Ağları hazırlar. `sahne`: bitki gölgelendiricisi için sahne.gd (`v` alanı görünüm), `info`: modelin
## bitki_bilgi.json kaydı.
func setup(sahne, info: Dictionary) -> void:
	_tree_h = float(info.get("height_m", _tree_h))
	var q := Ayarlar.level()
	_near = [5.0, 7.0, 9.0, 11.0][q]
	_mid = [20.0, 28.0, 38.0, 48.0][q]
	var near_mesh: Mesh = sahne.foliage(M + KIND + "_lod0.glb", 0.07, _tree_h)
	var mid_mesh: Mesh = sahne.foliage(M + KIND + "_lod1.glb", 0.07, _tree_h)
	var far_mesh: Mesh = sahne.foliage(M + KIND + "_uzak.glb", 0.0, _tree_h)
	if near_mesh == null:
		# Model yoksa: silindir gövde ve koni taç (çekirdekteki çarpışma ölçüsünde)
		near_mesh = _simple_tree()
		mid_mesh = near_mesh
		far_mesh = near_mesh
	else:
		near_mesh = _thick("yakin", near_mesh)
		mid_mesh = _thick("orta", mid_mesh) if mid_mesh != null else near_mesh
		if far_mesh == null:
			far_mesh = mid_mesh
	_lods = [_layer(near_mesh, true), _layer(mid_mesh, true), _layer(far_mesh, false)]
	_stumps = _layer(_stump(_bark(near_mesh)), true)
	_stumps.visible = false


## Gövdeye çarpan drone ağacın içinden geçmez: hızının ağaca doğru olan kısmı geri seker
func bounce(p: Vector3, v: Vector3) -> Vector3:
	for i in _pos.size():
		var side := Vector3(p.x - _pos[i].x, 0.0, p.z - _pos[i].z)
		if side.length() < _rad[i] + HIT_GAP and v.dot(side) < 0.0:
			side = side.normalized()
			return (v - side * v.dot(side) * 1.3) * 0.5
	return v


## Ormanın ağaçları (`NnsimHangar.obstacles`: ağaç başına x, 0, z, yarıçap, boy)
func set_trees(obs: PackedFloat32Array) -> void:
	var n := obs.size() / 5
	_pos.resize(n)
	_rad.resize(n)
	_tfs.resize(n)
	var lo := Vector3(INF, 0, INF)
	var hi := Vector3(-INF, 0, -INF)
	for i in n:
		var p := Vector3(obs[i * 5], 0.0, obs[i * 5 + 2])
		var r := obs[i * 5 + 3]
		var h := obs[i * 5 + 4]
		_pos[i] = p
		_rad[i] = r
		lo = lo.min(p)
		hi = hi.max(p)
		var sxz := r / TRUNK_R
		var rot := Basis(Vector3.UP, fposmod(p.x * 12.9898 + p.z * 78.233, TAU))
		_tfs[i] = Transform3D(rot * Basis.from_scale(Vector3(sxz, h / maxf(_tree_h, 0.1), sxz)), p)
	# Sınır kutusu elle verilir: her yerleştirmede yeniden hesaplanmasın
	var box := AABB(lo - Vector3(5, 1, 5), hi - lo + Vector3(10, 26, 10)) if n > 0 else AABB()
	for mi: MultiMeshInstance3D in _lods + [_stumps]:
		mi.custom_aabb = box
		if mi.multimesh.instance_count < n:
			mi.multimesh.instance_count = n
		mi.multimesh.visible_instance_count = 0
	for i in n:
		_stumps.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(_rad[i], 1.0, _rad[i])), _pos[i]))
	_stumps.multimesh.visible_instance_count = n
	_levels = PackedByteArray()


## Her karede: ağaçlar kameraya uzaklıklarına göre ayrıntı düzeylerine paylaştırılır. `focus`: izlenen
## drone'un yeri; `overview`: yukarıdan bakış (yalnızca gövdeler).
func refresh(cam: Vector3, focus: Vector3, overview: bool) -> void:
	if _lods.is_empty():
		return
	_stumps.visible = overview
	for mi: MultiMeshInstance3D in _lods:
		mi.visible = not overview
	var n := _pos.size()
	if overview or n == 0:
		return
	var lv := PackedByteArray()
	lv.resize(n)
	var q := Vector2(cam.x, cam.z)
	var line := Vector2(focus.x, focus.z) - q
	var reach := line.length()
	line = line / reach if reach > 0.01 else Vector2.ZERO
	for i in n:
		var to := Vector2(_pos[i].x, _pos[i].z) - q
		var d := to.length()
		var along := to.dot(line)
		var blocks := along < reach - SIGHT_BACK and (d < _rad[i] + SIDE_GAP or along > 0.0 and absf(to.cross(line)) < _rad[i] + SIGHT_GAP)
		lv[i] = 3 if d < _rad[i] + CAM_GAP or blocks else (0 if d < _near else (1 if d < _mid else 2))
	if lv == _levels:
		return
	_levels = lv
	var count := [0, 0, 0]
	for i in n:
		var k := lv[i]
		if k < 3:
			(_lods[k] as MultiMeshInstance3D).multimesh.set_instance_transform(count[k], _tfs[i])
			count[k] += 1
	for k in 3:
		(_lods[k] as MultiMeshInstance3D).multimesh.visible_instance_count = count[k]


# ------------------------------------------------------------------ ağlar

func _layer(mesh: Mesh, shadows: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


static func _bark(mesh: Mesh) -> Material:
	for k in mesh.get_surface_count():
		var m := mesh.surface_get_material(k)
		if m != null and String(m.resource_name) == "kabuk":
			return m
	return WorldView._mat(Color(0.32, 0.22, 0.14), 0.9)


## Gövdesi kalınlaştırılmış ağaç: kabuğun eksene yakın köşeleri dışa itilir. Kökler ve dallar (eksene uzak
## köşeler) yerinde kalır, arası yumuşak geçer.
static func _thick(key: String, mesh: Mesh) -> Mesh:
	if _thick_cache.has(key):
		return _thick_cache[key]
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var mat := mesh.surface_get_material(s)
		if mat != null and String(mat.resource_name) == "kabuk":
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for i in v.size():
				var p := v[i]
				var r := Vector2(p.x, p.z).length()
				var add := (TRUNK_R - MODEL_R) * clampf((0.6 - r) / 0.5, 0.0, 1.0) * clampf(1.25 - p.y / 16.0, 0.0, 1.0)
				if r > 0.001 and add > 0.0:
					var k := (r + add) / r
					v[i] = Vector3(p.x * k, p.y, p.z * k)
			a[Mesh.ARRAY_VERTEX] = v
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(s, mat)
	_thick_cache[key] = out
	return out


## Genel görünümün gövdesi: yarıçapı 1 m olan, `CUT_H` boyunda silindir; kesiti açık renk
static func _stump(bark: Material) -> Mesh:
	var side := CylinderMesh.new()
	side.top_radius = 1.0
	side.bottom_radius = 1.0
	side.height = CUT_H
	side.radial_segments = 14
	side.rings = 1
	side.cap_top = false
	side.cap_bottom = false
	var top := CylinderMesh.new()
	top.top_radius = 1.0
	top.bottom_radius = 1.0
	top.height = 0.02
	top.radial_segments = 14
	top.rings = 1
	top.cap_bottom = false
	var out := ArrayMesh.new()
	_add(out, side, Vector3(0, CUT_H * 0.5, 0), bark)
	_add(out, top, Vector3(0, CUT_H, 0), WorldView._mat(Color(0.83, 0.66, 0.43), 0.9))
	return out


static func _simple_tree() -> Mesh:
	var trunk := CylinderMesh.new()
	trunk.top_radius = TRUNK_R * 0.6
	trunk.bottom_radius = TRUNK_R
	trunk.height = 17.0
	var crown := CylinderMesh.new()
	crown.top_radius = 0.05
	crown.bottom_radius = 2.2
	crown.height = 13.0
	var out := ArrayMesh.new()
	_add(out, trunk, Vector3(0, 8.5, 0), WorldView._mat(Color(0.32, 0.22, 0.14), 0.9))
	_add(out, crown, Vector3(0, 12.0, 0), WorldView._mat(Color(0.13, 0.3, 0.14), 0.9))
	return out


static func _add(out: ArrayMesh, mesh: PrimitiveMesh, offset: Vector3, mat: Material) -> void:
	var a := mesh.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size():
		v[i] += offset
	a[Mesh.ARRAY_VERTEX] = v
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	out.surface_set_material(out.get_surface_count() - 1, mat)
