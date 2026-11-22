extends Control
## Ayarlar: grafik kalitesi (Düşük, Orta, Yüksek, Ultra), kare hızı sınırı, ekran kipi (pencere, tam
## ekran), ses düzeyi. Seçimler user://ayarlar.json'a yazılır (ayarlar.gd). Kalite bir sonraki 3D
## görünümde, diğerleri hemen geçerli olur. Sağda bu makinenin donanımı, kısayollar ve lisanslar.

const UI := preload("res://academy/ui.gd")
const Ayarlar := preload("res://academy/ayarlar.gd")
const Ses := preload("res://academy/ses.gd")

var app
var quality_list: VBoxContainer
var fps_row: HBoxContainer
var fps_note: Label
var screen_row: HBoxContainer


func open(_args: Dictionary) -> void:
	var root := UI.vbox(18)
	var m := UI.margin(root, 34, 20, 34, 24)
	add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var top := UI.hbox(16)
	top.add_child(UI.button("←  Akademi", "Ghost", func() -> void: app.go("map")))
	top.add_child(UI.title("Ayarlar", 44, UI.TEXT, true))
	top.add_child(UI.spacer())
	root.add_child(top)

	var body := UI.hbox(18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = 1.9
	body.add_child(scroll)
	var left := UI.vbox(16)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(left)

	# Grafik kalitesi
	var qc: Array = UI.card("Grafik kalitesi", "", 12)
	qc[1].add_child(UI.para("Gerçekçi görünüm ekran kartını yorar. Oyun takılıyorsa bir alt düzeyi seç; seçim bir sonraki eğitim ekranında geçerli olur. Eğitimin sonucu kaliteden etkilenmez: simülasyon her düzeyde aynıdır.", 15))
	quality_list = UI.vbox(8)
	qc[1].add_child(quality_list)
	left.add_child(qc[0])
	_fill_quality()

	# Kare hızı sınırı
	var fc: Array = UI.card("Kare hızı sınırı", "", 12)
	fc[1].add_child(UI.para("Saniyede en çok kaç kare çizileceği. Sınır ekran kartını serin ve sessiz tutar; eğitimin hızını değiştirmez. Pencere arka plandayken oyun saniyede 30 kareyle çizer.", 15))
	fps_row = UI.hbox(8)
	fc[1].add_child(fps_row)
	fps_note = UI.para("", 14, UI.MUTED)
	fc[1].add_child(fps_note)
	left.add_child(fc[0])
	_fill_fps()

	# Ekran ve ses
	var two := UI.hbox(16)
	var sc: Array = UI.card("Ekran", "", 12)
	sc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	screen_row = UI.hbox(8)
	sc[1].add_child(screen_row)
	sc[1].add_child(UI.icon_label("bilgi", "F11 ile her ekranda değişir.", 14, UI.MUTED))
	two.add_child(sc[0])
	_fill_screen()
	var ac: Array = UI.card("Ses", "", 12)
	ac[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vol: Array = UI.slider_row("Ses düzeyi", 0, 100, 5, roundf(Ayarlar.volume * 100.0),
		func(x: float) -> String: return "kapalı" if x <= 0.0 else "%%%d" % int(x),
		func(x: float) -> void: Ayarlar.set_volume(x / 100.0))
	ac[1].add_child(vol[0])
	var test := UI.icon_button("Dene", "ses", "", func() -> void: Ses.play("basari"))
	test.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ac[1].add_child(test)
	two.add_child(ac[0])
	left.add_child(two)

	# Sağ: makine, kısayollar, lisanslar
	var right := UI.vbox(16)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var mc: Array = UI.card("Bu bilgisayar", "", 10)
	mc[1].add_child(UI.icon_label("simsek", OS.get_processor_name().strip_edges(), 15, UI.TEXT2, UI.accent))
	mc[1].add_child(UI.icon_label("ekran", RenderingServer.get_video_adapter_name(), 15, UI.TEXT2, UI.accent))
	mc[1].add_child(UI.label("Önerilen kalite: %s" % Ayarlar.NAMES[Ayarlar.default_quality()], 14, UI.MUTED))
	if no_save_note() != "":
		mc[1].add_child(UI.para(no_save_note(), 13, UI.CONE))
	right.add_child(mc[0])
	var kc: Array = UI.card("Kısayollar", "", 8)
	for row in [["F11", "Tam ekran"], ["Esc", "Geri"], ["↑ ↓ ← →  ya da  W S A D", "Ajan ol: arabayı sür"]]:
		var h := UI.hbox(10)
		h.add_child(UI.chip(row[0], UI.TEXT, Color("1E2835")))
		h.add_child(UI.label(row[1], 15, UI.TEXT2))
		kc[1].add_child(h)
	right.add_child(kc[0])
	var lc: Array = UI.card("Lisanslar", "", 8)
	lc[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
	lc[1].add_child(UI.para("Araba modeli: “Car Concept”, Eric Chadwick, © 2024 Darmstadt Graphics Group GmbH, CC BY 4.0; oyun için değiştirildi (logolar çıkarıldı, ölçüsü ve ayrıntısı uyarlandı).", 13, UI.MUTED))
	lc[1].add_child(UI.para("Dokular, gökyüzleri, ağaç ve bina modelleri: Poly Haven (CC0).", 13, UI.MUTED))
	lc[1].add_child(UI.para("Yazı tipleri: Barlow ve Barlow Condensed (© The Barlow Project Authors), SIL Open Font License 1.1.", 13, UI.MUTED))
	right.add_child(lc[0])


func no_save_note() -> String:
	return "Bu açılışta ayarlar kaydedilmiyor (--no-save)." if app != null and bool(app.get("no_save")) else ""


func _fill_quality() -> void:
	for ch in quality_list.get_children():
		ch.queue_free()
	for q: String in Ayarlar.LEVELS:
		var row := UI.hbox(14)
		var b := UI.button(Ayarlar.NAMES[q], "Toggle", _pick_quality.bind(q))
		b.toggle_mode = true
		b.button_pressed = q == Ayarlar.quality
		b.custom_minimum_size = Vector2(150, 46)
		row.add_child(b)
		var t := UI.para(Ayarlar.NOTES[q], 15, UI.TEXT if q == Ayarlar.quality else UI.MUTED)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(t)
		quality_list.add_child(row)


func _pick_quality(q: String) -> void:
	Ayarlar.set_quality(q)
	_fill_quality()


func _fill_fps() -> void:
	for ch in fps_row.get_children():
		ch.queue_free()
	for v: String in Ayarlar.FPS_LEVELS:
		var b := UI.button(Ayarlar.FPS_NAMES[v], "Toggle", _pick_fps.bind(v))
		b.toggle_mode = true
		b.button_pressed = v == Ayarlar.fps_limit
		b.custom_minimum_size = Vector2(130, 46)
		fps_row.add_child(b)
	fps_note.text = Ayarlar.FPS_NOTES.get(Ayarlar.fps_limit, "")


func _pick_fps(v: String) -> void:
	Ayarlar.set_fps_limit(v)
	_fill_fps()


func _fill_screen() -> void:
	for ch in screen_row.get_children():
		ch.queue_free()
	for v: String in Ayarlar.SCREEN_MODES:
		var b := UI.icon_button(Ayarlar.SCREEN_NAMES[v], "tam_ekran" if v == "tam" else "ekran", "Toggle", _pick_screen.bind(v))
		b.toggle_mode = true
		b.button_pressed = v == Ayarlar.screen_mode
		b.custom_minimum_size = Vector2(150, 46)
		screen_row.add_child(b)


func _pick_screen(v: String) -> void:
	Ayarlar.set_screen_mode(v)
	_fill_screen()
