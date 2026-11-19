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

const UI := preload("res://academy/ui.gd")
const ASSETS := "res://assets/"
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
var sel_car: MeshInstance3D
var headlight: SpotLight3D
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
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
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
	sel_car = MeshInstance3D.new()
	sel_car.mesh = car_mesh_sel
	root3.add_child(sel_car)
	if wheel_mesh_sel != null:
		for k in 4:
			var w := MeshInstance3D.new()
			w.mesh = wheel_mesh_sel
			w.position = wheels[k]
			sel_car.add_child(w)
			sel_wheels.append(w)
	if wheel_mesh_pop != null:
		wheel_mm = _car_layer(wheel_mesh_pop)
	headlight = SpotLight3D.new()
	headlight.spot_range = 32.0
	headlight.spot_angle = 32.0
	headlight.light_energy = 7.0
	headlight.light_color = Color(1.0, 0.95, 0.82)
	headlight.shadow_enabled = false
	headlight.visible = false
	root3.add_child(headlight)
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
func _pbr(name: String, res: String, scale: float, tint: Color = Color.WHITE, fallback: Color = Color.GRAY) -> BaseMaterial3D:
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


func _facade(name: String, is_night: bool) -> Material:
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
	car_mesh_sel = _variant(m["govde_lod0"], {"boya": _paint(UI.STAR, 0.4, 0.28, 0.25), "cam": _glass(true)})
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


func _set_environment(is_night: bool) -> void:
	night = is_night
	var sky := Sky.new()
	var hdri := _tex(ASSETS + ("gokyuzu/kloppenheim_02_puresky_2k.hdr" if is_night else "gokyuzu/kloofendal_48d_partly_cloudy_puresky_2k.hdr"))
	if hdri != null:
		var pm := PanoramaSkyMaterial.new()
		pm.panorama = hdri
		pm.energy_multiplier = 0.35 if is_night else 1.0
		sky.sky_material = pm
	else:
		var sm := ProceduralSkyMaterial.new()
		if is_night:
			sm.sky_top_color = Color("05080f")
			sm.sky_horizon_color = Color("0f1a2b")
			sm.ground_horizon_color = Color("0f1a2b")
			sm.ground_bottom_color = Color("03050a")
			sm.sun_angle_max = 0.0
		else:
			sm.sky_top_color = Color("4d7fb8")
			sm.sky_horizon_color = Color("b9cfe0")
			sm.ground_horizon_color = Color("b9cfe0")
			sm.ground_bottom_color = Color("2a3a2a")
		sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6 if is_night else 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.04
	env.fog_enabled = true
	env.fog_light_color = Color("0b1220") if is_night else Color("c9d8e6")
	env.fog_density = 0.008 if is_night else 0.0012
	env.fog_aerial_perspective = 0.4
	env.fog_sky_affect = 0.25
	sun.light_energy = 0.1 if is_night else 1.6
	sun.light_color = Color(0.6, 0.7, 1.0) if is_night else Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = not is_night
	sun.directional_shadow_max_distance = 160.0
	headlight.visible = is_night


# ------------------------------------------------------------------ yapı

func _mat(c: Color, rough: float = 0.8) -> StandardMaterial3D:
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
	_set_environment(bool(def.get("night", false)))
	for c in track_root.get_children():
		c.queue_free()
	var left: PackedVector2Array = acad.track_left()
	var right: PackedVector2Array = acad.track_right()
	var center: PackedVector2Array = acad.track_center()
	var n := left.size()
	if n < 3:
		return
	_road_half = left[0].distance_to(right[0]) * 0.5
	var world: Dictionary = JSON.parse_string(acad.world_json(false))
	var city: bool = world.get("crosswalks", []).size() > 0
	# Okul seviyelerinde yayalar çocuk, şehirde yetişkin
	adult_peds = not ("çocuk" in String(def.get("story", "")).to_lower())
	for node in ped_nodes:
		node.queue_free()
	ped_nodes.clear()
	var sidewalk: float = float(world.get("sidewalk_m", 2.0)) if city else 0.0

	# Zemin
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in left + right:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var mid := (lo + hi) * 0.5
	var ext := hi - lo
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(ext.x + 700, ext.y + 700)
	ground.mesh = pm
	ground.position = p3(mid, -0.02)
	ground.material_override = _pbr("leafy_grass", "1k", 0.16, Color(0.85, 0.92, 0.8), Color("4b6b3f"))
	track_root.add_child(ground)

	# Asfalt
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
	var am := _pbr("asphalt_02", "2k", 0.3, Color(0.8, 0.8, 0.82), Color("2c3036"))
	am.cull_mode = BaseMaterial3D.CULL_DISABLED
	asphalt.material_override = am
	track_root.add_child(asphalt)

	# Kenar çizgileri ve kesik orta çizgi
	track_root.add_child(_strip(left, right, 0.35, 0.5, Color("e5e7eb"), false))
	track_root.add_child(_strip(right, left, 0.35, 0.5, Color("e5e7eb"), false))
	track_root.add_child(_dashes(center, Color("f5d76e") if city else Color("e5e7eb")))

	# Şehirde beton bordürlü kaldırım, yarış pistinde kırmızı-beyaz bordür
	if city:
		var walk := _pbr("concrete_pavement", "2k", 0.42, Color(0.92, 0.92, 0.9), Color("7b8494"))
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
	_scenery(center, city, lo, hi, sidewalk, crossings)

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
	var m := _mat(c, 0.6)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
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
	var m := _mat(c, 0.6)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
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
	var m := _mat(Color("f3f4f6"), 0.5)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track_root.add_child(mi)
	# Geçit tabelası: iki yanda direk ve mavi levha
	for s: float in [-1.0, 1.0]:
		var base := c + a * s * (road + sidewalk * 0.6) - t * 2.2
		var pole := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.05
		cyl.bottom_radius = 0.05
		cyl.height = 2.6
		pole.mesh = cyl
		pole.position = p3(base, 1.3)
		pole.material_override = _mat(Color("9aa3ad"), 0.4)
		track_root.add_child(pole)
		var sign := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.7, 0.7, 0.06)
		sign.mesh = bm
		sign.position = p3(base, 2.55)
		sign.rotation.y = atan2(t.y, t.x) + PI * 0.5
		sign.material_override = _mat(Color("2563eb"), 0.5)
		track_root.add_child(sign)


func _scenery(center: PackedVector2Array, city: bool, lo: Vector2, hi: Vector2, sidewalk: float, crossings: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(center.size()) + str(lo))
	lamp_lights.clear()
	var trees: Array = []
	if city:
		_buildings(center, sidewalk, rng)
		_street_furniture(center, sidewalk, rng, trees, crossings)
	else:
		# Yarış pisti: çevreye dağılmış ağaçlar
		var tries := 0
		while trees.size() < 140 and tries < 4000:
			tries += 1
			var p := Vector2(rng.randf_range(lo.x - 80, hi.x + 80), rng.randf_range(lo.y - 80, hi.y + 80))
			var d := _dist_to_track(p, center)
			if d < _road_half + 6.0 or d > 85.0:
				continue
			var sc := rng.randf_range(0.8, 1.4)
			trees.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3(sc, sc * rng.randf_range(0.9, 1.15), sc)), p3(p)))
	_multi(_glb_mesh(ASSETS + "modeller/agac.glb"), trees)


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


## Kaldırım ağaçları ve sokak lambaları (gece lambalar yanar)
func _street_furniture(center: PackedVector2Array, sidewalk: float, rng: RandomNumberGenerator, trees: Array, crossings: Array) -> void:
	var cum := _cumulative(center)
	var total := cum[center.size()]
	var lamps: Array = []
	for side: float in [-1.0, 1.0]:
		var s := rng.randf_range(2.0, 8.0)
		while s < total:
			var at := _at(center, cum, s)
			var p: Vector2 = at[0]
			var t: Vector2 = at[1]
			var nrm := Vector2(-t.y, t.x) * side
			var q := p + nrm * (_road_half + sidewalk - 0.9)
			var near_cw := false
			for cw in crossings:
				if q.distance_to(cw) < 7.0:
					near_cw = true
			if not near_cw and _dist_to_track(q, center) > _road_half + 0.5:
				var sc := rng.randf_range(0.85, 1.2)
				trees.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3(sc, sc, sc)), p3(q, 0.16)))
			s += rng.randf_range(13.0, 18.0)
		s = rng.randf_range(0.0, 10.0)
		while s < total:
			var at := _at(center, cum, s)
			var p: Vector2 = at[0]
			var t: Vector2 = at[1]
			var nrm := Vector2(-t.y, t.x) * side
			var q := p + nrm * (_road_half + 0.75)
			if _dist_to_track(q, center) > _road_half + 0.4:
				var toward := -nrm
				var basis := Basis(Vector3.UP, atan2(toward.y, toward.x))
				lamps.append(Transform3D(basis, p3(q, 0.16)))
			s += 30.0
	_multi(_glb_mesh(ASSETS + "modeller/lamba.glb"), lamps)
	if night:
		for tf: Transform3D in lamps:
			var l := SpotLight3D.new()
			l.position = tf * Vector3(1.5, 7.35, 0.0)
			l.rotation_degrees = Vector3(-90, 0, 0)
			l.spot_range = 16.0
			l.spot_angle = 58.0
			l.light_energy = 7.0
			l.light_color = Color(1.0, 0.82, 0.58)
			l.shadow_enabled = false
			track_root.add_child(l)
			lamp_lights.append(l)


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
				m.mesh = car_mesh_parked[absi(int(pos.x * 7.0 + pos.y * 13.0)) % car_mesh_parked.size()]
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


func _ensure_peds(n: int) -> void:
	if ped_mesh == null:
		ped_mesh = _glb_mesh(ASSETS + "modeller/cocuk.glb")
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
## değişiminin eğriliğinden günceller (hız ayarı ve duraklatma kendiliğinden doğru çıkar)
func _turn_wheels(i: int, p: Vector2, h: float) -> void:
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
	_wheel_pos[i] = p
	_wheel_h[i] = h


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
		_wheel_ready = false
	var nw := 0
	for i in n:
		var k := i * 7
		var x := cur[k]; var y := cur[k + 1]; var h := cur[k + 2]
		if use_prev and cur[k + 4] > 0.5:
			x = lerpf(prev[k], x, alpha)
			y = lerpf(prev[k + 1], y, alpha)
			h = _lerp_angle(prev[k + 2], h, alpha)
		var alive := cur[k + 4] > 0.5
		_turn_wheels(i, Vector2(x, y), h)
		var basis := Basis(Vector3.UP, h)
		if not alive and n > 1:
			# Elenen araba: yere yapışık, soluk bir enkaz (yolda trafik gibi görünmesin)
			basis = basis.scaled(Vector3(1.0, 0.3, 1.0))
		var tf := Transform3D(basis, Vector3(x, 0, -y))
		if i == sel:
			sel_car.transform = tf
			_sel_pos = Vector3(x, 0, -y)
			_sel_dir = Vector3(cos(h), 0, -sin(h))
			for w in sel_wheels.size():
				(sel_wheels[w] as Node3D).transform = _wheel_local(w, i)
			continue
		if alive or n == 1:
			mm.set_instance_transform(na, tf)
			na += 1
			if wm != null:
				for w in 4:
					wm.set_instance_transform(nw, tf * _wheel_local(w, i))
					nw += 1
		else:
			dm.set_instance_transform(nd, tf)
			nd += 1
	_wheel_ready = true
	mm.visible_instance_count = na
	dm.visible_instance_count = nd
	if wm != null:
		wm.visible_instance_count = nw
	sel_car.visible = sel >= 0 and sel < n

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
	if show_rays and sel_car.visible and lidar.size() > 0:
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

	if headlight.visible:
		headlight.position = _sel_pos + Vector3(0, 1.0, 0) + _sel_dir * 2.2
		headlight.look_at(_sel_pos + _sel_dir * 18.0, Vector3.UP)
	_update_camera(delta)


func _update_camera(delta: float) -> void:
	var want_pos: Vector3
	var want_look: Vector3
	if cam_mode == 1 or not sel_car.visible:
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
