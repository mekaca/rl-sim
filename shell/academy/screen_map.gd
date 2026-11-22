extends Control
## Akademi haritası (oyunun ana ekranı):
## - Arkada seçili seviyenin canlı 3D dünyası (vitrin.gd): başlangıç çizgisindeki arabalar ya da kalkış
##   pistinin üstünde süzülen drone'lar.
## - Üstte logo, akademi sekmeleri (Sürüş, Uçuş), toplam yıldız, Kavramlar, Serbest sürüş, Ayarlar.
## - Solda seçili seviyenin paneli: ortam, ad, yıldızlar, hikâye, yeni özellik, hedefler, bütçe; tek
##   ana düğme ("Brifinge geç").
## - Altta seviye şeridi (seviye_seridi.gd) ve dış kaynaklı varlıkların atfı.
## - Kavramlar: öğrenilen kavramlar koleksiyonu (geçilmemiş seviyelerinki kilitli).

const UI := preload("res://academy/ui.gd")
const Atmosfer := preload("res://academy/atmosfer.gd")
const Vitrin := preload("res://academy/vitrin.gd")
const Seridi := preload("res://academy/seviye_seridi.gd")
const CREDITS := "Araba modeli: “Car Concept”, Eric Chadwick, © 2024 Darmstadt Graphics Group GmbH, " \
		+ "CC BY 4.0 (creativecommons.org/licenses/by/4.0); kaynak: github.com/KhronosGroup/glTF-Sample-Assets. " \
		+ "Oyun için değiştirildi: logolar çıkarıldı, ölçüsü ve ayrıntısı uyarlandı. " \
		+ "Dokular ve gökyüzü: Poly Haven (CC0). Yazı tipi: Barlow (OFL)."

## Sürüş seviyelerinin ortamı (atmosfer.gd'deki hava adına göre): simge, kısa ad
const LOOKS := {
	"kir_ogle": ["gunes", "Öğle · kır yolu"],
	"cayir_sabah": ["sabah", "Sabah · çayır"],
	"tepe_ogle": ["tepe", "Öğle · tepeler"],
	"gun_batimi": ["gun_batimi", "Gün batımı"],
	"sehir_bulutlu": ["bulut", "Bulutlu · şehir"],
	"sehir_gunesli": ["gunes", "Güneşli · okul caddesi"],
	"sehir_gece_yagmur": ["yagmur", "Gece · yağmur"],
	"sehir_merkez": ["sehir", "Şehir merkezi"],
}
## Uçuş seviyelerinin şerit simgesi (seviyenin konusu)
const FLIGHT_ICONS := {"ucus_01": "hedef", "ucus_02": "kapi", "ucus_03": "kapi", "ucus_04": "ruzgar", "ucus_05": "agac", "ucus_06": "pil"}

var app
var vitrin
var road
var card_box: VBoxContainer
var cta_box: VBoxContainer
var concepts: Control
var selected_id := ""


func open(_args: Dictionary) -> void:
	# Arka: canlı 3D vitrin ve okunurluk için kararan kenarlar
	vitrin = Vitrin.new()
	vitrin.app = app
	add_child(vitrin)
	vitrin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UI.shade("left", 0.56, 0.94))
	add_child(UI.shade("bottom", 0.34, 0.95))
	add_child(UI.shade("top", 0.17, 0.75))

	var root := UI.vbox(14)
	var m := UI.margin(root, 34, 20, 34, 12)
	add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# ---------------------------------------------------------------- üst çubuk
	var top := UI.hbox(10)
	top.add_child(_logo())
	var gap := Control.new()
	gap.custom_minimum_size.x = 22
	top.add_child(gap)
	for item in [["surus", "Sürüş Akademisi", "araba"], ["ucus", "Uçuş Akademisi", "drone"]]:
		var ab := UI.icon_button(item[1], item[2], "Tab")
		ab.toggle_mode = true
		ab.button_pressed = app.academy == item[0]
		ab.disabled = item[0] == "ucus" and app.flight_levels.is_empty()
		ab.pressed.connect(_switch_academy.bind(String(item[0])))
		top.add_child(ab)
	top.add_child(UI.spacer())
	var total: int = app.academy_levels().size() * 3
	top.add_child(UI.badge("yildiz", "%d / %d" % [app.total_stars(app.academy), total], UI.STAR, Color(0.06, 0.08, 0.11, 0.85)))
	top.add_child(UI.icon_button("Kavramlar", "kitap", "Ghost", _toggle_concepts))
	var fd := UI.icon_button("Serbest sürüş", "lab", "Ghost", _free_drive)
	fd.tooltip_text = "Deneysel serbest mod: araba, drone, robot ve uçak; ödül kodu ve algoritma açık."
	top.add_child(fd)
	top.add_child(UI.icon_button("Ayarlar", "ayar", "Ghost", func() -> void: app.go("settings")))
	root.add_child(top)

	# ---------------------------------------------------------------- orta: seviye paneli
	var mid := UI.hbox(0)
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(mid)
	var g: Array = UI.glass(14)
	var panel: PanelContainer = g[0]
	panel.custom_minimum_size.x = 590
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	g[1].add_child(scroll)
	card_box = UI.vbox(10)
	card_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(card_box)
	cta_box = UI.vbox(10)
	g[1].add_child(cta_box)
	mid.add_child(UI.spacer())

	# ---------------------------------------------------------------- alt: seviye şeridi ve atıf
	road = Seridi.new()
	road.custom_minimum_size.y = 122
	road.picked.connect(_on_pick)
	root.add_child(road)
	# Dış kaynaklı varlıkların atfı (araba modeli CC BY 4.0: atıf ve değişiklik notu zorunlu;
	# ayrıntı: assets/LISANS.md)
	var cr := UI.para(CREDITS, 11, Color(UI.DIM.r, UI.DIM.g, UI.DIM.b, 0.9))
	root.add_child(cr)

	# Kavramlar koleksiyonu (üst katman)
	concepts = _make_concepts()
	add_child(concepts)
	concepts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	concepts.visible = false

	_refresh_nodes()
	selected_id = app.next_level_id()
	if app.level_id != "" and app.level_index(app.level_id) >= 0 and app.is_flight(app.level_id) == (app.academy == "ucus"):
		selected_id = app.level_id
	_show_level(selected_id)


## Esc: kavramlar açıksa kapatır
func go_back() -> void:
	if concepts != null and concepts.visible:
		_toggle_concepts()


func _logo() -> Control:
	var h := UI.hbox(10)
	var mark := PanelContainer.new()
	var ms := UI.slant_box(UI.accent, 9, 2)
	mark.add_theme_stylebox_override("panel", ms)
	var ml := Label.new()
	ml.text = "NN"
	ml.add_theme_font_override("font", UI.display_italic())
	ml.add_theme_font_size_override("font_size", 24)
	ml.add_theme_color_override("font_color", UI.accent_ink)
	mark.add_child(ml)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(mark)
	var v := UI.vbox(-6)
	var w := Label.new()
	w.text = "SIM"
	w.add_theme_font_override("font", UI.display_italic())
	w.add_theme_font_size_override("font_size", 30)
	w.add_theme_color_override("font_color", UI.TEXT)
	v.add_child(w)
	var sub := Label.new()
	sub.text = UI.upper("Yapay zekâ akademisi")
	sub.add_theme_font_override("font", UI.caps())
	sub.add_theme_font_size_override("font_size", 11)
	sub.add_theme_color_override("font_color", UI.MUTED)
	v.add_child(sub)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	return h


## Seviyenin ortamı: [simge, kısa ad]
func _look(d: Dictionary) -> Array:
	var id := String(d.get("id", ""))
	if app.is_flight(id):
		var base: Array = LOOKS.get(String(d.get("look", "")), ["gunes", "Açık hava"])
		var txt: String = base[1]
		# Çekirdek bu alanları her seviyede yazar: rüzgârsızda boş, pilsizde 0
		if d.get("wind", null) != null:
			txt += " · rüzgâr"
		if float(d.get("battery_j", 0.0)) > 0.0:
			txt += " · sınırlı pil"
		return [FLIGHT_ICONS.get(id, base[0]), txt]
	var look_name: String = Atmosfer.LEVELS.get(id, "sehir_gece_yagmur" if bool(d.get("night", false)) else "kir_ogle")
	return LOOKS.get(look_name, ["gunes", "Açık hava"])


func _refresh_nodes() -> void:
	var list := []
	var next: String = app.next_level_id()
	for l in app.academy_levels():
		var d: Dictionary = l["def"]
		list.append({"number": d["number"], "title": d["title"], "stars": app.stars_of(d["id"]),
			"locked": not app.unlocked(d["id"]), "next": d["id"] == next, "icon": _look(d)[0]})
	road.set_nodes(list)


func _on_pick(i: int) -> void:
	_show_level(app.academy_levels()[i]["def"]["id"])


func _show_level(id: String) -> void:
	selected_id = id
	road.selected = app.level_index(id)
	for c in card_box.get_children():
		c.queue_free()
	for c in cta_box.get_children():
		c.queue_free()
	var e: Dictionary = app.level_entry(id)
	if e.is_empty():
		return
	var d: Dictionary = e["def"]
	vitrin.show_level(id)
	var locked: bool = not app.unlocked(id)
	var flight: bool = app.is_flight(id)
	var look := _look(d)

	# Seviye numarası ve ortam
	var head := UI.hbox(10)
	var lv := Label.new()
	lv.text = "SEVİYE %02d" % int(d["number"])
	lv.add_theme_font_override("font", UI.caps())
	lv.add_theme_font_size_override("font_size", 16)
	lv.add_theme_color_override("font_color", UI.accent_l)
	head.add_child(lv)
	head.add_child(UI.spacer())
	head.add_child(UI.badge(look[0], look[1], UI.TEXT2, Color(1, 1, 1, 0.06)))
	card_box.add_child(head)
	# Ad
	var t := UI.title(String(d["title"]), 54, UI.TEXT, true)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_box.add_child(t)
	# Yıldızlar ve en iyi sonuç
	var sr := UI.hbox(12)
	sr.add_child(UI.stars(app.stars_of(id), 24))
	var p: Dictionary = app.progress.get(id, {})
	if p.get("best_lap", null) != null:
		sr.add_child(UI.icon_label("saat", "En iyi tur %s sn" % UI.num(float(p["best_lap"])), 15, UI.TEXT2))
	elif p.get("best_time", null) != null:
		sr.add_child(UI.icon_label("saat", "En iyi süre %s sn" % UI.num(float(p["best_time"])), 15, UI.TEXT2))
	card_box.add_child(sr)
	card_box.add_child(UI.icon_label("kitap", String(d["concept"]), 15, UI.SKY_L if not flight else UI.ORANGE_L))
	card_box.add_child(UI.para(d["story"], 15, UI.TEXT2))
	# Yeni özellik
	var nf = d.get("new_feature", null)
	if nf is Dictionary:
		var c: Array = UI.card("", "Callout", 4)
		var nt := Label.new()
		nt.text = UI.upper("Yeni · " + String(nf["title"]))
		nt.add_theme_font_override("font", UI.cond())
		nt.add_theme_font_size_override("font_size", 18)
		nt.add_theme_color_override("font_color", UI.accent_l)
		nt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		c[1].add_child(nt)
		c[1].add_child(UI.para(nf["text"], 13, UI.TEXT2))
		card_box.add_child(c[0])
	# Hedefler: kazanılanların yanında onay
	card_box.add_child(UI.section("Hedefler"))
	var texts: Array = d["goals"]["texts"]
	var got: int = app.stars_of(id)
	for k in 3:
		var row := UI.hbox(10)
		var st := UI.hbox(1)
		st.custom_minimum_size.x = 58
		for s in k + 1:
			st.add_child(UI.icon("yildiz", 16, UI.STAR if got > k else Color(UI.STAR.r, UI.STAR.g, UI.STAR.b, 0.55)))
		row.add_child(st)
		var tx := UI.para(texts[k], 15, UI.TEXT if got <= k else UI.MUTED)
		tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(tx)
		if got > k:
			row.add_child(UI.icon("onay", 18, UI.GREEN))
		card_box.add_child(row)
	# Bütçe ve kurallar brifingde; burada yalnızca seçim için gerekenler

	# Ana düğme (sürüşte yanında "Ajan ol")
	if locked:
		cta_box.add_child(UI.badge("kilit", "Kilitli: önceki seviyeden en az bir yıldız al.", UI.RED, Color(1, 0.39, 0.39, 0.1)))
	var row := UI.hbox(10)
	var go := UI.button("Brifinge geç  →", "Primary", _open_level.bind(id, "briefing"))
	go.disabled = locked
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(go)
	if not flight:
		var drive := UI.icon_button("Önce sen sür: Ajan ol", "araba", "", _open_level.bind(id, "manual"))
		drive.disabled = locked
		drive.custom_minimum_size.y = 50
		drive.tooltip_text = "Arabayı klavyeyle sen sür; sensörlerin gördüğüyle sürmeyi dene."
		row.add_child(drive)
	cta_box.add_child(row)


func _open_level(id: String, where: String) -> void:
	app.select_level(id)
	if where == "manual":
		app.go("training", {"mode": "manual", "back": "map"})
	else:
		app.go(where)


## Haritada diğer akademiye geç
func _switch_academy(which: String) -> void:
	if which == app.academy:
		return
	app.academy = which
	app.go("map")


func _free_drive() -> void:
	get_tree().change_scene_to_file("res://main.tscn")


# ------------------------------------------------------------------ kavramlar

func _toggle_concepts() -> void:
	concepts.visible = not concepts.visible
	if concepts.visible:
		concepts.modulate.a = 0.0
		var tw := concepts.create_tween()
		tw.tween_property(concepts, "modulate:a", 1.0, 0.18)


func _on_dim_input(ev: InputEvent) -> void:
	var mb := ev as InputEventMouseButton
	if mb != null and mb.pressed:
		_toggle_concepts()


## Öğrenilen kavramlar: her seviyenin kavramı bir kart; geçilmemiş seviyeninki kilitli
func _make_concepts() -> Control:
	var layer := Control.new()
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.05, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(_on_dim_input)
	layer.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var g: Array = UI.glass(14)
	var panel: PanelContainer = g[0]
	panel.custom_minimum_size = Vector2(880, 0)
	layer.add_child(panel)
	UI.pin(panel, "center")
	var head := UI.hbox(10)
	var levels: Array = app.academy_levels()
	var learned := 0
	for l in levels:
		if app.stars_of(l["def"]["id"]) > 0:
			learned += 1
	var tv := UI.vbox(0)
	tv.add_child(UI.title("Kavramlar", 40, UI.TEXT, true))
	tv.add_child(UI.label("%d / %d kavram öğrenildi · her geçtiğin seviye bir kart açar" % [learned, levels.size()], 14, UI.MUTED))
	head.add_child(tv)
	head.add_child(UI.spacer())
	head.add_child(UI.icon_button("Kapat", "carpi", "Ghost", _toggle_concepts))
	g[1].add_child(head)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	for l in levels:
		var d: Dictionary = l["def"]
		var open_: bool = app.stars_of(d["id"]) > 0
		var c := PanelContainer.new()
		var sb := UI.panel_box(Color(1, 1, 1, 0.05) if open_ else Color(1, 1, 1, 0.025), 12, 14, 0, 0.06)
		if open_:
			sb.border_color = UI.accent
			sb.border_width_left = 3
		c.add_theme_stylebox_override("panel", sb)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var row := UI.hbox(12)
		var n := Label.new()
		n.text = "%02d" % int(d["number"])
		n.add_theme_font_override("font", UI.display())
		n.add_theme_font_size_override("font_size", 30)
		n.add_theme_color_override("font_color", UI.accent_l if open_ else UI.DIM)
		row.add_child(n)
		var v := UI.vbox(2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(UI.label(String(d["title"]), 13, UI.MUTED))
		if open_:
			v.add_child(UI.para(String(d["concept"]), 16, UI.TEXT))
		else:
			v.add_child(UI.icon_label("kilit", "Bu seviyeyi geçince açılır", 15, UI.DIM))
		row.add_child(v)
		c.add_child(row)
		grid.add_child(c)
	g[1].add_child(grid)
	return layer
