extends RefCounted
## Atölye üst çubuğu: bütün ekranların ortak çerçevesi (56 birim yüksek, ekranın en üstünde).
## - `global_bar`: harita ve ayarlar. Solda "NN-SIM / bölüm", ortada ana bölümler (Akademi, Serbest
##   sürüş, Ayarlar), sağda bütün akademilerin toplam yıldızı.
## - `level_bar`: seviye ekranları. Solda "NN-SIM / akademi / seviye", ortada adım çizgisi (Brifing →
##   Garaj → Eğitim → Sınav → Sonuç; geçilen adımlar işaretli, bulunulan adımın altı turuncu), sağda
##   seviyenin yıldızları.

const UI := preload("res://academy/ui.gd")

const ACADEMIES := ["surus", "ucus", "ucak", "robot", "uzay"]
const ACADEMY_SHORT := {"surus": "SÜRÜŞ", "ucus": "UÇUŞ", "ucak": "UÇAK", "robot": "ROBOT", "uzay": "UZAY ÜSSÜ"}
const STEPS := [["briefing", "BRİFİNG"], ["garage", "GARAJ"], ["training", "EĞİTİM"], ["exam", "SINAV"], ["result", "SONUÇ"]]


static func _bar() -> PanelContainer:
	var p := PanelContainer.new()
	var s := UI.box(Color(0.031, 0.071, 0.149, 0.92), Color(0, 0, 0, 0), 0, 0, 0)
	s.border_color = Color(0.49, 0.83, 0.99, 0.18)
	s.border_width_bottom = 1
	s.content_margin_left = 28
	s.content_margin_right = 28
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size.y = 56
	return p


## "NN-SIM / A / B": son parça beyaz
static func _crumb(parts: Array) -> HBoxContainer:
	var h := UI.hbox(0)
	h.add_child(UI.caps_label("NN-SIM", UI.ORANGE))
	for i in parts.size():
		h.add_child(UI.caps_label("  /  ", UI.DIM))
		h.add_child(UI.caps_label(String(parts[i]), Color.WHITE if i == parts.size() - 1 else UI.MUTED))
	return h


## Sekme gibi düğme: dar büyük harf; seçiliyse beyaz ve altı turuncu
static func _tab(text: String, active: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", UI.caps())
	b.add_theme_font_size_override("font_size", UI.sz(16))
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0, 0, 0, 0)
		s.content_margin_left = 2
		s.content_margin_right = 2
		s.content_margin_top = 16
		s.content_margin_bottom = 14
		if active:
			s.border_color = UI.ORANGE
			s.border_width_bottom = 2
		b.add_theme_stylebox_override(st, s)
	b.add_theme_color_override("font_color", Color.WHITE if active else UI.MUTED)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


## Harita ve ayarların üst çubuğu. `active`: "map" ya da "settings"
static func global_bar(app, active: String) -> PanelContainer:
	var p := _bar()
	var h := UI.hbox(28)
	p.add_child(h)
	h.add_child(_crumb(["AKADEMİ" if active == "map" else "AYARLAR"]))
	h.add_child(UI.spacer())
	var nav := UI.hbox(28)
	nav.add_child(_tab("AKADEMİ", active == "map", func() -> void: app.go("map")))
	nav.add_child(_tab("SERBEST SÜRÜŞ", false, func() -> void: app.get_tree().change_scene_to_file("res://main.tscn")))
	nav.add_child(_tab("AYARLAR", active == "settings", func() -> void: app.go("settings")))
	h.add_child(nav)
	h.add_child(UI.spacer())
	var got := 0
	var most := 0
	for a in ACADEMIES:
		if not app.academy_levels(a).is_empty():
			got += app.total_stars(a)
			most += app.max_stars(a)
	var st := UI.label("★ %d / %d" % [got, most], 18, Color.WHITE)
	st.add_theme_font_override("font", UI.cond())
	st.tooltip_text = "Bütün akademilerin yıldızları. \"Ödülü Sen Yaz\" seviyeleri isteğe bağlıdır: yıldızları bu sayıya katılmaz."
	st.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(st)
	return p


## Seviye ekranlarının üst çubuğu. `step`: "briefing", "garage", "training", "exam", "result" ya da ""
static func level_bar(app, id: String, step: String) -> PanelContainer:
	var p := _bar()
	var h := UI.hbox(28)
	p.add_child(h)
	var d: Dictionary = app.level_def(id)
	var acad: String = app.academy_of(id)
	h.add_child(_crumb([ACADEMY_SHORT.get(acad, acad), "%02d · %s" % [int(d.get("number", 0)), UI.upper(String(d.get("title", "")))]]))
	h.add_child(UI.spacer())
	var steps := UI.hbox(22)
	# Adımların dışındaki ekranda (Ajan ol) hiçbir adım işaretlenmez
	var reached := step != ""
	for s in STEPS:
		var key: String = s[0]
		var here := key == step
		var txt := "%02d %s" % [STEPS.find(s) + 1, s[1]]
		if reached and not here:
			txt += " ✓"
		var l := UI.caps_label(txt, Color.WHITE if here else (UI.MUTED if reached else UI.DIM))
		if here:
			var u := PanelContainer.new()
			var us := StyleBoxFlat.new()
			us.bg_color = Color(0, 0, 0, 0)
			us.border_color = UI.ORANGE
			us.border_width_bottom = 2
			us.content_margin_top = 16
			us.content_margin_bottom = 14
			u.add_theme_stylebox_override("panel", us)
			u.add_child(l)
			steps.add_child(u)
			reached = false
		else:
			steps.add_child(l)
	h.add_child(steps)
	h.add_child(UI.spacer())
	var n: int = app.stars_of(id)
	var st := UI.label("★ %d / 3" % n, 18, Color.WHITE if n > 0 else UI.MUTED)
	st.add_theme_font_override("font", UI.cond())
	h.add_child(st)
	return p
