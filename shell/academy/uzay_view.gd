extends SubViewportContainer
## Uzay Üssü'nün 3D görünümü: Ay'da ya da Mars'ta bir iniş sahası, iniş alanı ve roketler.
##
## Ay: kara gökyüzü ve yıldızlar (uzay_yildizlar.png; yoksa gölgelendiricide yıldızlar), ufkun
## üstünde alçakta asılı Dünya (ay_dunya.glb; yoksa gölgelendiricili küre: kıtalar, bulutlar, güneşe
## göre gece–gündüz), alçak ve sert güneş (uzun, keskin gölgeler), neredeyse hiç ortam ışığı yok
## (roket ve iniş alanı okunabilsin diye karşıdan hafif bir dolgu ışığı). Mars: tozlu, karamela renkli
## gökyüzü, solgun küçük güneş (çevresinde mavimsi hale), yumuşak pus, kızıl ortam ışığı.
##
## Saha: gezegenin zemini (ay_zemin.glb, mars_zemin.glb; yoksa düz merkezli, kraterli, tepeli bir
## zemin ağı), iniş alanı (us_pist.glb: 20 m'lik pist, kenar ışıkları; yoksa beton disk ve işaretler),
## üs binaları (uzay_bilgi.json'daki yerlerde, iniş bölgesinin dışında; yoksa varsayılan yerleşim ve
## basit şekiller), ~25 m'nin ötesine saçılmış kayalar (ay_kayalar.glb, mars_kayalar.glb; yoksa
## yamuk küreler).
##
## Roketler: kalabalık tek MultiMesh (sade model roket_lod1.glb, her roketin şeridi kendi renginde),
## motoru çalışanların alevi ikinci MultiMesh'te; izlenen roket ayrıntılı modelle (roket_govde_lod0.glb,
## yalpa noktasında dönen motor çanı roket_motor_lod0.glb, itkiyle boyu değişen titrek alev
## roket_alev.glb, alevin ışığı), RCS iticilerinden küçük beyaz fışkırmalar (roket_bilgi.json'daki
## itici yerleri ve yönleri; çekirdeğin eksen başına RCS kullanımından), yere 15 m'den yakınken motorun
## yerden kaldırdığı toz (parçacık). Eğitimde biten denemeler çekirdeğin bitiş kayıtlarından: inen roket
## bir an yerinde durur ve altında yeşil halka söner; kaza yerinde parlama ve enkaz parçaları, yerde
## yanık izi. Son deneme inişinin yolu (hayalet) ince çizgi. Pozlar çekirdekten doğrudan gelir (Godot
## ekseni; roket başına 14 sayı). İzlenen roketin çevresindeki, kameranın dibindeki ve görüş hattındaki
## kopyalar çizilmez (iniş alanında üst üste binmesinler).
##
## Kameralar: takip (roketin arkasında ve yukarısında; iniş alanı ileride), iniş alanı (yerde, iniş
## alanının yanında; roketi izler ve yakınlaşır), yandan, iniş kamerası (roketin gövdesinde, aşağıya
## iniş alanına bakar), genel (bütün sürü).
##
## Modeller ve ölçüleri roket_bilgi.json ve uzay_bilgi.json'dan; bir model okunamazsa basit bir yedek
## çizilir. Eğitimde iki gezegen birden seçiliyse ("ikisi") görünüm izlenen roketin gezegenini gösterir;
## öteki gezegendeki roketler çizilmez.

const UI := preload("res://academy/ui.gd")
const WorldView := preload("res://academy/world_view.gd")
const UcakView := preload("res://academy/ucak_view.gd")
const RobotView := preload("res://academy/robot_view.gd")
const Ayarlar := preload("res://academy/ayarlar.gd")
const Atmosfer := preload("res://academy/atmosfer.gd")
const UzayCharts := preload("res://academy/uzay_charts.gd")
const M := "res://assets/modeller/"
const STARS_PNG := "res://assets/gokyuzu/uzay_yildizlar.png"
## Pozun öğe sayısı (çekirdekteki FRAME)
const FRAME := 15
const CAM_NAMES := ["takip", "iniş alanı", "yandan", "iniş kamerası", "genel"]
const HERO_TINT := Color("fb923c")
const CROWD_TINTS := [Color("38bdf8"), Color("a78bfa"), Color("34d399"), Color("f472b6"), Color("60a5fa"),
	Color("2dd4bf"), Color("c084fc"), Color("a3e635"), Color("22d3ee"), Color("818cf8")]
const LANDED_TINT := Color("4ade80")
## İnen kalabalık roketi yerinde bu kadar (simülasyon) saniye durur
const LAND_LIFE := 2.2
const LAND_MAX := 16
const CRASH_POOL := 5
const RING_POOL := 8
## Yer tozunun başladığı yükseklik (ayakların yerden yüksekliği, m)
const DUST_ALT := 15.0

## Ay'ın gökyüzü: yıldız panoraması (yoksa hücrelerden yıldızlar) ve güneş diski
const MOON_SKY := """
shader_type sky;
uniform sampler2D stars : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_stars = false;
uniform float star_energy = 0.6;
uniform vec3 sun_color : source_color = vec3(1.0, 0.97, 0.9);

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 col = vec3(0.0);
	if (has_stars) {
		vec2 uv = vec2(atan(d.x, -d.z) / 6.2831853 + 0.5, acos(clamp(d.y, -1.0, 1.0)) / 3.1415927);
		col = texture(stars, uv).rgb * star_energy;
	} else {
		vec3 p = d * 150.0;
		vec3 c = floor(p);
		float h = hash3(c);
		if (h > 0.972) {
			vec3 off = vec3(hash3(c + 7.1), hash3(c + 3.3), hash3(c + 1.9)) - 0.5;
			vec3 f = fract(p) - 0.5 - off * 0.4;
			float b = 0.15 + 0.85 * pow((h - 0.972) / 0.028, 2.5);
			vec3 tint = mix(vec3(0.75, 0.82, 1.0), vec3(1.0, 0.9, 0.78), hash3(c + 5.0));
			col += tint * b * smoothstep(0.16, 0.0, length(f)) * 3.0;
		}
	}
	if (LIGHT0_ENABLED) {
		float s = max(dot(d, LIGHT0_DIRECTION), 0.0);
		col += sun_color * (smoothstep(0.99993, 0.99997, s) * 40.0 + pow(s, 1200.0) * 2.0);
	}
	COLOR = col;
}
"""

## Mars'ın gökyüzü: ufukta açık karamela, tepede koyu kızıl kahve; güneşin çevresinde mavimsi hale
const MARS_SKY := """
shader_type sky;
uniform vec3 zenith : source_color = vec3(0.40, 0.27, 0.20);
uniform vec3 horizon : source_color = vec3(0.84, 0.64, 0.46);
uniform vec3 ground : source_color = vec3(0.34, 0.21, 0.14);
uniform vec3 sun_color : source_color = vec3(1.0, 0.97, 0.92);
uniform vec3 halo : source_color = vec3(0.66, 0.74, 0.86);
uniform float energy = 1.0;
uniform float halo_amount = 0.5;

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 col;
	if (d.y >= 0.0) {
		col = mix(horizon, zenith, pow(d.y, 0.5));
	} else {
		col = mix(horizon * 0.85, ground, clamp(-d.y * 5.0, 0.0, 1.0));
	}
	if (LIGHT0_ENABLED) {
		float s = max(dot(d, LIGHT0_DIRECTION), 0.0);
		col = mix(col, halo, pow(s, 50.0) * halo_amount);
		col += sun_color * (smoothstep(0.99994, 0.99997, s) * 14.0 + pow(s, 500.0) * 0.7);
	}
	COLOR = col * energy;
}
"""

## Yedek zemin: dünya koordinatında iki ölçekte gürültüyle renk ve (varsa) çakıl dokusu; uzakta doku
## tekrarı sönümlenir
const GROUND_SHADER := """
shader_type spatial;
render_mode cull_back;
uniform sampler2D alb_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform bool has_tex = false;
uniform vec3 tint : source_color = vec3(0.55);
uniform vec3 tint2 : source_color = vec3(0.38);
uniform float sat = 0.1;
uniform float scale = 0.22;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float macro = texture(noise_tex, wpos.xz * 0.0035).r;
	float mid = texture(noise_tex, wpos.xz * 0.028 + vec2(0.31, 0.77)).r;
	vec3 base = mix(tint2, tint, smoothstep(0.25, 0.75, macro));
	base *= 0.82 + 0.36 * mid;
	vec3 alb = base;
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	if (has_tex) {
		vec3 t = texture(alb_tex, wpos.xz * scale).rgb;
		float g = dot(t, vec3(0.299, 0.587, 0.114));
		vec3 tt = mix(vec3(g), t, sat);
		float fade = smoothstep(60.0, 260.0, dist);
		alb = base * mix(tt * 2.1, vec3(1.0), fade);
		NORMAL_MAP = mix(texture(nor_tex, wpos.xz * scale).rgb, vec3(0.5, 0.5, 1.0), fade);
		NORMAL_MAP_DEPTH = 0.9;
	}
	ALBEDO = alb;
	ROUGHNESS = 0.96;
	SPECULAR = 0.25;
}
"""

## Alev ve RCS fışkırması: modelin yerel −Y'si boyunca 0–1 m; kökte sıcak beyaz, uçta turuncu ve saydam;
## kenarlarda yumuşak, titrek. Kalabalıkta güç ve tohum örnek başına özel veriden.
const FLAME_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float power = 1.0;
uniform float seed = 0.0;
uniform bool instanced = false;
uniform vec3 hot : source_color = vec3(1.0, 0.94, 0.78);
uniform vec3 warm : source_color = vec3(1.0, 0.5, 0.14);
uniform float gain = 2.2;
varying float t;
varying float pw;
varying float sd;

void vertex() {
	t = clamp(-VERTEX.y, 0.0, 1.0);
	pw = instanced ? INSTANCE_CUSTOM.r : power;
	sd = instanced ? INSTANCE_CUSTOM.g * 37.0 : seed;
}

void fragment() {
	float edge = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float flick = 0.82 + 0.18 * sin(TIME * 53.0 + sd) * sin(TIME * 29.0 + t * 7.0 + sd * 1.7);
	vec3 col = mix(hot, warm, smoothstep(0.0, 0.6, t));
	float a = pow(edge, 1.3) * (1.0 - smoothstep(0.3, 1.0, t)) * clamp(pw, 0.0, 1.0) * flick;
	ALBEDO = col * gain;
	ALPHA = clamp(a, 0.0, 1.0);
}
"""

## Dünya (model yoksa): gürültüden kıtalar ve bulutlar; güneşe bakan yüz aydınlık
const EARTH_SHADER := """
shader_type spatial;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D cloud_tex : filter_linear_mipmap, repeat_enable;
varying vec3 lpos;

void vertex() {
	lpos = normalize(VERTEX);
}

void fragment() {
	vec2 uv = vec2(atan(lpos.x, lpos.z) / 6.2831853 + 0.5, acos(clamp(lpos.y, -1.0, 1.0)) / 3.1415927);
	float land = texture(noise_tex, uv * vec2(2.0, 1.0)).r;
	float cl = texture(cloud_tex, uv * vec2(3.0, 1.5) + vec2(0.13, 0.0)).r;
	vec3 ocean = vec3(0.04, 0.13, 0.32);
	vec3 ground = mix(vec3(0.22, 0.32, 0.14), vec3(0.55, 0.47, 0.32), smoothstep(0.55, 0.7, land));
	vec3 col = mix(ocean, ground, smoothstep(0.52, 0.56, land));
	float ice = smoothstep(0.8, 0.9, abs(lpos.y));
	col = mix(col, vec3(0.9), ice);
	col = mix(col, vec3(0.95), smoothstep(0.5, 0.75, cl) * 0.9);
	ALBEDO = col;
	ROUGHNESS = 0.7;
	SPECULAR = 0.3;
	RIM = 0.6;
	RIM_TINT = 0.0;
}
"""

static var _quality_done := false
static var _mesh_cache := {}
static var _info: Dictionary = {}
static var _info_loaded := false
static var _flame_shader: Shader

var vp: SubViewport
var root3: Node3D
var cam: Camera3D
var we: WorldEnvironment
var env: Environment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var def: Dictionary = {}
var site: Dictionary = {}
## uzay_bilgi.json
var site_info: Dictionary = {}
var pad_radius := 10.0
var flat_radius := 32.0
## Gezegenlerin sahası (bir kez kurulur): id → {root, env, sun, fill}
var planets: Dictionary = {}
## Görünen gezegen: "ay" ya da "mars"
var planet := ""
## Gezegen başına zeminin yüksekliği için: id → [gürültü, kraterler] (yedek zemin) ya da null (model:
## yalnızca düz bölge kullanılır)
var _relief: Dictionary = {}
## Zemin modelinin yükseklik ızgarası: id → {hücre: [toplam, sayı]}
var _hgrid: Dictionary = {}
var look := ""

## Kalabalık ve alevleri
var crowd_mm: MultiMeshInstance3D
var flame_mm: MultiMeshInstance3D
## İzlenen roket: gövde, motorun yalpa noktası ve çanı, alev, alevin ışığı, RCS fışkırmaları
var hero: Node3D
var hero_pivot: Node3D
var hero_bell: Node3D
var hero_flame: MeshInstance3D
var hero_flame_mat: ShaderMaterial
var flame_light: OmniLight3D
var hero_led: StandardMaterial3D
var rcs_jets: Array = []
var hero_marker: MeshInstance3D
var hero_label: Label3D
var hero_hidden := false
var _show_label := true
## İzlenen roketin RCS kullanımı (gövde ekseninde, −1…1; eğitim ekranı her adımda verir)
var hero_rcs := Vector3.ZERO
## Motorun yalpa noktası (gövdeye göre) ve çanın çıkışı (yalpa noktasına göre)
var pivot_local := Vector3(0, -0.9, 0)
var exit_local := Vector3(0, -0.6, 0)
var flame_width := 1.0
var gimbal_max := 0.14
## İniş kamerası (gövdeye göre)
var eye_tf := Transform3D()
var eye_fov := 78.0
var eye_near := 0.05
## İniş alanı kamerasının yeri (roket_bilgi.json önerisi; yoksa güneş tarafında hesaplanır)
var pad_cam := Vector3.INF
var dust: GPUParticles3D
var dust_mat: ParticleProcessMaterial
var _dust_draw: QuadMesh
## Biten denemeler: inen roketler bir an durur [{tf, life}], halkalar ve kazalar
var landed: Array = []
var rings: Array = []
var crashes: Array = []
var _ring_i := 0
var _crash_i := 0
var ghost_mi: MeshInstance3D
var ghost_mat: ShaderMaterial
var show_ghost := true
## İniş izleri (roket_bacak_izi.glb: ortada yanık, dört ayak tabanının izi): [{node, life}]
var prints: Array = []
var _print_i := 0
## Dünya'nın kameraya çevrilen atmosfer halkası (modelde varsa)
var _earth_ring: Node3D

## 0 takip, 1 iniş alanı, 2 yandan, 3 iniş kamerası, 4 genel
var cam_mode := 0
var _cam_ready := false
var _cam_pos := Vector3.ZERO
var _cam_look := Vector3.ZERO
var _cam_off := Vector3.ZERO
var _look_off := Vector3.ZERO
var _cam_fov := 50.0
var _dir := Vector3(0.6, 0, 0.8)
var _has_sel := false
var _sel_tf := Transform3D()
var _sel_index := -1
var _focus_override := Vector3.INF
var _orbit := 0.0
## Hızlı ileri sürerken kamera yavaşça döner (görüntü donmuş görünmesin)
var drift := false
## Efektlerin hızı (eğitim ekranının hız düğmesi; duraklatınca 0)
var fx_speed := 1.0
var _t := 0.0
## Güneşin yatay yönü (güneşe doğru): iniş alanı kamerası ve genel kamera güneş tarafından bakar
var _sun_flat := Vector3(1, 0, 0)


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
	we = WorldEnvironment.new()
	env = Environment.new()
	we.environment = env
	root3.add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	root3.add_child(sun)
	fill = DirectionalLight3D.new()
	fill.shadow_enabled = false
	fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	root3.add_child(fill)
	cam = Camera3D.new()
	cam.fov = 50
	cam.near = 0.1
	cam.far = 9000
	cam.current = true
	root3.add_child(cam)
	site_info = _json(M + "uzay_bilgi.json")
	_make_rockets()
	_make_fx()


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
	if a is Dictionary and a.has("x") and a.has("y") and a.has("z"):
		return Vector3(float(a["x"]), float(a["y"]), float(a["z"]))
	return fallback


## Sözlükte sırayla denenen anahtarlardan ilk bulunan (yoksa null)
static func _pick(d, keys: Array) -> Variant:
	if not d is Dictionary:
		return null
	for k in keys:
		if (d as Dictionary).has(k):
			return d[k]
	return null


## roket_bilgi.json (bir kez okunur)
static func rocket_info() -> Dictionary:
	if not _info_loaded:
		_info_loaded = true
		_info = _json(M + "roket_bilgi.json")
	return _info


## glTF dosyasındaki bütün ağlar tek ağda (dönüşümleri işlenmiş, malzemeleri korunmuş); okunamazsa
## null. MultiMesh için (kalabalığın roketi tek ağ olmalı).
static func merged_mesh(path: String) -> ArrayMesh:
	if _mesh_cache.has(path):
		return _mesh_cache[path]
	var out: ArrayMesh = null
	var scene := RobotView.glb_scene(path)
	if scene != null:
		out = ArrayMesh.new()
		for mi in scene.find_children("*", "MeshInstance3D", true, false):
			var g := mi as MeshInstance3D
			if g.mesh == null:
				continue
			var xf := _rel_tf(g, scene)
			for k in g.mesh.get_surface_count():
				var arr := g.mesh.surface_get_arrays(k)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var nr = arr[Mesh.ARRAY_NORMAL]
				for i in v.size():
					v[i] = xf * v[i]
				arr[Mesh.ARRAY_VERTEX] = v
				if nr is PackedVector3Array:
					var nn: PackedVector3Array = nr
					for i in nn.size():
						nn[i] = (xf.basis * nn[i]).normalized()
					arr[Mesh.ARRAY_NORMAL] = nn
				arr[Mesh.ARRAY_TANGENT] = null
				out.add_surface_from_arrays(g.mesh.surface_get_primitive_type(k), arr)
				var m := g.get_surface_override_material(k)
				if m == null:
					m = g.mesh.surface_get_material(k)
				if m != null:
					out.surface_set_material(out.get_surface_count() - 1, m)
		scene.free()
		if out.get_surface_count() == 0:
			out = null
	_mesh_cache[path] = out
	return out


static func _rel_tf(n: Node3D, top: Node3D) -> Transform3D:
	var xf := n.transform
	var p := n.get_parent()
	while p != null and p != top and p is Node3D:
		xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf


static func _mat(c: Color, rough: float = 0.6, metal: float = 0.0, name: String = "") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = name
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


static func _glow(c: Color, energy: float, name: String = "led") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = name
	m.albedo_color = c * 0.3
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.roughness = 0.3
	return m


static func _paint(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = "serit"
	m.albedo_color = c
	m.roughness = 0.4
	m.metallic = 0.1
	m.clearcoat_enabled = true
	m.clearcoat = 0.4
	return m


## Bir ilkel ağı dönüştürüp ağa bir yüzey olarak ekler; malzemenin adı `name`
static func _prim(out: ArrayMesh, prim: PrimitiveMesh, xf: Transform3D, mat: Material) -> void:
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
	out.surface_set_material(out.get_surface_count() - 1, mat)


static func _cyl(top: float, bottom: float, h: float, seg: int = 24) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c


static func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


## İki nokta arasında silindir (çubuk) dönüşümü: ağın +Y'si a'dan b'ye
static func _strut_tf(a: Vector3, b: Vector3) -> Transform3D:
	var y := b - a
	var ln := y.length()
	y = y / maxf(ln, 1e-5)
	var x := y.cross(Vector3.FORWARD)
	if x.length() < 0.1:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	var z := x.cross(y).normalized()
	return Transform3D(Basis(x, y * ln, z), (a + b) * 0.5)


## Model yoksa roketin parçaları (ağırlık merkezi orijinde, +Y burun): "govde" (gövde, ayaklar, RCS
## kutuları, LED), "motor" (yalpa noktasında: çan ve mafsal), "lod1" (hepsi bir arada, sade), "alev"
## (çıkışta, −Y boyunca 1 m koni). Malzeme adları modeldekilerle aynı.
static func fallback_rocket(kind: String) -> ArrayMesh:
	var key := "_yedek_" + kind
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var m := ArrayMesh.new()
	var white := _mat(Color(0.86, 0.87, 0.88), 0.45, 0.15, "govde")
	var stripe := _paint(Color.WHITE)
	var foil := _mat(Color(0.85, 0.62, 0.2), 0.3, 0.9, "folyo")
	var metal := _mat(Color(0.45, 0.47, 0.5), 0.35, 0.8, "metal")
	var nozzle := _mat(Color(0.18, 0.17, 0.17), 0.45, 0.7, "nozul")
	var seg := 24 if kind != "lod1" else 12
	match kind:
		"govde", "lod1":
			_prim(m, _cyl(1.15, 1.15, 2.35, seg), Transform3D(Basis(), Vector3(0, 0.425, 0)), white)
			_prim(m, _cyl(0.95, 1.15, 0.25, seg), Transform3D(Basis(), Vector3(0, 1.725, 0)), white)
			_prim(m, _cyl(0.95, 0.95, 0.9, seg), Transform3D(Basis(), Vector3(0, 2.3, 0)), white)
			_prim(m, _cyl(0.32, 0.95, 0.75, seg), Transform3D(Basis(), Vector3(0, 3.125, 0)), white)
			_prim(m, _cyl(1.17, 1.17, 0.36, seg), Transform3D(Basis(), Vector3(0, 1.05, 0)), stripe)
			_prim(m, _cyl(1.165, 1.165, 0.42, seg), Transform3D(Basis(), Vector3(0, -0.54, 0)), foil)
			_prim(m, _cyl(0.5, 0.5, 0.16, seg), Transform3D(Basis(), Vector3(0, -0.82, 0)), metal)
			for k in 4:
				var a := PI * 0.25 + PI * 0.5 * k
				var d := Vector3(cos(a), 0, sin(a))
				var foot := d * 2.4 + Vector3(0, -2.04, 0)
				_prim(m, _cyl(0.075, 0.075, 1.0, 8), _strut_tf(d * 1.05 + Vector3(0, -0.35, 0), foot + Vector3(0, 0.05, 0)), metal)
				_prim(m, _cyl(0.045, 0.045, 1.0, 6), _strut_tf(d * 1.12 + Vector3(0, 0.55, 0), d * 1.95 + Vector3(0, -1.45, 0)), metal)
				_prim(m, _cyl(0.3, 0.34, 0.1, 12), Transform3D(Basis(), foot - Vector3(0, 0.01, 0)), metal)
				var q := Vector3(cos(a - PI * 0.25), 0, sin(a - PI * 0.25)) * 0.98 + Vector3(0, 2.1, 0)
				_prim(m, _box(Vector3(0.16, 0.16, 0.16)), Transform3D(Basis(), q), metal)
			if kind == "govde":
				_prim(m, _box(Vector3(0.1, 0.05, 0.1)), Transform3D(Basis(), Vector3(0.0, 3.5, 0.0)), _glow(Color(0.3, 1.0, 0.5), 4.0))
				var radar := _mat(Color(0.12, 0.13, 0.15), 0.4, 0.3, "cam")
				_prim(m, _box(Vector3(0.3, 0.12, 0.3)), Transform3D(Basis(), Vector3(0.75, -0.8, 0.0)), radar)
			else:
				_prim(m, _cyl(0.2, 0.48, 0.6, seg), Transform3D(Basis(), Vector3(0, -1.2, 0)), nozzle)
		"motor":
			var joint := SphereMesh.new()
			joint.radius = 0.16
			joint.height = 0.32
			joint.radial_segments = 12
			joint.rings = 6
			_prim(m, joint, Transform3D.IDENTITY, metal)
			_prim(m, _cyl(0.2, 0.48, 0.6, 28), Transform3D(Basis(), Vector3(0, -0.3, 0)), nozzle)
		_:
			var cone := _cyl(0.44, 0.1, 1.0, 20)
			_prim(m, cone, Transform3D(Basis(), Vector3(0, -0.5, 0)), _mat(Color(1, 0.6, 0.2), 1.0, 0.0, "alev"))
	_mesh_cache[key] = m
	return m


## Alevin ve RCS fışkırmasının malzemesi (FLAME_SHADER)
static func flame_material(instanced: bool, hot: Color = Color(1.0, 0.94, 0.78), warm: Color = Color(1.0, 0.5, 0.14), gain: float = 2.2) -> ShaderMaterial:
	if _flame_shader == null:
		_flame_shader = Shader.new()
		_flame_shader.code = FLAME_SHADER
	var m := ShaderMaterial.new()
	m.shader = _flame_shader
	m.set_shader_parameter("instanced", instanced)
	m.set_shader_parameter("hot", hot)
	m.set_shader_parameter("warm", warm)
	m.set_shader_parameter("gain", gain)
	return m


## Ağdaki her yüzeye `mat` (alev ağı modelden gelse de titrek gölgelendiriciyle çizilir)
static func _with_material(mesh: Mesh, mat: Material) -> ArrayMesh:
	var out := ArrayMesh.new()
	for k in mesh.get_surface_count():
		var prim := (mesh as ArrayMesh).surface_get_primitive_type(k) if mesh is ArrayMesh else Mesh.PRIMITIVE_TRIANGLES
		out.add_surface_from_arrays(prim, mesh.surface_get_arrays(k))
		out.surface_set_material(k, mat)
	return out


## Bir sahnenin ağlarındaki adı verilen malzemeleri değiştirir
static func swap_in_scene(node: Node, swaps: Dictionary) -> void:
	RobotView._swap_in_scene(node, swaps)


## Motorun yalpa noktası (gövdeye göre), çanın çıkışı (yalpa noktasına göre), yalpanın sınırı ve RCS
## iticileri (roket_bilgi.json; yoksa çekirdekteki roketin ölçüleri): {pivot, exit, gimbal_max,
## rcs: [[konum, yön], …], legs: [ayak tabanı, …]}
static func rocket_layout() -> Dictionary:
	var info := rocket_info()
	var out := {"pivot": Vector3(0, -0.9, 0), "exit": Vector3(0, -0.6, 0), "gimbal_max": 0.14, "rcs": [], "legs": UzayCharts.FEET.duplicate()}
	var mot = _pick(info, ["motor", "ana_motor", "motor_cani"])
	var pv = _pick(mot, ["yalpa_noktasi", "pivot", "mafsal", "yalpa_merkezi", "konum"])
	if pv == null:
		pv = _pick(info, ["yalpa_noktasi", "motor_yalpa_noktasi", "pivot"])
	out["pivot"] = _v3(pv, out["pivot"])
	var ex = _pick(mot, ["cikis_yalpaya_gore", "nozul_cikisi_yalpaya_gore", "cikis_yerel"])
	var nc = _pick(info, ["nozul_cikisi"])
	if ex == null and nc is Dictionary:
		ex = _pick(nc, ["motorda"])
	if ex != null:
		out["exit"] = _v3(ex, out["exit"])
	else:
		var ex_abs = _pick(mot, ["nozul_cikisi", "cikis", "cikis_noktasi", "alev_noktasi"])
		if ex_abs == null:
			ex_abs = _pick(info, ["nozul_cikisi", "alev_noktasi", "nozul_cikis_noktasi"])
		if ex_abs != null:
			out["exit"] = _v3(ex_abs, Vector3(0, -1.5, 0)) - (out["pivot"] as Vector3)
	var gm = _pick(mot, ["yalpa_derece", "yalpa_siniri_derece", "azami_yalpa_derece"])
	if gm != null:
		out["gimbal_max"] = deg_to_rad(float(gm))
	var fz = _pick(info, ["fizik"])
	if fz is Dictionary and fz.has("gimbal_max_rad"):
		out["gimbal_max"] = float(fz["gimbal_max_rad"])
	var rc = _pick(info, ["rcs", "rcs_iticileri", "iticiler"])
	if rc is Dictionary:
		rc = _pick(rc, ["memeler", "iticiler", "noktalar", "liste"])
	if rc is Array:
		for e in rc:
			if e is Dictionary:
				var p := _v3(_pick(e, ["konum", "cikis", "nokta", "pos"]), Vector3.INF)
				var d := _v3(_pick(e, ["yon", "yön", "dir", "egzoz_yonu", "fiskirma_yonu"]), Vector3.INF)
				if p != Vector3.INF and d != Vector3.INF and d.length() > 0.01:
					# Üçüncü öğe: memenin torkunun fizik gövde eksenindeki yönü (varsa; yoksa hesaplanır)
					var tq := _v3(_pick(e, ["tork_fizik"]), Vector3.ZERO)
					out["rcs"].append([p, d.normalized(), tq.normalized() if tq.length() > 1e-5 else Vector3.ZERO])
	if (out["rcs"] as Array).is_empty():
		# Yedek: üstte dört yanda dörder itici (yukarı, aşağı, iki yana)
		for k in 4:
			var a := PI * 0.5 * k
			var r := Vector3(cos(a), 0, sin(a))
			var t := Vector3(-sin(a), 0, cos(a))
			var p := r * 1.06 + Vector3(0, 2.1, 0)
			for d in [Vector3.UP, Vector3.DOWN, t, -t]:
				out["rcs"].append([p + (d as Vector3) * 0.08, d, Vector3.ZERO])
	var ft = _pick(info, ["ayak_tabanlari", "ayaklar", "ayak_noktalari"])
	if ft is Dictionary:
		ft = _pick(ft, ["noktalar"])
	if ft is Array and ft.size() == 4:
		var legs: Array = []
		for f in ft:
			legs.append(_v3(f if not f is Dictionary else _pick(f, ["konum", "taban"]), Vector3.ZERO))
		out["legs"] = legs
	return out


## Roketin parçaları (ayrıntılı model; yoksa yedek): {root, pivot, bell, flame, flame_mat, led}.
## `tint` şeridin rengi. Garajın vitrini de kullanır.
static func build_hero(tint: Color) -> Dictionary:
	var lay := rocket_layout()
	var root := Node3D.new()
	var led := _glow(Color(0.3, 1.0, 0.5), 4.0)
	var swaps := {"serit": _paint(tint), "led": led}
	var body := RobotView.glb_scene(M + "roket_govde_lod0.glb")
	if body == null:
		var mi := MeshInstance3D.new()
		mi.mesh = fallback_rocket("govde")
		body = mi
	swap_in_scene(body, swaps)
	root.add_child(body)
	var pivot := Node3D.new()
	pivot.position = lay["pivot"]
	root.add_child(pivot)
	var bell := RobotView.glb_scene(M + "roket_motor_lod0.glb")
	if bell == null:
		var bm := MeshInstance3D.new()
		bm.mesh = fallback_rocket("motor")
		bell = bm
	swap_in_scene(bell, swaps)
	pivot.add_child(bell)
	var fmesh: Mesh = merged_mesh(M + "roket_alev.glb")
	if fmesh == null:
		fmesh = fallback_rocket("alev")
	var fmat := flame_material(false)
	var flame := MeshInstance3D.new()
	flame.mesh = _with_material(fmesh, fmat)
	flame.position = lay["exit"]
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.extra_cull_margin = 8.0
	pivot.add_child(flame)
	return {"root": root, "pivot": pivot, "bell": bell, "flame": flame, "flame_mat": fmat, "led": led, "layout": lay}


## Yalpadan motor çanının dönüşü: itki (gövdeye etkiyen kuvvet) yalpa x > 0'da modelin +x'ine, yalpa
## y > 0'da −z'sine yaslanır; çan itkinin tersine, egzoz yönüne bakar
static func bell_basis(gx: float, gy: float) -> Basis:
	return _arc(Vector3.UP, Vector3(sin(gx), 1.0, -sin(gy)).normalized())


## `a` yönünü `b` yönüne çeviren dönüş (ikisi de birim; zıtlarsa x çevresinde yarım tur)
static func _arc(a: Vector3, b: Vector3) -> Basis:
	var d := a.dot(b)
	if d > 0.99999:
		return Basis()
	if d < -0.99999:
		return Basis(Vector3.RIGHT if absf(a.x) < 0.9 else Vector3.FORWARD, PI)
	return Basis(Quaternion(a, b))


# ------------------------------------------------------------------ roketler

func _make_rockets() -> void:
	var lay := rocket_layout()
	pivot_local = lay["pivot"]
	exit_local = lay["exit"]
	gimbal_max = float(lay["gimbal_max"])
	var info := rocket_info()
	# Kalabalık: sade model, şerit örnek rengiyle
	var crowd_serit := StandardMaterial3D.new()
	crowd_serit.resource_name = "serit"
	crowd_serit.albedo_color = Color.WHITE
	crowd_serit.vertex_color_use_as_albedo = true
	crowd_serit.roughness = 0.4
	var lod1: Mesh = merged_mesh(M + "roket_lod1.glb")
	if lod1 == null:
		lod1 = merged_mesh(M + "roket_govde_lod0.glb")
	if lod1 == null:
		lod1 = fallback_rocket("lod1")
	crowd_mm = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = WorldView._variant(lod1, {"serit": crowd_serit, "led": _glow(Color(0.3, 1.0, 0.5), 3.0)})
	mm.instance_count = 0
	crowd_mm.multimesh = mm
	crowd_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root3.add_child(crowd_mm)
	# Kalabalığın alevleri: güç ve tohum örnek başına özel veriden
	var fmesh: Mesh = merged_mesh(M + "roket_alev.glb")
	if fmesh == null:
		fmesh = fallback_rocket("alev")
	flame_mm = MultiMeshInstance3D.new()
	var fm := MultiMesh.new()
	fm.transform_format = MultiMesh.TRANSFORM_3D
	fm.use_custom_data = true
	fm.mesh = _with_material(fmesh, flame_material(true))
	fm.instance_count = 0
	flame_mm.multimesh = fm
	flame_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame_mm.extra_cull_margin = 10.0
	root3.add_child(flame_mm)
	# İzlenen roket
	var h := build_hero(HERO_TINT)
	hero = h["root"]
	hero_pivot = h["pivot"]
	hero_bell = h["bell"]
	hero_flame = h["flame"]
	hero_flame_mat = h["flame_mat"]
	hero_led = h["led"]
	hero.visible = false
	root3.add_child(hero)
	flame_light = OmniLight3D.new()
	flame_light.light_color = Color(1.0, 0.62, 0.3)
	flame_light.omni_range = 26.0
	flame_light.omni_attenuation = 1.4
	flame_light.shadow_enabled = false
	flame_light.light_energy = 0.0
	flame_light.position = exit_local + Vector3(0, -1.2, 0)
	hero_pivot.add_child(flame_light)
	# RCS fışkırmaları: her iticide gövdeye göre konum ve egzoz yönü; torkun ekseni r × (−yön)
	var jet_mesh := _with_material(_cyl(0.03, 0.13, 1.0, 10), flame_material(false, Color(1, 1, 1), Color(0.85, 0.9, 1.0), 1.6))
	(jet_mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("power", 0.9)
	var jet_arr := jet_mesh.surface_get_arrays(0)
	var jv: PackedVector3Array = jet_arr[Mesh.ARRAY_VERTEX]
	for i in jv.size():
		jv[i] = jv[i] + Vector3(0, -0.5, 0)
	jet_arr[Mesh.ARRAY_VERTEX] = jv
	var jm := ArrayMesh.new()
	jm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, jet_arr)
	jm.surface_set_material(0, jet_mesh.surface_get_material(0))
	for e in lay["rcs"]:
		var p: Vector3 = e[0]
		var d: Vector3 = e[1]
		var mi := MeshInstance3D.new()
		mi.mesh = jm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Ağın −Y'si egzoz yönüne
		mi.basis = _arc(Vector3.DOWN, d)
		mi.position = p
		mi.visible = false
		hero.add_child(mi)
		# Torkun ekseni modelin ekseninde: r × (−yön); dosya fizik ekseninde verdiyse (x, y, z) → (x, z, −y)
		var axis := p.cross(-d)
		var tf: Vector3 = e[2] if e.size() > 2 else Vector3.ZERO
		if tf.length() > 1e-4:
			axis = Vector3(tf.x, tf.z, -tf.y)
		rcs_jets.append({"node": mi, "axis": axis.normalized() if axis.length() > 1e-4 else Vector3.ZERO, "basis": mi.basis})
	# İniş kamerası: gövdenin yanında, aşağıya iniş alanına bakar
	var ek = _pick(_pick(info, ["kameralar", "kamera_onerileri"]), ["inis_kamerasi", "inis", "alt_kamera", "gövde_kamerasi"])
	var cpos := Vector3(1.22, 0.2, 0.0)
	var cdir := Vector3(0.22, -1.0, 0.08).normalized()
	var cup := Vector3(1, 0, 0)
	if ek is Dictionary:
		cpos = _v3(_pick(ek, ["konum"]), cpos)
		cdir = _v3(_pick(ek, ["ileri", "bakis", "yon"]), cdir).normalized()
		cup = _v3(_pick(ek, ["yukari"]), cup).normalized()
		eye_fov = float(_pick(ek, ["fov_dikey", "fov"]) if _pick(ek, ["fov_dikey", "fov"]) != null else eye_fov)
		if _pick(ek, ["yakin_kirpma"]) != null:
			eye_near = float(ek["yakin_kirpma"])
	if absf(cdir.dot(cup)) > 0.98:
		cup = Vector3(0, 0, 1)
	eye_tf = Transform3D(Basis.looking_at(cdir, cup), cpos)
	var pk = _pick(_pick(info, ["kameralar"]), ["pist_kamerasi", "inis_alani"])
	if pk is Dictionary:
		pad_cam = _v3(_pick(pk, ["konum"]), Vector3.INF)
	# Genel kamerada izlenen roketin altında sarı halka ve üstünde yüksekliği
	hero_marker = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 3.0
	tm.outer_radius = 3.4
	tm.rings = 40
	tm.ring_segments = 6
	hero_marker.mesh = tm
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.albedo_color = UI.STAR
	hero_marker.material_override = hm
	hero_marker.scale = Vector3(1.0, 0.05, 1.0)
	hero_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hero_marker.visible = false
	root3.add_child(hero_marker)
	hero_label = Label3D.new()
	hero_label.font = UI.bold()
	hero_label.font_size = 52
	hero_label.fixed_size = true
	hero_label.pixel_size = 0.0006
	hero_label.outline_size = 12
	hero_label.outline_modulate = Color(0.04, 0.06, 0.09, 0.9)
	hero_label.modulate = Color(1.0, 0.85, 0.55)
	hero_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hero_label.no_depth_test = true
	hero_label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hero_label.visible = false
	root3.add_child(hero_label)


# ------------------------------------------------------------------ efektler

func _make_fx() -> void:
	ghost_mat = UcakView.line_mat(Color(0.49, 0.83, 0.99, 0.8), 1.2, 0.05, 1.5, 6.0)
	ghost_mi = MeshInstance3D.new()
	ghost_mi.material_override = ghost_mat
	ghost_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost_mi.extra_cull_margin = 60.0
	root3.add_child(ghost_mi)
	# Yer tozu: motorun itkisinin yere değdiği yerden dışa doğru (sürekli)
	dust = GPUParticles3D.new()
	dust.amount = [60, 120, 200, 260][Ayarlar.level()]
	dust.lifetime = 2.2
	dust.emitting = false
	dust.local_coords = false
	dust.visibility_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 30, 120))
	dust_mat = ParticleProcessMaterial.new()
	dust_mat.direction = Vector3(1, 0.12, 0)
	dust_mat.spread = 180.0
	dust_mat.flatness = 0.85
	dust_mat.initial_velocity_min = 5.0
	dust_mat.initial_velocity_max = 15.0
	dust_mat.gravity = Vector3(0, -1.62, 0)
	dust_mat.damping_min = 0.2
	dust_mat.damping_max = 0.8
	dust_mat.scale_min = 0.7
	dust_mat.scale_max = 1.6
	dust_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	dust_mat.emission_sphere_radius = 1.0
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 0.5))
	sc.add_point(Vector2(1.0, 2.2))
	var sct := CurveTexture.new()
	sct.curve = sc
	dust_mat.scale_curve = sct
	dust.process_material = dust_mat
	_dust_draw = QuadMesh.new()
	_dust_draw.size = Vector2(1.4, 1.4)
	var dm := StandardMaterial3D.new()
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.vertex_color_use_as_albedo = true
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dm.albedo_texture = _soft_tex()
	_dust_draw.material = dm
	dust.draw_pass_1 = _dust_draw
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root3.add_child(dust)
	_set_dust_color(Color(0.62, 0.61, 0.6))
	# Halkalar (inen roketin altında yeşil, genişleyip söner)
	for k in RING_POOL:
		var r := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.92
		tm.outer_radius = 1.0
		tm.rings = 48
		tm.ring_segments = 4
		r.mesh = tm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(LANDED_TINT.r, LANDED_TINT.g, LANDED_TINT.b, 0.0)
		m.disable_fog = true
		r.material_override = m
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.visible = false
		root3.add_child(r)
		rings.append({"node": r, "mat": m, "life": 99.0, "size": 4.0})
	# Kazalar: parlama küresi ve ışığı, enkaz parçaları, toz bulutu, yanık izi
	for k in CRASH_POOL:
		crashes.append(_make_crash())
	# İniş izleri (model varsa)
	for k in 6:
		var pn: Node3D = RobotView.glb_scene(M + "roket_bacak_izi.glb")
		if pn == null:
			break
		for mi in pn.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pn.visible = false
		root3.add_child(pn)
		prints.append({"node": pn, "life": 99.0})


static func _soft_tex() -> GradientTexture2D:
	var soft := GradientTexture2D.new()
	var g2 := Gradient.new()
	g2.set_color(0, Color(1, 1, 1, 1))
	g2.set_color(1, Color(1, 1, 1, 0))
	soft.gradient = g2
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	return soft


func _set_dust_color(c: Color) -> void:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.1, 0.6, 1.0])
	grad.colors = PackedColorArray([Color(c.r, c.g, c.b, 0.0), Color(c.r, c.g, c.b, 0.42), Color(c.r, c.g, c.b, 0.22), Color(c.r, c.g, c.b, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	dust_mat.color_ramp = gt


func _make_crash() -> Dictionary:
	var flash := MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 1.0
	fm.height = 2.0
	fm.radial_segments = 16
	fm.rings = 8
	flash.mesh = fm
	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fmat.albedo_color = Color(1.0, 0.7, 0.35, 0.0)
	fmat.disable_fog = true
	flash.material_override = fmat
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash.visible = false
	root3.add_child(flash)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.3)
	light.omni_range = 30.0
	light.light_energy = 0.0
	light.shadow_enabled = false
	light.visible = false
	root3.add_child(light)
	# Enkaz: küçük koyu parçalar, gezegenin yerçekimiyle
	var deb := GPUParticles3D.new()
	deb.amount = [12, 20, 32, 40][Ayarlar.level()]
	deb.lifetime = 3.5
	deb.one_shot = true
	deb.explosiveness = 0.95
	deb.emitting = false
	deb.local_coords = false
	deb.visibility_aabb = AABB(Vector3(-40, -4, -40), Vector3(80, 50, 80))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 75.0
	pm.initial_velocity_min = 3.0
	pm.initial_velocity_max = 13.0
	pm.gravity = Vector3(0, -1.62, 0)
	pm.angular_velocity_min = -360.0
	pm.angular_velocity_max = 360.0
	pm.scale_min = 0.5
	pm.scale_max = 1.6
	pm.collision_mode = ParticleProcessMaterial.COLLISION_DISABLED
	deb.process_material = pm
	var bm := BoxMesh.new()
	bm.size = Vector3(0.22, 0.08, 0.3)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.26, 0.25, 0.24)
	dmat.roughness = 0.6
	dmat.metallic = 0.5
	bm.material = dmat
	deb.draw_pass_1 = bm
	deb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root3.add_child(deb)
	# Toz bulutu (çarpmanın kaldırdığı)
	var cloud := GPUParticles3D.new()
	cloud.amount = [10, 18, 28, 32][Ayarlar.level()]
	cloud.lifetime = 2.8
	cloud.one_shot = true
	cloud.explosiveness = 0.9
	cloud.emitting = false
	cloud.local_coords = false
	cloud.visibility_aabb = AABB(Vector3(-40, -4, -40), Vector3(80, 40, 80))
	var cm := ParticleProcessMaterial.new()
	cm.direction = Vector3(1, 0.4, 0)
	cm.spread = 180.0
	cm.flatness = 0.6
	cm.initial_velocity_min = 2.0
	cm.initial_velocity_max = 8.0
	cm.gravity = Vector3(0, -0.6, 0)
	cm.damping_min = 0.5
	cm.damping_max = 1.5
	cm.scale_min = 1.0
	cm.scale_max = 2.4
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 0.6))
	sc.add_point(Vector2(1.0, 2.4))
	var sct := CurveTexture.new()
	sct.curve = sc
	cm.scale_curve = sct
	cloud.process_material = cm
	var q := QuadMesh.new()
	q.size = Vector2(2.2, 2.2)
	var qm := StandardMaterial3D.new()
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.vertex_color_use_as_albedo = true
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.albedo_texture = _soft_tex()
	q.material = qm
	cloud.draw_pass_1 = q
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root3.add_child(cloud)
	# Yanık izi: yerde koyu, yumuşak kenarlı daire
	var scorch := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(7.0, 7.0)
	scorch.mesh = pl
	var smat := StandardMaterial3D.new()
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color = Color(0.05, 0.045, 0.04, 0.0)
	smat.albedo_texture = _soft_tex()
	smat.roughness = 1.0
	scorch.material_override = smat
	scorch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scorch.visible = false
	root3.add_child(scorch)
	return {"flash": flash, "fmat": fmat, "light": light, "debris": deb, "dmat": pm, "cloud": cloud, "cmat": cm,
		"scorch": scorch, "smat": smat, "life": 99.0}


## Kaza: `pos` ağırlık merkezinin son yeri. `hero` doğruysa (izlenen roket) daha büyük.
func spawn_crash(pos: Vector3, hero_crash: bool = false) -> void:
	if not hero_crash and pos.distance_to(cam.global_position) > 400.0:
		return
	var c: Dictionary = crashes[_crash_i % crashes.size()]
	_crash_i += 1
	var ground := Vector3(pos.x, 0.0, pos.z)
	c["life"] = 0.0
	c["at"] = pos
	(c["flash"] as MeshInstance3D).position = pos
	(c["flash"] as MeshInstance3D).visible = true
	(c["light"] as OmniLight3D).position = pos + Vector3(0, 1.0, 0)
	(c["light"] as OmniLight3D).visible = true
	var g := _gravity()
	(c["dmat"] as ParticleProcessMaterial).gravity = Vector3(0, -g, 0)
	var deb: GPUParticles3D = c["debris"]
	deb.global_position = pos
	deb.amount_ratio = 1.0 if hero_crash else 0.6
	deb.restart()
	deb.emitting = true
	var cloud: GPUParticles3D = c["cloud"]
	(c["cmat"] as ParticleProcessMaterial).gravity = Vector3(0, -0.4 if planet == "mars" else -g, 0)
	(c["cmat"] as ParticleProcessMaterial).damping_max = 1.6 if planet == "mars" else 0.3
	cloud.global_position = ground + Vector3(0, 0.6, 0)
	var dc := _dust_base()
	var cq := cloud.draw_pass_1 as QuadMesh
	(cq.material as StandardMaterial3D).albedo_color = Color(dc.r, dc.g, dc.b, 0.5)
	cloud.restart()
	cloud.emitting = true
	var sc: MeshInstance3D = c["scorch"]
	sc.position = ground + Vector3(0, 0.03, 0)
	sc.rotation.y = randf() * TAU
	sc.visible = true


## İnen roket: altında yeşil halka; kalabalıktaysa (`pose` verilirse) bir an yerinde durur
func spawn_landed(pos: Vector3, pose: PackedFloat32Array = PackedFloat32Array()) -> void:
	var r: Dictionary = rings[_ring_i % rings.size()]
	_ring_i += 1
	r["life"] = 0.0
	r["size"] = 3.0
	var node: MeshInstance3D = r["node"]
	node.position = Vector3(pos.x, 0.06, pos.z)
	node.visible = true
	if not prints.is_empty():
		var pr: Dictionary = prints[_print_i % prints.size()]
		_print_i += 1
		pr["life"] = 0.0
		var pn: Node3D = pr["node"]
		var yaw := 0.0
		if pose.size() >= FRAME:
			yaw = atan2(-pose[5], pose[3])
		var on_pad := Vector2(pos.x, pos.z).length() < pad_radius - 0.5
		pn.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(pos.x, 0.010 if on_pad else 0.001, pos.z))
		pn.visible = true
		_set_fade(pn, 0.0)
	if pose.size() >= FRAME:
		if landed.size() >= LAND_MAX:
			landed.pop_front()
		landed.append({"tf": UzayCharts.Yardim.pose_tf(pose, 0), "life": 0.0})


func _update_fx(_sim_dt: float, delta: float) -> void:
	# Efektler simülasyonun hızıyla akar (duraklatınca durur; iniş bitip adım kalmayınca da sürer)
	var dt := delta * fx_speed
	for r in rings:
		if float(r["life"]) > 1.6:
			continue
		r["life"] = float(r["life"]) + dt
		var k := clampf(float(r["life"]) / 1.6, 0.0, 1.0)
		var node: MeshInstance3D = r["node"]
		var s := lerpf(2.6, 7.0, 1.0 - pow(1.0 - k, 2.0))
		node.scale = Vector3(s, 1.0, s)
		(r["mat"] as StandardMaterial3D).albedo_color.a = 0.85 * (1.0 - k)
		node.visible = k < 1.0
	for c in crashes:
		var life := float(c["life"])
		if life > 8.0:
			continue
		life += dt
		c["life"] = life
		var fk := clampf(life / 0.45, 0.0, 1.0)
		var fl: MeshInstance3D = c["flash"]
		fl.scale = Vector3.ONE * lerpf(0.8, 5.5, fk)
		(c["fmat"] as StandardMaterial3D).albedo_color.a = 0.9 * (1.0 - fk)
		fl.visible = fk < 1.0
		var li: OmniLight3D = c["light"]
		li.light_energy = 9.0 * (1.0 - fk)
		li.visible = fk < 1.0
		var sk := clampf((life - 4.0) / 4.0, 0.0, 1.0)
		(c["smat"] as StandardMaterial3D).albedo_color.a = 0.75 * (1.0 - sk) * clampf(life / 0.3, 0.0, 1.0)
		(c["scorch"] as MeshInstance3D).visible = sk < 1.0
	for pr in prints:
		var pl := float(pr["life"])
		if pl > 20.0:
			continue
		pl += dt
		pr["life"] = pl
		var fade := clampf((pl - 12.0) / 6.0, 0.0, 1.0)
		_set_fade(pr["node"], fade)
		(pr["node"] as Node3D).visible = fade < 1.0
	if not landed.is_empty():
		var keep: Array = []
		for e in landed:
			e["life"] = float(e["life"]) + dt
			if float(e["life"]) < LAND_LIFE:
				keep.append(e)
		landed = keep


## Bir düğümün ağları saydamlaşır (0 tam görünür, 1 görünmez)
static func _set_fade(n: Node, t: float) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).transparency = t
	if n is MeshInstance3D:
		(n as MeshInstance3D).transparency = t


func clear_effects() -> void:
	landed.clear()
	for pr in prints:
		pr["life"] = 99.0
		(pr["node"] as Node3D).visible = false
	for r in rings:
		r["life"] = 99.0
		(r["node"] as MeshInstance3D).visible = false
	for c in crashes:
		c["life"] = 99.0
		(c["flash"] as MeshInstance3D).visible = false
		(c["light"] as OmniLight3D).visible = false
		(c["scorch"] as MeshInstance3D).visible = false
	dust.emitting = false


func _gravity() -> float:
	return 3.71 if planet == "mars" else 1.62


func _dust_base() -> Color:
	return Color(0.74, 0.47, 0.32) if planet == "mars" else Color(0.62, 0.61, 0.6)


# ------------------------------------------------------------------ kurulum

## Seviyenin sahasını kurar. `s`: `NnsimSpaceport.site_json` (gezegen, iniş alanının yarıçapı…).
## Eğitimde gezegen "ikisi" olabilir: iki saha da kurulur, önce Ay görünür.
func build(d: Dictionary, s: Dictionary) -> void:
	def = d
	site = s
	look = String(s.get("look", d.get("look", "")))
	pad_radius = float(s.get("pad_radius", 10.0))
	var fr = _pick(site_info, ["duz_alan_yaricapi", "duz_bolge_yaricapi", "duz_yaricap"])
	var db = _pick(site_info, ["duz_bolge"])
	if fr == null and db is Dictionary:
		fr = _pick(db, ["yaricap"])
	if fr != null:
		flat_radius = maxf(float(fr), pad_radius + 8.0)
	for k in planets:
		(planets[k]["root"] as Node3D).queue_free()
	planets.clear()
	planet = ""
	hero_hidden = false
	clear_effects()
	var p := String(s.get("planet", "ay"))
	if p == "ikisi":
		_ensure_planet("mars")
		_ensure_planet("ay")
		set_planet("ay")
	else:
		set_planet("mars" if p == "mars" else "ay")
	_cam_ready = false


## Görünen gezegeni değiştirir (sahası yoksa kurar)
func set_planet(id: String) -> void:
	id = "mars" if id == "mars" else "ay"
	if id == planet and planets.has(id):
		return
	_ensure_planet(id)
	planet = id
	for k in planets:
		(planets[k]["root"] as Node3D).visible = k == id
	var pl: Dictionary = planets[id]
	we.environment = pl["env"]
	env = pl["env"]
	_apply_lights(id)
	_set_dust_color(_dust_base())
	dust_mat.gravity = Vector3(0, -_gravity(), 0)
	dust_mat.damping_min = 0.2 if id == "ay" else 1.2
	dust_mat.damping_max = 0.6 if id == "ay" else 2.4
	dust_mat.initial_velocity_min = 6.0 if id == "ay" else 3.0
	dust_mat.initial_velocity_max = 16.0 if id == "ay" else 9.0
	_dust_draw.size = Vector2(1.2, 1.2) if id == "ay" else Vector2(2.2, 2.2)


func _ensure_planet(id: String) -> void:
	if planets.has(id):
		return
	var root := Node3D.new()
	root3.add_child(root)
	var e := _make_env(id)
	planets[id] = {"root": root, "env": e}
	_build_ground(root, id)
	_build_pad(root, id)
	_build_props(root, id)
	_build_rocks(root, id)
	if id == "ay":
		_build_earth(root)


## Seviyenin görünümü (`look`: "ay", "ay_alacakaranlik", "mars", "mars_aksam"…) bu gezegen içinse
## türü ("alacakaranlik", "aksam"…), değilse "" (gezegenin varsayılanı)
func _variant(id: String) -> String:
	if look.begins_with(id + "_"):
		return look.substr(id.length() + 1)
	return ""


## Güneşin yönü (güneşe doğru, birim). Ay'da alçak (9°, iniş alanının +X−Z yanından), Mars'ta 34°.
## Alacakaranlıkta ve akşamları güneş ufku alçak bir yönde (−X+Z) çok alçak: Ay'da 3,5°, Mars'ta 7°.
## Zemin modelinin ufuk açıları (uzay_bilgi.json) varsa güneş o yöndeki dağların en az 1,2° üstünde
## kalır (yoksa üs dağların gölgesinde kalırdı).
func _sun_dir(id: String) -> Vector3:
	var v := _variant(id)
	var az_deg := -38.0 if id == "ay" else 28.0
	var elev := 9.0 if id == "ay" else 34.0
	if v == "alacakaranlik":
		az_deg = 135.0
		elev = 3.5
	elif v == "aksam" or v == "sabah":
		az_deg = 157.5 if id == "mars" else 135.0
		elev = 7.0 if id == "mars" else 5.0
	var az := deg_to_rad(az_deg)
	elev = maxf(elev, _horizon_deg(id, Vector2(cos(az), sin(az))) + 1.2)
	var e := deg_to_rad(elev)
	return Vector3(cos(e) * cos(az), sin(e), cos(e) * sin(az)).normalized()


## Zemin modelinin o yöndeki ufuk açısı (derece; uzay_bilgi.json'daki 16 yönden en yakını; yoksa 0)
func _horizon_deg(id: String, flat: Vector2) -> float:
	var z = _pick(_pick(site_info, ["zeminler"]), [id])
	var list = _pick(z, ["ufuk_acilari"])
	if not list is Array or not FileAccess.file_exists(M + ("ay_zemin.glb" if id == "ay" else "mars_zemin.glb")):
		return 0.0
	var best := -2.0
	var ang := 0.0
	for e in list:
		var d := _v3(_pick(e, ["yon_godot"]), Vector3.ZERO)
		var dd := Vector2(d.x, d.z).normalized().dot(flat.normalized())
		if dd > best:
			best = dd
			ang = float(_pick(e, ["en_yuksek_aci_derece"]) if _pick(e, ["en_yuksek_aci_derece"]) != null else 0.0)
	return ang


func _apply_lights(id: String) -> void:
	var q := Ayarlar.level()
	var to_sun := _sun_dir(id)
	_sun_flat = Vector3(to_sun.x, 0, to_sun.z).normalized()
	sun.transform.basis = Basis.looking_at(-to_sun, Vector3.UP)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q >= 1 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = Ayarlar.shadow_distance() * 1.25
	sun.directional_shadow_blend_splits = q >= 2
	sun.directional_shadow_fade_start = 0.85
	var fill_dir := Vector3(-to_sun.x, 0.0, -to_sun.z).normalized()
	fill_dir = (fill_dir + Vector3(0, 0.8, 0)).normalized()
	fill.transform.basis = Basis.looking_at(-fill_dir, Vector3.UP)
	var v := _variant(id)
	if id == "ay":
		sun.light_color = Color(1.0, 0.98, 0.95)
		sun.light_energy = 2.3 if v != "alacakaranlik" else 1.9
		sun.shadow_blur = 0.4
		sun.shadow_opacity = 1.0
		sun.light_angular_distance = 0.5 if Ayarlar.soft_shadows() else 0.0
		fill.light_color = Color(0.58, 0.68, 0.9)
		fill.light_energy = 0.2 if v != "alacakaranlik" else 0.13
	elif v == "aksam" or v == "sabah":
		# Mars'ta gün batımı: alçak, soluk mavi-gri ışık
		sun.light_color = Color(0.8, 0.86, 0.96)
		sun.light_energy = 1.0
		sun.shadow_blur = 2.6
		sun.shadow_opacity = 0.85
		sun.light_angular_distance = 1.6 if Ayarlar.soft_shadows() else 0.0
		fill.light_color = Color(0.7, 0.55, 0.5)
		fill.light_energy = 0.14
	else:
		sun.light_color = Color(1.0, 0.93, 0.84)
		sun.light_energy = 1.35
		sun.shadow_blur = 2.2
		sun.shadow_opacity = 0.88
		sun.light_angular_distance = 1.6 if Ayarlar.soft_shadows() else 0.0
		fill.light_color = Color(0.95, 0.66, 0.48)
		fill.light_energy = 0.18
	vp.msaa_3d = Ayarlar.msaa()
	vp.use_taa = Ayarlar.taa()
	vp.use_debanding = q >= 2


## Gezegenin ortamı: gökyüzü, ortam ışığı, sis, parlama, ekran uzayı efektleri
func _make_env(id: String) -> Environment:
	var q := Ayarlar.level()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = MOON_SKY if id == "ay" else MARS_SKY
	sm.shader = sh
	if id == "ay":
		var stars: Texture2D = WorldView._tex(STARS_PNG) if FileAccess.file_exists(STARS_PNG) else null
		sm.set_shader_parameter("has_stars", stars != null)
		if stars != null:
			sm.set_shader_parameter("stars", stars)
	elif _variant(id) in ["aksam", "sabah"]:
		# Mars'ta gün batımı: gökyüzü koyulur, güneşin çevresi mavileşir
		sm.set_shader_parameter("zenith", Color(0.2, 0.15, 0.14))
		sm.set_shader_parameter("horizon", Color(0.52, 0.4, 0.32))
		sm.set_shader_parameter("halo", Color(0.5, 0.64, 0.88))
		sm.set_shader_parameter("halo_amount", 0.85)
		sm.set_shader_parameter("energy", 0.9)
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_128 if q < 2 else Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_AUTOMATIC
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var v := _variant(id)
	if id == "ay":
		# Havasız: ortam ışığı neredeyse yok, sis yok
		e.ambient_light_color = Color(0.55, 0.6, 0.72)
		e.ambient_light_energy = 0.07 if v != "alacakaranlik" else 0.05
		e.tonemap_exposure = 1.0
		e.fog_enabled = false
		e.volumetric_fog_enabled = false
	else:
		var dusk := v == "aksam" or v == "sabah"
		e.ambient_light_color = Color(0.78, 0.55, 0.4) if not dusk else Color(0.58, 0.5, 0.52)
		e.ambient_light_energy = 0.55 if not dusk else 0.42
		e.tonemap_exposure = 1.05
		e.fog_enabled = true
		e.fog_mode = Environment.FOG_MODE_DEPTH
		e.fog_light_color = Color(0.8, 0.6, 0.44) if not dusk else Color(0.5, 0.41, 0.38)
		e.fog_light_energy = 1.0
		e.fog_depth_begin = 70.0
		e.fog_depth_end = 1900.0
		e.fog_depth_curve = 1.4
		e.fog_density = 0.62
		e.fog_sky_affect = 0.2
		e.fog_aerial_perspective = 0.35
		e.fog_sun_scatter = 0.15
		e.volumetric_fog_enabled = Ayarlar.volumetric_fog()
		if e.volumetric_fog_enabled:
			e.volumetric_fog_density = 0.0025
			e.volumetric_fog_albedo = Color(0.88, 0.7, 0.55)
			e.volumetric_fog_anisotropy = 0.5
			e.volumetric_fog_length = 120.0
			e.volumetric_fog_ambient_inject = 0.3
			e.volumetric_fog_sky_affect = 0.0
			e.volumetric_fog_temporal_reprojection_enabled = true
	e.ssao_enabled = q >= 1
	e.ssao_radius = 1.6
	e.ssao_intensity = 1.6
	e.ssao_power = 1.3
	e.ssil_enabled = Ayarlar.ssil()
	e.ssil_radius = 4.0
	e.ssil_intensity = 0.6
	e.ssr_enabled = false
	e.sdfgi_enabled = Ayarlar.sdfgi()
	if e.sdfgi_enabled:
		e.sdfgi_use_occlusion = true
		e.sdfgi_cascades = 4
		e.sdfgi_min_cell_size = 0.3
		e.sdfgi_energy = 0.8
		e.sdfgi_read_sky_light = id == "mars"
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.glow_bloom = 0.03
	e.glow_hdr_threshold = 1.0
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.08 if id == "ay" else 1.04
	e.adjustment_saturation = 1.0 if id == "ay" else 1.06
	return e


# ------------------------------------------------------------------ zemin

## uzay_bilgi.json'da gezegene ait kısım (yoksa dosyanın kökü)
func _planet_info(id: String) -> Dictionary:
	var p = _pick(site_info, [id, "ay" if id == "ay" else "mars", "gezegenler"])
	if p is Dictionary and p.has(id):
		p = p[id]
	return p if p is Dictionary else site_info


func _build_ground(root: Node3D, id: String) -> void:
	var scene := RobotView.glb_scene(M + ("ay_zemin.glb" if id == "ay" else "mars_zemin.glb"))
	var extent := 0.0
	if scene != null:
		root.add_child(scene)
		for mi in scene.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			var ab := (mi as MeshInstance3D).get_aabb()
			extent = maxf(extent, maxf(absf(ab.position.x), absf(ab.end.x)))
			extent = maxf(extent, maxf(absf(ab.position.z), absf(ab.end.z)))
	# Model yeterince büyükse (ufuktaki dağlarıyla) yedek zemin gerekmez; kayalar modelin yüksekliğine
	if extent >= 1000.0:
		_relief[id] = null
		_hgrid[id] = _height_grid(scene)
		return
	# Yedek ya da modelin ötesi: düz merkezli, kraterli, tepeli zemin ağı (modelin içinde kalan
	# kısmı biraz aşağıda, görünmez)
	var mi := MeshInstance3D.new()
	mi.mesh = _terrain_mesh(id, extent * 0.96 if extent > 0.0 else 0.0)
	mi.material_override = _ground_material(id)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mi)


func _ground_material(id: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = GROUND_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	var dir := "res://assets/dokular/gravel_ground_01/gravel_ground_01_"
	var alb: Texture2D = WorldView._tex(dir + "diff_2k.jpg") if FileAccess.file_exists(dir + "diff_2k.jpg") else null
	m.set_shader_parameter("has_tex", alb != null)
	if alb != null:
		m.set_shader_parameter("alb_tex", alb)
		m.set_shader_parameter("nor_tex", WorldView._tex(dir + "nor_gl_2k.jpg"))
	var nt := NoiseTexture2D.new()
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	nt.generate_mipmaps = true
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.012
	fn.fractal_octaves = 4
	fn.seed = 7 if id == "ay" else 11
	nt.noise = fn
	m.set_shader_parameter("noise_tex", nt)
	if id == "ay":
		m.set_shader_parameter("tint", Color(0.6, 0.59, 0.57))
		m.set_shader_parameter("tint2", Color(0.4, 0.4, 0.39))
		m.set_shader_parameter("sat", 0.05)
	else:
		m.set_shader_parameter("tint", Color(0.72, 0.43, 0.27))
		m.set_shader_parameter("tint2", Color(0.5, 0.29, 0.19))
		m.set_shader_parameter("sat", 0.35)
	return m


## Zeminin yüksekliği: iniş alanının çevresi düz, ötesinde gürültü, kraterler ve ufka doğru tepeler
func _height(x: float, z: float, n: FastNoiseLite, craters: Array, id: String) -> float:
	var r := sqrt(x * x + z * z)
	var w := smoothstep(flat_radius, flat_radius * 2.4, r)
	if w <= 0.0:
		return 0.0
	var amp := lerpf(0.5, 5.0, clampf((r - flat_radius) / 700.0, 0.0, 1.0))
	var h := n.get_noise_2d(x, z) * amp + n.get_noise_2d(x * 4.0 + 91.0, z * 4.0 - 33.0) * 0.25
	for c in craters:
		var cr: float = c[2]
		var dd := Vector2(x - float(c[0]), z - float(c[1])).length() / cr
		if dd < 1.6:
			# Çanak (−derinlik) ve yükseltilmiş kenar
			var bowl := -float(c[3]) * (1.0 - smoothstep(0.0, 1.0, dd * dd))
			var rim := float(c[3]) * 0.45 * exp(-pow((dd - 1.0) / 0.22, 2.0))
			h += bowl + rim
	var far := smoothstep(700.0, 1900.0, r)
	if far > 0.0:
		var ridge := 1.0 - absf(n.get_noise_2d(x * 0.35 + 300.0, z * 0.35 - 120.0))
		h += far * ridge * ridge * (70.0 if id == "ay" else 110.0)
	return h * w


func _terrain_mesh(id: String, hole: float) -> ArrayMesh:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.006
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 4
	n.seed = 5 if id == "ay" else 23
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234 if id == "ay" else 4321
	var craters: Array = []
	var nc := 26 if id == "ay" else 10
	for k in nc:
		var a := rng.randf() * TAU
		var r := rng.randf_range(flat_radius * 2.6, 900.0)
		var cr := rng.randf_range(8.0, 45.0) if r < 400.0 else rng.randf_range(20.0, 90.0)
		craters.append([cos(a) * r, sin(a) * r, cr, cr * rng.randf_range(0.12, 0.22)])
	_relief[id] = [n, craters]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 128
	var radii: Array = [0.0]
	var rr := 2.0
	while rr < 3200.0:
		radii.append(rr)
		rr = rr * 1.07 + 0.6
	radii.append(3200.0)
	# Zemin modeli varsa ağ onun kenarından başlar; modelin karesinin köşelerinde kalan kısım biraz
	# aşağıda (model üstte görünsün)
	if hole > 0.0:
		var kept: Array = []
		for r in radii:
			if float(r) >= hole * 0.97:
				kept.append(r)
		radii = kept
	var rings := radii.size()
	for i in rings:
		var r: float = radii[i]
		for s in segs:
			var a := TAU * s / segs
			var x := cos(a) * r
			var z := sin(a) * r
			var y := _height(x, z, n, craters, id)
			if hole > 0.0 and absf(x) < hole * 1.03 and absf(z) < hole * 1.03:
				y -= 0.4
			st.set_uv(Vector2(x, z) * 0.2)
			st.add_vertex(Vector3(x, y, z))
	for i in rings - 1:
		for s in segs:
			var s2 := (s + 1) % segs
			var a0 := i * segs + s
			var a1 := i * segs + s2
			var b0 := (i + 1) * segs + s
			var b1 := (i + 1) * segs + s2
			# Godot'da ön yüz saat yönünde (üstten bakınca)
			st.add_index(a0)
			st.add_index(b0)
			st.add_index(a1)
			st.add_index(a1)
			st.add_index(b0)
			st.add_index(b1)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


## İniş alanı: us_pist.glb (20 m'lik pist, üstü y = 0,01, kenar ışıkları "isik"); yoksa beton disk,
## sarı–siyah kenar halkası, iç halka ve artı işareti, kenarda ışıklar
func _build_pad(root: Node3D, id: String) -> void:
	var scene := RobotView.glb_scene(M + "us_pist.glb")
	if scene != null:
		var dia := 20.0
		var pi_ = _pick(site_info, ["pist", "inis_pisti", "us_pist"])
		var pd = _pick(pi_, ["cap", "çap", "cap_m"])
		if pd != null:
			dia = float(pd)
		elif _pick(pi_, ["yaricap"]) != null:
			dia = 2.0 * float(pi_["yaricap"])
		var s := pad_radius * 2.0 / maxf(dia, 1.0)
		scene.scale = Vector3(s, 1.0, s)
		if id == "mars":
			# Pist iki gezegende aynı gri: Mars'ta tozla hafif kızıla çalar
			for n in scene.find_children("*", "MeshInstance3D", true, false):
				var g := n as MeshInstance3D
				for k in g.mesh.get_surface_count():
					var m := g.mesh.surface_get_material(k)
					if m is BaseMaterial3D and m.resource_name == "pist":
						var t := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
						t.albedo_color = t.albedo_color * Color(1.0, 0.86, 0.76)
						g.set_surface_override_material(k, t)
		root.add_child(scene)
		_pad_lights(root, id)
		return
	var concrete: BaseMaterial3D = WorldView._pbr("concrete_floor_02", "1k", 0.25, Color(0.72, 0.71, 0.7) if id == "ay" else Color(0.75, 0.66, 0.6), Color(0.55, 0.55, 0.55))
	var disc := MeshInstance3D.new()
	disc.mesh = _cyl(pad_radius + 0.6, pad_radius + 1.1, 0.32, 64)
	disc.material_override = concrete
	disc.position = Vector3(0, 0.01 - 0.16, 0)
	root.add_child(disc)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y := 0.018
	var segs := 64
	for s in segs:
		var a0 := TAU * s / segs
		var a1 := TAU * (s + 1) / segs
		var col := Color(0.95, 0.75, 0.12) if (s / 2) % 2 == 0 else Color(0.08, 0.08, 0.08)
		_ring_quad(st, a0, a1, pad_radius - 0.7, pad_radius - 0.1, y, col)
		_ring_quad(st, a0, a1, pad_radius * 0.55 - 0.18, pad_radius * 0.55 + 0.18, y, Color(0.93, 0.93, 0.92))
	for d in [Vector3(1, 0, 0), Vector3(0, 0, 1)]:
		var c := Vector3.ZERO
		var along: Vector3 = d * 2.4
		var across := Vector3(-d.z, 0, d.x) * 0.22
		st.set_color(Color(0.93, 0.93, 0.92))
		for v in [c - along - across, c + along - across, c + along + across, c - along - across, c + along + across, c - along + across]:
			st.set_normal(Vector3.UP)
			st.add_vertex((v as Vector3) + Vector3(0, y + 0.001, 0))
	var marks := MeshInstance3D.new()
	marks.mesh = st.commit()
	var vm := StandardMaterial3D.new()
	vm.vertex_color_use_as_albedo = true
	vm.roughness = 0.7
	marks.material_override = vm
	marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(marks)
	# Kenar ışıkları
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _cyl(0.1, 0.12, 0.14, 10)
	var nl := 20
	mm.instance_count = nl
	for k in nl:
		var a := TAU * k / nl
		mm.set_instance_transform(k, Transform3D(Basis(), Vector3(cos(a), 0, sin(a)) * (pad_radius + 0.35) + Vector3(0, 0.08, 0)))
	var lmi := MultiMeshInstance3D.new()
	lmi.multimesh = mm
	lmi.material_override = _glow(Color(1.0, 0.72, 0.35), 5.0, "isik")
	lmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(lmi)


func _ring_quad(st: SurfaceTool, a0: float, a1: float, r0: float, r1: float, y: float, c: Color) -> void:
	var p00 := Vector3(cos(a0) * r0, y, sin(a0) * r0)
	var p01 := Vector3(cos(a1) * r0, y, sin(a1) * r0)
	var p10 := Vector3(cos(a0) * r1, y, sin(a0) * r1)
	var p11 := Vector3(cos(a1) * r1, y, sin(a1) * r1)
	st.set_color(c)
	for v in [p00, p10, p11, p00, p11, p01]:
		st.set_normal(Vector3.UP)
		st.add_vertex(v)


## Üs binaları: uzay_bilgi.json'daki önerilen yerler (gezegene göre ya da ortak), yoksa varsayılan
## yerleşim; iniş bölgesinin dışında. Model yoksa basit şekil.
func _build_props(root: Node3D, id: String) -> void:
	for p in prop_places(id):
		var name: String = p[0]
		var node: Node3D = RobotView.glb_scene(M + name + ".glb")
		var model := node != null
		if node == null:
			node = _fallback_prop(name, id)
		node.position = p[1]
		node.rotation.y = float(p[2])
		if model and name == "us_gunes_paneli":
			# Ön yüz (yerel +Z) güneşe: uzay_bilgi.json'un tarifi (Blender azimutuyla yaw = azimut − 270°)
			var to_sun := _sun_dir(id)
			node.rotation.y = deg_to_rad(rad_to_deg(atan2(-to_sun.z, to_sun.x)) - 270.0)
		if p.size() > 3 and float(p[3]) != 1.0:
			node.scale = Vector3.ONE * float(p[3])
		root.add_child(node)


## Işık direklerinin gerçek ışıkları: direğin tepesinden iniş alanına gölgesiz spot (ışıyan malzeme sahneyi
## aydınlatmaz). Gündüz zayıf, alacakaranlıkta ve akşam güçlü.
func _pad_lights(root: Node3D, id: String) -> void:
	if Ayarlar.level() < 1:
		return
	var v := _variant(id)
	var dusk := v != ""
	for p in prop_places(id):
		if String(p[0]) != "us_isik_diregi":
			continue
		var base: Vector3 = p[1]
		var top := base + Vector3(0, 8.8, 0)
		var target := Vector3(0, 0, 0)
		var sp := SpotLight3D.new()
		var dist := top.distance_to(target)
		sp.transform = Transform3D(Basis.looking_at(target - top, Vector3.UP), top)
		sp.spot_range = dist + 25.0
		sp.spot_angle = clampf(rad_to_deg(atan((pad_radius + 4.0) / dist)), 8.0, 40.0)
		sp.spot_attenuation = 0.6
		sp.light_energy = 14.0 if dusk else 5.0
		sp.light_color = Color(1.0, 0.95, 0.86)
		sp.shadow_enabled = false
		sp.light_specular = 0.4
		root.add_child(sp)


## Üs binalarının yerleri: [[ad, konum, dönüş (rad), ölçek]]
func prop_places(id: String) -> Array:
	return site_props(id, pad_radius)


## Üs binalarının yerleri (brifingin haritası da kullanır): uzay_bilgi.json'daki öneri (gezegene göre
## ya da ortak), yoksa varsayılan yerleşim
static func site_props(id: String, pad_r: float = 10.0) -> Array:
	var out: Array = []
	var si := _json(M + "uzay_bilgi.json")
	var info = _pick(si, [id])
	if not info is Dictionary:
		var gz = _pick(si, ["gezegenler"])
		info = _pick(gz, [id]) if gz is Dictionary else null
	var pl = _pick(info, ["yerlesim_onerisi", "yerlesim", "binalar", "us_yerlesimi"]) if info is Dictionary else null
	if pl == null:
		pl = _pick(si, ["yerlesim_onerisi", "yerlesim", "binalar", "us_yerlesimi"])
	if pl is Array:
		for e in pl:
			if e is Dictionary:
				var nm = _pick(e, ["dosya", "model", "ad"])
				var name := String(nm if nm != null else "").get_basename()
				var pos := _v3(_pick(e, ["konum", "pos"]), Vector3.INF)
				if name == "" or pos == Vector3.INF:
					continue
				var sc = _pick(e, ["olcek", "ölçek", "scale"])
				out.append([name, pos, RobotView._yaw_of(e), float(sc) if sc != null and not sc is Array else 1.0])
	if out.is_empty():
		out = _default_places(pad_r)
	return out


## Varsayılan yerleşim: binalar 45–90 m ötede (eğitimde roketler 40 m'ye kadar uzaktan başlar),
## iniş alanının çevresinde dört ışık direği
static func _default_places(pad_r: float) -> Array:
	var out: Array = []
	out.append(["us_habitat", Vector3(62, 0, -46), deg_to_rad(-30.0), 1.0])
	out.append(["us_kubbe", Vector3(78, 0, -22), 0.0, 1.0])
	out.append(["us_kubbe", Vector3(70, 0, -64), 0.0, 0.8])
	out.append(["us_kargo", Vector3(50, 0, -30), deg_to_rad(15.0), 1.0])
	out.append(["us_kargo", Vector3(53, 0, -26), deg_to_rad(40.0), 1.0])
	out.append(["us_gunes_paneli", Vector3(-60, 0, -58), deg_to_rad(20.0), 1.0])
	out.append(["us_gunes_paneli", Vector3(-70, 0, -48), deg_to_rad(20.0), 1.0])
	out.append(["us_gunes_paneli", Vector3(-80, 0, -38), deg_to_rad(20.0), 1.0])
	out.append(["us_anten", Vector3(-58, 0, 52), deg_to_rad(140.0), 1.0])
	out.append(["us_yakit_tanki", Vector3(48, 0, 50), deg_to_rad(-60.0), 1.0])
	out.append(["us_yakit_tanki", Vector3(54, 0, 58), deg_to_rad(-60.0), 1.0])
	out.append(["us_gezici", Vector3(34, 0, 26), deg_to_rad(-120.0), 1.0])
	out.append(["us_kule", Vector3(-30, 0, -24), deg_to_rad(45.0), 1.0])
	for k in 4:
		var a := PI * 0.25 + PI * 0.5 * k
		out.append(["us_isik_diregi", Vector3(cos(a), 0, sin(a)) * (pad_r + 4.0), -a, 1.0])
	return out


func _fallback_prop(name: String, id: String) -> Node3D:
	var node := Node3D.new()
	var white := _mat(Color(0.82, 0.83, 0.84) if id == "ay" else Color(0.8, 0.74, 0.68), 0.5, 0.1)
	var metal := _mat(Color(0.45, 0.47, 0.5), 0.35, 0.7)
	var add := func(mesh: Mesh, at: Vector3, mat: Material) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.position = at
		node.add_child(mi)
	match name:
		"us_habitat":
			var cy := _cyl(2.4, 2.4, 10.0, 24)
			var mi := MeshInstance3D.new()
			mi.mesh = cy
			mi.material_override = white
			mi.rotation.z = PI * 0.5
			mi.position = Vector3(0, 2.4, 0)
			node.add_child(mi)
			add.call(_box(Vector3(0.6, 0.6, 1.2)), Vector3(0, 4.7, 0), _glow(Color(1.0, 0.8, 0.5), 2.0, "isik"))
		"us_kubbe":
			var sp := SphereMesh.new()
			sp.radius = 5.0
			sp.height = 10.0
			sp.is_hemisphere = true
			add.call(sp, Vector3.ZERO, white)
		"us_gunes_paneli":
			add.call(_box(Vector3(0.15, 2.0, 0.15)), Vector3(0, 1.0, 0), metal)
			var mi := MeshInstance3D.new()
			mi.mesh = _box(Vector3(6.0, 0.08, 2.6))
			mi.material_override = _mat(Color(0.08, 0.12, 0.25), 0.2, 0.6)
			mi.position = Vector3(0, 2.1, 0)
			mi.rotation.x = deg_to_rad(-35.0)
			node.add_child(mi)
		"us_anten":
			add.call(_cyl(0.15, 0.25, 8.0, 10), Vector3(0, 4.0, 0), metal)
			var dish := SphereMesh.new()
			dish.radius = 1.6
			dish.height = 1.0
			dish.is_hemisphere = true
			var mi := MeshInstance3D.new()
			mi.mesh = dish
			mi.material_override = white
			mi.position = Vector3(0, 8.2, 0)
			mi.rotation.x = deg_to_rad(-120.0)
			node.add_child(mi)
		"us_yakit_tanki":
			var mi := MeshInstance3D.new()
			mi.mesh = _cyl(1.5, 1.5, 7.0, 20)
			mi.material_override = white
			mi.rotation.z = PI * 0.5
			mi.position = Vector3(0, 1.8, 0)
			node.add_child(mi)
			add.call(_box(Vector3(5.0, 0.3, 2.4)), Vector3(0, 0.15, 0), metal)
		"us_gezici":
			add.call(_box(Vector3(3.2, 1.0, 2.0)), Vector3(0, 1.0, 0), white)
			for wx in [-1.1, 1.1]:
				for wz in [-1.05, 1.05]:
					var w := MeshInstance3D.new()
					w.mesh = _cyl(0.45, 0.45, 0.3, 12)
					w.material_override = _mat(Color(0.15, 0.15, 0.16), 0.8)
					w.rotation.x = PI * 0.5
					w.position = Vector3(wx, 0.45, wz)
					node.add_child(w)
		"us_kule":
			add.call(_box(Vector3(1.6, 16.0, 1.6)), Vector3(0, 8.0, 0), metal)
			add.call(_box(Vector3(0.3, 0.3, 0.3)), Vector3(0, 16.3, 0), _glow(Color(1.0, 0.2, 0.1), 6.0, "isik"))
		"us_isik_diregi":
			add.call(_cyl(0.08, 0.12, 6.0, 8), Vector3(0, 3.0, 0), metal)
			add.call(_box(Vector3(0.7, 0.25, 0.4)), Vector3(0, 6.0, 0), _glow(Color(1.0, 0.92, 0.78), 3.0, "isik"))
		"us_kargo":
			add.call(_box(Vector3(2.4, 1.6, 1.6)), Vector3(0, 0.8, 0), _mat(Color(0.7, 0.45, 0.2), 0.7))
		_:
			add.call(_box(Vector3(2, 2, 2)), Vector3(0, 1, 0), white)
	return node


## Kayalar (uzay_bilgi.json'un önerisi): küçükler (modeldeki _01–_03) düz bölgede, 25 m'nin ötesinde ve üs
## kümesinden uzakta; büyükler (_04–_08) 95 m'nin ötesinde, zeminin yüksekliğine oturtulmuş; rastgele
## yaw ve ölçek. Model yoksa yamuk küreler.
func _build_rocks(root: Node3D, id: String) -> void:
	var small: Array = []
	var big: Array = []
	var model := false
	var scene := RobotView.glb_scene(M + ("ay_kayalar.glb" if id == "ay" else "mars_kayalar.glb"))
	if scene != null:
		for n in scene.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				continue
			var nm := String(mi.name)
			var k := nm.right(1).to_int() if nm.contains("_kaya_0") else -1
			var ab := mi.mesh.get_aabb()
			var is_small := (k >= 1 and k <= 3) if k > 0 else maxf(ab.size.x, maxf(ab.size.y, ab.size.z)) < 0.8
			(small if is_small else big).append(mi.mesh)
		scene.free()
		model = not small.is_empty() or not big.is_empty()
	if small.is_empty() and big.is_empty():
		var rmat := _mat(Color(0.5, 0.49, 0.47) if id == "ay" else Color(0.55, 0.32, 0.2), 0.95)
		for k in 3:
			var m := _rock_mesh(k, rmat)
			small.append(m)
			big.append(m)
	if small.is_empty():
		small = big
	if big.is_empty():
		big = small
	var rng := RandomNumberGenerator.new()
	rng.seed = 99 if id == "ay" else 77
	var q := Ayarlar.level()
	var n_small := int([120, 220, 320, 380][q])
	var n_big := int([50, 90, 130, 150][q])
	var places: Array = []
	for p in prop_places(id):
		places.append(p[1])
	var lists: Dictionary = {}
	var inner := 25.0
	var outer := maxf(flat_radius - 2.0, 60.0)
	var tries := 0
	var placed := 0
	while placed < n_small and tries < n_small * 6:
		tries += 1
		var r := sqrt(rng.randf_range(inner * inner, outer * outer))
		var a := rng.randf() * TAU
		var pos := Vector3(cos(a) * r, 0.0, sin(a) * r)
		if _near_any(pos, places, 9.0):
			continue
		pos.y = _surface_h(id, pos.x, pos.z)
		var sc := rng.randf_range(0.7, 1.3) if model else rng.randf_range(0.15, 0.5)
		_add_rock(lists, small[rng.randi() % small.size()], pos, sc, rng, model)
		placed += 1
	tries = 0
	placed = 0
	while placed < n_big and tries < n_big * 6:
		tries += 1
		var r := 95.0 + 420.0 * pow(rng.randf(), 1.6)
		var a := rng.randf() * TAU
		var pos := Vector3(cos(a) * r, 0.0, sin(a) * r)
		if _near_any(pos, places, 14.0):
			continue
		pos.y = _surface_h(id, pos.x, pos.z)
		var sc := rng.randf_range(0.7, 1.4) if model else rng.randf_range(0.6, 2.6)
		_add_rock(lists, big[rng.randi() % big.size()], pos, sc, rng, model)
		placed += 1
	for mesh in lists:
		var tfs: Array = lists[mesh]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = tfs.size()
		for i in tfs.size():
			mm.set_instance_transform(i, tfs[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(mmi)


static func _near_any(p: Vector3, places: Array, r: float) -> bool:
	for q in places:
		if Vector2(p.x - (q as Vector3).x, p.z - (q as Vector3).z).length() < r:
			return true
	return false


## Bir kaya: rastgele yaw; model kayalarının orijini taban çizgisinde, yedek kürenin altı biraz gömülü
static func _add_rock(lists: Dictionary, mesh: Mesh, pos: Vector3, sc: float, rng: RandomNumberGenerator, model: bool) -> void:
	var b := Basis(Vector3.UP, rng.randf() * TAU)
	if model:
		b = b.scaled(Vector3.ONE * sc)
	else:
		b = b * Basis.from_scale(Vector3(sc * rng.randf_range(0.8, 1.3), sc * rng.randf_range(0.5, 0.9), sc * rng.randf_range(0.8, 1.3)))
		pos.y -= sc * 0.12
	if not lists.has(mesh):
		lists[mesh] = []
	(lists[mesh] as Array).append(Transform3D(b, pos))


## Zeminin yüksekliği: yedek zeminde gürültüden, zemin modelinde (düz bölgenin ötesinde) modelin köşelerinden
## çıkarılan 10 m'lik ızgaradan
func _surface_h(id: String, x: float, z: float) -> float:
	var rel = _relief.get(id, null)
	if rel is Array:
		return _height(x, z, rel[0], rel[1], id)
	if sqrt(x * x + z * z) <= flat_radius:
		return 0.0
	var g = _hgrid.get(id, null)
	if not g is Dictionary:
		return 0.0
	var c := Vector2i(floori(x / 10.0), floori(z / 10.0))
	var sum := 0.0
	var cnt := 0
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			var e = g.get(c + Vector2i(dx, dz), null)
			if e != null:
				var w := 4.0 if dx == 0 and dz == 0 else 1.0
				sum += float(e[0]) / float(e[1]) * w
				cnt += int(w)
	return sum / float(cnt) if cnt > 0 else 0.0


## Zemin modelinin köşelerinden yükseklik ızgarası (merkezden 700 m'ye kadar, 10 m'lik hücreler)
func _height_grid(scene: Node3D) -> Dictionary:
	var g := {}
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not String(mi.name).contains("zemin"):
			continue
		var xf := _rel_tf(mi, scene)
		for k in mi.mesh.get_surface_count():
			var v: PackedVector3Array = mi.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]
			for p in v:
				var w := xf * p
				if absf(w.x) > 700.0 or absf(w.z) > 700.0:
					continue
				var c := Vector2i(floori(w.x / 10.0), floori(w.z / 10.0))
				var e = g.get(c, null)
				if e == null:
					g[c] = [w.y, 1]
				else:
					e[0] = float(e[0]) + w.y
					e[1] = int(e[1]) + 1
	return g


static func _rock_total(per: Array) -> int:
	var t := 0
	for a in per:
		t += (a as Array).size()
	return t


static func _rock_mesh(seed: int, mat: Material) -> ArrayMesh:
	var sp := SphereMesh.new()
	sp.radius = 1.0
	sp.height = 2.0
	sp.radial_segments = 9
	sp.rings = 6
	var arr := sp.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n := FastNoiseLite.new()
	n.seed = 17 + seed * 13
	n.frequency = 1.3
	for i in v.size():
		var d := v[i].normalized()
		var k := 1.0 + 0.32 * n.get_noise_3dv(d * 2.0)
		var p := d * k
		if p.y < -0.3:
			p.y = -0.3 + (p.y + 0.3) * 0.25
		v[i] = p
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for i in idx.size():
		st.add_vertex(v[idx[i]])
	st.generate_normals()
	var out := st.commit()
	out.surface_set_material(0, mat)
	return out


## Ay'dan Dünya: ufkun ~7° üstünde, genel ve iniş alanı kameralarının bakış yönüne yakın; model yoksa
## gölgelendiricili küre
func _build_earth(root: Node3D) -> void:
	var node: Node3D = RobotView.glb_scene(M + "ay_dunya.glb")
	var radius_model := 1.0
	if node == null:
		var mi := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 1.0
		sp.height = 2.0
		sp.radial_segments = 64
		sp.rings = 32
		mi.mesh = sp
		var sh := Shader.new()
		sh.code = EARTH_SHADER
		var m := ShaderMaterial.new()
		m.shader = sh
		for k in ["noise_tex", "cloud_tex"]:
			var nt := NoiseTexture2D.new()
			nt.width = 512
			nt.height = 256
			nt.seamless = true
			var fn := FastNoiseLite.new()
			fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
			fn.frequency = 0.008 if k == "noise_tex" else 0.02
			fn.fractal_octaves = 5
			fn.seed = 3 if k == "noise_tex" else 9
			nt.noise = fn
			m.set_shader_parameter(k, nt)
		mi.material_override = m
		node = mi
	else:
		var ab := AABB()
		var first := true
		for mi in node.find_children("*", "MeshInstance3D", true, false):
			var a := (mi as MeshInstance3D).get_aabb()
			ab = a if first else ab.merge(a)
			first = false
		if not first:
			radius_model = maxf(ab.size.x, maxf(ab.size.y, ab.size.z)) * 0.5
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if node is MeshInstance3D:
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Genel kamera ve iniş alanı kamerası güneşi arkalarına alıp güneşin ~140° yanına bakar: Dünya o
	# yönün ~20° yanında, ufkun ~7° üstünde (güneşten ~120° uzakta: çoğu aydınlık)
	var to_sun := _sun_dir("ay")
	var az := atan2(to_sun.z, to_sun.x) - deg_to_rad(122.0)
	var el := deg_to_rad(7.5)
	var dist := 5200.0
	var dir := Vector3(cos(el) * cos(az), sin(el), cos(el) * sin(az))
	# Görünen çap ~3° (gerçeği ~1,9°; oyunda biraz büyük)
	var radius := dist * tan(deg_to_rad(1.5))
	var e = _pick(site_info, ["dunya", "ay_dunya"])
	if e is Dictionary:
		var yo = _pick(e, ["yerlesim_onerisi"])
		if not yo is Dictionary:
			yo = e
		var d2 := _v3(_pick(yo, ["yon_godot", "yon", "konum"]), Vector3.INF)
		if d2 != Vector3.INF and d2.length() > 0.01:
			dir = d2.normalized()
		if _pick(yo, ["uzaklik"]) != null:
			dist = clampf(float(yo["uzaklik"]), 1000.0, 8000.0)
			radius = dist * tan(deg_to_rad(1.5))
		if _pick(yo, ["olcek_onizleme"]) != null and _pick(yo, ["uzaklik"]) != null:
			radius = float(yo["olcek_onizleme"]) * dist / float(yo["uzaklik"])
	node.scale = Vector3.ONE * radius / maxf(radius_model, 1e-3)
	node.position = dir * dist
	node.rotation = Vector3(deg_to_rad(23.0), 1.3, 0.0)
	root.add_child(node)
	# Atmosfer halkası (modelde "atmosfer" ya da "halka" adlı düğüm): kameraya çevrilir
	for c in node.find_children("*", "Node3D", true, false):
		var nm := String(c.name).to_lower()
		if nm.contains("atmosfer") or nm.contains("halka"):
			_earth_ring = c
			break


# ------------------------------------------------------------------ hayalet

## Son deneme inişinin (ya da sürenin) yolu: ağırlık merkezinin yolu, 3D çizgi
func set_ghost(path: PackedVector3Array, col: Color = Color(0.49, 0.83, 0.99, 0.8)) -> void:
	ghost_mat.set_shader_parameter("color", col)
	var pts := PackedVector3Array()
	for p in path:
		if pts.is_empty() or pts[pts.size() - 1].distance_to(p) > 0.25:
			pts.append(p)
	ghost_mi.mesh = UcakView.tube_mesh(pts, false, 4) if pts.size() >= 2 else null
	ghost_mi.visible = show_ghost and ghost_mi.mesh != null


func set_show_ghost(on: bool) -> void:
	show_ghost = on
	ghost_mi.visible = on and ghost_mi.mesh != null


func set_show_label(on: bool) -> void:
	_show_label = on


# ------------------------------------------------------------------ her kare

static func _lerp_tf(a: PackedFloat32Array, b: PackedFloat32Array, k: int, t: float) -> Transform3D:
	var tb := UzayCharts.Yardim.pose_tf(b, k)
	if a.size() != b.size() or t >= 0.999:
		return tb
	var ta := UzayCharts.Yardim.pose_tf(a, k)
	if ta.origin.distance_squared_to(tb.origin) > 64.0:
		return tb
	var q := ta.basis.get_rotation_quaternion().slerp(tb.basis.get_rotation_quaternion(), t)
	return Transform3D(Basis(q), ta.origin.lerp(tb.origin, t))


static func _lerp_val(a: PackedFloat32Array, b: PackedFloat32Array, i: int, t: float) -> float:
	if a.size() != b.size():
		return b[i]
	return lerpf(a[i], b[i], t)


## Görünümü günceller. `prev`, `cur`: roket pozları (roket başına 14 sayı; ardışık iki adım),
## `states`: roketlerin durumu (`rocket_states`: roket başına 6 sayı; boş olabilir), `alpha`: iki poz
## arasındaki konum (0–1), `sel`: izlenen roket (−1: yok), `sim_dt`: bu karede geçen simülasyon süresi
## (duraklatınca 0), `delta`: gerçek süre.
func update_view(prev: PackedFloat32Array, cur: PackedFloat32Array, states: PackedFloat32Array, alpha: float,
		sel: int, sim_dt: float, delta: float) -> void:
	_t += delta
	var n := cur.size() / FRAME
	var has_states := states.size() == n * 6
	var had_sel := _has_sel
	_has_sel = sel >= 0 and sel < n
	if _has_sel and sel != _sel_index and had_sel:
		var k0 := sel * FRAME
		if Vector3(cur[k0], cur[k0 + 1], cur[k0 + 2]).distance_to(_sel_tf.origin) > 25.0:
			_cam_ready = false
	_sel_index = sel
	var pcode := 1.0 if planet == "mars" else 0.0
	if _has_sel:
		var nt := _lerp_tf(prev, cur, sel * FRAME, alpha)
		if _sel_tf.origin.distance_to(nt.origin) > 30.0:
			_cam_ready = false
		_sel_tf = nt
	_hide_setup(_sel_tf.origin if _has_sel and not hero_hidden else Vector3.INF, cam.global_position)
	# Kalabalık ve alevleri
	var mm := crowd_mm.multimesh
	var fm := flame_mm.multimesh
	var cap := n + LAND_MAX
	if mm.instance_count < cap:
		mm.instance_count = cap
	if fm.instance_count < n:
		fm.instance_count = n
	var vis := 0
	var fvis := 0
	var fl := _flame_local()
	for i in n:
		if i == sel:
			continue
		var k := i * FRAME
		if cur[k + 13] < 0.5:
			continue
		if has_states and absf(states[i * 6 + 4] - pcode) > 0.5:
			continue
		var tf := _lerp_tf(prev, cur, k, alpha)
		if _hidden(tf.origin):
			continue
		mm.set_instance_transform(vis, tf)
		mm.set_instance_color(vis, CROWD_TINTS[i % CROWD_TINTS.size()])
		vis += 1
		var thr := _lerp_val(prev, cur, k + 9, alpha)
		if thr > 0.03:
			var fln := _flame_length(thr)
			var fw := flame_width * (0.85 + 0.15 * thr)
			fm.set_instance_transform(fvis, tf * Transform3D(Basis.from_scale(Vector3(fw, fln, fw)), fl))
			fm.set_instance_custom_data(fvis, Color(thr, float(i % 13) / 13.0, 0, 0))
			fvis += 1
	# İnen roketler: bir an yerinde durur, sonra ayakları yerde küçülerek kaybolur
	for e in landed:
		var tf: Transform3D = e["tf"]
		if _hidden(tf.origin):
			continue
		var sink := clampf((float(e["life"]) - (LAND_LIFE - 0.5)) / 0.5, 0.0, 1.0)
		var sc := 1.0 - 0.97 * sink
		var t2 := Transform3D(tf.basis.scaled(Vector3.ONE * sc), Vector3(tf.origin.x, tf.origin.y * sc, tf.origin.z))
		mm.set_instance_transform(vis, t2)
		mm.set_instance_color(vis, LANDED_TINT)
		vis += 1
	mm.visible_instance_count = vis
	fm.visible_instance_count = fvis
	# İzlenen roket
	var show_hero := _has_sel and not hero_hidden and cur[sel * FRAME + 13] > -0.5
	hero.visible = show_hero
	if show_hero:
		_animate_hero(prev, cur, sel * FRAME, alpha, sim_dt, delta)
		var alt := _sel_tf.origin.y - 2.1
		hero_marker.visible = cam_mode == 4
		hero_marker.position = Vector3(_sel_tf.origin.x, 0.05, _sel_tf.origin.z)
		hero_label.visible = _show_label and cam_mode == 4
		hero_label.position = _sel_tf.origin + Vector3(0, 5.2, 0)
		hero_label.text = "%s m" % UI.num(maxf(alt, 0.0), 0)
	else:
		hero_marker.visible = false
		hero_label.visible = false
		flame_light.light_energy = 0.0
		dust.emitting = false
	_update_fx(sim_dt, delta)
	_update_camera(delta)


## Alevin dönüşümü (kalabalıkta: motor ortada, gövdeye göre)
func _flame_local() -> Vector3:
	return pivot_local + exit_local


## Alevin boyu (m): roket_bilgi.json'un önerisi L ≈ 0,25 + 1,6 × itki; ekranda okunsun diye biraz uzun
func _flame_length(thr: float) -> float:
	return 0.3 + 2.7 * clampf(thr, 0.0, 1.0)


## İzlenen roketin motoru (yalpa, alev, ışık), RCS fışkırmaları, LED ve yer tozu
func _animate_hero(prev: PackedFloat32Array, cur: PackedFloat32Array, k: int, alpha: float, sim_dt: float, delta: float) -> void:
	hero.transform = _sel_tf
	var thr := _lerp_val(prev, cur, k + 9, alpha)
	var gx := _lerp_val(prev, cur, k + 10, alpha)
	var gy := _lerp_val(prev, cur, k + 11, alpha)
	var alive := cur[k + 13] > 0.5
	hero_pivot.basis = bell_basis(gx, gy)
	var on := thr > 0.02 and alive
	hero_flame.visible = on
	if on:
		var fl := 0.92 + 0.08 * sin(_t * 41.0) * sin(_t * 23.0 + 1.3)
		var w := flame_width * (0.85 + 0.15 * thr)
		hero_flame.scale = Vector3(w, _flame_length(thr) * fl, w)
		hero_flame_mat.set_shader_parameter("power", clampf(thr * 1.15, 0.0, 1.0))
	flame_light.light_energy = (3.5 * thr * (0.85 + 0.15 * sin(_t * 37.0))) if on else 0.0
	# RCS: çekirdekteki tork gövdenin fizik ekseninde (x, y, z); modelin ekseninde (x, z, −y)
	var tq := Vector3(hero_rcs.x, hero_rcs.z, -hero_rcs.y)
	for j in rcs_jets:
		var mi: MeshInstance3D = j["node"]
		var act := 0.0
		if alive and tq.length() > 0.12:
			act = clampf((j["axis"] as Vector3).dot(tq), 0.0, 1.0)
		if act > 0.15:
			mi.visible = true
			var s := 0.6 + 0.9 * act * (0.85 + 0.15 * sin(_t * 61.0 + float(mi.get_instance_id() % 17)))
			mi.basis = (j["basis"] as Basis) * Basis.from_scale(Vector3(1.0 + act, s, 1.0 + act))
		else:
			mi.visible = false
	var led := Color(0.92, 0.95, 1.0)
	if cur[k + 12] >= 3.0:
		led = Color(0.3, 1.0, 0.5)
	elif not alive:
		led = Color(1.0, 0.15, 0.1)
	hero_led.emission = led
	hero_led.albedo_color = led * 0.3
	# Yer tozu: itkinin yere değdiği yerden (egzoz yönü boyunca), yere yakınken
	var exit_w := _sel_tf * (pivot_local + hero_pivot.basis * exit_local)
	var ex_dir := (_sel_tf.basis * (hero_pivot.basis * Vector3.DOWN)).normalized()
	var alt := exit_w.y
	var inten := 0.0
	if on and alt < DUST_ALT + 1.5 and ex_dir.y < -0.3:
		inten = thr * clampf(1.0 - alt / (DUST_ALT + 1.5), 0.0, 1.0)
	if inten > 0.04 and sim_dt > 0.0:
		var hit := exit_w + ex_dir * (alt / -ex_dir.y)
		dust.global_position = Vector3(hit.x, 0.4, hit.z)
		dust.amount_ratio = clampf(inten * 1.4, 0.15, 1.0)
		dust.emitting = true
	else:
		dust.emitting = false


var _h_sel := Vector3.INF
var _h_eye := Vector3.ZERO
var _h_clear2 := 25.0
var _h_near2 := 36.0
var _h_sight := Vector3.ZERO
var _h_sight2 := 0.0
var _h_col2 := 0.0


## Bu karenin gizleme kuralı: izlenen roketin çevresi (7 m; genel kamerada 3,5 m), roketi izleyen
## kameralarda üstündeki ve altındaki 6 m'lik dikey sütun (roketler iniş alanının üstünde sıraya girer;
## iniş kamerası aşağı bakar), kameranın dibi (10 m) ve kamerayla izlenen roket arasındaki görüş hattı
## (4 m) boş kalır: kopyalar izleneni örtmesin
func _hide_setup(sel_pos: Vector3, eye: Vector3) -> void:
	_h_sel = sel_pos
	_h_eye = eye
	var clear_r := 3.5 if cam_mode == 4 else 7.0
	_h_clear2 = clear_r * clear_r
	_h_near2 = 100.0 if cam_mode != 4 else 9.0
	_h_sight = sel_pos - eye if sel_pos != Vector3.INF and cam_mode != 4 else Vector3.ZERO
	_h_sight2 = _h_sight.length_squared()
	_h_col2 = 36.0 if cam_mode != 4 else 0.0


func _hidden(p: Vector3) -> bool:
	if _h_sel != Vector3.INF and p.distance_squared_to(_h_sel) < _h_clear2:
		return true
	if _h_sel != Vector3.INF and _h_col2 > 0.0 and Vector2(p.x - _h_sel.x, p.z - _h_sel.z).length_squared() < _h_col2:
		return true
	if p.distance_squared_to(_h_eye) < _h_near2:
		return true
	if _h_sight2 > 0.01:
		var tt := (p - _h_eye).dot(_h_sight) / _h_sight2
		if tt > 0.0 and tt < 1.0 and (_h_eye + _h_sight * tt).distance_squared_to(p) < 16.0:
			return true
	return false


# ------------------------------------------------------------------ kamera

## Kameranın izleyeceği yer (izlenen roket gizliyse, ör. kazadan sonra): Vector3.INF ise roket
func set_focus(p: Vector3) -> void:
	_focus_override = p


func _update_camera(delta: float) -> void:
	var focus := _sel_tf.origin if _has_sel else Vector3(0, 30, 0)
	if _focus_override != Vector3.INF:
		focus = _focus_override
	var tracking := (_has_sel or _focus_override != Vector3.INF) and cam_mode != 4
	# Takip yönü: iniş alanından rokete doğru (yatay); alanın üstündeyken eski yön korunur
	var away := Vector3(focus.x, 0, focus.z)
	if away.length() > 6.0:
		var kd := 1.0 - exp(-delta * 0.7)
		_dir = _dir.lerp(away.normalized(), kd).normalized() if _dir.dot(away.normalized()) > -0.95 else away.normalized()
	if drift:
		_orbit += delta * 0.16
	var right := Vector3(-_dir.z, 0, _dir.x)
	if cam_mode == 3 and _has_sel and not hero_hidden:
		# İniş kamerası: gövdeye bağlı, yumuşatmasız
		cam.fov = eye_fov
		cam.near = eye_near
		cam.global_transform = _sel_tf * eye_tf
		_cam_ready = false
		return
	cam.near = 0.1
	var want_pos: Vector3
	var want_look: Vector3
	var fov := 50.0
	if not tracking:
		# Genel: +X yanından −X'e, iniş alanıyla sürünün ortasına bakar (üs kümesi ve Ay'da Dünya
		# arkada)
		var look := Vector3(0, 52, 0)
		var off := Vector3(cos(deg_to_rad(12.0)), 0, sin(deg_to_rad(12.0))) * 108.0 + Vector3(0, 6, 0)
		if drift:
			off = off.rotated(Vector3.UP, sin(_orbit) * 0.4)
		want_pos = look + off
		want_look = look + Vector3(0, -6, 0)
		fov = 58.0
	elif cam_mode == 1:
		# İniş alanı: yerde, alanın yanında (güneş tarafında, ışık direklerinin arasında); roketi izler,
		# uzaklaştıkça yakınlaşır
		var stand := pad_cam
		if stand == Vector3.INF:
			var sa := atan2(_sun_flat.z, _sun_flat.x)
			sa = roundf(sa / (PI * 0.5)) * PI * 0.5 + deg_to_rad(8.0)
			stand = Vector3(cos(sa), 0, sin(sa)) * (pad_radius + 13.0) + Vector3(0, 1.7, 0)
		want_pos = stand
		want_look = focus + Vector3(0, -0.6, 0)
		var dist := stand.distance_to(focus)
		fov = clampf(rad_to_deg(2.0 * atan(7.0 / maxf(dist, 1.0))), 8.0, 60.0)
	elif cam_mode == 2:
		# Yandan: roketin yanında, biraz aşağıdan
		var yb := right
		if drift:
			yb = yb.rotated(Vector3.UP, sin(_orbit) * 0.5)
		want_pos = focus + yb * 24.0 + Vector3(0, -1.2, 0)
		want_look = focus + Vector3(0, -1.0, 0)
		fov = 44.0
	else:
		# Takip: arkada ve yukarıda; iniş alanı ileride
		var yb := _dir
		if drift:
			yb = yb.rotated(Vector3.UP, sin(_orbit) * 0.9)
		want_pos = focus + yb * 21.0 + Vector3(0, 7.5, 0)
		want_look = focus - yb * 7.0 + Vector3(0, -3.0, 0)
		fov = 50.0
	if not _cam_ready:
		_cam_pos = want_pos
		_cam_look = want_look
		_cam_off = want_pos - focus
		_look_off = want_look - focus
		_cam_fov = fov
		_cam_ready = true
	var kk := 1.0 - exp(-delta * 4.0)
	if tracking and cam_mode != 1:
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
	_cam_pos.y = maxf(_cam_pos.y, 1.2)
	_cam_fov = lerpf(_cam_fov, fov, 1.0 - exp(-delta * 3.0))
	cam.fov = _cam_fov
	cam.position = _cam_pos
	if _cam_pos.distance_to(_cam_look) > 0.01:
		var upv := Vector3.UP if absf((_cam_look - _cam_pos).normalized().y) < 0.98 else Vector3.FORWARD
		cam.look_at(_cam_look, upv)
	var z := tan(deg_to_rad(cam.fov) * 0.5) / tan(deg_to_rad(25.0))
	hero_label.pixel_size = 0.0006 * clampf(z, 0.15, 1.5)
	_face_earth_ring()


## Dünya'nın atmosfer halkası kameraya bakar (halkanın düzlemi bakış yönüne dik)
func _face_earth_ring() -> void:
	if _earth_ring == null or not is_instance_valid(_earth_ring) or not _earth_ring.is_visible_in_tree():
		return
	var to_cam := cam.global_position - _earth_ring.global_position
	if to_cam.length() < 1.0:
		return
	var sc := _earth_ring.global_transform.basis.get_scale()
	var b := Basis.looking_at(-to_cam.normalized(), Vector3.UP)
	_earth_ring.global_transform = Transform3D(b.scaled(sc), _earth_ring.global_position)


func cycle_camera() -> int:
	cam_mode = (cam_mode + 1) % CAM_NAMES.size()
	_cam_ready = false
	return cam_mode


func set_camera(i: int) -> void:
	cam_mode = clampi(i, 0, CAM_NAMES.size() - 1)
	_cam_ready = false


func camera_name() -> String:
	return CAM_NAMES[cam_mode]
