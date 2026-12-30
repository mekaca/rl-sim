extends RefCounted
## Arayüz simgeleri: bu projede çizilmiş küçük SVG'ler (24 × 24 birimlik tuval). Çalışırken istenen
## boyutta ve renkte dokuya çevrilir (Image.load_svg_from_string) ve saklanır; yazı tipinde olmayan
## işaretlere (★, kilit, hava durumu…) gerek kalmaz ve her ekran ölçeğinde keskin görünür.
##
## Kullanım: `Ikon.tex("yildiz", 20, UI.STAR)` → Texture2D; `Ikon.rect("kilit", 18, renk)` → TextureRect.
## Boyut ekran birimidir; doku iki katı çözünürlükte üretilir (büyütülmüş pencerede de keskin).

## "C" yerine renk yazılır. Çizgi simgeleri: kalınlık 2, uçlar yuvarlak.
const P := {
	"yildiz": "<path d='M12 2.4l2.95 6.05 6.65.85-4.9 4.6 1.25 6.6L12 17.25 6.05 20.5l1.25-6.6-4.9-4.6 6.65-.85z' fill='C'/>",
	"yildiz_bos": "<path d='M12 3.6l2.6 5.35 5.9.75-4.35 4.1 1.1 5.85L12 16.8l-5.25 2.85 1.1-5.85L3.5 9.7l5.9-.75z' fill='none' stroke='C' stroke-width='1.6' stroke-linejoin='round'/>",
	"kilit": "<rect x='5' y='10.5' width='14' height='10.5' rx='2.2' fill='C'/><path d='M8.2 10.5V8a3.8 3.8 0 0 1 7.6 0v2.5' fill='none' stroke='C' stroke-width='2.2'/>",
	"gunes": "<circle cx='12' cy='12' r='4.3' fill='C'/><path d='M12 2.3v2.6M12 19.1v2.6M2.3 12h2.6M19.1 12h2.6M5.1 5.1l1.85 1.85M17.05 17.05l1.85 1.85M5.1 18.9l1.85-1.85M17.05 6.95l1.85-1.85' stroke='C' stroke-width='2' stroke-linecap='round'/>",
	"ay": "<path d='M20.2 14.6A8.6 8.6 0 1 1 9.4 3.8a6.9 6.9 0 0 0 10.8 10.8z' fill='C'/>",
	"bulut": "<path d='M7.2 18.5h10.3a4.1 4.1 0 0 0 .55-8.15A6.1 6.1 0 0 0 6.5 9.3a4.6 4.6 0 0 0 .7 9.2z' fill='C'/>",
	"yagmur": "<path d='M7.2 13.8h10.3a3.7 3.7 0 0 0 .5-7.35A5.5 5.5 0 0 0 6.6 5.6a4.1 4.1 0 0 0 .6 8.2z' fill='C'/><path d='M8.4 16.6l-1.1 3.4M12.4 16.6l-1.1 3.4M16.4 16.6l-1.1 3.4' stroke='C' stroke-width='2' stroke-linecap='round'/>",
	"gun_batimi": "<path d='M5 17.5a7 7 0 0 1 14 0z' fill='C'/><path d='M2.5 20.5h19M12 4.2v3M4.6 9.3l2 2M19.4 9.3l-2 2' stroke='C' stroke-width='2' stroke-linecap='round'/>",
	"sabah": "<path d='M5 17.5a7 7 0 0 1 14 0z' fill='C'/><path d='M2.5 20.5h19M12 4.2v3M4.6 9.3l2 2M19.4 9.3l-2 2' stroke='C' stroke-width='2' stroke-linecap='round'/><path d='M9.5 5.5L12 3l2.5 2.5' fill='none' stroke='C' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round'/>",
	"sehir": "<path d='M3.5 21V10.5h5V21M8.5 21V4h7v17M15.5 21V8.5h5V21' fill='none' stroke='C' stroke-width='2' stroke-linejoin='round'/><path d='M2 21h20' stroke='C' stroke-width='2' stroke-linecap='round'/><path d='M11 7.5h2M11 11h2M11 14.5h2' stroke='C' stroke-width='1.6' stroke-linecap='round'/>",
	"agac": "<path d='M12 2.5l6.5 9h-3.2l4.2 6H4.5l4.2-6H5.5z' fill='C'/><rect x='10.8' y='17' width='2.4' height='4.5' rx='.6' fill='C'/>",
	"tepe": "<path d='M1.5 19.5l6.5-9 4.2 5.4 3.1-3.6 7.2 7.2z' fill='C'/>",
	"ayar": "<circle cx='12' cy='12' r='2.9' fill='none' stroke='C' stroke-width='2'/><circle cx='12' cy='12' r='6.6' fill='none' stroke='C' stroke-width='2'/><path d='M12 2.4v2.9M12 18.7v2.9M2.4 12h2.9M18.7 12h2.9M5.2 5.2l2.05 2.05M16.75 16.75l2.05 2.05M5.2 18.8l2.05-2.05M16.75 7.25l2.05-2.05' stroke='C' stroke-width='2.6' stroke-linecap='round'/>",
	"geri": "<path d='M15 4.8L7.8 12l7.2 7.2' fill='none' stroke='C' stroke-width='2.5' stroke-linecap='round' stroke-linejoin='round'/>",
	"ileri": "<path d='M9 4.8l7.2 7.2L9 19.2' fill='none' stroke='C' stroke-width='2.5' stroke-linecap='round' stroke-linejoin='round'/>",
	"oynat": "<path d='M7.5 4.6v14.8L19.5 12z' fill='C' stroke='C' stroke-width='1.2' stroke-linejoin='round'/>",
	"duraklat": "<rect x='6' y='4.5' width='4.2' height='15' rx='1.2' fill='C'/><rect x='13.8' y='4.5' width='4.2' height='15' rx='1.2' fill='C'/>",
	"hizli": "<path d='M3 5.5v13l8.5-6.5zM12.5 5.5v13L21 12z' fill='C' stroke='C' stroke-width='1' stroke-linejoin='round'/>",
	"onay": "<path d='M4.8 12.6l4.6 4.6L19.4 7.2' fill='none' stroke='C' stroke-width='2.7' stroke-linecap='round' stroke-linejoin='round'/>",
	"carpi": "<path d='M6 6l12 12M18 6L6 18' stroke='C' stroke-width='2.5' stroke-linecap='round'/>",
	"araba": "<path d='M2.5 15.8v-3l2.4-.75 2.75-3.6a2.2 2.2 0 0 1 1.75-.85h5.4a2.2 2.2 0 0 1 1.6.7l3.15 3.55 1.75.5a1.1 1.1 0 0 1 .8 1.05v2.4z' fill='C'/><circle cx='7.3' cy='16.2' r='2.4' fill='C'/><circle cx='16.7' cy='16.2' r='2.4' fill='C'/>",
	"drone": "<path d='M7.3 7.3l9.4 9.4M16.7 7.3l-9.4 9.4' stroke='C' stroke-width='2' stroke-linecap='round'/><circle cx='5.8' cy='5.8' r='3.1' fill='none' stroke='C' stroke-width='1.8'/><circle cx='18.2' cy='5.8' r='3.1' fill='none' stroke='C' stroke-width='1.8'/><circle cx='5.8' cy='18.2' r='3.1' fill='none' stroke='C' stroke-width='1.8'/><circle cx='18.2' cy='18.2' r='3.1' fill='none' stroke='C' stroke-width='1.8'/><rect x='9.6' y='9.6' width='4.8' height='4.8' rx='1.2' fill='C'/>",
	"beyin": "<path d='M5 6l7 6M5 18l7-6M12 12l7-5M12 12l7 5M5 6l14 1M5 18l14-1' stroke='C' stroke-width='1.4' stroke-linecap='round' opacity='.7'/><circle cx='5' cy='6' r='2.3' fill='C'/><circle cx='5' cy='18' r='2.3' fill='C'/><circle cx='12' cy='12' r='2.6' fill='C'/><circle cx='19' cy='7' r='2.3' fill='C'/><circle cx='19' cy='17' r='2.3' fill='C'/>",
	"sensor": "<circle cx='12' cy='18.2' r='2.2' fill='C'/><path d='M7.6 13.7a6.2 6.2 0 0 1 8.8 0M4.6 10.7a10.4 10.4 0 0 1 14.8 0' fill='none' stroke='C' stroke-width='2' stroke-linecap='round'/>",
	"bayrak": "<path d='M5 21.5V3.5' stroke='C' stroke-width='2' stroke-linecap='round'/><path d='M5.5 4h13.5l-2.6 4.6L19 13.2H5.5z' fill='C'/>",
	"kupa": "<path d='M7 3.8h10v5.4a5 5 0 0 1-10 0z' fill='C'/><path d='M7 5.8H4.6a2.6 2.6 0 0 0 2.6 4.2M17 5.8h2.4a2.6 2.6 0 0 1-2.6 4.2M12 14.2v3.6M8 20.6h8' fill='none' stroke='C' stroke-width='2' stroke-linecap='round'/>",
	"ses": "<path d='M3.8 9.3h3.6l4.6-4v13.4l-4.6-4H3.8z' fill='C' stroke='C' stroke-width='1' stroke-linejoin='round'/><path d='M15.4 9a4.2 4.2 0 0 1 0 6M18.2 6.4a7.8 7.8 0 0 1 0 11.2' fill='none' stroke='C' stroke-width='2' stroke-linecap='round'/>",
	"ekran": "<rect x='2.8' y='4.2' width='18.4' height='12.4' rx='2' fill='none' stroke='C' stroke-width='2'/><path d='M8.8 20.6h6.4M12 16.6v4' stroke='C' stroke-width='2' stroke-linecap='round'/>",
	"kitap": "<path d='M12 6.6C10 5 7 4.4 3.4 4.9v13.2c3.6-.5 6.6.1 8.6 1.6 2-1.5 5-2.1 8.6-1.6V4.9C17 4.4 14 5 12 6.6zM12 6.6v13.1' fill='none' stroke='C' stroke-width='1.9' stroke-linejoin='round'/>",
	"saat": "<circle cx='12' cy='12' r='8.6' fill='none' stroke='C' stroke-width='2'/><path d='M12 7.2V12l3.2 2.1' fill='none' stroke='C' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'/>",
	"hedef": "<circle cx='12' cy='12' r='8.6' fill='none' stroke='C' stroke-width='2'/><circle cx='12' cy='12' r='4.6' fill='none' stroke='C' stroke-width='2'/><circle cx='12' cy='12' r='1.6' fill='C'/>",
	"simsek": "<path d='M13.4 2.2L5 13.6h6.1L10.2 21.8l8.8-12.3h-6.2z' fill='C'/>",
	"kamera": "<path d='M4 7.5h3l1.6-2.4h6.8L17 7.5h3a1.5 1.5 0 0 1 1.5 1.5v9A1.5 1.5 0 0 1 20 19.5H4A1.5 1.5 0 0 1 2.5 18V9A1.5 1.5 0 0 1 4 7.5z' fill='none' stroke='C' stroke-width='1.9' stroke-linejoin='round'/><circle cx='12' cy='13.2' r='3.4' fill='none' stroke='C' stroke-width='1.9'/>",
	"ruzgar": "<path d='M3 8.5h11.5a2.7 2.7 0 1 0-2.7-2.7M3 12.5h16a2.8 2.8 0 1 1-2.8 2.8M3 16.5h8' fill='none' stroke='C' stroke-width='2' stroke-linecap='round'/>",
	"pil": "<rect x='2.8' y='7' width='16.4' height='10' rx='2' fill='none' stroke='C' stroke-width='2'/><path d='M21.5 10.3v3.4' stroke='C' stroke-width='2.2' stroke-linecap='round'/><rect x='5.2' y='9.4' width='8' height='5.2' rx='.8' fill='C'/>",
	"kapi": "<circle cx='12' cy='12' r='7.6' fill='none' stroke='C' stroke-width='2.6'/><path d='M12 1.8v2.6M12 19.6v2.6' stroke='C' stroke-width='2' stroke-linecap='round'/>",
	"yol": "<path d='M8.6 3.5L4 20.5M15.4 3.5L20 20.5' stroke='C' stroke-width='2' stroke-linecap='round'/><path d='M12 4.5v2.4M12 10.3v3M12 16.8v3.4' stroke='C' stroke-width='2' stroke-linecap='round'/>",
	"yaya": "<circle cx='12.6' cy='4.4' r='2.2' fill='C'/><path d='M11.4 8.4l-2.6 4.2 2.4 1.2M11.4 8.4l1.9 5.1-1.4 7.6M13.3 13.5l3.1 6.9M11.6 8.6l3.4 2.6 2.4-.4' fill='none' stroke='C' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'/>",
	"bilgi": "<circle cx='12' cy='12' r='8.8' fill='none' stroke='C' stroke-width='2'/><path d='M12 11v5.6' stroke='C' stroke-width='2.2' stroke-linecap='round'/><circle cx='12' cy='7.6' r='1.35' fill='C'/>",
	"tam_ekran": "<path d='M4 9V4h5M15 4h5v5M20 15v5h-5M9 20H4v-5' fill='none' stroke='C' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'/>",
	"anahtar": "<circle cx='8' cy='12' r='4.4' fill='none' stroke='C' stroke-width='2.1'/><path d='M12.4 12h8.6M18 12v3.4M15.4 12v2.4' stroke='C' stroke-width='2.1' stroke-linecap='round'/>",
	"lab": "<path d='M9.2 3.5h5.6M10 3.5v5.6L4.6 18.2A1.6 1.6 0 0 0 6 20.6h12a1.6 1.6 0 0 0 1.4-2.4L14 9.1V3.5' fill='none' stroke='C' stroke-width='1.9' stroke-linejoin='round' stroke-linecap='round'/><path d='M6.8 15h10.4' stroke='C' stroke-width='1.9' stroke-linecap='round'/>",
	"ucak": "<path d='M12 2.5c1 0 1.5 1 1.5 2.5v4.5l7.5 4v2l-7.5-2v4l2.5 2v1.5L12 20l-4 1v-1.5l2.5-2v-4L3 15.5v-2l7.5-4V5c0-1.5.5-2.5 1.5-2.5z' fill='none' stroke='C' stroke-width='1.8' stroke-linejoin='round'/>",
	"robot": "<path d='M4.5 9.5h10.5a1.5 1.5 0 0 1 1.5 1.5v1.5a1 1 0 0 1-1 1H5.5a1 1 0 0 1-1-1z' fill='none' stroke='C' stroke-width='1.8' stroke-linejoin='round'/><path d='M16.5 10.2l1.6-3.2h2.4l.6 2.2-2.2 1.5z' fill='none' stroke='C' stroke-width='1.7' stroke-linejoin='round'/><path d='M6.5 14l-1.5 3 1.5 3M9.5 14l1 3-1 3M12.5 14l-1 3 1 3M15 14l1.5 3-1 3' fill='none' stroke='C' stroke-width='1.7' stroke-linecap='round' stroke-linejoin='round'/>",
	"roket": "<path d='M12 2.5c2.6 2 4 5.2 4 9V17H8v-5.5c0-3.8 1.4-7 4-9z' fill='none' stroke='C' stroke-width='1.8' stroke-linejoin='round'/><circle cx='12' cy='9.5' r='1.7' fill='none' stroke='C' stroke-width='1.6'/><path d='M8 13l-3 3v3.5l3-1.5M16 13l3 3v3.5l-3-1.5' fill='none' stroke='C' stroke-width='1.7' stroke-linejoin='round'/><path d='M10.3 17.5 12 21l1.7-3.5' fill='none' stroke='C' stroke-width='1.6' stroke-linecap='round' stroke-linejoin='round'/>",
}

static var _cache := {}


static func has(name: String) -> bool:
	return P.has(name)


## Simge dokusu. `px`: ekrandaki boyut (birim); doku 2× çözünürlükte üretilir.
static func tex(name: String, px: float, color: Color) -> Texture2D:
	var key := "%s|%d|%s" % [name, int(px), color.to_html()]
	if _cache.has(key):
		return _cache[key]
	var body: String = P.get(name, P["bilgi"])
	var hexc := "#" + color.to_html(false)
	body = body.replace("'C'", "'" + hexc + "'")
	var op := color.a
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24'><g opacity='%s'>%s</g></svg>" % [str(snappedf(op, 0.01)), body]
	var img := Image.new()
	var scale := maxf(px * 2.0 / 24.0, 0.25)
	if img.load_svg_from_string(svg, scale) != OK:
		push_warning("simge çizilemedi: " + name)
		img = Image.create(int(px), int(px), false, Image.FORMAT_RGBA8)
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t


## Boyutu sabit simge kutusu
static func rect(name: String, px: float, color: Color) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex(name, px, color)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(px, px)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r


## Bir CanvasItem'ın _draw'ında: simgeyi verilen dikdörtgene çizer
static func draw(ci: CanvasItem, name: String, r: Rect2, color: Color) -> void:
	ci.draw_texture_rect(tex(name, maxf(r.size.x, r.size.y), color), r, false)
