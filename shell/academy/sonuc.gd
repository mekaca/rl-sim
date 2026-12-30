extends RefCounted
## Atölye sonuç ekranının ortak çerçevesi (beş akademi de kullanır):
## - üstte seviye çubuğu (ust_cubuk.gd); altında büyük yıldızlar (kutlama.gd: sırayla gelir), başlık,
##   ne olduğu ve eğitimin kısa bilgileri;
## - solda sınavın izi: harita, ölçüler ve "… izle" düğmesi;
## - ortada ölçülen değerleriyle hedefler ve kademeli ipucu (kesif.gd);
## - sağda açılan kavram, ustalık histogramı, ilk sınavdan sonra tahmin ve yer kaldıkça öğrenme eğrisi;
## - altta akademiye dönüş ve sonraki seviye. Ekranda aynı anda tek ana (turuncu) düğme vardır: seviye
##   geçildiyse "Sonraki", geçilmediyse "Garaja dön ve dene".
##
## Kullanım: `Sonuc.build(self, app, {...})`; anahtarlar `build`in üstünde.

const UI := preload("res://academy/ui.gd")
const UstCubuk := preload("res://academy/ust_cubuk.gd")
const Kesif := preload("res://academy/kesif.gd")
const Kutlama := preload("res://academy/kutlama.gd")

## Bitiş nedeninin rozet renkleri: iyi, kötü, ne iyi ne kötü
const TONE := {
	"iyi": [Color("4ADE80"), Color("0F3A2A")],
	"kotu": [Color("FCA5A5"), Color("3A1616")],
	"notr": [Color("BAE6FD"), Color("10304F")],
}


## `o`:
## - res: sınav raporu (ipuçları için), stars: yıldız sayısı, flags: üç hedef tuttu mu, details: her
##   hedefin ölçülen değerleri (`Egitim.goal_parts`), headlines: yıldız sayısına göre dört başlık, what: ne oldu, chips: kısa
##   bilgiler; replay: tekrar izlemeden dönüldü (kutlama yinelenmez)
## - trace_title: sol kartın başlığı, end: [bitiş nedeni, "iyi" | "kotu" | "notr"], fill: Callable(kutu),
##   sol kartın içeriği (harita, `stats`, `watch_button`)
## - ev, setup: ustalık histogramında oyuncunun yeri; curve: {title, chart, legend: [[renk, metin], …]}
static func build(screen: Control, app, o: Dictionary) -> void:
	var id: String = app.level_id
	var def: Dictionary = app.level_def(id)
	var stars := clampi(int(o.get("stars", 0)), 0, 3)
	var root := UI.vbox(0)
	screen.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(UstCubuk.level_bar(app, id, "result"))
	var page := UI.vbox(14)
	var m := UI.margin(page, 28, 16, 28, 18)
	m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(m)
	page.add_child(_header(app, o, stars))
	var body := UI.hbox(18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)

	# ---------------------------------------------------------------- sol: sınavın izi
	var left := Kesif.column(body, 1.0)
	var tc: Array = UI.card("", "", 10)
	tc[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(tc[0])
	var th := UI.hbox(10)
	th.add_child(UI.caps_label(String(o.get("trace_title", "Sınav izi"))))
	th.add_child(UI.spacer())
	var end: Array = o.get("end", [])
	if end.size() == 2 and String(end[0]) != "":
		th.add_child(tone_chip(String(end[0]), String(end[1])))
	tc[1].add_child(th)
	(o["fill"] as Callable).call(tc[1])

	# ---------------------------------------------------------------- orta: hedefler ve ipucu
	var mid := Kesif.column(body, 1.08)
	mid.add_child(goals_card(def, o.get("flags", []), o.get("details", [])))
	var passed: bool = app.stars_of(id) > 0
	var garage := UI.button("Garaja dön ve dene", "" if passed else "Primary", func() -> void: app.go("garage"))
	var hint := Kesif.hint_card(app, id, Kesif.hint_entries(o.get("res", {}), def), String(o.get("what", "")), stars, garage)
	if hint != null:
		if passed:
			_outline(garage)
		mid.add_child(hint)

	# ---------------------------------------------------------------- sağ: kavram, ustalık, tahmin
	var right := Kesif.column(body, 0.92)
	var cards := 0
	var hist: Control = null
	if stars >= 1:
		hist = Kesif.histogram_card(def, o.get("ev", {}), o.get("setup", {}))
	for c in [Kesif.concept_card(app, id, def, stars), hist, Kesif.prediction_result_card(app, id, def)]:
		if c != null:
			right.add_child(c)
			cards += 1
	# Öğrenme eğrisi: ipucu yoksa ortada, yoksa sağda (üç kart varsa yer kalmaz)
	var curve: Dictionary = o.get("curve", {})
	if not curve.is_empty():
		if hint == null:
			mid.add_child(_curve_card(curve))
		elif cards < 3:
			right.add_child(_curve_card(curve))
	page.add_child(_bottom(app, id, stars, passed, garage if hint == null else null))
	_maybe_shot(screen, app)


# ------------------------------------------------------------------ üst ve alt

static func _header(app, o: Dictionary, stars: int) -> HBoxContainer:
	var h := UI.hbox(24)
	var celebrate: bool = not app.quiet() and not bool(o.get("replay", false))
	h.add_child(Kutlama.stars_row(stars, 44, celebrate))
	var v := UI.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var heads: Array = o.get("headlines", ["", "", "", ""])
	v.add_child(UI.title(String(heads[stars]), 32))
	v.add_child(UI.para(String(o.get("what", "")), 16, UI.TEXT2))
	h.add_child(v)
	var chips := UI.hbox(8)
	chips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for t in o.get("chips", []):
		chips.add_child(caps_chip(String(t)))
	h.add_child(chips)
	return h


static func _bottom(app, id: String, stars: int, passed: bool, garage: Button) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(UI.PANEL, UI.BORDER, 12, 1, 8))
	var h := UI.hbox(12)
	p.add_child(h)
	h.add_child(UI.button("←  Akademi", "Ghost", func() -> void: app.go("map")))
	var note := UI.para(_advice(app, id, stars), 16, UI.MUTED)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(note)
	if garage != null:
		garage.custom_minimum_size.x = 190
		h.add_child(garage)
	var nxt: String = app.next_after(id)
	if nxt != "" and passed:
		var nb := UI.button("Sonraki: %s  →" % app.level_def(nxt)["title"], "Primary", func() -> void:
			app.select_level(nxt)
			app.go("briefing"))
		nb.custom_minimum_size.x = 260
		h.add_child(nb)
	return p


## Alt çubuktaki tek cümlelik öneri
static func _advice(app, id: String, stars: int) -> String:
	var best: int = app.stars_of(id)
	if stars == 0:
		if best > 0:
			return "Bu sınav olmadı, ama en iyi sonucun duruyor: %s." % "★".repeat(best)
		return "Henüz yıldız yok. İpucuna bak, garajda tek bir şeyi değiştir ve yeniden dene."
	if stars >= 3:
		return "Bütün yıldızlar tamam. İstersen garajda daha küçük bir beyin ya da daha kısa bir eğitim dene."
	var texts: Array = app.level_def(id).get("goals", {}).get("texts", [])
	var mastery := stars == 2 and texts.size() > 2 and String(texts[2]).begins_with("Ustalık")
	return "Seviye geçildi. %s için garaja dönebilir ya da devam edebilirsin." % ("Ustalık yıldızı" if mastery else "Kalan yıldızlar")


# ------------------------------------------------------------------ parçalar

## Dar büyük harfli küçük bilgi: "300 / 300 TUR"
static func caps_chip(text: String) -> PanelContainer:
	var p := PanelContainer.new()
	var s := UI.box(UI.PANEL2, UI.BORDER2, 15, 1, 0)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", s)
	p.add_child(UI.caps_label(text, UI.TEXT, 16))
	return p


## Renkli rozet: "GEÇTİ", "OLMADI", "sert indi"
static func tone_chip(text: String, tone: String) -> PanelContainer:
	var c: Array = TONE.get(tone, TONE["notr"])
	var p := PanelContainer.new()
	var s := UI.box(c[1], Color(0, 0, 0, 0), 13, 0, 0)
	s.content_margin_left = 11
	s.content_margin_right = 11
	s.content_margin_top = 3
	s.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_child(UI.caps_label(text, c[0], 14))
	return p


## Turuncu çerçeveli düğme: ipucunun önerdiği iş (ana düğme alttaki "Sonraki"yken)
static func _outline(b: Button) -> void:
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, UI.box(Color(0, 0, 0, 0) if st == "normal" else Color(0.98, 0.57, 0.24, 0.14), UI.ORANGE, 10, 1, 10))
	b.add_theme_color_override("font_color", UI.ORANGE_L)
	b.add_theme_color_override("font_hover_color", UI.ORANGE_XL)


## Hedefler: yıldızı, metni, sınavda ölçülen değeri ve tutup tutmadığı
static func goals_card(def: Dictionary, flags: Array, details: Array) -> PanelContainer:
	var c: Array = UI.card("Hedefler", "", 8)
	var texts: Array = def.get("goals", {}).get("texts", [])
	for k in 3:
		if k > 0:
			c[1].add_child(line())
		var ok: bool = k < flags.size() and bool(flags[k])
		var row := UI.hbox(12)
		var st := UI.label("★".repeat(k + 1), 16, UI.STAR)
		st.custom_minimum_size.x = UI.stars_width()
		st.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(st)
		var v := UI.vbox(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		v.add_child(UI.para(String(texts[k]) if k < texts.size() else "", 16, Color.WHITE))
		var d := _detail(details[k] if k < details.size() else [], ok)
		if d != null:
			v.add_child(d)
		row.add_child(v)
		row.add_child(tone_chip("geçti" if ok else "olmadı", "iyi" if ok else "kotu"))
		c[1].add_child(row)
	return c[0]


## Hedefin ölçülen değerleri: tutmayan koşullar kırmızı, tutanlar soluk. `d`: [[metin, tuttu mu], …]
static func _detail(d: Array, ok: bool) -> Control:
	if d.is_empty():
		return null
	var parts: Array = []
	for p in d:
		var bad: bool = not ok and not bool(p[1])
		parts.append("[color=#%s]%s[/color]" % [(TONE["kotu"][0] if bad else UI.MUTED).to_html(false), String(p[0]).replace("[", "[lb]")])
	return UI.rich(" · ".join(PackedStringArray(parts)), 14)


## Sınavın ölçüleri: [[ad, değer], …]; ince çizgilerle ayrılmış satırlar
static func stats(rows: Array) -> VBoxContainer:
	var v := UI.vbox(3)
	for i in rows.size():
		if i > 0:
			v.add_child(line())
		var h := UI.hbox(14)
		h.add_child(UI.label(String(rows[i][0]), 16, UI.MUTED))
		var val := UI.para(String(rows[i][1]), 16, UI.TEXT)
		val.add_theme_font_override("font", UI.semi())
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(val)
		v.add_child(h)
	return v


static func watch_button(text: String, cb: Callable) -> Button:
	var b := UI.button(text, "", cb)
	b.add_theme_stylebox_override("normal", UI.box(Color(0, 0, 0, 0), UI.LINE, 10, 1, 10))
	return b


## Haritanın boyutu: çizimler kendi en küçük boyutunu `_ready`de verdiği için ondan sonra yazılır.
## Kalan yeri alır.
static func grow(c: Control, min_size: Vector2, ratio: float = 1.0) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = ratio
	c.custom_minimum_size = min_size
	c.ready.connect(func() -> void: c.custom_minimum_size = min_size, CONNECT_ONE_SHOT)
	return c


static func line() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(UI.BORDER, 0.8)
	r.custom_minimum_size.y = 1
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func _curve_card(curve: Dictionary) -> PanelContainer:
	var c: Array = UI.card(String(curve.get("title", "Öğrenme eğrisi")), "", 6)
	c[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
	c[1].add_child(grow(curve["chart"], Vector2(200, 104)))
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 14)
	h.add_theme_constant_override("v_separation", 0)
	for it in curve.get("legend", []):
		var e := UI.hbox(6)
		var sw := ColorRect.new()
		sw.color = it[0]
		sw.custom_minimum_size = Vector2(10, 10)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		e.add_child(sw)
		e.add_child(UI.label(String(it[1]), 14, UI.MUTED))
		h.add_child(e)
	if String(curve.get("note", "")) != "":
		h.add_child(UI.label(String(curve["note"]), 14, UI.TEXT2))
	c[1].add_child(h)
	return c[0]


## --sonuc-goruntusu=/dosya.png: sonuç ekranının görüntüsünü alıp kapanır (geliştirme kısayolu)
static func _maybe_shot(screen: Control, app) -> void:
	if not app.opts.has("sonuc-goruntusu"):
		return
	var file := String(app.opts["sonuc-goruntusu"])
	await screen.get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	var img := screen.get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(file)
		print("ekran görüntüsü: ", file)
	screen.get_tree().quit()
