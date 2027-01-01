extends "res://academy/gorunum.gd"
## Robot Laboratuvarı'nın vitrini: garajda yavaşça dönen robot köpek (ayrıntılı model, varsayılan
## duruşta, şeridi turuncu). Denge sensörü açıksa sırtında IMU modülü, yük varsa yükü. Duruş
## robot_bilgi.json'daki varsayılan duruş pozlarından (yoksa fizikteki varsayılan açılardan: kalça −0,4,
## diz +0,8 rad); kamera dosyadaki vitrin önerisinden.

const UI := preload("res://academy/ui.gd")
const WorldView := preload("res://academy/world_view.gd")
const RobotView := preload("res://academy/robot_view.gd")
const M := "res://assets/modeller/"

var root3: Node3D
var pivot: Node3D
var cam: Camera3D
var torso: Node3D
var imu_node: Node3D
var load_node: Node3D
var compass_node: Node3D
var _turn := 0.6


func _init() -> void:
	make_viewport(Control.MOUSE_FILTER_IGNORE)
	vp.msaa_3d = Viewport.MSAA_4X
	root3 = Node3D.new()
	vp.add_child(root3)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("08101F")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.76, 0.85)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.ssao_enabled = true
	env.ssao_radius = 0.3
	we.environment = env
	root3.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-52, -38, 0)
	key.light_energy = 1.4
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 6.0
	key.shadow_blur = 1.5
	root3.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-1.2, 1.0, 1.2)
	rim.light_color = Color(0.55, 0.75, 1.0)
	rim.light_energy = 1.2
	rim.omni_range = 4.0
	root3.add_child(rim)
	# Döner tabla
	var disc := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.62
	cy.bottom_radius = 0.64
	cy.height = 0.03
	cy.radial_segments = 64
	disc.mesh = cy
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.16, 0.19, 0.23)
	dm.roughness = 0.5
	dm.metallic = 0.3
	disc.material_override = dm
	disc.position = Vector3(0, -0.015, 0)
	root3.add_child(disc)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.6
	tm.outer_radius = 0.625
	tm.rings = 64
	ring.mesh = tm
	ring.scale = Vector3(1, 0.3, 1)
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = UI.ORANGE
	ring.material_override = rm
	ring.position = Vector3(0, 0.002, 0)
	root3.add_child(ring)
	pivot = Node3D.new()
	root3.add_child(pivot)
	_build_robot()
	cam = Camera3D.new()
	cam.current = true
	cam.near = 0.02
	var info := RobotView._json(M + "robot_bilgi.json")
	var pos := Vector3(1.1, 0.6, -1.0)
	var look := Vector3(0, 0.25, 0)
	var fov := 35.0
	var vt = info.get("kameralar", {}).get("vitrin", null) if info.get("kameralar", null) is Dictionary else null
	if vt is Dictionary:
		pos = RobotView._v3(vt.get("konum", null), pos)
		look = RobotView._v3(vt.get("bakis_noktasi", null), look)
		fov = float(vt.get("fov_dikey", fov))
	# Geniş ve alçak kartta robot büyük görünsün: biraz yakın ve dar açı
	cam.fov = fov * 0.9
	cam.position = look + (pos - look) * 0.85
	root3.add_child(cam)
	cam.look_at_from_position(cam.position, look, Vector3.UP)


## Varsayılan duruşun dokuz pozu: [konum, dördey] (gövde, sonra her bacakta uyluk ve baldır)
static func default_pose() -> Array:
	var info := RobotView._json(M + "robot_bilgi.json")
	var out: Array = []
	var mt = info.get("montaj", {})
	if mt is Dictionary and mt.get("varsayilan_durus_pozlari", null) is Array:
		for e in mt["varsayilan_durus_pozlari"]:
			var q = e.get("dortlu_xyzw", null)
			if q is Array and q.size() == 4:
				out.append([RobotView._v3(e.get("konum", null)), Quaternion(float(q[0]), float(q[1]), float(q[2]), float(q[3])).normalized()])
	if out.size() == 9:
		return out
	# Dosya yoksa fizikteki varsayılan açılardan
	out.clear()
	var h := 0.4216
	out.append([Vector3(0, h, 0), Quaternion.IDENTITY])
	for leg in [[1.0, 1.0], [1.0, -1.0], [-1.0, 1.0], [-1.0, -1.0]]:
		var hip := Vector3(leg[0] * 0.2, h - 0.06, leg[1] * 0.14)
		var qt := Quaternion(Vector3(0, 0, 1), -0.4)
		var knee := hip - (Basis(qt) * Vector3(0, 0.18, 0))
		var qs := Quaternion(Vector3(0, 0, 1), 0.4)
		out.append([hip - Basis(qt) * Vector3(0, 0.09, 0), qt])
		out.append([knee - Basis(qs) * Vector3(0, 0.09, 0), qs])
	return out


func _mesh(kind: String) -> Mesh:
	var path := M + "robot_%s_lod0.glb" % kind
	var m: Mesh = WorldView._glb_mesh(path) if FileAccess.file_exists(path) else null
	return m if m != null else RobotView.fallback_part(kind)


func _build_robot() -> void:
	var led := RobotView._glow(Color(0.25, 1.0, 0.45), 4.0)
	var swaps := {"serit": RobotView._paint(UI.ORANGE), "led": led}
	var kinds := ["govde", "uyluk", "baldir", "uyluk", "baldir", "uyluk", "baldir", "uyluk", "baldir"]
	var pose := default_pose()
	for k in 9:
		var mi := MeshInstance3D.new()
		mi.mesh = WorldView._variant(_mesh(kinds[k]), swaps)
		# Ayaklar tablanın üstünde: gövdenin yüksekliğinden 5 mm aşağı (fizikte ayaklar 5 mm havada başlar)
		mi.transform = Transform3D(Basis(pose[k][1]), (pose[k][0] as Vector3) - Vector3(0, 0.005, 0))
		pivot.add_child(mi)
		if k == 0:
			torso = mi
	var info := RobotView._json(M + "robot_bilgi.json")
	var ek = info.get("ekler", {})
	var imu_at := Vector3(0.12, 0.0615, 0.0)
	var load_at := Vector3(-0.05, 0.066, 0.0)
	if ek is Dictionary:
		if ek.get("imu", null) is Dictionary:
			imu_at = RobotView._v3(ek["imu"].get("govdede_konum", null), imu_at)
		if ek.get("yuk", null) is Dictionary:
			load_at = RobotView._v3(ek["yuk"].get("govdede_konum", null), load_at)
	imu_node = RobotView.glb_scene(M + "robot_imu.glb")
	if imu_node == null:
		var box := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.07, 0.03, 0.06)
		box.mesh = bm
		box.position = Vector3(0, 0.015, 0)
		imu_node = Node3D.new()
		imu_node.add_child(box)
	imu_node.position = imu_at
	torso.add_child(imu_node)
	RobotView._swap_in_scene(imu_node, {"led": led})
	compass_node = RobotView.compass_node()
	compass_node.visible = false
	torso.add_child(compass_node)
	load_node = RobotView.glb_scene(M + "robot_yuk.glb")
	if load_node != null:
		load_node.position = load_at
		load_node.visible = false
		torso.add_child(load_node)


## Garajdaki seçenekler: IMU modülü, sırttaki yük ve pusula görünür mü
func set_options(imu: bool, payload: bool, compass: bool = false) -> void:
	imu_node.visible = imu
	compass_node.visible = compass
	if load_node != null:
		load_node.visible = payload


func _process(delta: float) -> void:
	pivot.rotation.y += delta * _turn
