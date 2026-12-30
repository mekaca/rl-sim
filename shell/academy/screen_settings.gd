extends Control
## Ayarlar (Atölye): görüntü (grafik kalitesi, kare hızı sınırı, pencere ya da tam ekran), yazı boyutu,
## ses düzeyi, eğitim (izleme hızı, anlatıcı), kısayollar ve emeği geçenler (dış kaynaklı varlıkların ve
## yazı tiplerinin atfı).
## Seçimler user://ayarlar.json'a yazılır (ayarlar.gd); grafik kalitesi bir sonraki 3D görünümde geçerli
## olur. Esc ya da üst çubuktaki "Akademi" haritaya döner.

const UI := preload("res://academy/ui.gd")
const Ayarlar := preload("res://academy/ayarlar.gd")
const UstCubuk := preload("res://academy/ust_cubuk.gd")
const Kesif := preload("res://academy/kesif.gd")

## Dış kaynaklı varlıkların atfı (araba modeli CC BY 4.0: atıf ve değişiklik notu zorunlu; ayrıntı:
## assets/LISANS.md)
const CREDITS := [
	"Araba modeli: “Car Concept”, Eric Chadwick, © 2024 Darmstadt Graphics Group GmbH, CC BY 4.0 (creativecommons.org/licenses/by/4.0); kaynak: github.com/KhronosGroup/glTF-Sample-Assets. Oyun için değiştirildi: logolar çıkarıldı, ölçüsü ve ayrıntısı uyarlandı.",
	"Dokular ve gökyüzü: Poly Haven (CC0).",
	"Yazı tipleri: Barlow ve Barlow Condensed, © 2017 The Barlow Project Authors, SIL Open Font License 1.1.",
]

var app
var quality_box: VBoxContainer
var fps_box: VBoxContainer
var screen_box: VBoxContainer
var text_box: VBoxContainer
var speed_box: VBoxContainer
var narrator_box: VBoxContainer


func open(_args: Dictionary) -> void:
	var root := UI.vbox(0)
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(UstCubuk.global_bar(app, "settings"))
	var body := UI.vbox(20)
	var m := UI.margin(body, 28, 24, 28, 24)
	m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(m)

	var head := UI.hbox(20)
	head.add_child(UI.title("Ayarlar", 32))
	var note := "Değişiklikler hemen kaydedilir. Grafik kalitesi bir sonraki eğitim ekranında geçerli olur."
	if app != null and bool(app.get("no_save")):
		note = "Bu açılışta ayarlar kaydedilmiyor (--no-save)."
	var nl := UI.label(note, 16, UI.MUTED)
	nl.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(nl)
	body.add_child(head)

	var grid := HBoxContainer.new()
	grid.add_theme_constant_override("separation", 24)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(grid)

	# 1. sütun: görüntü
	var vis: Array = _panel("Görüntü")
	_column(grid).add_child(vis[0])
	quality_box = _group(vis[1])
	fps_box = _group(vis[1])
	screen_box = _group(vis[1])
	vis[1].add_child(UI.para("Bu bilgisayar: %s · %s" % [OS.get_processor_name(), RenderingServer.get_video_adapter_name()], 14, UI.MUTED))

	# 2. sütun: yazı ve eğitim
	var col2 := _column(grid)
	var txt: Array = _panel("Yazı")
	col2.add_child(txt[0])
	text_box = _group(txt[1])
	var trn: Array = _panel("Eğitim")
	col2.add_child(trn[0])
	speed_box = _group(trn[1])
	narrator_box = _group(trn[1])
	_fill()

	# 3. sütun: ses, kısayollar ve emeği geçenler
	var col3 := _column(grid)
	var snd: Array = _panel("Ses")
	col3.add_child(snd[0])
	var vol: Array = UI.slider_row("Ses düzeyi", 0, 100, 5, roundf(Ayarlar.volume * 100.0),
		func(x: float) -> String: return "%" + str(int(x)), func(x: float) -> void: Ayarlar.set_volume(x / 100.0))
	snd[1].add_child(vol[0])
	var test := UI.button("Dene", "", func() -> void: UI.Ses.play("basari"))
	test.icon = UI.Ikon.tex("ses", 20, UI.LINE)
	test.add_theme_constant_override("icon_max_width", 20)
	test.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	snd[1].add_child(test)
	snd[1].add_child(UI.para("Düğme, yıldız ve kutlama sesleri oyunun içinde üretilir; ses dosyası yok.", 14, UI.MUTED))
	var keys: Array = _panel("Kısayollar")
	col3.add_child(keys[0])
	for row in [["F11", "Tam ekran"], ["Esc", "Geri"], ["↑ ↓ ← →  ya da  W A S D", "Ajan ol: arabayı sür"]]:
		var h := UI.hbox(12)
		var k := UI.label(String(row[0]), 16, Color.WHITE)
		k.add_theme_font_override("font", UI.cond())
		k.custom_minimum_size.x = 190
		h.add_child(k)
		h.add_child(UI.label(String(row[1]), 16, UI.TEXT))
		keys[1].add_child(h)
	var ab: Array = _panel("Hakkında ve emeği geçenler")
	col3.add_child(ab[0])
	ab[1].add_child(UI.para("NN-SIM · Ajanını tasarla, eğit, sına.", 16, UI.TEXT))
	for c in CREDITS:
		ab[1].add_child(UI.para("· " + String(c), 14, UI.TEXT2))
	ab[1].add_child(UI.para("Ayrıntılar ve lisans metinleri: assets/LISANS.md ve assets/yazitipi/OFL-Barlow.txt", 14, UI.MUTED))


## Kaydırılabilir sütun (büyük yazıda sığmazsa kayar)
func _column(grid: HBoxContainer) -> VBoxContainer:
	return Kesif.column(grid, 1.0, 24)


func _group(box: VBoxContainer) -> VBoxContainer:
	var v := UI.vbox(8)
	box.add_child(v)
	return v


## Başlıklı panel: (panel, içerik kutusu)
func _panel(title_text: String) -> Array:
	var c: Array = UI.card(title_text, "", 14)
	c[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c[0].size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return c


## Bir seçenek satırı: başlık, düğmeler, seçilinin açıklaması
func _choices(box: VBoxContainer, title_text: String, keys: Array, names: Dictionary, current: String, notes: Dictionary, cb: Callable, extra := "") -> void:
	for ch in box.get_children():
		ch.queue_free()
	var th := UI.hbox(10)
	var tl := UI.label(title_text, 16, Color.WHITE)
	tl.add_theme_font_override("font", UI.bold())
	th.add_child(tl)
	if extra != "":
		th.add_child(UI.label(extra, 14, UI.MUTED))
	box.add_child(th)
	var row := UI.hbox(4)
	for k in keys:
		var b := UI.button(String(names[k]), "Toggle", cb.bind(String(k)))
		b.toggle_mode = true
		b.button_pressed = String(k) == current
		b.custom_minimum_size = Vector2(92, 44)
		row.add_child(b)
	box.add_child(row)
	var note := String(notes.get(current, ""))
	if note != "":
		box.add_child(UI.para(note, 14, UI.MUTED))


func _fill() -> void:
	_choices(quality_box, "Grafik kalitesi", Ayarlar.LEVELS, Ayarlar.NAMES, Ayarlar.quality, Ayarlar.NOTES, _pick_quality,
		"önerilen: " + String(Ayarlar.NAMES[Ayarlar.default_quality()]))
	_choices(fps_box, "Kare hızı sınırı", Ayarlar.FPS_LEVELS, Ayarlar.FPS_NAMES, Ayarlar.fps_limit, Ayarlar.FPS_NOTES, _pick_fps)
	_choices(screen_box, "Ekran", Ayarlar.SCREEN_MODES, Ayarlar.SCREEN_NAMES, Ayarlar.screen_mode,
		{Ayarlar.screen_mode: "F11 her ekranda değiştirir. Pencere arka plandayken oyun saniyede %d kare çizer." % Ayarlar.BACKGROUND_FPS}, _pick_screen)
	_choices(text_box, "Yazı boyutu", Ayarlar.TEXT_SIZES, Ayarlar.TEXT_NAMES, Ayarlar.text_size,
		{Ayarlar.text_size: "Bütün yazılar birlikte büyür; düzen pencereye göre yeniden yerleşir."}, _pick_text)
	_choices(speed_box, "Varsayılan izleme hızı", Ayarlar.SPEEDS, Ayarlar.SPEED_NAMES, Ayarlar.speed,
		{Ayarlar.speed: "Eğitim ekranı bu hızla açılır. 1× gerçek zamandır; sınav hep 1× başlar."}, _pick_speed)
	_choices(narrator_box, "Anlatıcı", ["acik", "kapali"], {"acik": "Açık", "kapali": "Kapalı"}, "acik" if Ayarlar.narrator else "kapali",
		{"acik": "Canlı görüntünün altında altyazı gibi anlatır.", "kapali": "Turların özeti öğrenme eğrisinin başlığında kalır."}, _pick_narrator)


func _pick_quality(q: String) -> void:
	Ayarlar.set_quality(q)
	_fill()


func _pick_fps(v: String) -> void:
	Ayarlar.set_fps_limit(v)
	_fill()


func _pick_screen(v: String) -> void:
	Ayarlar.set_screen_mode(v)
	_fill()


func _pick_text(v: String) -> void:
	if v != Ayarlar.text_size:
		Ayarlar.set_text_size(v)
		app.refresh_theme.call_deferred()
	else:
		_fill()


func _pick_speed(v: String) -> void:
	Ayarlar.set_speed(v)
	_fill()


func _pick_narrator(v: String) -> void:
	Ayarlar.set_narrator(v == "acik")
	_fill()


func go_back() -> void:
	app.go("map")
