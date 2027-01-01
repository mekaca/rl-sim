extends RefCounted
## Atölye eğitim ve sınav ekranlarının ortak çerçevesi (beş akademi de kullanır):
## - üstte seviye çubuğu (ust_cubuk.gd);
## - solda 3B görünüm: köşe çizgileri, izlenen ajanın bilgisi, kamera düğmeleri; altında altyazı olarak
##   anlatıcının son sözü ("Geçmiş" bütün satırları açar); onun altında öğrenme eğrisi ve en altta tur
##   sayacı, hız düğmeleri, "Hızlı ileri" ve "Sınava geç";
## - sağda eğitimde canlı şema: Sensörler → Beyin → Motorlar → Hakem, hakemden beyne turuncu "puan" oku.
##   Bloklara akademi kendi göstergelerini koyar;
## - sağda sınavda hakem kaydı: üç hedefin canlı durumu, olaylar ve göstergeler.
##
## Kullanım: `var c := Egitim.build(self, app, {...})`, sonra `c.set_view(view)`, `c.block("sensors", …)`.

const UI := preload("res://academy/ui.gd")
const Ayarlar := preload("res://academy/ayarlar.gd")
const UstCubuk := preload("res://academy/ust_cubuk.gd")
const Ses := preload("res://academy/ses.gd")

const GLASS := Color(0.027, 0.063, 0.133, 0.88)
const EDGE := Color(0.49, 0.83, 0.99, 0.3)
## Görünümün üstündeki kutuların kenara uzaklığı
const INSET := 24.0


static func glass(pad: int = 10, border: Color = EDGE, bw: int = 1) -> StyleBoxFlat:
	return UI.box(GLASS, border, 9, bw, pad)


## Çerçevenin parçaları. Ekran bunları doldurur.
class Cerceve extends RefCounted:
	var mode := "train"
	## 3B görünüm ve üstündekiler
	var stack: Control
	var tools: HBoxContainer
	var sel_label: Label
	var sel_info: Label
	var _info_split := false
	var banner: PanelContainer
	var banner_title: Label
	var banner_text: Label
	var ff_panel: PanelContainer
	var ff_label: Label
	var ff_bar: ProgressBar
	var ff_note: Label
	## Altyazı (anlatıcının son sözü) ve geçmişi
	var subtitle: RichTextLabel
	var history: PanelContainer
	var narrator: RichTextLabel
	## Öğrenme eğrisi
	var chart_box: VBoxContainer
	var chart_title: Label
	var chart_stat: Label
	var legend: HFlowContainer
	var _legend_items: Array = []
	## Alt çubuk
	var controls: HBoxContainer
	var round_label: Label
	var round_bar: ProgressBar
	var time_label: Label
	var speed_buttons: Array = []
	## Sağ sütun
	var right: VBoxContainer
	var watch_label: Label
	var lane: PuanYolu
	var hakem: HakemKaydi
	var _blocks: VBoxContainer
	var _notes := {}

	## 3B görünümü katmanların en altına koyar
	func set_view(v: Control) -> void:
		stack.add_child(v)
		stack.move_child(v, 0)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	## Anlatıcının satırları: altyazıda sonuncusu, geçmişte son 40'ı
	func say(lines: Array) -> void:
		if narrator == null or lines.is_empty():
			return
		narrator.text = "\n".join(PackedStringArray(lines.slice(maxi(0, lines.size() - 40))))
		subtitle.text = String(lines[lines.size() - 1])

	## Biten turun özeti öğrenme eğrisinin başlığında (canlı eğitimde kısa bir sesle)
	func round_done(text: String, sound: bool = true) -> void:
		if chart_stat != null:
			chart_stat.text = text
		if sound:
			Ses.play("nesil")

	## Tur ya da süre sayacı
	func progress(text: String, value: float, maximum: float, note: String = "", warn: bool = false) -> void:
		round_label.text = text
		time_label.add_theme_color_override("font_color", UI.RED if warn else UI.MUTED)
		round_bar.max_value = maxf(maximum, 0.001)
		round_bar.value = clampf(value, 0.0, maximum)
		time_label.text = note
		time_label.visible = note != ""

	## Grafiğin renk açıklaması: [[renk, metin, "cizgi"?], …]; yeniden çağrılınca öncekinin yerini alır
	func set_legend(items: Array) -> void:
		if items == _legend_items:
			return
		_legend_items = items
		for c in legend.get_children():
			legend.remove_child(c)
			c.queue_free()
		for it in items:
			var h := UI.hbox(6)
			var sw := ColorRect.new()
			sw.color = it[0]
			sw.custom_minimum_size = Vector2(14, 3) if it.size() > 2 and String(it[2]) == "cizgi" else Vector2(10, 10)
			sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(sw)
			h.add_child(UI.label(String(it[1]), 14, UI.MUTED))
			legend.add_child(h)

	## İzlenenin bilgisi. Kamera düğmelerinin altına girecekse " · " yerinden iki satıra bölünür; bir kez
	## bölündü mü öyle kalır (sayılar değişirken kutu büyüyüp küçülmesin).
	func info(text: String) -> void:
		if not _info_split and stack.size.x > 300.0:
			var room := stack.size.x - tools.size.x - INSET * 2.0 - 28.0
			for l in text.split("\n"):
				if UI.font().get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.sz(14)).x > room:
					_info_split = true
		if _info_split:
			var out := PackedStringArray()
			for l in text.split("\n"):
				var parts := l.split(" · ")
				var k := ceili(parts.size() * 0.5)
				out.append(" · ".join(parts.slice(0, k)))
				if k < parts.size():
					out.append(" · ".join(parts.slice(k)))
			text = "\n".join(out)
		if sel_info.text != text:
			sel_info.text = text

	## Canlı şemaya blok ekler; bir önceki bloktan `arrow` yazılı okla gelir. Dönüş: içerik kutusu.
	## `key`: "sensors", "brain", "motors" ya da "reward" (turuncu)
	func block(key: String, title: String, arrow: String = "") -> VBoxContainer:
		if _blocks.get_child_count() > 0 and mode == "exam":
			var gap := Control.new()
			gap.custom_minimum_size.y = 10
			_blocks.add_child(gap)
		elif _blocks.get_child_count() > 0:
			var ok := Ok.new()
			ok.text = arrow
			_blocks.add_child(ok)
		var p := PanelContainer.new()
		var sb := UI.box(UI.PANEL2, UI.BORDER2, 12, 1, 12)
		if key == "reward":
			sb.border_color = UI.ORANGE
			sb.set_border_width_all(2)
			sb.shadow_color = Color(0.98, 0.57, 0.24, 0.16)
			sb.shadow_size = 5
			p.size_flags_vertical = Control.SIZE_EXPAND_FILL
		# Büyük yazıda dört blok pencereye sığsın: satırlar büyür, kenar boşluğu daralır
		sb.content_margin_top -= UI.grow
		sb.content_margin_bottom -= UI.grow
		p.add_theme_stylebox_override("panel", sb)
		var v := UI.vbox(6 - UI.grow / 2)
		p.add_child(v)
		var h := UI.hbox(10)
		h.add_child(UI.caps_label(title, UI.ORANGE_L if key == "reward" else UI.MUTED, 14))
		h.add_child(UI.spacer())
		var note := UI.label("", 14, UI.ORANGE_L if key == "reward" else UI.TEXT)
		note.add_theme_font_override("font", UI.semi())
		h.add_child(note)
		v.add_child(h)
		_notes[key] = note
		_blocks.add_child(p)
		if lane != null:
			lane.blocks[key] = p
			p.resized.connect(lane.queue_redraw)
			p.item_rect_changed.connect(lane.queue_redraw)
		return v

	## Bloğun başlığının sağındaki kısa not (ör. "σ 0,64")
	func note(key: String, text: String, tip: String = "") -> void:
		var l: Label = _notes.get(key, null)
		if l == null:
			return
		l.text = text
		if tip != "":
			l.tooltip_text = tip
			l.mouse_filter = Control.MOUSE_FILTER_PASS


# ------------------------------------------------------------------ kurulum

## `o`: mode ("train", "exam", "manual"), back: Callable, back_text, speeds: [[hız, ad], …],
## set_speed: Callable(i), watch: [önceki, öndekini izle, sonraki] (Callable; yalnızca eğitim),
## curve: öğrenme eğrisinin başlığı, exam_note: sınavda altyazı
static func build(screen: Control, app, o: Dictionary) -> Cerceve:
	var c := Cerceve.new()
	c.mode = String(o.get("mode", "train"))
	var root := UI.vbox(0)
	screen.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(UstCubuk.level_bar(app, app.level_id, {"train": "training", "exam": "exam"}.get(c.mode, "")))
	var body := UI.hbox(22)
	var m := UI.margin(body, 28, 18, 28, 18)
	m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(m)
	var left := UI.vbox(12)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.95
	body.add_child(left)
	_view_frame(c, left, o)
	if c.mode == "train":
		_curve(c, left, String(o.get("curve", "Öğrenme eğrisi")))
	_control_bar(c, left, o)

	# ---------------------------------------------------------------- sağ sütun
	var p := PanelContainer.new()
	p.custom_minimum_size.x = 480
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", UI.box(Color(0.031, 0.071, 0.149, 0.6), Color(0.49, 0.83, 0.99, 0.28), 16, 1, 16))
	body.add_child(p)
	c.right = UI.vbox(10)
	p.add_child(c.right)
	if c.mode == "exam":
		c.hakem = HakemKaydi.new()
		c.hakem.build(app.level_def(app.level_id))
		var col := UI.vbox(10)
		_scroll(c.right, col)
		col.add_child(c.hakem)
		# Olay listesi kalan yeri alır, göstergeler altta durur
		c.hakem.size_flags_vertical = Control.SIZE_EXPAND_FILL
		c._blocks = UI.vbox(0)
		col.add_child(c._blocks)
		return c
	var h := UI.hbox(10)
	h.add_child(UI.caps_label("Canlı şema" if c.mode == "train" else "Şema: beyin sensin"))
	h.add_child(UI.spacer())
	c.watch_label = UI.label("", 14, UI.ORANGE_L)
	c.watch_label.add_theme_font_override("font", UI.semi())
	h.add_child(c.watch_label)
	c.right.add_child(h)
	var row := UI.hbox(0)
	_scroll(c.right, row)
	c._blocks = UI.vbox(0)
	c._blocks.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(c._blocks)
	if c.mode == "train":
		c.lane = PuanYolu.new()
		row.add_child(c.lane)
	return c


## Sağ sütunun içeriği pencereye sığmazsa (büyük yazı) kendi içinde kayar, alt çubuğu ekranın dışına itmez
static func _scroll(parent: Control, content: Control) -> void:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(sc)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(content)
	# Sığdığında kırpma yok: hakem bloğunun ışıması kenarda kesilmesin
	var clip := func() -> void: sc.clip_contents = content.get_combined_minimum_size().y > sc.size.y + 0.5
	sc.resized.connect(clip)
	content.minimum_size_changed.connect(clip)


## 3B görünümün çerçevesi ve üstündeki katmanlar
static func _view_frame(c: Cerceve, left: VBoxContainer, o: Dictionary) -> void:
	var vp := PanelContainer.new()
	vp.add_theme_stylebox_override("panel", UI.box(UI.CODE_BG, Color(0.49, 0.83, 0.99, 0.35), 12, 1, 0))
	vp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(vp)
	c.stack = Control.new()
	c.stack.clip_contents = true
	c.stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vp.add_child(c.stack)
	var k := Kose.new()
	c.stack.add_child(k)
	k.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var info := PanelContainer.new()
	info.add_theme_stylebox_override("panel", glass(10))
	info.position = Vector2(INSET, INSET)
	var iv := UI.vbox(0)
	c.sel_label = UI.label("Hazırlanıyor…", 16, UI.ORANGE_L)
	c.sel_label.add_theme_font_override("font", UI.bold())
	iv.add_child(c.sel_label)
	c.sel_info = UI.label("", 14, UI.TEXT)
	iv.add_child(c.sel_info)
	info.add_child(iv)
	c.stack.add_child(info)

	c.tools = UI.hbox(6)
	var watch: Array = o.get("watch", [])
	if c.mode == "train" and watch.size() == 3:
		c.tools.add_child(view_button("◀", watch[0]))
		var fl := view_button("Öndekini izle", watch[1], true)
		fl.button_pressed = true
		c.tools.add_child(fl)
		c.tools.add_child(view_button("▶", watch[2]))
	c.stack.add_child(c.tools)
	UI.pin(c.tools, "top_right", INSET, INSET)

	# Altta: hızlı ileri, bant, geçmiş ve altyazı üst üste; hangisi görünürse ötekiler yukarı kayar
	var low := UI.vbox(10)
	low.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.stack.add_child(low)
	low.anchor_right = 1.0
	low.anchor_top = 1.0
	low.anchor_bottom = 1.0
	low.offset_left = INSET
	low.offset_right = -INSET
	low.offset_top = -INSET
	low.offset_bottom = -INSET
	low.grow_vertical = Control.GROW_DIRECTION_BEGIN

	c.ff_panel = PanelContainer.new()
	c.ff_panel.add_theme_stylebox_override("panel", glass(16))
	c.ff_panel.custom_minimum_size.x = 380
	c.ff_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	c.ff_panel.visible = false
	var fv := UI.vbox(8)
	c.ff_label = UI.label("", 18, Color.WHITE, true)
	fv.add_child(c.ff_label)
	c.ff_bar = thin_bar(UI.ORANGE, 8)
	fv.add_child(c.ff_bar)
	c.ff_note = UI.para("", 14, UI.MUTED)
	fv.add_child(c.ff_note)
	c.ff_panel.add_child(fv)
	low.add_child(c.ff_panel)

	c.banner = PanelContainer.new()
	c.banner.add_theme_stylebox_override("panel", glass(16, UI.ORANGE, 2))
	c.banner.custom_minimum_size.x = 620
	c.banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.banner.visible = false
	var bv := UI.vbox(4)
	c.banner_title = UI.title("", 22, UI.ORANGE_L)
	bv.add_child(c.banner_title)
	c.banner_text = UI.para("", 16, UI.TEXT)
	bv.add_child(c.banner_text)
	c.banner.add_child(bv)
	low.add_child(c.banner)
	if c.mode == "manual":
		return

	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", glass(10))
	var sh := UI.hbox(14)
	strip.add_child(sh)
	var cl := UI.caps_label("Anlatıcı" if c.mode == "train" else "Sınavda", UI.MUTED if c.mode == "train" else UI.ORANGE_L, 14)
	cl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sh.add_child(cl)
	c.subtitle = UI.rich(String(o.get("exam_note", "")) if c.mode == "exam" else "İlk turun sonunda anlatıcı ne gördüğünü söyleyecek.", 16)
	c.subtitle.add_theme_color_override("default_color", Color.WHITE)
	c.subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.subtitle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sh.add_child(c.subtitle)
	if c.mode == "train":
		c.history = PanelContainer.new()
		c.history.add_theme_stylebox_override("panel", glass(12))
		c.history.custom_minimum_size.y = 230
		c.history.visible = false
		c.narrator = UI.rich("", 16)
		c.narrator.fit_content = false
		c.narrator.scroll_active = true
		c.narrator.scroll_following = true
		c.history.add_child(c.narrator)
		low.add_child(c.history)
		var hb := UI.button("Geçmiş  ▴", "Ghost")
		hb.custom_minimum_size.y = 32
		hb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.tooltip_text = "Anlatıcının bütün satırları"
		var hist := c.history
		hb.pressed.connect(func() -> void:
			hist.visible = not hist.visible
			hb.text = "Geçmiş  ▾" if hist.visible else "Geçmiş  ▴")
		sh.add_child(hb)
		strip.visible = Ayarlar.narrator
	low.add_child(strip)


## Öğrenme eğrisi: başlık, son turun özeti, grafik (ekran ekler) ve açıklama
static func _curve(c: Cerceve, left: VBoxContainer, title: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(UI.PANEL, UI.BORDER, 12, 1, 12))
	p.custom_minimum_size.y = 190
	left.add_child(p)
	c.chart_box = UI.vbox(6)
	p.add_child(c.chart_box)
	var h := UI.hbox(16)
	c.chart_title = UI.caps_label(title, UI.MUTED, 14)
	h.add_child(c.chart_title)
	c.chart_stat = UI.label("", 14, UI.TEXT)
	c.chart_stat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.chart_stat.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	c.chart_stat.add_theme_font_override("font", UI.semi())
	c.chart_stat.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(c.chart_stat)
	c.chart_box.add_child(h)
	c.legend = HFlowContainer.new()
	c.legend.add_theme_constant_override("h_separation", 18)
	c.legend.add_theme_constant_override("v_separation", 0)
	c.chart_box.add_child(c.legend)


## Grafiği eğrinin başlığı ile açıklaması arasına koyar
static func put_chart(c: Cerceve, chart: Control) -> void:
	chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.chart_box.add_child(chart)
	c.chart_box.move_child(chart, 1)


## Öğrenme eğrisinin sağına başlıklı bir kutu koyar (ör. ders merdiveni). Dönüş: [kutu, sağdaki not]
static func beside_chart(c: Cerceve, title: String, width: float) -> Array:
	var p := c.chart_box.get_parent()
	p.remove_child(c.chart_box)
	var row := UI.hbox(26)
	p.add_child(row)
	c.chart_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(c.chart_box)
	var v := UI.vbox(6)
	v.custom_minimum_size.x = width
	var h := UI.hbox(10)
	h.add_child(UI.caps_label(title, UI.MUTED, 14))
	h.add_child(UI.spacer())
	var note := UI.label("", 14, UI.TEXT)
	note.add_theme_font_override("font", UI.semi())
	h.add_child(note)
	v.add_child(h)
	row.add_child(v)
	return [v, note]


## Alt çubuk: geri, sayaç, hız; ekran kendi düğmelerini `c.controls`a ekler
static func _control_bar(c: Cerceve, left: VBoxContainer, o: Dictionary) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(UI.PANEL, UI.BORDER, 12, 1, 8))
	left.add_child(p)
	c.controls = UI.hbox(10)
	p.add_child(c.controls)
	var bb := UI.button(String(o.get("back_text", "←  Garaj")), "Ghost", o["back"])
	c.controls.add_child(bb)
	var rv := UI.vbox(3)
	rv.custom_minimum_size.x = 170
	rv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.round_label = UI.label("", 18, Color.WHITE)
	c.round_label.add_theme_font_override("font", UI.cond())
	c.round_label.mouse_filter = Control.MOUSE_FILTER_PASS
	rv.add_child(c.round_label)
	c.round_bar = thin_bar(UI.LINE, 4)
	rv.add_child(c.round_bar)
	c.time_label = UI.label("", 14, UI.MUTED)
	rv.add_child(c.time_label)
	c.controls.add_child(rv)
	rv.visible = c.mode != "manual"
	var speeds: Array = o.get("speeds", [])
	if not speeds.is_empty():
		var sp := UI.hbox(4)
		for i in speeds.size():
			var b := UI.button(String(speeds[i][1]), "Toggle")
			b.toggle_mode = true
			b.custom_minimum_size = Vector2(46 if i > 0 else 84, 44)
			b.pressed.connect((o["set_speed"] as Callable).bind(i))
			c.speed_buttons.append(b)
			sp.add_child(b)
		c.controls.add_child(sp)
	c.controls.add_child(UI.spacer())


## Ödül satırları kaydırılabilir: terim çoksa blok uzayıp ekrandan taşmaz
static func scroll_rows(v: VBoxContainer) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.custom_minimum_size.y = 72 - UI.grow * 2
	v.add_child(sc)
	var rows := UI.vbox(2)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(rows)
	rows.add_child(UI.para("Canlı eğitim sürerken puanlar burada akar.", 14, UI.DIM))
	return rows


## Beynin giriş sayısı (ağın ilk katmanı)
static func inputs_of(core) -> int:
	var l: PackedInt32Array = core.brain_layers()
	return l[0] if l.size() > 0 else 0


## Sınav raporunun yıldızları (Sürüş "stars" dizisiyle, ötekiler "star_ok" ile yazar)
static func flags_of(rep: Dictionary) -> Array:
	var f = rep.get("star_ok", rep.get("stars", []))
	return f if f is Array else []


static func thin_bar(col: Color, h: int) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size.y = h
	b.add_theme_stylebox_override("background", UI.box(UI.TRACK, Color(0, 0, 0, 0), 3, 0, 0))
	b.add_theme_stylebox_override("fill", UI.box(col, Color(0, 0, 0, 0), 3, 0, 0))
	return b


## Görünümün üstündeki düğme: koyu cam zemin (altındaki sahne ne olursa olsun okunur)
static func view_button(text: String, cb: Callable, toggle: bool = false) -> Button:
	var b := UI.button(text, "Toggle" if toggle else "", cb)
	b.toggle_mode = toggle
	b.add_theme_stylebox_override("normal", glass(9))
	b.add_theme_stylebox_override("hover", glass(9, UI.LINE))
	b.add_theme_stylebox_override("pressed", UI.box(Color(0.086, 0.188, 0.353, 0.95), UI.LINE, 9, 2, 9))
	b.add_theme_stylebox_override("hover_pressed", UI.box(Color(0.086, 0.188, 0.353, 0.95), UI.LINE, 9, 2, 9))
	b.add_theme_color_override("font_color", UI.TEXT)
	return b


# ------------------------------------------------------------------ çizimler

## Görünümün köşelerindeki turuncu çizgiler
class Kose extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var d := 10.0
		var l := 22.0
		for sx in [0, 1]:
			for sy in [0, 1]:
				var p := Vector2(d if sx == 0 else size.x - d, d if sy == 0 else size.y - d)
				var ex := Vector2(l if sx == 0 else -l, 0)
				var ey := Vector2(0, l if sy == 0 else -l)
				draw_polyline(PackedVector2Array([p + ex, p, p + ey]), UI.ORANGE, 2.0)


## Şemada bloklar arasındaki ok ve yazısı
class Ok extends Control:
	var text := ""

	func _ready() -> void:
		custom_minimum_size.y = 23 - UI.grow
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var x := size.x * 0.5
		var y := size.y - 1.0
		draw_line(Vector2(x, 0), Vector2(x, y - 6.0), UI.LINE, 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x - 5, y - 8), Vector2(x + 5, y - 8)]), UI.LINE)
		draw_string(UI.caps(), Vector2(x + 14, size.y * 0.5 + 5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(14), UI.MUTED)


## Hakemden beyne dönen turuncu "puan" oku (blokların sağında)
class PuanYolu extends Control:
	var blocks := {}

	func _ready() -> void:
		custom_minimum_size.x = 58 + UI.grow * 2
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var a: Control = blocks.get("reward", null)
		var b: Control = blocks.get("brain", null)
		if a == null or b == null:
			return
		var ya := a.position.y + minf(a.size.y * 0.5, 46.0)
		var yb := b.position.y + b.size.y * 0.5
		var x := 24.0
		draw_polyline(PackedVector2Array([Vector2(0, ya), Vector2(x, ya), Vector2(x, yb), Vector2(8, yb)]), UI.ORANGE, 2.5)
		draw_colored_polygon(PackedVector2Array([Vector2(1, yb), Vector2(11, yb - 6), Vector2(11, yb + 6)]), UI.ORANGE)
		draw_string(UI.caps(), Vector2(x + 7, (ya + yb) * 0.5 + 5), "puan", HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(14), UI.ORANGE_L)


## Beynin komutları: her satırda ad, çubuk ve okunur değer.
## `rows`: [{ad, v, orta (−1…1, ortadan başlar; yoksa 0…1), yazi, isaret (0…1; ince çizgi)}]
## `cols`: 2 ise satırlar ikişerli dizilir (robotun sekiz eklemi)
class Komutlar extends Control:
	var rows: Array = []:
		set(v):
			rows = v
			var h := ceili(rows.size() / float(cols)) * ROW
			if absf(custom_minimum_size.y - h) > 0.5:
				custom_minimum_size.y = h
			queue_redraw()
	var cols := 1
	## Kayıttan tekrar: renkler soluk
	var recorded := false
	var name_w := 104.0
	var value_w := 96.0
	const ROW := 23.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var gap := 18.0
		var w := (size.x - gap * (cols - 1)) / cols
		# Bütün adlar aynı boyda; en uzunu sütununa sığar
		var fs := UI.dz(14)
		for r in rows:
			fs = mini(fs, UI.fit(UI.font(), String(r["ad"]), 14, name_w - 4))
		for i in rows.size():
			var r: Dictionary = rows[i]
			var x0 := (i % cols) * (w + gap)
			var y := (i / cols) * ROW
			draw_string(UI.font(), Vector2(x0, y + 17), String(r["ad"]), HORIZONTAL_ALIGNMENT_LEFT, name_w - 4, fs, UI.TEXT2)
			var bar := Rect2(x0 + name_w, y + 8, w - name_w - value_w, 9)
			draw_rect(bar, UI.TRACK)
			var v := float(r.get("v", 0.0))
			var col := UI.ORANGE if v >= 0.0 else UI.SKY
			if recorded:
				col = col.lerp(UI.TEXT2, 0.4)
			if bool(r.get("orta", false)):
				var mid := bar.position.x + bar.size.x * 0.5
				var x1 := mid + clampf(v, -1.0, 1.0) * bar.size.x * 0.5
				draw_rect(Rect2(minf(mid, x1), bar.position.y, absf(x1 - mid), bar.size.y), col)
				draw_line(Vector2(mid, bar.position.y - 3), Vector2(mid, bar.end.y + 3), UI.TEXT2, 1.0)
			else:
				draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(v, 0.0, 1.0), bar.size.y)), col)
			var mark := float(r.get("isaret", -1.0))
			if mark >= 0.0:
				var mx := bar.position.x + bar.size.x * clampf(mark, 0.0, 1.0)
				draw_line(Vector2(mx, bar.position.y - 4), Vector2(mx, bar.end.y + 4), Color.WHITE, 2.0)
			if value_w > 12.0:
				draw_string(UI.semi(), Vector2(x0 + w - value_w + 10, y + 17), String(r.get("yazi", "")), HORIZONTAL_ALIGNMENT_RIGHT, value_w - 10, UI.dz(14), Color.WHITE)


## Ağın etkinliği: her kare bir nöron (turuncu artı, mavi eksi; parlaklığı etkinliğin büyüklüğü).
## Katmanlar soldan sağa; bağlantı çizilmez, 64 nöronda da okunur.
class Ag extends Control:
	var layers := PackedInt32Array()
	var acts := PackedFloat32Array()
	## Vurgulanan girdi (en etkili), yoksa −1
	var focus := -1

	func _ready() -> void:
		custom_minimum_size = Vector2(240, 44)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var nl := layers.size()
		if nl < 2:
			return
		var gap := 34.0
		var avail := size.x - gap * (nl - 1)
		var rows := 4
		var cell := 0.0
		for r in range(3, 13):
			var cs := 0
			for n in layers:
				cs += ceili(n / float(r))
			var cz := minf(minf(size.y / r, avail / maxi(cs, 1)), 12.0)
			if cz > cell:
				cell = cz
				rows = r
		var used := gap * (nl - 1)
		for n in layers:
			used += ceili(n / float(rows)) * cell
		var x := (size.x - used) * 0.5
		var k := 0
		var cy := size.y * 0.5
		for l in nl:
			var n := layers[l]
			var cs := ceili(n / float(rows))
			var h := mini(n, rows) * cell
			for i in n:
				var a := acts[k + i] if k + i < acts.size() else 0.0
				var c := UI.ORANGE if a > 0.0 else UI.SKY
				c.a = clampf(absf(a), 0.0, 1.0) * 0.86 + 0.14
				var p := Vector2(x + (i / rows) * cell, cy - h * 0.5 + (i % rows) * cell)
				draw_rect(Rect2(p + Vector2(0.75, 0.75), Vector2(cell - 1.5, cell - 1.5)), c)
				if l == 0 and i == focus:
					draw_rect(Rect2(p - Vector2(1, 1), Vector2(cell + 2, cell + 2)), UI.STAR, false, 1.5)
			x += cs * cell
			k += n
			if l < nl - 1:
				draw_line(Vector2(x + 7, cy), Vector2(x + gap - 9, cy), UI.BORDER2, 1.5)
				draw_colored_polygon(PackedVector2Array([Vector2(x + gap - 5, cy), Vector2(x + gap - 11, cy - 4), Vector2(x + gap - 11, cy + 4)]), UI.BORDER2)
				x += gap


# ------------------------------------------------------------------ hakem kaydı

## Sınavda sağ sütun: üç hedefin canlı durumu ve olaylar. Durumlar: "izleniyor", "bekliyor", "gecti",
## "olmadi". Bitince `finish` sınavın gerçek sonucunu yazar.
class HakemKaydi extends VBoxContainer:
	const STATUS := {
		"izleniyor": ["izleniyor", Color("7DD3FC"), Color("10304F")],
		"bekliyor": ["bekliyor", Color("9CC0E4"), Color("0E2140")],
		"gecti": ["geçti", Color("4ADE80"), Color("0F3A2A")],
		"olmadi": ["olmadı", Color("FCA5A5"), Color("3A1616")],
	}
	var _detail: Array = []
	var _chip: Array = []
	var _chip_box: Array = []
	var _state: Array = ["", "", ""]
	var _events: VBoxContainer
	var _events_box: Control
	var closed := false

	func build(def: Dictionary) -> void:
		add_theme_constant_override("separation", 8 - UI.grow / 2)
		add_child(UI.caps_label("Hakem kaydı", UI.ORANGE_L))
		var texts: Array = def.get("goals", {}).get("texts", [])
		for k in 3:
			var p := PanelContainer.new()
			var sb := UI.box(UI.PANEL2, UI.BORDER, 10, 1, 10)
			sb.content_margin_top -= UI.grow
			sb.content_margin_bottom -= UI.grow
			p.add_theme_stylebox_override("panel", sb)
			var h := UI.hbox(12)
			p.add_child(h)
			var st := UI.label("★".repeat(k + 1), 16, UI.STAR)
			st.custom_minimum_size.x = UI.stars_width()
			st.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(st)
			var v := UI.vbox(0)
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.add_child(UI.para(String(texts[k]) if k < texts.size() else "", 16, Color.WHITE))
			var d := UI.para("", 14, UI.MUTED)
			v.add_child(d)
			_detail.append(d)
			h.add_child(v)
			var cp := PanelContainer.new()
			cp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var cl := UI.caps_label("", UI.LINE, 14)
			cp.add_child(cl)
			h.add_child(cp)
			_chip.append(cl)
			_chip_box.append(cp)
			add_child(p)
			goal(k, "bekliyor", "")
		add_child(UI.caps_label("Olaylar", UI.MUTED, 14))
		_events_box = Control.new()
		_events_box.clip_contents = true
		_events_box.custom_minimum_size.y = 40
		_events_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		add_child(_events_box)
		_events = UI.vbox(2)
		_events_box.add_child(_events)
		_events_box.resized.connect(_fit_events)
		_events.resized.connect(_fit_events)

	## Sığmayan olaylardan eskiler üstten gizlenir
	func _fit_events() -> void:
		_events.size.x = _events_box.size.x
		_events.position.y = minf(0.0, _events_box.size.y - _events.size.y)

	func goal(k: int, status: String, detail: String) -> void:
		if k < 0 or k > 2 or (closed and status != "gecti" and status != "olmadi"):
			return
		(_detail[k] as Label).text = detail
		(_detail[k] as Label).visible = detail != ""
		if _state[k] == status:
			return
		_state[k] = status
		var s: Array = STATUS.get(status, STATUS["bekliyor"])
		(_chip[k] as Label).text = UI.upper(String(s[0]))
		(_chip[k] as Label).add_theme_color_override("font_color", s[1])
		var sb := UI.box(s[2], Color(0, 0, 0, 0), 12, 0, 0)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		sb.content_margin_top = 2
		sb.content_margin_bottom = 2
		(_chip_box[k] as PanelContainer).add_theme_stylebox_override("panel", sb)

	## Olay satırı; en yeni altı olay (yer varsa) görünür, sonuncusu parlak
	func event(t: float, text: String) -> void:
		if closed:
			return
		for c in _events.get_children():
			(c.get_child(0) as Label).add_theme_color_override("font_color", UI.MUTED)
			(c.get_child(1) as Label).add_theme_color_override("font_color", UI.TEXT2)
		var h := UI.hbox(12)
		var tl := UI.label("%s sn" % UI.num(t, 1), 14, UI.ORANGE_L)
		tl.custom_minimum_size.x = 56
		h.add_child(tl)
		var l := UI.label(text, 14, Color.WHITE)
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		_events.add_child(h)
		while _events.get_child_count() > 6:
			var old := _events.get_child(0)
			_events.remove_child(old)
			old.queue_free()
		_events.reset_size.call_deferred()

	func clear_events() -> void:
		for c in _events.get_children():
			c.queue_free()
		closed = false

	## Sınav bitti: `flags` raporun yıldızları (true, false), `details` her hedefin ölçülen değeri
	func finish(flags: Array, details: Array) -> void:
		closed = true
		for k in 3:
			var ok: bool = k < flags.size() and bool(flags[k])
			goal(k, "gecti" if ok else "olmadi", String(details[k]) if k < details.size() else "")


## Deneme grafiğinin renk açıklaması: yalnızca grafikte görünen bitişler, grafikteki renkleriyle (aynı
## renktekiler tek satırda). `charts`: akademinin çizimleri (end_color), `names`: bitiş → kısa ad.
static func end_legend(rounds: Array, charts, names: Dictionary) -> Array:
	var seen := {}
	for r in rounds:
		seen[String(r.get("eval", {}).get("end", ""))] = true
	var ids: Array = names.keys()
	ids.reverse()
	var out: Array = []
	for id in ids:
		if not seen.has(id):
			continue
		var col: Color = charts.end_color(id)
		var same := out.filter(func(o: Array) -> bool: return o[0] == col)
		if same.is_empty():
			out.append([col, String(names[id])])
		else:
			same[0][1] += ", " + String(names[id])
	return out


## Yıldız koşullarının sınavdaki ölçülen değerleri: her yıldız için [[metin, koşul tuttu mu], …].
## `names` (akademinin METRICS'i): ölçü → [metin (# değerin yeri), basamak, çarpan, koşul olmamışsa ya da
## ölçü alınamamışsa metin]; son metin "" ise o koşul atlanır (ör. bitirmeyen uçuşun süresi).
static func goal_parts(def: Dictionary, ev: Dictionary, setup: Dictionary, names: Dictionary) -> Array:
	var Kesif = load("res://academy/kesif.gd")
	var out: Array = []
	var stars = def.get("goals", {}).get("stars", [])
	for k in 3:
		var parts: Array = []
		var conds = stars[k] if stars is Array and k < stars.size() else []
		for c in (conds if conds is Array else []):
			var metric := String(c.get("metric", ""))
			if not names.has(metric) or ev.is_empty():
				continue
			var spec: Array = names[metric]
			var text := String(spec[0])
			var scale := float(spec[2]) if spec.size() > 2 else 1.0
			var v = Kesif.metric_value(metric, ev, setup)
			var ok: bool = v != null and _holds(float(v), String(c.get("op", ">=")), float(c.get("value", 0.0)))
			if v == null or (not text.contains("#") and not ok):
				text = String(spec[3]) if spec.size() > 3 else ""
			elif text.contains("#"):
				text = text.replace("#", _measured(float(v) * scale, String(c.get("op", ">=")), float(c.get("value", 0.0)) * scale, int(spec[1]), ok))
			if text != "":
				parts.append([text, ok])
		out.append(parts)
	return out


## Aynı değerler tek satırlık metin olarak (hakem kaydı)
static func goal_details(def: Dictionary, ev: Dictionary, setup: Dictionary, names: Dictionary) -> Array:
	return goal_parts(def, ev, setup, names).map(func(parts: Array) -> String:
		return " · ".join(PackedStringArray(parts.map(func(p: Array) -> String: return p[0]))))


static func _holds(x: float, op: String, limit: float) -> bool:
	match op:
		"<=":
			return x <= limit + 1e-5
		"<":
			return x < limit
		">":
			return x > limit
		"==":
			return absf(x - limit) < 1e-5
	return x >= limit - 1e-5


## Ölçünün yazısı. Yuvarlanınca koşulu tutmuş gibi görünen değere basamak eklenir: 2 m sınırında
## kalan 2,04 "2,0" değil "2,04" yazılır.
static func _measured(x: float, op: String, limit: float, digits: int, ok: bool) -> String:
	var d := digits
	while d < digits + 2 and _holds(snappedf(x, pow(10.0, -d)), op, limit) != ok:
		d += 1
	return UI.num(x, d)
