extends "res://academy/gorunum.gd"
## Robot Laboratuvarı'nın 3D görünümü: kapalı bir robotik salonu (lab_salon.glb: zemin, duvarlar,
## tavandaki ışıyan paneller), zemin işaretleri (başlangıç çizgisi, metre çizgileri ve sayıları,
## hedeflerin yol eşikleri ve uçlarında koniler), test alanının dışında duvar boyunca dizilen eşyalar
## (tezgâh, bilgisayar masaları, raflar, sunucu dolabı, şarj istasyonu, bariyerler, büyük ekran,
## kablo kanalı, yangın söndürücü) ve robotlar.
##
## Robotlar: kalabalık üç MultiMesh (gövde, uyluk, baldır; sade model LOD1), her robotun şeridi kendi
## renginde, gövdedeki LED yürürken yeşil, yerdeyken kırmızı (örnek başına özel veriyle); eğitimde
## düşen robot bir an yerde yatar. İzlenen robot ayrıntılı modelle (LOD0), IMU açıksa sırtında denge
## sensörü, yük varsa yükü; ayağı yere basınca küçük toz; genel ve başlangıç kamerasında altında sarı
## halka ve üstünde gittiği yol. Pozlar çekirdekten doğrudan gelir (aynı eksenler: x ileri, y yukarı,
## z robotun sağı; her gövdenin orijini merkezi). Bütün robotlar aynı yerden başlar: izlenen robotun
## çevresindeki, kameranın dibindeki ve görüş hattındaki kopyalar çizilmez. İtme olursa izlenen robota
## karşıdan bir top çarpar, itmenin yönünde ok ve parlama (kalabalıkta küçük parlama). Son deneme
## yürüyüşünün yolu (hayalet) yerde çizgi.
##
## Işık: tavandaki ışıyan armatürler ve pencereler (parlama), tepeden gölgeli ana ışık (salonun kabuğu
## gölge düşürmez), test alanının üstündeki armatürlerin altında gölgesiz spotlar; kalite düzeyine göre
## yansıma yoklaması, ekran uzayı yansımalar, ortam gölgesi, dolaylı ışık (ayarlar.gd).
## Kameralar: takip, yandan, robot gözü (ön kameralardan), genel, başlangıç çizgisi (sabit, izler ve
## yakınlaşır).
##
## Modeller tools/blender/robot_varliklari.py'den (robot_bilgi.json, lab_bilgi.json); bir model
## okunamazsa basit kutular ve kapsüller çizilir.

const UI := preload("res://academy/ui.gd")
const WorldView := preload("res://academy/world_view.gd")
const UcakView := preload("res://academy/ucak_view.gd")
const Ayarlar := preload("res://academy/ayarlar.gd")
const Atmosfer := preload("res://academy/atmosfer.gd")
const RobotCharts := preload("res://academy/robot_charts.gd")
const M := "res://assets/modeller/"
## Robot başına poz sayısı: 9 gövde × [x, y, z, qx, qy, qz, qw]
const POSE := 63
const CAM_NAMES := ["takip", "yandan", "robot gözü", "genel", "başlangıç çizgisi"]
const FALLEN_MAX := 20
const FALLEN_LIFE := 1.6
const HERO_TINT := Color("fb923c")
const CROWD_TINTS := [Color("38bdf8"), Color("a78bfa"), Color("34d399"), Color("f472b6"), Color("60a5fa"),
	Color("2dd4bf"), Color("c084fc"), Color("a3e635"), Color("22d3ee"), Color("818cf8")]
const LED_WALK := Color(0.25, 1.0, 0.45)
const LED_DOWN := Color(1.0, 0.12, 0.08)
## Yürüyüş alanı: robotlar x = 0'dan başlar, ~35 m yürür, ±12 m yana kayabilir
const AREA_X := Vector2(-3.0, 40.0)
const AREA_Z := 13.0

## Kalabalığın LED'i: rengi örnek başına özel veriden (yürürken yeşil, düşünce kırmızı)
const LED_SHADER := """
shader_type spatial;
uniform float energy = 5.0;
varying vec3 led;

void vertex() {
	led = INSTANCE_CUSTOM.rgb;
}

void fragment() {
	ALBEDO = led * 0.25;
	EMISSION = led * energy;
	ROUGHNESS = 0.3;
}
"""

static var _scene_cache := {}

var root3: Node3D
var cam: Camera3D
var env: Environment
var sun: DirectionalLight3D
var hall_root: Node3D
var mark_root: Node3D
var def: Dictionary = {}
var dusk := false
## robot_bilgi.json ve lab_bilgi.json
var info: Dictionary = {}
var lab_info: Dictionary = {}

## Kalabalık: gövde, uyluk, baldır
var mm_torso: MultiMeshInstance3D
var mm_thigh: MultiMeshInstance3D
var mm_shin: MultiMeshInstance3D
## İzlenen robot: gövde, sonra her bacakta uyluk ve baldır
var hero_parts: Array = []
var hero_led: StandardMaterial3D
var hero_imu: Node3D
var hero_load: Node3D
var hero_compass: Node3D
var hero_marker: MeshInstance3D
var hero_label: Label3D
var hero_hidden := false
var _imu_on := true
var _payload := 0.0
var _show_label := true
## Ön kameraların yeri ve bakışı (gövdeye göre)
var eye_tf := Transform3D(Basis.looking_at(Vector3(1, -0.25, 0).normalized(), Vector3.UP), Vector3(0.27, 0.02, 0))
var eye_fov := 70.0
var eye_near := 0.02
## Takip ve yan kamera: gövdenin yaw çerçevesinde konum ve bakılan nokta (robot_bilgi.json önerileri)
var chase_pos := Vector3(-1.6, 0.85, 0.35)
var chase_look := Vector3(0.6, -0.1, 0.0)
var chase_fov := 50.0
var side_pos := Vector3(0.1, 0.15, 2.1)
var side_look := Vector3(0.1, -0.12, 0.0)
var side_fov := 40.0
var fallen: Array = []
## İtmeler: izlenen robotta gövdeye çarpan top, itmenin yönünde ok ve parlama; kalabalıkta küçük
## parlama. [{node, kind, life, …}]
var pushes: Array = []
var _push_mat: StandardMaterial3D
var _ball_mat: StandardMaterial3D
var _flash_mat: StandardMaterial3D
## Ayak yere basınca küçük toz bulutu (yalnızca izlenen robotta, kameraya yakınsa)
var puffs: Array = []
var _puff_i := 0
var _feet_prev := -1
var _feet_sel := -1
var ghost_mi: MeshInstance3D
var ghost_mat: ShaderMaterial
var show_ghost := true
var plank_root: Node3D
var _planks_key := ""
## Ders planında robotların dersi (boşsa plan yok): yalnızca izlenen robotla aynı dersteki robotlar
## çizilir (tahtalar o dersin tahtaları), şeritleri dersin renginde
var crowd_lessons := PackedInt32Array()

## 0 takip, 1 yandan, 2 robot gözü, 3 genel, 4 başlangıç çizgisi
var cam_mode := 0
var _cam_ready := false
var _cam_pos := Vector3.ZERO
var _cam_look := Vector3.ZERO
var _cam_off := Vector3.ZERO
var _look_off := Vector3.ZERO
var _cam_fov := 50.0
var _dir := Vector3(1, 0, 0)
var _has_sel := false
var _sel_tf := Transform3D()
var _sel_index := -1
var _orbit := 0.0
var _over_x := 6.0
## Sabit boyutlu yazılar (izlenen robotun yolu, hedef tabelaları): kamera yakınlaşınca (dar görüş açısı)
## büyümesinler diye her karede görüş açısına göre ölçeklenir. [Label3D, temel piksel boyu]
var _fixed_labels: Array = []
var _dof_on: CameraAttributesPractical
var _dof_off: CameraAttributesPractical
var tripod := Vector3(-2.2, 2.1, -5.8)
## Hızlı ileri sürerken kamera yavaşça döner (görüntü donmuş görünmesin)
var drift := false
var _t := 0.0


func _init() -> void:
	make_viewport()
	root3 = Node3D.new()
	vp.add_child(root3)
	var we := WorldEnvironment.new()
	env = Environment.new()
	we.environment = env
	root3.add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	root3.add_child(sun)
	cam = Camera3D.new()
	cam.fov = 50
	cam.near = 0.05
	cam.far = 400
	cam.current = true
	root3.add_child(cam)
	hall_root = Node3D.new()
	root3.add_child(hall_root)
	mark_root = Node3D.new()
	root3.add_child(mark_root)
	plank_root = Node3D.new()
	root3.add_child(plank_root)
	info = _json(M + "robot_bilgi.json")
	lab_info = _json(M + "lab_bilgi.json")
	_make_robots()
	_make_fx()
	_dof_on = CameraAttributesPractical.new()
	_dof_on.dof_blur_far_enabled = true
	_dof_on.dof_blur_far_distance = 9.0
	_dof_on.dof_blur_far_transition = 9.0
	_dof_on.dof_blur_amount = 0.05
	_dof_off = CameraAttributesPractical.new()


# ------------------------------------------------------------------ yardımcılar

static func _json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}


static func _v3(a, fallback: Vector3 = Vector3.ZERO) -> Vector3:
	if a is Vector3:
		return a
	if a is Array and a.size() >= 3:
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return fallback


## glTF dosyasının bütün sahnesi (bütün ağlar, dönüşümleriyle); okunamazsa null. Dosya bir kez okunur,
## paketlenmiş sahne olarak saklanır (düğüm değil: çıkışta sızıntı kalmasın); her çağrı yeni bir kopya verir.
static func glb_scene(path: String) -> Node3D:
	if not _scene_cache.has(path):
		var ps: PackedScene = null
		if FileAccess.file_exists(path):
			var doc := GLTFDocument.new()
			var state := GLTFState.new()
			if doc.append_from_file(path, state) == OK:
				var n := doc.generate_scene(state)
				if n is Node3D:
					for mi in n.find_children("*", "MeshInstance3D", true, false):
						var mesh := (mi as MeshInstance3D).mesh
						if mesh != null:
							WorldView._mipmap_textures(mesh)
					_own(n, n)
					ps = PackedScene.new()
					if ps.pack(n) != OK:
						ps = null
				if n != null:
					n.free()
		_scene_cache[path] = ps
	var cached: PackedScene = _scene_cache[path]
	return cached.instantiate() as Node3D if cached != null else null


static func _own(node: Node, owner: Node) -> void:
	for c in node.get_children():
		c.owner = owner
		_own(c, owner)


static func _glow(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = "led"
	m.albedo_color = c * 0.3
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.roughness = 0.3
	return m


static func _paint(c: Color, rough: float = 0.35, name: String = "serit") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = name
	m.albedo_color = c
	m.roughness = rough
	m.metallic = 0.05
	m.clearcoat_enabled = true
	m.clearcoat = 0.4
	return m


## Bir ilkel ağı (kutu, kapsül…) dönüştürüp ağa bir yüzey olarak ekler; malzemenin adı `name`
static func _prim(out: ArrayMesh, prim: PrimitiveMesh, xf: Transform3D, name: String, c: Color, rough: float = 0.5, metal: float = 0.0) -> void:
	var arr := prim.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in v.size():
		v[i] = xf * v[i]
		nr[i] = (xf.basis * nr[i]).normalized()
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_TANGENT] = null
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := StandardMaterial3D.new()
	m.resource_name = name
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if name == "led":
		m.emission_enabled = true
		m.emission = LED_WALK
		m.emission_energy_multiplier = 4.0
	out.surface_set_material(out.get_surface_count() - 1, m)


static func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 12
	c.rings = 4
	return c


# ------------------------------------------------------------------ robotlar

## Model yoksa robotun parçaları: gövde kutusu (0,5 × 0,12 × 0,24 m; şerit, ön kameralar, LED),
## uyluk (kapsül, 0,18 m + uçlar) ve baldır (kapsül, ucunda lastik ayak). Malzeme adları modeldekilerle aynı.
static func fallback_part(kind: String) -> ArrayMesh:
	var m := ArrayMesh.new()
	match kind:
		"govde":
			_prim(m, _box(Vector3(0.5, 0.12, 0.24)), Transform3D.IDENTITY, "govde", Color(0.86, 0.88, 0.9), 0.45)
			_prim(m, _box(Vector3(0.36, 0.022, 0.246)), Transform3D(Basis(), Vector3(-0.02, 0.0, 0.0)), "serit", Color.WHITE, 0.35)
			_prim(m, _box(Vector3(0.02, 0.05, 0.15)), Transform3D(Basis(), Vector3(0.255, 0.0, 0.0)), "kamera", Color(0.04, 0.05, 0.06), 0.15)
			_prim(m, _box(Vector3(0.05, 0.012, 0.05)), Transform3D(Basis(), Vector3(0.17, 0.064, 0.0)), "led", LED_WALK, 0.3)
		"uyluk":
			_prim(m, _capsule(0.03, 0.24), Transform3D.IDENTITY, "metal", Color(0.42, 0.45, 0.5), 0.35, 0.6)
			_prim(m, _box(Vector3(0.07, 0.07, 0.07)), Transform3D(Basis(), Vector3(0, 0.09, 0)), "serit", Color.WHITE, 0.35)
		_:
			_prim(m, _capsule(0.025, 0.23), Transform3D.IDENTITY, "metal", Color(0.35, 0.37, 0.4), 0.35, 0.6)
			var foot := SphereMesh.new()
			foot.radius = 0.03
			foot.height = 0.06
			_prim(m, foot, Transform3D(Basis(), Vector3(0, -0.09, 0)), "kaucuk", Color(0.06, 0.06, 0.07), 0.9)
	return m


func _part_mesh(kind: String, lod: int) -> Mesh:
	var mesh := WorldView._glb_mesh(M + "robot_%s_lod%d.glb" % [kind, lod]) if FileAccess.file_exists(M + "robot_%s_lod%d.glb" % [kind, lod]) else null
	if mesh == null and lod == 1 and FileAccess.file_exists(M + "robot_%s_lod0.glb" % kind):
		mesh = WorldView._glb_mesh(M + "robot_%s_lod0.glb" % kind)
	return mesh if mesh != null else fallback_part(kind)


func _make_robots() -> void:
	var crowd_serit := StandardMaterial3D.new()
	crowd_serit.resource_name = "serit"
	crowd_serit.albedo_color = Color.WHITE
	crowd_serit.vertex_color_use_as_albedo = true
	crowd_serit.roughness = 0.38
	var led_sh := Shader.new()
	led_sh.code = LED_SHADER
	var crowd_led := ShaderMaterial.new()
	crowd_led.shader = led_sh
	# LED'in rengi örnek başına özel veriden: yalnızca gövdenin MultiMesh'inde özel veri var
	mm_torso = _mm(WorldView._variant(_part_mesh("govde", 1), {"serit": crowd_serit, "led": crowd_led}), true)
	mm_thigh = _mm(WorldView._variant(_part_mesh("uyluk", 1), {"serit": crowd_serit}), false)
	mm_shin = _mm(WorldView._variant(_part_mesh("baldir", 1), {"serit": crowd_serit}), false)
	# İzlenen robot
	hero_led = _glow(LED_WALK, 5.0)
	var hero_swaps := {"serit": _paint(HERO_TINT), "led": hero_led}
	var kinds := ["govde", "uyluk", "baldir", "uyluk", "baldir", "uyluk", "baldir", "uyluk", "baldir"]
	for k in 9:
		var mi := MeshInstance3D.new()
		mi.mesh = WorldView._variant(_part_mesh(kinds[k], 0), hero_swaps)
		mi.visible = false
		root3.add_child(mi)
		hero_parts.append(mi)
	# Eklentiler: IMU (sırtta) ve yük; yerleri robot_bilgi.json'daki bağlantı noktalarından
	var mounts: Dictionary = _mounts()
	hero_imu = glb_scene(M + "robot_imu.glb")
	if hero_imu == null:
		hero_imu = MeshInstance3D.new()
		var im := ArrayMesh.new()
		_prim(im, _box(Vector3(0.07, 0.03, 0.06)), Transform3D(Basis(), Vector3(0, 0.015, 0)), "govde", Color(0.15, 0.16, 0.18), 0.4)
		_prim(im, _box(Vector3(0.02, 0.006, 0.02)), Transform3D(Basis(), Vector3(0.02, 0.032, 0)), "led", LED_WALK, 0.3)
		(hero_imu as MeshInstance3D).mesh = im
	hero_imu.position = _v3(mounts.get("imu", null), Vector3(-0.03, 0.06, 0.0))
	_swap_in_scene(hero_imu, {"led": hero_led})
	(hero_parts[0] as Node3D).add_child(hero_imu)
	hero_load = glb_scene(M + "robot_yuk.glb")
	if hero_load == null:
		hero_load = MeshInstance3D.new()
		var lm := ArrayMesh.new()
		_prim(lm, _box(Vector3(0.26, 0.1, 0.2)), Transform3D(Basis(), Vector3(0, 0.05, 0)), "govde", Color(0.55, 0.42, 0.28), 0.8)
		(hero_load as MeshInstance3D).mesh = lm
	hero_load.position = _v3(mounts.get("yuk", null), Vector3(-0.04, 0.06, 0.0))
	hero_load.visible = false
	(hero_parts[0] as Node3D).add_child(hero_load)
	hero_compass = compass_node()
	hero_compass.visible = false
	(hero_parts[0] as Node3D).add_child(hero_compass)
	# Kamera önerileri (robot_bilgi.json "kameralar"): robotun gözü gövdeye bağlı; takip ve yan kamera
	# gövdenin yalnızca yaw dönüşüyle
	var ce = info.get("kameralar", {})
	if ce is Dictionary:
		var eye = ce.get("robot_gozu", null)
		if eye is Dictionary:
			var pos := _v3(eye.get("konum", null), eye_tf.origin)
			var fwd := _v3(eye.get("ileri", null), Vector3(1, -0.25, 0)).normalized()
			var upv := _v3(eye.get("yukari", null), Vector3.UP).normalized()
			eye_tf = Transform3D(Basis.looking_at(fwd, upv), pos)
			eye_fov = float(eye.get("fov_dikey", eye_fov))
			eye_near = float(eye.get("yakin_kirpma", eye_near))
		var tk = ce.get("takip", null)
		if tk is Dictionary:
			chase_pos = _v3(tk.get("konum", null), chase_pos)
			chase_look = _v3(tk.get("bakis_noktasi", null), chase_look)
			chase_fov = float(tk.get("fov_dikey", chase_fov))
		var yn = ce.get("yan", null)
		if yn is Dictionary:
			side_pos = _v3(yn.get("konum", null), side_pos)
			side_look = _v3(yn.get("bakis_noktasi", null), side_look)
			side_fov = float(yn.get("fov_dikey", side_fov))
	# Altında sarı halka ve üstünde gittiği yol
	hero_marker = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.5
	tm.rings = 40
	tm.ring_segments = 6
	hero_marker.mesh = tm
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.albedo_color = UI.STAR
	hero_marker.material_override = hm
	hero_marker.scale = Vector3(1.0, 0.04, 1.0)
	hero_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hero_marker.visible = false
	root3.add_child(hero_marker)
	hero_label = Label3D.new()
	hero_label.font = UI.bold()
	hero_label.font_size = 56
	hero_label.fixed_size = true
	hero_label.pixel_size = 0.00055
	hero_label.outline_size = 12
	hero_label.outline_modulate = Color(0.04, 0.06, 0.09, 0.9)
	hero_label.modulate = Color(1.0, 0.85, 0.55)
	hero_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hero_label.no_depth_test = true
	hero_label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hero_label.visible = false
	root3.add_child(hero_label)
	_fixed_labels.append([hero_label, 0.00055])


## Bir glTF sahnesindeki ağların adı verilen malzemelerini değiştirir (ör. IMU'nun LED'i izlenen robotun
## LED'iyle birlikte yanıp söner)
static func _swap_in_scene(node: Node, swaps: Dictionary) -> void:
	var list: Array = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		list.append(node)
	for mi in list:
		var g := mi as MeshInstance3D
		if g.mesh == null:
			continue
		for k in g.mesh.get_surface_count():
			var m := g.mesh.surface_get_material(k)
			if m != null and swaps.has(m.resource_name):
				g.set_surface_override_material(k, swaps[m.resource_name])


## Eklentilerin bağlantı noktaları (gövdeye göre; robot_bilgi.json "ekler"): {"imu": [x, y, z], "yuk": [x, y, z]}
func _mounts() -> Dictionary:
	var out := {}
	var ek = info.get("ekler", {})
	if ek is Dictionary:
		for k in ["imu", "yuk"]:
			var d = ek.get(k, null)
			if d is Dictionary and d.get("govdede_konum", null) is Array:
				out[k] = d["govdede_konum"]
	return out


func _mm(mesh: Mesh, custom: bool) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = 0
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root3.add_child(mi)
	return mi


func _make_fx() -> void:
	ghost_mat = UcakView.line_mat(Color(0.49, 0.83, 0.99, 0.8), 1.3, 0.014, 1.6, 0.0)
	ghost_mi = MeshInstance3D.new()
	ghost_mi.material_override = ghost_mat
	ghost_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost_mi.extra_cull_margin = 40.0
	root3.add_child(ghost_mi)
	if Ayarlar.level() >= 1:
		for k in 6:
			puffs.append(_dust())
	_push_mat = StandardMaterial3D.new()
	_push_mat.albedo_color = Color(1.0, 0.35, 0.2)
	_push_mat.emission_enabled = true
	_push_mat.emission = Color(1.0, 0.35, 0.2)
	_push_mat.emission_energy_multiplier = 2.5
	_push_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_push_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ball_mat = StandardMaterial3D.new()
	_ball_mat.albedo_color = Color(0.95, 0.45, 0.15)
	_ball_mat.roughness = 0.45
	_ball_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_mat = StandardMaterial3D.new()
	_flash_mat.albedo_color = Color(1.0, 0.85, 0.5, 0.6)
	_flash_mat.emission_enabled = true
	_flash_mat.emission = Color(1.0, 0.7, 0.35)
	_flash_mat.emission_energy_multiplier = 3.0
	_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


## İtme: `at` gövdenin merkezi, `impulse` itmenin vektörü (N·s; sıfırsa yalnızca parlama). İzlenen
## robotta (`hero`) gövdeye karşı taraftan çarpan bir top, itmenin yönünü gösteren ok ve parlama;
## kalabalıkta yalnızca küçük parlama (çok uzaksa ya da gizliyse hiçbiri).
func push_fx(at: Vector3, impulse: Vector3, hero: bool) -> void:
	if not hero:
		if _hidden(at) or at.distance_to(cam.global_position) > 14.0 or pushes.size() > 24:
			return
		_add_push("flash", at, Vector3.ZERO, 0.0, 0.18)
		return
	var mag := impulse.length()
	var d := impulse / mag if mag > 0.01 else Vector3.ZERO
	if d != Vector3.ZERO:
		_add_push("ball", at, d, mag, 0.06)
		_add_push("arrow", at, d, mag, 0.0)
	_add_push("flash", at - d * 0.16, d, mag, 0.32)


func _add_push(kind: String, at: Vector3, d: Vector3, mag: float, size: float) -> void:
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match kind:
		"ball":
			var sm := SphereMesh.new()
			sm.radius = size
			sm.height = size * 2.0
			mi.mesh = sm
			mi.material_override = _ball_mat.duplicate()
		"arrow":
			# Ok: gövdeye karşı taraftan, itmenin yönünde; boyu itmeyle büyür (5–25 N·s → 0,35–0,8 m)
			var length := clampf(0.25 + mag * 0.022, 0.3, 0.85)
			var am := ArrayMesh.new()
			var shaft := CylinderMesh.new()
			shaft.top_radius = 0.018
			shaft.bottom_radius = 0.018
			shaft.height = length - 0.12
			shaft.radial_segments = 10
			_prim(am, shaft, Transform3D(Basis(), Vector3(0, (length - 0.12) * 0.5, 0)), "ok", Color(1, 0.35, 0.2), 0.5)
			var head := CylinderMesh.new()
			head.top_radius = 0.0
			head.bottom_radius = 0.05
			head.height = 0.12
			head.radial_segments = 12
			_prim(am, head, Transform3D(Basis(), Vector3(0, length - 0.06, 0)), "ok", Color(1, 0.35, 0.2), 0.5)
			mi.mesh = am
			mi.material_override = _push_mat.duplicate()
			# Ağın +Y'si itmenin yönüne; ucu gövdenin 0,16 m önünde
			var y := d
			var x := y.cross(Vector3.UP)
			if x.length() < 0.05:
				x = y.cross(Vector3.RIGHT)
			x = x.normalized()
			var b := Basis(x, y, x.cross(y).normalized())
			mi.transform = Transform3D(b, at - d * (0.16 + length))
		_:
			var fm := SphereMesh.new()
			fm.radius = 1.0
			fm.height = 2.0
			fm.radial_segments = 16
			fm.rings = 8
			mi.mesh = fm
			mi.material_override = _flash_mat.duplicate()
			mi.scale = Vector3.ONE * size * 0.2
	root3.add_child(mi)
	if kind != "arrow":
		mi.position = at
	pushes.append({"node": mi, "kind": kind, "life": 0.0, "at": at, "d": d, "size": size})


## İtme efektlerinin canlandırılması (simülasyon zamanıyla: duraklatınca durur)
func _update_pushes(sim_dt: float) -> void:
	if pushes.is_empty():
		return
	var keep: Array = []
	for e in pushes:
		e["life"] = float(e["life"]) + sim_dt
		var t := float(e["life"])
		var mi: MeshInstance3D = e["node"]
		var at: Vector3 = e["at"]
		var d: Vector3 = e["d"]
		var size := float(e["size"])
		var done := false
		match String(e["kind"]):
			"ball":
				# 0,1 sn'de 1,2 m'den gövdeye uçar, sonra geri seker ve söner
				if t < 0.1:
					mi.position = at - d * lerpf(1.2, 0.18, t / 0.1)
				else:
					mi.position = at - d * (0.18 + (t - 0.1) * 1.2) + Vector3(0, -(t - 0.1) * (t - 0.1) * 4.0, 0)
					(mi.material_override as StandardMaterial3D).albedo_color.a = clampf(1.0 - (t - 0.1) / 0.5, 0.0, 1.0)
				done = t > 0.6
			"arrow":
				(mi.material_override as StandardMaterial3D).albedo_color.a = clampf(1.0 - (t - 0.35) / 0.45, 0.0, 1.0)
				done = t > 0.8
			_:
				var k := clampf(t / 0.3, 0.0, 1.0)
				mi.scale = Vector3.ONE * size * lerpf(0.2, 1.0, k)
				(mi.material_override as StandardMaterial3D).albedo_color.a = 0.6 * (1.0 - k)
				done = t > 0.3
		if done:
			mi.queue_free()
		else:
			keep.append(e)
	pushes = keep


func clear_pushes() -> void:
	for e in pushes:
		(e["node"] as Node).queue_free()
	pushes.clear()


## Tek seferlik küçük toz bulutu (dünya ekseninde)
func _dust() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 10
	p.lifetime = 0.7
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.9
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-1, -0.2, -1), Vector3(2, 1, 2))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 80.0
	pm.initial_velocity_min = 0.08
	pm.initial_velocity_max = 0.3
	pm.gravity = Vector3(0, -0.05, 0)
	pm.damping_min = 0.5
	pm.damping_max = 1.0
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.03
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 0.4))
	sc.add_point(Vector2(1.0, 1.5))
	var sct := CurveTexture.new()
	sct.curve = sc
	pm.scale_curve = sct
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	grad.colors = PackedColorArray([Color(0.75, 0.74, 0.72, 0.0), Color(0.75, 0.74, 0.72, 0.28), Color(0.75, 0.74, 0.72, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var soft := GradientTexture2D.new()
	var g2 := Gradient.new()
	g2.set_color(0, Color(1, 1, 1, 1))
	g2.set_color(1, Color(1, 1, 1, 0))
	soft.gradient = g2
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	m.albedo_texture = soft
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root3.add_child(p)
	return p


## İzlenen robotun yere yeni basan ayakları (durumdaki ayak bitleri 0'dan 1'e) toz kaldırır
func _feet_fx(bits: int, sel: int, cur: PackedFloat32Array, sim_dt: float) -> void:
	if puffs.is_empty() or sel != _feet_sel:
		_feet_sel = sel
		_feet_prev = bits
		return
	if sim_dt <= 0.0 or _feet_prev < 0:
		_feet_prev = bits
		return
	var landed := bits & ~_feet_prev
	_feet_prev = bits
	if landed == 0 or _sel_tf.origin.distance_to(cam.global_position) > 7.0:
		return
	for leg in 4:
		if landed & (1 << leg) == 0:
			continue
		var tf := RobotCharts.Yardim.body_tf(cur, sel * POSE + 14 + leg * 14)
		var foot := tf.origin - tf.basis.y.normalized() * 0.09
		var p: GPUParticles3D = puffs[_puff_i % puffs.size()]
		_puff_i += 1
		p.global_position = Vector3(foot.x, 0.02, foot.z)
		p.restart()
		p.emitting = true


# ------------------------------------------------------------------ kurulum

## Seviyenin laboratuvarını kurar: salon, ışıklar, zemin işaretleri, hedef çizgileri, eşyalar
func build(d: Dictionary) -> void:
	def = d
	for ch in hall_root.get_children():
		ch.queue_free()
	for ch in mark_root.get_children():
		ch.queue_free()
	_fixed_labels = [[hero_label, 0.00055]]
	fallen.clear()
	hero_hidden = false
	dusk = String(d.get("look", "")) == "gun_batimi"
	_apply_light()
	if not _build_hall_glb():
		_build_hall_fallback()
	_build_markings()
	_build_goals()
	_build_props()
	_cam_ready = false


## Salonun ışığı ve ortamı (kalite düzeyine göre)
func _apply_light() -> void:
	var q := Ayarlar.level()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.11, 0.12, 0.14)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.74, 0.7) if dusk else Color(0.74, 0.8, 0.88)
	env.ambient_light_energy = 0.66 if dusk else 0.75
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.ssao_enabled = q >= 1
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.6
	env.ssao_power = 1.3
	env.ssil_enabled = Ayarlar.ssil()
	env.ssil_radius = 2.0
	env.ssil_intensity = 0.6
	env.ssr_enabled = Ayarlar.ssr()
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.15
	env.ssr_fade_out = 2.0
	env.ssr_depth_tolerance = 0.2
	env.sdfgi_enabled = Ayarlar.sdfgi()
	if env.sdfgi_enabled:
		env.sdfgi_use_occlusion = true
		env.sdfgi_cascades = 3
		env.sdfgi_min_cell_size = 0.1
		env.sdfgi_energy = 0.8
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = false
	env.volumetric_fog_enabled = false
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 1.05
	# Ana ışık: tepeden (gün batımında yüksek pencerelerden alçak, sıcak)
	if dusk:
		sun.rotation_degrees = Vector3(-38, -62, 0)
		sun.light_color = Color(1.0, 0.8, 0.6)
		sun.light_energy = 1.25
	else:
		sun.rotation_degrees = Vector3(-68, -35, 0)
		sun.light_color = Color(1.0, 0.98, 0.94)
		sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.shadow_opacity = 0.85
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q < 2 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = [22.0, 32.0, 45.0, 60.0][q]
	sun.directional_shadow_blend_splits = q >= 2
	sun.light_angular_distance = 1.5 if Ayarlar.soft_shadows() else 0.0
	vp.msaa_3d = Ayarlar.msaa()
	vp.use_taa = Ayarlar.taa()
	vp.use_debanding = q >= 2


## Salonun sınırları: [x0, x1, z0, z1, yükseklik] (lab_bilgi.json'da salonun sınır kutusu; yoksa varsayılan)
func _hall_bounds() -> Array:
	var out := [-12.0, 48.0, -18.0, 18.0, 9.0]
	var s = lab_info.get("salon", {})
	if s is Dictionary:
		var ic = s.get("ic_sinirlar", null)
		if ic is Dictionary and ic.get("x", null) is Array and ic.get("z", null) is Array:
			out = [float(ic["x"][0]), float(ic["x"][1]), float(ic["z"][0]), float(ic["z"][1]), out[4]]
			if ic.get("y", null) is Array:
				out[4] = float(ic["y"][1])
		elif s.get("sinir_kutusu", null) is Dictionary:
			var mn = s["sinir_kutusu"].get("min", null)
			var mx = s["sinir_kutusu"].get("max", null)
			if mn is Array and mx is Array and mn.size() >= 3 and mx.size() >= 3:
				out = [float(mn[0]), float(mx[0]), float(mn[2]), float(mx[2]), float(mx[1])]
	return out


func _build_hall_glb() -> bool:
	var hall := glb_scene(M + "lab_salon.glb")
	if hall == null:
		return false
	hall_root.add_child(hall)
	# Salonun kabuğu gölge düşürmez: çatı ve duvarlar tepeden gelen ana ışığı kesmesin (iç mekân hilesi);
	# gölgeyi robotlar ve eşyalar düşürür
	for mi in hall.find_children("*", "MeshInstance3D", true, false):
		var g := mi as MeshInstance3D
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var marks := glb_scene(M + "lab_zemin_isaretleri.glb")
	if marks != null:
		marks.set_meta("glb", true)
		mark_root.add_child(marks)
		for mi in marks.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_lights()
	return true


## Model yoksa salon: cilalı beton zemin, sıvalı duvarlar, çelik kolonlar, tavanda ışıyan panel sıraları
func _build_hall_fallback() -> void:
	var b := _hall_bounds()
	var x0: float = b[0]
	var x1: float = b[1]
	var z0: float = b[2]
	var z1: float = b[3]
	var hh: float = b[4]
	var floor_mat: BaseMaterial3D = WorldView._pbr("concrete_floor_02", "1k", 0.25, Color(0.78, 0.79, 0.8), Color(0.55, 0.56, 0.58))
	floor_mat.roughness = 0.45
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(x1 - x0, z1 - z0)
	fl.mesh = pm
	fl.material_override = floor_mat
	fl.position = Vector3((x0 + x1) * 0.5, 0.0, (z0 + z1) * 0.5)
	fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hall_root.add_child(fl)
	# Test alanı: biraz daha koyu, epoksi kaplı şerit
	var lane := MeshInstance3D.new()
	var lp := PlaneMesh.new()
	lp.size = Vector2(AREA_X.y - AREA_X.x, AREA_Z * 2.0)
	lane.mesh = lp
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.36, 0.4, 0.45)
	lmat.roughness = 0.32
	lane.material_override = lmat
	lane.position = Vector3((AREA_X.x + AREA_X.y) * 0.5, 0.002, 0.0)
	lane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hall_root.add_child(lane)
	var wall_mat: BaseMaterial3D = WorldView._pbr("painted_plaster_wall", "1k", 0.3, Color(0.86, 0.87, 0.88), Color(0.8, 0.81, 0.82))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Color.WHITE
	WorldView._add_box(st, Vector3((x0 + x1) * 0.5, hh * 0.5, z0 - 0.15), Vector3(x1 - x0 + 0.6, hh, 0.3), c)
	WorldView._add_box(st, Vector3((x0 + x1) * 0.5, hh * 0.5, z1 + 0.15), Vector3(x1 - x0 + 0.6, hh, 0.3), c)
	WorldView._add_box(st, Vector3(x0 - 0.15, hh * 0.5, (z0 + z1) * 0.5), Vector3(0.3, hh, z1 - z0), c)
	WorldView._add_box(st, Vector3(x1 + 0.15, hh * 0.5, (z0 + z1) * 0.5), Vector3(0.3, hh, z1 - z0), c)
	var walls := MeshInstance3D.new()
	walls.mesh = st.commit()
	walls.material_override = wall_mat
	walls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hall_root.add_child(walls)
	# Duvar dibi şeridi ve kolonlar
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steel := Color(0.3, 0.33, 0.37)
	var x := x0 + 4.0
	while x < x1 - 1.0:
		for z in [z0 + 0.25, z1 - 0.25]:
			WorldView._add_box(st2, Vector3(x, hh * 0.5, z), Vector3(0.4, hh, 0.4), steel)
		WorldView._add_box(st2, Vector3(x, hh - 0.35, 0.0), Vector3(0.3, 0.5, z1 - z0), steel)
		x += 8.0
	for z in [z0 + 0.04, z1 - 0.04]:
		WorldView._add_box(st2, Vector3((x0 + x1) * 0.5, 0.06, z), Vector3(x1 - x0, 0.12, 0.08), Color(0.2, 0.22, 0.25))
	var cols := MeshInstance3D.new()
	cols.mesh = st2.commit()
	cols.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cm := StandardMaterial3D.new()
	cm.vertex_color_use_as_albedo = true
	cm.roughness = 0.45
	cm.metallic = 0.5
	cols.material_override = cm
	hall_root.add_child(cols)
	# Tavan ve ışıyan paneller
	var ceil := MeshInstance3D.new()
	var cp := PlaneMesh.new()
	cp.size = Vector2(x1 - x0, z1 - z0)
	cp.flip_faces = true
	ceil.mesh = cp
	var ceil_mat := StandardMaterial3D.new()
	ceil_mat.albedo_color = Color(0.5, 0.52, 0.55)
	ceil_mat.roughness = 0.9
	ceil.material_override = ceil_mat
	ceil.position = Vector3((x0 + x1) * 0.5, hh, (z0 + z1) * 0.5)
	ceil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hall_root.add_child(ceil)
	var panel := _glow(Color(1.0, 0.98, 0.94), 3.2)
	panel.resource_name = "panel"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _box(Vector3(1.34, 0.06, 0.26))
	var tfs: Array = []
	for lamp: Vector3 in _lamps():
		tfs.append(Transform3D(Basis(), lamp + Vector3(0, 0.03, 0)))
	mm.instance_count = tfs.size()
	for i in tfs.size():
		mm.set_instance_transform(i, tfs[i])
	var pmi := MultiMeshInstance3D.new()
	pmi.multimesh = mm
	pmi.material_override = panel
	pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hall_root.add_child(pmi)
	# Yüksek pencereler (gün batımında sıcak ışık)
	var win := _glow(Color(1.0, 0.82, 0.6) if dusk else Color(0.78, 0.88, 1.0), 1.6 if dusk else 1.1)
	var wmm := MultiMesh.new()
	wmm.transform_format = MultiMesh.TRANSFORM_3D
	wmm.mesh = _box(Vector3(5.0, 1.6, 0.05))
	var wtf: Array = []
	var wx := x0 + 8.0
	while wx < x1 - 4.0:
		wtf.append(Transform3D(Basis(), Vector3(wx, hh - 1.9, z0 + 0.02)))
		wtf.append(Transform3D(Basis(), Vector3(wx, hh - 1.9, z1 - 0.02)))
		wx += 8.0
	wmm.instance_count = wtf.size()
	for i in wtf.size():
		wmm.set_instance_transform(i, wtf[i])
	var wmi := MultiMeshInstance3D.new()
	wmi.multimesh = wmm
	wmi.material_override = win
	wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hall_root.add_child(wmi)
	_add_lights()


## Asma armatürlerin yerleri: lab_bilgi.json'dan, yoksa salonun armatür ızgarası (x −9…45 her 6 m,
## z ±3,5 ve ±10,5, 6,9 m yükseklikte)
func _lamps() -> Array:
	var out: Array = []
	var ls = null
	var sl = lab_info.get("salon", {})
	if sl is Dictionary and sl.get("tavan_lambalari", null) is Dictionary:
		ls = sl["tavan_lambalari"].get("isik_yuzeyi_merkezleri", null)
	if ls is Array:
		for e in ls:
			var p := _v3(e.get("konum", null) if e is Dictionary else e, Vector3.INF)
			if p != Vector3.INF:
				out.append(p)
	if out.is_empty():
		for k in 10:
			for z in [-10.5, -3.5, 3.5, 10.5]:
				out.append(Vector3(-9.0 + 6.0 * k, 6.9, z))
	return out


## Test alanının üstündeki armatürlerin altında gerçek ışıklar (gölgesiz spotlar) ve salonun yansıma
## yoklaması (kalite düzeyine göre)
func _add_lights() -> void:
	var q := Ayarlar.level()
	var b := _hall_bounds()
	var hh: float = b[4]
	if q >= 1:
		var n := 0
		for p: Vector3 in _lamps():
			if p.x < -1.0 or p.x > AREA_X.y or absf(p.z) > 5.0:
				continue
			n += 1
			# Orta kalitede armatürlerin yarısı
			if q == 1 and n % 2 == 0:
				continue
			var sp := SpotLight3D.new()
			sp.position = p - Vector3(0, 0.05, 0)
			sp.rotation_degrees = Vector3(-90, 0, 0)
			sp.spot_range = p.y + 3.0
			sp.spot_angle = 58.0
			sp.spot_attenuation = 0.9
			sp.light_energy = 1.3 if q >= 2 else 2.2
			sp.light_color = Color(1.0, 0.93, 0.84) if dusk else Color(1.0, 0.98, 0.95)
			sp.shadow_enabled = false
			hall_root.add_child(sp)
	if q >= 2:
		var probe := ReflectionProbe.new()
		probe.size = Vector3(b[1] - b[0], hh, b[3] - b[2])
		probe.position = Vector3((b[0] + b[1]) * 0.5, hh * 0.5, (b[2] + b[3]) * 0.5)
		probe.origin_offset = Vector3(-probe.position.x + 10.0, 1.5 - probe.position.y, -probe.position.z)
		probe.box_projection = true
		probe.interior = true
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		probe.intensity = 0.8
		probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		hall_root.add_child(probe)


## Zemin işaretleri: modeldekiler yoksa başlangıç çizgisi ve metre çizgileri; sayılar her zaman
func _build_markings() -> void:
	var have_glb := false
	for c in mark_root.get_children():
		if c.has_meta("glb"):
			have_glb = true
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.93, 0.94, 0.95)
	paint.roughness = 0.55
	if not have_glb:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# Başlangıç çizgisi (dama desenli), her metrede ince, her 5 m'de kalın çizgi
		var k := 0
		var z := -6.0
		while z < 6.0:
			var col := Color(0.95, 0.95, 0.95) if k % 2 == 0 else Color(0.08, 0.08, 0.09)
			WorldView._add_box(st, Vector3(-0.1, 0.004, z + 0.25), Vector3(0.2, 0.004, 0.5), col)
			WorldView._add_box(st, Vector3(0.1, 0.004, z + 0.25), Vector3(0.2, 0.004, 0.5), Color(0.08, 0.08, 0.09) if k % 2 == 0 else Color(0.95, 0.95, 0.95))
			z += 0.5
			k += 1
		for m in range(1, 36):
			var big := m % 5 == 0
			var half := 6.0 if big else 3.0
			WorldView._add_box(st, Vector3(m, 0.004, 0.0), Vector3(0.06 if big else 0.03, 0.004, half * 2.0), Color(0.88, 0.9, 0.92) if big else Color(0.7, 0.73, 0.76))
		# Kenar şeritleri (sarı-siyah değil, sade sarı): test alanının sınırı
		for zz in [-AREA_Z, AREA_Z]:
			WorldView._add_box(st, Vector3((AREA_X.x + AREA_X.y) * 0.5, 0.004, zz), Vector3(AREA_X.y - AREA_X.x, 0.004, 0.08), Color(0.95, 0.75, 0.15))
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var vm := StandardMaterial3D.new()
		vm.vertex_color_use_as_albedo = true
		vm.roughness = 0.55
		mi.material_override = vm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark_root.add_child(mi)
	# Metre sayıları: zemine yatık, takip kamerasından okunur yönde (yazının üstü ileri). Zemin işaretleri
	# modelinde 5 m'nin katları yazılı; o zaman yalnızca aradaki metreler yazılır.
	var flat := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
	for m in range(1, 36):
		var big := m % 5 == 0
		if big and have_glb:
			continue
		for side in ([-1.0, 1.0] if big else [-1.0]):
			var lab := Label3D.new()
			lab.text = "%d m" % m if big else str(m)
			lab.font = UI.bold()
			lab.font_size = 96 if big else 64
			lab.pixel_size = 0.004 if big else 0.0032
			lab.modulate = Color(0.95, 0.96, 0.97, 0.9) if big else Color(0.85, 0.88, 0.9, 0.75)
			lab.outline_size = 0
			lab.double_sided = false
			lab.shaded = true
			lab.transform = Transform3D(flat, Vector3(m - 0.32, 0.006, side * (6.9 if big else 3.5)))
			lab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mark_root.add_child(lab)


## Hedeflerin yol eşikleri: zeminde sarı kesik çizgi, iki ucunda koni ve yıldızlı tabela
func _build_goals() -> void:
	var gm := StandardMaterial3D.new()
	gm.albedo_color = UI.STAR
	gm.emission_enabled = true
	gm.emission = UI.STAR
	gm.emission_energy_multiplier = 0.6
	gm.roughness = 0.5
	var cone := WorldView._glb_mesh(M + "lab_koni.glb") if FileAccess.file_exists(M + "lab_koni.glb") else null
	for g in RobotCharts.distance_goals(def.get("goals", {})):
		var gx := float(g[1])
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var z := -6.0
		while z < 6.0:
			WorldView._add_box(st, Vector3(gx, 0.006, z + 0.3), Vector3(0.1, 0.004, 0.45), Color.WHITE)
			z += 0.75
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = gm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark_root.add_child(mi)
		for side in [-1.0, 1.0]:
			var p := Vector3(gx, 0.0, side * 6.4)
			var cn := MeshInstance3D.new()
			if cone != null:
				cn.mesh = cone
			else:
				var cy := CylinderMesh.new()
				cy.top_radius = 0.02
				cy.bottom_radius = 0.16
				cy.height = 0.45
				cn.mesh = cy
				var om := StandardMaterial3D.new()
				om.albedo_color = Color(1.0, 0.45, 0.1)
				om.roughness = 0.6
				cn.material_override = om
				p.y = 0.225
			cn.position = p
			mark_root.add_child(cn)
			var lab := Label3D.new()
			lab.text = "★".repeat(int(g[0])) + "  %s m" % UI.num(gx, 0)
			lab.font = UI.bold()
			lab.font_size = 48
			lab.fixed_size = true
			lab.pixel_size = 0.00045
			_fixed_labels.append([lab, 0.00045])
			lab.outline_size = 12
			lab.outline_modulate = Color(0.05, 0.06, 0.08, 0.9)
			lab.modulate = UI.STAR
			lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lab.position = Vector3(gx, 0.85, side * 6.4)
			lab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mark_root.add_child(lab)


## Eşyalar duvar boyunca, test alanının dışında: lab_bilgi.json'daki önerilen yerler; yoksa varsayılan
## yerleşim. Her eşya modeli yoksa basit kutu.
func _build_props() -> void:
	var places: Array = []
	var pl = lab_info.get("yerlesim_onerisi", [])
	if pl is Array:
		for e in pl:
			if e is Dictionary:
				var name := String(e.get("dosya", e.get("model", ""))).get_basename()
				var pos := _v3(e.get("konum", null), Vector3.INF)
				if name == "" or pos == Vector3.INF:
					continue
				places.append([name, pos, _yaw_of(e)])
	if places.is_empty():
		places = _default_places()
	# Model yoksa kutu: ölçüler (derinlik x, yükseklik, genişlik z); modellerin önü +X'e bakar
	var sizes := {"lab_tezgah": Vector3(0.8, 0.92, 2.0), "lab_bilgisayar_masasi": Vector3(0.8, 0.75, 1.6),
		"lab_raf": Vector3(0.5, 2.0, 2.0), "lab_sunucu": Vector3(1.0, 2.0, 0.6), "lab_sarj_istasyonu": Vector3(0.6, 0.5, 0.8),
		"lab_bariyer": Vector3(0.4, 1.0, 2.0), "lab_koni": Vector3(0.3, 0.45, 0.3), "lab_buyuk_ekran": Vector3(0.12, 1.9, 3.2),
		"lab_kablo_kanali": Vector3(3.0, 0.05, 0.3), "lab_yangin_sondurucu": Vector3(0.2, 0.6, 0.2)}
	var tints := {"lab_tezgah": Color(0.55, 0.57, 0.6), "lab_bilgisayar_masasi": Color(0.4, 0.42, 0.46), "lab_raf": Color(0.3, 0.33, 0.38),
		"lab_sunucu": Color(0.12, 0.13, 0.15), "lab_sarj_istasyonu": Color(0.2, 0.55, 0.35), "lab_bariyer": Color(0.95, 0.75, 0.15),
		"lab_koni": Color(1.0, 0.45, 0.1), "lab_buyuk_ekran": Color(0.05, 0.06, 0.08), "lab_kablo_kanali": Color(0.2, 0.2, 0.22),
		"lab_yangin_sondurucu": Color(0.8, 0.1, 0.08)}
	for p in places:
		var name: String = p[0]
		var node: Node3D = glb_scene(M + name + ".glb")
		if node == null:
			var sz: Vector3 = sizes.get(name, Vector3(1, 1, 1))
			var mi := MeshInstance3D.new()
			mi.mesh = _box(sz)
			mi.material_override = WorldView._mat(tints.get(name, Color(0.5, 0.5, 0.5)), 0.6)
			mi.position.y = sz.y * 0.5
			node = Node3D.new()
			node.add_child(mi)
		node.position = p[1]
		node.rotation.y = float(p[2])
		hall_root.add_child(node)


## Yerleşim önerisindeki dönüş (y ekseni çevresinde, radyan): derece ya da radyan alanı, ya da bakış yönü
static func _yaw_of(e: Dictionary) -> float:
	for k in ["donus_y_derece", "yaw_derece", "donus_derece", "yon_derece"]:
		if e.has(k):
			return deg_to_rad(float(e[k]))
	for k in ["donus_y", "yaw", "donus_y_rad", "yaw_rad"]:
		if e.has(k) and not e[k] is Array:
			return float(e[k])
	var d = e.get("donus", e.get("bakis", e.get("yon", null)))
	if d is Array and d.size() >= 3:
		# Modelin önü (+Z) bu yöne bakar
		return atan2(float(d[0]), float(d[2]))
	if d != null and not d is Array:
		return deg_to_rad(float(d))
	return 0.0


## Varsayılan eşya yerleşimi (salonun sınırlarına göre): [ad, konum, yön (rad)]. Modellerin önü +X'e
## bakar: sol duvardakiler (−Z) −90° döner (önü salona, +Z'ye), sağ duvardakiler +90°.
func _default_places() -> Array:
	var b := _hall_bounds()
	var x0: float = b[0]
	var x1: float = b[1]
	var z0: float = b[2]
	var z1: float = b[3]
	var out: Array = []
	var face_in_left := -PI * 0.5
	var face_in_right := PI * 0.5
	# Sol duvar (−Z): tezgâhlar ve bilgisayar masaları, önleri salona dönük
	var x := -9.0
	for name in ["lab_tezgah", "lab_bilgisayar_masasi", "lab_bilgisayar_masasi", "lab_tezgah", "lab_raf", "lab_raf", "lab_tezgah", "lab_bilgisayar_masasi"]:
		out.append([name, Vector3(x, 0, z0 + 1.4), face_in_left])
		x += 6.5
	# Sağ duvar (+Z): raflar, sunucu dolapları, şarj istasyonları
	x = -8.0
	for name in ["lab_sunucu", "lab_sunucu", "lab_raf", "lab_sarj_istasyonu", "lab_sarj_istasyonu", "lab_raf", "lab_tezgah", "lab_raf"]:
		out.append([name, Vector3(x, 0, z1 - 1.2), face_in_right])
		x += 6.5
	out.append(["lab_yangin_sondurucu", Vector3(4.0, 0, z0 + 0.35), face_in_left])
	out.append(["lab_yangin_sondurucu", Vector3(30.0, 0, z1 - 0.35), face_in_right])
	# Başlangıcın gerisinde büyük ekran (önü +X: robotlara bakar); sonun ötesinde bariyerler
	out.append(["lab_buyuk_ekran", Vector3(x0 + 1.5, 0.0, 0.0), 0.0])
	for z in [-6.0, -3.0, 0.0, 3.0, 6.0]:
		out.append(["lab_bariyer", Vector3(AREA_X.y + 3.0, 0, z), PI])
	out.append(["lab_kablo_kanali", Vector3(-6.0, 0, -14.0), 0.0])
	out.append(["lab_kablo_kanali", Vector3(x1 - 6.0, 0, 14.0), 0.0])
	return out


# ------------------------------------------------------------------ seçenekler, hayalet, tahtalar

## İzlenen robotun eklentileri: IMU modülü (açıksa), sırtındaki yük (kg) ve pusula
func set_robot_options(imu: bool, payload_kg: float, compass: bool = false) -> void:
	hero_compass.visible = compass
	_imu_on = imu
	_payload = payload_kg
	hero_imu.visible = imu
	hero_load.visible = payload_kg > 0.01


## Pusula modülü: gövdenin arkasında, kısa direğin ucunda (drone'lardaki gibi, motorların
## mıknatıslarından uzak dursun diye); üstündeki ok robotun önünü gösterir
static func compass_node() -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(-0.19, 0.06, 0.0)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.13, 0.14, 0.16)
	dark.roughness = 0.45
	var mark := StandardMaterial3D.new()
	mark.albedo_color = Color(1.0, 0.55, 0.15)
	mark.emission_enabled = true
	mark.emission = Color(1.0, 0.45, 0.1)
	mark.emission_energy_multiplier = 0.8
	# [yarıçap, boy, merkezin yüksekliği]
	for part in [[0.0045, 0.055, 0.0275], [0.012, 0.004, 0.002], [0.026, 0.014, 0.062]]:
		var cm := CylinderMesh.new()
		cm.top_radius = part[0]
		cm.bottom_radius = part[0]
		cm.height = part[1]
		cm.radial_segments = 24
		cm.rings = 1
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		mi.material_override = dark
		mi.position = Vector3(0, part[2], 0)
		n.add_child(mi)
	var arrow := PrismMesh.new()
	arrow.size = Vector3(0.024, 0.032, 0.002)
	var am := MeshInstance3D.new()
	am.mesh = arrow
	am.material_override = mark
	# Üçgenin ucu +y'den gövdenin önüne (+x) yatar
	am.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3(0, 0.07, 0))
	n.add_child(am)
	return n


func set_show_label(on: bool) -> void:
	_show_label = on


## Son deneme yürüyüşünün yolu (gövdenin yolu; yere izdüşümü çizilir)
func set_ghost(path: PackedVector3Array, col: Color = Color(0.49, 0.83, 0.99, 0.8)) -> void:
	ghost_mat.set_shader_parameter("color", col)
	var pts := PackedVector3Array()
	for p in path:
		var q := Vector3(p.x, 0.018, p.z)
		if pts.is_empty() or pts[pts.size() - 1].distance_to(q) > 0.08:
			pts.append(q)
	ghost_mi.mesh = UcakView.tube_mesh(pts, false, 4) if pts.size() >= 2 else null
	ghost_mi.visible = show_ghost and ghost_mi.mesh != null


func set_show_ghost(on: bool) -> void:
	show_ghost = on
	ghost_mi.visible = on and ghost_mi.mesh != null


## İzlenen robotun tahtaları: [x, derinlik, yükseklik] × n. Çekirdekte salonu boydan boya keserler;
## burada test alanının genişliğince çizilir
func set_planks(p: PackedFloat32Array) -> void:
	var key := str(p)
	if key == _planks_key:
		return
	_planks_key = key
	for c in plank_root.get_children():
		c.queue_free()
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.62, 0.46, 0.3)
	wood.roughness = 0.75
	for i in range(0, p.size() - 2, 3):
		var mi := MeshInstance3D.new()
		mi.mesh = _box(Vector3(p[i + 1], p[i + 2], AREA_Z * 2.0))
		mi.material_override = wood
		mi.position = Vector3(p[i] + p[i + 1] * 0.5, p[i + 2] * 0.5, 0.0)
		plank_root.add_child(mi)


## Eğitimde düşen robot: son pozuyla (63 sayı) bir süre yerde yatar; `robot` rengini seçer
func spawn_fallen(pose: PackedFloat32Array, robot: int) -> void:
	if pose.size() < POSE:
		return
	if fallen.size() >= FALLEN_MAX:
		fallen.pop_front()
	fallen.append({"p": pose, "life": 0.0, "tint": CROWD_TINTS[robot % CROWD_TINTS.size()]})


func clear_fallen() -> void:
	fallen.clear()


# ------------------------------------------------------------------ her kare

static func _lerp_body(a: PackedFloat32Array, b: PackedFloat32Array, k: int, t: float) -> Transform3D:
	var tb := RobotCharts.Yardim.body_tf(b, k)
	if a.size() != b.size():
		return tb
	var ta := RobotCharts.Yardim.body_tf(a, k)
	if ta.origin.distance_squared_to(tb.origin) > 1.0:
		return tb
	var q := ta.basis.get_rotation_quaternion().slerp(tb.basis.get_rotation_quaternion(), t)
	return Transform3D(Basis(q), ta.origin.lerp(tb.origin, t))


## Görünümü günceller. `prev`, `cur`: robot pozları (robot başına 63 sayı; ardışık iki adım),
## `states`: robotların durumu (`robot_states`: robot başına 6 sayı; boşsa hepsi ayakta), `alpha`:
## iki poz arasındaki konum (0–1), `sel`: izlenen robot (−1: yok), `sim_dt`: bu karede geçen
## simülasyon süresi (duraklatınca 0), `delta`: gerçek süre.
func update_view(prev: PackedFloat32Array, cur: PackedFloat32Array, states: PackedFloat32Array, alpha: float,
		sel: int, sim_dt: float, delta: float) -> void:
	_t += delta
	var n := cur.size() / POSE
	var has_states := states.size() == n * 6
	var had_sel := _has_sel
	_has_sel = sel >= 0 and sel < n
	if _has_sel and sel != _sel_index and had_sel:
		var k0 := sel * POSE
		if Vector3(cur[k0], cur[k0 + 1], cur[k0 + 2]).distance_to(_sel_tf.origin) > 6.0:
			_cam_ready = false
	_sel_index = sel
	var sel_pos := Vector3(cur[sel * POSE], cur[sel * POSE + 1], cur[sel * POSE + 2]) if _has_sel else Vector3.INF
	var eye := cam.global_position
	# İzlenen robotun çevresi boş kalır (izleyen kameralarda daha geniş) ve kamerayla arasına giren
	# kopyalar çizilmez: bütün robotlar aynı yerden başladığı için kalabalık onun üstüne yığılır
	_hide_setup(sel_pos, eye)
	# Kalabalık: önce süren robotlar, sonra yerde yatan düşmüşler
	var cap := n + FALLEN_MAX
	for mmi in [mm_torso, mm_thigh, mm_shin]:
		var mm: MultiMesh = (mmi as MultiMeshInstance3D).multimesh
		var want := cap if mmi == mm_torso else cap * 4
		if mm.instance_count < want:
			mm.instance_count = want
	var mt := mm_torso.multimesh
	var mh := mm_thigh.multimesh
	var ms := mm_shin.multimesh
	var vis := 0
	for i in n:
		var k := i * POSE
		if i == sel:
			continue
		if _hidden(Vector3(cur[k], cur[k + 1], cur[k + 2])):
			continue
		if _has_sel and crowd_lessons.size() == n and crowd_lessons[i] != crowd_lessons[sel]:
			continue
		var down := has_states and states[i * 6 + 1] > 0.5
		var tint: Color = CROWD_TINTS[i % CROWD_TINTS.size()]
		if crowd_lessons.size() == n:
			tint = RobotCharts.LESSON_TINTS[crowd_lessons[i] % RobotCharts.LESSON_TINTS.size()]
		_put(vis, prev, cur, k, alpha, tint.darkened(0.45) if down else tint, LED_DOWN if down else LED_WALK)
		vis += 1
	# Düşen robotlar: son pozlarında yatar, sonra küçülerek kaybolur
	var keep: Array = []
	for f in fallen:
		f["life"] = float(f["life"]) + sim_dt
		if float(f["life"]) < FALLEN_LIFE:
			keep.append(f)
	fallen = keep
	for f in fallen:
		var fp: PackedFloat32Array = f["p"]
		if _hidden(Vector3(fp[0], fp[1], fp[2])):
			continue
		var sc := clampf((FALLEN_LIFE - float(f["life"])) / 0.35, 0.02, 1.0)
		_put(vis, fp, fp, 0, 1.0, (f["tint"] as Color).darkened(0.55), LED_DOWN, sc)
		vis += 1
	mt.visible_instance_count = vis
	mh.visible_instance_count = vis * 4
	ms.visible_instance_count = vis * 4
	# İzlenen robot
	var show_hero := _has_sel and not hero_hidden
	for k in 9:
		var part: MeshInstance3D = hero_parts[k]
		part.visible = show_hero
		if show_hero:
			part.transform = _lerp_body(prev, cur, sel * POSE + k * 7, alpha)
	if show_hero:
		_sel_tf = (hero_parts[0] as MeshInstance3D).transform
		# LED: yerdeyse (düştüyse) kırmızı, değilse yeşil (süre dolup ayakta biten yürüyüş de yeşil)
		var down := has_states and states[sel * 6 + 1] > 0.5
		var c := LED_DOWN if down else LED_WALK
		hero_led.emission = c
		hero_led.albedo_color = c * 0.3
		hero_marker.visible = cam_mode >= 3
		hero_marker.position = Vector3(_sel_tf.origin.x, 0.01, _sel_tf.origin.z)
		# Yolun yazısı yalnızca robotun küçük göründüğü kameralarda (genel, başlangıç çizgisi)
		hero_label.visible = _show_label and cam_mode >= 3
		hero_label.position = _sel_tf.origin + Vector3(0, 0.36, 0)
		var dist := has_states and states.size() > sel * 6 + 2
		hero_label.text = "%s m" % UI.num(states[sel * 6 + 2] if dist else _sel_tf.origin.x, 1)
		if has_states and states[sel * 6 + 4] >= 0.0:
			_feet_fx(int(states[sel * 6 + 4]), sel, cur, sim_dt)
	else:
		hero_marker.visible = false
		hero_label.visible = false
	_update_pushes(sim_dt)
	_update_camera(delta)


var _h_sel := Vector3.INF
var _h_eye := Vector3.ZERO
var _h_clear2 := 0.81
var _h_near2 := 1.69
var _h_sight := Vector3.ZERO
var _h_sight2 := 0.0


## Bu karenin gizleme kuralı: bütün robotlar aynı yerden başladığı için kalabalık izlenen robotun üstüne
## yığılır. İzlenen robotun çevresi (takip, yan ve göz kamerasında 1,5 m, diğerlerinde 0,9 m), kameranın
## dibi (genel kamera dışında 2,2 m, genelde 1,3 m) ve kamerayla izlenen robot arasındaki görüş hattı
## (0,8 m) boş kalır.
func _hide_setup(sel_pos: Vector3, eye: Vector3) -> void:
	_h_sel = sel_pos if _has_sel else Vector3.INF
	_h_eye = eye
	var clear_r := 1.5 if cam_mode <= 2 else 0.9
	_h_clear2 = clear_r * clear_r
	_h_near2 = 4.84 if cam_mode != 3 else 1.69
	_h_sight = sel_pos - eye if _has_sel and cam_mode != 3 else Vector3.ZERO
	_h_sight2 = _h_sight.length_squared()


func _hidden(p: Vector3) -> bool:
	if _h_sel != Vector3.INF and Vector2(p.x - _h_sel.x, p.z - _h_sel.z).length_squared() < _h_clear2:
		return true
	if p.distance_squared_to(_h_eye) < _h_near2:
		return true
	if _h_sight2 > 0.01:
		var tt := (p - _h_eye).dot(_h_sight) / _h_sight2
		if tt > 0.0 and tt < 1.0 and (_h_eye + _h_sight * tt).distance_squared_to(p) < 0.64:
			return true
	return false


## Kalabalıktaki bir robotun dokuz parçası (`k`: pozdaki ilk sayı; `sc`: küçültme)
func _put(slot: int, prev: PackedFloat32Array, cur: PackedFloat32Array, k: int, alpha: float, tint: Color, led: Color, sc: float = 1.0) -> void:
	var mt := mm_torso.multimesh
	var mh := mm_thigh.multimesh
	var ms := mm_shin.multimesh
	var torso := _lerp_body(prev, cur, k, alpha)
	if sc < 0.999:
		torso.basis = torso.basis.scaled(Vector3.ONE * sc)
	mt.set_instance_transform(slot, torso)
	mt.set_instance_color(slot, tint)
	mt.set_instance_custom_data(slot, Color(led.r, led.g, led.b, 1.0))
	for leg in 4:
		var th := _lerp_body(prev, cur, k + 7 + leg * 14, alpha)
		var sh := _lerp_body(prev, cur, k + 14 + leg * 14, alpha)
		if sc < 0.999:
			th = Transform3D(th.basis.scaled(Vector3.ONE * sc), torso.origin + (th.origin - torso.origin) * sc)
			sh = Transform3D(sh.basis.scaled(Vector3.ONE * sc), torso.origin + (sh.origin - torso.origin) * sc)
		mh.set_instance_transform(slot * 4 + leg, th)
		mh.set_instance_color(slot * 4 + leg, tint)
		ms.set_instance_transform(slot * 4 + leg, sh)
		ms.set_instance_color(slot * 4 + leg, tint)


# ------------------------------------------------------------------ kamera

func _update_camera(delta: float) -> void:
	var focus := _sel_tf.origin
	var tracking := _has_sel and cam_mode != 3
	var fwd := _sel_tf.basis.x
	var want := Vector3(fwd.x, 0, fwd.z)
	if want.length() > 0.2 and not hero_hidden:
		want = want.normalized()
		var kd := 1.0 - exp(-delta * 1.6)
		_dir = _dir.lerp(want, kd).normalized() if _dir.dot(want) > -0.9 else want
	if drift:
		_orbit += delta * 0.18
	var right := Vector3(-_dir.z, 0, _dir.x)
	cam.attributes = _dof_on if (cam_mode == 0 or cam_mode == 1) and tracking and Ayarlar.dof() else _dof_off
	if cam_mode == 2 and _has_sel and not hero_hidden:
		# Robotun gözü: gövdeyle birlikte döner, yumuşatmasız
		cam.fov = eye_fov
		cam.near = eye_near
		cam.global_transform = _sel_tf * eye_tf
		_cam_ready = false
		return
	cam.near = 0.05
	var want_pos: Vector3
	var want_look: Vector3
	var fov := 50.0
	if not tracking:
		# Genel: yüksekten, başlangıçla öndeki robot arasına bakar
		var target_x := clampf(focus.x * 0.6 + 3.0, 3.0, 26.0) if _has_sel else 6.0
		_over_x = lerpf(_over_x, target_x, 1.0 - exp(-delta * 0.6))
		var look := Vector3(_over_x + 2.0, 0.0, 0.0)
		var off := Vector3(-9.0, 5.6, 10.5)
		if drift:
			off = off.rotated(Vector3.UP, sin(_orbit) * 0.3)
		want_pos = look + off
		want_look = look
		fov = 52.0
	elif cam_mode == 4:
		# Başlangıç çizgisi: sabit sehpa, robotu izler ve uzaklaştıkça yakınlaşır
		want_pos = tripod
		want_look = focus + Vector3(0, 0.05, 0)
		var dist := tripod.distance_to(focus)
		fov = clampf(rad_to_deg(2.0 * atan(1.1 / maxf(dist, 0.5))), 4.0, 55.0)
	elif cam_mode == 1:
		# Yandan: robotun sağında; robot ekranın ortasında sağa doğru yürür
		var yb := Basis(_dir, Vector3.UP, right)
		if drift:
			yb = yb.rotated(Vector3.UP, sin(_orbit) * 0.5)
		want_pos = focus + yb * side_pos
		want_look = focus + yb * side_look
		fov = side_fov
	else:
		# Takip: arkada ve yukarıda (gövdenin yalnızca yaw dönüşüyle)
		var yb := Basis(_dir, Vector3.UP, right)
		if drift:
			yb = yb.rotated(Vector3.UP, sin(_orbit) * 0.9)
		want_pos = focus + yb * chase_pos
		want_look = focus + yb * chase_look
		fov = chase_fov
	if not _cam_ready:
		_cam_pos = want_pos
		_cam_look = want_look
		_cam_off = want_pos - focus
		_look_off = want_look - focus
		_cam_fov = fov
		_cam_ready = true
	var kk := 1.0 - exp(-delta * 4.0)
	if tracking and cam_mode != 4:
		_cam_off = _cam_off.lerp(want_pos - focus, kk)
		_look_off = _look_off.lerp(want_look - focus, 1.0 - exp(-delta * 6.0))
		_cam_pos = focus + _cam_off
		_cam_look = focus + _look_off
	elif tracking:
		_cam_pos = want_pos
		_look_off = _look_off.lerp(want_look - focus, 1.0 - exp(-delta * 6.0))
		_cam_look = focus + _look_off
	else:
		_cam_pos = _cam_pos.lerp(want_pos, kk)
		_cam_look = _cam_look.lerp(want_look, kk)
	_cam_pos.y = maxf(_cam_pos.y, 0.15)
	_cam_fov = lerpf(_cam_fov, fov, 1.0 - exp(-delta * 3.0))
	cam.fov = _cam_fov
	_scale_labels()
	cam.position = _cam_pos
	if _cam_pos.distance_to(_cam_look) > 0.01:
		cam.look_at(_cam_look, Vector3.UP)


## Sabit boyutlu yazılar ekranda aynı boyda kalsın: görüş açısı daraldıkça küçülür
func _scale_labels() -> void:
	var z := tan(deg_to_rad(cam.fov) * 0.5) / tan(deg_to_rad(25.0))
	for e in _fixed_labels:
		var l: Label3D = e[0]
		if is_instance_valid(l):
			l.pixel_size = float(e[1]) * clampf(z, 0.15, 1.5)


func cycle_camera() -> int:
	cam_mode = (cam_mode + 1) % CAM_NAMES.size()
	_cam_ready = false
	return cam_mode


func set_camera(i: int) -> void:
	cam_mode = clampi(i, 0, CAM_NAMES.size() - 1)
	_cam_ready = false


func camera_name() -> String:
	return CAM_NAMES[cam_mode]
