extends Control
## 3B görünümlerin ortak tabanı: sahneyi ekranın gerçek piksel çözünürlüğünde çizer.
##
## Arayüz 1600 × 900 tabanından ölçeklenir; esneyen bir SubViewportContainer sahneyi bu mantıksal
## boyutta çizip büyüttüğü için büyük ekranda bulanıktı. Burada görünümün boyutu piksel olarak
## hesaplanır (mantıksal boyut × pencerenin ölçeği × grafik kalitesinin çarpanı) ve görüntüsü denetimin
## yerine sığdırılarak çizilir. Mantıksal boyutun altına inilmez.
##
## Kullanım: `extends "res://academy/gorunum.gd"`, `_init` içinde önce `make_viewport()`.

const _Ayar := preload("res://academy/ayarlar.gd")
const _Hava := preload("res://academy/atmosfer.gd")

## Oyunun genel çizim kalitesi (gölge, sis) en son hangi ayarla kuruldu
static var _quality_done := ""

var vp: SubViewport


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


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_DRAW:
			if vp != null:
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
