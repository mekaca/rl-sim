extends Control
## Seviye brifingi: hikâye, LIDAR ve kamera ne görür, "araban pisti bilmiyor", tahmin sorusu,
## parkur haritası, hedefler, kurallar ve bütçe.
## Önce keşif (kesif.gd): tahmin kaydedilir, cevabı ve açıklaması ilk sınavdan sonra gelir; seviyenin
## kavramı seviye geçilince açılır (o zamana dek "Kavram: seviyeyi geçince açılır").

const UI := preload("res://academy/ui.gd")
const Kesif := preload("res://academy/kesif.gd")
const TrackMap := preload("res://academy/track_map.gd")
const Brifing := preload("res://academy/brifing.gd")

var app


func open(_args: Dictionary) -> void:
	var d: Dictionary = app.level_def(app.level_id)
	var e: Dictionary = app.level_entry(app.level_id)
	var world: Dictionary = JSON.parse_string(app.acad.world_json(true))
	var lim: Dictionary = d["limits"]

	# Parkur haritası
	var tm := TrackMap.new()
	tm.set_track(app.acad.track_left(), app.acad.track_right(), app.acad.track_center(), world)
	tm.custom_minimum_size = Vector2(300, 260)
	var cws: int = world.get("crosswalks", []).size()
	var info := "%s · %d m" % [String(d["track"]).replace("akademi_", "").capitalize(), int(e.get("track_length", 0))]
	if cws > 0:
		info += " · %d yaya geçidi" % cws
	var extra: Array = [UI.chip(info, UI.MUTED, UI.PANEL2)]
	if cws > 0:
		extra.append(UI.chip("● yaya", UI.PED, UI.PANEL2))
	if world.get("zones", []).size() > 0:
		extra.append(UI.chip("▮ engel bölgesi (her denemede yer değiştirir)", UI.CONE, UI.PANEL2))
	elif world.get("obstacles", []).size() > 0:
		extra.append(UI.chip("▮ engel", UI.PURPLE, UI.PANEL2))

	var senses: Array = [["LIDAR ne görür?", "Her ışın boyunca en yakın şeyin uzaklığını çok iyi ölçer, ama çarptığı şeyin ne olduğunu bilmez. Kenar, koni, yaya: hepsi yalnızca \"bir şey\"."]]
	if bool(lim.get("camera", false)):
		senses.append(["Kamera ne görür?", "Kaba bir görüntü. Görüntü işleme her pikselin ne olduğunu söyler: yol, kenar, engel, yaya. Uzaktaki küçük bir nesne yalnızca birkaç piksel kaplar. Menzil: %d m." % int(lim.get("camera_range_m", 25))])
	senses.append(["Hakem ne görür?", "Ödül (hakem) pisti bilir: ne kadar ilerlediğini, çarpıp çarpmadığını ölçer. Araba bunları görmez; yalnızca ödülü alır."])
	senses.append(["Neyi bilmiyor?", "Bu haritayı yalnızca sen görüyorsun. Araba dünyayı sadece sensörleriyle görür. Pisti bilen tek şey hakem, yani ödül."])

	Brifing.build(self, app, {
		"visual": tm,
		"visual_title": "Parkur · üstten",
		"visual_extra": extra,
		"senses": senses,
		"rules": _rules(d, world),
		"budget": ["%d NESİL" % int(lim["generations"]), "SENSÖR PUANI ≤ %s" % UI.num(float(lim["sensor_points"]), 0),
			"BEYİN ≤ %d NÖRON" % int(lim["max_neurons"])],
		"pred_title": "Tahmin et · eğitimin başında ne olacak?",
		"extra_buttons": [UI.button("Önce sen sür: Ajan ol", "", _manual)],
	})


func _manual() -> void:
	app.go("training", {"mode": "manual", "back": "briefing"})


func _garage() -> void:
	app.go("garage")


func _rules(d: Dictionary, world: Dictionary) -> Array:
	var out := []
	var things := ["kenara"]
	if world.get("obstacles", []).size() > 0 or world.get("zones", []).size() > 0:
		things.append("engele")
	if world.get("crosswalks", []).size() > 0:
		things.append("yayaya")
	var who := ", ".join(things)
	out.append("%s değen araba o denemeyi bitirir. Yalnızca gerçek temas sayılır; yakından geçmek serbest." % (who.substr(0, 1).to_upper() + who.substr(1)))
	out.append("Bir deneme en fazla %d saniye." % int(d.get("episode_s", 90)))
	out.append("%d saniye boyunca ilerleyemeyen araba elenir." % int(d.get("stuck_window_s", 3)))
	var ps = d.get("pedestrian_safety", null)
	if ps is Dictionary:
		out.append("Yoldaki bir yayanın %s m yakınından %s m/s'den hızlı geçmek yasak: deneme biter." % [UI.num(float(ps["distance_m"])), UI.num(float(ps["speed_mps"]), 0)])
	if world.get("crosswalks", []).size() > 0:
		out.append("Yayalar her denemede farklı zamanlarda karşıya geçer.")
	var react := false
	var group := false
	var waiting := false
	for c in d.get("world", {}).get("crosswalks", []):
		if c.get("react_m", null) != null:
			react = true
			var g = c.get("react_group", [1, 1])
			if g is Array and g.size() == 2 and int(g[1]) > 1:
				group = true
			if c.get("react_wait_m", null) != null:
				waiting = true
	if waiting and group:
		out.append("Çocuklar kaldırımın kenarında gruplar hâlinde bekler; araba yaklaşınca peş peşe koşarak karşıya geçerler. LIDAR kaldırım kenarının arkasını göremez.")
	elif waiting:
		out.append("Çocuklar kaldırımın kenarında bekler; araba yaklaşınca koşarak karşıya geçerler. LIDAR kaldırım kenarının arkasını göremez.")
	elif group:
		out.append("Araba geçide yaklaşınca çocuklar gruplar hâlinde yola çıkar: arabanın tam önüne.")
	elif react:
		out.append("Araba geçide yaklaşınca bekleyen yaya, arabanın tam önüne çıkacak şekilde yola adım atar.")
	if world.get("zones", []).size() > 0:
		out.append("Engellerin yeri her denemede değişir.")
	var noise := float(d["limits"].get("lidar_noise_m", 0.0))
	if noise > 0.0:
		out.append("LIDAR ölçümlerinde yaklaşık ±%s m gürültü var." % UI.num(noise))
	return out
