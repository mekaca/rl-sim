extends Control
## Akademi haritası: üstte akademi seçici (Sürüş: arabalar, Uçuş: drone, Uçak: pervaneli uçak, Robot:
## dört bacaklı robot, Uzay Üssü: Ay'a ve Mars'a inen roket; düğmelerde kısa adlar, tam adı ipucunda);
## kıvrılan yol üstünde seçili akademinin seviyeleri, yıldızlar, kilitler; seçili seviyenin kartı
## (seviyenin kavramı seviye geçilince açılır; kesif.gd); öğrenilen kavramlar.

const UI := preload("res://academy/ui.gd")
const Charts := preload("res://academy/charts.gd")
const Kesif := preload("res://academy/kesif.gd")
const CREDITS := "Araba modeli: “Car Concept”, Eric Chadwick, © 2024 Darmstadt Graphics Group GmbH, " \
		+ "CC BY 4.0 (creativecommons.org/licenses/by/4.0); kaynak: github.com/KhronosGroup/glTF-Sample-Assets. " \
		+ "Oyun için değiştirildi: logolar çıkarıldı, ölçüsü ve ayrıntısı uyarlandı. " \
		+ "Dokular ve gökyüzü: Poly Haven (CC0)."

var app
var road
var card_box: VBoxContainer
var selected_id := ""


func open(_args: Dictionary) -> void:
	var root := UI.vbox(18)
	add_child(UI.margin(root, 28, 20, 28, 24))
	get_child(0).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Üst çubuk
	var top := UI.hbox(14)
	top.add_child(UI.label("NN-SIM", 24, UI.ORANGE, true))
	var pick := UI.hbox(4)
	# Beş akademi küçük pencerede de bir çubuğa sığsın diye düğmelerde kısa adlar; tam adı ipucunda
	for item in [["surus", "Sürüş", "Sürüş Akademisi · arabalar · evrimle öğrenme"],
			["ucus", "Uçuş", "Uçuş Akademisi · drone'lar · pekiştirmeli öğrenme (PPO)"],
			["ucak", "Uçak", "Uçak Akademisi · pervaneli eğitim uçağı · pekiştirmeli öğrenme (PPO)"],
			["robot", "Robot", "Robot Laboratuvarı · dört bacaklı robot köpek · pekiştirmeli öğrenme (PPO)"],
			["uzay", "Uzay Üssü", "Uzay Üssü · Ay'a ve Mars'a inen roket · pekiştirmeli öğrenme (PPO)"]]:
		var ab := UI.button(item[1], "Toggle")
		ab.toggle_mode = true
		ab.button_pressed = app.academy == item[0]
		ab.custom_minimum_size = Vector2(76, 38)
		ab.tooltip_text = item[2]
		ab.set_meta("akademi", item[0])
		ab.disabled = app.academy_levels(item[0]).is_empty()
		ab.pressed.connect(_switch_academy.bind(String(item[0])))
		pick.add_child(ab)
	top.add_child(pick)
	top.add_child(UI.spacer())
	var nav := UI.hbox(6)
	for item in [["Akademi", true, true], ["Serbest sürüş", false, true], ["Ajanlarım", false, false], ["Ayarlar", false, true]]:
		var b := UI.button(item[0], "Toggle")
		b.toggle_mode = true
		b.button_pressed = item[1]
		b.disabled = not item[2]
		b.custom_minimum_size = Vector2(108, 38)
		if item[0] == "Serbest sürüş":
			b.pressed.connect(_free_drive)
		if item[0] == "Ayarlar":
			b.pressed.connect(func() -> void: app.go("settings"))
		if not item[2]:
			b.tooltip_text = "Yakında"
		nav.add_child(b)
	top.add_child(nav)
	top.add_child(UI.spacer())
	# İsteğe bağlı "Ödülü Sen Yaz" seviyesi (free_garage) toplamda sayılmaz
	var star_chip := UI.chip("★  %d / %d yıldız" % [app.total_stars(app.academy), app.max_stars(app.academy)], UI.STAR, UI.RAISED)
	star_chip.tooltip_text = "Akademinin yıldızları. \"Ödülü Sen Yaz\" seviyesi isteğe bağlıdır: yıldızları bu sayıya katılmaz."
	top.add_child(star_chip)
	root.add_child(top)

	var body := UI.hbox(18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	# Sol: harita ve kavramlar
	var left := UI.vbox(16)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.55
	body.add_child(left)
	var mc: Array = UI.card("AKADEMİ HARİTASI")
	mc[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(mc[0])
	road = Charts.RoadMap.new()
	road.size_flags_vertical = Control.SIZE_EXPAND_FILL
	road.picked.connect(_on_pick)
	mc[1].add_child(road)
	var kc: Array = UI.card("ÖĞRENDİĞİN KAVRAMLAR")
	left.add_child(kc[0])
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	var any := false
	for l in app.academy_levels():
		var d: Dictionary = l["def"]
		if app.stars_of(d["id"]) > 0:
			flow.add_child(UI.chip(d["concept"], UI.ORANGE_XL, Color("2A1A0E")))
			any = true
	if not any:
		flow.add_child(UI.label("Henüz yok: ilk seviyeyi geçince burada görünecek.", 14, UI.DIM))
	kc[1].add_child(flow)
	# Dış kaynaklı varlıkların atfı (araba modeli CC BY 4.0: atıf ve değişiklik notu zorunlu;
	# ayrıntı: assets/LISANS.md)
	left.add_child(UI.para(CREDITS, 12, UI.DIM))

	# Sağ: seçili seviyenin kartı
	var right := PanelContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.0
	body.add_child(right)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	card_box = UI.vbox(14)
	card_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(card_box)

	_refresh_nodes()
	selected_id = app.next_level_id()
	if app.level_id != "" and app.level_index(app.level_id) >= 0 and app.academy_of(app.level_id) == app.academy:
		selected_id = app.level_id
	_show_level(selected_id)


func _refresh_nodes() -> void:
	var nodes := []
	var next: String = app.next_level_id()
	for l in app.academy_levels():
		var d: Dictionary = l["def"]
		nodes.append({"number": d["number"], "title": d["title"], "stars": app.stars_of(d["id"]),
			"locked": not app.unlocked(d["id"]), "next": d["id"] == next})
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
	var e: Dictionary = app.level_entry(id)
	if e.is_empty():
		return
	var d: Dictionary = e["def"]
	var locked: bool = not app.unlocked(id)
	card_box.add_child(UI.label("SEVİYE %d%s" % [int(d["number"]), " · İSTEĞE BAĞLI" if bool(d.get("free_garage", false)) else ""], 13, UI.MUTED, true))
	card_box.add_child(UI.label(d["title"], 34, UI.TEXT, true))
	var cp := UI.hbox(8)
	# Kavram seviye geçilince açılır (önce oyuncu kendisi keşfetsin)
	cp.add_child(Kesif.concept_chip(app, id))
	cp.add_child(UI.stars(app.stars_of(id), 18))
	card_box.add_child(cp)
	card_box.add_child(UI.para(d["story"], 16, UI.TEXT2))
	if app.is_space(id):
		var pl := String(d.get("planet", "ay"))
		var xp := String(d.get("exam_planet", "ay"))
		var names := {"ay": "Ay", "mars": "Mars", "ikisi": "Ay ve Mars"}
		var prow := UI.hbox(8)
		prow.add_child(UI.chip("Eğitim: %s · Sınav: %s" % [names.get(pl, pl), names.get(xp, xp)], UI.ORANGE_L if xp == "mars" else UI.SKY_L, Color("1C2734")))
		card_box.add_child(prow)
	var nf = d.get("new_feature", null)
	if nf is Dictionary:
		var c: Array = UI.card("", "Callout", 6)
		c[1].add_child(UI.label("Yeni: " + String(nf["title"]), 16, UI.ORANGE_L, true))
		c[1].add_child(UI.para(nf["text"], 14, Color("D9C3AE")))
		card_box.add_child(c[0])
	var g: Array = UI.card("HEDEFLER", "Card2", 8)
	var texts: Array = d["goals"]["texts"]
	for k in 3:
		var row := UI.hbox(10)
		var sl := UI.label(UI.stars_text(k + 1, k + 1), 15, UI.STAR)
		sl.custom_minimum_size.x = 52
		row.add_child(sl)
		var t := UI.para(texts[k], 15, UI.TEXT)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(t)
		g[1].add_child(row)
	card_box.add_child(g[0])
	var lim: Dictionary = d["limits"]
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	var items: Array
	if app.is_space(id):
		items = [["Eğitim bütçesi", "%d tur" % int(lim["rounds"])],
			["Paralel roket", "en çok %d" % int(lim.get("max_rockets", 32))],
			["Beyin", "≤ %d nöron" % int(lim["max_neurons"])]]
	elif app.is_robot(id):
		items = [["Eğitim bütçesi", "%d tur" % int(lim["rounds"])],
			["Paralel robot", "en çok %d" % int(lim.get("max_robots", 64))],
			["Beyin", "≤ %d nöron" % int(lim["max_neurons"])]]
	elif app.is_plane(id):
		# Uçakta sensör bütçesi yok: göstergeler sabit
		items = [["Eğitim bütçesi", "%d tur" % int(lim["rounds"])],
			["Paralel uçak", "en çok %d" % int(lim.get("max_planes", 64))],
			["Beyin", "≤ %d nöron" % int(lim["max_neurons"])]]
	else:
		var budget := "%d tur" % int(lim["rounds"]) if app.is_flight(id) else "%d nesil" % int(lim.get("generations", 0))
		var points := float(lim.get("sensor_points", 0.0))
		items = [["Eğitim bütçesi", budget],
			["Sensör puanı", "en çok %s" % UI.num(points, 0) if points > 0.0 or not app.is_flight(id) else "yok"],
			["Beyin", "≤ %d nöron" % int(lim["max_neurons"])]]
	for item in items:
		var c: Array = UI.card("", "Card2", 2)
		c[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c[1].add_child(UI.label(item[0], 12, UI.MUTED))
		c[1].add_child(UI.label(item[1], 17, UI.TEXT, true))
		grid.add_child(c[0])
	card_box.add_child(grid)
	if locked:
		card_box.add_child(UI.para("Kilitli: önceki seviyeden en az bir yıldız al.", 15, UI.RED))
	var go := UI.button("Brifinge geç", "Primary", _open_level.bind(id, "briefing"))
	go.disabled = locked
	card_box.add_child(go)
	if app.academy_of(id) == "surus":
		var drive := UI.button("Önce sen sür: Ajan ol", "", _open_level.bind(id, "manual"))
		drive.disabled = locked
		card_box.add_child(drive)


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


func _free_drive() -> void:
	get_tree().change_scene_to_file("res://main.tscn")
