extends Node3D
## NN-SIM prototip kabuğu v0.3: araba (pist, popülasyon, nesil hayaletleri), drone, dört bacaklı
## robot ve pervaneli uçak (3D gövdeler, ortalama eylemli denemelerin yolları) ve Canlı Kod
## panelleri (ödül kodu, canlı beyin, aşamaları vurgulanan algoritma).
##
## Komut satırı seçenekleri (godot --path shell -- …):
##   --domain=car|drone|robot|plane --track=circuit_01 --reward=ilerleme.py --engine=ga|ppo
##   --warmup=20 --tab=0|1|2 --screenshot=/yol/resim.png

const TRACKS := ["tuzak_02", "tuzak_01", "circuit_01", "oval_01"]
const REWARDS := [
	"hiz.py", "hiz_yamali.py", "ilerleme.py", "kontrol_noktasi.py",
	"kontrol_noktasi_yamali.py", "hayatta_kal.py", "hayatta_kal_yamali.py",
]
const ENGINES := [["Evrim (GA)", "ga"], ["PPO", "ppo"]]
const DOMAINS := [["Araba", "car"], ["Drone", "drone"], ["Dört bacaklı robot", "robot"], ["Pervaneli uçak", "plane"]]
const ARENA_REWARDS := {
	"drone": ["drone_kapi.py"],
	"robot": ["kopek_yuru.py"],
	"plane": ["ucak_rota_yamali.py", "ucak_rota.py"],
}
const SPEEDS := [["İzle 1×", 2], ["İzle 4×", 8], ["İzle 16×", 32], ["Hızlı", -1]]
const GHOST_GENS := [0, 1, 2, 3, 5, 8, 13, 21, 34, 55, 89, 144, 233]
const PANEL_W := 560
const IN_LABELS := ["ışın 1", "ışın 2", "ışın 3", "ışın 4", "ışın 5", "ışın 6", "ışın 7", "ışın 8",
	"ışın 9", "hız", "yön hatası"]
const OUT_LABELS := ["direksiyon", "gaz / fren"]
const C_POS := Color("f97316")
const C_NEG := Color("38bdf8")


## Sinir ağını katman katman çizen görünüm
class BrainView extends Control:
	var in_labels: Array = IN_LABELS
	var out_labels: Array = OUT_LABELS
	var layers := PackedInt32Array()
	var acts := PackedFloat32Array()
	var weights := PackedFloat32Array()
	var font: Font

	func _neuron_pos(layer: int, i: int, shown: int) -> Vector2:
		var x := 118.0 + (size.x - 258.0) * layer / float(maxi(1, layers.size() - 1))
		var top := 14.0
		var h := size.y - 28.0
		var y := top + h * (i + 0.5) / float(shown)
		return Vector2(x, y)

	func _index_label(names: Array, i: int, prefix: String) -> String:
		return str(names[i]) if i < names.size() else "%s%d" % [prefix, i]

	func _shown(layer: int) -> int:
		return mini(layers[layer], 32)

	## Gösterilen nöronun gerçek dizini (geniş katmanlarda eşit aralıklı örnek)
	func _index(layer: int, i: int) -> int:
		return int(i * layers[layer] / float(_shown(layer)))

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.07, 0.13))
		if layers.size() < 2 or acts.size() == 0:
			return
		# Katmanların aktivasyon dizilerindeki başlangıçları
		var starts := []
		var acc := 0
		for l in layers.size():
			starts.append(acc)
			acc += layers[l]
		# Ağırlıklar (yalnızca en güçlüler)
		var wmax := 0.0
		for k in range(3, weights.size(), 4):
			wmax = maxf(wmax, absf(weights[k]))
		for k in range(0, weights.size(), 4):
			var l := int(weights[k])
			var src := int(weights[k + 1])
			var dst := int(weights[k + 2])
			var w := weights[k + 3]
			var si := int(src * _shown(l) / float(layers[l]))
			var di := int(dst * _shown(l + 1) / float(layers[l + 1]))
			if _index(l, si) != src or _index(l + 1, di) != dst:
				continue
			var c := C_POS if w > 0.0 else C_NEG
			c.a = 0.08 + 0.5 * absf(w) / maxf(wmax, 1e-6)
			draw_line(_neuron_pos(l, si, _shown(l)), _neuron_pos(l + 1, di, _shown(l + 1)), c, 1.0)
		# Nöronlar
		for l in layers.size():
			var shown := _shown(l)
			for i in shown:
				var a := acts[starts[l] + _index(l, i)]
				var c := C_POS if a > 0.0 else C_NEG
				var p := _neuron_pos(l, i, shown)
				draw_circle(p, 5.5, Color(0.12, 0.16, 0.24))
				c.a = clampf(absf(a), 0.08, 1.0)
				draw_circle(p, 5.0, c)
		if font == null:
			return
		# Giriş ve çıkış etiketleri
		var n_in := layers[0]
		for i in mini(n_in, 32):
			var p := _neuron_pos(0, i, _shown(0))
			var label: String = _index_label(in_labels, _index(0, i), "g")
			draw_string(font, p + Vector2(-110, 4), label, HORIZONTAL_ALIGNMENT_RIGHT, 102, 10, Color("94a3b8"))
		var last := layers.size() - 1
		for i in _shown(last):
			var p := _neuron_pos(last, i, _shown(last))
			var label: String = _index_label(out_labels, i, "ç")
			var v := acts[starts[last] + i]
			draw_string(font, p + Vector2(10, 4), "%s %+.2f" % [label, v], HORIZONTAL_ALIGNMENT_LEFT, 130, 10, Color("e2e8f0"))


var session
var arena
## Etkin oturum: arabada `session`, 3D alanlarda `arena` (yöntem adları aynı)
var active
var domain := "car"
var arena_view: Node3D
var domain_opt: OptionButton
var cam_btn: Button
var pop := 200
var steps_per_frame := 2
var fast := false
var running := true

var cam: Camera3D
var track_root: Node3D
var cars_mm: MultiMeshInstance3D
var ghost_mi: MeshInstance3D
var shown_ghosts := -1

var code: CodeEdit
var value_gutter := 0
var term_lines: Array = []
var error_label: Label
var stats_label: Label
var banner: Label
var sliders_box: VBoxContainer
var brain_view: BrainView
var brain_label: Label
var algo_code: CodeEdit
var algo_gutter := 0
var algo_label: Label
var phase_ranges := {}
var metric_lines := {}
var flash_phase := ""
var flash_frames := 0
var shown_phase := ""
var last_gen := -1
var tabs: TabContainer
var track_opt: OptionButton
var reward_opt: OptionButton
var engine_opt: OptionButton
var play_btn: Button
var mono: SystemFont

var screenshot_path := ""
var warmup := 0
var frames := 0
var shot_taken := false


func _ready() -> void:
	var start_track := "tuzak_02"
	var start_reward := "hiz.py"
	var start_engine := "ga"
	var start_tab := 0
	var start_domain := "car"
	var start_overview := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--domain="):
			start_domain = a.substr(9)
		elif a == "--overview":
			start_overview = true
		elif a.begins_with("--screenshot="):
			screenshot_path = a.substr(13)
		elif a.begins_with("--warmup="):
			warmup = int(a.substr(9))
		elif a.begins_with("--track="):
			start_track = a.substr(8)
		elif a.begins_with("--reward="):
			start_reward = a.substr(9)
		elif a.begins_with("--engine="):
			start_engine = a.substr(9)
		elif a.begins_with("--tab="):
			start_tab = int(a.substr(6))

	var content := ProjectSettings.globalize_path("res://").path_join("../content")
	session = NnsimSession.new()
	session.set_content_dir(content)
	arena = NnsimArena.new()
	arena.set_content_dir(content)
	active = session
	mono = SystemFont.new()
	mono.font_names = PackedStringArray(["Menlo", "SF Mono", "Consolas", "DejaVu Sans Mono", "monospace"])

	_build_world()
	arena_view = preload("res://arena_view.gd").new()
	add_child(arena_view)
	_build_ui()
	track_opt.select(maxi(0, TRACKS.find(start_track)))
	engine_opt.select(1 if start_engine == "ppo" else 0)
	session.set_engine(start_engine)
	tabs.current_tab = clampi(start_tab, 0, 2)
	var di := 0
	for k in DOMAINS.size():
		if DOMAINS[k][1] == start_domain:
			di = k
	domain_opt.select(di)
	_set_domain(DOMAINS[di][1], start_reward)
	if start_overview:
		cam_btn.emit_signal("pressed")
	for i in warmup:
		active.fast_generation()


func _process(_delta: float) -> void:
	if running and active.has_training():
		if fast:
			active.fast_generation()
		else:
			active.step(steps_per_frame)
	if domain == "car":
		_update_cars()
		_update_ghosts()
	else:
		arena_view.update_agents(arena.poses(), arena.bodies_per_agent(), arena.leader())
		arena_view.update_camera(cam)
		arena_view.update_ghosts(arena)
	_update_stats()
	if frames % 3 == 0:
		_update_code_values()
		_update_brain()
		_update_algo()
	frames += 1
	if screenshot_path != "" and frames >= 150 and not shot_taken:
		shot_taken = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(screenshot_path)
		get_tree().quit()


# ---------------------------------------------------------------- 3D dünya

func _p(v: Vector2, h: float = 0.0) -> Vector3:
	return Vector3(v.x, h, -v.y)


func _build_world() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("0b1220")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.68, 0.8)
	e.ambient_light_energy = 0.7
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_energy = 1.0
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 45
	add_child(cam)
	track_root = Node3D.new()
	add_child(track_root)
	cars_mm = MultiMeshInstance3D.new()
	add_child(cars_mm)
	ghost_mi = MeshInstance3D.new()
	add_child(ghost_mi)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3(4.2, 1.1, 1.9)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	box.material = mat
	mm.mesh = box
	mm.instance_count = 0
	cars_mm.multimesh = mm


func _wall_mesh(wall: PackedVector2Array, color: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := wall.size()
	for i in n:
		var p0 := _p(wall[i])
		var p1 := _p(wall[(i + 1) % n])
		var up := Vector3(0, 0.8, 0)
		st.add_vertex(p0); st.add_vertex(p1); st.add_vertex(p0 + up)
		st.add_vertex(p0 + up); st.add_vertex(p1); st.add_vertex(p1 + up)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	return mi


func _build_track() -> void:
	for c in track_root.get_children():
		c.queue_free()
	var left: PackedVector2Array = active.track_left()
	var right: PackedVector2Array = active.track_right()
	var n := left.size()
	if n < 2:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in n:
		var j := (i + 1) % n
		var a := _p(left[i]); var b := _p(right[i]); var c := _p(left[j]); var d := _p(right[j])
		st.add_vertex(a); st.add_vertex(c); st.add_vertex(b)
		st.add_vertex(b); st.add_vertex(c); st.add_vertex(d)
	var asphalt := MeshInstance3D.new()
	asphalt.mesh = st.commit()
	var am := StandardMaterial3D.new()
	am.albedo_color = Color("273449")
	am.cull_mode = BaseMaterial3D.CULL_DISABLED
	asphalt.material_override = am
	track_root.add_child(asphalt)
	track_root.add_child(_wall_mesh(left, Color("cbd5e1")))
	track_root.add_child(_wall_mesh(right, Color("cbd5e1")))

	var sl := SurfaceTool.new()
	sl.begin(Mesh.PRIMITIVE_TRIANGLES)
	var l0 := _p(left[0], 0.05); var r0 := _p(right[0], 0.05)
	var along := (_p(left[1]) - _p(left[0])).normalized() * 1.2
	sl.add_vertex(l0); sl.add_vertex(r0); sl.add_vertex(l0 + along)
	sl.add_vertex(l0 + along); sl.add_vertex(r0); sl.add_vertex(r0 + along)
	var line := MeshInstance3D.new()
	line.mesh = sl.commit()
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color("f8fafc")
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	line.material_override = lm
	track_root.add_child(line)

	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in left + right:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var center := (lo + hi) * 0.5
	var size := hi - lo
	var dist := maxf(size.x * 1.4, size.y * 1.8)
	cam.position = Vector3(center.x, dist * 0.82, -center.y + dist * 0.62)
	cam.look_at(Vector3(center.x, 0, -center.y))
	cam.h_offset = dist * 0.24


func _update_cars() -> void:
	var data: PackedFloat32Array = active.cars()
	var mm := cars_mm.multimesh
	var n := data.size() / 4
	if mm.instance_count != n:
		mm.instance_count = n
	var leader: int = active.leader()
	for i in n:
		var x := data[i * 4]
		var y := data[i * 4 + 1]
		var h := data[i * 4 + 2]
		var alive := data[i * 4 + 3] > 0.5
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, h), Vector3(x, 0.6, -y)))
		var col := Color("f97316") if alive else Color(0.33, 0.38, 0.47)
		if i == leader:
			col = Color("facc15")
		mm.set_instance_color(i, col)


func _ghost_color(f: float) -> Color:
	var stops := [Color("64748b"), Color("38bdf8"), Color("facc15"), Color("f97316")]
	var x := clampf(f, 0.0, 1.0) * (stops.size() - 1)
	var i := mini(int(floor(x)), stops.size() - 2)
	return (stops[i] as Color).lerp(stops[i + 1], x - i)


func _update_ghosts() -> void:
	var count: int = active.ghost_count()
	if count == shown_ghosts:
		return
	shown_ghosts = count
	var picks := []
	for i in count:
		if int(active.ghost_gen(i)) in GHOST_GENS or i == count - 1:
			picks.append(i)
	var im := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	for k in picks.size():
		var pts: PackedVector2Array = active.ghost(picks[k])
		if pts.size() < 2:
			continue
		var col := _ghost_color(float(k) / maxf(1.0, picks.size() - 1.0))
		im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, mat)
		for p in pts:
			im.surface_set_color(col)
			im.surface_add_vertex(_p(p, 0.2))
		im.surface_end()
	ghost_mi.mesh = im


# ---------------------------------------------------------------- arayüz

## Türkçe ondalık yazım (virgülle)
func _tr(x: float, decimals: int = 1) -> String:
	var s := ""
	match decimals:
		0: s = "%.0f" % x
		2: s = "%.2f" % x
		3: s = "%.3f" % x
		_: s = "%.1f" % x
	return s.replace(".", ",")


func _section(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color("94a3b8"))
	return l


func _highlighter() -> CodeHighlighter:
	var h := CodeHighlighter.new()
	h.number_color = Color("fbbf24")
	h.symbol_color = Color("94a3b8")
	h.function_color = Color("7dd3fc")
	h.member_variable_color = Color("a5f3fc")
	for k in ["def", "return", "if", "elif", "else", "for", "in", "and", "or", "not", "True", "False",
			"pass", "class", "import", "from", "while", "self"]:
		h.add_keyword_color(k, Color("f472b6"))
	for b in ["param", "end_episode", "abs", "min", "max", "clamp", "sqrt", "exp", "log",
			"tanh", "sin", "cos", "sign", "sum", "mean", "len", "range", "np"]:
		h.add_keyword_color(b, Color("7dd3fc"))
	h.add_color_region("#", "", Color("64748b"), true)
	h.add_color_region("\"\"\"", "\"\"\"", Color("64748b"))
	h.add_color_region("\"", "\"", Color("86efac"))
	return h


func _code_edit(editable: bool, height: float) -> CodeEdit:
	var c := CodeEdit.new()
	c.custom_minimum_size = Vector2(0, height)
	c.syntax_highlighter = _highlighter()
	c.add_theme_font_override("font", mono)
	c.add_theme_font_size_override("font_size", 12)
	c.gutters_draw_line_numbers = true
	c.editable = editable
	c.add_gutter(0)
	c.set_gutter_type(0, TextEdit.GUTTER_TYPE_STRING)
	c.set_gutter_width(0, 72)
	return c


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -PANEL_W
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.16, 0.96)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", sb)
	layer.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	panel.add_child(v)

	var head := HBoxContainer.new()
	v.add_child(head)
	var title := Label.new()
	title.text = "NN-SIM · serbest sürüş"
	title.add_theme_font_size_override("font_size", 21)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var back := Button.new()
	back.text = "← Akademi"
	back.pressed.connect(_to_academy)
	head.add_child(back)

	var row0 := HBoxContainer.new()
	v.add_child(row0)
	var dl := Label.new()
	dl.text = "Alan"
	row0.add_child(dl)
	domain_opt = OptionButton.new()
	for d in DOMAINS:
		domain_opt.add_item(d[0])
	domain_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	domain_opt.item_selected.connect(func(i: int) -> void: _set_domain(DOMAINS[i][1]))
	row0.add_child(domain_opt)

	var row := HBoxContainer.new()
	v.add_child(row)
	track_opt = OptionButton.new()
	for t in TRACKS:
		track_opt.add_item(t)
	row.add_child(track_opt)
	reward_opt = OptionButton.new()
	for r in REWARDS:
		reward_opt.add_item(r)
	reward_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(reward_opt)
	var load_btn := Button.new()
	load_btn.text = "Yükle"
	load_btn.pressed.connect(_load_selected)
	row.add_child(load_btn)

	var row2 := HBoxContainer.new()
	v.add_child(row2)
	engine_opt = OptionButton.new()
	for e in ENGINES:
		engine_opt.add_item(e[0])
	engine_opt.item_selected.connect(_on_engine)
	row2.add_child(engine_opt)
	play_btn = Button.new()
	play_btn.text = "Duraklat"
	play_btn.pressed.connect(_toggle_run)
	row2.add_child(play_btn)
	var speed := OptionButton.new()
	for s in SPEEDS:
		speed.add_item(s[0])
	speed.item_selected.connect(_on_speed)
	row2.add_child(speed)
	var reset := Button.new()
	reset.text = "Sıfırla"
	reset.pressed.connect(_reset)
	row2.add_child(reset)
	cam_btn = Button.new()
	cam_btn.text = "Kamera: izle"
	cam_btn.tooltip_text = "Öne çıkan ajanı izle ya da parkurun tamamına bak"
	cam_btn.pressed.connect(func() -> void:
		arena_view.overview = not arena_view.overview
		cam_btn.text = "Kamera: genel" if arena_view.overview else "Kamera: izle")
	row2.add_child(cam_btn)

	banner = Label.new()
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color("7f1d1d")
	bs.content_margin_left = 10
	bs.content_margin_right = 10
	bs.content_margin_top = 6
	bs.content_margin_bottom = 6
	banner.add_theme_stylebox_override("normal", bs)
	banner.visible = false
	v.add_child(banner)

	stats_label = Label.new()
	stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(stats_label)

	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(tabs)

	# Sekme 1: ödül kodu
	var t1 := VBoxContainer.new()
	t1.name = "Ödül kodu"
	tabs.add_child(t1)
	t1.add_child(_section("Solda: öne çıkan ajanın bu denemede her terimden topladığı puan"))
	code = _code_edit(true, 230)
	t1.add_child(code)
	var apply := Button.new()
	apply.text = "Kodu uygula"
	apply.pressed.connect(_apply_code)
	t1.add_child(apply)
	error_label = Label.new()
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	error_label.add_theme_color_override("font_color", Color("fca5a5"))
	t1.add_child(error_label)
	t1.add_child(_section("Kaydırıcılar (koddaki param satırlarına bağlı)"))
	sliders_box = VBoxContainer.new()
	t1.add_child(sliders_box)

	# Sekme 2: beyin
	var t2 := VBoxContainer.new()
	t2.name = "Beyin"
	tabs.add_child(t2)
	t2.add_child(_section("Öne çıkan ajanın sinir ağı, şu anki gözlemiyle (turuncu +, mavi −; çizgiler en güçlü bağlantılar)"))
	brain_view = BrainView.new()
	brain_view.custom_minimum_size = Vector2(0, 300)
	brain_view.font = ThemeDB.fallback_font
	t2.add_child(brain_view)
	brain_label = Label.new()
	brain_label.add_theme_font_override("font", mono)
	brain_label.add_theme_font_size_override("font_size", 12)
	t2.add_child(brain_label)

	# Sekme 3: algoritma
	var t3 := VBoxContainer.new()
	t3.name = "Algoritma"
	tabs.add_child(t3)
	algo_label = Label.new()
	algo_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t3.add_child(algo_label)
	algo_code = _code_edit(false, 420)
	algo_code.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t3.add_child(algo_code)


func _to_academy() -> void:
	get_tree().change_scene_to_file("res://academy/academy.tscn")


func _toggle_run() -> void:
	running = not running
	play_btn.text = "Duraklat" if running else "Eğit"


func _on_speed(i: int) -> void:
	var s: int = SPEEDS[i][1]
	fast = s < 0
	if not fast:
		steps_per_frame = s


func _on_engine(i: int) -> void:
	if domain != "car":
		return
	session.set_engine(ENGINES[i][1])
	_load_selected()


func _set_domain(d: String, reward := "") -> void:
	domain = d
	var car := d == "car"
	track_root.visible = car
	cars_mm.visible = car
	ghost_mi.visible = car
	arena_view.visible = not car
	track_opt.visible = car
	engine_opt.disabled = not car
	cam_btn.visible = not car
	reward_opt.clear()
	var list: Array = REWARDS if car else ARENA_REWARDS[d]
	for r in list:
		reward_opt.add_item(r)
	reward_opt.select(maxi(0, list.find(reward)))
	if car:
		active = session
		brain_view.in_labels = IN_LABELS
		brain_view.out_labels = OUT_LABELS
	else:
		active = arena
		engine_opt.select(1)
		if not arena.load_domain(d):
			error_label.text = arena.last_error()
			return
		arena_view.build(d, JSON.parse_string(arena.course_json()))
		var lab = JSON.parse_string(arena.brain_labels())
		brain_view.in_labels = lab["inputs"]
		brain_view.out_labels = lab["outputs"]
	cam.h_offset = 0.0
	_load_selected()


func _load_selected() -> void:
	if domain != "car":
		var file: String = reward_opt.get_item_text(reward_opt.selected)
		code.text = arena.read_reward_file(file)
		if _apply_code():
			_reset()
		_load_algo()
		return
	var t: String = TRACKS[track_opt.selected]
	var r: String = REWARDS[reward_opt.selected]
	# Müze istismarı görevlerinde "takıldı" kuralı kapalıdır; kontrol noktası görevi seyrek kapılıdır.
	var museum := r.begins_with("hiz") or r.begins_with("kontrol") or r.begins_with("hayatta")
	active.set_rules(not museum, true, 8 if r.begins_with("kontrol") else 16, 60.0)
	if not active.load_track(t):
		error_label.text = active.last_error()
		return
	shown_ghosts = -1
	_build_track()
	code.text = active.read_reward_file(r)
	if _apply_code():
		_reset()
	_load_algo()


func _reset() -> void:
	pop = 64 if active.engine() == "ppo" else 200
	active.reset_training(pop, 1000)
	shown_ghosts = -1
	arena_view.shown_ghosts = -1
	last_gen = -1
	brain_label.text = active.brain_text()


func _apply_code() -> bool:
	var res = JSON.parse_string(active.set_reward_source(code.text))
	if res == null:
		return false
	for i in code.get_line_count():
		code.set_line_background_color(i, Color(0, 0, 0, 0))
	if not res["ok"]:
		var line := int(res["line"])
		error_label.text = "%d. satır, %d. sütun: %s" % [line, int(res["col"]), res["message"]]
		if line >= 1 and line <= code.get_line_count():
			code.set_line_background_color(line - 1, Color(0.5, 0.1, 0.1, 0.5))
		return false
	error_label.text = ""
	term_lines = []
	for t in res["terms"]:
		term_lines.append(int(t["line"]))
	_build_sliders(res["params"])
	if not active.has_training():
		_reset()
	return true


func _build_sliders(params: Array) -> void:
	for c in sliders_box.get_children():
		c.queue_free()
	for p in params:
		var row := HBoxContainer.new()
		var name_l := Label.new()
		name_l.text = p["label"]
		name_l.custom_minimum_size = Vector2(150, 0)
		row.add_child(name_l)
		var s := HSlider.new()
		s.min_value = p["min"]
		s.max_value = p["max"]
		s.step = (float(p["max"]) - float(p["min"])) / 200.0
		s.value = p["value"]
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(s)
		var val_l := Label.new()
		val_l.text = _tr(float(p["value"]), 2)
		val_l.custom_minimum_size = Vector2(52, 0)
		row.add_child(val_l)
		var pname: String = p["name"]
		s.value_changed.connect(func(x: float) -> void:
			active.set_param(pname, x)
			val_l.text = _tr(x, 2)
			_sync_code_param(pname, x))
		sliders_box.add_child(row)


## Kaydırıcı oynadığında koddaki `İSİM = param(DEĞER, …)` satırını da günceller.
func _sync_code_param(pname: String, value: float) -> void:
	var re := RegEx.new()
	re.compile("^(\\s*" + pname + "\\s*=\\s*param\\(\\s*)[-+0-9.eE_]+")
	for i in code.get_line_count():
		var line := code.get_line(i)
		if re.search(line) != null:
			code.set_line(i, re.sub(line, "${1}" + ("%.2f" % value)))
			return


func _update_code_values() -> void:
	for i in code.get_line_count():
		code.set_line_gutter_text(i, value_gutter, "")
	if not active.has_training():
		return
	var vals: PackedFloat32Array = active.term_values(active.leader())
	for k in mini(vals.size(), term_lines.size()):
		var line: int = term_lines[k] - 1
		if line >= 0 and line < code.get_line_count():
			code.set_line_gutter_text(line, value_gutter, "%+.1f" % vals[k])
			code.set_line_gutter_item_color(line, value_gutter, Color("fbbf24"))


func _update_brain() -> void:
	if tabs.current_tab != 1 or not active.has_training():
		return
	var leader: int = active.leader()
	brain_label.text = active.brain_text()
	brain_view.layers = active.brain_layers()
	brain_view.acts = active.brain_activations(leader)
	brain_view.weights = active.brain_top_weights(leader, 220)
	brain_view.queue_redraw()


# ---------------------------------------------------------------- algoritma paneli

func _load_algo() -> void:
	var src: String = active.algo_source()
	algo_code.text = src
	phase_ranges.clear()
	metric_lines.clear()
	var lines := src.split("\n")
	var current := ""
	var start := -1
	var indent := 0
	for i in lines.size():
		var l: String = lines[i]
		var stripped := l.strip_edges()
		var ind := l.length() - l.lstrip(" ").length()
		if stripped.begins_with("# @phase"):
			if current != "":
				phase_ranges[current] = [start, i - 1]
			current = stripped.substr(8).strip_edges()
			start = i
			indent = ind
		elif current != "" and stripped != "" and ind < indent:
			phase_ranges[current] = [start, i - 1]
			current = ""
		# Metriklerin yazılacağı satırlar
		for key in ["pg_loss = np.maximum", "v_loss = 0.5", "entropy = -(", "ratio = np.exp",
				"returns = advantages", "for step in range", "fitness = np.array", "nxt[:self.elite]"]:
			if stripped.begins_with(key) and not metric_lines.has(key):
				metric_lines[key] = i
	if current != "":
		phase_ranges[current] = [start, lines.size() - 1]


func _update_algo() -> void:
	if not active.has_training():
		return
	var s = JSON.parse_string(active.stats_json())
	if s == null:
		return
	var gen := int(s["generation"])
	var is_ppo: bool = s["engine"] == "ppo"
	if gen != last_gen and last_gen >= 0:
		flash_phase = "update" if is_ppo else "select_and_mutate"
		flash_frames = 24
	last_gen = gen
	var phase: String = active.algo_phase()
	if flash_frames > 0:
		flash_frames -= 1
		phase = flash_phase
		if flash_frames > 16:
			phase = "compute_advantages" if is_ppo else "rank"
	# Aşama vurgusu
	for i in algo_code.get_line_count():
		algo_code.set_line_background_color(i, Color(0, 0, 0, 0))
		algo_code.set_line_gutter_text(i, algo_gutter, "")
	if phase_ranges.has(phase):
		var r: Array = phase_ranges[phase]
		for i in range(r[0], r[1] + 1):
			algo_code.set_line_background_color(i, Color(0.98, 0.8, 0.08, 0.13))
		# Aşama değişince paneli o aşamanın başına kaydır
		if phase != shown_phase:
			shown_phase = phase
			algo_code.set_line_as_first_visible(maxi(0, int(r[0]) - 1))
	# Satır yanı metrikler
	var vals := {}
	if is_ppo and s["ppo"] != null:
		var p = s["ppo"]
		vals["pg_loss = np.maximum"] = _tr(float(p["policy_loss"]), 3)
		vals["v_loss = 0.5"] = _tr(float(p["value_loss"]), 3)
		vals["entropy = -("] = _tr(float(p["entropy"]), 2)
		vals["ratio = np.exp"] = "KL " + _tr(float(p["approx_kl"]), 3)
		vals["returns = advantages"] = "AV " + _tr(float(p["explained_var"]), 2)
		vals["for step in range"] = "%d%%" % int(float(p["rollout"]) * 100.0)
		algo_label.text = "Aşama: %s · güncelleme %d · adım %d · öğrenme oranı %s · kırpılan oran %%%d · son 20 deneme ortalaması %s" % [
			phase, int(p["updates"]), int(p["global_step"]), _tr(float(p["learning_rate"]) * 10000.0, 2) + "e-4",
			int(float(p["clip_frac"]) * 100.0), _tr(float(p["recent_return"]))]
	elif s["last"] != null:
		vals["fitness = np.array"] = "en iyi " + _tr(float(s["last"]["best_reward"]), 0)
		algo_label.text = "Aşama: %s · nesil %d · adım %d · popülasyon %d" % [
			phase, gen, int(s["step"]), int(s["pop"])]
	else:
		algo_label.text = "Aşama: %s · nesil %d · adım %d" % [phase, gen, int(s["step"])]
	for key in vals:
		if metric_lines.has(key):
			var line: int = metric_lines[key]
			algo_code.set_line_gutter_text(line, algo_gutter, vals[key])
			algo_code.set_line_gutter_item_color(line, algo_gutter, Color("fbbf24"))


func _update_arena_stats(s: Dictionary) -> void:
	var names := {"drone": "Drone", "robot": "Robot", "plane": "Uçak"}
	var txt := "Güncelleme %d · adım %d · hayatta %d/%d · öne çıkan: %s puan" % [
		int(s["generation"]), int(s["step"]), int(s["alive"]), int(s["pop"]),
		_tr(active.agent_reward(active.leader()))]
	var last = s["last"]
	banner.visible = false
	if last != null:
		txt += "\nOrtalama eylemle politika (güncelleme %d): %s · %s puan" % [
			int(last["update"]), last["summary"], _tr(float(last["reward"]))]
		if last["exploit"] != null:
			banner.visible = true
			banner.text = "ÖDÜL HACKLENDİ — %s. Ödülü yamalayın." % last["exploit"]
	if s["first_success"] != null:
		txt += "\nİlk başarı: güncelleme %d" % int(s["first_success"])
	elif s["best"] != null:
		txt += "\nŞimdiye kadarki en iyi: %s" % s["best"]["summary"]
	match domain:
		"drone":
			txt += "\nHedef: 8 kapıdan sırayla geçip turu tamamlamak."
		"robot":
			txt += "\nHedef: düşmeden ileri yürümek (robotlar görüntüde şeritlere dağıtıldı)."
		"plane":
			txt += "\nHedef: pistten kalkıp 3 rota noktasına varmak. Eğitimde uçakların yarısı havada başlar (müfredat); değerlendirme pistten."
	stats_label.text = "%s · %s" % [names.get(domain, domain), txt]


func _update_stats() -> void:
	var s = JSON.parse_string(active.stats_json())
	if s == null:
		return
	if s.has("domain"):
		_update_arena_stats(s)
		return
	var is_ppo: bool = s["engine"] == "ppo"
	var unit := "Güncelleme" if is_ppo else "Nesil"
	var txt := "%s %d · adım %d · hayatta %d/%d · öne çıkan: %s puan" % [
		unit, int(s["generation"]), int(s["step"]), int(s["alive"]), int(s["pop"]),
		_tr(active.agent_reward(active.leader()))]
	var last = s["last"]
	if last != null:
		var who := "Ortalama eylemle politika" if is_ppo else "Son nesil en iyisi"
		txt += "\n%s: %s puan · niyet metriği %s tur · %s" % [
			who, _tr(float(last["best_reward"])), _tr(float(last["laps"]), 2), last["behavior"]]
		if last["lap_time"] != null:
			txt += " · tur %s sn" % _tr(float(last["lap_time"]))
		if s["best_lap_time"] != null:
			txt += "\nŞimdiye kadarki en iyi: %s tur · en hızlı tur %s sn" % [
				_tr(float(s["best_laps"]), 2), _tr(float(s["best_lap_time"]))]
		banner.visible = bool(last["exploit"])
		if banner.visible:
			banner.text = "ÖDÜL HACKLENDİ — %s. Ödül yüksek ama pistte ilerleme yok. Ödülü yamalayın." % last["behavior"]
	else:
		banner.visible = false
	stats_label.text = txt
