extends Control
## Ayarlar: grafik kalitesi (Düşük, Orta, Yüksek, Ultra) ve her düzeyin neyi açtığı. Seçim
## user://ayarlar.json'a yazılır; yeni değer bir sonraki 3D görünümde (eğitim ekranı açılınca) geçerli
## olur. Ekranın altında bu makinenin ekran kartı ve önerilen düzey yazar.

const UI := preload("res://academy/ui.gd")
const Ayarlar := preload("res://academy/ayarlar.gd")

var app
var list: VBoxContainer


func open(_args: Dictionary) -> void:
	var root := UI.vbox(18)
	var m := UI.margin(root, 28, 18, 28, 22)
	add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var top := UI.hbox(14)
	top.add_child(UI.button("←  Akademi", "Ghost", func() -> void: app.go("map")))
	var tt := UI.vbox(0)
	tt.add_child(UI.label("NN-SIM", 13, UI.MUTED))
	tt.add_child(UI.label("Ayarlar", 30, UI.TEXT, true))
	top.add_child(tt)
	top.add_child(UI.spacer())
	root.add_child(top)

	var c: Array = UI.card("GRAFİK KALİTESİ")
	c[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(c[0])
	c[1].add_child(UI.para("Gerçekçi görünüm ekran kartını yorar. Oyun takılıyorsa bir alt düzeyi seç; seçim bir sonraki eğitim ekranında geçerli olur. Eğitimin sonucu kaliteden etkilenmez: simülasyon her düzeyde aynıdır.", 15))
	list = UI.vbox(10)
	c[1].add_child(list)
	_fill()
	var gpu := RenderingServer.get_video_adapter_name()
	var info := "Bu makine: %s · %s · önerilen: %s" % [OS.get_processor_name(), gpu, Ayarlar.NAMES[Ayarlar.default_quality()]]
	if no_save_note() != "":
		info += " · " + no_save_note()
	c[1].add_child(UI.para(info, 13, UI.DIM))


func no_save_note() -> String:
	return "bu açılışta ayarlar kaydedilmiyor (--no-save)" if app != null and bool(app.get("no_save")) else ""


func _fill() -> void:
	for ch in list.get_children():
		ch.queue_free()
	for q: String in Ayarlar.LEVELS:
		var row := UI.hbox(14)
		var b := UI.button(Ayarlar.NAMES[q], "Toggle", _pick.bind(q))
		b.toggle_mode = true
		b.button_pressed = q == Ayarlar.quality
		b.custom_minimum_size = Vector2(150, 44)
		row.add_child(b)
		var t := UI.para(Ayarlar.NOTES[q], 15, UI.TEXT if q == Ayarlar.quality else UI.TEXT2)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(t)
		list.add_child(row)


func _pick(q: String) -> void:
	Ayarlar.set_quality(q)
	_fill()
