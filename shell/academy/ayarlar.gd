extends RefCounted
## Oyun ayarları ve kaydı (user://ayarlar.json): grafik kalitesi, kare hızı sınırı, ekran kipi, yazı
## boyutu, ses düzeyi, eğitimin izleme hızı ve anlatıcı.
##
## Düzeyler: Düşük, Orta, Yüksek, Ultra. Pahalı efektler (dinamik küresel aydınlatma SDFGI, hacimsel
## sis, ekran uzayı yansıma ve dolaylı ışık, yoğun çimen, uzak ağaçlar) düzeye göre açılır. İlk açılışta
## Yüksek seçilir; oyuncu Ayarlar ekranından değiştirir.
##
## Kare hızı sınırı: 60, 144 (ilk açılış), ekranın yenileme hızı ya da sınırsız. Sınır yokken ekran kartı
## gücünün tamamını kullanır (300 Hz ekranda %80'in üstü); 144'te yük yaklaşık üçte bir düşer, görüntü
## aynı kalır. Pencere arka plandayken oyun saniyede 30 kareyle çizer. Eğitim hızı kare hızından
## bağımsızdır (adımlar geçen süreye göre atılır).
##
## Ekran kipi: pencere ya da tam ekran (F11 de değiştirir). Ses düzeyi: 0–100, arayüz sesleri ve ileride
## müzik ana veri yolundan geçer (ses.gd).
##
## Yazı boyutu: Normal, Büyük, Çok büyük; bütün yazılar birlikte büyür (UI.grow), düzen yeniden yerleşir.
## İzleme hızı: eğitim ekranı bu hızla açılır (1× gerçek zaman; sınav hep 1×). Anlatıcı: canlı görüntünün
## altındaki açıklama satırı.
##
## Komut satırı (o açılış için; ayarlar kaydedilmez): --quality=dusuk|orta|yuksek|ultra
## --fps-limit=60|144|ekran|sinirsiz   --volume=0..100   --text-size=normal|buyuk|cok-buyuk

const PATH := "user://ayarlar.json"
const LEVELS := ["dusuk", "orta", "yuksek", "ultra"]
const NAMES := {"dusuk": "Düşük", "orta": "Orta", "yuksek": "Yüksek", "ultra": "Ultra"}
const NOTES := {
	"dusuk": "Gölgeler yakında, çimen ve uzak ağaçlar yok. Zayıf dizüstüler için.",
	"orta": "Gölgeler, seyrek çimen, ağaçların yakın ve uzak görünümleri.",
	"yuksek": "Hacimsel sis ve ışık huzmeleri, yansımalar, yoğun çimen, yağmur.",
	"ultra": "Dinamik küresel aydınlatma (yansıyan ışık), yumuşak gölgeler, en yoğun bitki örtüsü, alan derinliği. Güçlü ekran kartı ister: şehirde kare hızı yarıya iner.",
}
const FPS_LEVELS := ["60", "144", "ekran", "sinirsiz"]
const FPS_NAMES := {"60": "60", "144": "144", "ekran": "Ekran hızı", "sinirsiz": "Sınırsız"}
const FPS_NOTES := {
	"60": "En sessiz ve serin. Dizüstünde pil ömrünü uzatır.",
	"144": "Akıcı ve dengeli. Önerilen.",
	"ekran": "Ekranının yenileme hızı kadar (dikey eşitleme).",
	"sinirsiz": "Ekran kartı gücünün tamamını kullanır. Yalnızca ölçüm için.",
}
## Pencere arka plandayken
const BACKGROUND_FPS := 30
const SCREEN_MODES := ["pencere", "tam"]
const SCREEN_NAMES := {"pencere": "Pencere", "tam": "Tam ekran"}

const TEXT_SIZES := ["normal", "buyuk", "cok-buyuk"]
const TEXT_NAMES := {"normal": "Normal", "buyuk": "Büyük", "cok-buyuk": "Çok büyük"}
const TEXT_GROW := {"normal": 0, "buyuk": 2, "cok-buyuk": 4}
const SPEEDS := ["0.5", "1", "2", "4"]
const SPEED_NAMES := {"0.5": "0,5×", "1": "1×", "2": "2×", "4": "4×"}

const Ses := preload("res://academy/ses.gd")
const UI := preload("res://academy/ui.gd")

static var quality := "yuksek"
static var fps_limit := "144"
static var screen_mode := "pencere"
## 0–1
static var volume := 0.8
static var text_size := "normal"
static var speed := "1"
static var narrator := true
static var _loaded := false
static var _persist := true


## Açılışta bir kez: kayıtlı ayarları okur; komut satırında verilen değer o açılış için geçerli olur
static func load_settings(no_save: bool, opts: Dictionary) -> void:
	if _loaded:
		return
	_loaded = true
	_persist = not no_save
	quality = default_quality()
	if not no_save and FileAccess.file_exists(PATH):
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if d is Dictionary:
			if str(d.get("kalite", "")) in LEVELS:
				quality = String(d["kalite"])
			if str(d.get("kare", "")) in FPS_LEVELS:
				fps_limit = String(d["kare"])
			if str(d.get("ekran", "")) in SCREEN_MODES:
				screen_mode = String(d["ekran"])
			if d.get("ses", null) is float:
				volume = clampf(float(d["ses"]) / 100.0, 0.0, 1.0)
			if str(d.get("yazi", "")) in TEXT_SIZES:
				text_size = String(d["yazi"])
			if str(d.get("hiz", "")) in SPEEDS:
				speed = String(d["hiz"])
			if d.get("anlatici", true) is bool:
				narrator = d.get("anlatici", true)
	if String(opts.get("text-size", "")) in TEXT_SIZES:
		text_size = String(opts["text-size"])
		_persist = false
	UI.grow = TEXT_GROW[text_size]
	if String(opts.get("quality", "")) in LEVELS:
		quality = String(opts["quality"])
		_persist = false
	if String(opts.get("fps-limit", "")) in FPS_LEVELS:
		fps_limit = String(opts["fps-limit"])
		_persist = false
	if opts.has("volume"):
		volume = clampf(float(opts["volume"]) / 100.0, 0.0, 1.0)
		_persist = false
	apply_fps(true)
	Ses.set_volume(volume)
	# Ekran görüntüsü, bot ve boyut verilen koşular pencerede kalır
	if not (opts.has("size") or opts.has("screenshot") or opts.has("bot")):
		apply_screen_mode()


## İlk açılışın düzeyi: Yüksek (Apple M4 Pro'da 1600 × 900'de saniyede 82–120 kare). Ultra'nın
## dinamik küresel aydınlatması şehirde kare hızını yarıya indiriyor; Ayarlar'dan seçilebilir.
static func default_quality() -> String:
	return "yuksek"


static func set_quality(q: String) -> void:
	if not q in LEVELS:
		return
	quality = q
	_save()


static func set_fps_limit(v: String) -> void:
	if not v in FPS_LEVELS:
		return
	fps_limit = v
	apply_fps(true)
	_save()


## Kare hızı sınırını uygular. `focused` yanlışsa (pencere arka planda) saniyede 30 kare. Başsız
## koşularda (testler) dokunmaz.
static func apply_fps(focused: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var vsync := DisplayServer.VSYNC_DISABLED if fps_limit == "sinirsiz" else DisplayServer.VSYNC_ENABLED
	DisplayServer.window_set_vsync_mode(vsync)
	if not focused:
		Engine.max_fps = BACKGROUND_FPS
		return
	match fps_limit:
		"60":
			Engine.max_fps = 60
		"144":
			Engine.max_fps = 144
		_:
			Engine.max_fps = 0


static func set_screen_mode(m: String) -> void:
	if not m in SCREEN_MODES:
		return
	screen_mode = m
	apply_screen_mode()
	_save()


## Pencere ve tam ekran arasında geçiş (F11)
static func toggle_screen_mode() -> void:
	set_screen_mode("pencere" if screen_mode == "tam" else "tam")


static func apply_screen_mode() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if screen_mode == "tam" else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)


## 0–1
static func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	Ses.set_volume(volume)
	_save()


## Yazı boyutu; açık ekranın yeniden kurulması çağırana kalır (academy.gd: `refresh_theme`)
static func set_text_size(v: String) -> void:
	if not v in TEXT_SIZES:
		return
	text_size = v
	UI.grow = TEXT_GROW[v]
	_save()


static func set_speed(v: String) -> void:
	if v in SPEEDS:
		speed = v
		_save()


static func set_narrator(on: bool) -> void:
	narrator = on
	_save()


## Eğitim ekranının açılış hızı: `speeds` ([[hız, ad], …]; 0 duraklat) içinde ayardaki hız, yoksa ona en
## yakını. Sınav hep gerçek zamanlı başlar.
static func speed_index(speeds: Array, exam: bool) -> int:
	var want := 1.0 if exam else float(speed)
	var best := 0
	for i in speeds.size():
		if float(speeds[i][0]) > 0.0 and (best == 0 or absf(float(speeds[i][0]) - want) < absf(float(speeds[best][0]) - want)):
			best = i
	return best


## Bu açılışta oyuncunun dosyalarına yazılıyor mu (--no-save ile yazılmaz)
static func persistent() -> bool:
	return _persist


static func _save() -> void:
	if not _persist:
		return
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"kalite": quality, "kare": fps_limit, "ekran": screen_mode, "ses": roundi(volume * 100.0),
			"yazi": text_size, "hiz": speed, "anlatici": narrator}))


## 0 düşük … 3 ultra
static func level() -> int:
	return maxi(0, LEVELS.find(quality))


## 3D görünümün çözünürlük çarpanı (ekran pikseline göre): Düşük ve Orta'da biraz düşük
static func render_scale() -> float:
	return [0.7, 0.85, 1.0, 1.0][level()]


static func sdfgi() -> bool:
	return level() >= 3


static func ssil() -> bool:
	return level() >= 2


static func ssr() -> bool:
	return level() >= 2


static func volumetric_fog() -> bool:
	return level() >= 2


static func taa() -> bool:
	return level() >= 2


static func msaa() -> Viewport.MSAA:
	return [Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X, Viewport.MSAA_4X][level()]


static func shadow_distance() -> float:
	return [70.0, 120.0, 170.0, 220.0][level()]


static func soft_shadows() -> bool:
	return level() >= 3


static func dof() -> bool:
	return level() >= 3


## Yol kenarı çimen kümelerinin yoğunluğu (1 = tam)
static func grass_density() -> float:
	return [0.0, 0.35, 0.75, 1.0][level()]


## Ağaç sayısı çarpanı ve uzak ağaç halkası
static func tree_density() -> float:
	return [0.45, 0.75, 1.0, 1.1][level()]


static func far_trees() -> bool:
	return level() >= 1


## Yağmur parçacıkları (yağmurlu seviyede)
static func rain_amount() -> int:
	return [0, 2500, 6000, 9000][level()]


static func decals() -> bool:
	return level() >= 1
