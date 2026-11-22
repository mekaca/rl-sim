extends RefCounted
## Akademi arayüzünün görsel dili: renkler, yazı tipleri, tema ve küçük yapı taşları (etiket, düğme,
## kart, kaydırıcı, simge, yıldız). Bütün ekranlar `const UI := preload("res://academy/ui.gd")` ile
## kullanır.
##
## Görsel dil (22 Kasım 2026):
## - Yazı: Barlow (gövde) ve Barlow Condensed (başlıklar, sayılar); oyunla gelir (assets/yazitipi,
##   OFL), her makinede aynı görünür. Bulunamazsa sistem yazı tipine düşer.
## - Vurgu rengi akademiye göre: Sürüş turuncu, Uçuş camgöbeği (`set_academy`). Ana düğme, seçili
##   seçenek, kaydırıcı ve bölüm çizgileri bu rengi alır.
## - Paneller kenarlıksız; üstte ince bir ışık çizgisi ve yumuşak gölge. 3D görünümün üstündekiler
##   yarı saydam ("Glass").
## - Ana düğme eğik (yarış oyunu dili); düğmeler fare üstüne gelince hafifçe büyür, basınca küçülür,
##   ses çıkarır (ses.gd).

const Ikon := preload("res://academy/ikon.gd")
const Ses := preload("res://academy/ses.gd")

const BG := Color("080B10")
const PANEL := Color("10161F")
const PANEL2 := Color("0B1017")
const RAISED := Color("19212C")
const BORDER := Color("1E2834")
const BORDER2 := Color("2A3644")
const TEXT := Color("EEF2F6")
const TEXT2 := Color("B4BFCC")
const MUTED := Color("8190A1")
const DIM := Color("5F6C7C")
const ORANGE := Color("FF8A3D")
const ORANGE_L := Color("FFB17A")
const ORANGE_XL := Color("FFD9BD")
const ORANGE_DARK := Color("1E0C00")
const SKY := Color("3FC8F2")
const SKY_L := Color("9EE3F8")
const SKY_DARK := Color("021720")
const STAR := Color("FFC93C")
const STAR_OFF := Color("364252")
const PED := Color("EC7BF8")
const GREEN := Color("3DD68C")
const RED := Color("FF6464")
const PURPLE := Color("A98DFF")
const CONE := Color("FFBE2E")

const FONT_DIR := "res://assets/yazitipi/"

## Akademinin vurgu rengi (set_academy)
static var accent := ORANGE
static var accent_l := ORANGE_L
static var accent_ink := ORANGE_DARK
static var academy_name := "surus"

static var _font: Font
static var _bold: Font
static var _semi: Font
static var _display: Font
static var _display_i: Font
static var _cond: Font
static var _caps: Font
static var _mono: Font


## Vurgu rengini akademiye göre seçer ("surus" ya da "ucus"). Değiştiyse doğru döner (tema yeniden kurulmalı).
static func set_academy(which: String) -> bool:
	if which == academy_name:
		return false
	academy_name = which
	if which == "ucus":
		accent = SKY
		accent_l = SKY_L
		accent_ink = SKY_DARK
	else:
		accent = ORANGE
		accent_l = ORANGE_L
		accent_ink = ORANGE_DARK
	return true


# ------------------------------------------------------------------ yazı tipleri

## Oyunla gelen yazı tipi; yoksa sistemdeki benzeri. Barlow'da olmayan işaretler (★ → ✓) sistemin
## yazı tipinden gelir. Bilerek yedek yazı tipi eklenmez: Godot satır yüksekliğini yedeklerin en
## büyüğüne göre hesaplar (Noto Sans Symbols 2 ile satırlar 1,7 kat açılıyordu).
static func _file_font(file: String, weight: int, condensed: bool) -> Font:
	var path := FONT_DIR + file
	if FileAccess.file_exists(path):
		var f := FontFile.new()
		if f.load_dynamic_font(path) == OK:
			f.hinting = TextServer.HINTING_LIGHT
			return f
	var sf := SystemFont.new()
	var names := ["Barlow Condensed", "Bahnschrift", "Arial Narrow", "Avenir Next Condensed", "Helvetica Neue", "Segoe UI", "Arial", "sans-serif"] if condensed \
		else ["Barlow", "Avenir Next", "Helvetica Neue", "Segoe UI", "Arial", "sans-serif"]
	sf.font_names = PackedStringArray(names)
	sf.font_weight = weight
	return sf


## Gövde metni (Barlow Medium)
static func font() -> Font:
	if _font == null:
		_font = _file_font("Barlow-Medium.ttf", 500, false)
	return _font


## Kalın gövde (Barlow Bold)
static func bold() -> Font:
	if _bold == null:
		_bold = _file_font("Barlow-Bold.ttf", 700, false)
	return _bold


## Yarı kalın (düğmeler)
static func semi() -> Font:
	if _semi == null:
		_semi = _file_font("Barlow-SemiBold.ttf", 600, false)
	return _semi


## Başlık (Barlow Condensed ExtraBold)
static func display() -> Font:
	if _display == null:
		_display = _file_font("BarlowCondensed-ExtraBold.ttf", 800, true)
	return _display


## Eğik başlık (logo, büyük sayılar)
static func display_italic() -> Font:
	if _display_i == null:
		_display_i = _file_font("BarlowCondensed-ExtraBoldItalic.ttf", 800, true)
	return _display_i


## Dar kalın (ana düğme, rozetler, sayılar)
static func cond() -> Font:
	if _cond == null:
		_cond = _file_font("BarlowCondensed-Bold.ttf", 700, true)
	return _cond


## Bölüm başlıkları: dar, büyük harf, aralıklı
static func caps() -> Font:
	if _caps == null:
		var v := FontVariation.new()
		v.base_font = _file_font("BarlowCondensed-SemiBold.ttf", 600, true)
		v.spacing_glyph = 1
		_caps = v
	return _caps


static func mono() -> Font:
	if _mono == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Cascadia Mono", "Consolas", "Menlo", "SF Mono", "DejaVu Sans Mono", "monospace"])
		_mono = f
	return _mono


## Türkçe büyük harf (i → İ, ı → I)
static func upper(s: String) -> String:
	return s.replace("i", "İ").replace("ı", "I").to_upper()


# ------------------------------------------------------------------ kutular

static func box(bg: Color, border: Color = Color(0, 0, 0, 0), radius: int = 10, bw: int = 1, pad: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw if border.a > 0.0 else 0)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.anti_aliasing = true
	return s


## Panel: kenarlıksız, üstte ince ışık çizgisi, isteğe bağlı gölge
static func panel_box(bg: Color, radius: int, pad: int, shadow: int = 0, highlight: float = 0.06) -> StyleBoxFlat:
	var s := box(bg, Color(0, 0, 0, 0), radius, 0, pad)
	if highlight > 0.0:
		s.border_color = Color(1, 1, 1, highlight)
		s.border_width_top = 1
	if shadow > 0:
		s.shadow_color = Color(0, 0, 0, 0.32)
		s.shadow_size = shadow
		s.shadow_offset = Vector2(0, shadow * 0.35)
	return s


## 3D görünümün üstünde bilgi bandı: yarı saydam, solda vurgu çizgisi, gölgeli
static func banner_box(pad: int = 20) -> StyleBoxFlat:
	var s := panel_box(Color(0.03, 0.045, 0.07, 0.9), 14, pad, 22, 0.08)
	s.border_color = accent
	s.border_width_left = 4
	s.border_width_top = 0
	s.content_margin_left = pad + 4
	return s


## Eğik düğme kutusu (ana düğme ve sekmeler)
static func slant_box(bg: Color, pad_x: int, pad_y: int, glow: Color = Color(0, 0, 0, 0), glow_size: int = 0) -> StyleBoxFlat:
	var s := box(bg, Color(0, 0, 0, 0), 5, 0, 0)
	s.skew = Vector2(0.16, 0)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	if glow_size > 0:
		s.shadow_color = glow
		s.shadow_size = glow_size
	return s


static func _tinted(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


## Bütün ekranların ortak teması (vurgu rengi: set_academy)
static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 16
	t.set_color("font_color", "Label", TEXT)
	t.set_constant("line_spacing", "Label", 2)
	# Paneller
	t.set_stylebox("panel", "PanelContainer", panel_box(PANEL, 16, 18, 14))
	t.set_type_variation("Card2", "PanelContainer")
	t.set_stylebox("panel", "Card2", panel_box(PANEL2, 12, 14, 0, 0.04))
	t.set_type_variation("Raised", "PanelContainer")
	t.set_stylebox("panel", "Raised", panel_box(RAISED, 12, 14, 0, 0.07))
	t.set_type_variation("Callout", "PanelContainer")
	var call := box(_tinted(accent, 0.09), Color(0, 0, 0, 0), 10, 0, 14)
	call.border_color = accent
	call.border_width_left = 3
	call.content_margin_left = 16
	t.set_stylebox("panel", "Callout", call)
	t.set_type_variation("Flat", "PanelContainer")
	t.set_stylebox("panel", "Flat", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, 0))
	t.set_type_variation("Glass", "PanelContainer")
	t.set_stylebox("panel", "Glass", panel_box(Color(0.035, 0.05, 0.075, 0.8), 18, 22, 26, 0.08))
	# Düğmeler
	var bn := panel_box(RAISED, 10, 0, 0, 0.06)
	_pad(bn, 16, 10)
	t.set_stylebox("normal", "Button", bn)
	var bh := panel_box(Color("232D3B"), 10, 0, 0, 0.09)
	_pad(bh, 16, 10)
	t.set_stylebox("hover", "Button", bh)
	var bp := panel_box(Color("2B3747"), 10, 0, 0, 0.04)
	_pad(bp, 16, 10)
	t.set_stylebox("pressed", "Button", bp)
	t.set_stylebox("hover_pressed", "Button", bp)
	var bd := panel_box(Color("121821"), 10, 0, 0, 0.0)
	_pad(bd, 16, 10)
	t.set_stylebox("disabled", "Button", bd)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_font("font", "Button", semi())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", accent_l)
	t.set_color("font_hover_pressed_color", "Button", accent_l)
	t.set_color("font_disabled_color", "Button", DIM)
	t.set_color("icon_normal_color", "Button", TEXT2)
	t.set_color("icon_hover_color", "Button", Color.WHITE)
	t.set_color("icon_pressed_color", "Button", accent_l)
	t.set_color("icon_hover_pressed_color", "Button", accent_l)
	t.set_color("icon_disabled_color", "Button", DIM)
	t.set_constant("h_separation", "Button", 8)
	t.set_constant("icon_max_width", "Button", 20)
	# Ana düğme: eğik, vurgu renginde, hafif parlayan
	t.set_type_variation("Primary", "Button")
	t.set_stylebox("normal", "Primary", slant_box(accent, 26, 11, _tinted(accent, 0.28), 12))
	t.set_stylebox("hover", "Primary", slant_box(accent_l, 26, 11, _tinted(accent, 0.45), 18))
	t.set_stylebox("pressed", "Primary", slant_box(accent.darkened(0.12), 26, 11, _tinted(accent, 0.3), 8))
	t.set_stylebox("hover_pressed", "Primary", slant_box(accent.darkened(0.12), 26, 11, _tinted(accent, 0.3), 8))
	t.set_stylebox("disabled", "Primary", slant_box(Color("2A2420") if academy_name == "surus" else Color("15262E"), 26, 11))
	t.set_color("font_color", "Primary", accent_ink)
	t.set_color("font_hover_color", "Primary", accent_ink)
	t.set_color("font_pressed_color", "Primary", accent_ink)
	t.set_color("font_hover_pressed_color", "Primary", accent_ink)
	t.set_color("font_disabled_color", "Primary", Color("6E6258") if academy_name == "surus" else Color("4A6670"))
	t.set_color("icon_normal_color", "Primary", accent_ink)
	t.set_color("icon_hover_color", "Primary", accent_ink)
	t.set_color("icon_pressed_color", "Primary", accent_ink)
	t.set_font("font", "Primary", cond())
	t.set_font_size("font_size", "Primary", 21)
	# Hayalet düğme (geri, küçük bağlantılar)
	t.set_type_variation("Ghost", "Button")
	var gn := box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 8, 0, 0)
	_pad(gn, 10, 8)
	t.set_stylebox("normal", "Ghost", gn)
	var gh := box(Color(1, 1, 1, 0.06), Color(0, 0, 0, 0), 8, 0, 0)
	_pad(gh, 10, 8)
	t.set_stylebox("hover", "Ghost", gh)
	t.set_stylebox("pressed", "Ghost", gh)
	t.set_stylebox("hover_pressed", "Ghost", gh)
	t.set_stylebox("disabled", "Ghost", gn)
	t.set_color("font_color", "Ghost", TEXT2)
	t.set_color("font_pressed_color", "Ghost", TEXT)
	t.set_color("font_hover_pressed_color", "Ghost", TEXT)
	# Seçenek düğmesi: seçiliyken vurgu renginde çerçeve ve hafif dolgu
	t.set_type_variation("Toggle", "Button")
	var tn := box(Color("121A24"), Color(0, 0, 0, 0), 9, 0, 0)
	_pad(tn, 12, 8)
	t.set_stylebox("normal", "Toggle", tn)
	var th := box(Color("1B2532"), Color(0, 0, 0, 0), 9, 0, 0)
	_pad(th, 12, 8)
	t.set_stylebox("hover", "Toggle", th)
	# Opak: 3D görünümün üstündeki seçili düğmelerde de yazı okunur
	var tp := box(Color("121A24").lerp(accent, 0.18), accent, 9, 2, 0)
	_pad(tp, 12, 8)
	t.set_stylebox("pressed", "Toggle", tp)
	t.set_stylebox("hover_pressed", "Toggle", tp)
	var tdis := box(Color("0E141C"), Color(0, 0, 0, 0), 9, 0, 0)
	_pad(tdis, 12, 8)
	t.set_stylebox("disabled", "Toggle", tdis)
	t.set_color("font_color", "Toggle", TEXT2)
	t.set_color("font_hover_color", "Toggle", TEXT)
	t.set_color("font_pressed_color", "Toggle", accent_l)
	t.set_color("font_hover_pressed_color", "Toggle", accent_l)
	t.set_color("font_disabled_color", "Toggle", DIM)
	# Sekme (akademi seçici): eğik, seçiliyken vurgu renginde alt çizgi
	t.set_type_variation("Tab", "Button")
	var tbn := slant_box(Color(1, 1, 1, 0.04), 20, 9)
	t.set_stylebox("normal", "Tab", tbn)
	t.set_stylebox("hover", "Tab", slant_box(Color(1, 1, 1, 0.09), 20, 9))
	var tbp := slant_box(_tinted(accent, 0.18), 20, 9)
	tbp.border_color = accent
	tbp.border_width_bottom = 3
	t.set_stylebox("pressed", "Tab", tbp)
	t.set_stylebox("hover_pressed", "Tab", tbp)
	t.set_stylebox("disabled", "Tab", slant_box(Color(1, 1, 1, 0.02), 20, 9))
	t.set_font("font", "Tab", cond())
	t.set_font_size("font_size", "Tab", 19)
	t.set_color("font_color", "Tab", TEXT2)
	t.set_color("font_hover_color", "Tab", TEXT)
	t.set_color("font_pressed_color", "Tab", Color.WHITE)
	t.set_color("font_hover_pressed_color", "Tab", Color.WHITE)
	t.set_color("font_disabled_color", "Tab", DIM)
	t.set_color("icon_pressed_color", "Tab", accent_l)
	t.set_color("icon_hover_pressed_color", "Tab", accent_l)
	# Kaydırıcı
	var track := box(Color("1E2835"), Color(0, 0, 0, 0), 4, 0, 0)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	t.set_stylebox("slider", "HSlider", track)
	var fill := box(accent, Color(0, 0, 0, 0), 4, 0, 0)
	fill.content_margin_top = 3
	fill.content_margin_bottom = 3
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_icon("grabber", "HSlider", _dot(20, Color("F4F7FA"), accent))
	t.set_icon("grabber_highlight", "HSlider", _dot(20, Color.WHITE, accent_l))
	t.set_icon("grabber_disabled", "HSlider", _dot(20, DIM, BORDER2))
	# İlerleme çubuğu
	t.set_stylebox("background", "ProgressBar", box(Color("1E2835"), Color(0, 0, 0, 0), 4, 0, 0))
	t.set_stylebox("fill", "ProgressBar", box(accent, Color(0, 0, 0, 0), 4, 0, 0))
	# Kod ve metin kutuları
	t.set_stylebox("normal", "TextEdit", box(Color("070B10"), BORDER, 10, 1, 12))
	t.set_stylebox("focus", "TextEdit", box(Color("070B10"), BORDER2, 10, 1, 12))
	t.set_stylebox("read_only", "TextEdit", box(Color("070B10"), BORDER, 10, 1, 12))
	t.set_color("font_color", "TextEdit", TEXT2)
	t.set_color("font_readonly_color", "TextEdit", TEXT2)
	t.set_font("font", "TextEdit", mono())
	t.set_font_size("font_size", "TextEdit", 14)
	t.set_font("font", "CodeEdit", mono())
	t.set_stylebox("normal", "CodeEdit", box(Color("070B10"), BORDER, 10, 1, 12))
	t.set_stylebox("read_only", "CodeEdit", box(Color("070B10"), BORDER, 10, 1, 12))
	t.set_color("font_readonly_color", "CodeEdit", TEXT2)
	t.set_font_size("font_size", "CodeEdit", 14)
	# Kaydırma çubukları: ince
	for sb in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", sb, box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 4, 0, 0))
		t.set_stylebox("grabber", sb, box(Color(1, 1, 1, 0.12), Color(0, 0, 0, 0), 4, 0, 3))
		t.set_stylebox("grabber_highlight", sb, box(Color(1, 1, 1, 0.2), Color(0, 0, 0, 0), 4, 0, 3))
		t.set_stylebox("grabber_pressed", sb, box(_tinted(accent, 0.6), Color(0, 0, 0, 0), 4, 0, 3))
	t.set_stylebox("panel", "TooltipPanel", panel_box(Color("161E29"), 10, 10, 10, 0.08))
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_font_size("font_size", "TooltipLabel", 14)
	return t


static func _pad(s: StyleBoxFlat, x: int, y: int) -> void:
	s.content_margin_left = x
	s.content_margin_right = x
	s.content_margin_top = y
	s.content_margin_bottom = y


## Kaydırıcı tutamağı: dolu daire, renkli halka
static func _dot(d: int, c: Color, ring: Color = Color("0B1118")) -> ImageTexture:
	var img := Image.create(d, d, false, Image.FORMAT_RGBA8)
	var r := d * 0.5
	for y in d:
		for x in d:
			var dist := Vector2(x + 0.5 - r, y + 0.5 - r).length()
			var a := clampf(r - dist, 0.0, 1.0)
			var col := c
			if dist > r - 3.0:
				col = ring
			col.a = a
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------ yapı taşları

## Etiket. Büyük kalın etiketler (22 ve üstü) başlık yazı tipiyle çizilir.
static func label(text: String, size: int = 16, color: Color = TEXT, is_bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if is_bold:
		l.add_theme_font_override("font", display() if size >= 22 else bold())
	return l


## Büyük başlık (Barlow Condensed ExtraBold); `caps`: büyük harfle
static func title(text: String, size: int = 40, color: Color = TEXT, caps_on: bool = false) -> Label:
	var l := Label.new()
	l.text = upper(text) if caps_on else text
	l.add_theme_font_override("font", display())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## Başlığın üstündeki küçük satır (vurgu renginde, aralıklı büyük harf)
static func kicker(text: String, size: int = 15) -> Label:
	var l := Label.new()
	l.text = upper(text)
	l.add_theme_font_override("font", caps())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", accent_l)
	return l


## Hedef satırının yıldızları (k tane, sabit genişlikte)
static func goal_stars(k: int, size: float = 16.0) -> HBoxContainer:
	var st := hbox(1)
	st.custom_minimum_size.x = 58
	for s in k:
		st.add_child(Ikon.rect("yildiz", size, STAR))
	return st


## Bölüm başlığı: vurgu renginde kısa çizgi + aralıklı büyük harf
static func section(text: String, color: Color = Color("93A2B4")) -> HBoxContainer:
	var h := hbox(9)
	var bar := ColorRect.new()
	bar.color = accent
	bar.custom_minimum_size = Vector2(3, 14)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(bar)
	var l := Label.new()
	l.text = upper(text)
	l.add_theme_font_override("font", caps())
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", color)
	h.add_child(l)
	return h


## Satır kaydıran paragraf
static func para(text: String, size: int = 15, color: Color = TEXT2) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 60
	return l


static func rich(bbcode: String, size: int = 15) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.text = bbcode
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.add_theme_font_override("normal_font", font())
	r.add_theme_font_override("bold_font", bold())
	r.add_theme_color_override("default_color", TEXT2)
	return r


## Düğme. `kind`: "" (sıradan), "Primary", "Ghost", "Toggle", "Tab". Üstüne gelince hafifçe büyür,
## basınca küçülür ve ses çıkarır.
static func button(text: String, kind: String = "", cb: Callable = Callable()) -> Button:
	var b := Button.new()
	b.text = text
	if kind != "":
		b.theme_type_variation = kind
	if kind == "Primary":
		b.custom_minimum_size.y = 50
	elif kind == "":
		b.custom_minimum_size.y = 42
	if cb.is_valid():
		b.pressed.connect(cb)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_juice(b, kind)
	return b


## Simgeli düğme (simge beyaz çizilir, temadaki renklerle boyanır)
static func icon_button(text: String, icon: String, kind: String = "", cb: Callable = Callable()) -> Button:
	var b := button(text, kind, cb)
	b.icon = Ikon.tex(icon, 20, Color.WHITE)
	b.expand_icon = false
	return b


## Düğmenin canlılığı: üstüne gelince büyüme ve ses, basınca ses
static func _juice(b: Button, kind: String) -> void:
	var grow := 1.035 if kind == "Primary" else (1.02 if kind == "" or kind == "Tab" else 1.0)
	b.resized.connect(_btn_resized.bind(b))
	b.mouse_entered.connect(_btn_enter.bind(b, grow))
	b.mouse_exited.connect(_btn_exit.bind(b, grow))
	b.button_down.connect(_btn_down.bind(b, grow))
	b.button_up.connect(_btn_up.bind(b, grow))
	b.pressed.connect(_btn_sound.bind(b, kind))
	b.gui_input.connect(_btn_input.bind(b))


static func _btn_resized(b: Button) -> void:
	b.pivot_offset = b.size * 0.5


static func _btn_enter(b: Button, grow: float) -> void:
	if b.disabled:
		return
	Ses.play("uzerinde")
	if grow > 1.0:
		_scale_to(b, grow)


static func _btn_exit(b: Button, grow: float) -> void:
	if grow > 1.0:
		_scale_to(b, 1.0)


static func _btn_down(b: Button, grow: float) -> void:
	if grow > 1.0 and not b.disabled:
		_scale_to(b, 0.97)


static func _btn_up(b: Button, grow: float) -> void:
	if grow > 1.0:
		_scale_to(b, grow if b.is_hovered() else 1.0)


static func _btn_sound(b: Button, kind: String) -> void:
	var t := String(b.text).strip_edges()
	if kind == "Primary":
		Ses.play("onay")
	elif t.begins_with("←") or kind == "Ghost":
		Ses.play("geri")
	elif kind == "Toggle" or kind == "Tab":
		Ses.play("secim")
	else:
		Ses.play("tik")


static func _btn_input(ev: InputEvent, b: Button) -> void:
	if b.disabled and ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		Ses.play("hata")


static func _scale_to(c: Control, s: float) -> void:
	if not c.is_inside_tree():
		return
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2(s, s), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func vbox(sep: int = 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func hbox(sep: int = 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func margin(c: Control, l: int, t: int, r: int, b: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", l)
	m.add_theme_constant_override("margin_top", t)
	m.add_theme_constant_override("margin_right", r)
	m.add_theme_constant_override("margin_bottom", b)
	m.add_child(c)
	return m


## Başlıklı kart: (kart, içerik kutusu). Başlık vurgu çizgili bölüm başlığı olarak çizilir.
static func card(title_text: String = "", variation: String = "", sep: int = 10) -> Array:
	var p := PanelContainer.new()
	if variation != "":
		p.theme_type_variation = variation
	var v := vbox(sep)
	p.add_child(v)
	if title_text != "":
		v.add_child(section(title_text))
	return [p, v]


## 3D görünümün üstünde yarı saydam panel
static func glass(sep: int = 10) -> Array:
	var p := PanelContainer.new()
	p.theme_type_variation = "Glass"
	var v := vbox(sep)
	p.add_child(v)
	return [p, v]


static func stars_text(n: int, total: int = 3) -> String:
	return "★".repeat(n) + "☆".repeat(maxi(0, total - n))


## Yıldızlar: kazanılanlar altın, diğerleri soluk (vektör simge)
static func stars(n: int, size: int = 18, total: int = 3) -> HBoxContainer:
	var h := hbox(maxi(1, size / 8))
	for i in total:
		h.add_child(Ikon.rect("yildiz", size * 1.1, STAR if i < n else STAR_OFF))
	return h


## Simge
static func icon(name: String, size: float = 20.0, color: Color = TEXT2) -> TextureRect:
	return Ikon.rect(name, size, color)


## Simge + yazı
static func icon_label(name: String, text: String, size: int = 15, color: Color = TEXT2, icon_color: Color = Color(0, 0, 0, 0)) -> HBoxContainer:
	var h := hbox(7)
	h.add_child(Ikon.rect(name, size * 1.15, icon_color if icon_color.a > 0.0 else color))
	var l := label(text, size, color)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	return h


## Küçük gösterge: simge, büyük değer, altında açıklama
static func stat(name: String, value: String, caption: String, color: Color = TEXT) -> HBoxContainer:
	var h := hbox(10)
	var ic := Ikon.rect(name, 22, accent)
	h.add_child(ic)
	var v := vbox(-2)
	var vl := Label.new()
	vl.text = value
	vl.add_theme_font_override("font", cond())
	vl.add_theme_font_size_override("font_size", 22)
	vl.add_theme_color_override("font_color", color)
	v.add_child(vl)
	v.add_child(label(caption, 12, MUTED))
	h.add_child(v)
	return h


static func chip(text: String, color: Color = TEXT2, bg: Color = RAISED) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(bg, Color(0, 0, 0, 0), 7, 0, 0)
	s.content_margin_left = 11
	s.content_margin_right = 11
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", s)
	var l := label(text, 14, color)
	l.add_theme_font_override("font", semi())
	p.add_child(l)
	return p


## Simgeli rozet
static func badge(icon_name: String, text: String, color: Color, bg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(bg, Color(0, 0, 0, 0), 7, 0, 0)
	s.content_margin_left = 9
	s.content_margin_right = 12
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", s)
	var h := hbox(6)
	h.add_child(Ikon.rect(icon_name, 15, color))
	var l := label(text, 14, color)
	l.add_theme_font_override("font", semi())
	h.add_child(l)
	p.add_child(h)
	return p


## Sayı biçimi: Türkçe ondalık virgül
static func num(x: float, decimals: int = 1) -> String:
	var s := ("%." + str(decimals) + "f") % x
	return s.replace(".", ",")


## Etiketli kaydırıcı satırı. `fmt` değeri metne çevirir. (satır, kaydırıcı, değer etiketi)
static func slider_row(title_text: String, lo: float, hi: float, step: float, value: float, fmt: Callable, on_change: Callable) -> Array:
	var v := vbox(4)
	var top := hbox(8)
	var tl := label(title_text, 14, TEXT2)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(tl)
	var vl := label(fmt.call(value), 15, TEXT, true)
	top.add_child(vl)
	v.add_child(top)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = value
	s.focus_mode = Control.FOCUS_NONE
	s.custom_minimum_size.y = 24
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	s.value_changed.connect(_slider_changed.bind(vl, fmt, on_change))
	v.add_child(s)
	return [v, s, vl]


static func _slider_changed(x: float, vl: Label, fmt: Callable, on_change: Callable) -> void:
	vl.text = fmt.call(x)
	on_change.call(x)


## Bütçe göstergesi: "8,5 / 10" ve ince çubuk
static func meter(title_text: String) -> Array:
	var v := vbox(5)
	var top := hbox(8)
	var t := label(title_text, 13, MUTED)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	var val := label("", 15, TEXT, true)
	top.add_child(val)
	v.add_child(top)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(150, 7)
	bar.add_theme_stylebox_override("background", box(Color("1E2835"), Color(0, 0, 0, 0), 4, 0, 0))
	bar.add_theme_stylebox_override("fill", box(accent, Color(0, 0, 0, 0), 4, 0, 0))
	v.add_child(bar)
	return [v, val, bar]


static func set_meter(m: Array, value: float, maximum: float, text: String) -> void:
	m[1].text = text
	var bar: ProgressBar = m[2]
	bar.max_value = maxf(maximum, 0.001)
	bar.value = minf(value, maximum)
	var over := value > maximum + 1e-4
	bar.add_theme_stylebox_override("fill", box(RED if over else accent, Color(0, 0, 0, 0), 4, 0, 0))
	m[1].add_theme_color_override("font_color", RED if over else TEXT)


## Bir denetimi üst katmana iliştirir; boyutu içeriğinden gelir. preset: "top_right",
## "center_bottom", "center".
static func pin(c: Control, where: String, mx: float = 14.0, my: float = 14.0) -> void:
	match where:
		"top_right":
			c.anchor_left = 1.0
			c.anchor_right = 1.0
			c.anchor_top = 0.0
			c.anchor_bottom = 0.0
			c.offset_left = -mx
			c.offset_right = -mx
			c.offset_top = my
			c.offset_bottom = my
			c.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			c.grow_vertical = Control.GROW_DIRECTION_END
		"center_bottom":
			c.anchor_left = 0.5
			c.anchor_right = 0.5
			c.anchor_top = 1.0
			c.anchor_bottom = 1.0
			c.offset_left = 0.0
			c.offset_right = 0.0
			c.offset_top = -my
			c.offset_bottom = -my
			c.grow_horizontal = Control.GROW_DIRECTION_BOTH
			c.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_:
			c.anchor_left = 0.5
			c.anchor_right = 0.5
			c.anchor_top = 0.5
			c.anchor_bottom = 0.5
			c.offset_left = 0.0
			c.offset_right = 0.0
			c.offset_top = 0.0
			c.offset_bottom = 0.0
			c.grow_horizontal = Control.GROW_DIRECTION_BOTH
			c.grow_vertical = Control.GROW_DIRECTION_BOTH


## Ekranın arka planı: koyu, ortası hafif aydınlık, köşelere doğru kararan degrade; üst köşede
## vurgu renginde çok hafif bir ışık
static func backdrop() -> Control:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base := ColorRect.new()
	base.color = BG
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(base)
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for spec in [[Vector2(0.5, 0.0), Vector2(1.15, 1.25), Color("131C29"), 1.0], [Vector2(0.0, 0.0), Vector2(0.55, 0.7), _tinted(accent, 0.07), 1.0]]:
		var g := Gradient.new()
		g.set_color(0, spec[2])
		g.set_color(1, Color(spec[2].r, spec[2].g, spec[2].b, 0.0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = spec[0]
		gt.fill_to = spec[1]
		gt.width = 256
		gt.height = 256
		var tr := TextureRect.new()
		tr.texture = gt
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(tr)
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return root


## Kenardan içeri kararan degrade (3D görünümün üstünde yazı okunsun diye). `side`: "left",
## "bottom", "top"; `reach`: ekranın ne kadarı (0–1)
static func shade(side: String, reach: float, alpha: float) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, Color(BG.r, BG.g, BG.b, alpha))
	g.set_color(1, Color(BG.r, BG.g, BG.b, 0.0))
	g.add_point(0.45, Color(BG.r, BG.g, BG.b, alpha * 0.62))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 64
	gt.height = 64
	match side:
		"left":
			gt.fill_from = Vector2(0, 0.5)
			gt.fill_to = Vector2(1, 0.5)
		"bottom":
			gt.fill_from = Vector2(0.5, 1)
			gt.fill_to = Vector2(0.5, 0)
		_:
			gt.fill_from = Vector2(0.5, 0)
			gt.fill_to = Vector2(0.5, 1)
	var tr := TextureRect.new()
	tr.texture = gt
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	match side:
		"left":
			tr.anchor_left = 0.0
			tr.anchor_right = reach
			tr.anchor_top = 0.0
			tr.anchor_bottom = 1.0
		"bottom":
			tr.anchor_left = 0.0
			tr.anchor_right = 1.0
			tr.anchor_top = 1.0 - reach
			tr.anchor_bottom = 1.0
		_:
			tr.anchor_left = 0.0
			tr.anchor_right = 1.0
			tr.anchor_top = 0.0
			tr.anchor_bottom = reach
	tr.offset_left = 0
	tr.offset_right = 0
	tr.offset_top = 0
	tr.offset_bottom = 0
	return tr


## Garaj kurulumunu çekirdeğe gidecek JSON'a çevirir (JSON'dan gelen sayılar ondalıklıdır;
## tam sayı alanlarını tam sayıya çeviririz).
static func setup_to_json(setup: Dictionary) -> String:
	var s := setup.duplicate(true)
	s["lidar"]["rays"] = int(s["lidar"]["rays"])
	s["brain"]["layers"] = int(s["brain"]["layers"])
	s["brain"]["neurons"] = int(s["brain"]["neurons"])
	s["population"] = int(s["population"])
	var cam = s.get("camera", null)
	s["camera"] = null if cam == null else int(cam)
	if not s.has("params") or not s["params"] is Dictionary:
		s["params"] = {}
	return JSON.stringify(s)


## Bitiş nedenlerinin Türkçe adları (çekirdekteki kodlarla aynı sıra)
const END_CODES := ["running", "wall", "stuck", "timeout", "wrong_way", "program", "obstacle", "pedestrian", "pedestrian_danger"]
const END_TEXT := {
	"running": "sürüyor", "lap": "tur tamamlandı", "wall": "kenara çarptı", "obstacle": "engele çarptı",
	"pedestrian": "yayaya çarptı", "pedestrian_danger": "yayanın yakınından hızla geçti",
	"stuck": "takıldı", "timeout": "süre doldu", "wrong_way": "ters yöne gitti", "program": "ödül programı bitirdi",
}


static func end_text(id: String) -> String:
	return END_TEXT.get(id, id)
