extends SubViewportContainer
## Uçak Akademisi'nin 3D görünümü: seviyenin havası (atmosfer.gd), kırsal çevre (sahne.gd: düz arazi,
## uzak tepeler, tarlalar, ağaç kümeleri; uçuş hattının ve pistin uzatılmış ekseninin çevresi
## ağaçsız), havaalanı ve rota.
##
## Havaalanı: asfalt pist (lastik izleri, onarım yamaları), gerçek pist işaretleri (eşik çizgileri,
## pusula yönünden pist numaraları "09"/"27", eksen çizgisi, kenar çizgileri; iniş seviyelerinde nişan
## noktasında teker koyma bölgesi ve nişan noktası işaretleri), kenar ışıkları (eşikte yeşil, sonda
## kırmızı), iniş seviyelerinde PAPI (dört kutu; izlenen uçağın süzülüş açısına göre kırmızı/beyaz) ve
## yaklaşma ışıkları, taksi yolu ve apron (sarı çizgiler, bekleme çizgileri, mavi kenar ışıkları),
## hangarlar, kule, yakıt kamyonu, park etmiş uçaklar, rüzgâr tulumu (seviyenin rüzgârıyla döner,
## sakin havada sarkar), çit ve tabelalar. Rota noktaları büyük halkalar (yarıçap rotadan; sıradaki
## yeşil, diğerleri buz mavisi) ve yere inen soluk ışık sütunları; son deneme uçuşunun yolu (hayalet).
##
## Uçaklar: kalabalık tek MultiMesh (sade model, şeritleri turuncu), kazaya uğrayanlar yanık enkaz,
## rotayı bitiren ya da pistte duranlar bir an yeşil; izlenen uçak ayrıntılı modelle (kanatçıklar,
## irtifa ve istikamet dümeni pozdaki kumandalarla döner; pervane döner, güç artınca bulanık disk;
## seyrüsefer ışıkları ve yanıp sönen beacon; akşamda iniş farı). Teker koyunca lastik dumanı,
## kazada duman. Uzaktaki uçaklar ekranda sabit boyutlu ışık noktaları. Kameralar: takip, pilot gözü,
## kule (uçağı izleyen, yakınlaşan), yandan, genel.
##
## Modeller tools/blender/ucak_varliklari.py'den (ucak_bilgi.json, havaalani_bilgi.json); bir model
## okunamazsa basit kutular çizilir. Koordinatlar Godot ekseninde; `NnsimAirfield` dönüşümü kendisi yapar.

const UI := preload("res://academy/ui.gd")
const WorldView := preload("res://academy/world_view.gd")
const Ayarlar := preload("res://academy/ayarlar.gd")
const Atmosfer := preload("res://academy/atmosfer.gd")
const Sahne := preload("res://academy/sahne.gd")
const M := "res://assets/modeller/"
## Pozun öğe sayısı (çekirdekteki gibi): konum, ileri, yukarı, hayatta, motor, rota noktası, irtifa
## dümeni, kanatçık, istikamet dümeni, yerde
const POSE := 16
const CAM_NAMES := ["takip", "pilot gözü", "kule", "yandan", "genel"]
const WRECK_MAX := 24
const WRECK_LIFE := 5.0
const DONE_LIFE := 1.6
const RING_NEXT := Color(0.3, 1.0, 0.5)
const RING_OTHER := Color(0.62, 0.84, 1.0)
const HERO_PAINT := Color("e8b923")
const DONE_PAINT := Color("3fd47a")
const PAPI_RED := Color(1.0, 0.12, 0.08)
const PAPI_WHITE := Color(1.0, 0.97, 0.9)

## Ekranda en az birkaç piksel kalınlığında çizgi (rota halkaları, ışık sütunları, hayalet): ağ çizginin
## orta noktalarını ve dışa doğru birim yönleri taşır; kalınlık kameraya uzaklıkla büyür.
const LINE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec4 color : source_color = vec4(1.0);
uniform float energy = 1.0;
uniform float base_r = 0.3;
uniform float min_px = 1.5;
uniform float near_fade = 0.0;
varying float vfade;

void vertex() {
	vec3 wc = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = length(wc - CAMERA_POSITION_WORLD);
	float px = 2.0 * d / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	VERTEX += NORMAL * max(base_r, px * min_px);
	vfade = near_fade > 0.0 ? clamp((d - 4.0) / near_fade, 0.0, 1.0) : 1.0;
}

void fragment() {
	ALBEDO = color.rgb * COLOR.rgb * energy;
	ALPHA = clamp(color.a * COLOR.a * vfade, 0.0, 1.0);
}
"""

## Pistin asfaltı: iki ölçekte doku (tekrar görünmesin), 60 m'lik onarım yamaları, teker koyma
## bölgelerinde eksen çevresinde lastik izleri, tozlu kenarlar
const RUNWAY_SHADER := """
shader_type spatial;
render_mode cull_back;
uniform sampler2D asphalt_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 origin = vec3(0.0);
uniform vec3 dir = vec3(1.0, 0.0, 0.0);
uniform float width_m = 30.0;
uniform vec2 rubber = vec2(60.0, 520.0);
uniform vec2 rubber2 = vec2(300.0, 740.0);
uniform float rubber_amount = 1.0;
uniform float scale = 0.11;
uniform vec3 tint : source_color = vec3(1.0);
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 d = normalize(dir);
	vec3 l = vec3(d.z, 0.0, -d.x);
	vec3 rel = wpos - origin;
	float a = dot(rel, d);
	float b = dot(rel, l);
	mat2 rot = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8));
	vec2 uv = wpos.xz * scale;
	vec2 uv2 = rot * uv * 0.7 + vec2(0.37, 0.11);
	float k = smoothstep(0.4, 0.6, texture(noise_tex, wpos.xz * 0.02).r);
	vec3 alb = mix(texture(asphalt_albedo, uv).rgb, texture(asphalt_albedo, uv2).rgb, k);
	vec3 arm = mix(texture(asphalt_arm, uv).rgb, texture(asphalt_arm, uv2).rgb, k);
	vec3 nrm = mix(texture(asphalt_normal, uv).rgb, texture(asphalt_normal, uv2).rgb, k);
	float seg = floor(a / 60.0) + floor((b + width_m) / (width_m * 0.5)) * 7.0;
	float patch_tone = fract(sin(seg * 12.9898) * 43758.5453);
	alb *= tint * (0.9 + 0.16 * patch_tone);
	float streak = texture(noise_tex, vec2(a * 0.004, b * 0.21)).r;
	float zone = smoothstep(rubber.x, rubber.x + 60.0, a) * (1.0 - smoothstep(rubber.y - 140.0, rubber.y, a));
	float zone2 = smoothstep(rubber2.x, rubber2.x + 120.0, a) * (1.0 - smoothstep(rubber2.y - 60.0, rubber2.y, a)) * 0.55;
	float lane = exp(-pow(b / (width_m * 0.2), 2.0));
	float rub = clamp((zone + zone2) * lane * (0.35 + 0.8 * streak) * rubber_amount, 0.0, 1.0);
	alb = mix(alb, alb * 0.36, rub * 0.85);
	float edge = smoothstep(width_m * 0.5 - 3.0, width_m * 0.5, abs(b));
	alb = mix(alb, alb * 1.12 + vec3(0.035, 0.03, 0.02), edge * 0.6);
	ALBEDO = alb;
	NORMAL_MAP = nrm;
	AO = arm.r;
	AO_LIGHT_AFFECT = 0.3;
	ROUGHNESS = mix(arm.g, arm.g * 0.75, rub);
	METALLIC = 0.0;
	SPECULAR = 0.35;
}
"""

static var _quality_done := false
static var _line_shader: Shader

var vp: SubViewport
var root3: Node3D
var cam: Camera3D
var env: Environment
var sun: DirectionalLight3D
## Saha ve havaalanı (seviye başına bir kez); sahne.gd de buraya ekler
var track_root: Node3D
var atmos := {}
var sahne
var route: Dictionary = {}
var def: Dictionary = {}
var landing := false
var dusk := false
## Pistin çerçevesi
var rw_start := Vector3.ZERO
var rw_dir := Vector3(1, 0, 0)
var rw_left := Vector3(0, 0, -1)
var rw_len := 800.0
var rw_wid := 30.0
## Apronun yanı: pistten aprona doğru birim yön
var apron_side := Vector3(0, 0, 1)
var rest_height := 1.0

## ucak_bilgi.json
var info: Dictionary = {}
var crowd_mm: MultiMeshInstance3D
var wreck_mm: MultiMeshInstance3D
var done_mm: MultiMeshInstance3D
var dots_mm: MultiMeshInstance3D
var hero_dot: MeshInstance3D
var hero: Node3D
var hero_body: MeshInstance3D
var hero_marker: MeshInstance3D
## Kumanda yüzeyleri: [{mi, axis, sign, max, idx, cur}]
var surfaces: Array = []
var prop_pivot: Node3D
var prop_blades: MeshInstance3D
var prop_disc: MeshInstance3D
var beacon_mat: StandardMaterial3D
var nav_lights: Array = []
var landing_light: SpotLight3D
var eye_tf := Transform3D()
var _wheel_l := Vector3(-0.35, -1.0, -1.25)
var _wheel_r := Vector3(-0.35, -1.0, 1.25)
## İzlenen uçak gizli mi (sınavda düşünce enkazı gösterilir)
var hero_hidden := false
## Kameranın izlediği enkaz (sınavda düşen uçak)
var focus_wreck: Dictionary = {}
## Uçuş havada bitti (rota bitti, süre doldu, kayboldu): fizik durdu, uçak son hızıyla süzülür
var coast := false
var _coast_vel := Vector3.ZERO
var _coast_off := Vector3.ZERO
var _coast_t := 0.0

## Rota noktaları: [{ring, pos, r}]
var rings: Array = []
var _ring_next_mat: ShaderMaterial
var _ring_other_mat: ShaderMaterial
var _lit_ring := -2
var _disc_mi: MeshInstance3D
var papi_units: Array = []
var papi_pos := Vector3.ZERO
var papi_glide := 3.0
var sock_root: Node3D
var sock_full: Node3D
var sock_limp: Node3D
var _sock_yaw := 0.0
var _sock_s := 0.0
var tower_eye := Vector3(200, 14, 160)
var _beacon_t := 0.0
var _t := 0.0

## Pist ışıklarının uzaktan görünen parıltıları (akşam); kamera yakınlaşınca (kule) gizlenir
var glint_nodes: Array = []
var ghost_mi: MeshInstance3D
var ghost_mat: ShaderMaterial
var show_ghost := true
var _ghost_path := PackedVector3Array()

var wrecks: Array = []
var dones: Array = []
var puffs: Array = []
var smokes: Array = []
var _puff_i := 0
var _smoke_i := 0

## 0: takip, 1: pilot gözü, 2: kule, 3: yandan, 4: genel
var cam_mode := 0
var overview_pos := Vector3(0, 600, 600)
var overview_look := Vector3.ZERO
var _cam_ready := false
var _cam_pos := Vector3.ZERO
var _cam_look := Vector3.ZERO
## Takip ve yandan kamerası uçağa göre yumuşar: konumun ve bakılan noktanın uçağa göre farkı
var _cam_off := Vector3.ZERO
var _look_off := Vector3.ZERO
var _cam_fov := 55.0
var _prev_focus := Vector3.ZERO
var _dir := Vector3(1, 0, 0)
var _pitch := 0.0
var _has_sel := false
var _sel_tf := Transform3D()
var _sel_index := -1
var _dof_on: CameraAttributesPractical
var _dof_off: CameraAttributesPractical
var _orbit := 0.0
## Hızlı ileri sürerken kamera yavaşça döner (görüntü donmuş görünmesin)
var drift := false


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	if not _quality_done:
		_quality_done = true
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
	root3.add_child(sun)
	cam = Camera3D.new()
	cam.fov = 55
	cam.near = 0.3
	cam.far = 14000
	cam.current = true
	root3.add_child(cam)
	track_root = Node3D.new()
	root3.add_child(track_root)
	_make_planes()
	_make_fx()
	_dof_on = Atmosfer.camera_attributes(true)
	_dof_off = Atmosfer.camera_attributes(false)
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


# ------------------------------------------------------------------ yardımcılar

static func _json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}


static func _v3(a) -> Vector3:
	if a is Vector3:
		return a
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


static func _glow(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.roughness = 0.35
	return m


static func _paint(c: Color, rough: float = 0.38) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = "serit"
	m.albedo_color = c
	m.roughness = rough
	m.metallic = 0.05
	m.clearcoat_enabled = true
	m.clearcoat = 0.5
	return m


## Pozdan dönüşüm: ileri (+X), yukarı (+Y), üçüncü eksen ileri × yukarı (sağ kanat)
static func pose_tf(p: PackedFloat32Array, k: int) -> Transform3D:
	var fwd := Vector3(p[k + 3], p[k + 4], p[k + 5])
	var up := Vector3(p[k + 6], p[k + 7], p[k + 8])
	var b := Basis(fwd, up, fwd.cross(up)).orthonormalized()
	return Transform3D(b, Vector3(p[k], p[k + 1], p[k + 2]))


## İki poz arası; yeniden başlayan (ışınlanan) uçakta ara konum yok
static func lerp_tf(a: Transform3D, b: Transform3D, t: float) -> Transform3D:
	if a.origin.distance_squared_to(b.origin) > 900.0:
		return b
	var q := a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), t)
	return Transform3D(Basis(q), a.origin.lerp(b.origin, t))


func _mm(mesh: Mesh, shadows: bool, colors: bool = false) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.mesh = mesh
	mm.instance_count = 0
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root3.add_child(mi)
	return mi


## Ekranda kalın görünen çizgi malzemesi (LINE_SHADER)
static func line_mat(c: Color, energy: float, base_r: float, min_px: float, near_fade: float = 0.0) -> ShaderMaterial:
	if _line_shader == null:
		_line_shader = Shader.new()
		_line_shader.code = LINE_SHADER
	var m := ShaderMaterial.new()
	m.shader = _line_shader
	m.set_shader_parameter("color", c)
	m.set_shader_parameter("energy", energy)
	m.set_shader_parameter("base_r", base_r)
	m.set_shader_parameter("min_px", min_px)
	m.set_shader_parameter("near_fade", near_fade)
	return m


## Çizginin ağı: her noktada çevresine `sides` köşe (hepsi noktanın kendisinde, NORMAL dışa doğru
## birim yön; kalınlığı gölgelendirici verir). `cols` verilirse nokta başına renk.
static func tube_mesh(pts: PackedVector3Array, closed: bool, sides: int = 6, cols: PackedColorArray = PackedColorArray()) -> ArrayMesh:
	var n := pts.size()
	if n < 2:
		return null
	var verts := PackedVector3Array()
	var nrms := PackedVector3Array()
	var colors := PackedColorArray()
	var idx := PackedInt32Array()
	var count := n + (1 if closed else 0)
	for i in count:
		var p := pts[i % n]
		var prv := pts[(i - 1 + n) % n] if (closed or i > 0) else p
		var nxt := pts[(i + 1) % n] if (closed or i < n - 1) else p
		var t := nxt - prv
		t = t.normalized() if t.length() > 1e-5 else Vector3.RIGHT
		var a := t.cross(Vector3.UP)
		if a.length() < 0.05:
			a = t.cross(Vector3.RIGHT)
		a = a.normalized()
		var b := t.cross(a).normalized()
		var c := cols[i % n] if cols.size() == n else Color.WHITE
		for s in sides:
			var ang := TAU * s / sides
			verts.append(p)
			nrms.append(a * cos(ang) + b * sin(ang))
			colors.append(c)
	for i in count - 1:
		for s in sides:
			var s2 := (s + 1) % sides
			var i0 := i * sides + s
			var i1 := i * sides + s2
			var j0 := (i + 1) * sides + s
			var j1 := (i + 1) * sides + s2
			idx.append_array(PackedInt32Array([i0, j0, i1, i1, j0, j1]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = nrms
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _line_node(mesh: Mesh, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 40.0
	(parent if parent != null else track_root).add_child(mi)
	return mi


## Ekranda sabit boyutlu, yumuşak kenarlı ışık noktası (renk örnek başına ya da `c`)
static func dot_mesh(size: float, c: Color, glow: float = 1.0) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.fixed_size = true
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(c.r * glow, c.g * glow, c.b * glow, c.a)
	m.disable_fog = true
	var soft := GradientTexture2D.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.42, 0.55, 0.75, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(0.05, 0.05, 0.05, 0.6), Color(0, 0, 0, 0.25), Color(0, 0, 0, 0)])
	soft.gradient = g
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	m.albedo_texture = soft
	q.material = m
	return q


## Işık parıltısı (yalnızca parlak çekirdek, koyu halesiz): pist ışıkları ve PAPI uzaktan
static func glint_mesh(size: float, c: Color, energy: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.fixed_size = true
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(c.r * energy, c.g * energy, c.b * energy, 1.0)
	m.disable_fog = true
	m.no_depth_test = false
	var soft := GradientTexture2D.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	soft.gradient = g
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	m.albedo_texture = soft
	q.material = m
	return q


# ------------------------------------------------------------------ uçaklar

func _make_planes() -> void:
	info = _json(M + "ucak_bilgi.json")
	var lod0 := WorldView._glb_mesh(M + "ucak_lod0.glb")
	var lod1 := WorldView._glb_mesh(M + "ucak_lod1.glb")
	var hero_paint := _paint(HERO_PAINT)
	var crowd_paint := StandardMaterial3D.new()
	crowd_paint.albedo_color = Color.WHITE
	crowd_paint.vertex_color_use_as_albedo = true
	crowd_paint.roughness = 0.4
	var burnt := _paint(Color(0.16, 0.15, 0.14), 0.9)
	burnt.clearcoat_enabled = false
	var burnt2 := _paint(Color(0.09, 0.085, 0.08), 0.95)
	burnt2.clearcoat_enabled = false
	var dark_glass := _paint(Color(0.03, 0.03, 0.03), 0.6)
	var hero_mesh: Mesh
	var crowd_mesh: Mesh
	var wreck_mesh: Mesh
	var done_mesh: Mesh
	if lod0 != null and lod1 != null:
		var bi := WorldView._surface_named(lod0, "beacon")
		if bi >= 0 and lod0.surface_get_material(bi) is StandardMaterial3D:
			beacon_mat = (lod0.surface_get_material(bi) as StandardMaterial3D).duplicate()
		else:
			beacon_mat = _glow(Color(1, 0.1, 0.05), 6.0)
		beacon_mat.emission_enabled = true
		hero_mesh = WorldView._variant(lod0, {"serit": hero_paint, "beacon": beacon_mat})
		crowd_mesh = WorldView._variant(lod1, {"serit": crowd_paint})
		wreck_mesh = WorldView._variant(lod1, {"govde": burnt, "serit": burnt2, "cam": dark_glass, "pervane_disk": burnt2,
			"fener_sol": burnt2, "fener_sag": burnt2, "fener_beyaz": burnt2, "beacon": burnt2})
		done_mesh = WorldView._variant(lod1, {"serit": _paint(DONE_PAINT)})
	else:
		beacon_mat = _glow(Color(1, 0.1, 0.05), 6.0)
		hero_mesh = _box_plane(HERO_PAINT)
		crowd_mesh = _box_plane(UI.ORANGE)
		wreck_mesh = _box_plane(Color(0.15, 0.14, 0.13))
		done_mesh = _box_plane(DONE_PAINT)
	crowd_mm = _mm(crowd_mesh, true, true)
	wreck_mm = _mm(wreck_mesh, true)
	wreck_mm.multimesh.instance_count = WRECK_MAX
	wreck_mm.multimesh.visible_instance_count = 0
	done_mm = _mm(done_mesh, true)
	done_mm.multimesh.instance_count = 64
	done_mm.multimesh.visible_instance_count = 0

	hero = Node3D.new()
	root3.add_child(hero)
	hero_body = MeshInstance3D.new()
	hero_body.mesh = hero_mesh
	hero.add_child(hero_body)
	# Kumanda yüzeyleri: menteşe merkezinde, menteşe ekseni çevresinde (ucak_bilgi.json)
	var ky: Dictionary = info.get("kumanda_yuzeyleri", {})
	# Pozdaki kumandalar: irtifa dümeni k+12, kanatçık k+13, istikamet dümeni k+14
	for item in [["kanatcik_sol", 13], ["kanatcik_sag", 13], ["irtifa_dumeni", 12], ["istikamet_dumeni", 14]]:
		var d: Dictionary = ky.get(item[0], {})
		if d.is_empty():
			continue
		var m := WorldView._glb_mesh(M + String(d.get("dosya", "")))
		if m == null:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = WorldView._variant(m, {"serit": hero_paint})
		mi.position = _v3(d.get("mentese_merkezi", [0, 0, 0]))
		hero.add_child(mi)
		surfaces.append({"mi": mi, "axis": _v3(d.get("mentese_ekseni", [0, 0, 1])).normalized(),
			"sign": float(d.get("pozitif_komut_isareti", 1)), "max": deg_to_rad(float(d.get("azami_sapma_derece", 20.0))),
			"idx": int(item[1]), "cur": 0.0})
	# Pervane: göbekte, +X çevresinde (kokpitten bakınca saat yönünde)
	var pr: Dictionary = info.get("pervane", {})
	prop_pivot = Node3D.new()
	prop_pivot.position = _v3(pr.get("gobek_merkezi", [2.13, 0.2, 0.0]))
	hero.add_child(prop_pivot)
	prop_blades = MeshInstance3D.new()
	prop_blades.mesh = WorldView._glb_mesh(M + String(pr.get("dosya", "ucak_pervane.glb")))
	prop_pivot.add_child(prop_blades)
	prop_disc = MeshInstance3D.new()
	prop_disc.mesh = WorldView._glb_mesh(M + String(pr.get("disk_dosyasi", "ucak_pervane_disk.glb")))
	prop_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prop_pivot.add_child(prop_disc)
	if prop_blades.mesh == null:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.05, 1.9, 0.14)
		prop_blades.mesh = bm
	# Pilotun gözü
	var kg: Dictionary = info.get("kokpit_gozu", {})
	var look := _v3(kg.get("bakis", [0.9982, -0.05989, 0.0])).normalized()
	eye_tf = Transform3D(Basis.looking_at(look, Vector3.UP), _v3(kg.get("konum", [0.05, 0.54, -0.26])))
	var lt: Dictionary = info.get("lastik_temas_noktalari", {})
	_wheel_l = _v3(lt.get("sol_ana", [-0.35, -1.0, -1.25]))
	_wheel_r = _v3(lt.get("sag_ana", [-0.35, -1.0, 1.25]))
	# Seyrüsefer ışıkları ve iniş farı (yalnızca akşam yakılır)
	var fn: Dictionary = info.get("fenerler", {})
	for item in [["sol_kirmizi", Color(1, 0.15, 0.1)], ["sag_yesil", Color(0.2, 1, 0.3)], ["kuyruk_beyaz", Color(1, 1, 0.95)]]:
		var ol := OmniLight3D.new()
		ol.position = _v3(fn.get(item[0], [0, 0, 0]))
		ol.light_color = item[1]
		ol.omni_range = 4.0
		ol.light_energy = 1.2
		ol.shadow_enabled = false
		ol.visible = false
		hero.add_child(ol)
		nav_lights.append(ol)
	landing_light = SpotLight3D.new()
	landing_light.position = _v3(fn.get("inis_feneri", [0.58, 0.87, -2.17]))
	var ld := _v3(fn.get("inis_feneri_yonu", [0.998, -0.06, 0.0])).normalized()
	landing_light.basis = Basis.looking_at(Vector3(ld.x, ld.y - 0.08, ld.z).normalized(), Vector3.UP)
	landing_light.spot_range = 260.0
	landing_light.spot_angle = 13.0
	landing_light.light_energy = 9.0
	landing_light.light_color = Color(1.0, 0.95, 0.85)
	landing_light.shadow_enabled = false
	landing_light.visible = false
	hero.add_child(landing_light)
	hero.visible = false
	# Genel bakışta izlenen uçağın altında yerde sarı halka
	hero_marker = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 8.5
	tm.outer_radius = 10.0
	tm.rings = 48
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
	dm.mesh = dot_mesh(0.014, Color.WHITE)
	dm.instance_count = 0
	dots_mm.multimesh = dm
	dots_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root3.add_child(dots_mm)
	hero_dot = MeshInstance3D.new()
	hero_dot.mesh = dot_mesh(0.022, UI.STAR)
	hero_dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hero_dot.visible = false
	root3.add_child(hero_dot)


## Model okunamazsa basit uçak: gövde, kanat, kuyruk (+X ileri), şerit rengi `c`
func _box_plane(c: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var white := Color(0.92, 0.93, 0.94)
	WorldView._add_box(st, Vector3(-1.2, 0.1, 0), Vector3(7.6, 1.2, 1.1), white)
	WorldView._add_box(st, Vector3(0.3, 0.85, 0), Vector3(1.5, 0.1, 11.0), white)
	WorldView._add_box(st, Vector3(-4.6, 0.15, 0), Vector3(1.0, 0.08, 3.4), white)
	WorldView._add_box(st, Vector3(-4.7, 0.8, 0), Vector3(1.0, 1.4, 0.08), c)
	WorldView._add_box(st, Vector3(-1.0, 0.1, 0), Vector3(6.0, 0.18, 1.12), c)
	WorldView._add_box(st, Vector3(1.4, -0.8, 0), Vector3(0.3, 0.4, 0.2), Color(0.1, 0.1, 0.1))
	WorldView._add_box(st, Vector3(-0.35, -0.8, -1.25), Vector3(0.4, 0.4, 0.2), Color(0.1, 0.1, 0.1))
	WorldView._add_box(st, Vector3(-0.35, -0.8, 1.25), Vector3(0.4, 0.4, 0.2), Color(0.1, 0.1, 0.1))
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.5
	var mesh := st.commit()
	mesh.surface_set_material(0, m)
	return mesh


# ------------------------------------------------------------------ efektler

func _make_fx() -> void:
	ghost_mat = line_mat(Color(0.49, 0.83, 0.99, 0.7), 1.2, 0.2, 1.7, 25.0)
	ghost_mi = MeshInstance3D.new()
	ghost_mi.material_override = ghost_mat
	ghost_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost_mi.extra_cull_margin = 40.0
	root3.add_child(ghost_mi)
	var n_puff: int = [2, 3, 4, 4][Ayarlar.level()]
	for k in n_puff:
		puffs.append(_particles(28, 1.8, Color(0.82, 0.8, 0.78, 0.55), 1.6, 0.5, 2.0, -0.2))
	for k in 3:
		smokes.append(_particles(46, 5.0, Color(0.16, 0.15, 0.14, 0.7), 3.2, 1.6, 3.2, 0.25))


## Tek seferlik duman ya da toz bulutu (dünya ekseninde)
func _particles(amount: int, life: float, col: Color, size: float, v_min: float, v_max: float, rise: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.75
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 60, 80))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 60.0
	pm.initial_velocity_min = v_min
	pm.initial_velocity_max = v_max
	pm.gravity = Vector3(0, rise, 0)
	pm.damping_min = 0.6
	pm.damping_max = 1.2
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.6
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 0.4))
	sc.add_point(Vector2(1.0, 1.6))
	var sct := CurveTexture.new()
	sct.curve = sc
	pm.scale_curve = sct
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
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


## Teker koyunca lastiklerden duman (yalnızca kameraya yakınsa)
func touchdown_fx(tf: Transform3D, sink: float) -> void:
	if puffs.is_empty() or Ayarlar.level() == 0:
		return
	if tf.origin.distance_to(cam.global_position) > 260.0:
		return
	for w in [_wheel_l, _wheel_r]:
		var p: GPUParticles3D = puffs[_puff_i % puffs.size()]
		_puff_i += 1
		p.global_position = tf * (w as Vector3) + Vector3(0, 0.15, 0)
		p.amount_ratio = clampf(0.35 + sink * 0.3, 0.35, 1.0)
		p.restart()
		p.emitting = true


func _smoke_at(pos: Vector3) -> void:
	if smokes.is_empty() or pos.distance_to(cam.global_position) > 600.0:
		return
	var p: GPUParticles3D = smokes[_smoke_i % smokes.size()]
	_smoke_i += 1
	p.global_position = pos + Vector3(0, 0.5, 0)
	p.restart()
	p.emitting = true


# ------------------------------------------------------------------ kurulum

## Seviyenin havaalanını, çevresini ve rotasını kurar. `r`: `NnsimAirfield.route_json` (Godot ekseninde).
func build(d: Dictionary, r: Dictionary) -> void:
	def = d
	route = r
	for ch in track_root.get_children():
		ch.queue_free()
	rings.clear()
	papi_units.clear()
	glint_nodes.clear()
	wrecks.clear()
	dones.clear()
	focus_wreck = {}
	hero_hidden = false
	coast = false
	_lit_ring = -2
	landing = route.get("landing", null) is Dictionary
	rest_height = float(route.get("rest_height", 1.0))
	var rw: Dictionary = route.get("runway", {})
	rw_start = _v3(rw.get("start", [0, 0, 0]))
	rw_start.y = 0.0
	var e := _v3(rw.get("end", [800, 0, 0]))
	rw_dir = Vector3(e.x - rw_start.x, 0, e.z - rw_start.z)
	rw_dir = rw_dir.normalized() if rw_dir.length() > 0.01 else Vector3(1, 0, 0)
	rw_left = Vector3.UP.cross(rw_dir)
	rw_len = float(rw.get("length", 800.0))
	rw_wid = float(rw.get("width", 30.0))
	# Apron, rota noktalarının olmadığı yanda (rotayı kapatmasın)
	var lat := 0.0
	for w in route.get("waypoints", []):
		lat += (_v3(w) - rw_start).dot(rw_left)
	apron_side = rw_left if lat < -1.0 else -rw_left
	var look := String(route.get("look", def.get("look", "")))
	_apply_atmos(look)
	dusk = bool(atmos.get("gece", false)) or look == "gun_batimi"
	sahne = Sahne.new()
	var near := _near_rect()
	sahne.build_airfield(self, _flight_line(), 110.0, _allow, near, atmos, def)
	_build_runway()
	_build_taxi_apron()
	_build_runway_lights()
	_build_buildings()
	_build_windsock()
	if landing:
		_build_papi()
		_build_approach_lights()
	_build_waypoints()
	_place_overview()
	for l in nav_lights:
		(l as OmniLight3D).visible = dusk
	landing_light.visible = dusk
	_cam_ready = false


## Seviyenin havası: `look` atmosfer.gd'deki bir hazır ayar (HDRI yoksa yedek gökyüzü). Uçak
## kilometrelerce uzağı gördüğü için uzak sis daha geç başlar.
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
	env.fog_depth_begin = 500.0
	env.fog_depth_end = 7500.0
	env.fog_density = minf(env.fog_density, 0.75)
	sun.directional_shadow_max_distance = Ayarlar.shadow_distance() * 1.3


## Uçuş hattının parçaları (çekirdek düzleminde): yaklaşma, pist ve kalkış yolu, rota noktalarına
## giden yol. Ağaçlar bunlardan uzak durur.
func _flight_line() -> Array:
	var segs: Array = []
	var f := func(p: Vector3) -> Vector2: return Vector2(p.x, -p.z)
	segs.append([f.call(rw_start - rw_dir * 1500.0), f.call(rw_start + rw_dir * (rw_len + 1300.0))])
	var wps: Array = route.get("waypoints", [])
	if not wps.is_empty():
		var prev: Vector3 = rw_start + rw_dir * rw_len * 0.6
		var need := maxi(int(route.get("finish_waypoints", 0)), wps.size())
		for k in need + 1:
			var w := _v3(wps[k % wps.size()])
			segs.append([f.call(prev), f.call(w)])
			prev = w
	return segs


## Pistin çevresindeki çimenli bölge (çekirdek düzleminde): pist ve aprona kadar
func _near_rect() -> Rect2:
	var cs: Array = []
	for a: float in [-150.0, rw_len + 150.0]:
		for l: float in [-230.0, 230.0]:
			var p := rw_start + rw_dir * a + rw_left * l
			cs.append(Vector2(p.x, -p.z))
	var r := Rect2(cs[0], Vector2.ZERO)
	for q in cs:
		r = r.expand(q)
	return r


## Pist koordinatı: (pist başından ileri, eksenden sola) m; `q` çekirdek düzleminde
func _rw_coords(q: Vector2) -> Vector2:
	var p := Vector3(q.x, 0, -q.y) - rw_start
	return Vector2(p.dot(rw_dir), p.dot(rw_left))


## sahne.gd'nin kuralı: bir şey bu noktaya konabilir mi? Pist şeridi, yaklaşma ve kalkış yolu,
## taksi yolu ve apron boş; çimen yalnızca pistin yanlarında (asfaltın ve betonun dışında).
func _allow(q: Vector2, kind: String) -> bool:
	var rc := _rw_coords(q)
	var a := rc.x
	var l := rc.y
	var side := signf(apron_side.dot(rw_left))
	var on_apron_side := l * side > 0.0
	var al := absf(l)
	match kind:
		"cimen":
			if a < -60.0 or a > rw_len + 60.0:
				return al > rw_wid * 0.5 + 4.0 and al < 160.0
			if al < rw_wid * 0.5 + 4.0:
				return false
			if on_apron_side and al > 56.0 and al < 86.0 and a > -20.0 and a < rw_len + 20.0:
				return false
			if on_apron_side and al > 86.0:
				return false
			return al < 200.0
		"tarla":
			if a > -1700.0 and a < rw_len + 1500.0 and al < 330.0:
				return false
			return not (on_apron_side and a > -400.0 and a < rw_len + 400.0 and al < 520.0)
		_:
			if a > -1700.0 and a < rw_len + 1500.0 and al < 230.0:
				return false
			if on_apron_side and a > -300.0 and a < rw_len + 300.0 and al < 420.0:
				return false
			if kind == "cali":
				return true
			return true


# ------------------------------------------------------------------ pist

func _quad(st: SurfaceTool, c: Vector3, along: Vector3, across: Vector3, half_len: float, half_w: float, y: float) -> void:
	var a := along * half_len
	var b := across * half_w
	var p0 := c + a + b
	var p1 := c - a + b
	var p2 := c - a - b
	var p3 := c + a - b
	# Godot'da ön yüz saat yönünde: yukarıdan bakınca saat yönünde dizilir
	var order := [p0, p2, p1, p0, p3, p2] if a.cross(b).y > 0.0 else [p0, p1, p2, p0, p2, p3]
	for p in order:
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3((p as Vector3).x, y, (p as Vector3).z))


## Pistte `along` m ileride, eksenden `lat` m solda
func _rw(along: float, lat: float = 0.0) -> Vector3:
	return rw_start + rw_dir * along + rw_left * lat


func _paint_mat(c: Color, wear: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Sahne.BOYA
	m.set_shader_parameter("color", c)
	m.set_shader_parameter("noise_tex", Sahne.noise_texture())
	m.set_shader_parameter("wear", wear)
	m.set_shader_parameter("wet", 1.0 if bool(atmos.get("yagmur", false)) else 0.0)
	return m


func _build_runway() -> void:
	var hw := rw_wid * 0.5
	var p0 := -10.0
	var p1 := rw_len
	# Asfalt
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_quad(st, _rw((p0 + p1) * 0.5), rw_dir, rw_left, (p1 - p0) * 0.5, hw, 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var asph := Sahne.find_texture(["aerial_asphalt", "asphalt"])
	if asph != "":
		var sm := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = RUNWAY_SHADER
		sm.shader = sh
		var dir := "res://assets/dokular/%s/%s_" % [asph, asph]
		sm.set_shader_parameter("asphalt_albedo", WorldView._tex(dir + "diff_2k.jpg"))
		sm.set_shader_parameter("asphalt_normal", WorldView._tex(dir + "nor_gl_2k.jpg"))
		sm.set_shader_parameter("asphalt_arm", WorldView._tex(dir + "arm_2k.jpg"))
		sm.set_shader_parameter("noise_tex", Sahne.noise_texture())
		sm.set_shader_parameter("origin", rw_start)
		sm.set_shader_parameter("dir", rw_dir)
		sm.set_shader_parameter("width_m", rw_wid)
		var aim := float(route["landing"].get("aim_m", 250.0)) if landing else 250.0
		sm.set_shader_parameter("rubber", Vector2(maxf(aim - 170.0, 30.0), aim + 300.0))
		sm.set_shader_parameter("rubber2", Vector2(rw_len - aim - 300.0, rw_len - maxf(aim - 170.0, 30.0)))
		sm.set_shader_parameter("tint", Vector3(0.82, 0.82, 0.84))
		mi.material_override = sm
	else:
		mi.material_override = WorldView._mat(Color(0.2, 0.21, 0.22), 0.85)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track_root.add_child(mi)
	# Pist kenarı: çakıllı şerit (pist ışıklarının altı)
	var gname := Sahne.find_texture(["gravel", "dirt", "ground"])
	var gm: BaseMaterial3D = WorldView._pbr(gname, "2k", 0.3, Color(0.85, 0.83, 0.78), Color("8a7f70")) if gname != "" else WorldView._mat(Color("8a7f70"), 0.95)
	var sh2 := SurfaceTool.new()
	sh2.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1.0, 1.0]:
		_quad(sh2, _rw((p0 + p1) * 0.5, s * (hw + 1.6)), rw_dir, rw_left, (p1 - p0) * 0.5 + 2.0, 1.6, -0.005)
	_quad(sh2, _rw(p0 - 2.0), rw_dir, rw_left, 2.0, hw + 3.2, -0.005)
	_quad(sh2, _rw(p1 + 2.0), rw_dir, rw_left, 2.0, hw + 3.2, -0.005)
	var gmi := MeshInstance3D.new()
	gmi.mesh = sh2.commit()
	gmi.material_override = gm
	gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track_root.add_child(gmi)
	# Beyaz işaretler (aşınmış boya)
	var w := SurfaceTool.new()
	w.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y := 0.014
	# Eşik çizgileri (her iki uçta): 30 m uzun, eksenin iki yanında eşit aralıklı
	var n_side := 6 if rw_wid >= 40.0 else 4
	var inner := 1.8
	var outer := hw - 2.4
	var sw := (outer - inner) / float(n_side * 2 - 1)
	for th in [[p0 + 6.0, p0 + 36.0], [p1 - 36.0, p1 - 6.0]]:
		var c := (float(th[0]) + float(th[1])) * 0.5
		for s in [-1.0, 1.0]:
			for k in n_side:
				var lat: float = s * (inner + sw * (2 * k + 0.5))
				_quad(w, _rw(c, lat), rw_dir, rw_left, 15.0, sw * 0.5, y)
	# Kenar çizgileri ve eksen çizgisi (30 m çizgi, 20 m boşluk)
	for s in [-1.0, 1.0]:
		_quad(w, _rw((p0 + p1) * 0.5, s * (hw - 1.0)), rw_dir, rw_left, (p1 - p0) * 0.5, 0.45, y)
	var a := p0 + 72.0
	while a + 30.0 < p1 - 72.0:
		_quad(w, _rw(a + 15.0), rw_dir, rw_left, 15.0, 0.45, y)
		a += 50.0
	# İniş seviyesinde: nişan noktası ve teker koyma bölgesi işaretleri (pist başından)
	if landing:
		var aim := float(route["landing"].get("aim_m", 250.0))
		var in_edge := minf(9.0, hw * 0.45)
		var aw := minf(6.0, hw - in_edge - 2.0)
		for s in [-1.0, 1.0]:
			_quad(w, _rw(aim, s * (in_edge + aw * 0.5)), rw_dir, rw_left, 22.5, aw * 0.5, y)
		var counts := [3, 3, 2, 2, 1, 1]
		for k in counts.size():
			var at := 150.0 * (k + 1)
			if absf(at - aim) < 80.0 or at > rw_len * 0.5:
				continue
			var nb: int = counts[k]
			for s in [-1.0, 1.0]:
				for j in nb:
					var lat: float = s * (in_edge + 0.9 + j * 3.3)
					_quad(w, _rw(at, lat), rw_dir, rw_left, 11.25, 0.9, y)
	var wmi := MeshInstance3D.new()
	wmi.mesh = w.commit()
	wmi.material_override = _paint_mat(Color(0.93, 0.93, 0.92), 0.22)
	wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track_root.add_child(wmi)
	# Pist numaraları: pusula yönünün onda biri, iki hane; eşik çizgilerinden sonra, pilotun okuyacağı yönde
	var hd := float(route.get("runway", {}).get("heading", 0.0))
	_designator(_rw(p0 + 54.0), rw_dir, _number(hd))
	_designator(_rw(p1 - 54.0), -rw_dir, _number(hd + PI))


static func _number(heading_rad: float) -> String:
	var compass := fposmod(90.0 - rad_to_deg(heading_rad), 360.0)
	var n := int(round(compass / 10.0)) % 36
	if n == 0:
		n = 36
	return "%02d" % n


## Yere yatık pist numarası (9 m boyunda, dar rakamlar); `fwd`: okuyan pilotun baktığı yön
func _designator(at: Vector3, fwd: Vector3, text: String) -> void:
	var tm := TextMesh.new()
	tm.text = text
	tm.font = UI.bold()
	tm.font_size = 64
	tm.pixel_size = 0.19
	tm.depth = 0.0
	tm.curve_step = 1.0
	tm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var mi := MeshInstance3D.new()
	mi.mesh = tm
	mi.material_override = _paint_mat(Color(0.93, 0.93, 0.92), 0.2)
	var right := fwd.cross(Vector3.UP)
	# Metnin x'i pilotun sağına, y'si pist boyunca ileri, yüzü yukarı
	mi.transform = Transform3D(Basis(right * 0.42, fwd, Vector3.UP), Vector3(at.x, 0.016, at.z))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track_root.add_child(mi)


# ------------------------------------------------------------------ taksi yolu ve apron

func _build_taxi_apron() -> void:
	var hw := rw_wid * 0.5
	var taxi_lat := 70.0
	var tw := 7.0
	var conc := Sahne.find_texture(["concrete_pavement", "concrete"])
	var cm: BaseMaterial3D = WorldView._pbr(conc, "2k", 0.08, Color(0.8, 0.8, 0.78), Color(0.55, 0.55, 0.53)) if conc != "" else WorldView._mat(Color(0.55, 0.55, 0.53), 0.85)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := apron_side
	# Paralel taksi yolu ve üç bağlantı (pist başı, orta: apron, pist sonu)
	var t0 := 20.0
	var t1 := rw_len - 30.0
	_quad(st, _rw((t0 + t1) * 0.5) + s * taxi_lat, rw_dir, s, (t1 - t0) * 0.5 + tw, tw, 0.004)
	for at in [t0, t1]:
		var c := _rw(at) + s * (hw + (taxi_lat - hw) * 0.5)
		_quad(st, c, s, rw_dir, (taxi_lat - hw) * 0.5, tw, 0.004)
	# Apron
	var ap0 := 270.0
	var ap1 := minf(560.0, rw_len - 60.0)
	_quad(st, _rw((ap0 + ap1) * 0.5) + s * 140.0, rw_dir, s, (ap1 - ap0) * 0.5, 50.0, 0.006)
	var mid_at := (ap0 + ap1) * 0.5
	_quad(st, _rw(mid_at) + s * ((taxi_lat + 90.0) * 0.5), s, rw_dir, (90.0 - taxi_lat) * 0.5 + 1.0, 12.0, 0.005)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = cm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track_root.add_child(mi)
	# Sarı çizgiler: taksi yolu ekseni, bağlantılar, bekleme çizgileri (pistten 30 m), park yerleri
	var yl := SurfaceTool.new()
	yl.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y := 0.02
	_quad(yl, _rw((t0 + t1) * 0.5) + s * taxi_lat, rw_dir, s, (t1 - t0) * 0.5, 0.2, y)
	for at in [t0, t1]:
		var c := _rw(at) + s * (hw + 2.0 + (taxi_lat - hw - 2.0) * 0.5)
		_quad(yl, c, s, rw_dir, (taxi_lat - hw - 2.0) * 0.5, 0.2, y)
		# Bekleme çizgisi: iki düz, iki kesik (pist tarafında kesik)
		var hp := _rw(at) + s * (hw + 30.0)
		for j in 2:
			_quad(yl, hp + s * (0.6 + j * 0.45), rw_dir, s, tw, 0.11, y)
		var k := -tw + 0.6
		while k < tw:
			for j in 2:
				_quad(yl, hp - s * (0.6 + j * 0.45) + rw_dir * (k + 0.45), rw_dir, s, 0.45, 0.11, y)
			k += 1.8
	_quad(yl, _rw(mid_at) + s * ((taxi_lat + 90.0) * 0.5), s, rw_dir, (90.0 - taxi_lat) * 0.5, 0.2, y)
	# Park yerleri: aprona giriş çizgisi ve durma çizgisi
	for j in 4:
		var at := ap0 + 40.0 + j * 26.0
		if at > ap1 - 20.0:
			break
		_quad(yl, _rw(at) + s * 108.0, s, rw_dir, 18.0, 0.18, y)
		_quad(yl, _rw(at) + s * 126.0, rw_dir, s, 3.0, 0.18, y)
	_quad(yl, _rw(mid_at) + s * 101.0, rw_dir, s, (ap1 - ap0) * 0.5 - 6.0, 0.2, y)
	var ymi := MeshInstance3D.new()
	ymi.mesh = yl.commit()
	ymi.material_override = _paint_mat(Color(0.95, 0.74, 0.12), 0.3)
	ymi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track_root.add_child(ymi)


# ------------------------------------------------------------------ ışıklar

## Pist ışığı modeli, `isik` malzemesi verilen renkte ışıyan
func _lamp_mesh(c: Color, energy: float) -> Mesh:
	var lm := WorldView._glb_mesh(M + "havaalani_pist_lambasi.glb")
	if lm == null:
		var sm := SphereMesh.new()
		sm.radius = 0.12
		sm.height = 0.24
		sm.material = _glow(c, energy)
		return sm
	return WorldView._variant(lm, {"isik": _glow(c, energy)})


func _lamp_set(mesh: Mesh, tfs: Array) -> void:
	if tfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = tfs.size()
	for i in tfs.size():
		mm.set_instance_transform(i, tfs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track_root.add_child(mi)


## Uzaktan görünen ışık parıltıları (akşam): her ışığın yerinde sabit boyutlu nokta
func _glints(pos: Array, c: Color, size: float, energy: float) -> void:
	if pos.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = glint_mesh(size, c, energy)
	mm.instance_count = pos.size()
	for i in pos.size():
		mm.set_instance_transform(i, Transform3D(Basis(), pos[i]))
		mm.set_instance_color(i, Color.WHITE)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track_root.add_child(mi)
	glint_nodes.append(mi)


func _build_runway_lights() -> void:
	var hw := rw_wid * 0.5
	var e := 7.0 if dusk else 2.5
	var basis := Basis(rw_dir, Vector3.UP, rw_dir.cross(Vector3.UP))
	var white: Array = []
	var green: Array = []
	var red: Array = []
	var blue: Array = []
	var a := -10.0
	while a <= rw_len + 0.1:
		for s in [-1.0, 1.0]:
			white.append(Transform3D(basis, _rw(a, s * (hw + 1.5))))
		a += 60.0
	var x := -hw - 4.5
	while x <= hw + 4.6:
		green.append(Transform3D(basis, _rw(-12.0, x)))
		red.append(Transform3D(basis, _rw(rw_len + 2.0, x)))
		x += 3.0
	# Taksi yolunun kenar ışıkları (mavi)
	var t := 20.0
	while t < rw_len - 30.0:
		for s in [-1.0, 1.0]:
			blue.append(Transform3D(basis, _rw(t) + apron_side * (70.0 + s * 8.5)))
		t += 50.0
	_lamp_set(_lamp_mesh(Color(1.0, 0.95, 0.82), e), white)
	_lamp_set(_lamp_mesh(Color(0.25, 1.0, 0.4), e), green)
	_lamp_set(_lamp_mesh(Color(1.0, 0.15, 0.1), e), red)
	_lamp_set(_lamp_mesh(Color(0.25, 0.45, 1.0), e * 0.8), blue)
	if dusk:
		var up := Vector3(0, 0.33, 0)
		_glints(white.map(func(tf): return (tf as Transform3D).origin + up), Color(1.0, 0.92, 0.75), 0.0045, 2.5)
		_glints(green.map(func(tf): return (tf as Transform3D).origin + up), Color(0.3, 1.0, 0.45), 0.0045, 2.5)
		_glints(red.map(func(tf): return (tf as Transform3D).origin + up), Color(1.0, 0.2, 0.12), 0.0045, 2.5)
		_glints(blue.map(func(tf): return (tf as Transform3D).origin + up), Color(0.3, 0.5, 1.0), 0.0035, 2.0)


func _build_approach_lights() -> void:
	# Pist başının gerisinde eksen üstünde 30 m arayla ışıklar, 300 m'de yatay çubuk (akşam yanar)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pole := Color(0.45, 0.45, 0.44)
	var pos: Array = []
	var a := -40.0
	while a >= -400.0:
		pos.append(_rw(a))
		if absf(a + 300.0) < 1.0:
			for l in [-9.0, -6.0, -3.0, 3.0, 6.0, 9.0]:
				pos.append(_rw(a, l))
		a -= 30.0
	for p in pos:
		var q: Vector3 = p
		WorldView._add_box(st, q + Vector3(0, 0.75, 0), Vector3(0.1, 1.5, 0.1), pole)
	var mi := MeshInstance3D.new()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.6
	mi.mesh = st.commit()
	mi.material_override = m
	track_root.add_child(mi)
	var tfs: Array = []
	for p in pos:
		tfs.append(Transform3D(Basis(rw_dir, Vector3.UP, rw_dir.cross(Vector3.UP)).scaled(Vector3(1.6, 1.6, 1.6)), (p as Vector3) + Vector3(0, 1.45, 0)))
	_lamp_set(_lamp_mesh(Color(1.0, 0.96, 0.85), 8.0 if dusk else 2.5), tfs)
	if dusk:
		_glints(pos.map(func(p): return (p as Vector3) + Vector3(0, 2.0, 0)), Color(1.0, 0.95, 0.8), 0.005, 3.0)


func _build_papi() -> void:
	var ld: Dictionary = route["landing"]
	var aim := float(ld.get("aim_m", 250.0))
	papi_glide = float(ld.get("glide_deg", 3.0))
	var hw := rw_wid * 0.5
	var pm := WorldView._glb_mesh(M + "havaalani_papi.glb")
	var li := WorldView._surface_named(pm, "papi_lens") if pm != null else -1
	# Kutuların ışığı yaklaşan uçağa bakar (modelin +X'i); pistin solunda (inen pilotun solu)
	var face := -rw_dir
	var basis := Basis(face, Vector3.UP, face.cross(Vector3.UP))
	var offsets := [0.5, 0.17, -0.17, -0.5]
	papi_pos = _rw(aim, hw + 15.0 + 13.5)
	for k in 4:
		var p := _rw(aim, hw + 15.0 + k * 9.0)
		var mat := _glow(PAPI_RED, 6.0)
		var mi := MeshInstance3D.new()
		if pm != null:
			mi.mesh = pm
			if li >= 0:
				mi.set_surface_override_material(li, mat)
		else:
			var bm := BoxMesh.new()
			bm.size = Vector3(0.6, 0.6, 0.9)
			mi.mesh = bm
			mi.material_override = mat
		mi.transform = Transform3D(basis, p)
		track_root.add_child(mi)
		# Uzaktan görünen ışık: sabit boyutlu parıltı
		var g := MeshInstance3D.new()
		g.mesh = glint_mesh(0.007, Color.WHITE, 1.0)
		g.position = p + Vector3(0, 0.65, 0) + face * 0.6
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		track_root.add_child(g)
		glint_nodes.append(g)
		papi_units.append({"mat": mat, "glint": g, "angle": papi_glide + float(offsets[k]), "w": -1.0})
	_set_papi(papi_glide)


## PAPI: kutunun açısının üstünden bakan uçak beyaz, altından bakan kırmızı görür (yakın açıda pembe
## geçiş). Süzülüş yolunda iki beyaz, iki kırmızı.
func _set_papi(angle_deg: float) -> void:
	for u in papi_units:
		var w := clampf((angle_deg - float(u["angle"])) / 0.08 + 0.5, 0.0, 1.0)
		if absf(w - float(u["w"])) < 0.01:
			continue
		u["w"] = w
		var c := PAPI_RED.lerp(PAPI_WHITE, w)
		var m: StandardMaterial3D = u["mat"]
		m.albedo_color = c
		m.emission = c
		var gm := ((u["glint"] as MeshInstance3D).mesh as QuadMesh).material as StandardMaterial3D
		var e := 3.5 if dusk else 2.2
		gm.albedo_color = Color(c.r * e, c.g * e, c.b * e, 1.0)


# ------------------------------------------------------------------ binalar

func _place(mesh_path: String, pos: Vector3, x_axis: Vector3, fallback_size: Vector3, fallback_col: Color, swaps: Dictionary = {}) -> MeshInstance3D:
	var mesh := WorldView._glb_mesh(M + mesh_path)
	var mi := MeshInstance3D.new()
	if mesh != null:
		mi.mesh = WorldView._variant(mesh, swaps) if not swaps.is_empty() else mesh
	else:
		var bm := BoxMesh.new()
		bm.size = fallback_size
		mi.mesh = bm
		mi.material_override = WorldView._mat(fallback_col, 0.8)
		pos += Vector3(0, fallback_size.y * 0.5, 0)
	var x := Vector3(x_axis.x, 0, x_axis.z).normalized()
	mi.transform = Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), pos)
	track_root.add_child(mi)
	return mi


func _build_buildings() -> void:
	var s := apron_side
	var to_rw := -s
	var ap0 := 270.0
	var ap1 := minf(560.0, rw_len - 60.0)
	# İki hangar apronun arkasında, kapıları piste dönük
	_place("havaalani_hangar.glb", _rw(ap0 + 45.0) + s * 202.5, to_rw, Vector3(25, 9, 30), Color(0.75, 0.77, 0.8))
	if ap1 - ap0 > 150.0:
		_place("havaalani_hangar.glb", _rw(ap0 + 100.0) + s * 202.5, to_rw, Vector3(25, 9, 30), Color(0.75, 0.77, 0.8))
	# Kule apronun ucunda
	var tower := _rw(ap1 + 30.0) + s * 120.0
	_place("havaalani_kule.glb", tower, to_rw, Vector3(10, 15, 7), Color(0.8, 0.8, 0.78))
	tower_eye = tower + Vector3(0, 13.4, 0) + to_rw * 7.5
	# Yakıt kamyonu ve park etmiş uçaklar
	_place("havaalani_yakit_kamyonu.glb", _rw(ap1 - 40.0) + s * 165.0, rw_dir, Vector3(7, 3.4, 3), Color(0.7, 0.15, 0.1))
	var lod1 := WorldView._glb_mesh(M + "ucak_lod1.glb")
	var colors := [Color("c0392b"), Color("2c5aa0"), Color("2e8b57"), Color("5b6770")]
	for j in 4:
		var at := ap0 + 40.0 + j * 26.0
		if at > ap1 - 20.0:
			break
		var p := _rw(at) + s * 126.0 + Vector3(0, rest_height, 0)
		if lod1 != null:
			var mi := MeshInstance3D.new()
			mi.mesh = WorldView._variant(lod1, {"serit": _paint(colors[j])})
			mi.transform = Transform3D(Basis(to_rw, Vector3.UP, to_rw.cross(Vector3.UP)), p)
			track_root.add_child(mi)
	# Tabelalar: pist başındaki bağlantıda bekleme çizgisinin yanında
	var hw := rw_wid * 0.5
	var sign_at := _rw(20.0 - 12.0) + s * (hw + 30.0)
	_place("havaalani_tabela_pist.glb", sign_at, s, Vector3(0.2, 1.0, 1.9), Color(0.7, 0.1, 0.1))
	_place("havaalani_tabela_yol.glb", sign_at - rw_dir * 3.0, s, Vector3(0.2, 1.0, 0.95), Color(0.1, 0.1, 0.1))
	# Çit: havaalanının iki uzun kenarı (dikenli tel dışa)
	var fence := WorldView._glb_mesh(M + "havaalani_cit.glb")
	if fence != null:
		var tfs: Array = []
		for side in [[s, 255.0], [-s, 235.0]]:
			var out: Vector3 = side[0]
			var x_axis: Vector3 = out.cross(Vector3.UP).normalized() * -1.0
			# Çitin X'i boyunca dizilir; Z'si (tel kolları) dışa bakar
			var bz := x_axis.cross(Vector3.UP)
			if bz.dot(out) < 0.0:
				x_axis = -x_axis
			var basis := Basis(x_axis, Vector3.UP, x_axis.cross(Vector3.UP))
			var a := -200.0
			while a < rw_len + 200.0:
				tfs.append(Transform3D(basis, _rw(a + 5.0) + out * float(side[1])))
				a += 10.0
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = fence
		mm.instance_count = tfs.size()
		for i in tfs.size():
			mm.set_instance_transform(i, tfs[i])
		var fmi := MultiMeshInstance3D.new()
		fmi.multimesh = mm
		fmi.visibility_range_end = 900.0
		track_root.add_child(fmi)


func _build_windsock() -> void:
	# Rüzgâr tulumu: apronun karşı yanında, eşiğe yakın
	var hw := rw_wid * 0.5
	var at := 150.0 if not landing else maxf(float(route["landing"].get("aim_m", 250.0)) - 110.0, 60.0)
	var p := _rw(at) - apron_side * (hw + 48.0)
	var hb := _json(M + "havaalani_bilgi.json")
	var tul: Dictionary = hb.get("ruzgar_tulumu", {})
	var pivot := _v3(tul.get("pivot_konumu_direkte", [0.0, 6.0, 0.0]))
	sock_root = Node3D.new()
	sock_root.position = p
	track_root.add_child(sock_root)
	var pole := WorldView._glb_mesh(M + "havaalani_ruzgar_direk.glb")
	var pm := MeshInstance3D.new()
	if pole != null:
		pm.mesh = pole
	else:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.08
		cm.height = 6.0
		pm.mesh = cm
		pm.position = Vector3(0, 3.0, 0)
		pm.material_override = WorldView._mat(Color(0.8, 0.8, 0.8), 0.6)
	sock_root.add_child(pm)
	sock_full = Node3D.new()
	sock_full.position = pivot
	sock_root.add_child(sock_full)
	sock_limp = Node3D.new()
	sock_limp.position = pivot
	sock_root.add_child(sock_limp)
	var full := WorldView._glb_mesh(M + "havaalani_ruzgar_tulumu_dolu.glb")
	var limp := WorldView._glb_mesh(M + "havaalani_ruzgar_tulumu_bos.glb")
	var fm := MeshInstance3D.new()
	if full != null:
		fm.mesh = full
	else:
		var cm2 := CylinderMesh.new()
		cm2.top_radius = 0.42
		cm2.bottom_radius = 0.15
		cm2.height = 3.0
		fm.mesh = cm2
		fm.rotation.z = -PI * 0.5
		fm.position = Vector3(1.5, 0, 0)
		fm.material_override = WorldView._mat(Color(1.0, 0.45, 0.1), 0.7)
	sock_full.add_child(fm)
	var lmi := MeshInstance3D.new()
	lmi.mesh = limp if limp != null else fm.mesh
	sock_limp.add_child(lmi)
	sock_full.visible = false


# ------------------------------------------------------------------ rota noktaları

func _build_waypoints() -> void:
	var wps: Array = route.get("waypoints", [])
	if wps.is_empty():
		return
	var rad := float(route.get("radius", 40.0))
	_ring_next_mat = line_mat(Color(RING_NEXT.r, RING_NEXT.g, RING_NEXT.b, 0.95), 2.6, 0.45, 2.2, 30.0)
	_ring_other_mat = line_mat(Color(RING_OTHER.r, RING_OTHER.g, RING_OTHER.b, 0.7), 1.2, 0.35, 1.6, 30.0)
	var col_mat := line_mat(Color(0.62, 0.86, 1.0, 1.0), 1.4, 0.4, 1.2, 0.0)
	var ground_mat := line_mat(Color(0.62, 0.86, 1.0, 0.35), 1.0, 0.3, 1.0, 0.0)
	var prev := rw_start + rw_dir * rw_len
	for k in wps.size():
		var c := _v3(wps[k])
		var dir := Vector3(c.x - prev.x, 0, c.z - prev.z)
		dir = dir.normalized() if dir.length() > 1.0 else rw_dir
		prev = c
		var u := dir.cross(Vector3.UP).normalized()
		var pts := PackedVector3Array()
		for i in 72:
			var a := TAU * i / 72.0
			pts.append(c + u * cos(a) * rad + Vector3.UP * sin(a) * rad)
		var ring := _line_node(tube_mesh(pts, true, 6), _ring_other_mat)
		# Yere inen ışık sütunu (yukarı doğru söner) ve yerdeki izdüşüm
		var top := maxf(c.y - rad, 2.0)
		var cp := PackedVector3Array([Vector3(c.x, 0.2, c.z), Vector3(c.x, top * 0.5, c.z), Vector3(c.x, top, c.z)])
		_line_node(tube_mesh(cp, false, 6, PackedColorArray([Color(1, 1, 1, 0.4), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.0)])), col_mat)
		var gp := PackedVector3Array()
		for i in 64:
			var a := TAU * i / 64.0
			gp.append(Vector3(c.x + cos(a) * rad, 0.35, c.z + sin(a) * rad))
		_line_node(tube_mesh(gp, true, 4), ground_mat)
		var lab := Label3D.new()
		lab.text = str(k + 1)
		lab.font = UI.bold()
		lab.font_size = 56
		lab.fixed_size = true
		lab.pixel_size = 0.00042
		lab.outline_size = 14
		lab.outline_modulate = Color(0.05, 0.07, 0.1, 0.9)
		lab.modulate = Color(1, 1, 1, 0.95)
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.no_depth_test = true
		lab.position = c + Vector3(0, rad + 9.0, 0)
		lab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		track_root.add_child(lab)
		var hl := Label3D.new()
		hl.text = "%d m" % int(round(c.y))
		hl.font = UI.font()
		hl.font_size = 34
		hl.fixed_size = true
		hl.pixel_size = 0.00042
		hl.outline_size = 10
		hl.outline_modulate = Color(0.05, 0.07, 0.1, 0.85)
		hl.modulate = Color(0.75, 0.88, 1.0, 0.9)
		hl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		hl.no_depth_test = true
		hl.offset = Vector2(0, -52)
		hl.position = lab.position
		hl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		track_root.add_child(hl)
		rings.append({"ring": ring, "pos": c, "r": rad, "dir": dir})
	# Sıradaki halkanın içi soluk dolu (geçilecek "kapı")
	_disc_mi = MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = rad
	dm.bottom_radius = rad
	dm.height = 0.05
	dm.radial_segments = 64
	dm.rings = 1
	_disc_mi.mesh = dm
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	dmat.albedo_color = Color(RING_NEXT.r, RING_NEXT.g, RING_NEXT.b, 0.07)
	dmat.disable_fog = true
	_disc_mi.material_override = dmat
	_disc_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_disc_mi.visible = false
	track_root.add_child(_disc_mi)
	set_next_ring(0)


## İzlenen uçağın sıradaki rota noktası yeşil yanar (−1: hiçbiri)
func set_next_ring(k: int) -> void:
	if k == _lit_ring or rings.is_empty():
		return
	_lit_ring = k
	for j in rings.size():
		(rings[j]["ring"] as MeshInstance3D).material_override = _ring_next_mat if j == k else _ring_other_mat
	if _disc_mi != null:
		_disc_mi.visible = k >= 0 and k < rings.size()
		if _disc_mi.visible:
			var r: Dictionary = rings[k]
			var dir: Vector3 = r["dir"]
			# Silindirin ekseni (Y) halkanın baktığı yöne
			var x := dir.cross(Vector3.UP).normalized()
			_disc_mi.transform = Transform3D(Basis(x, dir, x.cross(dir)), r["pos"])


func _place_overview() -> void:
	var pts: Array = [_rw(-60.0), _rw(rw_len + 60.0), _rw(400.0) + apron_side * 220.0]
	for r in rings:
		var c: Vector3 = r["pos"]
		var rad: float = r["r"]
		pts.append(c + Vector3(rad, 0, rad))
		pts.append(c - Vector3(rad, 0, rad))
	if landing:
		pts.append(_v3(route["landing"]["start"]))
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p: Vector3 in pts:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.z))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.z))
	var mid := Vector3((lo.x + hi.x) * 0.5, 0.0, (lo.y + hi.y) * 0.5)
	var ext := maxf(hi.x - lo.x, hi.y - lo.y)
	var dist := ext * 0.95 + 300.0
	var back := -rw_dir
	# Yukarıdan, pist başının gerisinden ve apron yanından (yaklaşık 50°): bütün rota ve sürü görünür
	overview_look = mid + rw_dir * ext * 0.05
	overview_pos = mid + (back * 0.55 + apron_side * 0.3 + Vector3(0, 0.78, 0)).normalized() * dist


# ------------------------------------------------------------------ hayalet

## Son deneme uçuşunun yolu (Godot ekseninde); `col` çizginin rengi
func set_ghost(path: PackedVector3Array, col: Color = Color(0.49, 0.83, 0.99, 0.7)) -> void:
	_ghost_path = path
	ghost_mat.set_shader_parameter("color", col)
	var pts := PackedVector3Array()
	for p in path:
		if pts.is_empty() or pts[pts.size() - 1].distance_to(p) > 1.0:
			pts.append(p)
	ghost_mi.mesh = tube_mesh(pts, false, 5) if pts.size() >= 2 else null
	ghost_mi.visible = show_ghost and ghost_mi.mesh != null


func set_show_ghost(on: bool) -> void:
	show_ghost = on
	ghost_mi.visible = on and ghost_mi.mesh != null


# ------------------------------------------------------------------ enkaz ve bitiş

## Kazaya uğrayan uçak: son pozunda yere oturur, yanık renkte bir süre durur, sonra batar. Dönüş:
## enkazın kaydı (kamera izleyebilsin diye)
func spawn_wreck(tf: Transform3D, _vel: Vector3) -> Dictionary:
	if wrecks.size() >= WRECK_MAX:
		wrecks.pop_front()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(tf.origin)
	var f := Vector3(tf.basis.x.x, 0, tf.basis.x.z)
	f = f.normalized() if f.length() > 0.05 else rw_dir
	var lying := Basis(f, Vector3.UP, f.cross(Vector3.UP))
	lying = lying.rotated(f, rng.randf_range(-0.35, 0.35))
	lying = lying.rotated(f.cross(Vector3.UP).normalized(), rng.randf_range(-0.25, -0.05))
	var p := Vector3(tf.origin.x, rest_height * 0.55, tf.origin.z)
	var w := {"p": p, "b": lying, "life": 0.0}
	wrecks.append(w)
	_smoke_at(p)
	return w


## Rotayı bitiren (uçmaya devam eder) ya da pistte duran uçak bir an yeşil görünür
func spawn_done(tf: Transform3D, vel: Vector3, stopped: bool) -> void:
	if dones.size() >= 64:
		dones.pop_front()
	dones.append({"tf": tf, "v": Vector3.ZERO if stopped else vel, "life": 0.0})


func _update_fx(dt: float) -> void:
	var keep: Array = []
	for w in wrecks:
		w["life"] = float(w["life"]) + dt
		if float(w["life"]) < WRECK_LIFE or is_same(w, focus_wreck):
			keep.append(w)
	wrecks = keep
	var wm := wreck_mm.multimesh
	var i := 0
	for w in wrecks:
		var sink := 0.0 if is_same(w, focus_wreck) else clampf((float(w["life"]) - (WRECK_LIFE - 0.8)) / 0.8, 0.0, 1.0)
		wm.set_instance_transform(i, Transform3D(w["b"], (w["p"] as Vector3) - Vector3(0, sink * 2.2, 0)))
		i += 1
	wm.visible_instance_count = i
	var kd: Array = []
	for d in dones:
		d["life"] = float(d["life"]) + dt
		var tf: Transform3D = d["tf"]
		tf.origin += (d["v"] as Vector3) * dt
		d["tf"] = tf
		if float(d["life"]) < DONE_LIFE:
			kd.append(d)
	dones = kd
	var dm := done_mm.multimesh
	var j := 0
	for d in dones:
		var tf: Transform3D = d["tf"]
		var sc := clampf((DONE_LIFE - float(d["life"])) / 0.4, 0.05, 1.0)
		dm.set_instance_transform(j, Transform3D(tf.basis.scaled(Vector3(sc, sc, sc)), tf.origin))
		j += 1
	dm.visible_instance_count = j


func clear_wrecks() -> void:
	wrecks.clear()
	dones.clear()
	focus_wreck = {}
	wreck_mm.multimesh.visible_instance_count = 0
	done_mm.multimesh.visible_instance_count = 0


## Uçuş havada bitti: uçak son hızıyla süzülmeye devam eder (görüntü donmasın)
func start_coast(vel: Vector3) -> void:
	coast = true
	_coast_vel = vel
	_coast_off = Vector3.ZERO
	_coast_t = 0.0


# ------------------------------------------------------------------ her kare

## Görünümü günceller. `prev`, `cur`: uçak pozları (uçak başına POSE sayı; ardışık iki adım), `alpha`:
## aralarındaki konum (0–1). `sel`: izlenen uçak (−1: yok); `next_wp`: onun sıradaki rota noktası;
## `wind`: onun rüzgârı (Godot ekseninde, m/s; rüzgâr tulumu); `sim_dt`: bu karede geçen simülasyon
## süresi (duraklatınca 0); `delta`: gerçek süre.
func update_view(prev: PackedFloat32Array, cur: PackedFloat32Array, alpha: float, sel: int,
		next_wp: int, wind: Vector3, sim_dt: float, delta: float) -> void:
	_t += delta
	var n := cur.size() / POSE
	var use_prev := prev.size() == cur.size()
	var mm := crowd_mm.multimesh
	var pm := dots_mm.multimesh
	if mm.instance_count < n:
		mm.instance_count = n
		pm.instance_count = n
	var vis := 0
	var had_sel := _has_sel
	_has_sel = sel >= 0 and sel < n
	if _has_sel and sel != _sel_index and had_sel:
		# Başka uçağa geçildi: uzaksa kamera atlar
		var k0 := sel * POSE
		if Vector3(cur[k0], cur[k0 + 1], cur[k0 + 2]).distance_to(_sel_tf.origin) > 150.0:
			_cam_ready = false
	_sel_index = sel
	var eye_pos := cam.global_position
	var crowd_col := Color(UI.ORANGE.r, UI.ORANGE.g, UI.ORANGE.b)
	# Sabit boyutlu noktalar açıyla ölçülür: kamera yakınlaşınca (dar görüş açısı) küçülmeleri,
	# uzaklıkları da yakınlaşmaya göre sayılmalı
	var zoom := tan(deg_to_rad(cam.fov) * 0.5) / tan(deg_to_rad(55.0) * 0.5)
	var dot_basis := Basis().scaled(Vector3.ONE * clampf(zoom, 0.05, 1.5))
	# Bütün uçaklar aynı yerden başlar: izlenen uçağın üstüne binen kopyalar çizilmez
	var sel_pos := Vector3(cur[sel * POSE], cur[sel * POSE + 1], cur[sel * POSE + 2]) if sel >= 0 and sel < n else Vector3.INF
	for i in n:
		var k := i * POSE
		var pos_i := Vector3(cur[k], cur[k + 1], cur[k + 2])
		# Kameranın dibindeki kopya da çizilmez (ekranı kapatmasın)
		if i != sel and (pos_i.distance_squared_to(sel_pos) < 196.0 or pos_i.distance_squared_to(eye_pos) < 100.0):
			continue
		var tf := pose_tf(cur, k)
		if use_prev:
			tf = lerp_tf(pose_tf(prev, k), tf, alpha)
		if i == sel:
			_sel_tf = tf
			continue
		mm.set_instance_transform(vis, tf)
		mm.set_instance_color(vis, crowd_col if cur[k + 9] > 0.5 else Color(0.25, 0.24, 0.23))
		pm.set_instance_transform(vis, Transform3D(dot_basis, tf.origin))
		var far := smoothstep(140.0, 320.0, tf.origin.distance_to(eye_pos) * zoom)
		pm.set_instance_color(vis, Color(UI.ORANGE.r, UI.ORANGE.g, UI.ORANGE.b, far * 0.9))
		vis += 1
	mm.visible_instance_count = vis
	pm.visible_instance_count = vis
	if coast and _has_sel:
		_coast_t += delta
		_coast_off += _coast_vel * delta
		_coast_vel.y = lerpf(_coast_vel.y, 0.0, 1.0 - exp(-delta * 0.8))
		var f := _sel_tf.basis.x
		var fl := Vector3(f.x, 0, f.z).normalized() if Vector3(f.x, 0, f.z).length() > 0.05 else rw_dir
		var level := Basis(fl, Vector3.UP, fl.cross(Vector3.UP))
		var kk := clampf(_coast_t / 2.5, 0.0, 1.0)
		var q := _sel_tf.basis.get_rotation_quaternion().slerp(level.get_rotation_quaternion(), kk * kk * (3.0 - 2.0 * kk))
		_sel_tf = Transform3D(Basis(q), _sel_tf.origin + _coast_off)
	var show_hero := _has_sel and not hero_hidden
	hero.visible = show_hero
	hero_marker.visible = show_hero and cam_mode == 4
	var hero_far := smoothstep(140.0, 320.0, _sel_tf.origin.distance_to(eye_pos) * zoom)
	hero_dot.visible = show_hero and cam_mode != 1 and hero_far > 0.01
	if hero_dot.visible:
		hero_dot.transform = Transform3D(dot_basis, _sel_tf.origin)
		hero_dot.transparency = 1.0 - hero_far
	for g in glint_nodes:
		(g as GeometryInstance3D).visible = zoom > 0.55
	if show_hero:
		hero.transform = _sel_tf
		hero_marker.position = Vector3(_sel_tf.origin.x, 0.3, _sel_tf.origin.z)
		var k := sel * POSE
		var alive := cur[k + 9] > 0.5 or coast
		_animate_hero(cur, k, alive, sim_dt, delta)
		if landing and not papi_units.is_empty():
			var dp := _sel_tf.origin - papi_pos
			var horiz := Vector2(dp.x, dp.z).length()
			if dp.dot(rw_dir) < 0.0:
				_set_papi(rad_to_deg(atan2(_sel_tf.origin.y - rest_height, maxf(horiz, 1.0))))
	if _has_sel:
		set_next_ring(next_wp)
	_update_fx(sim_dt)
	_update_wind(wind, delta)
	_update_camera(delta)


## İzlenen uçağın kumanda yüzeyleri, pervanesi ve ışıkları
func _animate_hero(cur: PackedFloat32Array, k: int, alive: bool, sim_dt: float, delta: float) -> void:
	# Kumandalar: servo gibi yumuşak (eğitimdeki keşif gürültüsü titreşim gibi görünmesin)
	var a := 1.0 - exp(-sim_dt / 0.08) if sim_dt > 0.0 else 0.0
	for s in surfaces:
		var cmd := clampf(cur[k + int(s["idx"])], -1.0, 1.0) if alive else 0.0
		var target := float(s["sign"]) * cmd * float(s["max"])
		s["cur"] = lerpf(float(s["cur"]), target, a)
		(s["mi"] as MeshInstance3D).basis = Basis(s["axis"] as Vector3, float(s["cur"]))
	# Pervane: düşük güçte kanatlar görünür, güç arttıkça yerini bulanık disk alır
	var eng := clampf(cur[k + 10], 0.0, 1.0) if alive else 0.0
	var disc := smoothstep(0.22, 0.42, eng)
	var w := (lerpf(9.0, 30.0, clampf(eng / 0.25, 0.0, 1.0)) if eng > 0.01 else 0.0) + disc * 50.0
	if not alive:
		w = 0.0
	prop_pivot.rotate_object_local(Vector3.RIGHT, w * (sim_dt if sim_dt > 0.0 else 0.0))
	prop_blades.visible = disc < 0.97
	prop_disc.visible = disc > 0.02
	# Kokpitten bakınca dönen pervane neredeyse görünmez
	prop_disc.transparency = 1.0 - disc * (0.3 if cam_mode == 1 else 0.85)
	# Beacon: saniyede bir kısa kırmızı çakar
	_beacon_t += delta
	var on := alive and fmod(_beacon_t, 1.1) < 0.12
	beacon_mat.emission_energy_multiplier = 9.0 if on else 0.2
	landing_light.visible = dusk and alive


## Rüzgâr: tulum rüzgârın estiği yöne döner; zayıf rüzgârda sarkar, güçlendikçe dolar ve yataylaşır
func _update_wind(wind: Vector3, delta: float) -> void:
	if sock_root == null:
		return
	var hw := Vector2(wind.x, wind.z)
	var sp := hw.length()
	_sock_s = lerpf(_sock_s, sp, 1.0 - exp(-delta * 1.2))
	if sp > 0.3:
		_sock_yaw = lerp_angle(_sock_yaw, atan2(-wind.z, wind.x), 1.0 - exp(-delta * 1.5))
	var full := _sock_s > 1.6
	sock_full.visible = full
	sock_limp.visible = not full
	var wob := sin(_t * (1.3 + _sock_s * 0.6)) * (0.05 + 0.02 * _sock_s)
	if full:
		var droop := lerpf(0.55, 0.0, clampf((_sock_s - 1.6) / 6.0, 0.0, 1.0))
		sock_full.rotation = Vector3(0, _sock_yaw + wob, -droop + sin(_t * 2.3) * 0.03)
	else:
		sock_limp.rotation = Vector3(0, _sock_yaw + wob * 0.5, 0)


# ------------------------------------------------------------------ kamera

func _update_camera(delta: float) -> void:
	var focus := _sel_tf.origin
	var dead := hero_hidden
	if not focus_wreck.is_empty():
		focus = focus_wreck["p"]
	var tracking := (_has_sel or not focus_wreck.is_empty()) and cam_mode != 4
	if not tracking:
		focus = overview_look
	var vel := (focus - _prev_focus) / maxf(delta, 1e-3)
	_prev_focus = focus
	# İzleme yönü: uçuş yönü (yatay) ya da burnun yönü; yavaşça döner
	var nose := _sel_tf.basis.x
	var want := Vector3(nose.x, 0, nose.z)
	var hv := Vector3(vel.x, 0, vel.z)
	if hv.length() > 4.0 and hv.length() < 120.0:
		want = want.normalized().lerp(hv.normalized(), clampf((hv.length() - 4.0) / 8.0, 0.0, 0.85))
	if want.length() > 0.05 and not dead:
		want = want.normalized()
		var k := 1.0 - exp(-delta * 2.0)
		_dir = _dir.lerp(want, k).normalized() if _dir.dot(want) > -0.9 else want
	var climb := clampf(atan2(vel.y, maxf(hv.length(), 1.0)), -0.45, 0.45) if hv.length() > 4.0 else 0.0
	_pitch = lerpf(_pitch, climb * 0.6, 1.0 - exp(-delta * 1.5))
	cam.attributes = _dof_on if (cam_mode == 0 or cam_mode == 3) and tracking and Ayarlar.dof() else _dof_off
	if drift:
		_orbit += delta * 0.12
	if cam_mode == 1 and _has_sel and not dead:
		# Pilotun gözü: uçakla birlikte döner, yumuşatmasız
		cam.fov = float(info.get("kokpit_gozu", {}).get("onerilen_fov", 70.0))
		cam.near = 0.05
		cam.global_transform = _sel_tf * eye_tf
		_cam_ready = false
		return
	cam.near = 0.3
	var want_pos: Vector3
	var want_look: Vector3
	var fov := 55.0
	var fwd := (_dir * cos(_pitch) + Vector3.UP * sin(_pitch)).normalized()
	var right := Vector3(-_dir.z, 0, _dir.x)
	if not tracking:
		want_pos = overview_pos
		want_look = overview_look
		if drift:
			var off := overview_pos - overview_look
			want_pos = overview_look + off.rotated(Vector3.UP, sin(_orbit) * 0.25)
		fov = 50.0
	elif cam_mode == 2:
		# Kule: kuleden uçağa bakar, uzaklaştıkça yakınlaşır (uçak ekranda okunur boyutta kalır)
		want_pos = tower_eye
		want_look = focus
		var dist := tower_eye.distance_to(focus)
		fov = clampf(rad_to_deg(2.0 * atan(24.0 / maxf(dist, 1.0))), 2.0, 55.0)
	elif cam_mode == 3:
		# Yandan: uçak ekranın ortasında, arkasında ufuk
		var orbit := right.rotated(Vector3.UP, sin(_orbit) * 0.6) if drift else right
		want_pos = focus + orbit * 26.0 - _dir * 4.0 + Vector3(0, 2.5, 0)
		want_look = focus + _dir * 3.0
	else:
		# Takip: arkada ve biraz yukarıda; uçuş yolunun eğimini yarı yarıya izler
		var back := -fwd.rotated(Vector3.UP, sin(_orbit) * 0.8) if drift else -fwd
		want_pos = focus + back * 17.0 + Vector3(0, 3.6, 0)
		want_look = focus + fwd * 7.0 + Vector3(0, 1.2, 0)
		fov = 55.0
	if not _cam_ready:
		_cam_pos = want_pos
		_cam_look = want_look
		_cam_off = want_pos - focus
		_look_off = want_look - focus
		_cam_fov = fov
		_cam_ready = true
	var kk := 1.0 - exp(-delta * 5.0)
	if tracking and cam_mode != 2:
		# Takip ve yandan: konum uçağa göre yumuşar (hızlı uçakta kamera geride kalmaz, yalnızca
		# dönüşler yumuşar)
		_cam_off = _cam_off.lerp(want_pos - focus, kk)
		_look_off = _look_off.lerp(want_look - focus, 1.0 - exp(-delta * 7.0))
		_cam_pos = focus + _cam_off
		_cam_look = focus + _look_off
	elif tracking:
		_cam_pos = want_pos
		_look_off = _look_off.lerp(want_look - focus, 1.0 - exp(-delta * 8.0))
		_cam_look = focus + _look_off
	else:
		_cam_pos = _cam_pos.lerp(want_pos, kk)
		_cam_look = _cam_look.lerp(want_look, kk)
	_cam_pos.y = maxf(_cam_pos.y, 1.5)
	_cam_fov = lerpf(_cam_fov, fov, 1.0 - exp(-delta * 3.0))
	cam.fov = _cam_fov
	cam.position = _cam_pos
	if _cam_pos.distance_to(_cam_look) > 0.01:
		cam.look_at(_cam_look, Vector3.UP)


func cycle_camera() -> int:
	cam_mode = (cam_mode + 1) % CAM_NAMES.size()
	_cam_ready = false
	return cam_mode


func set_camera(i: int) -> void:
	cam_mode = clampi(i, 0, CAM_NAMES.size() - 1)
	_cam_ready = false


func camera_name() -> String:
	return CAM_NAMES[cam_mode]
