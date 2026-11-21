extends SubViewportContainer
## Uzay Üssü'nün vitrini: garajda döner tablada yavaşça dönen iniş roketi (ayrıntılı model, şeridi
## turuncu; motor çanı ortada, alev yok). Hız sensörü açıksa gövdenin altındaki Doppler radarından
## yere doğru soluk yeşil ışın konisi; yerçekimi sensörü açıksa gövdede yeşil ışıklı küçük kutu.

const UI := preload("res://academy/ui.gd")
const UzayView := preload("res://academy/uzay_view.gd")

var vp: SubViewport
var root3: Node3D
var pivot: Node3D
var cam: Camera3D
var beam: MeshInstance3D
var grav_box: MeshInstance3D
var _turn := 0.45


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(vp)
	root3 = Node3D.new()
	vp.add_child(root3)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0a1017")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.76, 0.85)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.ssao_enabled = true
	env.ssao_radius = 1.0
	we.environment = env
	root3.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, -42, 0)
	key.light_energy = 1.6
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 30.0
	key.shadow_blur = 1.2
	root3.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-5.0, 6.0, 5.0)
	rim.light_color = Color(0.55, 0.75, 1.0)
	rim.light_energy = 1.6
	rim.omni_range = 16.0
	root3.add_child(rim)
	# Döner tabla
	var disc := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 3.6
	cy.bottom_radius = 3.7
	cy.height = 0.12
	cy.radial_segments = 64
	disc.mesh = cy
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.16, 0.19, 0.23)
	dm.roughness = 0.5
	dm.metallic = 0.3
	disc.material_override = dm
	disc.position = Vector3(0, -0.06, 0)
	root3.add_child(disc)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 3.55
	tm.outer_radius = 3.65
	tm.rings = 64
	ring.mesh = tm
	ring.scale = Vector3(1, 0.3, 1)
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = UI.ORANGE
	ring.material_override = rm
	ring.position = Vector3(0, 0.01, 0)
	root3.add_child(ring)
	pivot = Node3D.new()
	root3.add_child(pivot)
	# Roket: ayak tabanları tablada (ağırlık merkezi 2,1 m yukarıda)
	var h := UzayView.build_hero(UI.ORANGE)
	var rocket: Node3D = h["root"]
	(h["flame"] as Node3D).visible = false
	rocket.position = Vector3(0, 2.1, 0)
	pivot.add_child(rocket)
	# Hız sensörünün ışın konisi (yerden radara)
	var radar := UzayView._v3(UzayView._pick(UzayView.rocket_info(), ["hiz_sensoru", "radar", "doppler_radar"]), Vector3(0.75, -0.85, 0.0))
	beam = MeshInstance3D.new()
	var cone := CylinderMesh.new()
	var ry := maxf(2.1 + radar.y, 0.3)
	cone.top_radius = 0.1
	cone.bottom_radius = 0.9
	cone.height = ry
	cone.radial_segments = 24
	beam.mesh = cone
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.albedo_color = Color(0.29, 0.87, 0.5, 0.16)
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.material_override = bm
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position = Vector3(radar.x, ry * 0.5, radar.z)
	pivot.add_child(beam)
	grav_box = MeshInstance3D.new()
	var gb := BoxMesh.new()
	gb.size = Vector3(0.28, 0.28, 0.28)
	grav_box.mesh = gb
	grav_box.material_override = UzayView._glow(UI.GREEN, 3.0)
	grav_box.position = Vector3(0, 2.1 + 1.25, 1.12)
	pivot.add_child(grav_box)
	cam = Camera3D.new()
	cam.current = true
	cam.near = 0.1
	cam.fov = 32.0
	root3.add_child(cam)
	# Kamera roket_bilgi.json'daki vitrin önerisinden (yoksa varsayılan)
	var pos := Vector3(8.8, 4.6, 8.8)
	var look := Vector3(0, 2.6, 0)
	var vt = UzayView._pick(UzayView._pick(UzayView.rocket_info(), ["kameralar"]), ["vitrin"])
	if vt is Dictionary:
		pos = UzayView._v3(UzayView._pick(vt, ["konum"]), pos)
		look = UzayView._v3(UzayView._pick(vt, ["bakis_noktasi"]), look)
		if UzayView._pick(vt, ["fov_dikey"]) != null:
			cam.fov = float(vt["fov_dikey"])
	cam.look_at_from_position(pos, look, Vector3.UP)


## Garajdaki seçenekler: hız sensörü (radarın ışını) ve yerçekimi sensörü görünür mü
func set_options(velocity: bool, gravity: bool) -> void:
	beam.visible = velocity
	grav_box.visible = gravity


func _process(delta: float) -> void:
	pivot.rotation.y += delta * _turn
