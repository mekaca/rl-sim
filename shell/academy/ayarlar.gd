extends RefCounted
## Grafik ayarları: kalite düzeyi ve kaydı (user://ayarlar.json).
##
## Düzeyler: Düşük, Orta, Yüksek, Ultra. Pahalı efektler (dinamik küresel aydınlatma SDFGI, hacimsel
## sis, ekran uzayı yansıma ve dolaylı ışık, yoğun çimen, uzak ağaçlar) düzeye göre açılır. İlk açılışta
## Yüksek seçilir; oyuncu Ayarlar ekranından değiştirir.
## Komut satırı: --quality=dusuk|orta|yuksek|ultra (o açılış için; kaydedilmez).

const PATH := "user://ayarlar.json"
const LEVELS := ["dusuk", "orta", "yuksek", "ultra"]
const NAMES := {"dusuk": "Düşük", "orta": "Orta", "yuksek": "Yüksek", "ultra": "Ultra"}
const NOTES := {
	"dusuk": "Gölgeler yakında, çimen ve uzak ağaçlar yok. Zayıf dizüstüler için.",
	"orta": "Gölgeler, seyrek çimen, ağaçların yakın ve uzak görünümleri.",
	"yuksek": "Hacimsel sis ve ışık huzmeleri, yansımalar, yoğun çimen, yağmur.",
	"ultra": "Dinamik küresel aydınlatma (yansıyan ışık), yumuşak gölgeler, en yoğun bitki örtüsü, alan derinliği. Güçlü ekran kartı ister: şehirde kare hızı yarıya iner.",
}

static var quality := "yuksek"
static var _loaded := false
static var _persist := true


## Açılışta bir kez: kayıtlı ayarı okur; `--quality` verilmişse o açılış için onu kullanır
static func load_settings(no_save: bool, opts: Dictionary) -> void:
	if _loaded:
		return
	_loaded = true
	_persist = not no_save
	quality = default_quality()
	if not no_save and FileAccess.file_exists(PATH):
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if d is Dictionary and String(d.get("kalite", "")) in LEVELS:
			quality = String(d["kalite"])
	if String(opts.get("quality", "")) in LEVELS:
		quality = String(opts["quality"])
		_persist = false


## İlk açılışın düzeyi: Yüksek (Apple M4 Pro'da 1600 × 900'de saniyede 82–120 kare). Ultra'nın
## dinamik küresel aydınlatması şehirde kare hızını yarıya indiriyor; Ayarlar'dan seçilebilir.
static func default_quality() -> String:
	return "yuksek"


static func set_quality(q: String) -> void:
	if not q in LEVELS:
		return
	quality = q
	if _persist:
		var f := FileAccess.open(PATH, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify({"kalite": quality}))


## 0 düşük … 3 ultra
static func level() -> int:
	return maxi(0, LEVELS.find(quality))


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
