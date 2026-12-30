extends RefCounted
## Atölye brifinginin ortak düzeni (beş akademi de kullanır):
## - üstte seviye çubuğu (ust_cubuk.gd: akademi, seviye, adım çizgisi);
## - solda görev (hikâye), yeni özellik ve tahmin sorusu: ekranın asıl etkileşimi, büyük seçenekler;
##   ajanın neyi görüp neyi görmediği kapalı bir bölümde ("Ajanın sensörleri"), tıklayınca açılır;
## - sağda akademinin çizimi (parkur, iniş sahası, laboratuvar…), hedefler, kuralların ilk üçü ("Tüm
##   kurallar" ile hepsi) ve bütçe rozetleri;
## - altta "← Akademi" ve "Garaja git". Sütunlar kendi içinde kayar; düğmeler hep görünür.

const UI := preload("res://academy/ui.gd")
const Kesif := preload("res://academy/kesif.gd")
const UstCubuk := preload("res://academy/ust_cubuk.gd")


## `opts`:
##   visual: Control (akademinin çizimi), visual_title: String, visual_extra: Array[Control] (çizimin
##   altında; ör. gezegen rozetleri), senses: Array[[başlık, metin]], rules: Array[String],
##   budget: Array[String] (rozetler), extra_buttons: Array[Button] (alt çubukta, "Garaja git"ten önce),
##   pred_title: String (tahmin kartının başlığı)
static func build(screen: Control, app, opts: Dictionary) -> void:
	var id: String = app.level_id
	var d: Dictionary = app.level_def(id)
	var root := UI.vbox(0)
	screen.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(UstCubuk.level_bar(app, id, "briefing"))
	var page := UI.vbox(20)
	var m := UI.margin(page, 28, 22, 28, 22)
	m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(m)
	var body := UI.hbox(24)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)

	# ---------------------------------------------------------------- sol: görev ve tahmin
	var left := _column(body)
	left.add_child(UI.caps_label("Görev"))
	var story := UI.para(String(d["story"]), 18, Color.WHITE)
	left.add_child(story)
	var nf = d.get("new_feature", null)
	if nf is Dictionary:
		left.add_child(new_feature_card(nf))
	var pred = d.get("prediction", null)
	if pred is Dictionary:
		left.add_child(Kesif.prediction_card(app, id, pred, String(opts.get("pred_title", "Tahmin et · eğitimde ne olacak?"))))
	var senses: Array = opts.get("senses", [])
	if not senses.is_empty():
		left.add_child(_fold("Ajanın sensörleri", senses))

	# ---------------------------------------------------------------- sağ: çizim, hedefler, kurallar
	var right := _column(body)
	var vis = opts.get("visual", null)
	if vis is Control:
		var vc: Array = UI.card(String(opts.get("visual_title", "")), "", 10)
		(vis as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
		vc[1].add_child(vis)
		var extra: Array = opts.get("visual_extra", [])
		if not extra.is_empty():
			var fl := HFlowContainer.new()
			fl.add_theme_constant_override("h_separation", 8)
			fl.add_theme_constant_override("v_separation", 8)
			for e in extra:
				fl.add_child(e)
			vc[1].add_child(fl)
		right.add_child(vc[0])
	var row := UI.hbox(16)
	row.add_child(goals_card(d))
	row.add_child(rules_card(opts.get("rules", [])))
	right.add_child(row)
	var budget: Array = opts.get("budget", [])
	if not budget.is_empty():
		var bf := HFlowContainer.new()
		bf.add_theme_constant_override("h_separation", 8)
		bf.add_theme_constant_override("v_separation", 8)
		var bl := UI.caps_label("Bütçe")
		bl.custom_minimum_size.x = 70
		bf.add_child(bl)
		for b in budget:
			bf.add_child(UI.chip(String(b), UI.TEXT, UI.PANEL2))
		right.add_child(bf)

	# ---------------------------------------------------------------- alt çubuk
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UI.box(UI.PANEL, UI.BORDER, 14, 1, 8))
	var bh := UI.hbox(12)
	bar.add_child(bh)
	bh.add_child(UI.button("←  Akademi", "Ghost", func() -> void: app.go("map")))
	bh.add_child(UI.spacer())
	for b in opts.get("extra_buttons", []):
		bh.add_child(b)
	var gb := UI.button("Garaja git  →", "Primary", func() -> void: app.go("garage"))
	gb.custom_minimum_size.x = 220
	bh.add_child(gb)
	page.add_child(bar)


## Kendi içinde kayan sütun
static func _column(body: HBoxContainer) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(sc)
	var v := UI.vbox(16)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	return v


## "YENİ" kartı
static func new_feature_card(nf: Dictionary) -> Control:
	var c: Array = UI.card("", "Callout", 6)
	var h := UI.hbox(10)
	h.add_child(UI.chip("YENİ", UI.ORANGE_L, Color("3A2413")))
	var t := UI.label(String(nf["title"]), 16, Color.WHITE)
	t.add_theme_font_override("font", UI.bold())
	h.add_child(t)
	c[1].add_child(h)
	c[1].add_child(UI.para(String(nf["text"]), 16, UI.TEXT))
	return c[0]


## Hedefler: yıldız ve metin
static func goals_card(d: Dictionary) -> Control:
	var g: Array = UI.card("Hedefler", "Card2", 8)
	g[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g[0].size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var texts: Array = d["goals"]["texts"]
	for k in 3:
		var r := UI.hbox(10)
		var sl := UI.label(UI.stars_text(k + 1, k + 1), 16, UI.STAR)
		sl.custom_minimum_size.x = UI.stars_width()
		r.add_child(sl)
		var t := UI.para(String(texts[k]), 16, UI.TEXT)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(t)
		g[1].add_child(r)
	return g[0]


## Kurallar: ilk üçü görünür, "Tüm kurallar (N)" düğmesi gerisini açar
static func rules_card(rules: Array) -> Control:
	var c: Array = UI.card("Kurallar", "Card2", 8)
	c[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c[0].size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var more := UI.vbox(8)
	more.visible = false
	for i in rules.size():
		var p := UI.para("• " + String(rules[i]), 16, UI.TEXT)
		if i < 3:
			c[1].add_child(p)
		else:
			more.add_child(p)
	c[1].add_child(more)
	if rules.size() > 3:
		var b := UI.button("Tüm kurallar (%d)  ▾" % rules.size(), "")
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.pressed.connect(func() -> void:
			more.visible = not more.visible
			b.text = ("Kısalt  ▴" if more.visible else "Tüm kurallar (%d)  ▾" % rules.size()))
		c[1].add_child(b)
	return c[0]


## Kapalı başlayan bölüm: başlığa tıklayınca [başlık, metin] çiftleri açılır
static func _fold(title_text: String, items: Array) -> Control:
	var c: Array = UI.card("", "Card2", 8)
	var b := UI.button(title_text + "  ▾", "Ghost")
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	c[1].add_child(b)
	var inner := UI.vbox(10)
	inner.visible = false
	for it in items:
		var v := UI.vbox(4)
		v.add_child(UI.caps_label(String(it[0]), UI.MUTED, 14))
		if it[1] is Control:
			v.add_child(it[1])
		else:
			v.add_child(UI.para(String(it[1]), 16, UI.TEXT))
		inner.add_child(v)
	c[1].add_child(inner)
	b.pressed.connect(func() -> void:
		inner.visible = not inner.visible
		b.text = title_text + ("  ▴" if inner.visible else "  ▾"))
	return c[0]
