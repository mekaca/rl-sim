extends RefCounted
## Pistin çevresi ("sahne"): arazi (yakın düzlük ve ormanlık uzak tepeler), bitki örtüsü (dört tür
## ağaç, çalılar, rüzgârda salınan yol kenarı çimeni), yarış pistinin çevresi (çakıl şerit, çelik
## bariyer, tribün, başlangıç kapısı), şehir (gerçek cepheli binalar, arka sokaklar, uzak siluet,
## kaldırım öğeleri, tabelalar), yoldaki izler (çatlak, yama, yağ lekesi, rögar, yağmurda su
## birikintisi) ve gece lambaları.
##
## Modeller Poly Haven'ın CC0 varlıklarından üretilir (tools/blender/bitki.py, sehir.py); bir model
## yoksa projenin kendi basit modellerine (agac.glb, prosedürel binalar) düşülür. Çok sayıdaki nesne
## 40 m'lik hücrelere bölünür; her hücre ayrıntı düzeyini kameraya uzaklığına göre değiştirir (yakında
## tam model, ortada sade model, uzakta düz kart) ve geçişler titreşimsiz solarak olur.
## Yoğunluklar ve uzaklıklar grafik kalitesine bağlıdır (ayarlar.gd).

const Ayarlar := preload("res://academy/ayarlar.gd")
const ZEMIN := preload("res://academy/zemin.gdshader")
const BITKI := preload("res://academy/bitki.gdshader")
const BOYA := preload("res://academy/boya.gdshader")
const PENCERE := preload("res://academy/pencere.gdshader")
const M := "res://assets/modeller/"
const DOKU := "res://assets/dokular/"
const CELL := 10.0
## Yol katmanı: yoldaki izler (decal) yalnızca bu katmandaki yüzeylere düşer (arabalara değil)
const ROAD_LAYER := 2

## Türlerin model boyundan gerçek boylarına ölçeği (Poly Haven modelleri farklı boylarda: ince ağaç
## 4,6 m, geniş ağaç 19,5 m, zeytin 3,4 m, çam 19 m, küçük çalı 0,2 m)
const SPECIES_SCALE := {"agac_ince": 1.75, "agac_genis": 0.55, "agac_zeytin": 1.45, "agac_cam": 0.8, "cali_1": 1.0, "cali_2": 4.5, "cali_3": 1.0}

## Tarla: köşe rengi parselin rengi (alfa: ekin sıralarının belirginliği), UV ekin sıralarının yönü.
## Sıralar 2,5 m aralıklı; uzaktan bakınca (piksel başına birden çok sıra) titreşmesin diye söner.
const TARLA_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wpos;
varying vec4 col;
varying vec2 rdir;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	col = COLOR;
	rdir = UV;
}

void fragment() {
	float n_big = texture(noise_tex, wpos.xz * 0.0021).r;
	float n_mid = texture(noise_tex, wpos.xz * 0.013 + vec2(0.3, 0.6)).r;
	vec3 det = texture(detail_tex, wpos.xz * 0.16).rgb;
	float lum = dot(det, vec3(0.3333));
	vec2 rd = normalize(rdir + vec2(1e-4));
	float ph = dot(wpos.xz, vec2(rd.x, -rd.y)) / 2.5;
	float w = fwidth(ph);
	float rows = 0.5 + 0.5 * cos(ph * 6.2832);
	rows = mix(rows, 0.5, clamp(w * 1.6, 0.0, 1.0));
	vec3 base = col.rgb * (0.86 + 0.28 * n_mid) * (0.92 + 0.16 * n_big);
	base *= mix(1.0, 0.8 + 0.32 * rows, col.a);
	base *= 0.62 + 0.5 * lum;
	float g = dot(base, vec3(0.333));
	base = mix(vec3(g), base, 1.25);
	ALBEDO = base;
	ROUGHNESS = 0.93;
	SPECULAR = 0.25;
}
"""

static var _noise: ImageTexture
static var _decals := {}
static var _foliage := {}
static var _tex_dirs: Array = []

var v
var root: Node3D
var rng := RandomNumberGenerator.new()
var center: PackedVector2Array
var left: PackedVector2Array
var right: PackedVector2Array
var cum: PackedFloat32Array
var total := 0.0
var road_half := 5.0
var city := false
var night := false
var rain := false
var school := false
var sidewalk := 0.0
var crossings: Array = []
var lo := Vector2.ZERO
var hi := Vector2.ZERO
var _grid := {}
var lamp_lights: Array = []
## Ölçüm ve sınama için sayımlar
var stats := {}
## Havaalanında uçuş hattının parçaları (build_airfield)
var _segs: Array = []
var _bitki := {}
var _sehir := {}


static func p3(q: Vector2, h: float = 0.0) -> Vector3:
	return Vector3(q.x, h, -q.y)


static func dir3(d: Vector2) -> Vector3:
	return Vector3(d.x, 0.0, -d.y)


# ------------------------------------------------------------------ ortak yardımcılar

## Dikişsiz gürültü dokusu (arazi karışımı, boya aşınması, izler)
static func noise_texture() -> ImageTexture:
	if _noise != null:
		return _noise
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.012
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 4
	n.seed = 7
	var img := n.get_seamless_image(512, 512)
	img.convert(Image.FORMAT_RGBA8)
	img.generate_mipmaps()
	_noise = ImageTexture.create_from_image(img)
	return _noise


## Doku klasörlerinden adında verilen sözcüklerden biri geçen ilki (yoksa "")
static func find_texture(words: Array, exclude: Array = []) -> String:
	if _tex_dirs.is_empty():
		var da := DirAccess.open(DOKU)
		if da != null:
			for d in da.get_directories():
				_tex_dirs.append(d)
			_tex_dirs.sort()
	for w in words:
		for d: String in _tex_dirs:
			if d.contains(w) and not d in exclude and FileAccess.file_exists(DOKU + d + "/" + d + "_diff_2k.jpg"):
				return d
	return ""


func _tex_maps(name: String, res: String = "2k") -> Array:
	var dir := DOKU + "%s/%s_" % [name, name]
	return [v._tex(dir + "diff_%s.jpg" % res), v._tex(dir + "nor_gl_%s.jpg" % res), v._tex(dir + "arm_%s.jpg" % res)]


static func _json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}


## Bitki modelinin malzemelerini rüzgârlı bitki gölgelendiricisine çevirir (yaprak, çimen, uzak kart)
func foliage(path: String, sway: float, height: float) -> Mesh:
	var key := "%s|%.3f|%.2f" % [path, sway, height]
	if _foliage.has(key):
		return _foliage[key]
	var mesh: Mesh = v._glb_mesh(path)
	if mesh == null:
		_foliage[key] = null
		return null
	var swaps := {}
	for k in mesh.get_surface_count():
		var m := mesh.surface_get_material(k) as BaseMaterial3D
		if m == null:
			continue
		var name := String(m.resource_name)
		var leafy := name.begins_with("yaprak") or name.begins_with("cimen") or name.begins_with("uzak") \
			or m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		if not leafy or swaps.has(name):
			continue
		var sm := ShaderMaterial.new()
		sm.shader = BITKI
		sm.resource_name = name
		sm.set_shader_parameter("albedo_tex", m.albedo_texture)
		# Çimen kartları güneşte çayırdan koyu kalmasın diye biraz açılır
		sm.set_shader_parameter("albedo_color", m.albedo_color * (Color(1.35, 1.35, 1.2) if name.begins_with("cimen") else Color.WHITE))
		if m.normal_enabled and m.normal_texture != null:
			sm.set_shader_parameter("normal_tex", m.normal_texture)
			sm.set_shader_parameter("has_normal", true)
		sm.set_shader_parameter("alpha_cut", clampf(m.alpha_scissor_threshold, 0.3, 0.6))
		var is_far := name.begins_with("uzak")
		sm.set_shader_parameter("sway", 0.0 if is_far else sway)
		sm.set_shader_parameter("sway_height", maxf(height, 0.3))
		sm.set_shader_parameter("flutter", 0.25 if name.begins_with("cimen") else 0.15)
		sm.set_shader_parameter("use_color", name.begins_with("yaprak"))
		sm.set_shader_parameter("near_fade", 6.0 if name.begins_with("yaprak") else 0.0)
		sm.set_shader_parameter("roughness", 0.8)
		swaps[name] = sm
	var out: Mesh = v._variant(mesh, swaps) if not swaps.is_empty() else mesh
	_foliage[key] = out
	return out


## Aynı modelden çok sayıda nesne: konumlar hücrelere bölünür, her hücre her ayrıntı düzeyi için ayrı
## çizilir ve kameraya uzaklığına göre görünür. `lods`: [[ağ, başlangıç m, bitiş m, gölge], …]
func scatter(transforms: Array, lods: Array, cell: float = 40.0) -> void:
	if transforms.is_empty():
		return
	var bins := {}
	for tf: Transform3D in transforms:
		var k := Vector2i(floori(tf.origin.x / cell), floori(tf.origin.z / cell))
		if not bins.has(k):
			bins[k] = []
		bins[k].append(tf)
	for k in bins:
		var arr: Array = bins[k]
		for lod in lods:
			var mesh: Mesh = lod[0]
			if mesh == null:
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = arr.size()
			for i in arr.size():
				mm.set_instance_transform(i, arr[i])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			var b: float = lod[1]
			var e: float = lod[2]
			mi.visibility_range_begin = b
			mi.visibility_range_end = e
			mi.visibility_range_begin_margin = 8.0 if b > 0.0 else 0.0
			mi.visibility_range_end_margin = 8.0 if e > 0.0 else 0.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lod[3] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
	stats["nesne"] = int(stats.get("nesne", 0)) + transforms.size()


func _grid_build() -> void:
	_grid.clear()
	for q in center:
		var k := Vector2i(floori(q.x / CELL), floori(q.y / CELL))
		if not _grid.has(k):
			_grid[k] = PackedVector2Array()
		_grid[k].append(q)


## Pistin orta çizgisine uzaklık (hızlı: ızgara aramasıyla)
func track_dist(q: Vector2) -> float:
	var c := Vector2i(floori(q.x / CELL), floori(q.y / CELL))
	var best := INF
	for r in 60:
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var k := Vector2i(c.x + dx, c.y + dy)
				if _grid.has(k):
					for p: Vector2 in _grid[k]:
						best = minf(best, q.distance_squared_to(p))
		if best < INF and sqrt(best) <= (r - 1) * CELL:
			break
	return sqrt(best)


func _at(s: float) -> Array:
	return v._at(center, cum, s)


# ------------------------------------------------------------------ kurulum

func build(view, c: PackedVector2Array, l: PackedVector2Array, r: PackedVector2Array, is_city: bool,
		walk: float, cws: Array, atmos: Dictionary, def: Dictionary) -> void:
	v = view
	root = view.track_root
	center = c
	left = l
	right = r
	city = is_city
	sidewalk = walk
	crossings = cws
	night = bool(atmos.get("gece", false))
	rain = bool(atmos.get("yagmur", false))
	school = String(def.get("story", "")).to_lower().contains("okul") or String(def.get("track", "")).contains("okul")
	road_half = left[0].distance_to(right[0]) * 0.5
	cum = v._cumulative(center)
	total = cum[center.size()]
	lo = Vector2(INF, INF)
	hi = Vector2(-INF, -INF)
	for q in left + right:
		lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
		hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	rng.seed = hash(String(def.get("id", "")) + str(center.size()))
	_bitki = _json(M + "bitki_bilgi.json")
	_sehir = _json(M + "sehir_bilgi.json")
	_grid_build()
	var t0 := Time.get_ticks_msec()
	_terrain()
	if city:
		_city()
	else:
		_countryside()
	if Ayarlar.decals():
		_road_marks()
	if night:
		_night_lights()
	stats["kurulum_ms"] = Time.get_ticks_msec() - t0


## Pistsiz saha (Uçuş Akademisi): geniş çayır, çevrede ağaç kümeleri, çalılar ve çimen, uzakta ormanlık
## tepeler. `pts`: uçuş hattının noktaları (çekirdek ekseninde x, y; kapılar, başlangıç, aradaki yol);
## bunlara `clear_m`'den yakın yere ağaç konmaz. `view`: `track_root` düğümü ve WorldView'daki
## varlık yardımcıları (_glb_mesh, _tex, _pbr, _mat, _variant) olan nesne. `woods`: saha bir çam ormanının
## içinde (kümeler daha sık ve hepsi çam).
func build_field(view, pts: PackedVector2Array, clear_m: float, atmos: Dictionary, def: Dictionary, woods: bool = false) -> void:
	v = view
	root = view.track_root
	center = pts
	city = false
	night = bool(atmos.get("gece", false))
	rain = bool(atmos.get("yagmur", false))
	road_half = 0.0
	lo = Vector2(INF, INF)
	hi = Vector2(-INF, -INF)
	for q in pts:
		lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
		hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	lo -= Vector2(40, 40)
	hi += Vector2(40, 40)
	rng.seed = hash(String(def.get("id", "")) + str(pts.size()))
	_bitki = _json(M + "bitki_bilgi.json")
	_grid_build()
	var t0 := Time.get_ticks_msec()
	_terrain()
	var dens := Ayarlar.tree_density()
	var trees := {}
	var placed := 0
	var tries := 0
	while placed < int((60 if woods else 26) * dens) and tries < 800:
		tries += 1
		var cc := Vector2(rng.randf_range(lo.x - 160, hi.x + 160), rng.randf_range(lo.y - 160, hi.y + 160))
		if track_dist(cc) < clear_m + (8.0 if woods else 18.0):
			continue
		placed += 1
		var kind: String = "agac_cam" if woods else ["agac_genis", "agac_cam", "agac_ince", "agac_zeytin"][rng.randi() % 4]
		for k in rng.randi_range(6, 16):
			var q := cc + Vector2.from_angle(rng.randf_range(0, TAU)) * rng.randf_range(0.0, 24.0)
			if track_dist(q) < clear_m + 4.0:
				continue
			if not trees.has(kind):
				trees[kind] = []
			trees[kind].append(_rand_tf(q, 0.0, 0.8, 1.3, kind))
	_place_trees(trees)
	var nt := 0
	for s in trees:
		nt += trees[s].size()
	stats["agac"] = nt
	# Çayır: çimen kümeleri ve çalılar (uçuş hattının hemen altı da çayır)
	var gd := Ayarlar.grass_density()
	var grass: Array = []
	var dry: Array = []
	if gd > 0.0:
		for k in int(9000 * gd):
			var q := Vector2(rng.randf_range(lo.x - 30, hi.x + 30), rng.randf_range(lo.y - 30, hi.y + 30))
			(dry if rng.randf() < 0.35 else grass).append(_rand_tf(q, 0.0, 0.8, 1.5))
		var ge: float = [0.0, 40.0, 60.0, 80.0][Ayarlar.level()]
		var g := foliage(M + "cimen_kart.glb", 0.06, 0.45)
		var gk := foliage(M + "cimen_kart_kuru.glb", 0.06, 0.45)
		if g != null:
			scatter(grass, [[g, 0.0, ge, false]], 24.0)
		if gk != null:
			scatter(dry, [[gk, 0.0, ge, false]], 24.0)
	stats["cimen"] = grass.size() + dry.size()
	var shrubs := {}
	for k in int(120 * dens):
		var q := Vector2(rng.randf_range(lo.x - 60, hi.x + 60), rng.randf_range(lo.y - 60, hi.y + 60))
		if track_dist(q) < clear_m + 2.0:
			continue
		var name: String = ["cali_1", "cali_2", "cali_3"][rng.randi() % 3]
		if not shrubs.has(name):
			shrubs[name] = []
		shrubs[name].append(_rand_tf(q, 0.0, 0.8, 1.4, name))
	for name in shrubs:
		var l := _shrub_lods(name)
		if not l.is_empty():
			scatter(shrubs[name], l)
	stats["kurulum_ms"] = Time.get_ticks_msec() - t0


## Havaalanının çevresi (Uçak Akademisi): geniş düz arazi ve uzakta ormanlık tepeler, tarlalar (ekin
## sıralı, renkleri karışık; kenarlarında yer yer ağaç sıraları), ağaç kümeleri, çalılar, pistin
## yanlarında çimen. `segs`: uçuş hattının parçaları ([a, b], çekirdek ekseninde x, y: pist, yaklaşma
## ve kalkış yolu, rota noktalarına giden yol); bunlara `clear_m`'den yakın yere ağaç konmaz.
## `allow(q, tür)`: görünümün kuralı ("agac", "cali", "cimen", "tarla"; pist şeridi, apron ve yaklaşma
## yolu yasak); `near`: çimenin serpildiği bölge (çekirdek ekseninde). Saha kilometrelerce geniş ve
## kamera çoğunlukla havada: ağaçların yakın modeli (25 bin üçgen) kullanılmaz, hücreler büyük
## (az çizim çağrısı). Dönen sözlük: {mid, r0} (düz arazinin merkezi ve yarıçapı).
func build_airfield(view, segs: Array, clear_m: float, allow: Callable, near: Rect2, atmos: Dictionary, def: Dictionary) -> Dictionary:
	v = view
	root = view.track_root
	city = false
	night = bool(atmos.get("gece", false))
	rain = bool(atmos.get("yagmur", false))
	road_half = 0.0
	_segs = segs
	lo = Vector2(INF, INF)
	hi = Vector2(-INF, -INF)
	for sg in segs:
		for q: Vector2 in sg:
			lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
			hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	rng.seed = hash(String(def.get("id", "")) + str(segs.size()) + "hava")
	_bitki = _json(M + "bitki_bilgi.json")
	var t0 := Time.get_ticks_msec()
	# Arazi: uçuş hattının çevresi düz, uzakta tepeler (uçaklar kilometrelerce uzağı görür)
	var mid := (lo + hi) * 0.5
	var ext := hi - lo
	var r0 := maxf(ext.x, ext.y) * 0.5 + 1100.0
	var mat := _terrain_material(false)
	var flat_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(r0 * 2.0, r0 * 2.0)
	pm.subdivide_width = 16
	pm.subdivide_depth = 16
	flat_mi.mesh = pm
	flat_mi.position = p3(mid, -0.03)
	flat_mi.material_override = mat
	root.add_child(flat_mi)
	_hills(p3(mid), r0 * 0.95, r0 + 5600.0, 60.0, mat, 4200, 1400.0)
	var dens := Ayarlar.tree_density()
	# Tarlalar (düz arazinin içinde)
	var trees := {}
	_fields(mid, r0 * 0.88, allow, clear_m, trees)
	# Ağaç kümeleri: uçuş hattından ve havaalanından uzakta
	var placed := 0
	var tries := 0
	var reach := r0 * 0.85
	while placed < int(70 * dens) and tries < 3000:
		tries += 1
		var cc := mid + Vector2.from_angle(rng.randf_range(0, TAU)) * reach * sqrt(rng.randf())
		if _seg_dist(cc) < clear_m + 30.0 or not allow.call(cc, "agac"):
			continue
		placed += 1
		var kind: String = ["agac_genis", "agac_cam", "agac_ince", "agac_zeytin", "agac_genis"][rng.randi() % 5]
		var rad := rng.randf_range(12.0, 40.0)
		for k in rng.randi_range(6, 18):
			var q := cc + Vector2.from_angle(rng.randf_range(0, TAU)) * rad * sqrt(rng.randf())
			if _seg_dist(q) < clear_m or not allow.call(q, "agac"):
				continue
			var sp: String = kind if rng.randf() < 0.8 else ["agac_ince", "agac_genis"][rng.randi() % 2]
			if not trees.has(sp):
				trees[sp] = []
			trees[sp].append(_rand_tf(q, 0.0, 0.8, 1.3, sp))
	var lod_end: float = [180.0, 240.0, 300.0, 360.0][Ayarlar.level()]
	var nt := 0
	for sp in trees:
		nt += trees[sp].size()
		var info := _tree_info(sp)
		var h := float(info.get("height_m", 8.0))
		var l1 := foliage(M + sp + "_lod1.glb", 0.07, h)
		var lf := foliage(M + sp + "_uzak.glb", 0.0, h)
		if l1 == null:
			var old: Mesh = v._glb_mesh(M + "agac.glb")
			scatter(trees[sp], [[old, 0.0, 3000.0, true]], 300.0)
			continue
		scatter(trees[sp], [[l1, 0.0, lod_end, true]], 160.0)
		if lf != null:
			scatter(trees[sp], [[lf, lod_end, 4500.0, false]], 700.0)
	stats["agac"] = nt
	# Pistin yanlarında çimen kümeleri (kamera yalnızca kalkışta ve inişte yere yakın)
	var gd := Ayarlar.grass_density()
	var grass: Array = []
	var dry: Array = []
	if gd > 0.0:
		var want := int(near.get_area() / 14.0 * gd)
		var tries_g := 0
		while grass.size() + dry.size() < mini(want, 16000) and tries_g < want * 3:
			tries_g += 1
			var q := Vector2(rng.randf_range(near.position.x, near.end.x), rng.randf_range(near.position.y, near.end.y))
			if not allow.call(q, "cimen"):
				continue
			(dry if rng.randf() < 0.4 else grass).append(_rand_tf(q, 0.0, 0.8, 1.6))
		var ge: float = [0.0, 50.0, 70.0, 90.0][Ayarlar.level()]
		var g := foliage(M + "cimen_kart.glb", 0.06, 0.45)
		var gk := foliage(M + "cimen_kart_kuru.glb", 0.06, 0.45)
		if g != null:
			scatter(grass, [[g, 0.0, ge, false]], 64.0)
		if gk != null:
			scatter(dry, [[gk, 0.0, ge, false]], 64.0)
	stats["cimen"] = grass.size() + dry.size()
	# Çalılar: tarla aralarında ve çimenli bölgenin dışında
	var shrubs := {}
	for k in int(260 * dens):
		var q := mid + Vector2.from_angle(rng.randf_range(0, TAU)) * reach * 0.6 * sqrt(rng.randf())
		if _seg_dist(q) < clear_m * 0.6 or not allow.call(q, "cali"):
			continue
		var name: String = ["cali_1", "cali_2", "cali_3"][rng.randi() % 3]
		if not shrubs.has(name):
			shrubs[name] = []
		shrubs[name].append(_rand_tf(q, 0.0, 0.9, 1.6, name))
	for name in shrubs:
		var l := _shrub_lods(name)
		if not l.is_empty():
			scatter(shrubs[name], l, 250.0)
	stats["kurulum_ms"] = Time.get_ticks_msec() - t0
	return {"mid": mid, "r0": r0}


## Uçuş hattına (build_airfield'in parçaları) uzaklık
func _seg_dist(q: Vector2) -> float:
	var best := INF
	for sg in _segs:
		var a: Vector2 = sg[0]
		var b: Vector2 = sg[1]
		var ab := b - a
		var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
		best = minf(best, q.distance_squared_to(a + ab * t))
	return sqrt(best)


## Tarlalar: hafifçe döndürülmüş bir ızgarada 150–340 m'lik parseller. Her parselin rengi (olgun
## buğday, anız, sürülmüş toprak, genç ekin, yeşil çayır) ve ekin sıralarının yönü ayrı; parseller
## arasında çimenli sınır, bazı sınırlarda ağaç sırası (ağaçlar `trees`e eklenir).
func _fields(mid: Vector2, radius: float, allow: Callable, clear_m: float, trees: Dictionary) -> void:
	var palette := [Color(0.80, 0.69, 0.40), Color(0.72, 0.62, 0.43), Color(0.40, 0.30, 0.21),
		Color(0.45, 0.56, 0.27), Color(0.33, 0.47, 0.22), Color(0.62, 0.60, 0.30), Color(0.52, 0.42, 0.28)]
	var ang := rng.randf_range(-0.2, 0.2)
	var ax := Vector2.from_angle(ang)
	var ay := Vector2(-ax.y, ax.x)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var count := 0
	var x := -radius
	while x < radius:
		var wx := rng.randf_range(150.0, 340.0)
		var y := -radius
		while y < radius:
			var wy := rng.randf_range(150.0, 340.0)
			var c := mid + ax * (x + wx * 0.5) + ay * (y + wy * 0.5)
			var ok := (c - mid).length() < radius - 120.0 and rng.randf() > 0.18
			# Dört köşe ve merkez serbest olmalı (havaalanı ve pist şeridi tarlasız)
			var corners := [c + ax * wx * 0.5 + ay * wy * 0.5, c - ax * wx * 0.5 + ay * wy * 0.5,
				c - ax * wx * 0.5 - ay * wy * 0.5, c + ax * wx * 0.5 - ay * wy * 0.5]
			if ok:
				ok = allow.call(c, "tarla")
				for q in corners:
					ok = ok and allow.call(q, "tarla")
			if ok:
				var col: Color = palette[rng.randi() % palette.size()]
				col = col.lerp(Color(col.r * 0.9, col.g * 1.05, col.b * 0.9), rng.randf())
				col.a = rng.randf_range(0.25, 0.8)
				var rd := ax if rng.randf() < 0.5 else ay
				var inset := 3.5
				var hx := wx * 0.5 - inset
				var hy := wy * 0.5 - inset
				var q0 := c + ax * hx + ay * hy
				var q1 := c - ax * hx + ay * hy
				var q2 := c - ax * hx - ay * hy
				var q3 := c + ax * hx - ay * hy
				for q in [q0, q2, q1, q0, q3, q2]:
					st.set_color(col)
					st.set_uv(rd)
					st.add_vertex(p3(q, 0.02))
				count += 1
				# Ağaç sırası: parselin bir kenarında
				if rng.randf() < 0.3:
					var edges := [[q0, q1], [q1, q2], [q2, q3], [q3, q0]]
					var e: Array = edges[rng.randi() % 4]
					var e0: Vector2 = e[0]
					var e1: Vector2 = e[1]
					var kind: String = ["agac_genis", "agac_ince", "agac_zeytin"][rng.randi() % 3]
					var n := int(e0.distance_to(e1) / rng.randf_range(11.0, 18.0))
					for k in n:
						var q: Vector2 = e0.lerp(e1, (k + rng.randf_range(0.2, 0.8)) / float(maxi(n, 1)))
						if _seg_dist(q) < clear_m or not allow.call(q, "agac"):
							continue
						if not trees.has(kind):
							trees[kind] = []
						trees[kind].append(_rand_tf(q, 0.0, 0.75, 1.2, kind))
			y += wy
		x += wx
	stats["tarla"] = count
	if count == 0:
		return
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = TARLA_SHADER
	sm.shader = sh
	sm.set_shader_parameter("noise_tex", noise_texture())
	var dirt := find_texture(["grass_ground", "aerial_grass", "ground", "soil"])
	if dirt != "":
		sm.set_shader_parameter("detail_tex", _tex_maps(dirt)[0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## Tek bir ağacın gösterimi (uçuş parkurundaki engel ağaçları için): türün yakın ve uzak modelleri,
## verilen dönüşümlerle. Model yoksa false.
func trees_at(view, kind: String, transforms: Array) -> bool:
	v = view
	root = view.track_root
	if _bitki.is_empty():
		_bitki = _json(M + "bitki_bilgi.json")
	var lods := _tree_lods(kind)
	if lods.is_empty():
		return false
	scatter(transforms, lods, 30.0)
	return true


# ------------------------------------------------------------------ arazi

func _terrain_material(urban: bool) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = ZEMIN
	var g := _tex_maps("leafy_grass", "1k")
	var dirt_name := find_texture(["aerial_grass", "forest_ground", "ground", "soil", "mud", "dirt"])
	if urban:
		dirt_name = find_texture(["gravel", "dirt", "concrete_floor"], [])
	var d := _tex_maps(dirt_name) if dirt_name != "" else _tex_maps("concrete_floor_02", "1k")
	sm.set_shader_parameter("grass_albedo", g[0])
	sm.set_shader_parameter("grass_normal", g[1])
	sm.set_shader_parameter("grass_arm", g[2])
	sm.set_shader_parameter("dirt_albedo", d[0])
	sm.set_shader_parameter("dirt_normal", d[1])
	sm.set_shader_parameter("dirt_arm", d[2])
	sm.set_shader_parameter("noise_tex", noise_texture())
	sm.set_shader_parameter("scale", 0.16)
	sm.set_shader_parameter("dirt_scale", 0.2)
	sm.set_shader_parameter("dirt_amount", 0.45 if urban else 0.18)
	sm.set_shader_parameter("dryness", 0.15 if night else 0.35)
	sm.set_shader_parameter("grass_tint", Color(0.82, 0.9, 0.74) if not urban else Color(0.75, 0.82, 0.7))
	sm.set_shader_parameter("wet", 0.8 if rain else 0.0)
	return sm


func _terrain() -> void:
	var mid := (lo + hi) * 0.5
	var ext := hi - lo
	var mat := _terrain_material(city)
	# Yakın zemin: pistin çevresinde düz
	var near := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	var r0 := maxf(ext.x, ext.y) * 0.5 + 260.0
	pm.size = Vector2(r0 * 2.0, r0 * 2.0)
	pm.subdivide_width = 8
	pm.subdivide_depth = 8
	near.mesh = pm
	near.position = p3(mid, -0.03)
	near.material_override = mat
	root.add_child(near)
	# Uzak tepeler: yakın zeminin kenarından başlayan halka; ormanlık lekeler
	var amp := 14.0 if city else 42.0
	_hills(p3(mid), r0 * 0.92, 2600.0, amp, mat)


## Uzak tepeler halkası. `far_count`: tepelerdeki uzak ağaç kartı sayısı (yoğunluk çarpanından önce),
## `far_cell`: kartların çizim hücresi (m; büyük sahada büyük hücre, az çizim çağrısı)
func _hills(c: Vector3, r0: float, r1: float, amp: float, mat: Material, far_count: int = 2600, far_cell: float = 260.0) -> void:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.0022
	noise.fractal_octaves = 5
	noise.seed = rng.randi()
	var seg := 192
	var rings := 30
	var radii := PackedFloat32Array()
	for j in rings + 1:
		radii.append(r0 * pow(r1 / r0, j / float(rings)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []
	for j in rings + 1:
		var row := []
		for i in seg + 1:
			var a := TAU * i / float(seg)
			var x := c.x + cos(a) * radii[j]
			var z := c.z + sin(a) * radii[j]
			var rise := smoothstep(r0, r0 + 700.0, radii[j])
			var hgt := rise * amp * (0.5 + noise.get_noise_2d(x, z) * 0.8) + rise * rise * amp * 0.3
			row.append(Vector3(x, maxf(hgt, -0.03) - 0.05, z))
		pts.append(row)
	for j in rings:
		for i in seg:
			var a: Vector3 = pts[j][i]
			var b: Vector3 = pts[j][i + 1]
			var d: Vector3 = pts[j + 1][i]
			var e: Vector3 = pts[j + 1][i + 1]
			st.add_vertex(a); st.add_vertex(d); st.add_vertex(b)
			st.add_vertex(b); st.add_vertex(d); st.add_vertex(e)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	root.add_child(mi)
	if city or not Ayarlar.far_trees():
		return
	# Tepelerde orman lekeleri: uzak ağaç kartları
	var far: Array = []
	var forest := FastNoiseLite.new()
	forest.frequency = 0.004
	forest.seed = rng.randi()
	var want := int(far_count * Ayarlar.tree_density())
	var tries := 0
	while far.size() < want and tries < want * 6:
		tries += 1
		var j := rng.randi_range(1, rings - 2)
		var i := rng.randi_range(0, seg - 1)
		var a: Vector3 = pts[j][i]
		var b: Vector3 = pts[j + 1][i + 1]
		var q := a.lerp(b, rng.randf())
		if forest.get_noise_2d(q.x, q.z) < 0.08:
			continue
		far.append(q)
	var species := ["agac_genis", "agac_cam", "agac_ince"]
	var per := {}
	for q: Vector3 in far:
		var s: String = species[rng.randi() % species.size()]
		if not per.has(s):
			per[s] = []
		var sc := rng.randf_range(0.9, 1.5) * float(SPECIES_SCALE.get(s, 1.0))
		per[s].append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3(sc, sc * rng.randf_range(0.9, 1.2), sc)), q))
	for s in per:
		var m := foliage(M + s + "_uzak.glb", 0.0, 8.0)
		if m == null:
			m = v._glb_mesh(M + "agac.glb")
		scatter(per[s], [[m, 0.0, 0.0, false]], far_cell)


# ------------------------------------------------------------------ bitki örtüsü

func _tree_info(name: String) -> Dictionary:
	return _bitki.get(name, {})


## Ağaç türünün ayrıntı düzeyleri (model yoksa eski ağaç)
func _tree_lods(name: String) -> Array:
	var info := _tree_info(name)
	var h := float(info.get("height_m", 8.0))
	var q := Ayarlar.level()
	var near_end: float = [30.0, 40.0, 50.0, 60.0][q]
	var mid_end: float = [80.0, 110.0, 150.0, 190.0][q]
	var l0 := foliage(M + name + "_lod0.glb", 0.07, h)
	var l1 := foliage(M + name + "_lod1.glb", 0.07, h)
	var lf := foliage(M + name + "_uzak.glb", 0.0, h)
	if l0 == null:
		var old: Mesh = v._glb_mesh(M + "agac.glb")
		return [[old, 0.0, 600.0, true]]
	var out := [[l0, 0.0, near_end, true]]
	if l1 != null:
		out.append([l1, near_end, mid_end, true])
	else:
		mid_end = near_end
	if lf != null:
		out.append([lf, mid_end, 900.0, q >= 3])
	return out


func _shrub_lods(name: String) -> Array:
	var info := _tree_info(name)
	var h := float(info.get("height_m", 1.2))
	var l0 := foliage(M + name + "_lod0.glb", 0.03, h)
	if l0 == null:
		return []
	var lf := foliage(M + name + "_uzak.glb", 0.0, h)
	var e: float = [25.0, 35.0, 45.0, 55.0][Ayarlar.level()]
	var out := [[l0, 0.0, e, Ayarlar.level() >= 2]]
	if lf != null:
		out.append([lf, e, 260.0, false])
	return out


func _place_trees(by_species: Dictionary) -> void:
	for s in by_species:
		scatter(by_species[s], _tree_lods(s))


func _rand_tf(q: Vector2, h: float, smin: float, smax: float, kind: String = "") -> Transform3D:
	var sc := rng.randf_range(smin, smax) * float(SPECIES_SCALE.get(kind, 1.0))
	return Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3(sc, sc * rng.randf_range(0.92, 1.12), sc)), p3(q, h))


func _countryside() -> void:
	var dens := Ayarlar.tree_density()
	# Ağaç kümeleri: pistten en az 14 m uzakta, türü bölgeye göre
	var region := FastNoiseLite.new()
	region.frequency = 0.006
	region.seed = rng.randi()
	var trees := {}
	var clusters := int(34 * dens)
	var placed := 0
	var tries := 0
	while placed < clusters and tries < 900:
		tries += 1
		var cc := Vector2(rng.randf_range(lo.x - 230, hi.x + 230), rng.randf_range(lo.y - 230, hi.y + 230))
		if track_dist(cc) < road_half + 24.0:
			continue
		placed += 1
		var rn := region.get_noise_2d(cc.x, cc.y)
		var kind := "agac_genis" if rn > 0.15 else ("agac_cam" if rn < -0.2 else ("agac_zeytin" if rng.randf() < 0.4 else "agac_ince"))
		var count := rng.randi_range(5, 18)
		var rad := rng.randf_range(10.0, 28.0)
		for k in count:
			var q := cc + Vector2.from_angle(rng.randf_range(0, TAU)) * rad * sqrt(rng.randf())
			if track_dist(q) < road_half + 14.0:
				continue
			var s: String = kind if rng.randf() < 0.8 else ["agac_ince", "agac_genis"][rng.randi() % 2]
			if not trees.has(s):
				trees[s] = []
			trees[s].append(_rand_tf(q, 0.0, 0.8, 1.25, s))
	# Tek tük ağaçlar
	for k in int(70 * dens):
		var q := Vector2(rng.randf_range(lo.x - 150, hi.x + 150), rng.randf_range(lo.y - 150, hi.y + 150))
		if track_dist(q) < road_half + 16.0:
			continue
		var s: String = ["agac_genis", "agac_zeytin", "agac_ince"][rng.randi() % 3]
		if not trees.has(s):
			trees[s] = []
		trees[s].append(_rand_tf(q, 0.0, 0.85, 1.2, s))
	_place_trees(trees)
	var nt := 0
	for s in trees:
		nt += trees[s].size()
	stats["agac"] = nt
	# Çalılar ve yol kenarı çimeni
	_shrubs_and_grass(road_half + 3.6, 16.0)
	# Pist çevresi
	_shoulders()
	_guardrails(road_half + 7.0)
	_grandstand()
	_start_gantry()


## Pist kenarındaki çakıl şerit (bordürün dışında, 2,6 m)
func _shoulders() -> void:
	var gname := find_texture(["gravel", "dirt", "rocky", "ground"])
	var mat: BaseMaterial3D = v._pbr(gname, "2k", 0.35, Color(0.92, 0.9, 0.86), Color("8a7f70")) if gname != "" else v._mat(Color("8a7f70"), 0.95)
	for side in [[left, right], [right, left]]:
		var edge: PackedVector2Array = side[0]
		var other: PackedVector2Array = side[1]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
		var n := edge.size()
		for i in n:
			var j := (i + 1) % n
			var oi := (edge[i] - other[i]).normalized()
			var oj := (edge[j] - other[j]).normalized()
			var a := edge[i] + oi * 0.45
			var b := edge[i] + oi * 3.0
			var c2 := edge[j] + oj * 0.45
			var d := edge[j] + oj * 3.0
			if track_dist(b) < road_half + 2.0 or track_dist(d) < road_half + 2.0:
				continue
			st.add_vertex(p3(a, 0.012)); st.add_vertex(p3(c2, 0.012)); st.add_vertex(p3(b, 0.012))
			st.add_vertex(p3(b, 0.012)); st.add_vertex(p3(c2, 0.012)); st.add_vertex(p3(d, 0.012))
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)


## Çelik "W" bariyer (pistin iki yanında, iç virajlarda pist kendine yaklaşıyorsa atlanır)
func _guardrails(offset: float) -> void:
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.72, 0.74, 0.76)
	steel.metallic = 0.85
	steel.roughness = 0.38
	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.5, 0.52, 0.55)
	post_mat.metallic = 0.7
	post_mat.roughness = 0.5
	var beam := SurfaceTool.new()
	beam.begin(Mesh.PRIMITIVE_TRIANGLES)
	var posts: Array = []
	var profile := [Vector2(0.0, 0.48), Vector2(0.06, 0.55), Vector2(0.0, 0.62), Vector2(0.06, 0.69), Vector2(0.0, 0.76)]
	for side: float in [-1.0, 1.0]:
		var prev_ok := false
		var prev_pts := []
		var s := 0.0
		var since_post := 0.0
		while s <= total + 0.01:
			var at := _at(s)
			var q: Vector2 = at[0]
			var t: Vector2 = at[1]
			var nrm := Vector2(-t.y, t.x) * side
			var base := q + nrm * offset
			var ok := track_dist(base) > offset - 0.6
			var pts := []
			for pr: Vector2 in profile:
				pts.append(p3(base + nrm * pr.x, pr.y))
			if ok and prev_ok:
				var out_n := dir3(nrm)
				for k in profile.size() - 1:
					var a: Vector3 = prev_pts[k]
					var b: Vector3 = prev_pts[k + 1]
					var c2: Vector3 = pts[k]
					var d: Vector3 = pts[k + 1]
					beam.set_normal(out_n)
					beam.add_vertex(a); beam.add_vertex(b); beam.add_vertex(c2)
					beam.add_vertex(c2); beam.add_vertex(b); beam.add_vertex(d)
			if ok:
				since_post += 2.0
				if since_post >= 4.0:
					since_post = 0.0
					var basis := Basis(Vector3.UP, atan2(t.y, t.x))
					posts.append(Transform3D(basis, p3(base - nrm * 0.12, 0.0)))
			prev_ok = ok
			prev_pts = pts
			s += 2.0
	var mi := MeshInstance3D.new()
	mi.mesh = beam.commit()
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = steel
	root.add_child(mi)
	var pm := BoxMesh.new()
	pm.size = Vector3(0.1, 0.8, 0.14)
	pm.material = post_mat
	var tfs: Array = []
	for tf: Transform3D in posts:
		tfs.append(tf.translated(Vector3(0, 0.4, 0)))
	scatter(tfs, [[pm, 0.0, 260.0, true]], 80.0)


## Başlangıç düzlüğünün dışında tribün (yer varsa)
func _grandstand() -> void:
	var at := _at(minf(30.0, total * 0.05))
	var q: Vector2 = at[0]
	var t: Vector2 = at[1]
	# Önce pistin dışı (pistin ortasından uzak yan), olmazsa içi
	var mid := (lo + hi) * 0.5
	var sides := [1.0, -1.0]
	var out_n := Vector2(-t.y, t.x)
	if (q + out_n * 10.0).distance_to(mid) < (q - out_n * 10.0).distance_to(mid):
		sides = [-1.0, 1.0]
	for side: float in sides:
		var nrm := Vector2(-t.y, t.x) * side
		var base := q + nrm * (road_half + 13.0)
		var length := 46.0
		var ok := true
		for k in 7:
			var f := (k / 6.0 - 0.5) * length
			for dd in [0.0, 10.0]:
				if track_dist(base + t * f + nrm * dd) < road_half + 10.0:
					ok = false
		if not ok:
			continue
		var node := Node3D.new()
		# +Z yola bakar; sıralar −Z yönünde geriye ve yukarı çıkar
		var z_axis := dir3(-nrm)
		var x_axis := Vector3.UP.cross(z_axis)
		node.transform = Transform3D(Basis(x_axis, Vector3.UP, z_axis), p3(base))
		root.add_child(node)
		var concrete := StandardMaterial3D.new()
		concrete.albedo_color = Color(0.62, 0.62, 0.6)
		concrete.roughness = 0.9
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows := 10
		for r in rows:
			var z0 := r * 0.9
			var y := 0.5 + r * 0.45
			v._add_box(st, Vector3(0, y * 0.5, -(z0 + 0.45)), Vector3(length, y, 0.9), Color.WHITE)
		var stand := MeshInstance3D.new()
		stand.mesh = st.commit()
		stand.material_override = concrete
		node.add_child(stand)
		# Koltuklar: sıra sıra renkli plastik
		var seat := BoxMesh.new()
		seat.size = Vector3(0.46, 0.38, 0.42)
		var seat_m := StandardMaterial3D.new()
		seat_m.vertex_color_use_as_albedo = true
		seat_m.roughness = 0.55
		seat.material = seat_m
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = seat
		var n_per := int(length / 0.55)
		mm.instance_count = rows * n_per
		var palette := [Color("1d4ed8"), Color("dc2626"), Color("f59e0b"), Color("e5e7eb")]
		var idx := 0
		for r in rows:
			for k in n_per:
				var x := -length * 0.5 + 0.3 + k * 0.55
				mm.set_instance_transform(idx, Transform3D(Basis(), Vector3(x, 0.5 + r * 0.45 + 0.19, -(r * 0.9 + 0.35))))
				var colr: Color = palette[(r / 3 + (1 if k > n_per / 2 else 0)) % palette.size()]
				mm.set_instance_color(idx, colr.darkened(rng.randf_range(0.0, 0.12)))
				idx += 1
		var smi := MultiMeshInstance3D.new()
		smi.multimesh = mm
		node.add_child(smi)
		# Çatı ve direkler
		var roof := MeshInstance3D.new()
		var rb := BoxMesh.new()
		rb.size = Vector3(length + 2.0, 0.25, rows * 0.9 + 2.0)
		roof.mesh = rb
		roof.position = Vector3(0, 0.5 + rows * 0.45 + 3.2, -(rows * 0.9) * 0.5)
		roof.rotation.x = deg_to_rad(-6.0)
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Color(0.85, 0.86, 0.88)
		rm.metallic = 0.6
		rm.roughness = 0.4
		roof.material_override = rm
		node.add_child(roof)
		for k in 6:
			var col := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.16
			cm.bottom_radius = 0.16
			cm.height = 0.5 + rows * 0.45 + 3.2
			col.mesh = cm
			col.position = Vector3(-length * 0.5 + k * length / 5.0, cm.height * 0.5, -(rows * 0.9) - 0.4)
			col.material_override = rm
			node.add_child(col)
		stats["tribun"] = 1
		return


## Başlangıç çizgisinin üstünde kapı: iki direk, kiriş ve başlangıç ışıkları
func _start_gantry() -> void:
	var at := _at(0.0)
	var q: Vector2 = at[0]
	var t: Vector2 = at[1]
	var nrm := Vector2(-t.y, t.x)
	var node := Node3D.new()
	node.transform = Transform3D(Basis(dir3(nrm), Vector3.UP, dir3(t)), p3(q))
	root.add_child(node)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.18, 0.2, 0.23)
	metal.metallic = 0.7
	metal.roughness = 0.45
	var span := road_half * 2.0 + 3.0
	for s: float in [-1.0, 1.0]:
		var pole := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.4, 6.2, 0.4)
		pole.mesh = bm
		pole.position = Vector3(s * span * 0.5, 3.1, 0)
		pole.material_override = metal
		node.add_child(pole)
	var beam := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(span + 0.4, 0.9, 0.5)
	beam.mesh = bb
	beam.position = Vector3(0, 6.0, 0)
	beam.material_override = metal
	node.add_child(beam)
	var lamp_m := StandardMaterial3D.new()
	lamp_m.albedo_color = Color(0.1, 0.02, 0.02)
	lamp_m.emission_enabled = true
	lamp_m.emission = Color(1.0, 0.12, 0.08)
	lamp_m.emission_energy_multiplier = 2.5
	for k in 5:
		var l := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.16
		sm.height = 0.32
		l.mesh = sm
		l.position = Vector3((k - 2) * 0.55, 6.0, 0.28)
		l.material_override = lamp_m
		node.add_child(l)


func _shrubs_and_grass(min_off: float, max_off: float) -> void:
	var gd := Ayarlar.grass_density()
	var shrubs := {}
	var grass: Array = []
	var dry: Array = []
	var step := 0.9 / maxf(gd, 0.2)
	var s := 0.0
	while s < total:
		var at := _at(s)
		var q: Vector2 = at[0]
		var t: Vector2 = at[1]
		for side: float in [-1.0, 1.0]:
			var nrm := Vector2(-t.y, t.x) * side
			if gd > 0.0:
				for k in 3:
					var off := min_off + pow(rng.randf(), 1.6) * (max_off - min_off)
					var pq := q + nrm * off + t * rng.randf_range(-step, step)
					if track_dist(pq) < min_off - 0.3:
						continue
					var tf := _rand_tf(pq, 0.0, 0.7, 1.35)
					if rng.randf() < 0.3:
						dry.append(tf)
					else:
						grass.append(tf)
			if rng.randf() < 0.05:
				var off := rng.randf_range(min_off + 3.0, max_off + 10.0)
				var pq := q + nrm * off
				if track_dist(pq) > min_off + 2.0:
					var name: String = ["cali_1", "cali_2", "cali_3"][rng.randi() % 3]
					if not shrubs.has(name):
						shrubs[name] = []
					shrubs[name].append(_rand_tf(pq, 0.0, 0.8, 1.4, name))
		s += step
	# Çayırda serpiştirilmiş çimen kümeleri
	if gd > 0.0:
		for k in int(5000 * gd):
			var pq := Vector2(rng.randf_range(lo.x - 60, hi.x + 60), rng.randf_range(lo.y - 60, hi.y + 60))
			if track_dist(pq) < min_off:
				continue
			(dry if rng.randf() < 0.35 else grass).append(_rand_tf(pq, 0.0, 0.8, 1.5))
	var ge: float = [0.0, 40.0, 60.0, 80.0][Ayarlar.level()]
	var g := foliage(M + "cimen_kart.glb", 0.06, 0.45)
	var gk := foliage(M + "cimen_kart_kuru.glb", 0.06, 0.45)
	if g != null and ge > 0.0:
		scatter(grass, [[g, 0.0, ge, false]], 24.0)
	if gk != null and ge > 0.0:
		scatter(dry, [[gk, 0.0, ge, false]], 24.0)
	stats["cimen"] = grass.size() + dry.size()
	for name in shrubs:
		var l := _shrub_lods(name)
		if not l.is_empty():
			scatter(shrubs[name], l)


# ------------------------------------------------------------------ şehir

func _bina_list() -> Array:
	var out: Array = []
	for k in range(1, 9):
		var name := "bina_%d" % k
		if not FileAccess.file_exists(M + name + "_lod0.glb"):
			continue
		var info: Dictionary = _sehir.get(name, {})
		var w := float(info.get("genislik", 14.0))
		var d := float(info.get("derinlik", 11.0))
		var h := float(info.get("yukseklik", 15.0))
		var l0: Mesh = v._glb_mesh(M + name + "_lod0.glb")
		var l1: Mesh = v._glb_mesh(M + name + "_lod1.glb")
		if l0 == null:
			continue
		out.append({"name": name, "w": w, "d": d, "h": h, "l0": _night_glass(l0), "l1": l1})
	return out


## Bina camlarını gece ışıklı pencere gölgelendiricisine çevirir
func _night_glass(mesh: Mesh) -> Mesh:
	var sm := ShaderMaterial.new()
	sm.shader = PENCERE
	sm.set_shader_parameter("night", 1.0 if night else 0.0)
	var swaps := {}
	for k in mesh.get_surface_count():
		var m := mesh.surface_get_material(k)
		if m != null and String(m.resource_name).begins_with("cam"):
			swaps[m.resource_name] = sm
	return v._variant(mesh, swaps) if not swaps.is_empty() else mesh


func _city() -> void:
	var binas := _bina_list()
	if binas.is_empty():
		v._buildings(center, sidewalk, rng)
	else:
		_city_blocks(binas)
	_street_props()


## Caddenin iki yanında sıra sıra binalar; arkada ikinci sıra ve uzakta siluet
func _city_blocks(binas: Array) -> void:
	var per := {}
	for b in binas:
		per[b["name"]] = []
	var clear := road_half + sidewalk + 0.4
	var placed: Array = []
	for row in 2:
		for side: float in [-1.0, 1.0]:
			var s := rng.randf_range(0.0, 5.0)
			while s < total - 4.0:
				var b: Dictionary = binas[rng.randi() % binas.size()]
				var w := float(b["w"]) * rng.randf_range(0.95, 1.08)
				var depth := float(b["d"])
				var at := _at(s + w * 0.5)
				var q: Vector2 = at[0]
				var t: Vector2 = at[1]
				var nrm := Vector2(-t.y, t.x) * side
				var setback := road_half + sidewalk + 0.6 + rng.randf_range(0.0, 0.8)
				if row == 1:
					setback += 22.0 + rng.randf_range(0.0, 6.0)
				var front := q + nrm * setback
				var c := front + nrm * depth * 0.5
				var hw := t * (w * 0.5)
				var hd := nrm * (depth * 0.5)
				var corners := [c - hw - hd, c + hw - hd, c + hw + hd, c - hw + hd]
				var ok := true
				for qq in corners + [c, front]:
					if track_dist(qq) < clear:
						ok = false
						break
				var radius := Vector2(w, depth).length() * 0.5
				if ok:
					for o in placed:
						if c.distance_to(o[0]) < (radius + float(o[1])) * 0.82:
							ok = false
							break
				if ok:
					placed.append([c, radius])
					var z_axis := dir3(-nrm)
					var x_axis := Vector3.UP.cross(z_axis)
					var sx := w / float(b["w"])
					var basis := Basis(x_axis * sx, Vector3.UP, z_axis)
					per[b["name"]].append(Transform3D(basis, p3(front, 0.0)))
				s += w + rng.randf_range(0.4, 2.5) if ok else 4.0
	var n := 0
	for b in binas:
		var arr: Array = per[b["name"]]
		n += arr.size()
		scatter(arr, [[b["l0"], 0.0, 210.0, true], [b["l1"], 200.0, 2600.0, true]], 60.0)
	stats["bina"] = n
	# Uzak siluet: yüksek bloklar (cephe gölgelendiricili kutular)
	var far: Array = []
	var mid := (lo + hi) * 0.5
	var rad := maxf(hi.x - lo.x, hi.y - lo.y) * 0.5
	for k in 70:
		var a := rng.randf_range(0, TAU)
		var dist := rad + rng.randf_range(120.0, 650.0)
		var q := mid + Vector2.from_angle(a) * dist
		var hgt := rng.randf_range(18.0, 70.0) * (1.6 if rng.randf() < 0.15 else 1.0)
		var wid := rng.randf_range(14.0, 30.0)
		far.append([q, hgt, wid, a])
	var st := [SurfaceTool.new(), SurfaceTool.new()]
	for x in st:
		x.begin(Mesh.PRIMITIVE_TRIANGLES)
	var roof := SurfaceTool.new()
	roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in far:
		var q: Vector2 = f[0]
		var hgt: float = f[1]
		var wid: float = f[2]
		var t := Vector2.from_angle(float(f[3]) + PI * 0.5)
		var nrm := Vector2(-t.y, t.x)
		var hw := t * wid * 0.5
		var hd := nrm * wid * 0.45
		var corners := [q - hw - hd, q + hw - hd, q + hw + hd, q - hw + hd]
		var which := rng.randi() % 2
		var u := rng.randf_range(0.0, 3.0)
		var tint := Color(0.92, 0.93, 0.95).darkened(rng.randf_range(0.0, 0.25))
		for k in 4:
			var q0: Vector2 = corners[k]
			var q1: Vector2 = corners[(k + 1) % 4]
			v._wall(st[which], q0, q1, hgt, tint, u, q)
			u += q0.distance_to(q1)
		roof.set_normal(Vector3.UP)
		for idx in [0, 1, 2, 0, 2, 3]:
			roof.add_vertex(p3(corners[idx], hgt))
	var names := ["painted_plaster_wall", "red_brick_03"]
	for k in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = st[k].commit()
		mi.material_override = v._facade(names[k], night)
		root.add_child(mi)
	var rm := MeshInstance3D.new()
	rm.mesh = roof.commit()
	rm.material_override = v._mat(Color(0.45, 0.46, 0.48), 0.9)
	root.add_child(rm)


## Kaldırım öğeleri: lambalar, ağaçlar, banklar, çöp kutuları, yangın muslukları, elektrik kutuları,
## babalar ve tabelalar. Yaya geçitlerinin çevresi açık kalır.
func _street_props() -> void:
	var lamps: Array = []
	var trees: Array = []
	var pits: Array = []
	var benches: Array = []
	var bins: Array = []
	var hydrants: Array = []
	var boxes: Array = []
	var bollards: Array = []
	for side: float in [-1.0, 1.0]:
		var s := rng.randf_range(0.0, 10.0)
		var k := 0
		while s < total:
			var at := _at(s)
			var q: Vector2 = at[0]
			var t: Vector2 = at[1]
			var nrm := Vector2(-t.y, t.x) * side
			var near_cw := false
			for cw in crossings:
				if q.distance_to(cw) < 7.5:
					near_cw = true
			if not near_cw:
				var curb := q + nrm * (road_half + 0.75)
				var inner := q + nrm * (road_half + sidewalk - 0.7)
				var basis_road := Basis(Vector3.UP, atan2(-nrm.y, -nrm.x))
				if k % 2 == 0 and track_dist(curb) > road_half + 0.4:
					lamps.append(Transform3D(basis_road, p3(curb, 0.16)))
				# Ağaç (kaldırım çukurunda)
				var tq := q + t * 7.0 + nrm * (road_half + sidewalk * 0.55)
				if track_dist(tq) > road_half + 1.0:
					trees.append(_rand_tf(tq, 0.16, 0.75, 0.95, "agac_ince"))
					pits.append(Transform3D(Basis(Vector3.UP, atan2(t.y, t.x)), p3(tq, 0.165)))
				var r := rng.randf()
				var pq := q + t * 14.0 + nrm * (road_half + sidewalk - 0.75)
				if track_dist(pq) > road_half + 1.0:
					var face := Basis(Vector3.UP, atan2(t.y, t.x)) * Basis(Vector3.UP, PI * 0.5 * side)
					if r < 0.35:
						var bz := dir3(-nrm)
						benches.append(Transform3D(Basis(Vector3.UP.cross(bz), Vector3.UP, bz), p3(pq, 0.16)))
						bins.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)), p3(pq + t * 1.6, 0.16)))
					elif r < 0.5:
						boxes.append(Transform3D(face, p3(q + t * 20.0 + nrm * (road_half + sidewalk - 0.4), 0.16)))
					elif r < 0.62:
						hydrants.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)), p3(curb + t * 4.0 + nrm * 0.15, 0.16)))
			s += 15.0
			k += 1
	# Geçitlerin iki yanında, kaldırım kenarında babalar
	for cw in crossings:
		var c: Vector2 = cw
		var t := _tangent_near(c)
		var nrm := Vector2(-t.y, t.x)
		for side: float in [-1.0, 1.0]:
			for along: float in [-3.4, -2.4, 2.4, 3.4]:
				var bq := c + t * along + nrm * side * (road_half + 0.35)
				bollards.append(Transform3D(Basis(), p3(bq, 0.16 + 0.45)))
	_bollards(bollards)
	_lamp_posts(lamps)
	# Sokak ağaçları: ince ağaç (geniş ağaç kaldırıma sığmaz)
	_place_trees({"agac_ince": trees})
	stats["agac"] = trees.size()
	_tree_pits(pits)
	var props := [["bank", benches], ["cop_kutusu", bins], ["yangin_musluk", hydrants], ["elektrik_kutusu", boxes]]
	for p in props:
		var mesh: Mesh = v._glb_mesh(M + String(p[0]) + ".glb")
		if mesh != null:
			scatter(p[1], [[mesh, 0.0, 140.0, true]], 60.0)
	stats["sokak_ogesi"] = benches.size() + bins.size() + hydrants.size() + boxes.size()
	_crossing_signs()
	if Ayarlar.grass_density() > 0.0:
		_shrubs_and_grass(road_half + sidewalk + 0.5, road_half + sidewalk + 3.0)


## Pistin `c` noktasına en yakın yerdeki yönü
func _tangent_near(c: Vector2) -> Vector2:
	var best := 0
	var bd := INF
	for i in range(0, center.size(), 2):
		var d := c.distance_squared_to(center[i])
		if d < bd:
			bd = d
			best = i
	return (center[(best + 1) % center.size()] - center[best]).normalized()


func _bollards(tfs: Array) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.07
	cm.bottom_radius = 0.08
	cm.height = 0.9
	cm.radial_segments = 12
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.12, 0.13, 0.14)
	m.metallic = 0.6
	m.roughness = 0.4
	cm.material = m
	scatter(tfs, [[cm, 0.0, 120.0, true]], 60.0)


func _lamp_posts(lamps: Array) -> void:
	var mesh: Mesh = v._glb_mesh(M + "lamba.glb")
	if mesh != null:
		scatter(lamps, [[mesh, 0.0, 300.0, true]], 80.0)
	v.lamp_transforms = lamps


## Ağaç çukurları: kaldırımda koyu toprak ve döküm ızgara
func _tree_pits(pits: Array) -> void:
	var pm := BoxMesh.new()
	pm.size = Vector3(1.3, 0.02, 1.3)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.16, 0.13, 0.1)
	m.roughness = 1.0
	pm.material = m
	scatter(pits, [[pm, 0.0, 120.0, false]], 60.0)


# ------------------------------------------------------------------ tabelalar

static var _sign_cache := {}


## SVG'den tabela yüzü (Türkiye trafik işaretlerine benzer, sade)
static func sign_texture(kind: String) -> Texture2D:
	if _sign_cache.has(kind):
		return _sign_cache[kind]
	var svg := ""
	match kind:
		"yaya":
			svg = "<svg xmlns='http://www.w3.org/2000/svg' width='256' height='256'><rect x='4' y='4' width='248' height='248' rx='14' fill='#1d4ed8' stroke='#fff' stroke-width='8'/><path d='M128 34 L222 206 L34 206 Z' fill='#fff'/><g fill='#111'><circle cx='136' cy='92' r='13'/><path d='M126 110 L148 112 L160 150 L150 152 L142 128 L136 158 L156 196 L144 200 L126 166 L112 198 L100 194 L118 150 L120 126 L108 146 L98 140 Z'/></g><g fill='#111'><rect x='60' y='186' width='16' height='10'/><rect x='88' y='186' width='16' height='10'/><rect x='152' y='186' width='16' height='10'/><rect x='180' y='186' width='16' height='10'/></g></svg>"
		"okul":
			svg = "<svg xmlns='http://www.w3.org/2000/svg' width='256' height='224'><path d='M128 10 L248 214 L8 214 Z' fill='#fff' stroke='#d71920' stroke-width='18' stroke-linejoin='round'/><g fill='#111'><circle cx='104' cy='92' r='12'/><path d='M96 108 L114 108 L122 146 L114 148 L108 128 L104 150 L118 184 L108 188 L96 160 L86 186 L76 182 L90 148 L92 126 L84 140 L76 136 Z'/><circle cx='150' cy='104' r='10'/><path d='M144 118 L158 118 L164 148 L158 150 L154 134 L152 152 L162 180 L154 184 L144 160 L136 182 L128 178 L140 150 L142 132 Z'/></g></svg>"
		"hiz30":
			svg = "<svg xmlns='http://www.w3.org/2000/svg' width='256' height='256'><circle cx='128' cy='128' r='120' fill='#fff' stroke='#d71920' stroke-width='26'/><g fill='none' stroke='#111' stroke-width='18' stroke-linecap='round' stroke-linejoin='round'><path d='M62 84 Q78 70 98 72 Q120 76 118 98 Q116 116 96 120 Q122 124 122 148 Q120 176 94 178 Q74 178 60 164'/><path d='M168 72 Q144 72 142 124 Q144 178 168 178 Q192 178 194 124 Q192 72 168 72 Z'/></g></svg>"
	var img := Image.new()
	if svg == "" or img.load_svg_from_string(svg, 2.0) != OK:
		_sign_cache[kind] = null
		return null
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_sign_cache[kind] = tex
	return tex


## Tabela: direk + yüz (verilen dokulu dikdörtgen); `face` yolun ortasına bakar
func _sign(q: Vector2, face_dir: Vector2, kind: String, size: Vector2, height: float) -> void:
	var tex := sign_texture(kind)
	var node := Node3D.new()
	var z := dir3(face_dir)
	node.transform = Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), p3(q))
	root.add_child(node)
	var pole := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.04
	cyl.bottom_radius = 0.045
	cyl.height = height
	pole.mesh = cyl
	pole.position = Vector3(0, height * 0.5, -0.03)
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.6, 0.63, 0.66)
	pm.metallic = 0.8
	pm.roughness = 0.35
	pole.material_override = pm
	node.add_child(pole)
	var face := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	face.mesh = qm
	face.position = Vector3(0, height - size.y * 0.5 + 0.1, 0.0)
	var fm := StandardMaterial3D.new()
	if tex != null:
		fm.albedo_texture = tex
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	else:
		fm.albedo_color = Color("1d4ed8")
	fm.roughness = 0.45
	fm.metallic_specular = 0.6
	face.material_override = fm
	node.add_child(face)
	var back := MeshInstance3D.new()
	back.mesh = qm
	back.position = face.position + Vector3(0, 0, -0.012)
	back.rotation.y = PI
	back.material_override = pm
	node.add_child(back)


func _crossing_signs() -> void:
	for cw in crossings:
		var c: Vector2 = cw
		var t := _tangent_near(c)
		var nrm := Vector2(-t.y, t.x)
		for side: float in [-1.0, 1.0]:
			# Geçidin önünde, sağdaki kaldırımda, gelen arabalara bakan levha (sağdan akan trafik)
			var q := c - t * side * 3.2 + nrm * (-side) * (road_half + 0.9)
			_sign(q, -t * side, "yaya", Vector2(0.75, 0.75), 2.7)
			if school:
				var q2 := c - t * side * 28.0 + nrm * (-side) * (road_half + 0.9)
				if track_dist(q2) > road_half + 0.5:
					_sign(q2, -t * side, "okul", Vector2(0.85, 0.74), 2.6)
					_sign(q2 - t * side * 2.2, -t * side, "hiz30", Vector2(0.7, 0.7), 2.4)


# ------------------------------------------------------------------ yoldaki izler

## Bir iz dokusu: çatlak, yama, yağ lekesi, rögar kapağı, su birikintisi (bir kez üretilir)
static func decal_textures(kind: String) -> Array:
	if _decals.has(kind):
		return _decals[kind]
	var n := 160
	var alb := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var orm := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var fn := FastNoiseLite.new()
	fn.seed = kind.hash()
	match kind:
		"catlak":
			# Hücre kenarları çatlak ağı olur: hücresel gürültünün en küçük değerleri
			fn.noise_type = FastNoiseLite.TYPE_CELLULAR
			fn.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
			fn.frequency = 0.05
			var mask := FastNoiseLite.new()
			mask.seed = 3
			mask.frequency = 0.03
			var vals := PackedFloat32Array()
			vals.resize(n * n)
			var vmin := INF
			var vmax := -INF
			for y in n:
				for x in n:
					var e := fn.get_noise_2d(x, y)
					vals[y * n + x] = e
					vmin = minf(vmin, e)
					vmax = maxf(vmax, e)
			for y in n:
				for x in n:
					var e := (vals[y * n + x] - vmin) / maxf(vmax - vmin, 1e-5)
					var line := 1.0 - smoothstep(0.02, 0.07, e)
					var r := Vector2(x - n * 0.5, y - n * 0.5).length() / (n * 0.5)
					var a := line * (1.0 - smoothstep(0.55, 1.0, r)) * smoothstep(-0.25, 0.25, mask.get_noise_2d(x, y))
					alb.set_pixel(x, y, Color(0.04, 0.04, 0.04, clampf(a, 0.0, 1.0)))
					orm.set_pixel(x, y, Color(1.0, 0.9, 0.0, 1.0))
		"yama":
			fn.frequency = 0.04
			for y in n:
				for x in n:
					var edge := minf(minf(x, n - 1 - x), minf(y, n - 1 - y)) / 10.0
					var a := clampf(edge, 0.0, 1.0)
					var g := 0.13 + fn.get_noise_2d(x, y) * 0.03
					alb.set_pixel(x, y, Color(g, g, g * 1.04, a * 0.92))
					orm.set_pixel(x, y, Color(1.0, 0.82, 0.0, 1.0))
		"yag":
			fn.frequency = 0.03
			for y in n:
				for x in n:
					var r := Vector2(x - n * 0.5, y - n * 0.5).length() / (n * 0.5)
					var a := (1.0 - smoothstep(0.2, 1.0, r + fn.get_noise_2d(x, y) * 0.35)) * 0.75
					alb.set_pixel(x, y, Color(0.03, 0.03, 0.035, a))
					orm.set_pixel(x, y, Color(1.0, 0.35, 0.0, 1.0))
		"birikinti":
			fn.frequency = 0.022
			fn.fractal_octaves = 3
			for y in n:
				for x in n:
					var r := Vector2(x - n * 0.5, y - n * 0.5).length() / (n * 0.5)
					var a := smoothstep(0.05, 0.25, fn.get_noise_2d(x, y) * 0.6 + 0.35 - r * 0.5)
					alb.set_pixel(x, y, Color(0.02, 0.025, 0.03, a * 0.85))
					orm.set_pixel(x, y, Color(1.0, 0.02, 0.0, 1.0))
		"rogar":
			fn.frequency = 0.08
			for y in n:
				for x in n:
					var d := Vector2(x - n * 0.5, y - n * 0.5)
					var r := d.length() / (n * 0.5)
					var a := 1.0 - smoothstep(0.92, 0.97, r)
					var ring := smoothstep(0.80, 0.83, r) * (1.0 - smoothstep(0.88, 0.91, r))
					var grid := 0.0
					if r < 0.78:
						var gx := fposmod(d.x + d.y, 22.0)
						var gy := fposmod(d.x - d.y, 22.0)
						grid = 1.0 if gx < 5.0 or gy < 5.0 else 0.0
					var g := 0.16 + grid * 0.07 + ring * 0.1 + fn.get_noise_2d(x, y) * 0.03
					alb.set_pixel(x, y, Color(g, g * 0.97, g * 0.93, a))
					orm.set_pixel(x, y, Color(1.0, 0.45 - grid * 0.15, 0.85, 1.0))
	alb.generate_mipmaps()
	orm.generate_mipmaps()
	var out := [ImageTexture.create_from_image(alb), ImageTexture.create_from_image(orm)]
	_decals[kind] = out
	return out


func _decal(kind: String, q: Vector2, yaw: float, size: Vector2) -> void:
	var tx := decal_textures(kind)
	var d := Decal.new()
	d.size = Vector3(size.x, 0.6, size.y)
	d.texture_albedo = tx[0]
	d.texture_orm = tx[1]
	d.albedo_mix = 1.0
	d.cull_mask = ROAD_LAYER
	d.upper_fade = 0.2
	d.lower_fade = 0.2
	d.distance_fade_enabled = true
	d.distance_fade_begin = 70.0
	d.distance_fade_length = 25.0
	d.position = p3(q, 0.1)
	d.rotation.y = yaw
	root.add_child(d)


func _road_marks() -> void:
	var s := rng.randf_range(5.0, 15.0)
	var n := 0
	while s < total:
		var at := _at(s)
		var q: Vector2 = at[0]
		var t: Vector2 = at[1]
		var nrm := Vector2(-t.y, t.x)
		var yaw := atan2(t.y, t.x)
		var r := rng.randf()
		var off := rng.randf_range(-road_half * 0.7, road_half * 0.7)
		if r < 0.4:
			_decal("catlak", q + nrm * off, yaw + rng.randf_range(-0.6, 0.6), Vector2(rng.randf_range(2.5, 4.5), rng.randf_range(2.0, 3.5)))
		elif r < 0.6:
			_decal("yama", q + nrm * off, yaw + rng.randf_range(-0.1, 0.1), Vector2(rng.randf_range(1.6, 3.6), rng.randf_range(1.0, 2.4)))
		elif r < 0.8:
			_decal("yag", q + nrm * rng.randf_range(-1.2, 1.2), rng.randf_range(0, TAU), Vector2(1.4, 1.4) * rng.randf_range(0.6, 1.3))
		if city and n % 3 == 0:
			_decal("rogar", q + nrm * rng.randf_range(-road_half * 0.5, road_half * 0.5), 0.0, Vector2(0.9, 0.9))
		if rain:
			for k in 2:
				_decal("birikinti", q + nrm * rng.randf_range(-road_half * 0.85, road_half * 0.85) + t * rng.randf_range(-6, 6),
					rng.randf_range(0, TAU), Vector2(rng.randf_range(1.5, 3.8), rng.randf_range(1.2, 3.0)))
		n += 1
		s += rng.randf_range(9.0, 20.0)
	stats["iz"] = n


# ------------------------------------------------------------------ gece

func _night_lights() -> void:
	var lamps: Array = v.lamp_transforms
	var bulb := StandardMaterial3D.new()
	bulb.albedo_color = Color(1.0, 0.9, 0.7)
	bulb.emission_enabled = true
	bulb.emission = Color(1.0, 0.8, 0.55)
	bulb.emission_energy_multiplier = 6.0
	var bm := SphereMesh.new()
	bm.radius = 0.22
	bm.height = 0.18
	bm.material = bulb
	var heads: Array = []
	for tf: Transform3D in lamps:
		var pos: Vector3 = tf * Vector3(1.5, 7.3, 0.0)
		heads.append(Transform3D(Basis(), pos))
		var l := SpotLight3D.new()
		l.position = pos - Vector3(0, 0.15, 0)
		l.rotation_degrees = Vector3(-90, 0, 0)
		l.spot_range = 18.0
		l.spot_angle = 62.0
		l.spot_attenuation = 0.9
		l.light_energy = 9.0
		l.light_color = Color(1.0, 0.8, 0.55)
		l.light_volumetric_fog_energy = 0.7
		l.shadow_enabled = false
		root.add_child(l)
		lamp_lights.append(l)
	scatter(heads, [[bm, 0.0, 400.0, false]], 120.0)
	v.lamp_lights = lamp_lights
