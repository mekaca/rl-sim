extends "res://academy/gorunum.gd"
## Uçuş Akademisi'nin 3D görünümü: seviyenin havası (atmosfer.gd), çayır sahası (sahne.gd), yarış
## kapıları (çerçeve, iki ayak, ışıklı şerit: izlenen drone'un sıradaki kapısı yeşil yanar, diğerleri
## buz mavisi), asılı kalma hedefi, kalkış pisti, güvenlik ağları, bayraklar, engel ağaçları;
## drone'lar (kalabalık tek MultiMesh ve pervane diskleri, izlenen drone ayrıntılı ve dönen
## pervaneli), düşen drone'ların enkazı, son deneme uçuşunun yolu (hayalet), mesafe sensörünün
## ışınları ve dört kamera (takip, genel, FPV, yandan). Rüzgârlı seviyede bayraklar rüzgârın
## yönüne döner ve dalgalanır, havada tohumlar sürüklenir.
##
## Drone, kapı, pist, ağ ve bayrak modelleri projede üretilir (tools/blender/drone_varliklari.py);
## bir model okunamazsa basit bir yedek çizilir. Koordinatlar Godot ekseninde: çekirdek (x, y,
## z yukarı) → Godot (x, z, −y); `NnsimHangar` bu dönüşümü kendisi yapar.

const UI := preload("res://academy/ui.gd")
const WorldView := preload("res://academy/world_view.gd")
const Ayarlar := preload("res://academy/ayarlar.gd")
const Atmosfer := preload("res://academy/atmosfer.gd")
const Sahne := preload("res://academy/sahne.gd")
const Orman := preload("res://academy/orman.gd")
const M := "res://assets/modeller/"
## Pozun öğe sayısı (çekirdekteki gibi): konum, ileri, yukarı, hayatta, itki, geçilen kapı
const POSE := 12
const CAM_NAMES := ["takip", "genel", "FPV", "yandan"]
## Aynı anda en çok bu kadar enkaz; yerde kalma süresi (simülasyon saniyesi)
const WRECK_MAX := 40
const WRECK_LIFE := 3.0
## İzlenen yer bir karede bundan uzağa sıçrarsa (başka drone, yeni uçuş) kamera süzülmez, atlar: aradaki
## yolu uçarken drone görüntünün dışında kalırdı (m)
const CUT_M := 12.0
## İzlenen drone görüntünün ortasından en çok bu kadar uzaklaşır (açı): hızla düşen ya da geri giden drone
## görüntüden çıkmasın, alttaki anlatıcı şeridinin arkasında kalmasın
const KEEP_RAD := 0.33
## Enkaz yerde dururken kütle merkezinin yüksekliği (drone_bilgi.json: yerde_orijin_yuksekligi)
const WRECK_Y := 0.052
const LED_NEXT := Color(0.18, 1.0, 0.42)
const LED_OTHER := Color(0.72, 0.84, 1.0)
## Engel ağacının tacı çarpışma silindirinden biraz geniş çizilir (dal uçları seyrek)
const TREE_WIDEN := 1.35

## Bayrak kumaşı: direğe bağlı kenar sabit, serbest kenar rüzgârla dalgalanır (`strength` 0–1)
const FLAG_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 albedo : source_color = vec4(0.98, 0.57, 0.24, 1.0);
uniform float strength = 0.0;
uniform float roughness = 0.85;

void vertex() {
	float a = clamp(VERTEX.x / 0.667, 0.0, 1.0);
	float top = 1.0 - smoothstep(2.25, 2.75, VERTEX.y);
	float s = clamp(strength, 0.0, 1.0);
	float speed = 1.5 + 9.0 * s;
	float w = sin(TIME * speed - a * 6.5 + VERTEX.y * 1.7) * (0.012 + 0.11 * s) * a * mix(0.35, 1.0, top);
	VERTEX.z += w;
	NORMAL = normalize(NORMAL + vec3(-w * 3.0, 0.0, 0.0));
}

void fragment() {
	ALBEDO = albedo.rgb;
	ROUGHNESS = roughness;
	SPECULAR = 0.3;
}
"""


var root3: Node3D
var cam: Camera3D
var env: Environment
var sun: DirectionalLight3D
## Saha ve parkur (seviye başına bir kez); sahne.gd de buraya ekler
var track_root: Node3D
## Engel ağaçları: sabitler ve yeri her denemede değişenler
var tree_root: Node3D
var obst_root: Node3D
## sahne.gd'nin istediği alanlar (gece lambaları; uçuş sahasında kullanılmaz)
var lamp_transforms: Array = []
var lamp_lights: Array = []
var atmos := {}
var sahne
var course: Dictionary = {}

## Pervane göbekleri (drone ekseninde), dönüş yönleri (+1 saat yönü) ve FPV kamerası
var hubs: Array = []
var spins: Array = []
var fpv_tf := Transform3D()
var _disc_tf: Array = []
var crowd_mm: MultiMeshInstance3D
var disc_mm: MultiMeshInstance3D
var wreck_mm: MultiMeshInstance3D
var hero: Node3D
var hero_body: MeshInstance3D
var hero_marker: MeshInstance3D
## Uzaktan bakınca drone'lar birkaç piksel kalır: ekranda sabit boyutlu ışık noktaları (kalabalık
## turuncu, izlenen sarı); yakında görünmez
var dots_mm: MultiMeshInstance3D
var hero_dot: MeshInstance3D
var prop_pivots: Array = []
var prop_blades: Array = []
var prop_discs: Array = []
## İzlenen drone gizli mi (sınavda düşünce enkazı gösterilir)
var hero_hidden := false
## Kameranın izlediği enkaz (sınavda düşen drone)
var focus_wreck: Dictionary = {}
## Uçuş kazasız bitti: fizik durdu, drone olduğu yerde yavaşça yatay duruşa geçer ve asılı kalır
var settle := false
var _settle_t := 0.0

## Kapılar: her kapı [yakın çerçeve, uzak çerçeve, led yüzeyi (yakın), led yüzeyi (uzak)]
var gate_mis: Array = []
var _lit_gate := -2
var _led_next: StandardMaterial3D
var _led_other: StandardMaterial3D
var hover_root: Node3D
var hover_mat: StandardMaterial3D
var hover_ring_mat: StandardMaterial3D
var hover_pos := Vector3.ZERO
var hover_r := 0.0
var _hover_in := false

var flag_nodes: Array = []
var flag_mats: Array = []
var _flag_angle := 0.6
var _wind_s := 0.0
var seeds: GPUParticles3D
var dust: GPUParticles3D
var _last_dust := -10.0
var _t := 0.0

var ghost_mi: MeshInstance3D
var ghost_mat: StandardMaterial3D
var rays_mesh: ImmediateMesh
var rays_mi: MeshInstance3D
var show_rays := true
var show_ghost := true
var _ghost_path := PackedVector3Array()

var wrecks: Array = []

## 0: takip, 1: genel, 2: FPV, 3: yandan
var cam_mode := 0
var overview_pos := Vector3(0, 30, 30)
var overview_look := Vector3.ZERO
var _cam_ready := false
var _cut := false
var _cam_pos := Vector3.ZERO
var _cam_look := Vector3.ZERO
var _focus := Vector3.ZERO
var _prev_focus := Vector3.ZERO
var _dir := Vector3(0, 0, -1)
var _has_sel := false
var _sel_tf := Transform3D()
var _dof_on: CameraAttributesPractical
var _dof_off: CameraAttributesPractical

## Engel ağaçları: hareketli olanların sırası ve son çizilen yerleri
var _moving: Array = []
var _obst_key := PackedFloat32Array()
## Tohumdan dizilen sık orman (orman.gd); seviyede yoksa null
var forest
## Drone başına 1/0: izlenenle aynı ormanda uçanlar çizilir (boşsa hepsi)
var crowd_mask := PackedByteArray()
## Uçuş hattının noktaları (çekirdek düzleminde): süsler bunlardan uzak durur
var _line_pts := PackedVector2Array()
var _tree_kind := "agac_cam"
var _tree_h := 18.934
var _tree_r := 3.207


func _init() -> void:
	make_viewport()
	root3 = Node3D.new()
	vp.add_child(root3)
	var we := WorldEnvironment.new()
	env = Environment.new()
	we.environment = env
	root3.add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.shadow_enabled = true
	root3.add_child(sun)
	cam = Camera3D.new()
	cam.fov = 58
	cam.near = 0.05
	cam.far = 1500
	cam.current = true
	root3.add_child(cam)
	track_root = Node3D.new()
	root3.add_child(track_root)
	obst_root = Node3D.new()
	root3.add_child(obst_root)
	_make_drones()
	_make_fx()
	_dof_on = Atmosfer.camera_attributes(true)
	_dof_off = Atmosfer.camera_attributes(false)
	# Seviye kurulana dek ucuz bir gökyüzü
	atmos = Atmosfer.apply(self, {"hdri": "", "sis": 0.0012, "hacim": 0.004, "poz": 1.0}, null)


# ------------------------------------------------------------------ sahne.gd'nin istedikleri

func _glb_mesh(path: String) -> Mesh:
	return WorldView._glb_mesh(path)


func _tex(path: String) -> Texture2D:
	return WorldView._tex(path)


func _pbr(name: String, res: String, scale: float, tint: Color = Color.WHITE, fallback: Color = Color.GRAY) -> BaseMaterial3D:
	return WorldView._pbr(name, res, scale, tint, fallback)


func _mat(c: Color, rough: float = 0.8) -> StandardMaterial3D:
	return WorldView._mat(c, rough)


func _variant(mesh: Mesh, swaps: Dictionary) -> ArrayMesh:
	return WorldView._variant(mesh, swaps)


# ------------------------------------------------------------------ malzemeler ve yardımcılar

static func _json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}


static func _glow(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.roughness = 0.35
	return m


static func _plastic(c: Color, rough: float = 0.55) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


static func _v3(a) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


## Godot noktası → çekirdek düzlemi (sahne.gd bu düzlemde çalışır)
static func _flat(a) -> Vector2:
	return Vector2(float(a[0]), -float(a[2]))


## Pozdan dönüşüm: ileri (+X), yukarı (+Y), üçüncü eksen ileri × yukarı
static func pose_tf(p: PackedFloat32Array, k: int) -> Transform3D:
	var fwd := Vector3(p[k + 3], p[k + 4], p[k + 5])
	var up := Vector3(p[k + 6], p[k + 7], p[k + 8])
	var b := Basis(fwd, up, fwd.cross(up)).orthonormalized()
	return Transform3D(b, Vector3(p[k], p[k + 1], p[k + 2]))


## İki poz arası; yeniden başlayan (ışınlanan) drone'da ara konum yok
static func lerp_tf(a: Transform3D, b: Transform3D, t: float) -> Transform3D:
	if a.origin.distance_squared_to(b.origin) > 0.36:
		return b
	var q := a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), t)
	return Transform3D(Basis(q), a.origin.lerp(b.origin, t))


func _mm(mesh: Mesh, shadows: bool) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = 0
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root3.add_child(mi)
	return mi


# ------------------------------------------------------------------ drone'lar

func _make_drones() -> void:
	var info := _json(M + "drone_bilgi.json")
	var centers: Array = info.get("pervane_merkezleri", [[0.1485, -0.0039, -0.1485], [0.1485, -0.0039, 0.1485], [-0.1485, -0.0039, -0.1485], [-0.1485, -0.0039, 0.1485]])
	var dirs: Array = info.get("pervane_yonleri", [1, -1, -1, 1])
	hubs.clear()
	spins.clear()
	_disc_tf.clear()
	for k in 4:
		var h := _v3(centers[k])
		hubs.append(h)
		spins.append(int(dirs[k]))
		_disc_tf.append(Transform3D(Basis(Vector3.UP, k * 0.9), h))
	var fpv: Dictionary = info.get("fpv_kamera", {})
	var look := _v3(fpv.get("bakis", [0.9063, 0.4226, 0.0])).normalized()
	var up := Vector3(-look.y, look.x, 0.0).normalized()
	fpv_tf = Transform3D(Basis.looking_at(look, up), _v3(fpv.get("konum", [0.0807, -0.006, 0.0])))

	var lod0 := WorldView._glb_mesh(M + "drone_lod0.glb")
	var lod1 := WorldView._glb_mesh(M + "drone_lod1.glb")
	var hero_mesh: Mesh
	var crowd_mesh: Mesh
	var wreck_mesh: Mesh
	var dark := _plastic(Color(0.1, 0.1, 0.11), 0.6)
	if lod0 != null and lod1 != null:
		hero_mesh = WorldView._variant(lod0, {"led": _glow(UI.STAR, 5.0), "renk": _plastic(Color("f2c230"))})
		crowd_mesh = WorldView._variant(lod1, {"led": _glow(UI.ORANGE, 6.0), "renk": _plastic(UI.ORANGE)})
		wreck_mesh = WorldView._variant(lod1, {"led": dark, "renk": _plastic(Color(0.3, 0.29, 0.28), 0.8)})
	else:
		hero_mesh = _box_drone(UI.STAR)
		crowd_mesh = _box_drone(UI.ORANGE)
		wreck_mesh = _box_drone(Color(0.3, 0.29, 0.28))
	var blade_cw := WorldView._glb_mesh(M + "pervane_lod0.glb")
	var blade_ccw := WorldView._glb_mesh(M + "pervane_ters_lod0.glb")
	var disc := WorldView._glb_mesh(M + "pervane_disk.glb")
	if disc == null:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0889
		cm.bottom_radius = 0.0889
		cm.height = 0.002
		var dm := StandardMaterial3D.new()
		dm.albedo_color = Color(0.1, 0.1, 0.12, 0.35)
		dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cm.material = dm
		disc = cm
	crowd_mm = _mm(crowd_mesh, true)
	disc_mm = _mm(disc, false)
	wreck_mm = _mm(wreck_mesh, true)
	wreck_mm.multimesh.instance_count = WRECK_MAX
	wreck_mm.multimesh.visible_instance_count = 0

	hero = Node3D.new()
	root3.add_child(hero)
	hero_body = MeshInstance3D.new()
	hero_body.mesh = hero_mesh
	hero.add_child(hero_body)
	for k in 4:
		var pv := Node3D.new()
		pv.position = hubs[k]
		pv.rotation.y = k * 0.7
		hero.add_child(pv)
		var b := MeshInstance3D.new()
		b.mesh = blade_cw if int(spins[k]) > 0 else blade_ccw
		pv.add_child(b)
		var d := MeshInstance3D.new()
		d.mesh = disc
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pv.add_child(d)
		prop_pivots.append(pv)
		prop_blades.append(b)
		prop_discs.append(d)
	hero.visible = false
	# Genel bakışta izlenen drone'un altında yerde sarı halka (nerede ve ne kadar yüksekte)
	hero_marker = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.5
	tm.rings = 32
	tm.ring_segments = 6
	hero_marker.mesh = tm
	var hm := _glow(UI.STAR, 2.0)
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hero_marker.material_override = hm
	hero_marker.scale = Vector3(1.0, 0.05, 1.0)
	hero_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hero_marker.visible = false
	root3.add_child(hero_marker)
	dots_mm = MultiMeshInstance3D.new()
	var dm := MultiMesh.new()
	dm.transform_format = MultiMesh.TRANSFORM_3D
	dm.use_colors = true
	dm.mesh = _dot_mesh(0.016, Color.WHITE)
	dm.instance_count = 0
	dots_mm.multimesh = dm
	dots_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root3.add_child(dots_mm)
	hero_dot = MeshInstance3D.new()
	hero_dot.mesh = _dot_mesh(0.026, UI.STAR)
	hero_dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hero_dot.visible = false
	root3.add_child(hero_dot)


## Ekranda sabit boyutlu, yumuşak kenarlı ışık noktası (renk örnek başına ya da `c`)
func _dot_mesh(size: float, c: Color) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.fixed_size = true
	m.vertex_color_use_as_albedo = true
	m.albedo_color = c
	var soft := GradientTexture2D.new()
	var g := Gradient.new()
	# Parlak çekirdek ve koyu ince hale: açık renkli çimenin üstünde de seçilir
	g.offsets = PackedFloat32Array([0.0, 0.42, 0.55, 0.75, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(0.05, 0.05, 0.05, 0.6), Color(0, 0, 0, 0.25), Color(0, 0, 0, 0)])
	soft.gradient = g
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	m.albedo_texture = soft
	q.material = m
	return q


## Model okunamazsa basit drone: gövde, dört motor
func _box_drone(c: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	WorldView._add_box(st, Vector3(0, 0, 0), Vector3(0.16, 0.05, 0.1), Color(0.12, 0.12, 0.13))
	for h in hubs:
		WorldView._add_box(st, (h as Vector3) * 0.5, Vector3(0.2, 0.012, 0.02), Color(0.15, 0.15, 0.16))
		WorldView._add_box(st, h, Vector3(0.035, 0.025, 0.035), c)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.5
	var mesh := st.commit()
	mesh.surface_set_material(0, m)
	return mesh


# ------------------------------------------------------------------ efektler

func _make_fx() -> void:
	# Hayalet: son deneme uçuşunun yolu (ince tüp)
	ghost_mi = MeshInstance3D.new()
	ghost_mat = StandardMaterial3D.new()
	ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_mat.albedo_color = Color(0.49, 0.83, 0.99, 0.6)
	ghost_mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	ghost_mat.distance_fade_min_distance = 0.6
	ghost_mat.distance_fade_max_distance = 5.0
	ghost_mi.material_override = ghost_mat
	ghost_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root3.add_child(ghost_mi)
	# Mesafe sensörünün ışınları
	rays_mesh = ImmediateMesh.new()
	rays_mi = MeshInstance3D.new()
	rays_mi.mesh = rays_mesh
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.vertex_color_use_as_albedo = true
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rays_mi.material_override = rm
	rays_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root3.add_child(rays_mi)
	# Rüzgârda sürüklenen tohumlar
	var amount: int = [0, 70, 140, 220][Ayarlar.level()]
	if amount > 0:
		seeds = _particles(amount, 6.0, Color(1.0, 0.99, 0.93, 0.8), 0.05, false)
		var pm := seeds.process_material as ParticleProcessMaterial
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(16, 2.5, 16)
		pm.gravity = Vector3(0, -0.04, 0)
		pm.spread = 14.0
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 0.8
		pm.turbulence_noise_scale = 4.0
		pm.turbulence_influence_min = 0.04
		pm.turbulence_influence_max = 0.1
		seeds.preprocess = 4.0
		seeds.visibility_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 30, 80))
		seeds.emitting = false
	# Yere düşen drone'un kaldırdığı toz
	dust = _particles(26, 0.9, Color(0.55, 0.47, 0.36, 0.55), 0.35, true)
	var dm := dust.process_material as ParticleProcessMaterial
	dm.direction = Vector3.UP
	dm.spread = 70.0
	dm.initial_velocity_min = 0.4
	dm.initial_velocity_max = 1.4
	dm.gravity = Vector3(0, -1.5, 0)


func _particles(amount: int, life: float, col: Color, size: float, one_shot: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.one_shot = one_shot
	p.emitting = false
	p.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(1, 0, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	grad.colors = PackedColorArray([Color(col.r, col.g, col.b, 0.0), col, Color(col.r, col.g, col.b, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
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
	root3.add_child(p)
	return p


# ------------------------------------------------------------------ kurulum

## Seviyenin sahasını ve parkurunu kurar. `c`: `NnsimHangar.course_json` (Godot ekseninde).
func build(def: Dictionary, c: Dictionary) -> void:
	course = c
	for ch in track_root.get_children():
		ch.queue_free()
	for ch in obst_root.get_children():
		ch.queue_free()
	gate_mis.clear()
	flag_nodes.clear()
	flag_mats.clear()
	_moving.clear()
	_obst_key = PackedFloat32Array()
	_lit_gate = -2
	hover_root = null
	wrecks.clear()
	focus_wreck = {}
	hero_hidden = false
	_apply_atmos(String(c.get("look", "")))
	var bits := _json(M + "bitki_bilgi.json")
	var tinfo: Dictionary = bits.get(_tree_kind, {})
	_tree_h = float(tinfo.get("height_m", 18.934))
	_tree_r = float(tinfo.get("canopy_radius_m", 3.207))
	sahne = Sahne.new()
	_line_pts = _flight_line()
	forest = null
	crowd_mask = PackedByteArray()
	var fd = def.get("forest", null)
	var woods := fd is Dictionary
	sahne.build_field(self, _line_pts, 20.0 if woods else 12.0, atmos, def, woods)
	_tune_lods()
	if woods:
		forest = Orman.new()
		obst_root.add_child(forest)
		forest.setup(sahne, tinfo)
	_build_pad()
	_build_gates()
	_build_hover()
	_build_trees()
	var bb := _bounds()
	if woods:
		# Ormanın dikdörtgeni (çekirdek ekseninde x, y)
		bb[0] = (bb[0] as Vector2).min(Vector2(fd["x"][0], -float(fd["y"][1])))
		bb[1] = (bb[1] as Vector2).max(Vector2(fd["x"][1], -float(fd["y"][0])))
	_build_nets_and_flags(bb[0], bb[1], not woods)
	_place_overview(bb[0], bb[1])
	_cam_ready = false


## Uçuş sahasında kamera drone'larla birlikte alçakta ve sürekli dolaşır: bitki örtüsünün ayrıntı
## düzeyleri (yakın, orta, uzak model) daha erken değişir. Ultra'da 64 drone'la 60+ kare/sn için.
func _tune_lods(parent: Node3D = null, f: float = 0.6) -> void:
	if parent == null:
		parent = track_root
	for c in parent.get_children():
		if not c is GeometryInstance3D:
			continue
		var gi := c as GeometryInstance3D
		if gi.visibility_range_end > 0.0 and gi.visibility_range_end < 899.0:
			gi.visibility_range_end *= f
		if gi.visibility_range_begin > 0.0:
			gi.visibility_range_begin *= f
		# Geçiş bölgesinde ağaçlar yarı saydam çizilir (pahalı): bölge de daralır
		gi.visibility_range_begin_margin *= f
		gi.visibility_range_end_margin *= f


## Seviyenin havası: parkurun `look` adı atmosfer.gd'deki bir hazır ayar (HDRI yoksa yedek gökyüzü)
func _apply_atmos(look: String) -> void:
	var name := look if Atmosfer.PRESETS.has(look) else "cayir_sabah"
	var p: Dictionary = Atmosfer.PRESETS[name].duplicate()
	p["ad"] = name
	if not FileAccess.file_exists(Atmosfer.SKY_DIR + String(p["hdri"])):
		var fb: Dictionary = Atmosfer.PRESETS["eski_gece" if bool(p.get("gece", false)) else "eski_gunduz"].duplicate()
		fb["ad"] = name
		p = fb
	var tex: Texture2D = null
	if FileAccess.file_exists(Atmosfer.SKY_DIR + String(p["hdri"])):
		tex = WorldView._tex(Atmosfer.SKY_DIR + String(p["hdri"]))
	atmos = Atmosfer.apply(self, p, tex)


## Uçuş hattı (çekirdek düzleminde): başlangıç, kapılar, hedef ve aralarındaki noktalar. Saha
## bunların çevresini açık bırakır.
func _flight_line() -> PackedVector2Array:
	var route: Array = [_flat(course["start"]["pos"])]
	var gates: Array = course.get("gates", [])
	for g in gates:
		route.append(_flat(g["pos"]))
	var hv = course.get("hover", null)
	if hv is Dictionary:
		route.append(_flat(hv["pos"]))
	# Halka parkurda son kapıdan ilk kapıya da uçulur
	if gates.size() > 3:
		var spacing := (route[route.size() - 1] as Vector2).distance_to(route[route.size() - 2])
		if (route[route.size() - 1] as Vector2).distance_to(route[1]) < spacing * 1.6:
			route.append(route[1])
	var pts := PackedVector2Array()
	for i in route.size():
		var a: Vector2 = route[i]
		pts.append(a)
		if i + 1 < route.size():
			var b: Vector2 = route[i + 1]
			var n := int(a.distance_to(b) / 2.0)
			for k in range(1, n):
				pts.append(a.lerp(b, k / float(n)))
	return pts


## Parkurun Godot eksenindeki sınırları (x, z): kapılar, başlangıç, hedef, engeller
func _bounds() -> Array:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var pts: Array = []
	var half := float(course.get("half", 1.0))
	pts.append(_v3(course["start"]["pos"]))
	for g in course.get("gates", []):
		var p := _v3(g["pos"])
		pts.append(p + Vector3(half, 0, half))
		pts.append(p - Vector3(half, 0, half))
	var hv = course.get("hover", null)
	if hv is Dictionary:
		pts.append(_v3(hv["pos"]) + Vector3(2, 0, 2))
		pts.append(_v3(hv["pos"]) - Vector3(2, 0, 2))
	for o in course.get("obstacles", []):
		var r := float(o["r"]) + float(o.get("jitter", 0.0))
		pts.append(_v3(o["pos"]) + Vector3(r, 0, r))
		pts.append(_v3(o["pos"]) - Vector3(r, 0, r))
	for p: Vector3 in pts:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.z))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.z))
	return [lo, hi]


func _start_dir() -> Vector3:
	var yaw := float(course["start"].get("yaw", PI * 0.5))
	return Vector3(cos(yaw), 0, -sin(yaw))


func _build_pad() -> void:
	var pad := WorldView._glb_mesh(M + "kalkis_pisti.glb")
	var s := _v3(course["start"]["pos"])
	var mi := MeshInstance3D.new()
	if pad != null:
		mi.mesh = WorldView._variant(pad, {"led": _glow(UI.GREEN, 3.0)})
	else:
		var bm := BoxMesh.new()
		bm.size = Vector3(2.2, 0.05, 2.2)
		mi.mesh = bm
		mi.material_override = _plastic(Color(0.26, 0.27, 0.28), 0.8)
	mi.position = Vector3(s.x, 0.0, s.z)
	mi.rotation.y = float(course["start"].get("yaw", PI * 0.5))
	track_root.add_child(mi)


func _build_gates() -> void:
	var f0 := WorldView._glb_mesh(M + "kapi_cerceve_lod0.glb")
	var f1 := WorldView._glb_mesh(M + "kapi_cerceve_lod1.glb")
	var leg := WorldView._glb_mesh(M + "kapi_ayak.glb")
	if f0 == null:
		f0 = _box_frame()
	if f1 == null:
		f1 = f0
	_led_next = _glow(LED_NEXT, 4.5)
	_led_other = _glow(LED_OTHER, 1.6)
	var i0 := WorldView._surface_named(f0, "led_kapi")
	var i1 := WorldView._surface_named(f1, "led_kapi")
	var half := float(course.get("half", 1.0))
	var gates: Array = course.get("gates", [])
	var near_end: float = [40.0, 50.0, 60.0, 70.0][Ayarlar.level()]
	for k in gates.size():
		var g: Dictionary = gates[k]
		var pos := _v3(g["pos"])
		var dir := _v3(g["dir"])
		dir.y = 0.0
		dir = dir.normalized() if dir.length() > 0.01 else Vector3(0, 0, -1)
		var x_axis := Vector3.UP.cross(dir).normalized()
		var basis := Basis(x_axis, Vector3.UP, dir)
		var parts := []
		for which in 2:
			var mi := MeshInstance3D.new()
			mi.mesh = f0 if which == 0 else f1
			mi.transform = Transform3D(basis.scaled(Vector3(half, half, half)), pos)
			if which == 0:
				mi.visibility_range_end = near_end
				mi.visibility_range_end_margin = 4.0
			else:
				mi.visibility_range_begin = near_end
				mi.visibility_range_begin_margin = 4.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			track_root.add_child(mi)
			parts.append(mi)
		parts.append(i0)
		parts.append(i1)
		gate_mis.append(parts)
		# Ayaklar: yerden çerçevenin alt kenarına
		var bottom := pos.y - 1.16 * half
		if leg != null and bottom > 0.15:
			for sx: float in [-1.1, 1.1]:
				var lm := MeshInstance3D.new()
				lm.mesh = leg
				var foot := pos + x_axis * sx * half
				lm.transform = Transform3D(basis.scaled(Vector3(1.0, bottom + 0.03, 1.0)), Vector3(foot.x, 0.0, foot.z))
				track_root.add_child(lm)
		# Kapı numarası
		var lab := Label3D.new()
		lab.text = str(k + 1)
		lab.font = UI.bold()
		lab.font_size = 64
		lab.pixel_size = 0.0045
		lab.outline_size = 14
		lab.outline_modulate = Color(0.05, 0.07, 0.1, 0.9)
		lab.modulate = Color(1, 1, 1, 0.92)
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.position = pos + Vector3(0, 1.16 * half + 0.38, 0)
		lab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		track_root.add_child(lab)
	set_next_gate(-1)


## Kapı modeli okunamazsa dört kutudan çerçeve (açıklık 2 × 2 m, ölçek 1'de)
func _box_frame() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Color(0.92, 0.45, 0.15)
	WorldView._add_box(st, Vector3(0, 1.08, 0), Vector3(2.32, 0.16, 0.12), c)
	WorldView._add_box(st, Vector3(0, -1.08, 0), Vector3(2.32, 0.16, 0.12), c)
	WorldView._add_box(st, Vector3(1.08, 0, 0), Vector3(0.16, 2.0, 0.12), c)
	WorldView._add_box(st, Vector3(-1.08, 0, 0), Vector3(0.16, 2.0, 0.12), c)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	var mesh := st.commit()
	mesh.surface_set_material(0, m)
	return mesh


## İzlenen drone'un sıradaki kapısı yeşil yanar (−1: hiçbiri)
func set_next_gate(k: int) -> void:
	if k == _lit_gate:
		return
	_lit_gate = k
	for j in gate_mis.size():
		var parts: Array = gate_mis[j]
		var mat := _led_next if j == k else _led_other
		for which in 2:
			var idx: int = parts[2 + which]
			if idx >= 0:
				(parts[which] as MeshInstance3D).set_surface_override_material(idx, mat)


func _build_hover() -> void:
	var hv = course.get("hover", null)
	if not hv is Dictionary:
		return
	hover_pos = _v3(hv["pos"])
	hover_r = float(hv["radius"])
	hover_root = Node3D.new()
	hover_root.position = hover_pos
	track_root.add_child(hover_root)
	var sph := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = hover_r
	sm.height = hover_r * 2.0
	sm.radial_segments = 48
	sm.rings = 24
	sph.mesh = sm
	hover_mat = StandardMaterial3D.new()
	hover_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hover_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hover_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	hover_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	hover_mat.albedo_color = Color(0.3, 0.85, 1.0, 0.11)
	sph.material_override = hover_mat
	sph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hover_root.add_child(sph)
	hover_ring_mat = _glow(UI.SKY, 3.0)
	hover_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for k in 2:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = hover_r - 0.012
		tm.outer_radius = hover_r + 0.012
		tm.rings = 64
		tm.ring_segments = 6
		ring.mesh = tm
		ring.material_override = hover_ring_mat
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if k == 1:
			ring.rotation.x = PI * 0.5
		hover_root.add_child(ring)
	# Yerde hedefin izdüşümü ve ince bir dikey çizgi (yüksekliği okumak için)
	var foot := MeshInstance3D.new()
	var fm := TorusMesh.new()
	fm.inner_radius = hover_r - 0.03
	fm.outer_radius = hover_r + 0.03
	fm.rings = 48
	fm.ring_segments = 4
	foot.mesh = fm
	foot.material_override = hover_ring_mat
	foot.scale = Vector3(1.0, 0.1, 1.0)
	foot.position = Vector3(0, -hover_pos.y + 0.03, 0)
	hover_root.add_child(foot)
	var pole := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.006
	cm.bottom_radius = 0.006
	cm.height = maxf(hover_pos.y - hover_r, 0.1)
	pole.mesh = cm
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.albedo_color = Color(0.49, 0.83, 0.99, 0.35)
	pole.material_override = pmat
	pole.position = Vector3(0, -hover_r - cm.height * 0.5, 0)
	pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hover_root.add_child(pole)


func _set_hover_inside(inside: bool) -> void:
	if hover_mat == null or inside == _hover_in:
		return
	_hover_in = inside
	var c := UI.GREEN if inside else UI.SKY
	hover_mat.albedo_color = Color(c.r, c.g, c.b, 0.15 if inside else 0.11)
	hover_ring_mat.albedo_color = c
	hover_ring_mat.emission = c


# ------------------------------------------------------------------ ağaçlar

func _build_trees() -> void:
	var obs: Array = course.get("obstacles", [])
	if obs.is_empty():
		return
	var fixed: Array = []
	for k in obs.size():
		var o: Dictionary = obs[k]
		if float(o.get("jitter", 0.0)) > 0.0:
			_moving.append(k)
		else:
			var p := _v3(o["pos"])
			fixed.append(_tree_tf(p.x, p.z, float(o["r"]), float(o["h"])))
		_tree_kind = _kind_name(String(o.get("kind", "")))
	tree_root = Node3D.new()
	track_root.add_child(tree_root)
	_draw_trees(tree_root, fixed)


static func _kind_name(kind: String) -> String:
	if kind == "" or kind == "cam":
		return "agac_cam"
	return kind if kind.begins_with("agac_") else "agac_" + kind


## Engelin dönüşümü: taç yarıçapı çarpışma silindirine, boy engelin boyuna uyar
func _tree_tf(x: float, z: float, r: float, h: float) -> Transform3D:
	var sxz := r / maxf(_tree_r, 0.1) * TREE_WIDEN
	var sy := h / maxf(_tree_h, 0.1)
	var rot := fposmod(x * 12.9898 + z * 78.233, TAU)
	return Transform3D(Basis(Vector3.UP, rot).scaled(Vector3(sxz, sy, sxz)), Vector3(x, 0.0, z))


func _draw_trees(parent: Node3D, tfs: Array) -> void:
	if tfs.is_empty():
		return
	if FileAccess.file_exists(M + _tree_kind + "_lod0.glb") or FileAccess.file_exists(M + "agac.glb"):
		# sahne.gd ağaçları `track_root`a ekler: geçici olarak istenen düğüme yönlendir. Parkurun
		# ağaçları kameraya çok yaklaşır ve genel bakışta hepsi birden görünür: ayrıntı düzeyleri
		# sahadaki ağaçlardan çok daha erken değişir (Ultra'da 60+ kare/sn için).
		var keep := track_root
		track_root = parent
		var ok: bool = sahne.trees_at(self, _tree_kind, tfs)
		track_root = keep
		_tune_lods(parent, 0.1)
		if ok:
			return
	# Model yoksa: gövde ve koni (çarpışma silindiriyle aynı ölçüde)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.06
	trunk.bottom_radius = 0.1
	trunk.height = 1.0
	trunk.material = _plastic(Color(0.32, 0.22, 0.14), 0.9)
	var crown := CylinderMesh.new()
	crown.top_radius = 0.0
	crown.bottom_radius = 1.0
	crown.height = 1.0
	crown.material = _plastic(Color(0.13, 0.3, 0.14), 0.9)
	for tf: Transform3D in tfs:
		var sy := tf.basis.get_scale().y * _tree_h
		var r := tf.basis.get_scale().x * _tree_r / TREE_WIDEN
		var t := MeshInstance3D.new()
		t.mesh = trunk
		t.transform = Transform3D(Basis().scaled(Vector3(1, sy, 1)), tf.origin + Vector3(0, sy * 0.5, 0))
		parent.add_child(t)
		var c := MeshInstance3D.new()
		c.mesh = crown
		c.transform = Transform3D(Basis().scaled(Vector3(r, sy * 0.8, r)), tf.origin + Vector3(0, sy * 0.6, 0))
		parent.add_child(c)


## İzlenen drone'un bu denemedeki engelleri (`NnsimHangar.obstacles`): yeri değişen ağaçlar
## yalnızca yerleri değişince yeniden çizilir
func set_obstacles(obs: PackedFloat32Array) -> void:
	if _moving.is_empty():
		return
	var key := PackedFloat32Array()
	for k in _moving:
		if k * 5 + 4 < obs.size():
			for j in 5:
				key.append(obs[k * 5 + j])
	if key == _obst_key:
		return
	_obst_key = key
	for ch in obst_root.get_children():
		ch.queue_free()
	var tfs: Array = []
	for i in key.size() / 5:
		tfs.append(_tree_tf(key[i * 5], key[i * 5 + 2], key[i * 5 + 3], key[i * 5 + 4]))
	_draw_trees(obst_root, tfs)


## İzlenen drone'un ormanı (tohumdan dizilen ağaçlar) ve kimlerin orada uçtuğu
func set_forest(obs: PackedFloat32Array, mask: PackedByteArray) -> void:
	crowd_mask = mask
	if forest != null:
		forest.set_trees(obs)


# ------------------------------------------------------------------ ağlar ve bayraklar

func _build_nets_and_flags(lo: Vector2, hi: Vector2, nets: bool = true) -> void:
	var margin := 6.0
	var x0 := lo.x - margin
	var x1 := hi.x + margin
	var z0 := lo.y - margin
	var z1 := hi.y + margin
	var back := -_start_dir()
	# Dört kenar: [başlangıç köşesi, bitiş köşesi, dışa bakan yön]
	var sides := [
		[Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(0, 0, -1)],
		[Vector3(x1, 0, z1), Vector3(x0, 0, z1), Vector3(0, 0, 1)],
		[Vector3(x0, 0, z1), Vector3(x0, 0, z0), Vector3(-1, 0, 0)],
		[Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(1, 0, 0)],
	]
	# Başlangıcın arkasındaki kenar açık (pilotların ve genel bakış kamerasının yeri)
	var open := 0
	for k in sides.size():
		if (sides[k][2] as Vector3).dot(back) > (sides[open][2] as Vector3).dot(back):
			open = k
	var net := WorldView._glb_mesh(M + "ag_parcasi.glb") if nets else null
	if net != null:
		var tfs: Array = []
		for k in sides.size():
			if k == open:
				continue
			var a: Vector3 = sides[k][0]
			var b: Vector3 = sides[k][1]
			var len := a.distance_to(b)
			var n := maxi(1, int(round(len / 6.0)))
			var x_axis := (b - a).normalized()
			# Ağ parçası kendi X ekseni boyunca kenara sığacak kadar uzatılır
			var basis := Basis(x_axis, Vector3.UP, x_axis.cross(Vector3.UP)) * Basis.from_scale(Vector3(len / (n * 6.0), 1.0, 1.0))
			for j in n:
				tfs.append(Transform3D(basis, a.lerp(b, (j + 0.5) / n)))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = net
		mm.instance_count = tfs.size()
		for i in tfs.size():
			mm.set_instance_transform(i, tfs[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		track_root.add_child(mi)
	# Bayraklar: açık kenarın iki köşesi, arka köşeler ve kalkış pistinin iki yanı
	var flag := WorldView._glb_mesh(M + "bayrak.glb")
	if flag == null:
		return
	var shader := Shader.new()
	shader.code = FLAG_SHADER
	var meshes := []
	for col in [UI.ORANGE, UI.SKY]:
		var sm := ShaderMaterial.new()
		sm.shader = shader
		sm.set_shader_parameter("albedo", col)
		flag_mats.append(sm)
		meshes.append(WorldView._variant(flag, {"bayrak": sm}))
	var spots: Array = []
	var oa: Vector3 = sides[open][0]
	var ob: Vector3 = sides[open][1]
	spots.append(oa)
	spots.append(ob)
	var opp := {0: 1, 1: 0, 2: 3, 3: 2}[open] as int
	spots.append(sides[opp][0])
	spots.append(sides[opp][1])
	# Kalkış pistinin yanında iki bayrak: uçuş hattından en az 2,5 m uzakta olan ilk iki yer
	var s := _v3(course["start"]["pos"])
	var side := Vector3(-_start_dir().z, 0, _start_dir().x)
	var pad := Vector3(s.x, 0, s.z)
	var near_pad := 0
	for cand in [pad + side * 2.4 + back * 1.6, pad - side * 2.4 + back * 1.6, pad + back * 3.2 + side * 1.2,
			pad + back * 3.2 - side * 1.2, pad + side * 3.6, pad - side * 3.6]:
		if near_pad < 2 and _line_dist(cand) >= 2.5:
			spots.append(cand)
			near_pad += 1
	for i in spots.size():
		var mi := MeshInstance3D.new()
		mi.mesh = meshes[i % 2]
		mi.position = spots[i]
		mi.set_meta("offset", (i * 0.37) - 0.9)
		track_root.add_child(mi)
		flag_nodes.append(mi)


## Godot noktasının uçuş hattına yatay uzaklığı
func _line_dist(p: Vector3) -> float:
	var q := Vector2(p.x, -p.z)
	var best := INF
	for a in _line_pts:
		best = minf(best, q.distance_squared_to(a))
	return sqrt(best)


func _place_overview(lo: Vector2, hi: Vector2) -> void:
	var mid := Vector3((lo.x + hi.x) * 0.5, 0.0, (lo.y + hi.y) * 0.5)
	var ext := maxf(hi.x - lo.x, hi.y - lo.y)
	var dist := ext * 0.5 + 7.0
	var back := -_start_dir()
	var right := Vector3(-back.z, 0, back.x)
	# Yukarıdan, başlangıcın arkasından (yaklaşık 45°): bütün parkur ve sürü görünür, ufuk görünmez
	overview_look = mid + Vector3(0, 1.0, 0)
	overview_pos = overview_look + back * dist * 0.72 + right * dist * 0.26 + Vector3(0, dist * 0.82, 0)


# ------------------------------------------------------------------ hayalet

## Son deneme uçuşunun yolu (Godot ekseninde); `col` tüpün rengi
func set_ghost(path: PackedVector3Array, col: Color = Color(0.49, 0.83, 0.99, 0.6)) -> void:
	_ghost_path = path
	ghost_mat.albedo_color = col
	ghost_mi.visible = show_ghost and path.size() >= 2
	if path.size() < 2:
		ghost_mi.mesh = null
		return
	var pts := PackedVector3Array()
	for p in path:
		if pts.is_empty() or pts[pts.size() - 1].distance_to(p) > 0.05:
			pts.append(p)
	if pts.size() < 2:
		ghost_mi.mesh = null
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 5
	var r := 0.02
	var prev_ring := []
	for i in pts.size():
		var p := pts[i]
		var t := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var a := t.cross(Vector3.UP)
		if a.length() < 0.05:
			a = t.cross(Vector3.RIGHT)
		a = a.normalized()
		var b := t.cross(a).normalized()
		var ring := []
		for s in sides:
			var ang := TAU * s / sides
			ring.append(p + (a * cos(ang) + b * sin(ang)) * r)
		if not prev_ring.is_empty():
			for s in sides:
				var s2 := (s + 1) % sides
				st.add_vertex(prev_ring[s])
				st.add_vertex(ring[s])
				st.add_vertex(prev_ring[s2])
				st.add_vertex(prev_ring[s2])
				st.add_vertex(ring[s])
				st.add_vertex(ring[s2])
		prev_ring = ring
	ghost_mi.mesh = st.commit()


func set_show_ghost(on: bool) -> void:
	show_ghost = on
	ghost_mi.visible = on and _ghost_path.size() >= 2


# ------------------------------------------------------------------ enkaz

## Düşen drone: son pozundan son hızıyla düşer, takla atar, yere oturur, bir süre yatar ve batar.
## Dönüş: enkazın kaydı (kamera izleyebilsin diye)
func spawn_wreck(tf: Transform3D, vel: Vector3) -> Dictionary:
	if wrecks.size() >= WRECK_MAX:
		wrecks.remove_at(1 if is_same(wrecks[0], focus_wreck) else 0)
	if forest != null:
		vel = forest.bounce(tf.origin, vel)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(tf.origin)
	var axis := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 0.3), rng.randf_range(-1, 1)).normalized()
	var w := {"p": tf.origin, "v": vel.limit_length(14.0), "b": tf.basis.orthonormalized(), "ax": axis,
		"rate": rng.randf_range(5.0, 11.0), "life": 0.0, "landed": false, "flip": rng.randf() < 0.3, "seed": rng.randf()}
	if tf.origin.y <= WRECK_Y + 0.03:
		_land(w)
	wrecks.append(w)
	return w


func _land(w: Dictionary) -> void:
	w["landed"] = true
	var b: Basis = w["b"]
	var f := Vector3(b.x.x, 0, b.x.z)
	if f.length() < 0.05:
		f = Vector3(1, 0, 0)
	f = f.normalized()
	var lying := Basis(f, Vector3.UP, f.cross(Vector3.UP))
	var tilt := (float(w["seed"]) - 0.5) * 0.35
	lying = lying.rotated(f, tilt)
	if bool(w["flip"]):
		lying = lying.rotated(f, PI)
	w["b"] = lying
	var p: Vector3 = w["p"]
	w["p"] = Vector3(p.x, WRECK_Y, p.z)
	w["v"] = Vector3.ZERO
	if Ayarlar.level() > 0 and _t - _last_dust > 0.25 and p.distance_to(cam.global_position) < 30.0:
		_last_dust = _t
		dust.global_position = Vector3(p.x, 0.05, p.z)
		dust.restart()
		dust.emitting = true


func _update_wrecks(dt: float) -> void:
	var keep: Array = []
	for w in wrecks:
		if not bool(w["landed"]):
			var v: Vector3 = w["v"]
			v += Vector3(0, -9.81 * dt, 0)
			v *= maxf(0.0, 1.0 - 0.3 * dt)
			w["v"] = v
			w["p"] = (w["p"] as Vector3) + v * dt
			w["b"] = (w["b"] as Basis).rotated(w["ax"], float(w["rate"]) * dt).orthonormalized()
			if (w["p"] as Vector3).y <= WRECK_Y:
				_land(w)
		else:
			w["life"] = float(w["life"]) + dt
		if float(w["life"]) < WRECK_LIFE or is_same(w, focus_wreck):
			keep.append(w)
	wrecks = keep
	var wm := wreck_mm.multimesh
	var i := 0
	for w in wrecks:
		var sink := 0.0 if is_same(w, focus_wreck) else clampf((float(w["life"]) - (WRECK_LIFE - 0.6)) / 0.6, 0.0, 1.0)
		wm.set_instance_transform(i, Transform3D(w["b"], (w["p"] as Vector3) - Vector3(0, sink * 0.14, 0)))
		i += 1
	wm.visible_instance_count = i


func clear_wrecks() -> void:
	wrecks.clear()
	focus_wreck = {}
	wreck_mm.multimesh.visible_instance_count = 0


# ------------------------------------------------------------------ her kare

## Görünümü günceller. `prev`, `cur`: drone pozları (drone başına POSE sayı; ardışık iki adım),
## `alpha`: aralarındaki konum (0–1). `sel`: izlenen drone (−1: yok); `next_gate`: onun sıradaki
## kapısı; `sensors`: onun mesafe sensörü (ışınlar 0–1, sonda yükseklik) ve menzili; `wind`: onun
## rüzgârı (Godot ekseninde, m/s); `sim_dt`: bu karede geçen simülasyon süresi (duraklatınca 0);
## `delta`: gerçek süre.
func update_view(prev: PackedFloat32Array, cur: PackedFloat32Array, alpha: float, sel: int,
		next_gate: int, sensors: PackedFloat32Array, ray_range: float, wind: Vector3,
		sim_dt: float, delta: float) -> void:
	_t += delta
	var n := cur.size() / POSE
	var use_prev := prev.size() == cur.size()
	var mm := crowd_mm.multimesh
	var dm := disc_mm.multimesh
	var pm := dots_mm.multimesh
	if mm.instance_count < n:
		mm.instance_count = n
		dm.instance_count = n * 4
		pm.instance_count = n
	var vis := 0
	_has_sel = sel >= 0 and sel < n
	var eye_pos := cam.global_position
	for i in n:
		var k := i * POSE
		var tf := pose_tf(cur, k)
		if use_prev:
			tf = lerp_tf(pose_tf(prev, k), tf, alpha)
		if i == sel:
			_sel_tf = tf
			continue
		if i < crowd_mask.size() and crowd_mask[i] == 0:
			continue
		mm.set_instance_transform(vis, tf)
		for h in 4:
			dm.set_instance_transform(vis * 4 + h, tf * (_disc_tf[h] as Transform3D))
		pm.set_instance_transform(vis, Transform3D(Basis(), tf.origin))
		var far := smoothstep(9.0, 20.0, tf.origin.distance_to(eye_pos))
		pm.set_instance_color(vis, Color(UI.ORANGE.r, UI.ORANGE.g, UI.ORANGE.b, far * 0.85))
		vis += 1
	mm.visible_instance_count = vis
	dm.visible_instance_count = vis * 4
	pm.visible_instance_count = vis
	if settle and _has_sel:
		_settle_t += delta
		var f := _sel_tf.basis.x
		f.y = 0.0
		f = f.normalized() if f.length() > 0.05 else Vector3(1, 0, 0)
		var level := Basis(f, Vector3.UP, f.cross(Vector3.UP))
		var k := clampf(_settle_t / 0.8, 0.0, 1.0)
		var q := _sel_tf.basis.get_rotation_quaternion().slerp(level.get_rotation_quaternion(), k * k * (3.0 - 2.0 * k))
		_sel_tf = Transform3D(Basis(q), _sel_tf.origin + Vector3(0, sin(_settle_t * 2.2) * 0.03, 0))
	var show_hero := _has_sel and not hero_hidden
	hero.visible = show_hero and cam_mode != 2
	hero_marker.visible = show_hero and cam_mode == 1 and _sel_tf.origin.y > 0.3
	var hero_far := smoothstep(9.0, 20.0, _sel_tf.origin.distance_to(eye_pos))
	hero_dot.visible = show_hero and cam_mode != 2 and hero_far > 0.01
	if hero_dot.visible:
		hero_dot.position = _sel_tf.origin
		hero_dot.transparency = 1.0 - hero_far
	if show_hero:
		hero.transform = _sel_tf
		hero_marker.position = Vector3(_sel_tf.origin.x, 0.03, _sel_tf.origin.z)
		if settle:
			_spin(0.34, true, delta)
		else:
			_spin(cur[sel * POSE + 10], cur[sel * POSE + 9] > 0.5, sim_dt)
	if _has_sel:
		set_next_gate(next_gate)
		if hover_root != null:
			_set_hover_inside(_sel_tf.origin.distance_to(hover_pos) <= hover_r and not hero_hidden)
	_update_rays(sensors, ray_range)
	_update_wrecks(sim_dt)
	_update_wind(wind, delta)
	_update_camera(delta)
	if forest != null:
		forest.refresh(cam.global_position, _focus, cam_mode == 1)


## Pervaneler: düşük itkide kanatlar görünür ve yavaş döner, itki arttıkça yerlerini bulanık disk alır
func _spin(thrust: float, alive: bool, dt: float) -> void:
	var th := clampf(thrust, 0.0, 1.0) if alive else 0.0
	var disc := smoothstep(0.16, 0.3, th)
	var w := lerpf(0.0, 26.0, clampf(th / 0.2, 0.0, 1.0)) + disc * 60.0
	for k in 4:
		var pv: Node3D = prop_pivots[k]
		pv.rotate_y(-float(spins[k]) * w * dt)
		(prop_blades[k] as MeshInstance3D).visible = disc < 0.95
		var d := prop_discs[k] as MeshInstance3D
		d.visible = disc > 0.02
		d.transparency = 1.0 - disc


func _update_rays(sensors: PackedFloat32Array, ray_range: float) -> void:
	rays_mesh.clear_surfaces()
	var n := sensors.size() - 1
	if not show_rays or n < 1 or not _has_sel or hero_hidden or cam_mode == 2:
		return
	var p := _sel_tf.origin
	var f := _sel_tf.basis.x
	var yaw := atan2(-f.z, f.x)
	var fov := deg_to_rad(120.0)
	rays_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for k in n:
		var a := yaw if n == 1 else yaw - fov * 0.5 + fov * k / float(n - 1)
		var dir := Vector3(cos(a), 0, -sin(a))
		var d := sensors[k] * ray_range
		var c := Color(1.0, 0.45, 0.25, 0.95) if sensors[k] < 0.35 else Color(0.22, 0.74, 0.97, 0.7)
		rays_mesh.surface_set_color(c)
		rays_mesh.surface_add_vertex(p)
		rays_mesh.surface_set_color(c)
		rays_mesh.surface_add_vertex(p + dir * d)
	var alt := sensors[n] * ray_range
	var ac := Color(0.29, 0.87, 0.5, 0.75)
	rays_mesh.surface_set_color(ac)
	rays_mesh.surface_add_vertex(p)
	rays_mesh.surface_set_color(ac)
	rays_mesh.surface_add_vertex(p - Vector3(0, alt, 0))
	rays_mesh.surface_end()


## Rüzgâr: bayraklar rüzgârın estiği yöne döner ve dalgalanır, tohumlar sürüklenir
func _update_wind(wind: Vector3, delta: float) -> void:
	var hw := Vector2(wind.x, wind.z)
	var sp := hw.length()
	_wind_s = lerpf(_wind_s, clampf(sp / 3.5, 0.0, 1.0), 1.0 - exp(-delta * 1.5))
	if sp > 0.2:
		_flag_angle = lerp_angle(_flag_angle, atan2(-wind.z, wind.x), 1.0 - exp(-delta * 1.2))
	for f in flag_nodes:
		var node: Node3D = f
		var wob := sin(_t * (0.7 + _wind_s * 2.0) + float(node.get_meta("offset", 0.0)) * 3.0) * (0.25 - 0.18 * _wind_s)
		node.rotation.y = _flag_angle + wob
	for m in flag_mats:
		(m as ShaderMaterial).set_shader_parameter("strength", _wind_s)
	if seeds != null:
		seeds.emitting = sp > 0.4
		if seeds.emitting:
			var dir := Vector3(wind.x, 0, wind.z) / maxf(sp, 0.01)
			var pm := seeds.process_material as ParticleProcessMaterial
			pm.direction = dir
			pm.initial_velocity_min = sp * 0.85
			pm.initial_velocity_max = sp * 1.15
			seeds.global_position = _focus + Vector3(0, 1.2, 0) - dir * 8.0


# ------------------------------------------------------------------ kamera

func _update_camera(delta: float) -> void:
	var focus := _sel_tf.origin
	var dead := hero_hidden
	if not focus_wreck.is_empty():
		focus = focus_wreck["p"]
	var tracking := (_has_sel or not focus_wreck.is_empty()) and cam_mode != 1
	if not tracking:
		focus = overview_look
	# İzleme yönü: drone'dan sıradaki hedefe (drone ve önündeki kapı birlikte görünür); hedefe çok
	# yakınken uçuş yönü ya da burnun yönü (yumuşak)
	var vel := (focus - _prev_focus) / maxf(delta, 1e-3)
	if focus.distance_to(_prev_focus) > CUT_M:
		cut()
	_prev_focus = focus
	var want_dir := Vector3(_sel_tf.basis.x.x, 0, _sel_tf.basis.x.z)
	var hv := Vector3(vel.x, 0, vel.z)
	if hv.length() > 1.2 and hv.length() < 40.0:
		want_dir = want_dir.normalized().lerp(hv.normalized(), clampf((hv.length() - 1.2) / 2.5, 0.0, 1.0))
	var gates: Array = course.get("gates", [])
	var to_target := Vector3.ZERO
	if _lit_gate >= 0 and _lit_gate < gates.size():
		to_target = _v3(gates[_lit_gate]["pos"]) - focus
	elif hover_root != null:
		to_target = hover_pos - focus
	to_target.y = 0.0
	if to_target.length() > 1.5:
		want_dir = want_dir.normalized().lerp(to_target.normalized(), clampf((to_target.length() - 1.5) / 2.0, 0.0, 0.85))
	if want_dir.length() > 0.05 and not dead:
		want_dir = want_dir.normalized()
		var k := 1.0 - exp(-delta * 2.2)
		_dir = _dir.lerp(want_dir, k).normalized() if _dir.dot(want_dir) > -0.95 and not _cut else want_dir
	_cut = false
	_focus = focus
	cam.attributes = _dof_on if (cam_mode == 0 or cam_mode == 3) and tracking and Ayarlar.dof() else _dof_off
	if cam_mode == 2 and _has_sel and not dead:
		# FPV: drone'un kendi kamerası (burnun 25° yukarısına bakar), yumuşatmasız
		cam.fov = 84.0
		cam.near = 0.02
		cam.global_transform = _sel_tf * fpv_tf
		_cam_ready = false
		return
	cam.fov = 58.0
	cam.near = 0.05
	var want_pos: Vector3
	var want_look: Vector3
	if not tracking:
		want_pos = overview_pos
		want_look = overview_look
	elif cam_mode == 3:
		# Yandan: drone ekranın ortasında, arkasında ufuk
		var right := Vector3(-_dir.z, 0, _dir.x)
		want_pos = focus + right * 3.0 - _dir * 0.5 + Vector3(0, 0.3, 0)
		want_look = focus + _dir * 0.6 + Vector3(0, 0.05, 0)
	else:
		# Takip: arkada ve biraz yukarıda; önündeki kapı görünür
		want_pos = focus - _dir * 3.2 + Vector3(0, 1.1, 0)
		want_look = focus + _dir * 2.6 + Vector3(0, 0.2, 0)
	want_pos.y = maxf(want_pos.y, 0.35)
	if not _cam_ready:
		_cam_pos = want_pos
		_cam_look = want_look
		_cam_ready = true
	var kk := 1.0 - exp(-delta * 5.0)
	_cam_pos = _cam_pos.lerp(want_pos, kk)
	_cam_look = _cam_look.lerp(want_look, kk)
	cam.position = _cam_pos
	if _cam_pos.distance_to(_cam_look) > 0.01:
		var look := (_cam_look - _cam_pos).normalized()
		var to := (focus - _cam_pos).normalized()
		var off := look.angle_to(to)
		if tracking and off > KEEP_RAD:
			look = look.slerp(to, 1.0 - KEEP_RAD / off).normalized()
		cam.look_at(_cam_pos + look, Vector3.UP if absf(look.y) < 0.99 else _dir)


## Kamera bir sonraki karede süzülmeden yerine geçer
func cut() -> void:
	_cam_ready = false
	_cut = true


func cycle_camera() -> int:
	cam_mode = (cam_mode + 1) % CAM_NAMES.size()
	_cam_ready = false
	return cam_mode


func camera_name() -> String:
	return CAM_NAMES[cam_mode]
