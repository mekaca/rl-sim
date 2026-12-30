extends Control
## 3B görünümlerin ortak tabanı: sahneyi ekranın gerçek piksel çözünürlüğünde çizer.
##
## Arayüz 1600 × 900 tabanından ölçeklenir; esneyen bir SubViewportContainer sahneyi bu mantıksal
## boyutta çizip büyüttüğü için büyük ekranda bulanıktı. Burada görünümün boyutu piksel olarak
## hesaplanır (mantıksal boyut × pencerenin ölçeği × grafik kalitesinin çarpanı) ve görüntüsü denetimin
## yerine sığdırılarak çizilir. Mantıksal boyutun altına inilmez.
##
## Bir görünüm yeni kurulan oyunda ilk kez çizilirken ekran kartının programları derlenir; bu 10 saniyeyi
## aşabilir ve pencere o sırada donar. Görünüm önce bir not gösterir, sahneyi birkaç kare sonra çizer.
##
## Kullanım: `extends "res://academy/gorunum.gd"`, `_init` içinde önce `make_viewport()`.

const _Ayar := preload("res://academy/ayarlar.gd")
const _Hava := preload("res://academy/atmosfer.gd")
const _UI := preload("res://academy/ui.gd")

## Daha önce çizilmiş görünümler: her satır bir `_draw_key()`
const DRAWN_PATH := "user://cizilen_gorunumler.txt"
## Not ekrana çıksın diye sahnenin bekletildiği kare sayısı
const NOTE_FRAMES := 4

## Oyunun genel çizim kalitesi (gölge, sis) en son hangi ayarla kuruldu
static var _quality_done := ""
static var _drawn: PackedStringArray = []

var vp: SubViewport
var _note: Control
var _note_frames := 0


## Kendi 3B dünyası olan alt görünümü kurar. Ayarlardaki kalite değiştiyse genel çizim ayarlarını yeniler.
func make_viewport(filter: Control.MouseFilter = Control.MOUSE_FILTER_PASS) -> void:
	mouse_filter = filter
	if _quality_done != _Ayar.quality:
		_quality_done = _Ayar.quality
		_Hava.apply_render_quality()
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = _Ayar.msaa()
	vp.handle_input_locally = false
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(vp)
	if DisplayServer.get_name() != "headless" and not _drawn_before():
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		set_process_internal(true)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_INTERNAL_PROCESS:
			_first_draw()
		NOTIFICATION_DRAW:
			if vp != null and vp.render_target_update_mode != SubViewport.UPDATE_DISABLED:
				draw_texture_rect(vp.get_texture(), Rect2(Vector2.ZERO, size), false)
		NOTIFICATION_RESIZED, NOTIFICATION_VISIBILITY_CHANGED:
			_fit_pixels.call_deferred()
		NOTIFICATION_ENTER_TREE:
			# Tam ekrana geçişte mantıksal boyut aynı kalabilir: pencere değişince de yeniden ölç
			var root := get_tree().root
			if not root.size_changed.is_connected(_fit_pixels):
				root.size_changed.connect(_fit_pixels, CONNECT_DEFERRED)
			_fit_pixels.call_deferred()
		NOTIFICATION_EXIT_TREE:
			var root := get_tree().root
			if root.size_changed.is_connected(_fit_pixels):
				root.size_changed.disconnect(_fit_pixels)


func _fit_pixels() -> void:
	if vp == null or not is_inside_tree() or size.x < 2.0 or size.y < 2.0:
		return
	# Pencerenin esneme ölçeği tuvalin dönüşümünde değil, kök görünümün son dönüşümünde durur
	var s := get_tree().root.get_final_transform().get_scale() * get_global_transform_with_canvas().get_scale()
	var k := maxf(1.0, minf(absf(s.x), absf(s.y)) * _Ayar.render_scale())
	var px := Vector2i(roundi(size.x * k), roundi(size.y * k))
	if vp.size != px:
		vp.size = px
	queue_redraw()


# ------------------------------------------------------------------ ilk çizim

## Derlenen programların geçerli olduğu koşullar: biri değişirse görünüm yeniden hazırlanır
func _draw_key() -> String:
	return " | ".join([get_script().resource_path.get_file(), _Ayar.quality, ProjectSettings.get_setting("application/config/version", ""),
		OS.get_version(), RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()])


func _drawn_before() -> bool:
	if _drawn.is_empty() and FileAccess.file_exists(DRAWN_PATH):
		_drawn = FileAccess.get_file_as_string(DRAWN_PATH).split("\n", false)
	return _draw_key() in _drawn


## Kare kare: not → sahne (bu karede beklenir) → not kalkar
func _first_draw() -> void:
	if size.x < 2.0:
		return
	_note_frames += 1
	if _note == null:
		_note = _make_note()
		add_child(_note)
		_note.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	elif _note_frames == NOTE_FRAMES:
		vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		queue_redraw()
	elif _note_frames > NOTE_FRAMES + 1:
		set_process_internal(false)
		_note.queue_free()
		_note = null
		_drawn.append(_draw_key())
		if _Ayar.persistent():
			var f := FileAccess.open(DRAWN_PATH, FileAccess.WRITE)
			if f != null:
				f.store_string("\n".join(_drawn))


func _make_note() -> Control:
	var bg := ColorRect.new()
	bg.color = _UI.CODE_BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := _UI.vbox(8)
	v.add_child(_UI.title("Görüntüler hazırlanıyor", 22, _UI.ORANGE_L))
	# Garajdaki alçak vitrine çerçeveli kart sığmaz
	if size.x < 480.0 or size.y < 240.0:
		v.add_child(_UI.label("Yalnızca ilk açılışta. Pencere bir süre yanıt vermez.", 14, _UI.MUTED))
		center.add_child(v)
		return bg
	v.add_child(_UI.para("Sahne, ekran kartın için bir kez hazırlanır. Bilgisayarına göre yarım dakikayı aşabilir; pencere bu sırada yanıt vermez. Sonraki açılışlarda beklemezsin.", 16, _UI.TEXT))
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _UI.box(_UI.PANEL, _UI.BORDER, 10, 1, 20))
	p.custom_minimum_size.x = 440
	p.add_child(v)
	center.add_child(p)
	return bg
