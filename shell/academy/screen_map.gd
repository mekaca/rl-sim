extends Control
## Akademi haritası (Atölye): üstte ortak çubuk (Akademi, Serbest sürüş, Ayarlar, toplam yıldız); altında
## beş akademinin kartı (simge, ilerleme); solda seçili akademinin numaralı rotası ve öğrenilen
## kavramlar; sağda seçili seviyenin kartı. Kartın içeriği uzunsa kayar, "Brifinge geç" düğmesi hep
## altta görünür. Seviyenin kavramı seviye geçilince açılır (kesif.gd). Lisans atfı Ayarlar'da.

const UI := preload("res://academy/ui.gd")
const Charts := preload("res://academy/charts.gd")
const Kesif := preload("res://academy/kesif.gd")
const UstCubuk := preload("res://academy/ust_cubuk.gd")

const ACADEMY_INFO := {
	"surus": ["Sürüş", "ARABA · EVRİM", "Sürüş Akademisi · arabalar · evrimle öğrenme"],
	"ucus": ["Uçuş", "DRONE · PPO", "Uçuş Akademisi · drone'lar · pekiştirmeli öğrenme (PPO)"],
	"ucak": ["Uçak", "UÇAK · PPO", "Uçak Akademisi · pervaneli eğitim uçağı · pekiştirmeli öğrenme (PPO)"],
	"robot": ["Robot", "KÖPEK · PPO", "Robot Laboratuvarı · dört bacaklı robot köpek · pekiştirmeli öğrenme (PPO)"],
	"uzay": ["Uzay Üssü", "ROKET · PPO", "Uzay Üssü · Ay'a ve Mars'a inen roket · pekiştirmeli öğrenme (PPO)"],
}
const PLANETS := {"ay": "AY", "mars": "MARS", "ikisi": "AY VE MARS"}

var app
var road
var card_box: VBoxContainer
var cta_box: VBoxContainer
var selected_id := ""


func open(_args: Dictionary) -> void:
	var root := UI.vbox(0)
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(UstCubuk.global_bar(app, "map"))
	var body := UI.vbox(20)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(UI.margin(body, 28, 20, 28, 24))
	root.get_child(1).size_flags_vertical = Control.SIZE_EXPAND_FILL

	# Akademi kartları
	var picker := HBoxContainer.new()
	picker.add_theme_constant_override("separation", 16)
	for key in UstCubuk.ACADEMIES:
		picker.add_child(_academy_card(String(key)))
	body.add_child(picker)

	var main := UI.hbox(20)
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(main)

	# Sol: rota ve kavramlar
	var left := UI.vbox(16)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_child(left)
	var rc: Array = UI.card("", "", 0)
	rc[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(rc[0])
	var rhead := UI.hbox(8)
	rhead.add_child(UI.caps_label(String(ACADEMY_INFO[app.academy][0]) + " · rota"))
	rhead.add_child(UI.spacer())
	rhead.add_child(UI.label("%d seviye" % app.academy_levels().size(), 14, UI.MUTED))
	rc[1].add_child(rhead)
	road = Charts.RoadMap.new()
	road.accent = UI.ACADEMY_COLOR.get(app.academy, UI.PURPLE)
	road.size_flags_vertical = Control.SIZE_EXPAND_FILL
	road.picked.connect(_on_pick)
	rc[1].add_child(road)
	left.add_child(_concepts())

	# Sağ: seçili seviyenin kartı (içerik kayar, düğmeler altta)
	var right := PanelContainer.new()
	right.custom_minimum_size.x = 560
	right.add_theme_stylebox_override("panel", UI.box(Color("0B1528"), UI.BORDER, 16, 1, 24))
	main.add_child(right)
	var rv := UI.vbox(16)
	right.add_child(rv)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(scroll)
	card_box = UI.vbox(16)
	card_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(card_box)
	cta_box = UI.vbox(10)
	rv.add_child(cta_box)

	_refresh_nodes()
	selected_id = app.next_level_id()
	if app.level_id != "" and app.level_index(app.level_id) >= 0 and app.academy_of(app.level_id) == app.academy:
		selected_id = app.level_id
	_show_level(selected_id)


## Akademi kartı: simge, ad, tür, yıldız ve ilerleme çubuğu. Seçili kart akademinin renginde çerçeveli.
func _academy_card(key: String) -> Button:
	var info: Array = ACADEMY_INFO[key]
	var accent: Color = UI.ACADEMY_COLOR[key]
	var on: bool = app.academy == key
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = on
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 84
	b.tooltip_text = String(info[2])
	b.set_meta("akademi", key)
	b.disabled = app.academy_levels(key).is_empty()
	var normal := UI.box(UI.PANEL, UI.BORDER, 14, 1, 0)
	var sel := UI.box(UI.RAISED, accent, 14, 2, 0)
	b.add_theme_stylebox_override("normal", sel if on else normal)
	b.add_theme_stylebox_override("hover", sel if on else UI.box(Color("10213D"), UI.BORDER2, 14, 1, 0))
	b.add_theme_stylebox_override("pressed", sel)
	b.add_theme_stylebox_override("hover_pressed", sel)
	b.add_theme_stylebox_override("disabled", normal)
	b.pressed.connect(_switch_academy.bind(key))
	var m := UI.margin(UI.vbox(10), 16, 14, 16, 14)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(m)
	var v: VBoxContainer = m.get_child(0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := UI.hbox(12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UI.Ikon.rect(UI.ACADEMY_ICON[key], 30, accent))
	var names := UI.vbox(0)
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nl := UI.label(String(info[0]), 18, Color.WHITE)
	nl.add_theme_font_override("font", UI.bold())
	names.add_child(nl)
	names.add_child(UI.caps_label(String(info[1]), UI.MUTED, 14))
	row.add_child(names)
	var got: int = app.total_stars(key)
	var most: int = app.max_stars(key)
	var sl := UI.label("★ %d/%d" % [got, most], 16, Color.WHITE)
	sl.add_theme_font_override("font", UI.cond())
	row.add_child(sl)
	v.add_child(row)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 4
	bar.max_value = maxf(most, 1)
	bar.value = got
	bar.add_theme_stylebox_override("background", UI.box(UI.TRACK, Color(0, 0, 0, 0), 2, 0, 0))
	bar.add_theme_stylebox_override("fill", UI.box(accent, Color(0, 0, 0, 0), 2, 0, 0))
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(bar)
	for c in [nl, sl] + names.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


## Öğrenilen kavramlar şeridi: geçilen seviyelerin kavramları, sonra sıradakinin yer tutucusu
func _concepts() -> Control:
	var kc: Array = UI.card("Öğrendiğin kavramlar · " + String(ACADEMY_INFO[app.academy][0]), "", 10)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 8)
	var any := false
	for l in app.academy_levels():
		var d: Dictionary = l["def"]
		if app.stars_of(d["id"]) > 0:
			flow.add_child(UI.chip(String(d["concept"]), UI.ORANGE_XL, Color("3A2413")))
			any = true
	var nxt: String = app.next_level_id()
	if nxt != "" and app.stars_of(nxt) == 0:
		flow.add_child(_dashed_chip("Seviye %d'i geçince açılır" % int(app.level_def(nxt).get("number", 0))))
	elif not any:
		flow.add_child(UI.label("Henüz yok: ilk seviyeyi geçince burada görünecek.", 14, UI.MUTED))
	kc[1].add_child(flow)
	return kc[0]


func _dashed_chip(text: String) -> PanelContainer:
	var p := PanelContainer.new()
	var s := UI.box(Color(0, 0, 0, 0), Color("4A6A93"), 14, 1, 0)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", s)
	p.add_child(UI.label(text, 14, UI.MUTED))
	return p


func _refresh_nodes() -> void:
	var nodes := []
	var next: String = app.next_level_id()
	for l in app.academy_levels():
		var d: Dictionary = l["def"]
		var tag := ""
		if app.is_space(d["id"]) and String(d.get("exam_planet", "ay")) == "mars":
			tag = "SINAV MARS'TA"
		nodes.append({"number": d["number"], "title": d["title"], "stars": app.stars_of(d["id"]),
			"locked": not app.unlocked(d["id"]), "next": d["id"] == next,
			"optional": bool(d.get("free_garage", false)), "tag": tag})
	road.nodes = nodes
	road.queue_redraw()


func _on_pick(i: int) -> void:
	_show_level(app.academy_levels()[i]["def"]["id"])


func _show_level(id: String) -> void:
	selected_id = id
	road.selected = app.level_index(id)
	road.queue_redraw()
	for c in card_box.get_children():
		c.queue_free()
	for c in cta_box.get_children():
		c.queue_free()
	var e: Dictionary = app.level_entry(id)
	if e.is_empty():
		return
	var d: Dictionary = e["def"]
	var locked: bool = not app.unlocked(id)
	var is_next: bool = id == app.next_level_id() and app.stars_of(id) == 0
	var head := UI.hbox(8)
	var kind := " · İsteğe bağlı" if bool(d.get("free_garage", false)) else (" · Sıradaki" if is_next else "")
	head.add_child(UI.caps_label("Seviye %02d%s" % [int(d["number"]), kind], UI.ORANGE_L if is_next else UI.MUTED))
	head.add_child(UI.spacer())
	if app.is_space(id):
		var pl := String(d.get("planet", "ay"))
		var xp := String(d.get("exam_planet", "ay"))
		var txt: String = ("Eğitim ve sınav: " + String(PLANETS.get(pl, pl))) if pl == xp else "Eğitim: %s · Sınav: %s" % [PLANETS.get(pl, pl), PLANETS.get(xp, xp)]
		head.add_child(UI.caps_label(txt, Color("FCA5A5") if xp == "mars" else UI.MUTED))
	card_box.add_child(head)
	var t := UI.title(String(d["title"]), 32)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_box.add_child(t)
	var cp := UI.hbox(12)
	cp.add_child(Kesif.concept_chip(app, id))
	cp.add_child(UI.stars(app.stars_of(id), 22))
	card_box.add_child(cp)
	card_box.add_child(UI.para(String(d["story"]), 16, UI.TEXT))
	var nf = d.get("new_feature", null)
	if nf is Dictionary:
		var c: Array = UI.card("", "Callout", 6)
		var nh := UI.hbox(10)
		nh.add_child(UI.chip("YENİ", UI.ORANGE_L, Color("3A2413")))
		var nt := UI.label(String(nf["title"]), 16, Color.WHITE)
		nt.add_theme_font_override("font", UI.bold())
		nh.add_child(nt)
		c[1].add_child(nh)
		c[1].add_child(UI.para(String(nf["text"]), 16, UI.TEXT))
		card_box.add_child(c[0])
	var g := UI.vbox(8)
	g.add_child(UI.caps_label("Hedefler"))
	var texts: Array = d["goals"]["texts"]
	for k in 3:
		var row := UI.hbox(10)
		var sl := UI.label(UI.stars_text(k + 1, k + 1), 16, UI.STAR)
		sl.custom_minimum_size.x = UI.stars_width()
		row.add_child(sl)
		var gt := UI.para(String(texts[k]), 16, UI.TEXT)
		gt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(gt)
		g.add_child(row)
	card_box.add_child(g)
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_theme_constant_override("v_separation", 8)
	for item in _limits(id, d["limits"]):
		chips.add_child(UI.chip(String(item), UI.TEXT, UI.PANEL2))
	card_box.add_child(chips)
	if locked:
		card_box.add_child(UI.para("Kilitli: önceki seviyeden en az bir yıldız al.", 16, UI.RED))
	var go := UI.button("Brifinge geç  →", "Primary", _open_level.bind(id, "briefing"))
	go.disabled = locked
	cta_box.add_child(go)
	if app.academy_of(id) == "surus":
		var drive := UI.button("Önce sen sür: Ajan ol", "", _open_level.bind(id, "manual"))
		drive.disabled = locked
		cta_box.add_child(drive)


## Seviyenin sınırları, rozet metni olarak
func _limits(id: String, lim: Dictionary) -> Array:
	var out := []
	if app.is_space(id) or app.is_robot(id) or app.is_plane(id) or app.is_flight(id):
		out.append("BÜTÇE %d TUR" % int(lim["rounds"]))
	else:
		out.append("BÜTÇE %d NESİL" % int(lim.get("generations", 0)))
	if app.is_space(id):
		out.append("%d PARALEL ROKET" % int(lim.get("max_rockets", 32)))
	elif app.is_robot(id):
		out.append("%d PARALEL ROBOT" % int(lim.get("max_robots", 64)))
	elif app.is_plane(id):
		out.append("%d PARALEL UÇAK" % int(lim.get("max_planes", 64)))
	else:
		var points := float(lim.get("sensor_points", 0.0))
		if points > 0.0 or not app.is_flight(id):
			out.append("SENSÖR PUANI ≤ %s" % UI.num(points, 0))
	out.append("BEYİN ≤ %d NÖRON" % int(lim["max_neurons"]))
	return out


func _open_level(id: String, where: String) -> void:
	app.select_level(id)
	if where == "manual":
		app.go("training", {"mode": "manual", "back": "map"})
	else:
		app.go(where)


## Haritada diğer akademiye geç
func _switch_academy(which: String) -> void:
	app.academy = which
	app.go("map")
