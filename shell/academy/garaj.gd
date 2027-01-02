extends RefCounted
## Atölye garajının ortak çerçevesi (beş akademi de kullanır):
## - üstte seviye çubuğu (ust_cubuk.gd);
## - solda ajan şeması (Sema): Sensörler → Beyin → Motorlar → Dünya → Hakem, hakemden beyne turuncu
##   "puan" oku; bloklara tıklayınca sağdaki panel o bölüme kayar; seviyenin işi "Görev" ile işaretli;
##   seviyede ders planı, başlangıç yerleri ya da eğitim ormanları varsa Dünya bloğu onları yazar, tıklanır;
## - sağda bütün ayarlar tek bir kayan panelde, bölüm bölüm (`section`): hiçbir ayar gizlenmez;
## - altta garajın kendi alt çubuğu (geri, bütçe göstergesi, hata, "Eğitime başla").
##
## Bloklardaki özet satırlarını garaj verir: `sema.summary_fn` (Callable → {"sensors": [..], "brain":
## [..], "motors": [..], "reward": [..]}), garaj her değişiklikten sonra `sema.refresh()` çağırır.

const UI := preload("res://academy/ui.gd")
const UstCubuk := preload("res://academy/ust_cubuk.gd")
const RobotCharts := preload("res://academy/robot_charts.gd")

## Bölüm başlığından şema anahtarı
static func key_of(title: String) -> String:
	var t := UI.upper(title)
	if t.contains("DERS") or t.contains("BAŞLANGIÇ") or t.contains("ORMAN"):
		return "world"
	if t.contains("ÖDÜL") or t.contains("HAKEM"):
		return "reward"
	if t.contains("BEYİN") or t.contains("ÖĞRENME"):
		return "brain"
	if t.contains("MOTOR"):
		return "motors"
	return "sensors"


## Seviyenin işi hangi blokta? Seviye tanımında "gorev" varsa o; yoksa yeni özelliğin adından tahmin.
static func task_of(d: Dictionary) -> String:
	var g := String(d.get("gorev", ""))
	if g != "":
		return g
	if bool(d.get("free_garage", false)):
		return "reward"
	var nf = d.get("new_feature", null)
	if not nf is Dictionary:
		return ""
	var t := String(nf.get("title", "")).to_lower()
	if t.contains("ders plan") or t.contains("başlangıç yer") or t.contains("eğitim orman"):
		return "world"
	for w in ["kod", "ödül", "ceza", "puan"]:
		if t.contains(w):
			return "reward"
	for w in ["kamera", "lidar", "sensör", "pusula", "imu", "mesafe", "görüntü"]:
		if t.contains(w):
			return "sensors"
	for w in ["motor", "tork"]:
		if t.contains(w):
			return "motors"
	for w in ["beyin", "nöron", "öğrenme", "ppo", "katman"]:
		if t.contains(w):
			return "brain"
	return ""


## Çerçeveyi kurar. Dönüş: {root (VBox: çubuk, gövde; garaj altına kendi alt çubuğunu ekler),
## inspector (bölümlerin eklendiği VBox), scroll, sema}
static func build(screen: Control, app) -> Dictionary:
	var id: String = app.level_id
	var root := UI.vbox(0)
	screen.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(UstCubuk.level_bar(app, id, "garage"))
	var page := UI.vbox(16)
	var m := UI.margin(page, 28, 20, 28, 20)
	m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(m)
	var body := UI.hbox(24)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)
	# Sol: şema
	var sp := PanelContainer.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.size_flags_stretch_ratio = 1.05
	sp.add_theme_stylebox_override("panel", UI.box(Color(0.031, 0.071, 0.149, 0.4), Color(0.49, 0.83, 0.99, 0.28), 16, 1, 0))
	body.add_child(sp)
	var sema := Sema.new()
	sema.academy = app.academy_of(id)
	sema.task = task_of(app.level_def(id))
	sp.add_child(sema)
	# Sağ: tek kayan panel
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(sc)
	var insp := UI.vbox(16)
	insp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(insp)
	sema.block_picked.connect(func(key: String) -> void: _show_section(insp, sc, sema, key))
	_focus_task(insp, sc, sema)
	return {"root": page, "inspector": insp, "scroll": sc, "sema": sema}


## Garaj açılınca: seviyenin işi hangi bloktaysa sağ panel o bölüme kayar (bölümler eklenip yerleşince)
static func _focus_task(insp: VBoxContainer, sc: ScrollContainer, sema) -> void:
	await insp.get_tree().process_frame
	await insp.get_tree().process_frame
	if is_instance_valid(sema) and sema.task != "" and not sema.locked:
		_show_section(insp, sc, sema, sema.task)


## Sağ panele bölüm ekler: başlıklı kart. Dönüş: içerik kutusu.
static func section(insp: VBoxContainer, title: String) -> VBoxContainer:
	var c: Array = UI.card(title, "", 10)
	c[0].set_meta("sema_key", key_of(title))
	insp.add_child(c[0])
	return c[1]


static func _show_section(insp: VBoxContainer, sc: ScrollContainer, sema, key: String) -> void:
	var target: Control = null
	for c in insp.get_children():
		if c is Control and c.has_meta("sema_key"):
			var on := String(c.get_meta("sema_key")) == key
			if key == "motors" and target == null and String(c.get_meta("sema_key")) == "sensors":
				on = true
			(c as Control).add_theme_stylebox_override("panel", UI.box(UI.PANEL, UI.LINE if on else UI.BORDER, 14, 2 if on else 1, 16))
			if on and target == null:
				target = c
	if target != null:
		sc.scroll_vertical = int(target.position.y)
	sema.selected = key
	sema.queue_redraw()


## Ajan şeması
class Sema extends Control:
	signal block_picked(key: String)
	var academy := "surus"
	var task := ""
	var selected := ""
	var locked := false
	var summary_fn: Callable
	var _sum := {}
	var _rects := {}

	const TITLES := {"sensors": "SENSÖRLER", "brain": "BEYİN", "motors": "MOTORLAR", "reward": "HAKEM · ÖDÜL",
		"world": "DÜNYA · DERSLER"}
	const WORLD := {"surus": "DÜNYA · cadde ve pist", "ucus": "DÜNYA · parkur", "ucak": "DÜNYA · hava ve pist",
		"robot": "DÜNYA · laboratuvar", "uzay": "DÜNYA · gezegen"}

	func _ready() -> void:
		custom_minimum_size = Vector2(560, 480)
		mouse_filter = Control.MOUSE_FILTER_STOP
		resized.connect(queue_redraw)

	func refresh() -> void:
		if summary_fn.is_valid():
			var s = summary_fn.call()
			if s is Dictionary:
				_sum = s
		queue_redraw()

	func _layout() -> void:
		var pad := 28.0
		var gap := maxf((size.x - 2.0 * pad) * 0.09, 40.0)
		var bw := (size.x - 2.0 * pad - 2.0 * gap) / 3.0
		var bh := 112.0 + UI.grow * 3.0
		var y1 := 76.0
		var y2 := maxf(size.y * 0.52, y1 + bh + 90.0)
		_rects = {
			"sensors": Rect2(pad, y1, bw, bh),
			"brain": Rect2(pad + bw + gap, y1, bw, bh),
			"motors": Rect2(pad + 2.0 * (bw + gap), y1, bw, bh),
			"reward": Rect2(pad + bw + gap, y2, bw, bh + 20.0),
			"world": Rect2(pad + 2.0 * (bw + gap), y2 - 10.0, bw, bh + 60.0),
		}

	func _arrow(a: Vector2, b: Vector2, col: Color, w: float = 2.0) -> void:
		draw_line(a, b, col, w, true)
		var d := (b - a).normalized()
		var n := Vector2(-d.y, d.x)
		draw_colored_polygon(PackedVector2Array([b, b - d * 9.0 + n * 5.0, b - d * 9.0 - n * 5.0]), col)

	func _label(p: Vector2, text: String, col: Color) -> void:
		draw_string(UI.caps(), p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(14), col)

	func _draw() -> void:
		_layout()
		var cyan := UI.LINE
		var orange := UI.ORANGE
		var rs: Rect2 = _rects["sensors"]
		var rb: Rect2 = _rects["brain"]
		var rm: Rect2 = _rects["motors"]
		var rr: Rect2 = _rects["reward"]
		var rw: Rect2 = _rects["world"]
		_label(Vector2(28, 40), "AJAN ŞEMASI", UI.MUTED)
		draw_string(UI.font(), Vector2(size.x - 28 - 260, 40), "Bir bloğa tıkla, ayarlarını aç", HORIZONTAL_ALIGNMENT_RIGHT, 260, UI.dz(16), UI.MUTED)
		# Oklar
		var ys := rs.get_center().y
		_arrow(Vector2(rs.end.x, ys), Vector2(rb.position.x - 2, ys), cyan)
		_arrow(Vector2(rb.end.x, ys), Vector2(rm.position.x - 2, ys), cyan)
		var xm := rm.get_center().x
		_arrow(Vector2(xm, rm.end.y), Vector2(xm, rw.position.y - 2), cyan)
		_label(Vector2(xm + 12, (rm.end.y + rw.position.y) * 0.5 + 5), "komutlar", UI.MUTED)
		var yr := rr.get_center().y
		_arrow(Vector2(rw.position.x, yr), Vector2(rr.end.x + 2, yr), cyan)
		var xb := rb.get_center().x
		_arrow(Vector2(xb, rr.position.y), Vector2(xb, rb.end.y + 2), orange, 2.5)
		_label(Vector2(xb + 12, (rb.end.y + rr.position.y) * 0.5 + 5), "puan", UI.ORANGE_L)
		var yb := minf(rw.end.y + 34.0, size.y - 24.0)
		var xs := rs.get_center().x
		draw_line(Vector2(xm, rw.end.y), Vector2(xm, yb), cyan, 2.0, true)
		draw_line(Vector2(xm, yb), Vector2(xs, yb), cyan, 2.0, true)
		_arrow(Vector2(xs, yb), Vector2(xs, rs.end.y + 2), cyan)
		_label(Vector2(xs + 12, (rs.end.y + yb) * 0.5 + 5), "ölçümler", UI.MUTED)
		# Dünya: akademinin simgesi. Seviyede ders planı varsa ("world" özeti) dersler de yazar, tıklanır
		var plan: Array = _sum.get("world", [])
		if plan.is_empty():
			draw_rect(rw, Color(0.03, 0.08, 0.16, 0.6), true)
			draw_rect(rw, Color(0.49, 0.83, 0.99, 0.35), false, 1.5)
		else:
			_block("world", rw)
		var icon: String = UI.ACADEMY_ICON.get(academy, "araba")
		var isz := minf(rw.size.x * 0.45, 72.0) if plan.is_empty() else 40.0
		var ic := rw.get_center() - Vector2(0, 10) if plan.is_empty() else Vector2(rw.end.x - 36.0, rw.end.y - 34.0)
		UI.Ikon.draw(self, icon, Rect2(ic - Vector2(isz, isz) * 0.5, Vector2(isz, isz)), UI.LINE)
		if plan.is_empty():
			draw_string(UI.caps(), Vector2(rw.position.x, rw.end.y - 14), String(WORLD.get(academy, "DÜNYA")), HORIZONTAL_ALIGNMENT_CENTER, rw.size.x, UI.dz(14), UI.MUTED)
		# Bloklar
		for key in ["sensors", "brain", "motors", "reward"]:
			_block(key, _rects[key])

	func _block(key: String, r: Rect2) -> void:
		var is_task := key == task and not locked
		var sel := key == selected
		var sb := UI.box(UI.PANEL2 if not locked else Color(0, 0, 0, 0), UI.BORDER2, 12, 1, 0)
		if is_task:
			sb.border_color = UI.ORANGE
			sb.set_border_width_all(2)
			sb.shadow_color = Color(0.98, 0.57, 0.24, 0.18)
			sb.shadow_size = 6
		elif sel:
			sb.border_color = UI.LINE
			sb.set_border_width_all(2)
		if locked:
			sb.border_color = Color("4A6A93")
		draw_style_box(sb, r)
		var x := r.position.x + 16.0
		var w := r.size.x - 32.0
		var title: String = TITLES[key]
		if key == "world":
			title = {"ucak": "DÜNYA · BAŞLANGIÇ", "ucus": "DÜNYA · ORMANLAR"}.get(academy, title)
		var tcol := UI.ORANGE_L if is_task else UI.MUTED
		# "GÖREV" yazısına yer kalsın: uzun başlık ("DÜNYA · DERSLER") sığmazsa küçülür
		var tw := w - (UI.caps().get_string_size("GÖREV", HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(14)).x + 10.0 if is_task else 0.0)
		draw_string(UI.caps(), Vector2(x, r.position.y + 28), title, HORIZONTAL_ALIGNMENT_LEFT, w, UI.fit(UI.caps(), title, 14, tw), tcol)
		if is_task:
			draw_string(UI.caps(), Vector2(x, r.position.y + 28), "GÖREV", HORIZONTAL_ALIGNMENT_RIGHT, w, UI.dz(14), UI.ORANGE)
		var lines: Array = _sum.get(key, [])
		if locked:
			lines = ["kilitli", "ilk sınavdan", "sonra açılır"]
		var y := r.position.y + 54.0
		for i in mini(lines.size(), 3):
			# Satır sığmazsa kesilmez, küçülür (büyük yazı boyutu, dar pencere)
			var f := UI.font() if i > 0 else UI.semi()
			draw_string(f, Vector2(x, y), String(lines[i]), HORIZONTAL_ALIGNMENT_LEFT, w, UI.fit(f, String(lines[i]), 14 if i > 0 else 16, w), UI.TEXT if i == 0 else UI.MUTED)
			y += 21.0 + UI.grow

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			for key in ["sensors", "brain", "motors", "reward"] + (["world"] if _sum.has("world") else []):
				if (_rects.get(key, Rect2()) as Rect2).has_point(ev.position):
					block_picked.emit(key)
					accept_event()
					return


# ------------------------------------------------------------------ blok özetleri

## Şema blok özetleri: garajın kurulumundan ve çekirdeğin bütçe hesabından (garajda `setup` ve
## `editor` alanları olmalı: odul_editoru.gd'nin `core` ve `to_json`'u kullanılır)
static func summary(garage, academy: String) -> Dictionary:
	var setup: Dictionary = garage.setup
	var editor = garage.editor
	var cost = null
	if editor != null and editor.core != null and editor.to_json.is_valid():
		cost = JSON.parse_string(editor.core.cost_json(editor.to_json.call(setup)))
	if not cost is Dictionary:
		cost = {}
	var inputs := int(cost.get("inputs", 0))
	var b: Dictionary = setup.get("brain", {})
	var layers := maxi(int(b.get("layers", 1)), 1)
	var neurons := int(b.get("neurons", 0))
	var hs: Array = []
	for i in layers:
		hs.append(str(neurons))
	var outs := {"surus": 2, "ucus": 4, "ucak": 4, "robot": 8, "uzay": 3}
	var outputs := int(cost.get("outputs", outs.get(academy, 0)))
	var learn := String(setup.get("learning", "orta"))
	var learn_name: String = {"yavas": "yavaş", "orta": "orta", "hizli": "hızlı"}.get(learn, learn)
	var method := ("Evrim · %d araba" % int(setup.get("population", 100))) if academy == "surus" else ("PPO · %s öğrenme" % learn_name)
	var sens := ""
	var motors: Array = []
	match academy:
		"surus":
			var lid: Dictionary = setup.get("lidar", {})
			sens = "LIDAR %d ışın|kamera %s" % [int(lid.get("rays", 0)), "açık" if setup.get("camera", null) != null else "kapalı"]
			motors = ["direksiyon", "gaz ve fren"]
		"ucus":
			sens = "pusula|uçuş bilgisayarı"
			motors = ["itki · yatış", "yunuslama · sapma"]
			if int(setup.get("rays", 0)) > 0:
				sens = "mesafe sensörü %d ışın|pusula · uçuş bilgisayarı" % int(setup["rays"])
		"ucak":
			sens = "pusula|uçuş göstergeleri"
			motors = ["irtifa · kanatçık", "istikamet · gaz"]
		"robot":
			sens = "gövde · eklemler|IMU %s" % ("açık" if bool(cost.get("imu", true)) else "kapalı")
			if bool(cost.get("compass", false)):
				sens = "gövde · eklemler|" + ("IMU · pusula" if bool(cost.get("imu", true)) else "yalnızca pusula")
			motors = ["8 eklem motoru", "en çok %d Nm" % int(cost.get("max_torque", 25))]
		"uzay":
			sens = "konum · hız%s · duruş" % ("" if bool(cost.get("velocity_sensor", true)) else " (kapalı)")
			motors = ["gaz · yan x · yan z" if String(cost.get("control", "bilgisayar")) != "elle" else "gaz · iki yalpa açısı", "18 kN motor · RCS"]
	var out := {
		"sensors": ["%d giriş" % inputs] + Array(sens.split("|")),
		"brain": ["%d → %s → %d" % [inputs, " → ".join(PackedStringArray(hs)), outputs], method],
		"motors": motors,
		"reward": reward_line(garage),
	}
	if academy == "ucak" and bool(garage.def.get("limits", {}).get("starts_option", false)):
		var pc: Array = garage.start_percents(cost.get("starts", []))
		out["world"] = ["3 başlangıç yeri", "pist %%%d · rota %%%d" % [pc[0], pc[1]], "yaklaşma %%%d" % pc[2]]
	var fd = garage.def.get("forest", null)
	if academy == "ucus" and fd is Dictionary:
		if float(fd.get("nose_gain", 0.0)) > 0.0:
			out["motors"] = ["itki · yatış · yunuslama", "burnu bilgisayar çevirir"]
		var nf := int(setup.get("forests", 0))
		out["world"] = ["her uçuşta yeni orman" if nf == 0 else "%d eğitim ormanı" % nf, "sınav: %d yeni orman" % int(fd.get("exam_forests", 20))]
	var lessons: Array = setup.get("lessons", [])
	if not lessons.is_empty():
		out["world"] = ["%d ders" % lessons.size(), RobotCharts.lessons_text(lessons), "geçme: %s m" % UI.num(float(setup.get("pass_m", 4.0)), 0)]
	return out


## Ödül bloğu: seçili kartın adı ve kodun durumu
static func reward_line(garage) -> Array:
	var setup: Dictionary = garage.setup
	var file := String(setup.get("reward", ""))
	var title := file.get_basename()
	for c in garage.def.get("rewards", []):
		if String(c.get("file", "")) == file:
			title = String(c.get("title", title))
	if title == file.get_basename() and garage.editor != null and garage.editor.core != null:
		var src := String(garage.editor.core.reward_source(file))
		var head := ""
		for line in src.split("\n"):
			var l := String(line).strip_edges()
			if not l.begins_with("#"):
				break
			head += " " + l.substr(1).strip_edges()
		var re := RegEx.new()
		re.compile("[\"“]([^\"”]+)[\"”]")
		var mt := re.search(head)
		if mt != null:
			title = mt.get_string(1)
		elif head.contains(":"):
			title = head.substr(0, head.find(":")).strip_edges()
	var code := String(setup.get("reward_code", ""))
	return [title, "kod düzenlendi" if code != "" else "kartın kodu"]
