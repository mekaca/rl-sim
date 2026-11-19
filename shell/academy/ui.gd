extends RefCounted
## Akademi arayüzünün renkleri, teması ve küçük yapı taşları (etiket, düğme, kart, kaydırıcı).
## Bütün ekranlar `const UI := preload("res://academy/ui.gd")` ile kullanır.

const BG := Color("0B1118")
const PANEL := Color("121B25")
const PANEL2 := Color("0F1720")
const RAISED := Color("1C2734")
const BORDER := Color("243142")
const BORDER2 := Color("2E3D50")
const TEXT := Color("E7EDF4")
const TEXT2 := Color("B6C3D2")
const MUTED := Color("8494A8")
const DIM := Color("6B7C90")
const ORANGE := Color("FB923C")
const ORANGE_L := Color("FDBA74")
const ORANGE_XL := Color("FED7AA")
const ORANGE_DARK := Color("1A0D02")
const SKY := Color("38BDF8")
const SKY_L := Color("7DD3FC")
const STAR := Color("FACC15")
const PED := Color("E879F9")
const GREEN := Color("4ADE80")
const RED := Color("F87171")
const PURPLE := Color("A78BFA")
const CONE := Color("FBBF24")

static var _font: Font
static var _bold: Font
static var _mono: Font


static func font() -> Font:
	if _font == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Avenir Next", "Helvetica Neue", "Segoe UI", "Arial", "sans-serif"])
		f.font_weight = 400
		_font = f
	return _font


static func bold() -> Font:
	if _bold == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Avenir Next", "Helvetica Neue", "Segoe UI", "Arial", "sans-serif"])
		f.font_weight = 700
		_bold = f
	return _bold


static func mono() -> Font:
	if _mono == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Menlo", "SF Mono", "Consolas", "DejaVu Sans Mono", "monospace"])
		_mono = f
	return _mono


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
	t.default_font_size = 16
	t.set_color("font_color", "Label", TEXT)
	# Paneller
	t.set_stylebox("panel", "PanelContainer", box(PANEL, BORDER, 12, 1, 16))
	t.set_type_variation("Card2", "PanelContainer")
	t.set_stylebox("panel", "Card2", box(PANEL2, BORDER, 10, 1, 12))
	t.set_type_variation("Raised", "PanelContainer")
	t.set_stylebox("panel", "Raised", box(RAISED, BORDER2, 10, 1, 12))
	t.set_type_variation("Callout", "PanelContainer")
	t.set_stylebox("panel", "Callout", box(Color("2A1A0E"), Color("4A3320"), 10, 1, 14))
	t.set_type_variation("Flat", "PanelContainer")
	t.set_stylebox("panel", "Flat", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, 0))
	# Düğmeler
	t.set_stylebox("normal", "Button", box(RAISED, BORDER2, 9, 1, 10))
	t.set_stylebox("hover", "Button", box(Color("243142"), Color("3B4A5E"), 9, 1, 10))
	t.set_stylebox("pressed", "Button", box(Color("2E3D50"), SKY, 9, 1, 10))
	t.set_stylebox("disabled", "Button", box(Color("141C26"), BORDER, 9, 1, 10))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", SKY_L)
	t.set_color("font_hover_pressed_color", "Button", SKY_L)
	t.set_color("font_disabled_color", "Button", DIM)
	t.set_type_variation("Primary", "Button")
	t.set_stylebox("normal", "Primary", box(ORANGE, Color(0, 0, 0, 0), 10, 0, 12))
	t.set_stylebox("hover", "Primary", box(ORANGE_L, Color(0, 0, 0, 0), 10, 0, 12))
	t.set_stylebox("pressed", "Primary", box(Color("F97316"), Color(0, 0, 0, 0), 10, 0, 12))
	t.set_stylebox("disabled", "Primary", box(Color("3A2A1C"), Color(0, 0, 0, 0), 10, 0, 12))
	t.set_color("font_color", "Primary", ORANGE_DARK)
	t.set_color("font_hover_color", "Primary", ORANGE_DARK)
	t.set_color("font_pressed_color", "Primary", ORANGE_DARK)
	t.set_color("font_disabled_color", "Primary", Color("8A6A4C"))
	t.set_font("font", "Primary", bold())
	t.set_type_variation("Ghost", "Button")
	t.set_stylebox("normal", "Ghost", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 8, 0, 8))
	t.set_stylebox("hover", "Ghost", box(Color("1C2734"), Color(0, 0, 0, 0), 8, 0, 8))
	t.set_stylebox("pressed", "Ghost", box(Color("1C2734"), Color(0, 0, 0, 0), 8, 0, 8))
	t.set_stylebox("disabled", "Ghost", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 8, 0, 8))
	t.set_color("font_color", "Ghost", TEXT2)
	t.set_type_variation("Toggle", "Button")
	t.set_stylebox("normal", "Toggle", box(PANEL2, BORDER2, 8, 1, 8))
	t.set_stylebox("hover", "Toggle", box(RAISED, Color("3B4A5E"), 8, 1, 8))
	t.set_stylebox("pressed", "Toggle", box(Color("10202A"), SKY, 8, 2, 8))
	t.set_stylebox("hover_pressed", "Toggle", box(Color("10202A"), SKY, 8, 2, 8))
	t.set_stylebox("disabled", "Toggle", box(Color("141C26"), BORDER, 8, 1, 8))
	t.set_color("font_color", "Toggle", TEXT2)
	t.set_color("font_pressed_color", "Toggle", SKY_L)
	t.set_color("font_hover_pressed_color", "Toggle", SKY_L)
	t.set_color("font_disabled_color", "Toggle", DIM)
	# Kaydırıcı
	var track := box(Color("243142"), Color(0, 0, 0, 0), 3, 0, 0)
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
	t.set_stylebox("normal", "TextEdit", box(Color("0A1017"), BORDER, 8, 1, 10))
	t.set_stylebox("focus", "TextEdit", box(Color("0A1017"), BORDER2, 8, 1, 10))
	t.set_stylebox("read_only", "TextEdit", box(Color("0A1017"), BORDER, 8, 1, 10))
	t.set_color("font_color", "TextEdit", TEXT2)
	t.set_color("font_readonly_color", "TextEdit", TEXT2)
	t.set_font("font", "TextEdit", mono())
	t.set_font_size("font_size", "TextEdit", 14)
	t.set_font("font", "CodeEdit", mono())
	t.set_stylebox("normal", "CodeEdit", box(Color("0A1017"), BORDER, 8, 1, 10))
	t.set_stylebox("read_only", "CodeEdit", box(Color("0A1017"), BORDER, 8, 1, 10))
	t.set_color("font_readonly_color", "CodeEdit", TEXT2)
	t.set_font_size("font_size", "CodeEdit", 14)
	# Kaydırma çubukları
	t.set_stylebox("scroll", "VScrollBar", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 4, 0, 0))
	t.set_stylebox("grabber", "VScrollBar", box(Color("2E3D50"), Color(0, 0, 0, 0), 4, 0, 4))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(Color("3B4A5E"), Color(0, 0, 0, 0), 4, 0, 4))
	t.set_stylebox("grabber_pressed", "VScrollBar", box(Color("3B4A5E"), Color(0, 0, 0, 0), 4, 0, 4))
	t.set_stylebox("panel", "TooltipPanel", box(RAISED, BORDER2, 8, 1, 8))
	t.set_color("font_color", "TooltipLabel", TEXT)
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
				col = Color("0B1118")
			col.a = a
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------ yapı taşları

static func label(text: String, size: int = 16, color: Color = TEXT, is_bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if is_bold:
		l.add_theme_font_override("font", bold())
	return l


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


static func button(text: String, kind: String = "", cb: Callable = Callable()) -> Button:
	var b := Button.new()
	b.text = text
	if kind != "":
		b.theme_type_variation = kind
	if kind == "Primary":
		b.add_theme_font_size_override("font_size", 17)
		b.custom_minimum_size.y = 46
	elif kind == "":
		b.custom_minimum_size.y = 40
	if cb.is_valid():
		b.pressed.connect(cb)
	b.focus_mode = Control.FOCUS_NONE
	return b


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


## Başlıklı kart: (kart, içerik kutusu)
static func card(title: String = "", variation: String = "", sep: int = 10) -> Array:
	var p := PanelContainer.new()
	if variation != "":
		p.theme_type_variation = variation
	var v := vbox(sep)
	p.add_child(v)
	if title != "":
		v.add_child(label(title, 13, MUTED, true))
	return [p, v]


static func stars_text(n: int, total: int = 3) -> String:
	return "★".repeat(n) + "☆".repeat(maxi(0, total - n))


## Yıldızlar: kazanılanlar sarı, diğerleri soluk
static func stars(n: int, size: int = 18, total: int = 3) -> HBoxContainer:
	var h := hbox(2)
	for i in total:
		h.add_child(label("★", size, STAR if i < n else Color("2E3D50")))
	return h


static func chip(text: String, color: Color = TEXT2, bg: Color = RAISED) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(bg, Color(0, 0, 0, 0), 14, 0, 0)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", s)
	p.add_child(label(text, 13, color))
	return p


## Sayı biçimi: Türkçe ondalık virgül
static func num(x: float, decimals: int = 1) -> String:
	var s := ("%." + str(decimals) + "f") % x
	return s.replace(".", ",")


## Etiketli kaydırıcı satırı. `fmt` değeri metne çevirir. (satır, kaydırıcı, değer etiketi)
static func slider_row(title: String, lo: float, hi: float, step: float, value: float, fmt: Callable, on_change: Callable) -> Array:
	var v := vbox(4)
	var top := hbox(8)
	var tl := label(title, 14, TEXT2)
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
	s.custom_minimum_size.y = 22
	s.value_changed.connect(_slider_changed.bind(vl, fmt, on_change))
	v.add_child(s)
	return [v, s, vl]


static func _slider_changed(x: float, vl: Label, fmt: Callable, on_change: Callable) -> void:
	vl.text = fmt.call(x)
	on_change.call(x)


## Bütçe göstergesi: "8,5 / 10" ve ince çubuk
static func meter(title: String) -> Array:
	var v := vbox(4)
	var top := hbox(8)
	var t := label(title, 13, MUTED)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	var val := label("", 15, TEXT, true)
	top.add_child(val)
	v.add_child(top)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(150, 6)
	bar.add_theme_stylebox_override("background", box(Color("243142"), Color(0, 0, 0, 0), 3, 0, 0))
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
