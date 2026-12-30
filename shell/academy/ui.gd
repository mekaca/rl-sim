extends RefCounted
## Akademi arayüzünün Atölye görünümü: mavi kâğıt zemin ve ince ızgara, camgöbeği çizgiler; turuncu
## yalnızca eylem ve puan için. Renkler, yazı tipleri, yazı ölçeği ve küçük yapı taşları (etiket, düğme,
## kart, kaydırıcı). Bütün ekranlar `const UI := preload("res://academy/ui.gd")` ile kullanır.
##
## - Yazı: Barlow (gövde) ve Barlow Condensed (başlıklar, etiketler, sayılar); oyunla gelir
##   (assets/yazitipi, SIL Open Font License). Kod için sistemin eş aralıklı yazısı.
## - Yazı ölçeği: 14 / 16 / 18 / 22 / 32 / 40. `label`, `para` ve `rich` verilen boyutu ölçeğe
##   yuvarlar; en küçük yazı 14.
## - Akademi renkleri: Sürüş pembe, Uçuş gök mavisi, Uçak deniz yeşili, Robot limon, Uzay lila
##   (yalnızca akademi rozeti, ilerleme çubuğu ve seçili kartta).

const Ikon := preload("res://academy/ikon.gd")
const Ses := preload("res://academy/ses.gd")

# Atölye renkleri (eski adlar korunur: ekranların hepsi bunları kullanır)
const BG := Color("0A1730")
const GRID := Color(0.49, 0.83, 0.99, 0.05)
const PANEL := Color(0.031, 0.071, 0.149, 0.88)
const PANEL2 := Color("0E2140")
const RAISED := Color("16305A")
const BORDER := Color("25406A")
const BORDER2 := Color("3A6EA5")
const TEXT := Color("DCEBFA")
const TEXT2 := Color("C3D9EF")
const MUTED := Color("9CC0E4")
const DIM := Color("7F9CC0")
const LINE := Color("7DD3FC")
const ORANGE := Color("FB923C")
const ORANGE_L := Color("FDBA74")
const ORANGE_XL := Color("FED7AA")
const ORANGE_DARK := Color("1A0D02")
const SKY := Color("7DD3FC")
const SKY_L := Color("BAE6FD")
const STAR := Color("FACC15")
const STAR_OFF := Color("2E4A70")
const PED := Color("E879F9")
const GREEN := Color("4ADE80")
const RED := Color("F87171")
const PURPLE := Color("C4B5FD")
const CONE := Color("FBBF24")
const TRACK := Color("1D3457")
const CODE_BG := Color("08101F")

## Akademilerin vurgu rengi ve simgesi
const ACADEMY_COLOR := {"surus": Color("FDA4AF"), "ucus": Color("7DD3FC"), "ucak": Color("5EEAD4"),
	"robot": Color("BEF264"), "uzay": Color("C4B5FD")}
const ACADEMY_ICON := {"surus": "araba", "ucus": "drone", "ucak": "ucak", "robot": "robot", "uzay": "roket"}

## Yazı ölçeği
const SIZES := [14, 16, 18, 22, 32, 40]
const FONT_DIR := "res://assets/yazitipi/"

static var _font: Font
static var _bold: Font
static var _semi: Font
static var _cond: Font
static var _display: Font
static var _caps: Font
static var _mono: Font


## Yazı boyutu ayarı (ayarlar.gd): Normal 0, Büyük 2, Çok büyük 4 punto ekler. Çarpmak yerine eklenir:
## okunması zor olan küçük yazılar başlıklardan daha çok büyür, düzen daha az taşar.
static var grow := 0


## Boyutu ölçeğe yuvarlar (≤14 → 14, ≤16 → 16, ≤19 → 18, ≤26 → 22, ≤35 → 32, üstü → 40) ve yazı boyutu
## ayarını ekler
static func sz(size: int) -> int:
	for k in [[14, 14], [16, 16], [19, 18], [26, 22], [35, 32]]:
		if size <= k[0]:
			return k[1] + grow
	return 40 + grow


## Çizimlerin içindeki yazı (harita, gösterge, grafik): yeri sabit olduğu için biraz daha az büyür
static func dz(size: int) -> int:
	return size + grow * 3 / 4


## Çizim yazısının `width` genişliğe sığan boyutu (en az 11): dar göstergelerde yazılar büyüyünce
## kırpılmasın, birbirine binmesin
static func fit(f: Font, text: String, size: int, width: float) -> int:
	var s := dz(size)
	while s > 11 and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > width:
		s -= 1
	return s


## Hedef satırlarında yıldız sütununun eni ("★★★" sığar, metinler aynı hizada başlar)
static func stars_width() -> float:
	return 50.0 + grow * 3.0


# ------------------------------------------------------------------ yazı tipleri

## Oyunla gelen yazı tipi; dosya yoksa sistemdeki benzeri. Barlow'da olmayan işaretler (★) sistemin
## yazı tipinden gelir. Bilerek yedek yazı tipi eklenmez: Godot satır yüksekliğini yedeklerin en
## büyüğüne göre hesaplar.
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


## Dar kalın: başlıklar, ana düğme, sayılar (Barlow Condensed Bold)
static func cond() -> Font:
	if _cond == null:
		_cond = _file_font("BarlowCondensed-Bold.ttf", 700, true)
	return _cond


## Büyük başlıklar (Barlow Condensed ExtraBold)
static func display() -> Font:
	if _display == null:
		_display = _file_font("BarlowCondensed-ExtraBold.ttf", 800, true)
	return _display


## Etiketler: dar, büyük harf, aralıklı (Barlow Condensed SemiBold)
static func caps() -> Font:
	if _caps == null:
		var v := FontVariation.new()
		v.base_font = _file_font("BarlowCondensed-SemiBold.ttf", 600, true)
		v.spacing_glyph = 1
		_caps = v
	return _caps


## Kod ve hizalı sayılar: sistemin eş aralıklı yazısı
static func mono() -> Font:
	if _mono == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Menlo", "SF Mono", "Cascadia Mono", "Consolas", "DejaVu Sans Mono", "monospace"])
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


## Bütün ekranların ortak teması
static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = sz(16)
	t.set_color("font_color", "Label", TEXT)
	# Paneller: yarı saydam mavi panel, bloklar (Card2) ve seçili (Raised)
	t.set_stylebox("panel", "PanelContainer", box(PANEL, BORDER, 14, 1, 16))
	t.set_type_variation("Card2", "PanelContainer")
	t.set_stylebox("panel", "Card2", box(PANEL2, BORDER2, 12, 1, 12))
	t.set_type_variation("Raised", "PanelContainer")
	t.set_stylebox("panel", "Raised", box(RAISED, BORDER2, 12, 1, 12))
	t.set_type_variation("Callout", "PanelContainer")
	t.set_stylebox("panel", "Callout", box(PANEL2, BORDER2, 12, 1, 14))
	t.set_type_variation("Flat", "PanelContainer")
	t.set_stylebox("panel", "Flat", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, 0))
	# Düğmeler: çerçeveli, seçilince koyu mavi ve camgöbeği kenar
	t.set_stylebox("normal", "Button", box(Color(0, 0, 0, 0), Color("2E5585"), 10, 1, 10))
	t.set_stylebox("hover", "Button", box(Color("10213D"), BORDER2, 10, 1, 10))
	t.set_stylebox("pressed", "Button", box(RAISED, LINE, 10, 2, 10))
	t.set_stylebox("disabled", "Button", box(Color(0, 0, 0, 0), TRACK, 10, 1, 10))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", DIM)
	t.set_font("font", "Button", semi())
	# Ana düğme: turuncu, dar kalın büyük harf
	t.set_type_variation("Primary", "Button")
	t.set_stylebox("normal", "Primary", box(ORANGE, Color(0, 0, 0, 0), 11, 0, 12))
	t.set_stylebox("hover", "Primary", box(ORANGE_L, Color(0, 0, 0, 0), 11, 0, 12))
	t.set_stylebox("pressed", "Primary", box(Color("F97316"), Color(0, 0, 0, 0), 11, 0, 12))
	t.set_stylebox("disabled", "Primary", box(Color("3A2A1C"), Color(0, 0, 0, 0), 11, 0, 12))
	t.set_color("font_color", "Primary", ORANGE_DARK)
	t.set_color("font_hover_color", "Primary", ORANGE_DARK)
	t.set_color("font_pressed_color", "Primary", ORANGE_DARK)
	t.set_color("font_disabled_color", "Primary", Color("8A6A4C"))
	t.set_font("font", "Primary", cond())
	t.set_type_variation("Ghost", "Button")
	t.set_stylebox("normal", "Ghost", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 8, 0, 8))
	t.set_stylebox("hover", "Ghost", box(Color("10213D"), Color(0, 0, 0, 0), 8, 0, 8))
	t.set_stylebox("pressed", "Ghost", box(Color("10213D"), Color(0, 0, 0, 0), 8, 0, 8))
	t.set_stylebox("disabled", "Ghost", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 8, 0, 8))
	t.set_color("font_color", "Ghost", MUTED)
	t.set_type_variation("Toggle", "Button")
	t.set_stylebox("normal", "Toggle", box(Color(0, 0, 0, 0), Color("2E5585"), 9, 1, 8))
	t.set_stylebox("hover", "Toggle", box(Color("10213D"), BORDER2, 9, 1, 8))
	t.set_stylebox("pressed", "Toggle", box(RAISED, LINE, 9, 2, 8))
	t.set_stylebox("hover_pressed", "Toggle", box(RAISED, LINE, 9, 2, 8))
	t.set_stylebox("disabled", "Toggle", box(Color(0, 0, 0, 0), TRACK, 9, 1, 8))
	t.set_color("font_color", "Toggle", MUTED)
	t.set_color("font_pressed_color", "Toggle", Color.WHITE)
	t.set_color("font_hover_pressed_color", "Toggle", Color.WHITE)
	t.set_color("font_disabled_color", "Toggle", DIM)
	# Kaydırıcı
	var track := box(TRACK, Color(0, 0, 0, 0), 3, 0, 0)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	t.set_stylebox("slider", "HSlider", track)
	var fill := box(ORANGE, Color(0, 0, 0, 0), 3, 0, 0)
	fill.content_margin_top = 3
	fill.content_margin_bottom = 3
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_icon("grabber", "HSlider", _dot(18, ORANGE_XL))
	t.set_icon("grabber_highlight", "HSlider", _dot(18, Color.WHITE))
	t.set_icon("grabber_disabled", "HSlider", _dot(18, DIM))
	# Kod ve metin kutuları
	t.set_stylebox("normal", "TextEdit", box(CODE_BG, BORDER, 10, 1, 10))
	t.set_stylebox("focus", "TextEdit", box(CODE_BG, BORDER2, 10, 1, 10))
	t.set_stylebox("read_only", "TextEdit", box(CODE_BG, BORDER, 10, 1, 10))
	t.set_color("font_color", "TextEdit", TEXT)
	t.set_color("font_readonly_color", "TextEdit", TEXT2)
	t.set_font("font", "TextEdit", mono())
	t.set_font_size("font_size", "TextEdit", sz(14))
	t.set_font("font", "CodeEdit", mono())
	t.set_stylebox("normal", "CodeEdit", box(CODE_BG, BORDER, 10, 1, 10))
	t.set_stylebox("read_only", "CodeEdit", box(CODE_BG, BORDER, 10, 1, 10))
	t.set_color("font_readonly_color", "CodeEdit", TEXT2)
	t.set_font_size("font_size", "CodeEdit", sz(14))
	t.set_stylebox("normal", "LineEdit", box(CODE_BG, Color("2E5585"), 9, 1, 10))
	t.set_stylebox("focus", "LineEdit", box(CODE_BG, LINE, 9, 1, 10))
	# Kaydırma çubukları ve ipucu kutusu
	t.set_stylebox("scroll", "VScrollBar", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 4, 0, 0))
	t.set_stylebox("grabber", "VScrollBar", box(Color("2E4A70"), Color(0, 0, 0, 0), 4, 0, 4))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(BORDER2, Color(0, 0, 0, 0), 4, 0, 4))
	t.set_stylebox("grabber_pressed", "VScrollBar", box(BORDER2, Color(0, 0, 0, 0), 4, 0, 4))
	t.set_stylebox("panel", "TooltipPanel", box(PANEL2, BORDER2, 8, 1, 10))
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_font_size("font_size", "TooltipLabel", sz(14))
	return t


static func _dot(d: int, c: Color) -> ImageTexture:
	var img := Image.create(d, d, false, Image.FORMAT_RGBA8)
	var r := d * 0.5
	for y in d:
		for x in d:
			var dist := Vector2(x + 0.5 - r, y + 0.5 - r).length()
			var a := clampf(r - dist, 0.0, 1.0)
			var col := c
			if dist > r - 2.5:
				col = BG
			col.a = a
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------ zemin

## Mavi kâğıt zemin: düz renk ve 24 birimlik ince ızgara
class Zemin extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("0A1730"))
		var c := Color(0.49, 0.83, 0.99, 0.05)
		var x := 0.0
		while x < size.x:
			draw_line(Vector2(x, 0), Vector2(x, size.y), c, 1.0)
			x += 24.0
		var y := 0.0
		while y < size.y:
			draw_line(Vector2(0, y), Vector2(size.x, y), c, 1.0)
			y += 24.0


# ------------------------------------------------------------------ yapı taşları

static func label(text: String, size: int = 16, color: Color = TEXT, is_bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", sz(size))
	l.add_theme_color_override("font_color", color)
	if is_bold:
		l.add_theme_font_override("font", bold())
	return l


## Dar başlık (Barlow Condensed)
static func title(text: String, size: int = 32, color: Color = Color.WHITE) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", display() if sz(size) >= 32 else cond())
	return l


## Etiket: dar, büyük harf, aralıklı
static func caps_label(text: String, color: Color = MUTED, size: int = 16) -> Label:
	var l := label(upper(text), size, color)
	l.add_theme_font_override("font", caps())
	return l


## Satır kaydıran paragraf
static func para(text: String, size: int = 16, color: Color = TEXT2) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 60
	return l


## Biçimli metin. `kod` işaretleri (`s.alan`) eş aralıklı yazıyla gösterilir.
static func rich(bbcode: String, size: int = 16) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.text = code_marks(bbcode)
	r.add_theme_font_size_override("normal_font_size", sz(size))
	r.add_theme_font_size_override("bold_font_size", sz(size))
	r.add_theme_font_size_override("mono_font_size", sz(size) - 1)
	r.add_theme_font_override("normal_font", font())
	r.add_theme_font_override("bold_font", bold())
	r.add_theme_font_override("mono_font", mono())
	r.add_theme_color_override("default_color", TEXT2)
	return r


## Ters tırnaklı kod parçalarını BBCode'a çevirir: `s.alan` → [code]s.alan[/code]
static func code_marks(s: String) -> String:
	if not s.contains("`"):
		return s
	var out := ""
	var parts := s.split("`")
	for i in parts.size():
		if i % 2 == 1 and i < parts.size() - 1:
			out += "[color=#BAE6FD][code]" + parts[i].replace("[", "[lb]") + "[/code][/color]"
		elif i % 2 == 1:
			out += "`" + parts[i]
		else:
			out += parts[i]
	return out


static func button(text: String, kind: String = "", cb: Callable = Callable()) -> Button:
	var b := Button.new()
	b.text = text
	if kind != "":
		b.theme_type_variation = kind
	if kind == "Primary":
		b.add_theme_font_size_override("font_size", sz(18))
		b.custom_minimum_size.y = 48
	else:
		b.add_theme_font_size_override("font_size", sz(16))
		b.custom_minimum_size.y = 44
	if cb.is_valid():
		b.pressed.connect(cb)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.mouse_entered.connect(_btn_enter.bind(b))
	b.pressed.connect(_btn_sound.bind(b, kind))
	return b


## Düğme sesleri: üstüne gelince çok kısa bir tık, basınca türüne göre ses (ses.gd)
static func _btn_enter(b: Button) -> void:
	if not b.disabled:
		Ses.play("uzerinde")


static func _btn_sound(b: Button, kind: String) -> void:
	if kind == "Primary":
		Ses.play("onay")
	elif b.text.strip_edges().begins_with("←"):
		Ses.play("geri")
	elif kind == "Toggle":
		Ses.play("secim")
	else:
		Ses.play("tik")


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
	return c


static func margin(c: Control, l: int, t: int, r: int, b: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", l)
	m.add_theme_constant_override("margin_top", t)
	m.add_theme_constant_override("margin_right", r)
	m.add_theme_constant_override("margin_bottom", b)
	m.add_child(c)
	return m


## Başlıklı kart: (kart, içerik kutusu). Başlık dar büyük harfli etikettir.
static func card(title_text: String = "", variation: String = "", sep: int = 10) -> Array:
	var p := PanelContainer.new()
	if variation != "":
		p.theme_type_variation = variation
	var v := vbox(sep)
	p.add_child(v)
	if title_text != "":
		v.add_child(caps_label(title_text))
	return [p, v]


static func stars_text(n: int, total: int = 3) -> String:
	return "★".repeat(n) + "☆".repeat(maxi(0, total - n))


## Yıldızlar: kazanılanlar sarı, diğerleri soluk
static func stars(n: int, size: int = 18, total: int = 3) -> HBoxContainer:
	var h := hbox(2)
	for i in total:
		h.add_child(label("★", size, STAR if i < n else STAR_OFF))
	return h


static func chip(text: String, color: Color = TEXT2, bg: Color = PANEL2) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(bg, BORDER2 if bg == PANEL2 else Color(0, 0, 0, 0), 14, 1, 0)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", s)
	p.add_child(label(text, 14, color))
	return p


## Simgeli etiket satırı
static func icon_label(icon: String, text: String, size: int = 16, color: Color = TEXT2, icon_color: Color = Color(0, 0, 0, 0)) -> HBoxContainer:
	var h := hbox(8)
	h.add_child(Ikon.rect(icon, sz(size) + 4, icon_color if icon_color.a > 0.0 else color))
	var l := label(text, size, color)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return h


## Sayı biçimi: Türkçe ondalık virgül
static func num(x: float, decimals: int = 1) -> String:
	var s := ("%." + str(decimals) + "f") % x
	return s.replace(".", ",")


## Etiketli kaydırıcı satırı. `fmt` değeri metne çevirir. (satır, kaydırıcı, değer etiketi)
static func slider_row(title_text: String, lo: float, hi: float, step: float, value: float, fmt: Callable, on_change: Callable) -> Array:
	var v := vbox(4)
	var top := hbox(8)
	var tl := label(title_text, 16, TEXT2)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(tl)
	var vl := label(fmt.call(value), 16, Color.WHITE)
	vl.add_theme_font_override("font", cond())
	top.add_child(vl)
	v.add_child(top)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = value
	s.focus_mode = Control.FOCUS_NONE
	s.custom_minimum_size.y = 22
	s.value_changed.connect(_slider_changed.bind(vl, fmt, on_change))
	v.add_child(s)
	return [v, s, vl]


static func _slider_changed(x: float, vl: Label, fmt: Callable, on_change: Callable) -> void:
	vl.text = fmt.call(x)
	on_change.call(x)


## Bütçe göstergesi: "8,5 / 10" ve ince çubuk
static func meter(title_text: String) -> Array:
	var v := vbox(4)
	var top := hbox(8)
	var t := label(title_text, 14, MUTED)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	var val := label("", 16, Color.WHITE)
	val.add_theme_font_override("font", cond())
	top.add_child(val)
	v.add_child(top)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(150, 6)
	bar.add_theme_stylebox_override("background", box(TRACK, Color(0, 0, 0, 0), 3, 0, 0))
	bar.add_theme_stylebox_override("fill", box(ORANGE, Color(0, 0, 0, 0), 3, 0, 0))
	v.add_child(bar)
	return [v, val, bar]


static func set_meter(m: Array, value: float, maximum: float, text: String) -> void:
	m[1].text = text
	var bar: ProgressBar = m[2]
	bar.max_value = maxf(maximum, 0.001)
	bar.value = minf(value, maximum)
	var over := value > maximum + 1e-4
	bar.add_theme_stylebox_override("fill", box(RED if over else ORANGE, Color(0, 0, 0, 0), 3, 0, 0))
	m[1].add_theme_color_override("font_color", RED if over else Color.WHITE)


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
