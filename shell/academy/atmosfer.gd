extends RefCounted
## Sahnenin havası: gökyüzü (Poly Haven HDRI'leri, CC0), güneş, sis, yansıma, küresel aydınlatma,
## renk ve kamera efektleri. Her seviyenin kendi havası var (saat, bulut, gece, yağmur).
##
## Güneş HDRI'den bulunur: görüntüdeki en parlak bölgenin yönü güneşin yönü, rengi güneşin rengi
## olur; gölgeler gökyüzündeki güneşle aynı yöne düşer. Bulutlu gökyüzünde (en parlak nokta ortalamadan
## pek ayrışmıyorsa) güneş zayıflar ve gölgeler yumuşar. Gökyüzünün parlaklığı da ölçülür ve
## dosyadan dosyaya değişen pozlama eşitlenir. Pahalı efektler grafik kalitesine bağlıdır (ayarlar.gd).

const Ayarlar := preload("res://academy/ayarlar.gd")
const SKY_DIR := "res://assets/gokyuzu/"

## hdri: dosya; gece; yagmur; sis: uzak sis yoğunluğu; hacim: hacimsel sis yoğunluğu;
## gunes: güneş gücü çarpanı; poz: pozlama; ton: renk tonu (beyaz = yok)
const PRESETS := {
	"kir_ogle": {"hdri": "rural_asphalt_road_2k.hdr", "sis": 0.0009, "hacim": 0.004, "gunes": 1.0, "poz": 1.0},
	"cayir_sabah": {"hdri": "meadow_2_2k.hdr", "sis": 0.0012, "hacim": 0.006, "gunes": 1.0, "poz": 1.0},
	"tepe_ogle": {"hdri": "golden_gate_hills_2k.hdr", "sis": 0.0008, "hacim": 0.003, "gunes": 1.0, "poz": 1.0},
	"gun_batimi": {"hdri": "lilienstein_2k.hdr", "sis": 0.0016, "hacim": 0.009, "gunes": 1.0, "poz": 1.05},
	"sehir_bulutlu": {"hdri": "urban_street_01_2k.hdr", "sis": 0.0014, "hacim": 0.005, "gunes": 1.0, "poz": 1.12, "ortam": 1.35},
	"sehir_gunesli": {"hdri": "wide_street_02_2k.hdr", "sis": 0.0010, "hacim": 0.004, "gunes": 1.0, "poz": 1.3, "ortam": 1.6},
	"sehir_gece_yagmur": {"hdri": "hansaplatz_2k.hdr", "gece": true, "yagmur": true, "sis": 0.004, "hacim": 0.025, "gunes": 1.0, "poz": 1.25, "ortam": 1.6},
	"sehir_merkez": {"hdri": "potsdamer_platz_2k.hdr", "sis": 0.0013, "hacim": 0.005, "gunes": 1.0, "poz": 1.18, "ortam": 1.45},
	# Yedekler: eski iki gökyüzü
	"eski_gunduz": {"hdri": "kloofendal_48d_partly_cloudy_puresky_2k.hdr", "sis": 0.0012, "hacim": 0.004, "gunes": 1.0, "poz": 1.0},
	"eski_gece": {"hdri": "kloppenheim_02_puresky_2k.hdr", "gece": true, "sis": 0.008, "hacim": 0.02, "gunes": 1.0, "poz": 1.0},
}

## Seviye → hava. Listede olmayan seviyeler gece/gündüz bayrağına göre seçilir.
const LEVELS := {
	"akademi_01": "kir_ogle",
	"akademi_02": "cayir_sabah",
	"akademi_03": "tepe_ogle",
	"akademi_04": "gun_batimi",
	"akademi_05": "sehir_bulutlu",
	"akademi_06": "sehir_gunesli",
	"akademi_07": "sehir_gece_yagmur",
	"akademi_08": "sehir_merkez",
}

## HDRI çözümlemesi önbelleği: yol → {dir, color, strength, ratio, median}
static var _sky_cache := {}


static func preset_for(level_id: String, night: bool, city: bool) -> Dictionary:
	var name: String = LEVELS.get(level_id, "")
	if name == "":
		name = "sehir_gece_yagmur" if night else ("sehir_gunesli" if city else "kir_ogle")
	var p: Dictionary = PRESETS[name].duplicate()
	p["ad"] = name
	if not FileAccess.file_exists(SKY_DIR + String(p["hdri"])):
		var fb: Dictionary = PRESETS["eski_gece" if bool(p.get("gece", false)) else "eski_gunduz"].duplicate()
		fb["yagmur"] = p.get("yagmur", false)
		fb["ad"] = name
		return fb
	return p


## HDRI'yi çözümler: güneşin yönü (Godot ekseninde, güneşe doğru), rengi, en parlak noktanın ortancaya
## oranı ve gökyüzünün ortanca parlaklığı. Panorama eşlemesi Godot'un gökyüzü gölgelendiricisiyle aynı:
## u = atan2(x, −z) / 2π, v = acos(y) / π.
static func analyze(path: String, img: Image) -> Dictionary:
	if _sky_cache.has(path):
		return _sky_cache[path]
	var w := img.get_width()
	var h := img.get_height()
	var step := maxi(1, w / 256)
	var best := -1.0
	var bu := 0
	var bv := 0
	var lums := PackedFloat32Array()
	for y in range(0, h / 2, step):
		for x in range(0, w, step):
			var c := img.get_pixel(x, y)
			var l := c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722
			lums.append(l)
			if l > best:
				best = l
				bu = x
				bv = y
	# İnce arama: kaba en parlak noktanın çevresinde tam çözünürlükte
	var r := step * 2
	for y in range(maxi(0, bv - r), mini(h, bv + r + 1)):
		for x in range(bu - r, bu + r + 1):
			var xx := posmod(x, w)
			var c := img.get_pixel(xx, y)
			var l := c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722
			if l > best:
				best = l
				bu = xx
				bv = y
	lums.sort()
	var median: float = maxf(lums[lums.size() / 2], 1e-5)
	# Güneşin rengi: en parlak noktanın çevresindeki piksellerin ortalaması
	var col := Color(0, 0, 0)
	var cnt := 0
	for y in range(maxi(0, bv - 3), mini(h, bv + 4)):
		for x in range(bu - 3, bu + 4):
			var c := img.get_pixel(posmod(x, w), y)
			col += c
			cnt += 1
	col /= float(maxi(cnt, 1))
	var mx := maxf(col.r, maxf(col.g, col.b))
	if mx > 0.0:
		col = Color(col.r / mx, col.g / mx, col.b / mx)
	col = col.lerp(Color.WHITE, 0.25)
	var u := (bu + 0.5) / float(w)
	var v := (bv + 0.5) / float(h)
	var theta := u * TAU
	var phi := v * PI
	var dir := Vector3(sin(phi) * sin(theta), cos(phi), -sin(phi) * cos(theta)).normalized()
	var out := {"dir": dir, "color": col, "ratio": best / median, "median": median, "peak": best}
	_sky_cache[path] = out
	return out


## Görünümün ortamını, güneşini ve kamerasını seviyenin havasına göre kurar. Dönen sözlük:
## {gece, yagmur, ad} (görünüm lambaları ve yağmuru buna göre kurar).
static func apply(view: Object, preset: Dictionary, tex: Texture2D) -> Dictionary:
	var env: Environment = view.env
	var sun: DirectionalLight3D = view.sun
	var vp: SubViewport = view.vp
	var night := bool(preset.get("gece", false))
	var rain := bool(preset.get("yagmur", false))
	var q := Ayarlar.level()
	var sky := Sky.new()
	var info := {}
	if tex != null:
		var pm := PanoramaSkyMaterial.new()
		pm.panorama = tex
		var img: Image = tex.get_image()
		if img != null:
			info = analyze(String(preset["hdri"]), img)
		# Pozlamayı yumuşakça eşitle: çok koyu gökyüzü biraz açılır, çok parlak (bulutlu) biraz kısılır
		var med: float = info.get("median", 0.3)
		if night:
			pm.energy_multiplier = clampf(sqrt(0.01 / maxf(med, 1e-4)), 0.5, 3.0)
		else:
			pm.energy_multiplier = clampf(sqrt(0.3 / maxf(med, 1e-4)), 0.6, 1.8)
		sky.sky_material = pm
	else:
		var sm := ProceduralSkyMaterial.new()
		sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_256 if q < 2 else Sky.RADIANCE_SIZE_512
	sky.process_mode = Sky.PROCESS_MODE_QUALITY if q >= 2 else Sky.PROCESS_MODE_AUTOMATIC
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = float(preset.get("ortam", 1.0))
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = float(preset.get("poz", 1.0))

	# Güneş: HDRI'deki yönünde ve renginde
	var ratio: float = info.get("ratio", 40.0)
	var dir: Vector3 = info.get("dir", Vector3(0.5, 0.6, 0.4).normalized())
	var overcast := ratio < 25.0
	if night or dir.y < 0.03:
		# Gece: zayıf, mavimsi ay ışığı (gölgesiz); sokak lambaları ve farlar asıl ışık
		sun.light_energy = 0.08
		sun.light_color = Color(0.62, 0.72, 1.0)
		sun.shadow_enabled = false
		dir = Vector3(-0.3, 0.8, 0.5).normalized()
	else:
		var sun_col: Color = info.get("color", Color(1.0, 0.96, 0.9))
		var low := clampf(dir.y / 0.35, 0.0, 1.0)
		sun.light_color = sun_col
		sun.light_energy = (0.55 if overcast else lerpf(0.9, 1.6, low)) * float(preset.get("gunes", 1.0))
		sun.shadow_enabled = true
		sun.shadow_opacity = 0.75 if overcast else 1.0
	var up := Vector3.UP if absf(dir.y) < 0.98 else Vector3.FORWARD
	sun.transform.basis = Basis.looking_at(-dir, up)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = Ayarlar.shadow_distance()
	sun.directional_shadow_blend_splits = q >= 2
	sun.shadow_blur = 1.5 if overcast else 1.0
	sun.light_angular_distance = (3.0 if overcast else 0.6) if Ayarlar.soft_shadows() else 0.0
	sun.light_volumetric_fog_energy = 1.4 if q >= 2 else 1.0

	# Sis: yakın sahne keskin kalır, uzaktaki tepeler ve şehir gökyüzüne karışır (derinlik sisi,
	# rengi gökyüzünden: hava perspektifi)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 60.0 if night else 160.0
	env.fog_depth_end = 900.0 if night else 2400.0
	env.fog_depth_curve = 1.3
	env.fog_density = clampf(float(preset.get("sis", 0.0012)) * 500.0, 0.35, 0.95)
	env.fog_aerial_perspective = 0.8
	env.fog_sky_affect = 0.1 if not night else 0.35
	env.fog_light_color = Color("0c1424") if night else Color(0.78, 0.84, 0.9)
	env.fog_light_energy = 1.0
	env.fog_sun_scatter = 0.2 if not night else 0.0
	env.volumetric_fog_enabled = Ayarlar.volumetric_fog()
	if env.volumetric_fog_enabled:
		env.volumetric_fog_density = float(preset.get("hacim", 0.005)) * 0.35
		env.volumetric_fog_albedo = Color(0.9, 0.92, 0.95)
		env.volumetric_fog_anisotropy = 0.55
		env.volumetric_fog_length = 90.0 if night else 140.0
		env.volumetric_fog_detail_spread = 2.0
		env.volumetric_fog_gi_inject = 0.6
		env.volumetric_fog_ambient_inject = 0.15 if night else 0.35
		env.volumetric_fog_sky_affect = 0.0
		env.volumetric_fog_temporal_reprojection_enabled = true

	# Ortam ışığı, gölge ve yansımalar
	env.ssao_enabled = q >= 1
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.8
	env.ssao_power = 1.4
	env.ssil_enabled = Ayarlar.ssil()
	env.ssil_radius = 4.0
	env.ssil_intensity = 0.7
	env.ssr_enabled = Ayarlar.ssr()
	env.ssr_max_steps = 56
	env.ssr_fade_in = 0.15
	env.ssr_fade_out = 2.0
	env.ssr_depth_tolerance = 0.25
	env.sdfgi_enabled = Ayarlar.sdfgi()
	if env.sdfgi_enabled:
		env.sdfgi_use_occlusion = true
		env.sdfgi_cascades = 4
		env.sdfgi_min_cell_size = 0.25
		env.sdfgi_energy = 0.9
		env.sdfgi_bounce_feedback = 0.4
		env.sdfgi_read_sky_light = true

	# Parlama ve renk
	env.glow_enabled = true
	env.glow_intensity = 0.55 if night else 0.32
	env.glow_bloom = 0.08 if night else 0.03
	env.glow_hdr_threshold = 0.9 if night else 1.2
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.06 if not overcast else 1.0
	env.adjustment_brightness = 1.0

	# Kenar yumuşatma
	vp.msaa_3d = Ayarlar.msaa()
	vp.use_taa = Ayarlar.taa()
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	vp.use_debanding = q >= 2
	return {"gece": night, "yagmur": rain, "ad": String(preset.get("ad", "")), "bulutlu": overcast}


## Takip kamerasında uzak bulanıklığı (alan derinliği); genel bakışta kapalı
static func camera_attributes(enabled: bool) -> CameraAttributesPractical:
	var a := CameraAttributesPractical.new()
	a.dof_blur_far_enabled = enabled
	a.dof_blur_far_distance = 140.0
	a.dof_blur_far_transition = 160.0
	a.dof_blur_amount = 0.06
	return a


## Ortam ışıkları kalite düzeyi (açılışta bir kez)
static func apply_render_quality() -> void:
	var q := Ayarlar.level()
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][q])
	RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][q])
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	RenderingServer.environment_set_volumetric_fog_volume_size(64, 64)
	RenderingServer.environment_set_volumetric_fog_filter_active(q >= 2)
	RenderingServer.environment_set_sdfgi_ray_count(RenderingServer.ENV_SDFGI_RAY_COUNT_32)
