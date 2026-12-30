extends SubViewportContainer
## Akademinin 3D görünümü: pist (kaldırımlar, yaya geçitleri, şerit çizgileri), çevre (ağaçlar ya
## da binalar), engeller, yayalar, arabalar (popülasyon tek MultiMesh, seçili araba ayrı),
## seçili arabanın LIDAR ışınları ve kamera görüş alanı, takip ve genel bakış kamerası.
## 2D çekirdek koordinatı (x, y) → 3D (x, yükseklik, −y).
##
## Gerçekçi görünüm: araba Khronos'un "Car Concept" modeli (CC BY 4.0, logoları çıkarılmış ve
## oyuna uyarlanmış hâli: `tools/blender/carconcept.py`); yayalar, ağaçlar, lambalar ve yedek
## sedan Blender'da üretilir (`tools/blender/oyun_varliklari.py`); dokular ve gökyüzü HDRI'leri
## Poly Haven'ın CC0 varlıkları (`res://assets/dokular`, `res://assets/gokyuzu`). Lisanslar:
## `assets/LISANS.md`. Varlıklar açılışta doğrudan dosyadan okunur (editörde içe aktarma
## gerekmez) ve bir kez yüklenip saklanır. Bir varlık okunamazsa bir öncekine (Car Concept →
## sedan → düz renkli kutu) düşülür.

## Çevre (arazi, bitki, şehir, izler): sahne.gd; hava (gökyüzü, güneş, sis, efektler): atmosfer.gd;
## grafik kalitesi: ayarlar.gd. Araba efektleri burada: gaz ve frende öne arkaya, virajda yana yatan
## gövde; frende yanan stop lambaları (kalabalıkta da); izlenen arabada sert frende ve kaymada lastik
## izi ve duman, kazada kıvılcım; gece iki far; yağmurda yağmur.

const UI := preload("res://academy/ui.gd")
const Ayarlar := preload("res://academy/ayarlar.gd")
const Atmosfer := preload("res://academy/atmosfer.gd")
const Sahne := preload("res://academy/sahne.gd")
const BOYA := preload("res://academy/boya.gdshader")
const ASSETS := "res://assets/"
## Arka stop lambalarının arabadaki yeri (Car Concept'te; araba yerel koordinatı)
const TAIL_LIGHTS := [Vector3(-2.12, 0.78, -0.62), Vector3(-2.12, 0.78, 0.62)]
## Arka tekerlerin yere değdiği yer (lastik izi)
const REAR_CONTACT := [Vector3(-1.57, 0.0, -0.83), Vector3(-1.57, 0.0, 0.83)]
## Projenin kendi sedanının teker merkezleri (araba yerel koordinatı; ilk ikisi ön tekerler)
const SEDAN_WHEELS := [Vector3(1.38, 0.335, -0.80), Vector3(1.38, 0.335, 0.80), Vector3(-1.38, 0.335, -0.80), Vector3(-1.38, 0.335, 0.80)]
## Yaya eklemleri (çocuk modelinde, metre): kalça ve omuz yüksekliği, yanlara uzaklık
const HIP_Y := 0.62
const HIP_Z := 0.09
const SHOULDER_Y := 1.06
const SHOULDER_Z := 0.234
const FACADE_SHADER := preload("res://academy/cephe.gdshader")

## Yüklenmiş dokular ve modeller (bütün görünümler paylaşır)
static var _tex_cache := {}
static var _mesh_cache := {}

var vp: SubViewport
var root3: Node3D
var cam: Camera3D
var env: Environment
var sun: DirectionalLight3D
var track_root: Node3D
var world_root: Node3D
var cars_mm: MultiMeshInstance3D
var dead_mm: MultiMeshInstance3D
## İzlenen araba: `sel_root` konum ve yön; gövde (`sel_car`) onun içinde yatar, tekerler yatmaz
var sel_root: Node3D
var sel_car: MeshInstance3D
var headlight: SpotLight3D
var headlight2: SpotLight3D
## İzlenen arabanın stop lambası malzemesi (frende parlar)
var hero_stop: StandardMaterial3D
## Kalabalıkta frende yanan stop lambaları
var brake_mm: MultiMeshInstance3D
## Lastik izleri (halka arabellek) ve duman
var skid_mm: MultiMeshInstance3D
var _skid_next := 0
var _skid_prev := []
var smoke: GPUParticles3D
var sparks: GPUParticles3D
var rain_fx: GPUParticles3D
var _dof_on: CameraAttributesPractical
var _dof_off: CameraAttributesPractical
## Seviyenin havası (atmosfer.gd): gece, yağmur, ad
var atmos := {}
var sahne
var lamp_transforms: Array = []
## Gövde hareketi için her arabanın süzülmüş ivmeleri ve bir önceki hızı
var _fx_long := PackedFloat32Array()
var _fx_lat := PackedFloat32Array()
var _fx_v := PackedFloat32Array()
var _fx_alive := PackedByteArray()
var hero_brake := false
## Görünümün kurulduğu kalite düzeyi (Ayarlar'da değişirse yeni görünüm yeniden kurar)
static var _quality_done := ""
var rays_mi: MeshInstance3D
var rays_mesh: ImmediateMesh
var ped_nodes: Array = []
## Yarışan, elenen, izlenen ve park etmiş arabaların ağları (aynı model, farklı boya)
var car_mesh: ArrayMesh
var car_mesh_dead: ArrayMesh
var car_mesh_sel: ArrayMesh
var car_mesh_parked: Array = []
var ped_mesh: Mesh
## Yürüyen yaya parçaları: gövde, bacak (kalçadan döner), kol (omuzdan döner)
var ped_body: Mesh
var ped_leg: Mesh
var ped_arm: Mesh
## Dönen tekerler: popülasyon için tek çizim, izlenen araba için dört ayrı teker
var wheel_mesh_pop: Mesh
var wheel_mesh_sel: Mesh
## Yüklenen arabanın teker merkezleri, yarıçapı ve dingil mesafesi (Car Concept'te bilgi dosyasından)
var wheels: Array = SEDAN_WHEELS.duplicate()
var wheel_r := 0.335
var wheelbase := 2.76
## Park etmiş aracın modelini çarpışma kutusuna (4,4 × 1,9 m) oturtan ölçek
var parked_scale := Vector3(4.4 / 4.45, 1.0, 1.9 / 1.8)
var wheel_mm: MultiMeshInstance3D
var sel_wheels: Array = []
var _wheel_pos := PackedVector2Array()
var _wheel_h := PackedFloat32Array()
var _wheel_spin := PackedFloat32Array()
var _wheel_steer := PackedFloat32Array()
var _wheel_ready := false
## Yayalar yetişkin mi (şehir) yoksa çocuk mu (okul seviyeleri)
var adult_peds := false
## Yüklü yaya parçalarının türü (−1: yüklenmedi, 0: çocuk, 1: yetişkin)
var _ped_adult := -1
var lamp_lights: Array = []

## 0: takip, 1: genel bakış, 2: üstten yakın
var cam_mode := 0
var overview_pos := Vector3(0, 100, 100)
var overview_look := Vector3.ZERO
var night := false
var show_rays := true
var anim_t := 0.0
var _cam_ready := false
var _cam_pos := Vector3.ZERO
var _cam_look := Vector3.ZERO
var _sel_pos := Vector3.ZERO
var _sel_dir := Vector3.RIGHT
var _road_half := 5.0


func _init() -> void:
	stretch = false
	mouse_filter = Control.MOUSE_FILTER_PASS
	if _quality_done != Ayarlar.quality:
		_quality_done = Ayarlar.quality
		Atmosfer.apply_render_quality()
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Ayarlar.msaa()
	vp.handle_input_locally = false
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(vp)
	root3 = Node3D.new()
	vp.add_child(root3)
	var we := WorldEnvironment.new()
	env = Environment.new()
	we.environment = env
	root3.add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 140.0
	root3.add_child(sun)
	cam = Camera3D.new()
	cam.fov = 55
	cam.far = 1500
	cam.current = true
	root3.add_child(cam)
	track_root = Node3D.new()
	root3.add_child(track_root)
	world_root = Node3D.new()
	root3.add_child(world_root)
	_load_cars()
	cars_mm = _car_layer(car_mesh)
	dead_mm = _car_layer(car_mesh_dead)
	sel_root = Node3D.new()
	root3.add_child(sel_root)
	sel_car = MeshInstance3D.new()
	sel_car.mesh = car_mesh_sel
	sel_root.add_child(sel_car)
	if wheel_mesh_sel != null:
		for k in 4:
			var w := MeshInstance3D.new()
			w.mesh = wheel_mesh_sel
			w.position = wheels[k]
			sel_root.add_child(w)
			sel_wheels.append(w)
	if wheel_mesh_pop != null:
		wheel_mm = _car_layer(wheel_mesh_pop)
	# Gece farları: iki far, yolu ve hacimsel siste huzmeyi aydınlatır
	headlight = _make_headlight(-0.66)
	headlight2 = _make_headlight(0.66)
	_make_effects()
	rays_mesh = ImmediateMesh.new()
	rays_mi = MeshInstance3D.new()
	rays_mi.mesh = rays_mesh
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.vertex_color_use_as_albedo = true
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.no_depth_test = true
	rays_mi.material_override = rm
	rays_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root3.add_child(rays_mi)
	_set_environment(false)


func _make_headlight(z: float) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.spot_range = 42.0
	l.spot_angle = 26.0
	l.spot_attenuation = 0.8
	l.light_energy = 9.0
	l.light_color = Color(1.0, 0.95, 0.84)
	l.light_volumetric_fog_energy = 0.8
	l.shadow_enabled = Ayarlar.level() >= 2
	l.position = Vector3(2.05, 0.72, z)
	l.rotation = Vector3(deg_to_rad(-4.0), deg_to_rad(-90.0), 0.0)
	l.visible = false
	sel_root.add_child(l)
	return l


## Stop lambaları (kalabalık), lastik izi, duman, kıvılcım ve yağmur
func _make_effects() -> void:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.08, 0.05)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.08, 0.04)
	glow.emission_energy_multiplier = 5.0
	var sphere := SphereMesh.new()
	sphere.radius = 0.11
	sphere.height = 0.12
	sphere.radial_segments = 8
	sphere.rings = 4
	sphere.material = glow
	brake_mm = _car_layer(sphere)
	brake_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Lastik izi: yere yatık koyu şeritler, eskidikçe solar
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 0.24)
	quad.orientation = PlaneMesh.FACE_Y
	var sk := StandardMaterial3D.new()
	sk.vertex_color_use_as_albedo = true
	sk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sk.roughness = 0.95
	sk.albedo_color = Color(0.03, 0.03, 0.03)
	quad.material = sk
	skid_mm = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = 600
	mm.visible_instance_count = 0
	skid_mm.multimesh = mm
	skid_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root3.add_child(skid_mm)
	smoke = _particles(64, 1.6, Color(0.82, 0.82, 0.84, 0.35), 0.9, Vector3(0, 0.6, 0), 1.2, 0.0)
	sparks = _particles(48, 0.5, Color(1.0, 0.7, 0.25, 1.0), 0.07, Vector3(0, 3.0, 0), 5.0, -9.8)
	sparks.one_shot = true
	var sm := sparks.draw_pass_1.material as StandardMaterial3D
	sm.emission_enabled = true
	sm.emission = Color(1.0, 0.6, 0.2)
	sm.emission_energy_multiplier = 6.0
	_dof_on = Atmosfer.camera_attributes(true)
	_dof_off = Atmosfer.camera_attributes(false)


func _particles(amount: int, life: float, col: Color, size: float, vel: Vector3, spread_v: float, gravity: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = vel.normalized() if vel.length() > 0.0 else Vector3.UP
	pm.spread = 35.0
	pm.initial_velocity_min = vel.length() * 0.5
	pm.initial_velocity_max = vel.length() * 1.2 + spread_v
	pm.gravity = Vector3(0, gravity, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.6
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 1.6 if gravity == 0.0 else 0.2))
	var ct := CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	var grad := Gradient.new()
	grad.set_color(0, col)
	grad.set_color(1, Color(col.r, col.g, col.b, 0.0))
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


func _make_rain() -> void:
	if rain_fx != null:
		rain_fx.queue_free()
		rain_fx = null
	var amount := Ayarlar.rain_amount()
	if amount <= 0 or not bool(atmos.get("yagmur", false)):
		return
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = 1.1
	p.preprocess = 1.2
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-45, -40, -45), Vector3(90, 60, 90))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(32, 0.5, 32)
	pm.direction = Vector3(0.06, -1.0, 0.03)
	pm.spread = 3.0
	pm.initial_velocity_min = 20.0
	pm.initial_velocity_max = 26.0
	pm.gravity = Vector3(0, -9.8, 0)
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.016, 0.62)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.72, 0.78, 0.86, 0.28)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = m
	p.draw_pass_1 = q
	root3.add_child(p)
	rain_fx = p


## Arabaların bir katmanı (yarışanlar turuncu, elenenler koyu): renk ağın boyasında
func _car_layer(mesh: Mesh) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = 0
	mi.multimesh = mm
	root3.add_child(mi)
	return mi


# ------------------------------------------------------------------ varlıklar

## Dosyadan doku (mipmap'li); okunamazsa null
static func _tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var tex: Texture2D = null
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			tex = ImageTexture.create_from_image(img)
	if tex == null:
		push_warning("doku okunamadı: " + path)
	_tex_cache[path] = tex
	return tex


## glTF modelindeki ilk ağ; okunamazsa null
static func _glb_mesh(path: String) -> Mesh:
	if _mesh_cache.has(path):
		return _mesh_cache[path]
	var mesh: Mesh = null
	if FileAccess.file_exists(path):
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file(path, state) == OK:
			var root := doc.generate_scene(state)
			if root != null:
				for n in root.find_children("*", "MeshInstance3D", true, false):
					mesh = (n as MeshInstance3D).mesh
					break
				if mesh == null:
					for n in root.find_children("*", "ImporterMeshInstance3D", true, false):
						mesh = (n as ImporterMeshInstance3D).mesh.get_mesh()
						break
				root.free()
	if mesh != null:
		_mipmap_textures(mesh)
	else:
		push_warning("model okunamadı: " + path)
	_mesh_cache[path] = mesh
	return mesh


## glTF dosyadan okununca dokular mipmap'siz gelir: uzaktan bakınca desenli dokular (lastik dişi,
## ortam gölgesi) titreşir. Her dokuya bir kez mipmap eklenir (aynı doku birçok malzemede ortak).
static func _mipmap_textures(mesh: Mesh) -> void:
	var done := {}
	for k in mesh.get_surface_count():
		var m := mesh.surface_get_material(k) as BaseMaterial3D
		if m == null:
			continue
		for p in BaseMaterial3D.TEXTURE_MAX:
			var param := p as BaseMaterial3D.TextureParam
			var t := m.get_texture(param)
			if t == null:
				continue
			if not done.has(t):
				done[t] = t
				var img: Image = t.get_image()
				if img != null and not img.has_mipmaps() and not img.is_compressed():
					img.generate_mipmaps()
					done[t] = ImageTexture.create_from_image(img)
			m.set_texture(param, done[t])
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


## Ağdaki, adı verilen malzemeyi taşıyan yüzey (yoksa −1)
static func _surface_named(mesh: Mesh, name: String) -> int:
	for k in mesh.get_surface_count():
		var m := mesh.surface_get_material(k)
		if m != null and m.resource_name == name:
			return k
	return -1


## Modelin bazı yüzeyleri başka malzemeyle değiştirilmiş kopyası (ör. arabanın boyası ve camı);
## `swaps`: malzeme adı → yeni malzeme
static func _variant(mesh: Mesh, swaps: Dictionary) -> ArrayMesh:
	var out := ArrayMesh.new()
	for k in mesh.get_surface_count():
		out.add_surface_from_arrays(mesh.surface_get_primitive_type(k), mesh.surface_get_arrays(k))
		var sm := mesh.surface_get_material(k)
		if sm != null and swaps.has(sm.resource_name):
			sm = swaps[sm.resource_name]
		if sm != null:
			out.surface_set_material(k, sm)
	return out


## Araba camı. İzlenen arabada içi görünen füme cam; kalabalıkta ve park etmiş araçlarda (modelde
## iç mekân yok) opak, parlak koyu cam.
static func _glass(see_through: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = "cam"
	if see_through:
		m.albedo_color = Color(0.03, 0.04, 0.05, 0.5)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	else:
		m.albedo_color = Color(0.025, 0.03, 0.04)
	m.roughness = 0.04
	m.metallic_specular = 1.0
	return m


static func _paint(c: Color, metal: float = 0.45, rough: float = 0.32, glow: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = "boya"
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	m.clearcoat_enabled = true
	m.clearcoat = 0.8
	m.clearcoat_roughness = 0.15
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m


## Fotoğraf taramalı (CC0) doku malzemesi; dünya koordinatında üç yönlü yansıtma (UV gerekmez)
static func _pbr(name: String, res: String, scale: float, tint: Color = Color.WHITE, fallback: Color = Color.GRAY) -> BaseMaterial3D:
	var dir := ASSETS + "dokular/%s/%s_" % [name, name]
	var albedo := _tex(dir + "diff_%s.jpg" % res)
	if albedo == null:
		return _mat(fallback, 0.9)
	var m := ORMMaterial3D.new()
	m.albedo_texture = albedo
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = _tex(dir + "nor_gl_%s.jpg" % res)
	m.orm_texture = _tex(dir + "arm_%s.jpg" % res)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 4.0
	m.uv1_scale = Vector3.ONE * scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


static func _facade(name: String, is_night: bool) -> Material:
	var dir := ASSETS + "dokular/%s/%s_" % [name, name]
	var albedo := _tex(dir + "diff_1k.jpg")
	if albedo == null:
		var m := _mat(Color("8a95a5"))
		m.vertex_color_use_as_albedo = true
		return m
	var sm := ShaderMaterial.new()
	sm.shader = FACADE_SHADER
	sm.set_shader_parameter("wall_albedo", albedo)
	sm.set_shader_parameter("wall_normal", _tex(dir + "nor_gl_1k.jpg"))
	sm.set_shader_parameter("wall_arm", _tex(dir + "arm_1k.jpg"))
	sm.set_shader_parameter("night", 1.0 if is_night else 0.0)
	return sm


func _load_cars() -> void:
	if _load_carconcept():
		return
	var lod1 := _glb_mesh(ASSETS + "modeller/sedan_lod1.glb")
	var lod0 := _glb_mesh(ASSETS + "modeller/sedan_lod0.glb")
	if lod1 == null or lod0 == null:
		# Model yoksa eski kutu araba (boyası köşe rengiyle)
		var box := _make_car_mesh()
		car_mesh = _tinted_box(box, UI.ORANGE, 0.0)
		car_mesh_dead = _tinted_box(box, Color(0.2, 0.22, 0.26), 0.0)
		car_mesh_sel = _tinted_box(box, UI.STAR, 0.35)
		for c in [Color("8b7fd0"), Color("6b7280"), Color("e5e7eb")]:
			car_mesh_parked.append(_tinted_box(box, c, 0.0))
		return
	# Tekersiz gövde ve ayrı teker varsa tekerler döner; yoksa tekerli model durağan kalır
	var body1 := _glb_mesh(ASSETS + "modeller/sedan_lod1_govde.glb")
	var body0 := _glb_mesh(ASSETS + "modeller/sedan_lod0_govde.glb")
	var wheel1 := _glb_mesh(ASSETS + "modeller/teker_lod1.glb")
	var wheel0 := _glb_mesh(ASSETS + "modeller/teker_lod0.glb")
	var spin := body1 != null and body0 != null and wheel1 != null and wheel0 != null
	if spin:
		wheel_mesh_pop = wheel1
		wheel_mesh_sel = wheel0
	car_mesh = _variant(body1 if spin else lod1, {"boya": _paint(UI.ORANGE)})
	car_mesh_dead = _variant(lod1, {"boya": _dead_paint()})
	car_mesh_sel = _variant(body0 if spin else lod0, {"boya": _paint(UI.STAR, 0.4, 0.28, 0.25)})
	car_mesh_parked.clear()
	for c in PARKED_COLORS:
		car_mesh_parked.append(_variant(lod0, {"boya": _paint(c, 0.5, 0.3)}))


const PARKED_COLORS := [Color("3f4c5e"), Color("d9dde3"), Color("7a1f24"), Color("1f2937"), Color("8a8f98")]


static func _dead_paint() -> StandardMaterial3D:
	var m := _paint(Color(0.16, 0.17, 0.19), 0.1, 0.8)
	m.clearcoat_enabled = false
	return m


## Gerçekçi araba: Khronos örnek modellerinden "Car Concept" (Eric Chadwick, © 2024 Darmstadt
## Graphics Group GmbH, CC BY 4.0). Logoları çıkarılmış, ölçüsü çarpışma boyuna (4,4 × 1,9 m)
## getirilmiş, üç ayrıntı düzeyine ayrılmış hâli `tools/blender/carconcept.py` ile üretilir:
## izlenen araba tüm ayrıntısıyla (içi füme camdan görünür), park etmiş araçlar orta düzeyde,
## yarışan kalabalık ve elenenler en hafif düzeyde. Teker konumları bilgi dosyasındadır.
## Dosyalardan biri eksikse false döner (sedana düşülür).
func _load_carconcept() -> bool:
	var dir := ASSETS + "modeller/carconcept_"
	if not FileAccess.file_exists(dir + "bilgi.json"):
		return false
	var info = JSON.parse_string(FileAccess.get_file_as_string(dir + "bilgi.json"))
	if not (info is Dictionary) or not info.has("teker_merkezleri"):
		return false
	var m := {}
	for part in ["govde_lod0", "govde_lod1", "teker_lod0", "teker_lod1", "tam_orta", "tam_lod1"]:
		m[part] = _glb_mesh(dir + part + ".glb")
		if m[part] == null:
			return false
	wheels.clear()
	for c in info["teker_merkezleri"]:
		wheels.append(Vector3(float(c[0]), float(c[1]), float(c[2])))
	wheel_r = float(info["teker_yaricap"])
	wheelbase = float(info["dingil_mesafesi"])
	parked_scale = Vector3.ONE
	wheel_mesh_pop = m["teker_lod1"]
	wheel_mesh_sel = m["teker_lod0"]
	var opaque := _glass(false)
	car_mesh = _variant(m["govde_lod1"], {"boya": _paint(UI.ORANGE), "cam": opaque})
	car_mesh_dead = _variant(m["tam_lod1"], {"boya": _dead_paint(), "cam": opaque})
	# İzlenen arabanın stop lambası ayrı malzeme: frende parlar
	var si := _surface_named(m["govde_lod0"], "stop")
	var hero_swaps := {"boya": _paint(UI.STAR, 0.4, 0.28, 0.25), "cam": _glass(true)}
	if si >= 0:
		var src := m["govde_lod0"].surface_get_material(si) as StandardMaterial3D
		if src != null:
			hero_stop = src.duplicate() as StandardMaterial3D
			hero_stop.emission_enabled = true
			hero_stop.emission = Color(1.0, 0.05, 0.03)
			hero_stop.emission_energy_multiplier = 1.0
			hero_swaps["stop"] = hero_stop
	car_mesh_sel = _variant(m["govde_lod0"], hero_swaps)
	car_mesh_parked.clear()
	for c in PARKED_COLORS:
		car_mesh_parked.append(_variant(m["tam_orta"], {"boya": _paint(c, 0.5, 0.3), "cam": opaque}))
	return true


static func _tinted_box(box: ArrayMesh, c: Color, glow: float) -> ArrayMesh:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = c
	m.roughness = 0.5
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c * glow
	var out := box.duplicate() as ArrayMesh
	out.surface_set_material(0, m)
	return out


static func p3(v: Vector2, h: float = 0.0) -> Vector3:
	return Vector3(v.x, h, -v.y)


## Açılışta (seviye kurulmadan önce) ucuz bir gökyüzü; asıl hava `build` içinde seviyeye göre kurulur
func _set_environment(is_night: bool) -> void:
	atmos = Atmosfer.apply(self, {"hdri": "", "gece": is_night, "sis": 0.0012, "hacim": 0.004, "poz": 1.0}, null)
	night = is_night


## Seviyenin havası: HDRI gökyüzü, güneş, sis, efektler; gece farları ve yağmur
func _apply_atmos(preset: Dictionary) -> void:
	var tex := _tex(Atmosfer.SKY_DIR + String(preset["hdri"]))
	atmos = Atmosfer.apply(self, preset, tex)
	night = bool(atmos.get("gece", false))
	headlight.visible = night
	headlight2.visible = night
	_make_rain()


func _road_paint(c: Color, wear: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = BOYA
	m.set_shader_parameter("color", c)
	m.set_shader_parameter("noise_tex", Sahne.noise_texture())
	m.set_shader_parameter("wear", wear)
	m.set_shader_parameter("wet", 1.0 if bool(atmos.get("yagmur", false)) else 0.0)
	return m


# ------------------------------------------------------------------ yapı

static func _mat(c: Color, rough: float = 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


static func _add_box(st: SurfaceTool, center: Vector3, size: Vector3, c: Color) -> void:
	var h := size * 0.5
	var faces := [
		[Vector3(1, 0, 0), [Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1), Vector3(1, -1, 1)]],
		[Vector3(-1, 0, 0), [Vector3(-1, -1, 1), Vector3(-1, 1, 1), Vector3(-1, 1, -1), Vector3(-1, -1, -1)]],
		[Vector3(0, 1, 0), [Vector3(-1, 1, -1), Vector3(-1, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, -1)]],
		[Vector3(0, -1, 0), [Vector3(-1, -1, 1), Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, -1, 1)]],
		[Vector3(0, 0, 1), [Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(-1, 1, 1), Vector3(-1, -1, 1)]],
		[Vector3(0, 0, -1), [Vector3(-1, -1, -1), Vector3(-1, 1, -1), Vector3(1, 1, -1), Vector3(1, -1, -1)]],
	]
	for f in faces:
		var n: Vector3 = f[0]
		var q: Array = f[1]
		var v: Array = []
		for k in 4:
			v.append(center + (q[k] as Vector3) * h)
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_color(c)
			st.set_normal(n)
			st.add_vertex(v[idx])


## Alçak poligon araba: gövde, kabin, tekerlekler, farlar (uzunluk +X yönünde)
func _make_car_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_box(st, Vector3(0, 0.55, 0), Vector3(4.1, 0.55, 1.8), Color(1, 1, 1))
	_add_box(st, Vector3(-0.35, 1.05, 0), Vector3(2.1, 0.5, 1.55), Color(0.42, 0.5, 0.6))
	_add_box(st, Vector3(1.75, 0.62, 0), Vector3(0.7, 0.42, 1.78), Color(0.92, 0.92, 0.92))
	for sx in [-1.3, 1.3]:
		for sz in [-0.9, 0.9]:
			_add_box(st, Vector3(sx, 0.34, sz), Vector3(0.72, 0.68, 0.3), Color(0.08, 0.08, 0.1))
	for sz in [-0.62, 0.62]:
		_add_box(st, Vector3(2.06, 0.66, sz), Vector3(0.04, 0.16, 0.36), Color(1.6, 1.55, 1.3))
		_add_box(st, Vector3(-2.06, 0.66, sz), Vector3(0.04, 0.16, 0.36), Color(1.2, 0.15, 0.1))
	return st.commit()


func build(acad: Object, def: Dictionary) -> void:
	for c in track_root.get_children():
		c.queue_free()
	lamp_lights.clear()
	lamp_transforms.clear()
	var left: PackedVector2Array = acad.track_left()
	var right: PackedVector2Array = acad.track_right()
	var center: PackedVector2Array = acad.track_center()
	var n := left.size()
	if n < 3:
		return
	_road_half = left[0].distance_to(right[0]) * 0.5
	var world: Dictionary = JSON.parse_string(acad.world_json(false))
	var city: bool = world.get("crosswalks", []).size() > 0
	_apply_atmos(Atmosfer.preset_for(String(def.get("id", "")), bool(def.get("night", false)), city))
	var rain := bool(atmos.get("yagmur", false))
	# Okul seviyelerinde yayalar çocuk, şehirde yetişkin
	adult_peds = not ("çocuk" in String(def.get("story", "")).to_lower())
	for node in ped_nodes:
		node.queue_free()
	ped_nodes.clear()
	_skid_reset()
	var sidewalk: float = float(world.get("sidewalk_m", 2.0)) if city else 0.0

	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in left + right:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var mid := (lo + hi) * 0.5
	var ext := hi - lo

	# Asfalt (yol katmanında: çatlak, yama, birikinti izleri yalnızca yola düşer)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in n:
		var j := (i + 1) % n
		var a := p3(left[i], 0.02); var b := p3(right[i], 0.02)
		var c := p3(left[j], 0.02); var d := p3(right[j], 0.02)
		st.add_vertex(a); st.add_vertex(c); st.add_vertex(b)
		st.add_vertex(b); st.add_vertex(c); st.add_vertex(d)
	var asphalt := MeshInstance3D.new()
	asphalt.mesh = st.commit()
	var worn := Sahne.find_texture(["asphalt"], ["asphalt_02"]) if city else ""
	# Eskimiş asfalt dokusu havadan, yaklaşık 10 m'lik bir alanı kaplar: daha seyrek tekrarlanır
	var am := _pbr(worn if worn != "" else "asphalt_02", "2k", 0.1 if worn != "" else 0.3, Color(0.5, 0.5, 0.52) if worn != "" else Color(0.8, 0.8, 0.82), Color("2c3036"))
	am.cull_mode = BaseMaterial3D.CULL_DISABLED
	if rain:
		# Islak asfalt: pürüzlülük düşer, gökyüzü ve lambalar yansır
		am.roughness = 0.42
		am.albedo_color = am.albedo_color.darkened(0.35)
	asphalt.material_override = am
	asphalt.layers = Sahne.ROAD_LAYER
	track_root.add_child(asphalt)

	# Kenar çizgileri ve kesik orta çizgi (aşınmış yol boyası)
	track_root.add_child(_strip(left, right, 0.35, 0.5, Color("e5e7eb"), false))
	track_root.add_child(_strip(right, left, 0.35, 0.5, Color("e5e7eb"), false))
	track_root.add_child(_dashes(center, Color("f2c94c") if city else Color("e5e7eb")))

	# Şehirde beton bordürlü kaldırım, yarış pistinde kırmızı-beyaz bordür
	if city:
		var paving := Sahne.find_texture(["paving", "pavers", "tile", "cobble", "sidewalk", "brick_floor", "stone_floor"])
		var walk := _pbr(paving if paving != "" else "concrete_pavement", "2k", 0.42 if paving == "" else 0.36, Color(0.92, 0.92, 0.9), Color("7b8494"))
		if rain:
			walk.roughness = 0.55
		track_root.add_child(_band(left, right, sidewalk, 0.16, walk))
		track_root.add_child(_band(right, left, sidewalk, 0.16, walk))
		var curb := _pbr("concrete_floor_02", "1k", 0.6, Color(1.0, 1.0, 0.98), Color("aeb4bc"))
		track_root.add_child(_curb(left, right, curb))
		track_root.add_child(_curb(right, left, curb))
	else:
		track_root.add_child(_curb(left, right, null))
		track_root.add_child(_curb(right, left, null))

	# Başlangıç çizgisi (dama)
	var sl := SurfaceTool.new()
	sl.begin(Mesh.PRIMITIVE_TRIANGLES)
	sl.set_normal(Vector3.UP)
	var along := (center[1] - center[0]).normalized()
	var across := left[0] - right[0]
	var cells := 10
	for k in cells:
		for r in 2:
			var c0 := right[0] + across * (k / float(cells)) + along * (r * 0.7)
			var c1 := c0 + across / float(cells)
			var c2 := c0 + along * 0.7
			var c3 := c1 + along * 0.7
			sl.set_color(Color.WHITE if (k + r) % 2 == 0 else Color(0.08, 0.08, 0.1))
			sl.add_vertex(p3(c0, 0.04)); sl.add_vertex(p3(c2, 0.04)); sl.add_vertex(p3(c1, 0.04))
			sl.add_vertex(p3(c1, 0.04)); sl.add_vertex(p3(c2, 0.04)); sl.add_vertex(p3(c3, 0.04))
	var line := MeshInstance3D.new()
	line.mesh = sl.commit()
	var lm := StandardMaterial3D.new()
	lm.vertex_color_use_as_albedo = true
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	line.material_override = lm
	track_root.add_child(line)

	# Yaya geçitleri
	for cw in world.get("crosswalks", []):
		_crosswalk(cw, float(world.get("sidewalk_m", 2.0)))

	var crossings: Array = []
	for cw in world.get("crosswalks", []):
		crossings.append(Vector2(float(cw["x"]), float(cw["y"])))
	# Çevre: arazi, bitki örtüsü, şehir, yoldaki izler, gece lambaları
	sahne = Sahne.new()
	sahne.build(self, center, left, right, city, sidewalk, crossings, atmos, def)
	lamp_lights = sahne.lamp_lights

	# Genel bakış kamerası
	var dist := maxf(ext.x * 0.95, ext.y * 1.25) + 30.0
	overview_look = p3(mid)
	overview_pos = overview_look + Vector3(0, dist * 0.85, dist * 0.55)
	_cam_ready = false


## Kenardan içeri doğru `inset` uzaklıkta, `w` genişliğinde düz şerit (kenar çizgisi)
func _strip(edge: PackedVector2Array, other: PackedVector2Array, inset: float, w: float, c: Color, _dashed: bool) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var n := edge.size()
	for i in n:
		var j := (i + 1) % n
		var di := (other[i] - edge[i]).normalized()
		var dj := (other[j] - edge[j]).normalized()
		var a := p3(edge[i] + di * inset, 0.035)
		var b := p3(edge[i] + di * (inset + w * 0.3), 0.035)
		var c2 := p3(edge[j] + dj * inset, 0.035)
		var d := p3(edge[j] + dj * (inset + w * 0.3), 0.035)
		st.add_vertex(a); st.add_vertex(c2); st.add_vertex(b)
		st.add_vertex(b); st.add_vertex(c2); st.add_vertex(d)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _road_paint(c, 0.32)
	mi.layers = Sahne.ROAD_LAYER
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _dashes(center: PackedVector2Array, c: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var n := center.size()
	for i in range(0, n, 4):
		var a := center[i]
		var b := center[(i + 1) % n]
		var d := (b - a)
		var side := Vector2(-d.y, d.x).normalized() * 0.08
		st.add_vertex(p3(a - side, 0.036)); st.add_vertex(p3(b - side, 0.036)); st.add_vertex(p3(a + side, 0.036))
		st.add_vertex(p3(a + side, 0.036)); st.add_vertex(p3(b - side, 0.036)); st.add_vertex(p3(b + side, 0.036))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _road_paint(c, 0.4)
	mi.layers = Sahne.ROAD_LAYER
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Kenarın dışında `w` genişliğinde, `h` yüksekliğinde bant (kaldırım): üst yüz ve iki yan yüz
func _band(edge: PackedVector2Array, other: PackedVector2Array, w: float, h: float, m: BaseMaterial3D) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := edge.size()
	for i in n:
		var j := (i + 1) % n
		var oi := (edge[i] - other[i]).normalized()
		var oj := (edge[j] - other[j]).normalized()
		var a := p3(edge[i], h); var b := p3(edge[i] + oi * w, h)
		var c2 := p3(edge[j], h); var d := p3(edge[j] + oj * w, h)
		st.set_normal(Vector3.UP)
		st.add_vertex(a); st.add_vertex(c2); st.add_vertex(b)
		st.add_vertex(b); st.add_vertex(c2); st.add_vertex(d)
		# Dış yan yüz (bina tarafı)
		var out_n := Vector3(oi.x, 0, -oi.y)
		var b0 := p3(edge[i] + oi * w, 0.0); var d0 := p3(edge[j] + oj * w, 0.0)
		st.set_normal(out_n)
		st.add_vertex(b0); st.add_vertex(b); st.add_vertex(d0)
		st.add_vertex(d0); st.add_vertex(b); st.add_vertex(d)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	return mi


## Bordür (pistin duvarı: çekirdekte kenara değen araba çarpmış sayılır). `concrete` verilirse
## şehirdeki beton bordür, verilmezse yarış pistinin kırmızı-beyaz bordürü.
func _curb(edge: PackedVector2Array, other: PackedVector2Array, concrete: BaseMaterial3D) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := edge.size()
	for i in n:
		var j := (i + 1) % n
		var oi := (edge[i] - other[i]).normalized() * 0.45
		var oj := (edge[j] - other[j]).normalized() * 0.45
		var col := Color("d9473b") if (i / 2) % 2 == 0 else Color("eef1f4")
		var h := 0.19 if concrete != null else 0.28
		var a := p3(edge[i], 0.0); var b := p3(edge[j], 0.0)
		var at := p3(edge[i], h); var bt := p3(edge[j], h)
		var ao := p3(edge[i] + oi, h); var bo := p3(edge[j] + oj, h)
		st.set_color(col)
		st.set_normal(Vector3.UP)
		st.add_vertex(at); st.add_vertex(bt); st.add_vertex(ao)
		st.add_vertex(ao); st.add_vertex(bt); st.add_vertex(bo)
		var side := Vector3(-(edge[i] - other[i]).normalized().x, 0, (edge[i] - other[i]).normalized().y)
		st.set_normal(side)
		st.add_vertex(a); st.add_vertex(b); st.add_vertex(at)
		st.add_vertex(at); st.add_vertex(b); st.add_vertex(bt)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	if concrete != null:
		concrete.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = concrete
		return mi
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.7
	mi.material_override = m
	return mi


func _crosswalk(cw: Dictionary, sidewalk: float) -> void:
	var c := Vector2(float(cw["x"]), float(cw["y"]))
	var a := Vector2(float(cw["ax"]), float(cw["ay"]))
	var t := Vector2(-a.y, a.x)
	var road := float(cw["half_len"]) - sidewalk
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var k := -road + 0.6
	while k < road - 0.3:
		var p := c + a * k
		var q0 := p - t * 1.6; var q1 := p + t * 1.6
		var w := a * 0.28
		st.add_vertex(p3(q0 - w, 0.04)); st.add_vertex(p3(q1 - w, 0.04)); st.add_vertex(p3(q0 + w, 0.04))
		st.add_vertex(p3(q0 + w, 0.04)); st.add_vertex(p3(q1 - w, 0.04)); st.add_vertex(p3(q1 + w, 0.04))
		k += 1.0
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _road_paint(Color("eceef0"), 0.28)
	mi.layers = Sahne.ROAD_LAYER
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track_root.add_child(mi)
	# Geçidin iki yanında dur çizgisi (tabelalar sahne.gd'de)
	var stop := SurfaceTool.new()
	stop.begin(Mesh.PRIMITIVE_TRIANGLES)
	stop.set_normal(Vector3.UP)
	for s: float in [-1.0, 1.0]:
		var q := c + t * s * 2.6
		var p0 := q - a * road + t * s * 0.0
		var p1 := q + a * road
		var w := t * s * 0.4
		stop.add_vertex(p3(p0, 0.038)); stop.add_vertex(p3(p1, 0.038)); stop.add_vertex(p3(p0 + w, 0.038))
		stop.add_vertex(p3(p0 + w, 0.038)); stop.add_vertex(p3(p1, 0.038)); stop.add_vertex(p3(p1 + w, 0.038))
	var smi := MeshInstance3D.new()
	smi.mesh = stop.commit()
	smi.material_override = _road_paint(Color("eceef0"), 0.3)
	smi.layers = Sahne.ROAD_LAYER
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track_root.add_child(smi)


static func _dist_to_track(p: Vector2, center: PackedVector2Array) -> float:
	var dmin := INF
	for i in range(0, center.size(), 2):
		dmin = minf(dmin, p.distance_squared_to(center[i]))
	return sqrt(dmin)


## Pist boyunca `s` metredeki nokta ve teğet (`cum`: birikimli uzunluk)
static func _at(center: PackedVector2Array, cum: PackedFloat32Array, s: float) -> Array:
	var n := center.size()
	s = fposmod(s, cum[n])
	var lo := 0
	var hi := n
	while hi - lo > 1:
		var m := (lo + hi) / 2
		if cum[m] <= s:
			lo = m
		else:
			hi = m
	var a := center[lo]
	var b := center[(lo + 1) % n]
	var seg := cum[lo + 1] - cum[lo]
	var f := 0.0 if seg <= 0.0 else (s - cum[lo]) / seg
	return [a.lerp(b, f), (b - a).normalized()]


static func _cumulative(center: PackedVector2Array) -> PackedFloat32Array:
	var n := center.size()
	var cum := PackedFloat32Array()
	cum.resize(n + 1)
	for i in n:
		cum[i + 1] = cum[i] + center[i].distance_to(center[(i + 1) % n])
	return cum


## Yol boyunca, iki yanda sıra sıra binalar: sıvalı ve tuğla cepheler, pencere ızgarası, düz çatı
func _buildings(center: PackedVector2Array, sidewalk: float, rng: RandomNumberGenerator) -> void:
	var cum := _cumulative(center)
	var total := cum[center.size()]
	var st := [SurfaceTool.new(), SurfaceTool.new()]
	for x in st:
		x.begin(Mesh.PRIMITIVE_TRIANGLES)
	var roof := SurfaceTool.new()
	roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tints := [Color(1.0, 0.97, 0.92), Color(0.96, 0.9, 0.8), Color(0.86, 0.9, 0.95), Color(0.98, 0.86, 0.76), Color(0.9, 0.93, 0.88), Color(0.8, 0.82, 0.85)]
	var clear := _road_half + sidewalk + 0.4
	var placed: Array = []
	for side: float in [-1.0, 1.0]:
		var s := rng.randf_range(0.0, 6.0)
		while s < total - 4.0:
			var w := rng.randf_range(10.0, 18.0)
			var depth := rng.randf_range(9.0, 14.0)
			var h := 3.0 * float(rng.randi_range(2, 7))
			var at := _at(center, cum, s + w * 0.5)
			var p: Vector2 = at[0]
			var t: Vector2 = at[1]
			var nrm := Vector2(-t.y, t.x) * side
			var setback := _road_half + sidewalk + 0.8 + rng.randf_range(0.0, 1.5)
			var c := p + nrm * (setback + depth * 0.5)
			var hw := t * (w * 0.5)
			var hd := nrm * (depth * 0.5)
			var corners := [c - hw - hd, c + hw - hd, c + hw + hd, c - hw + hd]
			var ok := true
			for q in corners + [c, c - hd, c + hd]:
				if _dist_to_track(q, center) < clear:
					ok = false
					break
			var radius := Vector2(w, depth).length() * 0.5
			if ok:
				for b in placed:
					if c.distance_to(b[0]) < (radius + float(b[1])) * 0.8:
						ok = false
						break
			if ok:
				placed.append([c, radius])
				var tint: Color = tints[rng.randi() % tints.size()]
				var which := rng.randi() % 2
				var u := rng.randf_range(0.0, 3.2)
				for k in 4:
					var q0: Vector2 = corners[k]
					var q1: Vector2 = corners[(k + 1) % 4]
					_wall(st[which], q0, q1, h, tint, u, c)
					u += q0.distance_to(q1)
				roof.set_normal(Vector3.UP)
				for idx in [0, 1, 2, 0, 2, 3]:
					roof.add_vertex(p3(corners[idx], h))
			s += w + rng.randf_range(0.6, 3.0) if ok else 5.0
	var names := ["painted_plaster_wall", "red_brick_03"]
	for k in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = st[k].commit()
		mi.material_override = _facade(names[k], night)
		track_root.add_child(mi)
	var rm := MeshInstance3D.new()
	rm.mesh = roof.commit()
	var rmat := _pbr("concrete_floor_02", "1k", 0.25, Color(0.7, 0.7, 0.7), Color("8b9099"))
	rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	rm.material_override = rmat
	track_root.add_child(rm)


## Bir duvar: UV metre (x duvar boyunca, y yükseklik), köşe rengi binanın tonu, normal dışa doğru
static func _wall(st: SurfaceTool, q0: Vector2, q1: Vector2, h: float, tint: Color, u0: float, c: Vector2) -> void:
	var d := (q1 - q0)
	var len := d.length()
	var out := Vector2(d.y, -d.x).normalized()
	if out.dot((q0 + q1) * 0.5 - c) < 0.0:
		out = -out
	var n3 := Vector3(out.x, 0, -out.y)
	var a := p3(q0, 0.0)
	var b := p3(q1, 0.0)
	var a2 := p3(q0, h)
	var b2 := p3(q1, h)
	var verts := [[a, Vector2(u0, 0.0)], [b, Vector2(u0 + len, 0.0)], [b2, Vector2(u0 + len, h)],
		[a, Vector2(u0, 0.0)], [b2, Vector2(u0 + len, h)], [a2, Vector2(u0, h)]]
	for v in verts:
		st.set_normal(n3)
		st.set_color(tint)
		st.set_uv(v[1])
		st.add_vertex(v[0])


## Aynı modelden çok sayıda (ağaçlar, lambalar) tek çizimde
func _multi(mesh: Mesh, transforms: Array) -> void:
	if mesh == null or transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for k in transforms.size():
		mm.set_instance_transform(k, transforms[k])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	track_root.add_child(mi)


## Görünümdeki dünyanın engelleri (her nesilde dünya değişir)
func set_world(world: Dictionary) -> void:
	for c in world_root.get_children():
		c.queue_free()
	for o in world.get("obstacles", []):
		var kind: String = o["kind"]
		var pos := Vector2(float(o["x"]), float(o["y"]))
		var ang := float(o["angle"])
		var node := Node3D.new()
		node.position = p3(pos)
		node.rotation.y = ang
		world_root.add_child(node)
		match kind:
			"cone":
				var m := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.03
				cm.bottom_radius = 0.3
				cm.height = 0.78
				m.mesh = cm
				m.position.y = 0.39
				m.material_override = _mat(UI.ORANGE, 0.5)
				node.add_child(m)
				var band := MeshInstance3D.new()
				var bm := CylinderMesh.new()
				bm.top_radius = 0.15
				bm.bottom_radius = 0.19
				bm.height = 0.12
				band.mesh = bm
				band.position.y = 0.45
				band.material_override = _mat(Color.WHITE, 0.4)
				node.add_child(band)
			"barrel":
				var m := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.5
				cm.bottom_radius = 0.5
				cm.height = 1.0
				m.mesh = cm
				m.position.y = 0.5
				m.material_override = _mat(Color("f97316"), 0.5)
				node.add_child(m)
				for y in [0.35, 0.7]:
					var band := MeshInstance3D.new()
					var bm := CylinderMesh.new()
					bm.top_radius = 0.515
					bm.bottom_radius = 0.515
					bm.height = 0.1
					band.mesh = bm
					band.position.y = y
					band.material_override = _mat(Color.WHITE, 0.4)
					node.add_child(band)
			"barrier":
				var hl := float(o["half_len"])
				var hw := float(o["half_wid"])
				var conc: Mesh = _glb_mesh(ASSETS + "modeller/beton_bariyer.glb")
				if conc != null:
					# Beton "New Jersey" bariyerler yan yana: çarpışma kutusunu tam doldurur
					var k := maxi(1, int(round(hl * 2.0 / 1.56)))
					var seg := hl * 2.0 / k
					for j in k:
						var b := MeshInstance3D.new()
						b.mesh = conc
						b.position = Vector3(-hl + seg * (j + 0.5), 0.0, 0.0)
						b.scale = Vector3(seg / 1.564, 1.0, maxf(hw * 2.0, 0.44) / 0.44)
						node.add_child(b)
				else:
					var m := MeshInstance3D.new()
					var bm := BoxMesh.new()
					bm.size = Vector3(hl * 2.0, 0.55, hw * 2.0)
					m.mesh = bm
					m.position.y = 0.28
					m.material_override = _mat(Color("dc2626"), 0.6)
					node.add_child(m)
					var top := MeshInstance3D.new()
					var tm := BoxMesh.new()
					tm.size = Vector3(hl * 1.6, 0.4, hw * 2.0)
					top.mesh = tm
					top.position.y = 0.75
					top.material_override = _mat(Color("f8fafc"), 0.6)
					node.add_child(top)
			_:
				# Park etmiş araç: çarpışma kutusuyla (2,2 × 0,95 m yarı boyut) aynı büyüklükte;
				# renk konumdan seçilir, her nesilde aynı yerde aynı renk
				var m := MeshInstance3D.new()
				var pick := absi(int(pos.x * 7.0 + pos.y * 13.0))
				var covered: Mesh = _glb_mesh(ASSETS + "modeller/ortulu_araba_lod0.glb") if pick % 4 == 3 else null
				if covered != null:
					# Brandayla örtülü araba (Poly Haven, CC0): 4,38 × 1,79 m, kutuya oturtulur
					m.mesh = covered
					m.scale = Vector3(4.4 / 4.38, 1.0, 1.9 / 1.789)
				else:
					m.mesh = car_mesh_parked[pick % car_mesh_parked.size()]
					m.scale = parked_scale
				node.add_child(m)


## Yürüme ve koşma: adım sıklığı yayanın bu karede aldığı yoldan çıkar (hız ayarı ve duraklatmayla
## uyumlu); bekleyen yaya hareketsiz durur. Koşarken salınım büyür ve gövde öne eğilir.
func _animate_walker(node: Node3D, q: Vector2, heading: float, speed: float) -> void:
	var last = node.get_meta("last_q") if node.has_meta("last_q") else null
	var moved := 0.0
	if last is Vector2 and (last as Vector2).distance_to(q) < 1.0:
		moved = (last as Vector2).distance_to(q)
	node.set_meta("last_q", q)
	var phase: float = node.get_meta("phase", 0.0)
	var run := speed > 2.0
	var step := 0.45 + 0.13 * speed
	if speed > 0.05:
		phase = fmod(phase + moved / step * PI, TAU)
	else:
		# Durunca bacaklar yavaşça bir araya gelir
		phase = lerpf(phase, round(phase / PI) * PI, 0.15)
	node.set_meta("phase", phase)
	var legs: Array = node.get_meta("legs", [])
	var arms: Array = node.get_meta("arms", [])
	var swing := sin(phase)
	var leg_amp := (0.75 if run else 0.42) if speed > 0.05 else 0.0
	var arm_amp := (0.65 if run else 0.32) if speed > 0.05 else 0.0
	if legs.size() == 2:
		(legs[0] as Node3D).rotation.z = swing * leg_amp
		(legs[1] as Node3D).rotation.z = -swing * leg_amp
		(arms[0] as Node3D).rotation.z = -swing * arm_amp
		(arms[1] as Node3D).rotation.z = swing * arm_amp
	var bob := absf(sin(phase)) * (0.06 if run else 0.03) if speed > 0.05 else 0.0
	node.position = p3(q, bob)
	node.rotation = Vector3(0.0, heading, -0.13 if run else 0.0)


const SHIRTS := [Color("e4b62a"), Color("3b82c4"), Color("d9467a"), Color("2f9e6e"), Color("e46a2a"), Color("8b5cf6"), Color("f2f2f2"), Color("c0392b")]


## Yaya modeli: gerçekçi çocuk ya da yetişkin (`tools/blender/insanlar.py`), yoksa eski çocuk modeli.
## Parçalar aynı eklem düzeninde (kalça, omuz): yürüme kodu ikisinde de aynı çalışır.
func _ensure_peds(n: int) -> void:
	if ped_mesh == null or _ped_adult != int(adult_peds):
		_ped_adult = int(adult_peds)
		ped_mesh = _glb_mesh(ASSETS + "modeller/cocuk.glb")
		var pre := ASSETS + "modeller/" + ("insan_yetiskin_" if adult_peds else "insan_cocuk_")
		if FileAccess.file_exists(pre + "govde.glb") and FileAccess.file_exists(pre + "bacak.glb") and FileAccess.file_exists(pre + "kol.glb"):
			ped_body = _glb_mesh(pre + "govde.glb")
			ped_leg = _glb_mesh(pre + "bacak.glb")
			ped_arm = _glb_mesh(pre + "kol.glb")
		else:
			ped_body = _glb_mesh(ASSETS + "modeller/cocuk_govde.glb")
			ped_leg = _glb_mesh(ASSETS + "modeller/cocuk_bacak.glb")
			ped_arm = _glb_mesh(ASSETS + "modeller/cocuk_kol.glb")
	while ped_nodes.size() < n:
		var node := Node3D.new()
		if ped_body != null and ped_leg != null and ped_arm != null:
			var k := ped_nodes.size()
			# Yan genişlik çarpışma çapına (0,7 m) eşit; çocuk 1,3 m, yetişkin 1,75 m. Ölçek her
			# parçaya ayrı verilir, eklemler ölçeksiz döner (bacak dönerken bükülmesin).
			var sc := Vector3(1.25, 1.35, 1.25) if adult_peds else Vector3(1.0, 1.0, 1.25)
			var shirt := StandardMaterial3D.new()
			shirt.albedo_color = SHIRTS[(k * 5 + 3) % SHIRTS.size()]
			shirt.roughness = 0.85
			var body := MeshInstance3D.new()
			body.mesh = ped_body
			body.scale = sc
			var si := _surface_named(ped_body, "tisort")
			if si >= 0:
				body.set_surface_override_material(si, shirt)
			node.add_child(body)
			var legs := []
			var arms := []
			for side: float in [-1.0, 1.0]:
				var hip := Node3D.new()
				hip.position = Vector3(0.0, HIP_Y * sc.y, side * HIP_Z * sc.z)
				var leg := MeshInstance3D.new()
				leg.mesh = ped_leg
				leg.scale = sc
				hip.add_child(leg)
				node.add_child(hip)
				legs.append(hip)
				var shoulder := Node3D.new()
				shoulder.position = Vector3(0.0, SHOULDER_Y * sc.y, side * SHOULDER_Z * sc.z)
				var arm := MeshInstance3D.new()
				arm.mesh = ped_arm
				arm.scale = sc
				var ai := _surface_named(ped_arm, "tisort")
				if ai >= 0:
					arm.set_surface_override_material(ai, shirt)
				shoulder.add_child(arm)
				node.add_child(shoulder)
				arms.append(shoulder)
			node.set_meta("legs", legs)
			node.set_meta("arms", arms)
			world_root.get_parent().add_child(node)
			ped_nodes.append(node)
			continue
		if ped_mesh != null:
			var k := ped_nodes.size()
			var person := MeshInstance3D.new()
			person.mesh = ped_mesh
			# Yan genişlik çarpışma çapına (0,7 m) eşit: ekranda değmeden "çarptı" görünmesin.
			# Çocuk 1,3 m; yetişkin 1,75 m.
			person.scale = Vector3(1.25, 1.35, 1.25) if adult_peds else Vector3(1.0, 1.0, 1.25)
			var shirt := _surface_named(ped_mesh, "tisort")
			if shirt >= 0:
				var sm := StandardMaterial3D.new()
				sm.albedo_color = SHIRTS[(k * 5 + 3) % SHIRTS.size()]
				sm.roughness = 0.85
				person.set_surface_override_material(shirt, sm)
			node.add_child(person)
			world_root.get_parent().add_child(node)
			ped_nodes.append(node)
			continue
		var body := MeshInstance3D.new()
		# Gövde yarıçapı çekirdekteki çarpışma yarıçapıyla aynı (WALKER_RADIUS = 0,35 m):
		# ekranda değmeden "çarptı" görünmesin
		var cm := CapsuleMesh.new()
		cm.radius = 0.35
		cm.height = 1.35
		body.mesh = cm
		body.position.y = 0.85
		body.material_override = _mat(UI.PED, 0.6)
		node.add_child(body)
		var head := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.17
		sm.height = 0.34
		head.mesh = sm
		head.position.y = 1.66
		head.material_override = _mat(Color("f1c9a5"), 0.7)
		node.add_child(head)
		world_root.get_parent().add_child(node)
		ped_nodes.append(node)


# ------------------------------------------------------------------ her kare

static func _lerp_angle(a: float, b: float, t: float) -> float:
	return a + wrapf(b - a, -PI, PI) * t


## Tekerlerin dönüşünü arabanın bu karede kat ettiği yoldan, ön tekerlerin direksiyon açısını yön
## değişiminin eğriliğinden günceller (hız ayarı ve duraklatma kendiliğinden doğru çıkar). Gövde
## hareketi için ivmeler de yoldan çıkar: boyuna ivme v·dv/ds, yanal ivme v²·dh/ds (zamandan bağımsız).
func _turn_wheels(i: int, p: Vector2, h: float, v: float = 0.0) -> void:
	if _wheel_ready:
		var d := p - _wheel_pos[i]
		var ds := d.length()
		if ds < 6.0:
			var forward := d.dot(Vector2(cos(h), sin(h))) >= 0.0
			var sgn := 1.0 if forward else -1.0
			_wheel_spin[i] = fmod(_wheel_spin[i] + sgn * ds / wheel_r, TAU)
			if ds > 0.02:
				var dh := wrapf(h - _wheel_h[i], -PI, PI)
				var steer := clampf(atan(dh / ds * wheelbase) * sgn, -0.6, 0.6)
				_wheel_steer[i] = lerpf(_wheel_steer[i], steer, 0.3)
				var a_long := clampf(v * (v - _fx_v[i]) / ds, -14.0, 10.0)
				var a_lat := clampf(v * v * dh / ds, -14.0, 14.0)
				_fx_long[i] = lerpf(_fx_long[i], a_long, 0.18)
				_fx_lat[i] = lerpf(_fx_lat[i], a_lat, 0.18)
			elif ds < 0.002:
				_fx_long[i] = lerpf(_fx_long[i], 0.0, 0.1)
				_fx_lat[i] = lerpf(_fx_lat[i], 0.0, 0.1)
	_wheel_pos[i] = p
	_wheel_h[i] = h
	_fx_v[i] = v


## İzlenen araba: stop lambası, sert frende ya da kaymada lastik izi ve duman
func _hero_fx(i: int, tf: Transform3D, v: float, alive: bool, braking: bool, delta: float) -> void:
	if hero_stop != null:
		var base := 2.2 if night else 0.8
		hero_stop.emission_energy_multiplier = 8.0 if braking and alive else base
	var skid := alive and v > 4.0 and (_fx_long[i] < -6.5 or absf(_fx_lat[i]) > 7.5)
	var pts := []
	for c in REAR_CONTACT:
		pts.append(tf * (c as Vector3) + Vector3(0, 0.025, 0))
	if skid and _skid_prev.size() == 2:
		for k in 2:
			_skid_segment(_skid_prev[k], pts[k], clampf(maxf(-_fx_long[i] - 6.0, absf(_fx_lat[i]) - 7.0) / 4.0, 0.25, 1.0))
	_skid_prev = pts if skid else []
	smoke.emitting = skid and Ayarlar.level() >= 1
	if skid:
		smoke.global_position = (pts[0] + pts[1]) * 0.5 + Vector3(0, 0.25, 0)


func _skid_segment(a: Vector3, b: Vector3, strength: float) -> void:
	var d := b - a
	var length := d.length()
	if length < 0.02 or length > 3.0:
		return
	var mm := skid_mm.multimesh
	var x := d / length
	var z := x.cross(Vector3.UP).normalized()
	var basis := Basis(x * length, Vector3.UP, z)
	mm.set_instance_transform(_skid_next, Transform3D(basis, (a + b) * 0.5))
	mm.set_instance_color(_skid_next, Color(0.02, 0.02, 0.02, 0.55 * strength))
	_skid_next = (_skid_next + 1) % mm.instance_count
	mm.visible_instance_count = maxi(mm.visible_instance_count, _skid_next if _skid_next > 0 else mm.instance_count)


func _skid_reset() -> void:
	if skid_mm != null:
		skid_mm.multimesh.visible_instance_count = 0
	_skid_next = 0
	_skid_prev = []


var _last_crash_fx := -10.0


func _crash_fx(pos: Vector3) -> void:
	if anim_t - _last_crash_fx < 0.35 or Ayarlar.level() == 0:
		return
	_last_crash_fx = anim_t
	sparks.global_position = pos + Vector3(0, 0.6, 0)
	sparks.restart()
	sparks.emitting = true


## `w`. tekerin araba içindeki dönüşümü: ön tekerler direksiyonla döner, hepsi aksı çevresinde döner
func _wheel_local(w: int, i: int) -> Transform3D:
	var steer := _wheel_steer[i] if w < 2 else 0.0
	return Transform3D(Basis(Vector3.UP, steer) * Basis(Vector3(0, 0, -1), _wheel_spin[i]), wheels[w])


## `cur` ve `prev`: [x, y, yön, hız, hayatta, ilerleme, bitiş] × N; `alpha` aradaki konum.
func update_view(prev: PackedFloat32Array, cur: PackedFloat32Array, alpha: float, sel: int,
		walkers: PackedFloat32Array, ray_angles: PackedFloat32Array, lidar: PackedFloat32Array,
		cam_fov_deg: float, cam_range: float, delta: float) -> void:
	anim_t += delta
	var n := cur.size() / 7
	var mm := cars_mm.multimesh
	var dm := dead_mm.multimesh
	if mm.instance_count != n:
		mm.instance_count = n
		dm.instance_count = n
	var na := 0
	var nd := 0
	var use_prev := prev.size() == cur.size()
	var wm: MultiMesh = wheel_mm.multimesh if wheel_mm != null else null
	if wm != null and wm.instance_count != n * 4:
		wm.instance_count = n * 4
	if _wheel_spin.size() != n:
		_wheel_spin.resize(n)
		_wheel_spin.fill(0.0)
		_wheel_steer.resize(n)
		_wheel_steer.fill(0.0)
		_wheel_pos.resize(n)
		_wheel_h.resize(n)
		_fx_long.resize(n)
		_fx_long.fill(0.0)
		_fx_lat.resize(n)
		_fx_lat.fill(0.0)
		_fx_v.resize(n)
		_fx_v.fill(0.0)
		_fx_alive.resize(n)
		_fx_alive.fill(1)
		_wheel_ready = false
	var bm := brake_mm.multimesh
	if bm.instance_count != n * 2:
		bm.instance_count = n * 2
	var nb := 0
	var cam_pos := cam.global_position
	var nw := 0
	for i in n:
		var k := i * 7
		var x := cur[k]; var y := cur[k + 1]; var h := cur[k + 2]
		var v := cur[k + 3]
		if use_prev and cur[k + 4] > 0.5:
			x = lerpf(prev[k], x, alpha)
			y = lerpf(prev[k + 1], y, alpha)
			h = _lerp_angle(prev[k + 2], h, alpha)
			v = lerpf(prev[k + 3], v, alpha)
		var alive := cur[k + 4] > 0.5
		_turn_wheels(i, Vector2(x, y), h, v)
		var pos := Vector3(x, 0, -y)
		var basis := Basis(Vector3.UP, h)
		if not alive and n > 1:
			# Elenen araba: yere yapışık, soluk bir enkaz (yolda trafik gibi görünmesin)
			basis = basis.scaled(Vector3(1.0, 0.3, 1.0))
		var tf := Transform3D(basis, pos)
		# Gövde hareketi: frende burun iner, gazda kalkar; virajda dışa yatar. Tekerler yerde kalır.
		var pitch := clampf(_fx_long[i] * 0.0045, -0.045, 0.04)
		var roll := clampf(_fx_lat[i] * 0.0035, -0.04, 0.04)
		var tilt := Transform3D(Basis(Vector3.RIGHT, roll) * Basis(Vector3.BACK, pitch), Vector3(0, -absf(pitch) * 0.5, 0))
		var braking := alive and v > 1.0 and _fx_long[i] < -2.0
		# Kaza anı: yakındaysa kıvılcım
		if _fx_alive[i] == 1 and not alive and n > 1 and (i == sel or pos.distance_to(cam_pos) < 45.0):
			_crash_fx(pos)
		_fx_alive[i] = 1 if alive else 0
		if i == sel:
			sel_root.transform = tf
			sel_car.transform = tilt if alive else Transform3D()
			_sel_pos = pos
			_sel_dir = Vector3(cos(h), 0, -sin(h))
			for w in sel_wheels.size():
				(sel_wheels[w] as Node3D).transform = _wheel_local(w, i)
			_hero_fx(i, tf, v, alive, braking or (hero_brake and v > 0.5), delta)
			continue
		if alive or n == 1:
			var body := tf * tilt
			mm.set_instance_transform(na, body)
			na += 1
			if wm != null:
				for w in 4:
					wm.set_instance_transform(nw, tf * _wheel_local(w, i))
					nw += 1
			if braking:
				for t in TAIL_LIGHTS:
					bm.set_instance_transform(nb, Transform3D(Basis(), body * (t as Vector3)))
					nb += 1
		else:
			dm.set_instance_transform(nd, tf)
			nd += 1
	_wheel_ready = true
	mm.visible_instance_count = na
	dm.visible_instance_count = nd
	bm.visible_instance_count = nb
	if wm != null:
		wm.visible_instance_count = nw
	sel_root.visible = sel >= 0 and sel < n
	if rain_fx != null:
		rain_fx.global_position = cam_pos + Vector3(0, 16, 0) + (_sel_dir * 8.0 if sel_root.visible else Vector3.ZERO)

	# Yayalar: [x, y, yön_x, yön_y, hız] × M
	var m := walkers.size() / 5
	_ensure_peds(m)
	for i in ped_nodes.size():
		var node: Node3D = ped_nodes[i]
		node.visible = i < m
		if i < m:
			var b := i * 5
			var q := Vector2(walkers[b], walkers[b + 1])
			var d := Vector2(walkers[b + 2], walkers[b + 3])
			_animate_walker(node, q, atan2(d.y, d.x), walkers[b + 4])

	# LIDAR ışınları ve kamera görüş alanı
	rays_mesh.clear_surfaces()
	if show_rays and sel_root.visible and lidar.size() > 0:
		var heading := atan2(-_sel_dir.z, _sel_dir.x)
		var origin := _sel_pos + Vector3(0, 0.75, 0) + _sel_dir * 1.0
		rays_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
		var rng := 1.0
		for v in lidar:
			rng = maxf(rng, v)
		for r in mini(ray_angles.size(), lidar.size()):
			var a := heading + ray_angles[r]
			var dir := Vector3(cos(a), 0, -sin(a))
			var d := lidar[r]
			var near := d < rng * 0.35
			var c := Color(1.0, 0.45, 0.25, 0.95) if near else Color(0.22, 0.74, 0.97, 0.75)
			rays_mesh.surface_set_color(c)
			rays_mesh.surface_add_vertex(origin)
			rays_mesh.surface_set_color(c)
			rays_mesh.surface_add_vertex(origin + dir * d)
		if cam_fov_deg > 0.0:
			for s: float in [-1.0, 1.0]:
				var a := heading + s * deg_to_rad(cam_fov_deg) * 0.5
				var dir := Vector3(cos(a), 0, -sin(a))
				var c := Color(0.91, 0.47, 0.98, 0.55)
				rays_mesh.surface_set_color(c)
				rays_mesh.surface_add_vertex(origin + Vector3(0, 0.3, 0))
				rays_mesh.surface_set_color(c)
				rays_mesh.surface_add_vertex(origin + Vector3(0, 0.3, 0) + dir * cam_range)
		rays_mesh.surface_end()

	_update_camera(delta)


func _update_camera(delta: float) -> void:
	var want_pos: Vector3
	var want_look: Vector3
	# Takip ve yandan kamerada uzak bulanıklığı (Ultra), genel bakışta keskin
	cam.attributes = _dof_on if (cam_mode == 0 or cam_mode == 3) and sel_root.visible and Ayarlar.dof() else _dof_off
	if cam_mode == 1 or not sel_root.visible:
		want_pos = overview_pos
		want_look = overview_look
	elif cam_mode == 2:
		want_pos = _sel_pos + Vector3(0, 38, 0) - _sel_dir * 10.0
		want_look = _sel_pos + _sel_dir * 6.0
	elif cam_mode == 3:
		# Yandan: arabanın sağ yanında, biraz geride; tekerler ve önündeki yaya geçidi görünür.
		# Yana uzaklık 3,8 m: araba yolun en sağındayken bile kamera kaldırımın üstünde kalır,
		# binaların içine girmez (binalar yol ortasından en az 8,8 m uzakta).
		var right := Vector3(-_sel_dir.z, 0, _sel_dir.x)
		want_pos = _sel_pos + right * 3.8 - _sel_dir * 1.2 + Vector3(0, 2.3, 0)
		want_look = _sel_pos + _sel_dir * 5.0 + Vector3(0, 0.7, 0)
	else:
		want_pos = _sel_pos - _sel_dir * 11.0 + Vector3(0, 5.2, 0)
		want_look = _sel_pos + _sel_dir * 7.0 + Vector3(0, 1.0, 0)
	if not _cam_ready:
		_cam_pos = want_pos
		_cam_look = want_look
		_cam_ready = true
	var k := 1.0 - exp(-delta * 3.5)
	_cam_pos = _cam_pos.lerp(want_pos, k)
	_cam_look = _cam_look.lerp(want_look, k)
	cam.position = _cam_pos
	if _cam_pos.distance_to(_cam_look) > 0.01:
		cam.look_at(_cam_look, Vector3.UP)


func cycle_camera() -> int:
	cam_mode = (cam_mode + 1) % 4
	return cam_mode


## 3D görünüm ekranın gerçek piksel çözünürlüğünde çizilir. Arayüz 1600 × 900 tabanından ölçeklendiği
## için esneyen kapsayıcı görünümü mantıksal boyutta çizip büyütürdü (büyük ekranda bulanık); bu yüzden
## kapsayıcı esnemez (stretch = false), görünümün boyutu burada piksel olarak verilir ve kapsayıcı 1/k
## ölçekle yerine sığar. Çarpan grafik kalitesine bağlı (Ayarlar.render_scale); hiçbir zaman mantıksal
## boyutun altına inmez.
func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_VISIBILITY_CHANGED:
		_fit_pixels.call_deferred()
	elif what == NOTIFICATION_ENTER_TREE:
		# Tam ekrana geçişte mantıksal boyut aynı kalabilir; pencere boyutu değişince de yeniden ölç
		var root := get_tree().root
		if not root.size_changed.is_connected(_fit_pixels):
			root.size_changed.connect(_fit_pixels, CONNECT_DEFERRED)
		_fit_pixels.call_deferred()
	elif what == NOTIFICATION_EXIT_TREE:
		var root := get_tree().root
		if root.size_changed.is_connected(_fit_pixels):
			root.size_changed.disconnect(_fit_pixels)


func _fit_pixels() -> void:
	if vp == null or not is_inside_tree() or size.x < 2.0 or size.y < 2.0:
		return
	var parent := get_parent() as CanvasItem
	var s := parent.get_global_transform_with_canvas().get_scale() if parent != null else Vector2.ONE
	var k := maxf(1.0, minf(absf(s.x), absf(s.y)) * Ayarlar.render_scale())
	var px := Vector2i(roundi(size.x * k), roundi(size.y * k))
	if vp.size != px:
		vp.size = px
	# Kapsayıcı görünümü kendi boyutunda (piksel) çizer; 1/k ölçekle yerine sığar
	scale = Vector2(size.x / px.x, size.y / px.y)
