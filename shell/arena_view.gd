extends Node3D
## 3D alanların görüntüsü: drone kapı parkuru, dört bacaklı robotun yürüyüş alanı, uçağın pisti
## ve rota noktaları. Popülasyon MultiMesh ile tek çizim çağrısında çizilir; öne çıkan ajan sarı.
## Kamera öne çıkan ajanı izler (drone'da parkurun tamamı görünür).

const GHOST_GENS := [0, 1, 2, 3, 5, 8, 13, 21, 34, 55, 89, 144, 233, 377]
const C_LEADER := Color("facc15")
const C_DEAD := Color(0.33, 0.38, 0.47)

var kind := ""
var world: Node3D
var ghost_mi: MeshInstance3D
var shown_ghosts := -1
## Gövde türü başına MultiMesh: drone ve uçakta 1, robotta 3 (gövde, uyluk, baldır)
var mms: Array = []
var agent_color := Color("f97316")
var cam_target := Vector3.ZERO
var cam_pos := Vector3(0, 10, 10)
var course := {}
## Genel bakış kamerası (parkurun tamamı) ya da öne çıkan ajanı izleyen kamera
var overview := false
var course_center := Vector3.ZERO


func _mat(color: Color, unshaded := false, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = pos
	mi.material_override = _mat(color)
	return mi


func _label(text: String, pos: Vector3, size := 64) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.font_size = size
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = Color("e2e8f0")
	return l


## Birden çok basit şekli tek bir ağa birleştirir (MultiMesh tek ağ ister).
func _merge(parts: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in parts:
		var mesh: Mesh = p[0]
		var xf: Transform3D = p[1]
		st.append_from(mesh, 0, xf)
	var m := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	m.surface_set_material(0, mat)
	return m


func _bm(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _drone_mesh() -> Mesh:
	var parts := []
	parts.append([_bm(Vector3(0.16, 0.06, 0.16)), Transform3D.IDENTITY])
	for a in [PI / 4.0, -PI / 4.0]:
		parts.append([_bm(Vector3(0.62, 0.025, 0.04)), Transform3D(Basis(Vector3.UP, a), Vector3(0, 0.02, 0))])
	var rotor := CylinderMesh.new()
	rotor.top_radius = 0.13
	rotor.bottom_radius = 0.13
	rotor.height = 0.012
	for s in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
		parts.append([rotor, Transform3D(Basis.IDENTITY, Vector3(0.22 * s.x, 0.045, 0.22 * s.y))])
	# Burun işareti (ileri yön: +x)
	parts.append([_bm(Vector3(0.08, 0.04, 0.04)), Transform3D(Basis.IDENTITY, Vector3(0.11, 0.0, 0.0))])
	return _merge(parts)


func _plane_mesh() -> Mesh:
	# Gövde ekseni: x ileri, y yukarı, -z sol (ağırlık merkezi başlangıçta)
	var parts := []
	parts.append([_bm(Vector3(7.5, 1.2, 1.1)), Transform3D(Basis.IDENTITY, Vector3(-1.45, 0.0, 0.0))])
	parts.append([_bm(Vector3(1.5, 0.15, 11.0)), Transform3D(Basis.IDENTITY, Vector3(-0.15, 0.8, 0.0))])
	parts.append([_bm(Vector3(0.9, 0.08, 3.4)), Transform3D(Basis.IDENTITY, Vector3(-4.6, 0.1, 0.0))])
	parts.append([_bm(Vector3(1.0, 1.4, 0.08)), Transform3D(Basis.IDENTITY, Vector3(-4.8, 0.9, 0.0))])
	parts.append([_bm(Vector3(0.12, 1.8, 0.12)), Transform3D(Basis.IDENTITY, Vector3(2.32, -0.1, 0.0))])
	for w in [Vector3(1.4, -0.9, 0.0), Vector3(-0.35, -0.9, 1.25), Vector3(-0.35, -0.9, -1.25)]:
		parts.append([_bm(Vector3(0.35, 0.3, 0.15)), Transform3D(Basis.IDENTITY, w)])
	return _merge(parts)


func _multimesh(mesh: Mesh) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	if mesh is PrimitiveMesh:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		(mesh as PrimitiveMesh).material = mat
	world.add_child(mi)
	return mi


func build(new_kind: String, course_data: Dictionary) -> void:
	kind = new_kind
	course = course_data
	shown_ghosts = -1
	if world != null:
		world.queue_free()
	world = Node3D.new()
	add_child(world)
	ghost_mi = MeshInstance3D.new()
	world.add_child(ghost_mi)
	mms = []
	match kind:
		"drone":
			_build_drone()
		"plane":
			_build_plane()
		"robot":
			_build_robot()


func _ground(size: Vector2, color: Color, grid: float) -> void:
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	g.mesh = pm
	g.material_override = _mat(color)
	world.add_child(g)
	# Izgara çizgileri
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES, _mat(color.lightened(0.12), true))
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var x := -hx
	while x <= hx:
		im.surface_add_vertex(Vector3(x, 0.01, -hz))
		im.surface_add_vertex(Vector3(x, 0.01, hz))
		x += grid
	var z := -hz
	while z <= hz:
		im.surface_add_vertex(Vector3(-hx, 0.01, z))
		im.surface_add_vertex(Vector3(hx, 0.01, z))
		z += grid
	im.surface_end()
	var gl := MeshInstance3D.new()
	gl.mesh = im
	world.add_child(gl)


func _build_drone() -> void:
	agent_color = Color("38bdf8")
	_ground(Vector2(80, 80), Color("1e293b"), 2.0)
	var r: float = course.get("radius", 1.2)
	var gates: Array = course.get("gates", [])
	var center := Vector3.ZERO
	for k in gates.size():
		var g: Dictionary = gates[k]
		var p := Vector3(g["pos"][0], g["pos"][1], g["pos"][2])
		var n := Vector3(g["normal"][0], g["normal"][1], g["normal"][2]).normalized()
		center += p
		var ring := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = r - 0.07
		t.outer_radius = r + 0.07
		ring.mesh = t
		# Halkanın ekseni (y) kapıdan geçiş yönüne bakar
		var y := n
		var x := Vector3.UP.cross(y).normalized()
		var z := x.cross(y)
		ring.transform = Transform3D(Basis(x, y, z), p)
		ring.material_override = _mat(Color("f472b6"))
		world.add_child(ring)
		var pole := _box(Vector3(0.06, p.y - r, 0.06), Vector3(p.x, (p.y - r) * 0.5, p.z), Color("475569"))
		world.add_child(pole)
		world.add_child(_label(str(k + 1), p + Vector3(0, r + 0.6, 0), 120))
	if gates.size() > 0:
		center /= gates.size()
	mms.append(_multimesh(_drone_mesh()))
	course_center = Vector3(center.x, 1.5, center.z)
	cam_target = course_center
	cam_pos = cam_target + Vector3(0, 30, 36)


func _build_plane() -> void:
	agent_color = Color("f97316")
	_ground(Vector2(9000, 9000), Color("1f3a2a"), 250.0)
	var s := course.get("runway_start", [0, 0, 0]) as Array
	var d := course.get("runway_dir", [1, 0, 0]) as Array
	var start := Vector3(s[0], 0.02, s[2])
	var dir := Vector3(d[0], 0, d[2]).normalized()
	var length: float = course.get("runway_length", 800.0)
	var width: float = course.get("runway_width", 30.0)
	var rw := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(length, 0.04, width)
	rw.mesh = b
	rw.transform = Transform3D(Basis(Vector3.UP, atan2(-dir.z, dir.x)), start + dir * (length * 0.5))
	rw.material_override = _mat(Color("475569"))
	world.add_child(rw)
	var r: float = course.get("radius", 50.0)
	var wps: Array = course.get("waypoints", [])
	for k in wps.size():
		var w := Vector3(wps[k][0], wps[k][1], wps[k][2])
		var sph := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = 2.0 * r
		sph.mesh = sm
		sph.position = w
		sph.material_override = _mat(Color("facc15"), true, 0.16)
		world.add_child(sph)
		world.add_child(_box(Vector3(1.5, w.y, 1.5), Vector3(w.x, w.y * 0.5, w.z), Color("a16207")))
		world.add_child(_label(str(k + 1), w + Vector3(0, r + 12, 0), 512))
	mms.append(_multimesh(_plane_mesh()))
	var c := start
	for w in wps:
		c += Vector3(w[0], 0, w[2])
	course_center = c / float(wps.size() + 1)
	cam_target = start
	cam_pos = start + Vector3(-30, 9, 0)


func _build_robot() -> void:
	agent_color = Color("f97316")
	_ground(Vector2(120, 40), Color("1e293b"), 1.0)
	# Başlangıç çizgisi ve 5 m'de bir mesafe etiketi
	world.add_child(_box(Vector3(0.05, 0.02, 12), Vector3(0, 0.02, 0), Color("f8fafc")))
	for m in range(5, 60, 5):
		world.add_child(_box(Vector3(0.04, 0.02, 12), Vector3(m, 0.02, 0), Color("64748b")))
		world.add_child(_label("%d m" % m, Vector3(m, 0.05, 6.6), 40))
	var torso := BoxMesh.new()
	torso.size = Vector3(0.5, 0.12, 0.24)
	var thigh := CapsuleMesh.new()
	thigh.radius = 0.03
	thigh.height = 0.24
	var shin := CapsuleMesh.new()
	shin.radius = 0.025
	shin.height = 0.23
	mms.append(_multimesh(torso))
	mms.append(_multimesh(thigh))
	mms.append(_multimesh(shin))
	cam_target = Vector3(0.5, 0.3, 0)
	cam_pos = Vector3(-1.5, 1.8, 6.5)


## Robotlar aynı noktadan başlar; görüntüde şeritlere dağıtılır (fizikleri bağımsız).
func _robot_offset(i: int) -> Vector3:
	return Vector3(-(i / 16) * 3.0, 0.0, (i % 16 - 7.5) * 1.0)


func update_agents(poses: PackedFloat32Array, bpa: int, leader: int) -> void:
	if mms.is_empty() or bpa <= 0:
		return
	var n := poses.size() / (8 * bpa)
	if kind == "robot":
		var counts := [n, 4 * n, 4 * n]
		for k in 3:
			var mm: MultiMesh = mms[k].multimesh
			if mm.instance_count != counts[k]:
				mm.instance_count = counts[k]
		for i in n:
			var off := _robot_offset(i)
			var col := agent_color
			for b in bpa:
				var o := (i * bpa + b) * 8
				if poses[o + 7] < 0.5:
					col = C_DEAD
			if i == leader:
				col = C_LEADER
			for b in bpa:
				var o := (i * bpa + b) * 8
				var xf := Transform3D(Basis(Quaternion(poses[o + 3], poses[o + 4], poses[o + 5], poses[o + 6])),
					Vector3(poses[o], poses[o + 1], poses[o + 2]) + off)
				if b == 0:
					mms[0].multimesh.set_instance_transform(i, xf)
					mms[0].multimesh.set_instance_color(i, col)
				else:
					var leg := (b - 1) / 2
					var target: MultiMesh = mms[1 if (b - 1) % 2 == 0 else 2].multimesh
					target.set_instance_transform(i * 4 + leg, xf)
					target.set_instance_color(i * 4 + leg, col.darkened(0.15))
		var lo := leader * bpa * 8
		if lo + 2 < poses.size():
			cam_target = cam_target.lerp(Vector3(poses[lo], 0.3, poses[lo + 2]) + _robot_offset(leader), 0.08)
		return
	var mm: MultiMesh = mms[0].multimesh
	if mm.instance_count != n:
		mm.instance_count = n
	for i in n:
		var o := i * 8
		var xf := Transform3D(Basis(Quaternion(poses[o + 3], poses[o + 4], poses[o + 5], poses[o + 6])),
			Vector3(poses[o], poses[o + 1], poses[o + 2]))
		mm.set_instance_transform(i, xf)
		var col := agent_color if poses[o + 7] > 0.5 else C_DEAD
		if i == leader:
			col = C_LEADER
		mm.set_instance_color(i, col)
	if kind == "plane" and leader * 8 + 6 < poses.size():
		var o := leader * 8
		var p := Vector3(poses[o], poses[o + 1], poses[o + 2])
		var q := Quaternion(poses[o + 3], poses[o + 4], poses[o + 5], poses[o + 6])
		var fwd := q * Vector3.RIGHT
		fwd.y = 0.0
		if fwd.length() < 0.1:
			fwd = Vector3.RIGHT
		fwd = fwd.normalized()
		cam_target = cam_target.lerp(p, 0.15)
		cam_pos = cam_pos.lerp(p - fwd * 30.0 + Vector3(0, 9, 0), 0.06)


func update_camera(cam: Camera3D) -> void:
	cam.far = 12000.0
	if overview:
		match kind:
			"robot":
				cam.position = Vector3(cam_target.x - 3.0, 9.0, 17.0)
				cam.look_at(Vector3(cam_target.x + 3.0, 0, -1.0))
				cam.h_offset = 4.0
			"plane":
				cam.position = course_center + Vector3(-300, 1500, 1700)
				cam.look_at(course_center)
				cam.h_offset = 450.0
			"drone":
				cam.position = course_center + Vector3(0, 34, 40)
				cam.look_at(course_center)
				cam.h_offset = 10.0
		return
	match kind:
		"robot":
			cam.position = cam_target + Vector3(-2.0, 2.2, 7.5)
			cam.look_at(cam_target + Vector3(0.8, 0, 0))
			cam.h_offset = 2.0
		"plane":
			cam.position = cam_pos
			cam.look_at(cam_target)
			cam.h_offset = 6.0
		"drone":
			cam.position = cam_pos
			cam.look_at(cam_target)
			cam.h_offset = 10.0


func _ghost_color(f: float) -> Color:
	var stops := [Color("64748b"), Color("38bdf8"), Color("facc15"), Color("f97316")]
	var x := clampf(f, 0.0, 1.0) * (stops.size() - 1)
	var i := mini(int(floor(x)), stops.size() - 2)
	return (stops[i] as Color).lerp(stops[i + 1], x - i)


## Her güncellemeden sonraki ortalama eylemli denemenin yolu ("hayalet")
func update_ghosts(arena) -> void:
	var count: int = arena.ghost_count()
	if count == shown_ghosts:
		return
	shown_ghosts = count
	var picks := []
	for i in count:
		if (i in GHOST_GENS) or i == count - 1:
			picks.append(i)
	var im := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	for k in picks.size():
		var pts: PackedVector3Array = arena.ghost(picks[k])
		if pts.size() < 2:
			continue
		var col := _ghost_color(float(k) / maxf(1.0, picks.size() - 1.0))
		im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, mat)
		for p in pts:
			im.surface_set_color(col)
			im.surface_add_vertex(p + (Vector3(0, 0.02, 0) if kind == "robot" else Vector3.ZERO))
		im.surface_end()
	ghost_mi.mesh = im
