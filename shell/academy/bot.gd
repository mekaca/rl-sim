extends Node
## Oyuncu botu: akademiyi bir oyuncu gibi düğmelere basarak oynar ve her adımda ekran görüntüsü
## alır. Oyun denemesi ve arayüz denetimi için.
##
## Komut satırı: godot --path shell -- --no-save --unlock-all --bot=akademi_06 --bot-shots=/klasör
##   --bot=<seviye>      o seviyeyi ipuçlarına uyarak oynar
##   --bot=hepsi         bütün seviyeleri sırayla ipuçlarına uyarak oynar ve özet yazar
##   --bot=hepsi-hazir   her seviyenin yalnızca hazır kurulumunu dener
##   --bot=tam           her seviyede önce "Ajan ol" ile kendisi sürer (LIDAR'a bakan basit bir
##                       refleks: açık yana direksiyon, önü daralınca fren), sonra ipuçlarıyla eğitir
##   --bot=ucus_03       Uçuş Akademisi'nin o seviyesini ipuçlarına uyarak oynar
##   --bot=ucus-hepsi    Uçuş Akademisi'nin bütün seviyelerini sırayla oynar ve özet yazar
##   --bot=ucak_03       Uçak Akademisi'nin o seviyesini seviyenin çözüm kurulumuyla oynar
##   --bot=ucak-hepsi    Uçak Akademisi'nin bütün seviyelerini çözüm kurulumuyla oynar ve özet yazar
##   --bot=ucak-hepsi-hazir  aynısı, seviyenin başlangıç (garaj) kurulumuyla
##   --bot=robot_03      Robot Laboratuvarı'nın o seviyesini seviyenin çözüm kurulumuyla oynar
##   --bot=robot-hepsi   Robot Laboratuvarı'nın bütün seviyelerini çözüm kurulumuyla oynar ve özet yazar
##   --bot=robot-hepsi-hazir  aynısı, seviyenin başlangıç (garaj) kurulumuyla
##   --bot=uzay_03       Uzay Üssü'nün o seviyesini seviyenin çözüm kurulumuyla oynar
##   --bot=uzay-hepsi    Uzay Üssü'nün bütün seviyelerini çözüm kurulumuyla oynar ve özet yazar
##   --bot=uzay-hepsi-hazir  aynısı, seviyenin başlangıç (garaj) kurulumuyla
## Tıklamalar gerçek fare olaylarıdır (Viewport.push_input): Düğmenin üstünü bir panel kapatıyorsa
## tıklama o panele gider; devre dışı düğmeye basılamaz. Kaydırıcılar oyuncunun sürüklediği gibi
## değer alır. Her adım "BOT" önekiyle standart çıktıya yazılır; ekranlardaki metinler de dökülür.
##
## Bir seviyede: haritada seç, brifing ve tahmin (doğru yanıt), garaj, hazır kurulumla eğitim (önce
## 5 sn gerçek zamanlı, sonra Hızlı ileri; üçüncü yıldız "en çok N nesil" ise N'yi aşmadan), sınav,
## sonuç. Üç yıldız alana dek (en çok 4 eğitim) sonuç ekranındaki ipucuna uyar: ödül kartı, kamera,
## popülasyon, hız sınırı, uzun bekleme cezası, ışın (bütçeye ve "en çok N ışın" hedefine sığdığı
## kadar), menzil, görüş açısı, nöron ya da yalnızca yeniden eğit.
##
## Önce keşif (kesif.gd): seviyenin ilk eğitiminde garaj kilitli; bot her akademide önce hazır kurulumu
## eğitip sınava sokar (--unlock-all verilse de). İpucu kademeli: bot "İpucunun devamını göster"e çözüm
## kademesi ("→" ile başlayan satır) görünene dek basar ve ona uyar. Özette seviye başına sınav sayısı
## ve her sınavın yıldızı yazılır.
##
## Uçuş Akademisi'nde: haritada "Uçuş Akademisi"ni seç, seviye, brifing ve tahmin, garaj, seviyenin
## hazır kurulumuyla eğitim (önce birkaç saniye gerçek zamanlı, sonra bütçe bitene dek Hızlı ileri),
## sınav (birkaç saniye izler, sonra "Sonucu göster"), sonuç. Üç yıldız alana dek (en çok 4 eğitim)
## ipucuna uyar: ödül kartı, öğrenme hızı, eğitimde rüzgâr, paralel drone sayısı, beyin, zaman ya da
## enerji cezası, fazla dönme cezası ya da yalnızca yeniden eğit.
##
## Uçak Akademisi'nde: haritada "Uçak Akademisi"ni seç, seviye, brifing ve tahmin, hazır kurulumla ilk
## eğitim ve sınav (garaj kilitli), ipucunun çözüm kademesini aç; sonra garajda seviyenin çözüm
## kurulumunu bir oyuncu gibi kur (ödül kartı, müfredat, çeşitli yaklaşmalar, öğrenme hızı,
## keşif, uçak sayısı, beyin, ödülün kaydırıcıları), eğit (önce birkaç saniye gerçek zamanlı, sonra
## bütçe bitene dek Hızlı ileri), sınav (birkaç saniye izler, sonra "Sonucu göster"), sonucu ve sınav
## ölçülerini yaz.
##
## Robot Laboratuvarı'nda: haritada "Robot Laboratuvarı"nı seç, seviye, brifing ve tahmin, hazır
## kurulumla ilk eğitim ve sınav (garaj kilitli), ipucunun çözüm kademesini aç; sonra garajda seviyenin
## çözüm kurulumunu bir oyuncu gibi kur (ödül kartı, beyin, paralel robot, öğrenme hızı;
## seviye izin veriyorsa "Düşünce denemeyi bitir", denge sensörü ve eklem hızı sensörleri, motorlar;
## ödülün kaydırıcıları), eğit (önce birkaç saniye gerçek zamanlı, sonra bütçe bitene dek Hızlı
## ileri), sınav (birkaç saniye izler, sonra "Sonucu göster"), sonucu ve sınav ölçülerini (yol, hız,
## gövde yüksekliği, enerji, yana kayma, düşüş) yaz.
##
## Uzay Üssü'nde: haritada "Uzay Üssü"nü seç, seviye, brifing ve tahmin, hazır kurulumla ilk eğitim ve
## sınav (garaj kilitli), ipucunun çözüm kademesini aç; sonra garajda seviyenin çözüm kurulumunu bir
## oyuncu gibi kur (ödül kartı, beyin, paralel roket, öğrenme hızı; seviye izin
## veriyorsa keşif, ufuk, denetim kipi, hız ve yerçekimi sensörleri, eğitimin gezegeni; ödülün
## kaydırıcıları), eğit (önce birkaç saniye gerçek zamanlı, sonra bütçe bitene dek Hızlı ileri),
## sınav (birkaç saniye izler, sonra "Sonucu göster"), sonucu ve sınav ölçülerini (bitiş, değme hızı,
## iniş alanına uzaklık, kalan yakıt, yere değiş, havada asılı süre) yaz.

var app
var level_id := ""
var shots_dir := ""
## --bot=hepsi ile: bu numaradan önceki seviyeleri atla
var from_level := 1
var _shot := 0
var _t0 := 0
## Son follow_hint'in garajda yaptıkları (özet için)
var _changes: Array = []
## Son sınavın sonucu: {stars, end, lap}
var _last: Dictionary = {}


func _ready() -> void:
	_t0 = Time.get_ticks_msec()
	if shots_dir != "":
		DirAccess.make_dir_recursive_absolute(shots_dir)
	_run.call_deferred()


func say(msg: String) -> void:
	print("BOT %6.1f sn │ %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, msg])


func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func frames(n: int = 2) -> void:
	for i in n:
		await get_tree().process_frame


func shot(name: String) -> void:
	_shot += 1
	# Pencere yoksa (--headless) çizim de yok: görüntü alınmaz, bot yazılarla çalışır
	if shots_dir == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var path := shots_dir.path_join("%03d_%s.png" % [_shot, name])
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(path)
		say("ekran görüntüsü: " + path.get_file())


func screen() -> Control:
	return app.current


func _all(n: Node, out: Array) -> void:
	out.append(n)
	for c in n.get_children():
		_all(c, out)


func nodes() -> Array:
	var out := []
	if screen() != null:
		_all(screen(), out)
	return out


func find_button(text: String) -> Button:
	for n in nodes():
		if n is Button and n.is_visible_in_tree() and String(n.text).strip_edges().begins_with(text):
			return n
	return null


## Ekrandaki görünür yazıları döker (ipuçları, sonuçlar, bütçe göstergeleri)
func dump(tag: String) -> void:
	var lines := []
	for n in nodes():
		if (n is Label or n is RichTextLabel) and n.is_visible_in_tree():
			var t := String(n.text).strip_edges().replace("\n", " ⏎ ")
			if t != "":
				lines.append(t)
	say("%s ekranındaki yazılar:\n      %s" % [tag, "\n      ".join(lines)])


## Gerçek fare tıklaması (basma ve bırakma), tuval koordinatında
func click_at(pos: Vector2) -> void:
	var vp := get_viewport()
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	vp.push_input(move, true)
	await frames(1)
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = pos
		ev.global_position = pos
		vp.push_input(ev, true)
		await frames(1)


func click_button(b: Button) -> bool:
	if b == null:
		return false
	if b.disabled:
		say("DÜĞME DEVRE DIŞI: %s (%s)" % [b.text, b.tooltip_text])
		return false
	say("tıkla: " + String(b.text).strip_edges().substr(0, 70))
	# Kaydırılabilir bir sütundaysa önce görünür yap (yoksa tıklama başka bir şeye gider)
	var p := b.get_parent()
	while p != null and not p is ScrollContainer:
		p = p.get_parent()
	if p is ScrollContainer:
		(p as ScrollContainer).ensure_control_visible(b)
		await frames(2)
	await click_at(b.get_global_rect().get_center())
	await frames(3)
	return true


func click(text: String) -> bool:
	var b := find_button(text)
	if b == null:
		say("DÜĞME YOK: " + text)
		return false
	return await click_button(b)


## Haritanın üstündeki akademi seçicisinden bir akademiye geç ("surus", "ucus", "ucak", "robot", "uzay")
func pick_academy(key: String) -> bool:
	for n in nodes():
		if n is Button and n.is_visible_in_tree() and n.has_meta("akademi") and String(n.get_meta("akademi")) == key:
			return await click_button(n)
	say("AKADEMİ DÜĞMESİ YOK: " + key)
	return false


## Başlığı verilen kaydırıcı (UI.slider_row: başlık etiketi + HSlider). Tam eşleşme yoksa başlığı bununla
## başlayan (ipuçları kaydırıcıyı birimsiz adıyla anar: 'İniş alanına yaklaşma' → "İniş alanına yaklaşma
## (10 m başına)")
func slider(title: String) -> HSlider:
	for exact in [true, false]:
		for n in nodes():
			if n is Label and n.is_visible_in_tree() and (String(n.text) == title if exact else String(n.text).begins_with(title + " (")):
				var row: Node = n.get_parent().get_parent()
				for c in row.get_children():
					if c is HSlider:
						return c
	return null


func drag_slider(title: String, value: float) -> bool:
	var s := slider(title)
	if s == null:
		say("KAYDIRICI YOK: " + title)
		return false
	value = clampf(value, s.min_value, s.max_value)
	if is_equal_approx(s.value, value):
		return false
	say("kaydırıcı: %s %s → %s" % [title, s.value, value])
	s.value = value
	await frames(3)
	return true


## Üçüncü yıldız "en çok N nesil" ise N, değilse 0
func _gen_goal() -> int:
	var third: Dictionary = app.level_def(app.level_id)["goals"]["third"]
	return int(third.get("value", 0)) if String(third.get("kind", "")) == "max_generations" else 0


## Hızlı ileri: bütçe bitene ya da nesil hedefine (varsa) dek
func train(goal: int) -> void:
	var acad = app.acad
	var guard := 0
	while guard < 60:
		guard += 1
		while acad.ff_running():
			await wait(0.2)
		await frames(3)
		var g: int = acad.generation()
		if g >= acad.budget() or (goal > 0 and g + 5 > goal and g > 0):
			break
		if not await click("Hızlı ileri"):
			await wait(0.5)
	say("eğitim bitti: %d / %d nesil%s" % [acad.generation(), acad.budget(), " (hedef en çok %d)" % goal if goal > 0 else ""])


## Eğit, sına, sonucu oku. Dönüş: bu sınavın yıldızı (_last'ta ayrıntı)
func attempt(tag: String) -> int:
	_last = {"stars": -1, "end": "başlamadı", "lap": null}
	if not await click("Eğitime başla"):
		dump("garaj")
		return -1
	await wait(5.5)
	await shot(tag + "_egitim_canli")
	await train(_gen_goal())
	await wait(1.0)
	await shot(tag + "_egitim_bitti")
	if not await click("Sınava geç"):
		return -1
	await wait(6.0)
	await shot(tag + "_sinav")
	# Sınav sürüşü erken biterse oyun sonuç ekranına kendisi geçer
	if screen().get("res") == null:
		if not await click("Sonucu göster"):
			return -1
		await wait(1.5)
	await shot(tag + "_sonuc")
	dump(tag + " sonuç")
	var res = screen().get("res")
	if res is Dictionary:
		var main: Dictionary = res.get("report", {}).get("main", {})
		_last = {"stars": int(res.get("stars", 0)), "end": String(main.get("end", "?")), "lap": main.get("lap_time", null)}
	say("%s: %d yıldız (%s)" % [tag, _last["stars"], _result_text()])
	return int(_last["stars"])


## Sınavların yıldızları: "1. sınav 0 ★ · 2. sınav 3 ★"
func _stars_text(list: Array) -> String:
	var out: Array = []
	for i in list.size():
		out.append("%d. sınav %d ★" % [i + 1, maxi(int(list[i]), 0)])
	return " · ".join(out)


func _result_text() -> String:
	var lap = _last.get("lap", null)
	var end := String(_last.get("end", "?"))
	var what := "tur %.1f sn" % float(lap) if lap != null else end
	return "%d ★, %s" % [int(_last.get("stars", 0)), what]


func _run() -> void:
	await wait(1.2)
	await shot("harita")
	match level_id:
		"hepsi":
			var summary := []
			for l in app.levels:
				if int(l["def"]["number"]) < from_level:
					continue
				var line: String = await _play_level(String(l["def"]["id"]), "s%d_" % int(l["def"]["number"]))
				summary.append(line)
				await click("Akademiye dön")
				await wait(1.0)
			say("ÖZET:\n      " + "\n      ".join(summary))
		"hepsi-hazir":
			await _all_starters()
		"uzay-hepsi", "uzay-hepsi-hazir":
			var summary := []
			for l in app.space_levels:
				if int(l["def"]["number"]) < from_level:
					continue
				var line: String = await _play_space(String(l["def"]["id"]), "z%d_" % int(l["def"]["number"]), level_id == "uzay-hepsi")
				summary.append(line)
				await click("Akademiye dön")
				await wait(1.0)
			say("ÖZET:\n      " + "\n      ".join(summary))
		"robot-hepsi", "robot-hepsi-hazir":
			var summary := []
			for l in app.robot_levels:
				if int(l["def"]["number"]) < from_level:
					continue
				var line: String = await _play_robot(String(l["def"]["id"]), "r%d_" % int(l["def"]["number"]), level_id == "robot-hepsi")
				summary.append(line)
				await click("Akademiye dön")
				await wait(1.0)
			say("ÖZET:\n      " + "\n      ".join(summary))
		"ucak-hepsi", "ucak-hepsi-hazir":
			var summary := []
			for l in app.plane_levels:
				if int(l["def"]["number"]) < from_level:
					continue
				var line: String = await _play_plane(String(l["def"]["id"]), "k%d_" % int(l["def"]["number"]), level_id == "ucak-hepsi")
				summary.append(line)
				await click("Akademiye dön")
				await wait(1.0)
			say("ÖZET:\n      " + "\n      ".join(summary))
		"ucus-hepsi":
			var summary := []
			for l in app.flight_levels:
				if int(l["def"]["number"]) < from_level:
					continue
				var line: String = await _play_flight(String(l["def"]["id"]), "u%d_" % int(l["def"]["number"]))
				summary.append(line)
				await click("Akademiye dön")
				await wait(1.0)
			say("ÖZET:\n      " + "\n      ".join(summary))
		"tam":
			var summary := []
			for l in app.levels:
				if int(l["def"]["number"]) < from_level:
					continue
				var id: String = l["def"]["id"]
				var tag := "s%d_" % int(l["def"]["number"])
				var drive: String = await _drive_manual(id, tag)
				var line: String = await _play_level(id, tag)
				summary.append(line + "\n        Ajan ol: " + drive)
				await click("Akademiye dön")
				await wait(1.0)
			say("ÖZET:\n      " + "\n      ".join(summary))
		_:
			var one: String
			if level_id.begins_with("uzay_"):
				one = await _play_space(level_id, "", true)
			elif level_id.begins_with("robot_"):
				one = await _play_robot(level_id, "", true)
			elif level_id.begins_with("ucak_"):
				one = await _play_plane(level_id, "", true)
			elif level_id.begins_with("ucus_"):
				one = await _play_flight(level_id, "")
			else:
				one = await _play_level(level_id, "")
			say("ÖZET:\n      " + one)
	await wait(1.0)
	get_tree().quit()


## Klavyede bir tuşa basılı tut ya da bırak (oyuncunun klavyesi gibi: Input olayı)
var _held := {}


func key(code: Key, down: bool) -> void:
	if bool(_held.get(code, false)) == down:
		return
	_held[code] = down
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)


func release_keys() -> void:
	for code in _held.keys():
		key(code, false)


## Haritada seviyeyi seçip "Önce sen sür: Ajan ol" ile arabayı klavyeyle sürer. Sürücü LIDAR'a
## bakan basit bir reflekstir: ışınların sol ve sağ yarısından hangisi daha açıksa o yana
## direksiyon kırar, ortadaki ışın 9 m'den kısaysa ya da hız 13 m/s'yi geçerse fren yapar.
## Dönüş: sürüşün sonucu
func _drive_manual(id: String, tag: String) -> String:
	if not await _select_on_map(id):
		return "seviye seçilemedi"
	if not await click("Önce sen sür: Ajan ol"):
		return "düğme yok"
	await wait(1.5)
	await shot(tag + "ajan_basla")
	var t := 0.0
	var shot_mid := false
	while t < 45.0:
		if bool(screen().get("finished")):
			break
		var lid: PackedFloat32Array = app.acad.lidar(0)
		var ang: PackedFloat32Array = app.acad.ray_angles()
		var cars: PackedFloat32Array = app.acad.cars()
		var v := cars[3] if cars.size() >= 4 else 0.0
		var left := 0.0
		var right := 0.0
		var front := 99.0
		for k in mini(lid.size(), ang.size()):
			if ang[k] > 0.05:
				left += lid[k]
			elif ang[k] < -0.05:
				right += lid[k]
			if absf(ang[k]) < 0.3:
				front = minf(front, lid[k])
		var steer := clampf((left - right) / 12.0, -1.0, 1.0)
		key(KEY_LEFT, steer > 0.15)
		key(KEY_RIGHT, steer < -0.15)
		var brake := front < 9.0 or v > 13.0
		key(KEY_DOWN, brake and v > 1.0)
		key(KEY_UP, not brake and v < 11.0)
		if not shot_mid and t > 6.0:
			shot_mid = true
			await shot(tag + "ajan_surus")
		await wait(0.05)
		t += 0.05
	release_keys()
	await wait(0.5)
	await shot(tag + "ajan_son")
	var st = JSON.parse_string(app.acad.solo_state_json())
	var result := "?"
	if st is Dictionary:
		if String(st.get("end", "")) == "lap":
			result = "tur tamam, %.1f sn" % float(st.get("lap_time", 0.0))
		elif bool(screen().get("finished")):
			result = "%s, pistin %%%d'i" % [String(st.get("end_label", st.get("end", "?"))), int(float(st.get("progress", 0.0)) * 100)]
		else:
			result = "45 sn sürdü, pistin %%%d'i" % int(float(st.get("progress", 0.0)) * 100)
	say("%s Ajan ol: %s" % [id, result])
	await click("←")
	await wait(1.0)
	return result


## Haritada seviyeyi seç (yol üstündeki düğüme tıkla)
func _select_on_map(id: String) -> bool:
	var road = null
	for n in nodes():
		if n.has_signal("picked") and n.has_method("_node_pos"):
			road = n
	var idx: int = app.level_index(id)
	if road == null or idx < 0:
		say("HARİTA YA DA SEVİYE YOK: " + id)
		return false
	await click_at(road.get_global_transform() * road._node_pos(idx))
	await wait(0.6)
	return true


## Haritada seviyeyi seç (yol üstündeki düğüme tıkla), brifinge geç, tahmini yanıtla, garaja git
func _open_level(id: String, tag: String) -> bool:
	var road = null
	for n in nodes():
		if n.has_signal("picked") and n.has_method("_node_pos"):
			road = n
	var idx: int = app.level_index(id)
	if road == null or idx < 0:
		say("HARİTA YA DA SEVİYE YOK: " + id)
		return false
	await click_at(road.get_global_transform() * road._node_pos(idx))
	await wait(0.6)
	await shot(tag + "harita_secili")
	await click("Brifinge geç")
	await wait(1.0)
	await shot(tag + "brifing")
	var d: Dictionary = app.level_def(id)
	var pred = d.get("prediction", null)
	if pred is Dictionary:
		var answer: String = pred["options"][int(pred["answer"])]
		await click(answer.substr(0, 20))
		await wait(0.6)
		await shot(tag + "brifing_tahmin")
	await click("Garaja git")
	await wait(1.0)
	await shot(tag + "garaj")
	return true


## Her seviyenin yalnızca hazır kurulumu: eğit, sına, sonucu ve ipucunu yaz; haritaya dön
func _all_starters() -> void:
	var summary := []
	for l in app.levels:
		var id: String = l["def"]["id"]
		var n := int(l["def"]["number"])
		if not await _open_level(id, "s%d_" % n):
			continue
		await attempt("s%d_hazir" % n)
		await reveal_hint()
		summary.append("%d · %s: %s │ %s" % [n, l["def"]["title"], _result_text(), current_hint()])
		await click("Akademiye dön")
		await wait(1.0)
	say("ÖZET:\n      " + "\n      ".join(summary))


## Seviyeyi ipuçlarına uyarak oyna. Dönüş: özet satırı
func _play_level(id: String, tag: String) -> String:
	if not await _open_level(id, tag):
		return "%s: açılamadı" % id
	var d: Dictionary = app.level_def(id)
	var steps := []
	var first: int = await attempt(tag + "1_hazir")
	var best: int = maxi(first, 0)
	var stars_list: Array = [first]
	steps.append("hazır kurulum: " + _result_text())
	var tries := 1
	while best < 3 and tries < 4:
		await reveal_hint("%s%d" % [tag, tries])
		var hint := current_hint()
		say("ipucu: " + hint)
		_changes = []
		if not await follow_hint(hint, d):
			steps.append("ipucundan yapılacak bir şey çıkmadı („%s”)" % hint)
			break
		tries += 1
		var s: int = await attempt("%s%d_ipucu" % [tag, tries])
		best = maxi(best, s)
		stars_list.append(s)
		steps.append("„%s” → %s → %s" % [hint, ", ".join(_changes) if _changes.size() > 0 else "değişiklik yok, yeniden eğit", _result_text()])
	var line := "%d · %s: en iyi %d ★, %d sınav (%s)\n        %s" % [int(d["number"]), d["title"], best, tries, _stars_text(stars_list), "\n        ".join(steps)]
	say("BİTTİ: " + line)
	return line


## Sonuç ekranında ipucunun bütün kademelerini açar: "İpucunun devamını göster"e çözüm kademesi
## görünene dek basar (gözlem → soru → çözüm)
func reveal_hint(tag: String = "") -> void:
	var pressed := 0
	while pressed < 3:
		var b := find_button("İpucunun devamını göster")
		if b == null or b.disabled:
			break
		if not await click_button(b):
			break
		pressed += 1
		await wait(0.3)
	if pressed > 0:
		say("ipucunun %d kademesi açıldı" % pressed)
		if tag != "":
			await shot(tag + "_ipucu_tam")


## Sonuç ekranındaki ilk çözüm satırı ("→" ile başlar; çözüm kademesi açık olmalı)
func current_hint() -> String:
	for x in nodes():
		if x is Label and x.is_visible_in_tree() and String(x.text).begins_with("→"):
			return String(x.text).substr(1).strip_edges()
	return ""


## Garajdaki kurulumun sensör puanı (çekirdekteki Setup::sensor_points ile aynı)
func _sensor_points(su: Dictionary) -> float:
	return 0.5 * int(su["lidar"]["rays"]) + _camera_points(su)


func _camera_points(su: Dictionary) -> float:
	var cam = su.get("camera", null)
	if cam == null:
		return 0.0
	var c := int(cam)
	return 3.0 if c <= 16 else (4.0 if c <= 24 else 5.0)


func _param_value(title: String, fallback: float) -> float:
	var s := slider(title)
	return s.value if s != null else fallback


## İpucunun söylediğini garajda yapar (bir oyuncunun yapacağı gibi). Dönüş: bir şey yapıldı mı?
func follow_hint(hint: String, d: Dictionary) -> bool:
	var h := hint.to_lower()
	if h == "":
		return false
	if not await click("Garaja dön ve dene"):
		return false
	await wait(1.0)
	var lim: Dictionary = d["limits"]
	var third: Dictionary = d["goals"]["third"]
	var g = screen()
	var su: Dictionary = g.get("setup")
	var did := false
	# Ödül kartı: ilerlemeyi ödüllendiren program
	if ("ilerle" in h or "ödül kart" in h or "ödül tam olarak" in h) and String(su["reward"]) != "akademi_ilerleme.py":
		for pair in g.get("reward_cards"):
			if String(pair[0]) == "akademi_ilerleme.py":
				var okr: bool = await click_button(pair[1])
				if okr:
					_changes.append("ödül: ilerleme")
					did = true
	if "kamera" in h and su.get("camera", null) == null and bool(lim.get("camera", false)):
		var okc: bool = await click("24 × 8")
		if okc:
			_changes.append("kamera 24 × 8")
			did = true
	if "popülasyon" in h:
		var okp: bool = await drag_slider("Popülasyon", float(lim.get("max_population", 200)))
		if okp:
			_changes.append("popülasyon %d" % int(lim.get("max_population", 200)))
			did = true
	var limit_now := _param_value("Hız sınırı (m/s)", 30.0)
	if "hız sınırını biraz yükselt" in h:
		var okh: bool = await drag_slider("Hız sınırı (m/s)", limit_now + 2.0)
		if okh:
			_changes.append("hız sınırı %d" % int(limit_now + 2.0))
			did = true
	elif "hız sınırı" in h and limit_now >= 29.5:
		var ok1: bool = await drag_slider("Hız sınırı (m/s)", 9.0)
		var ok2: bool = await drag_slider("Sınırı aşma (her m/s için saniye başına)", 2.0)
		if ok1 or ok2:
			_changes.append("hız sınırı 9, aşma cezası 2")
			did = true
	if "bekleme" in h or "uzun beklemeyi" in h:
		var b := _param_value("8 sn'den uzun bekleme (saniye başına)", 0.0)
		var okb: bool = await drag_slider("8 sn'den uzun bekleme (saniye başına)", maxf(2.0, b + 1.0))
		if okb:
			_changes.append("bekleme cezası %s" % maxf(2.0, b + 1.0))
			did = true
	if "cezayı biraz azalt" in h:
		var y := _param_value("Yayaya çarpma", 200.0)
		var oky: bool = await drag_slider("Yayaya çarpma", y * 0.5)
		if oky:
			_changes.append("yaya cezası %d" % int(y * 0.5))
			did = true
	# Işın: bütçeye ve "en çok N ışın" hedefine sığdığı kadar
	su = g.get("setup")
	var cap := int(lim.get("max_rays", 32))
	if String(third.get("kind", "")) == "max_rays":
		cap = mini(cap, int(third["value"]))
	var fit := mini(cap, int(floor((float(lim["sensor_points"]) - _camera_points(su)) / 0.5)))
	if "ışın" in h and int(su["lidar"]["rays"]) < fit:
		var okr2: bool = await drag_slider("Işın sayısı", float(fit))
		if okr2:
			_changes.append("%d ışın" % fit)
			did = true
	if "menzil" in h:
		var okm: bool = await drag_slider("Menzil", 40.0)
		if okm:
			_changes.append("menzil 40 m")
			did = true
	if "görüş açı" in h or "açıyı" in h:
		var oka: bool = await drag_slider("Görüş açısı", 180.0)
		if oka:
			_changes.append("görüş 180°")
			did = true
	if "nöron" in h or "beyin" in h:
		su = g.get("setup")
		var n := int(su["brain"]["neurons"])
		var top := int(lim["max_neurons"]) / maxi(int(su["brain"]["layers"]), 1)
		var okn := false
		if n < top:
			okn = await drag_slider("Katmandaki nöron", float(mini(top, n + 4)))
		if okn:
			_changes.append("%d nöron" % mini(top, n + 4))
			did = true
	# Bütçeyi aşan kurulumla eğitim başlamaz: ışınları sığacak kadar azalt (oyuncu da öyle yapar)
	su = g.get("setup")
	if _sensor_points(su) > float(lim["sensor_points"]):
		var fit2 := int(floor((float(lim["sensor_points"]) - _camera_points(su)) / 0.5))
		await drag_slider("Işın sayısı", float(fit2))
		_changes.append("bütçe için %d ışın" % fit2)
	if not did and ("yeniden eğit" in h or "nesil daha" in h or "nesil dene" in h or "nesilde bitir" in h or "baştan doğru" in h):
		did = true
	await wait(0.4)
	await shot("garaj_ipucu")
	return did


# ------------------------------------------------------------------ Uçuş Akademisi

## Haritada Uçuş Akademisi'ni aç, seviyeyi seç, brifing ve tahmin, garaja git
func _open_flight(id: String, tag: String) -> bool:
	if String(app.academy) != "ucus":
		await pick_academy("ucus")
		await wait(0.8)
	if not await _select_on_map(id):
		return false
	await shot(tag + "harita_secili")
	await click("Brifinge geç")
	await wait(1.0)
	await shot(tag + "brifing")
	var d: Dictionary = app.level_def(id)
	var pred = d.get("prediction", null)
	if pred is Dictionary:
		var answer: String = pred["options"][int(pred["answer"])]
		await click(answer.substr(0, 20))
		await wait(0.6)
		await shot(tag + "brifing_tahmin")
	await click("Garaja git")
	await wait(1.0)
	await shot(tag + "garaj")
	return true


## Hızlı ileri: tur bütçesi bitene dek
func flight_train() -> void:
	var h = app.hangar
	var guard := 0
	while guard < 80:
		guard += 1
		while h.ff_running() and bool(screen().get("user_ff")):
			await wait(0.2)
		await frames(3)
		if h.generation() >= h.budget():
			break
		if not await click("Hızlı ileri"):
			await wait(0.5)
	say("eğitim bitti: %d / %d tur" % [h.generation(), h.budget()])


## Eğit, sına, sonucu oku. Dönüş: bu sınavın yıldızı (_last'ta ayrıntı)
func flight_attempt(tag: String) -> int:
	_last = {"stars": -1, "end": "başlamadı", "lap": null}
	if not await click("Eğitime başla"):
		dump("garaj")
		return -1
	await wait(4.5)
	await shot(tag + "_egitim_canli")
	await flight_train()
	await wait(2.5)
	await shot(tag + "_egitim_bitti")
	if not await click("Sınava geç"):
		return -1
	await wait(5.0)
	await shot(tag + "_sinav")
	# Sınav uçuşu erken biterse oyun sonuç ekranına kendisi geçer
	if screen().get("res") == null:
		if not await click("Sonucu göster"):
			return -1
		await wait(1.5)
	await shot(tag + "_sonuc")
	dump(tag + " sonuç")
	var res = screen().get("res")
	if res is Dictionary:
		var ev: Dictionary = res.get("eval", {})
		_last = {"stars": int(res.get("stars", 0)), "end": String(ev.get("end", "?")), "lap": ev.get("time_s", null) if String(ev.get("end", "")) == "finished" else null,
			"time": float(ev.get("time_s", 0.0)), "gates": int(ev.get("gates", 0)), "hover": float(ev.get("hover_inside_s", 0.0))}
	say("%s: %d yıldız (%s)" % [tag, int(_last["stars"]), _flight_text()])
	return int(_last["stars"])


func _flight_text() -> String:
	var end := String(_last.get("end", "?"))
	if end == "finished":
		return "%d ★, parkur %.1f sn" % [int(_last.get("stars", 0)), float(_last.get("time", 0.0))]
	if _last.has("hover") and float(_last.get("hover", 0.0)) > 0.0:
		return "%d ★, %s, hedefte %.1f sn" % [int(_last.get("stars", 0)), end, float(_last["hover"])]
	return "%d ★, %s, %d kapı, %.1f sn" % [int(_last.get("stars", 0)), end, int(_last.get("gates", 0)), float(_last.get("time", 0.0))]


## Uçuş seviyesini ipuçlarına uyarak oyna. Dönüş: özet satırı
func _play_flight(id: String, tag: String) -> String:
	if not await _open_flight(id, tag):
		return "%s: açılamadı" % id
	var d: Dictionary = app.level_def(id)
	var steps := []
	var first: int = await flight_attempt(tag + "1_hazir")
	var best: int = maxi(first, 0)
	var stars_list: Array = [first]
	steps.append("hazır kurulum: " + _flight_text())
	var tries := 1
	while best < 3 and tries < 4:
		await reveal_hint("%s%d" % [tag, tries])
		var hint := current_hint()
		say("ipucu: " + hint)
		_changes = []
		if not await follow_flight_hint(hint, d):
			steps.append("ipucundan yapılacak bir şey çıkmadı („%s”)" % hint)
			break
		tries += 1
		var s: int = await flight_attempt("%s%d_ipucu" % [tag, tries])
		best = maxi(best, s)
		stars_list.append(s)
		steps.append("„%s” → %s → %s" % [hint, ", ".join(_changes) if _changes.size() > 0 else "değişiklik yok, yeniden eğit", _flight_text()])
	var line := "%d · %s: en iyi %d ★, %d sınav (%s)\n        %s" % [int(d["number"]), d["title"], best, tries, _stars_text(stars_list), "\n        ".join(steps)]
	say("BİTTİ: " + line)
	return line


## Uçuş garajında ipucunun söylediğini yapar (bir oyuncunun yapacağı gibi). Dönüş: bir şey yapıldı mı?
func follow_flight_hint(hint: String, d: Dictionary) -> bool:
	var h := hint.to_lower()
	if h == "":
		return false
	if not await click("Garaja dön ve dene"):
		return false
	await wait(1.0)
	var lim: Dictionary = d["limits"]
	var g = screen()
	var su: Dictionary = g.get("setup")
	var did := false
	# Ödül kartı: ipucunun seç dediği ödül programı ("Ödülü 'Kapıya yaklaş' yap"). Ödül değiştiyse
	# başka bir şeye dokunmadan yeniden eğitir (oyuncu da önce tek şeyi dener).
	for c in d.get("rewards", []):
		var title := String(c["title"]).to_lower()
		if h.contains("'" + title + "' yap") and String(su["reward"]) != String(c["file"]):
			for pair in g.get("reward_cards"):
				if String(pair[0]) == String(c["file"]):
					if await click_button(pair[1]):
						_changes.append("ödül: " + String(c["title"]))
						did = true
	if did:
		await wait(0.4)
		await shot("garaj_ipucu")
		return true
	# Öğrenme hızı
	su = g.get("setup")
	var lr := String(su.get("learning", "orta"))
	if h.contains("öğrenme hız") or h.contains("hızlı'yı") or h.contains("daha hızlı öğrenme"):
		var want := "hizli" if (h.contains("hızlı") or lr == "orta") else "orta"
		if want != lr:
			if await click("Hızlı" if want == "hizli" else "Orta"):
				_changes.append("öğrenme hızı: " + ("hızlı" if want == "hizli" else "orta"))
				did = true
	# Eğitimde rüzgâr
	if h.contains("eğitimde rüzgâr") and not bool(su.get("wind_training", false)):
		if await click("Eğitimde rüzgâr"):
			_changes.append("eğitimde rüzgâr açık")
			did = true
	# Paralel drone sayısı: ipucunda sayı varsa o, yoksa en çok
	if h.contains("drone sayısı"):
		var want_n := int(lim.get("max_drones", 64))
		var rx := RegEx.new()
		rx.compile("\\((\\d+)\\)")
		var m := rx.search(hint)
		if m != null:
			want_n = int(m.get_string(1))
		if await drag_slider("Paralel drone", float(want_n)):
			_changes.append("%d drone" % want_n)
			did = true
	# Beyin: 2 katman ve bütçenin izin verdiği kadar nöron
	if h.contains("büyük beyin") or h.contains("büyük bir beyin") or h.contains("beyni büyüt"):
		su = g.get("setup")
		var layers := int(su["brain"]["layers"])
		if h.contains("2 katman") or layers < 2:
			if layers < 2 and await drag_slider("Gizli katman", 2.0):
				_changes.append("2 katman")
				did = true
				layers = 2
		var top := int(lim["max_neurons"]) / maxi(layers, 1)
		var n := int(g.get("setup")["brain"]["neurons"])
		if n < top and await drag_slider("Katmandaki nöron", float(top)):
			_changes.append("%d nöron" % top)
			did = true
	# Zaman cezası (ZAMAN): ekle ya da artır; azalt dendiyse ve ödül kartı değişmediyse azalt
	if h.contains("zaman ceza"):
		var z := _param_value("Geçen her saniyenin cezası", 0.0)
		if h.contains("azalt"):
			if not did and z > 0.0 and await drag_slider("Geçen her saniyenin cezası", maxf(0.0, z - 1.0)):
				_changes.append("zaman cezası %s" % (z - 1.0))
				did = true
		elif await drag_slider("Geçen her saniyenin cezası", minf(10.0, z + 1.0)):
			_changes.append("zaman cezası %s" % (z + 1.0))
			did = true
	# Enerji cezası: ipucunda değer varsa ("(0,010)") o, yoksa biraz artır
	if h.contains("enerji ceza"):
		var e := _param_value("Harcanan enerji (J başına)", 0.008)
		var want_e := e * 1.25
		var rxe := RegEx.new()
		rxe.compile("\\((\\d+,\\d+)\\)")
		var me := rxe.search(hint)
		if me != null:
			want_e = float(me.get_string(1).replace(",", "."))
		if await drag_slider("Harcanan enerji (J başına)", want_e):
			_changes.append("enerji cezası %.4f" % want_e)
			did = true
	# Fazla dönme cezası (beyin büyütülemiyorsa)
	if h.contains("dönme ceza") and not did:
		var dn := _param_value("Fazla dönme cezası", 0.02)
		if await drag_slider("Fazla dönme cezası", dn * 2.0):
			_changes.append("dönme cezası x2")
			did = true
	if not did and (h.contains("daha çok tur") or h.contains("tur gerek") or h.contains("tur eğit") or h.contains("daha büyük") or h.contains("yeniden eğit")):
		# Tur bütçesi sabit: yeni tohumla yeniden eğit
		did = true
	await wait(0.4)
	await shot("garaj_ipucu")
	return did


# ------------------------------------------------------------------ Uçak Akademisi

## Haritada Uçak Akademisi'ni aç, seviyeyi seç, brifing ve tahmin, garaja git
func _open_plane(id: String, tag: String) -> bool:
	if String(app.academy) != "ucak":
		await pick_academy("ucak")
		await wait(0.8)
	if not await _select_on_map(id):
		return false
	await shot(tag + "harita_secili")
	if not await click("Brifinge geç"):
		dump("harita")
		return false
	await wait(1.0)
	await shot(tag + "brifing")
	var d: Dictionary = app.level_def(id)
	var pred = d.get("prediction", null)
	if pred is Dictionary:
		var answer: String = pred["options"][int(pred["answer"])]
		await click(answer.substr(0, 20))
		await wait(0.6)
		await shot(tag + "brifing_tahmin")
	await click("Garaja git")
	await wait(1.0)
	await shot(tag + "garaj")
	return true


## Garajda seviyenin çözüm kurulumunu oyuncu gibi kurar: kartlar, düğmeler, kaydırıcılar. Kurulum yine
## de farklı kalırsa (düğme bulunamadıysa) doğrudan yazar ve bunu söyler.
func _set_plane_solution(d: Dictionary) -> void:
	var g = screen()
	var sol: Dictionary = d["solution"]
	var su: Dictionary = g.get("setup")
	if String(su["reward"]) != String(sol["reward"]):
		for pair in g.get("reward_cards"):
			if String(pair[0]) == String(sol["reward"]):
				if await click_button(pair[1]):
					_changes.append("ödül: " + String(sol["reward"]))
	await drag_slider("Gizli katman", float(sol["brain"]["layers"]))
	await drag_slider("Katmandaki nöron", float(sol["brain"]["neurons"]))
	await drag_slider("Paralel uçak", float(sol.get("planes", 64)))
	var names := {"yavas": "Yavaş", "orta": "Orta", "hizli": "Hızlı"}
	su = g.get("setup")
	if String(su.get("learning", "")) != String(sol.get("learning", "orta")):
		if await click(names.get(String(sol.get("learning", "orta")), "Orta")):
			_changes.append("öğrenme hızı " + String(sol.get("learning", "orta")))
	su = g.get("setup")
	if String(su.get("exploration", "orta")) != String(sol.get("exploration", "orta")):
		if await click({"az": "Az", "orta": "Orta", "cok": "Çok"}.get(String(sol.get("exploration", "orta")), "Orta")):
			_changes.append("keşif " + String(sol.get("exploration", "orta")))
	if slider("Müfredat") != null:
		if await drag_slider("Müfredat", roundf(float(sol.get("curriculum", 0.0)) * 100.0)):
			_changes.append("müfredat %%%d" % int(roundf(float(sol.get("curriculum", 0.0)) * 100.0)))
	su = g.get("setup")
	if bool(su.get("variety", true)) != bool(sol.get("variety", true)) and find_button("Çeşitli yaklaşmalar") != null:
		if await click("Çeşitli yaklaşmalar"):
			_changes.append("çeşitli yaklaşmalar " + ("açık" if bool(sol.get("variety", true)) else "kapalı"))
	su = g.get("setup")
	if bool(su.get("wind_training", false)) != bool(sol.get("wind_training", false)) and find_button("Eğitimde rüzgâr") != null:
		if await click("Eğitimde rüzgâr"):
			_changes.append("eğitimde rüzgâr")
	# Ödülün kaydırıcıları: başlıkları ödül dosyasının param etiketleri
	var params = JSON.parse_string(app.airfield.reward_params_json(String(sol["reward"])))
	var want: Dictionary = sol.get("params", {}) if sol.get("params", {}) is Dictionary else {}
	if params is Array:
		for p in params:
			var name := String(p["name"])
			var title := String(p["label"]) if String(p["label"]) != "" else name
			var val := float(want.get(name, p["default"]))
			if await drag_slider(title, val):
				_changes.append("%s %s" % [name, val])
	await wait(0.4)
	var now: Dictionary = JSON.parse_string(app.plane_setup_json(g.get("setup")))
	var goal: Dictionary = JSON.parse_string(app.plane_setup_json(sol))
	if not _same_setup(now, goal):
		say("UYARI: garajdaki kurulum çözümle aynı değil, doğrudan yazılıyor:\n      şimdi %s\n      çözüm %s" % [JSON.stringify(now), JSON.stringify(goal)])
		g.set("setup", sol.duplicate(true))
		g.call("_changed")


func _same_setup(a: Dictionary, b: Dictionary) -> bool:
	for k in ["reward", "learning", "exploration", "planes", "wind_training", "variety"]:
		if str(a.get(k)) != str(b.get(k)):
			return false
	if absf(float(a.get("curriculum", 0.0)) - float(b.get("curriculum", 0.0))) > 0.011:
		return false
	if int(a["brain"]["layers"]) != int(b["brain"]["layers"]) or int(a["brain"]["neurons"]) != int(b["brain"]["neurons"]):
		return false
	var pa: Dictionary = a.get("params", {})
	var pb: Dictionary = b.get("params", {})
	for k in pb:
		if absf(float(pa.get(k, -1e9)) - float(pb[k])) > 1e-3:
			return false
	return true


## Hızlı ileri: tur bütçesi bitene dek
func plane_train() -> void:
	var h = app.airfield
	var guard := 0
	while guard < 120:
		guard += 1
		while h.ff_running() and bool(screen().get("user_ff")):
			await wait(0.2)
		await frames(3)
		if h.generation() >= h.budget():
			break
		if not await click("Hızlı ileri"):
			await wait(0.5)
	say("eğitim bitti: %d / %d tur" % [h.generation(), h.budget()])


## Eğit, sına, sonucu oku. Dönüş: bu sınavın yıldızı (_last'ta ayrıntı)
func plane_attempt(tag: String) -> int:
	_last = {"stars": -1, "end": "başlamadı"}
	var t0 := Time.get_ticks_msec()
	if not await click("Eğitime başla"):
		dump("garaj")
		return -1
	await wait(4.5)
	await shot(tag + "_egitim_canli")
	await plane_train()
	var train_s := (Time.get_ticks_msec() - t0) / 1000.0
	await wait(2.5)
	await shot(tag + "_egitim_bitti")
	if not await click("Sınava geç"):
		return -1
	await wait(5.0)
	await shot(tag + "_sinav")
	if screen().get("res") == null:
		if not await click("Sonucu göster"):
			return -1
		await wait(1.5)
	await shot(tag + "_sonuc")
	dump(tag + " sonuç")
	var res = screen().get("res")
	if res is Dictionary:
		var ev: Dictionary = res.get("eval", {})
		_last = {"stars": int(res.get("stars", 0)), "end": String(ev.get("end", "?")), "eval": ev,
			"hint": res.get("hint", null), "best": int(res.get("best_round", 0)), "train_s": train_s}
	say("%s: %d yıldız (%s)" % [tag, int(_last["stars"]), _plane_text()])
	return int(_last["stars"])


## Sınavın görevine göre ölçüleri
func _plane_text() -> String:
	var ev: Dictionary = _last.get("eval", {})
	var end := String(_last.get("end", "?"))
	var out := "%d ★, %s, %.1f sn" % [int(_last.get("stars", 0)), end, float(ev.get("time_s", 0.0))]
	if ev.get("aim_m", null) != null:
		var ta = ev.get("touchdown_along", null)
		out += ", teker koyma %s m/s, nişana göre %s m, eksenden %s m, durduğu yer %s m" % [
			_fmt(ev.get("touchdown_sink", null), "%.2f"),
			"%+.0f" % (float(ta) - float(ev["aim_m"])) if ta != null else "-",
			_fmt(ev.get("touchdown_offset", null), "%.1f"), _fmt(ev.get("stop_along", null), "%.0f")]
	else:
		out += ", kalkış %s sn / pistin %s. m'si, %d nokta, en yüksek %s m" % [_fmt(ev.get("liftoff_s", null), "%.1f"),
			_fmt(ev.get("liftoff_along", null), "%.0f"), int(ev.get("waypoints", 0)), _fmt(ev.get("max_alt", null), "%.0f")]
	out += ", en iyi deneme %d. tur, eğitim %.0f sn" % [int(_last.get("best", 0)), float(_last.get("train_s", 0.0))]
	if _last.get("hint", null) != null:
		out += " │ ipucu: " + String(_last["hint"])
	return out


func _fmt(x, f: String) -> String:
	return f % float(x) if x != null else "-"


## Uçak seviyesini oyna: önce hazır kurulumla eğitim ve sınav (ilk eğitimde garaj kilitli). `use_solution`
## doğruysa ve üç yıldız yoksa ipucunun çözüm kademesini açar, garajda seviyenin çözüm kurulumunu kurar
## ve yeniden eğitir (en çok iki kez). Dönüş: özet satırı
func _play_plane(id: String, tag: String, use_solution: bool) -> String:
	if not await _open_plane(id, tag):
		return "%s: açılamadı" % id
	var d: Dictionary = app.level_def(id)
	_changes = []
	var stars_list: Array = [await plane_attempt(tag + "hazir")]
	var texts: Array = ["hazır kurulum: " + _plane_text()]
	while use_solution and int(stars_list.max()) < 3 and stars_list.size() < 3 and int(stars_list[-1]) >= 0:
		await reveal_hint(tag + "%d" % stars_list.size())
		var hint := current_hint()
		say("ipucu: " + hint)
		if not await click("Garaja dön ve dene"):
			break
		await wait(1.0)
		var first_fix := stars_list.size() == 1
		if first_fix:
			await _set_plane_solution(d)
			await shot(tag + "garaj_cozum")
		stars_list.append(await plane_attempt(tag + "cozum%d" % stars_list.size()))
		texts.append(("„%s” → çözüm kurulumu: " % hint if first_fix else "aynı kurulumla yeniden eğit: ") + _plane_text())
	var line := "%d · %s (%s): %d sınav (%s)\n        %s%s" % [int(d["number"]), d["title"], "çözüm" if use_solution else "başlangıç kurulumu",
		stars_list.size(), _stars_text(stars_list), "\n        ".join(texts), ("\n        garajda: " + ", ".join(_changes)) if _changes.size() > 0 else ""]
	say("BİTTİ: " + line)
	return line


# ------------------------------------------------------------------ Robot Laboratuvarı

## Haritada Robot Laboratuvarı'nı aç, seviyeyi seç, brifing ve tahmin, garaja git
func _open_robot(id: String, tag: String) -> bool:
	if String(app.academy) != "robot":
		await pick_academy("robot")
		await wait(0.8)
	if not await _select_on_map(id):
		return false
	await shot(tag + "harita_secili")
	if not await click("Brifinge geç"):
		dump("harita")
		return false
	await wait(1.0)
	await shot(tag + "brifing")
	var d: Dictionary = app.level_def(id)
	var pred = d.get("prediction", null)
	if pred is Dictionary:
		var answer: String = pred["options"][int(pred["answer"])]
		await click(answer.substr(0, 20))
		await wait(0.6)
		await shot(tag + "brifing_tahmin")
	await click("Garaja git")
	await wait(1.0)
	await shot(tag + "garaj")
	return true


## Garajın kendi seçenek düğmelerinden (ör. öğrenme hızı, motorlar) istenen değerinkine basar
func _press_choice(g, field: String, key: String, value: String) -> void:
	var su: Dictionary = g.get("setup")
	if String(su.get(key, "")) == value:
		return
	for pair in g.get(field):
		if String(pair[0]) == value:
			if await click_button(pair[1]):
				_changes.append("%s: %s" % [key, value])


## Garajın açılıp kapanan bir seçeneğini istenen duruma getirir
func _press_toggle(g, field: String, key: String, want: bool, default_on: bool) -> void:
	var b = g.get(field)
	if b == null:
		return
	var su: Dictionary = g.get("setup")
	if bool(su.get(key, default_on)) != want:
		if await click_button(b):
			_changes.append("%s %s" % [key, "açık" if want else "kapalı"])


## Garajda seviyenin çözüm kurulumunu oyuncu gibi kurar: kartlar, düğmeler, kaydırıcılar. Kurulum yine
## de farklı kalırsa (düğme bulunamadıysa) doğrudan yazar ve bunu söyler.
func _set_robot_solution(d: Dictionary) -> void:
	var g = screen()
	var sol: Dictionary = d["solution"]
	var su: Dictionary = g.get("setup")
	if String(su["reward"]) != String(sol["reward"]):
		for pair in g.get("reward_cards"):
			if String(pair[0]) == String(sol["reward"]):
				if await click_button(pair[1]):
					_changes.append("ödül: " + String(sol["reward"]))
	if await drag_slider("Gizli katman", float(sol["brain"]["layers"])):
		_changes.append("%d katman" % int(sol["brain"]["layers"]))
	if await drag_slider("Katmandaki nöron", float(sol["brain"]["neurons"])):
		_changes.append("%d nöron" % int(sol["brain"]["neurons"]))
	if await drag_slider("Paralel robot", float(sol.get("robots", 64))):
		_changes.append("%d robot" % int(sol.get("robots", 64)))
	await _press_choice(g, "learn_buttons", "learning", String(sol.get("learning", "orta")))
	await _press_choice(g, "expl_buttons", "exploration", String(sol.get("exploration", "orta")))
	await _press_choice(g, "hor_buttons", "horizon", String(sol.get("horizon", "uzun")))
	await _press_choice(g, "motor_buttons", "motors", String(sol.get("motors", "guclu")))
	await _press_toggle(g, "fall_btn", "end_on_fall", bool(sol.get("end_on_fall", true)), true)
	await _press_toggle(g, "imu_btn", "imu", bool(sol.get("imu", true)), true)
	await _press_toggle(g, "speed_btn", "joint_speed", bool(sol.get("joint_speed", true)), true)
	await _press_toggle(g, "scanner_btn", "scanner", bool(sol.get("scanner", false)), false)
	await _press_toggle(g, "terrain_btn", "terrain_training", bool(sol.get("terrain_training", false)), false)
	await _press_toggle(g, "push_btn", "push_training", bool(sol.get("push_training", false)), false)
	await _press_toggle(g, "payload_btn", "payload_training", bool(sol.get("payload_training", false)), false)
	# Ödülün kaydırıcıları: başlıkları ödül dosyasının param etiketleri
	var params = JSON.parse_string(app.robotlab.reward_params_json(String(sol["reward"])))
	var want: Dictionary = sol.get("params", {}) if sol.get("params", {}) is Dictionary else {}
	if params is Array:
		for p in params:
			var name := String(p["name"])
			var title := String(p["label"]) if String(p["label"]) != "" else name
			var val := float(want.get(name, p["default"]))
			if await drag_slider(title, val):
				_changes.append("%s %s" % [name, val])
	await wait(0.4)
	var now: Dictionary = JSON.parse_string(app.robot_setup_json(g.get("setup")))
	var goal: Dictionary = JSON.parse_string(app.robot_setup_json(sol))
	if not _same_robot_setup(now, goal):
		say("UYARI: garajdaki kurulum çözümle aynı değil, doğrudan yazılıyor:\n      şimdi %s\n      çözüm %s" % [JSON.stringify(now), JSON.stringify(goal)])
		g.set("setup", sol.duplicate(true))
		g.call("_changed")


func _same_robot_setup(a: Dictionary, b: Dictionary) -> bool:
	for k in ["reward", "learning", "exploration", "horizon", "motors", "robots", "end_on_fall", "imu", "joint_speed",
			"scanner", "terrain_training", "push_training", "payload_training"]:
		if str(a.get(k)) != str(b.get(k)):
			return false
	if int(a["brain"]["layers"]) != int(b["brain"]["layers"]) or int(a["brain"]["neurons"]) != int(b["brain"]["neurons"]):
		return false
	var pa: Dictionary = a.get("params", {})
	var pb: Dictionary = b.get("params", {})
	for k in pb:
		if absf(float(pa.get(k, -1e9)) - float(pb[k])) > 1e-3:
			return false
	return true


## Hızlı ileri: tur bütçesi bitene dek
func robot_train() -> void:
	var h = app.robotlab
	var guard := 0
	while guard < 120:
		guard += 1
		while h.ff_running() and bool(screen().get("user_ff")):
			await wait(0.2)
		await frames(3)
		if h.generation() >= h.budget():
			break
		if not await click("Hızlı ileri"):
			await wait(0.5)
	say("eğitim bitti: %d / %d tur" % [h.generation(), h.budget()])


## Eğit, sına, sonucu oku. Dönüş: bu sınavın yıldızı (_last'ta ayrıntı)
func robot_attempt(tag: String) -> int:
	_last = {"stars": -1, "end": "başlamadı"}
	var t0 := Time.get_ticks_msec()
	if not await click("Eğitime başla"):
		dump("garaj")
		return -1
	await wait(4.5)
	await shot(tag + "_egitim_canli")
	await robot_train()
	var train_s := (Time.get_ticks_msec() - t0) / 1000.0
	await wait(2.5)
	await shot(tag + "_egitim_bitti")
	if not await click("Sınava geç"):
		return -1
	await wait(5.0)
	await shot(tag + "_sinav")
	if screen().get("res") == null:
		if not await click("Sonucu göster"):
			return -1
		await wait(1.5)
	await shot(tag + "_sonuc")
	dump(tag + " sonuç")
	var res = screen().get("res")
	if res is Dictionary:
		var ev: Dictionary = res.get("eval", {})
		_last = {"stars": int(res.get("stars", 0)), "end": String(ev.get("end", "?")), "eval": ev,
			"hint": res.get("hint", null), "best": int(res.get("best_round", 0)), "train_s": train_s}
	say("%s: %d yıldız (%s)" % [tag, int(_last["stars"]), _robot_text()])
	return int(_last["stars"])


## Sınav ölçüleri
func _robot_text() -> String:
	var ev: Dictionary = _last.get("eval", {})
	var dist := float(ev.get("distance", 0.0))
	var out := "%d ★, %s, %.1f sn, yol %.2f m, hız %.2f m/s, gövde ort. %.2f m (en düşük %.2f), enerji %s J/m, yana %.2f m, düşüş %d" % [
		int(_last.get("stars", 0)), String(_last.get("end", "?")), float(ev.get("time_s", 0.0)), dist,
		float(ev.get("speed", 0.0)), float(ev.get("mean_height", 0.0)), float(ev.get("min_height", 0.0)),
		("%.0f" % float(ev.get("energy_per_m", 0.0))) if dist > 0.5 else "-", float(ev.get("drift", 0.0)), int(ev.get("falls", 0))]
	out += ", en iyi deneme %d. tur, eğitim %.0f sn" % [int(_last.get("best", 0)), float(_last.get("train_s", 0.0))]
	if _last.get("hint", null) != null:
		out += " │ ipucu: " + String(_last["hint"])
	return out


## Robot seviyesini oyna: önce hazır kurulumla eğitim ve sınav (ilk eğitimde garaj kilitli). `use_solution`
## doğruysa ve üç yıldız yoksa ipucunun çözüm kademesini açar, garajda seviyenin çözüm kurulumunu kurar
## ve yeniden eğitir (en çok iki kez). Dönüş: özet satırı
func _play_robot(id: String, tag: String, use_solution: bool) -> String:
	if not await _open_robot(id, tag):
		return "%s: açılamadı" % id
	var d: Dictionary = app.level_def(id)
	_changes = []
	var stars_list: Array = [await robot_attempt(tag + "hazir")]
	var texts: Array = ["hazır kurulum: " + _robot_text()]
	while use_solution and int(stars_list.max()) < 3 and stars_list.size() < 3 and int(stars_list[-1]) >= 0:
		await reveal_hint(tag + "%d" % stars_list.size())
		var hint := current_hint()
		say("ipucu: " + hint)
		if not await click("Garaja dön ve dene"):
			break
		await wait(1.0)
		var first_fix := stars_list.size() == 1
		if first_fix:
			await _set_robot_solution(d)
			await shot(tag + "garaj_cozum")
		stars_list.append(await robot_attempt(tag + "cozum%d" % stars_list.size()))
		texts.append(("„%s” → çözüm kurulumu: " % hint if first_fix else "aynı kurulumla yeniden eğit: ") + _robot_text())
	var line := "%d · %s (%s): %d sınav (%s)\n        %s%s" % [int(d["number"]), d["title"], "çözüm" if use_solution else "başlangıç kurulumu",
		stars_list.size(), _stars_text(stars_list), "\n        ".join(texts), ("\n        garajda: " + ", ".join(_changes)) if _changes.size() > 0 else ""]
	say("BİTTİ: " + line)
	return line


# ------------------------------------------------------------------ Uzay Üssü

## Haritada Uzay Üssü'nü aç, seviyeyi seç, brifing ve tahmin, garaja git
func _open_space(id: String, tag: String) -> bool:
	if String(app.academy) != "uzay":
		await pick_academy("uzay")
		await wait(0.8)
	if not await _select_on_map(id):
		return false
	await shot(tag + "harita_secili")
	if not await click("Brifinge geç"):
		dump("harita")
		return false
	await wait(1.0)
	await shot(tag + "brifing")
	var d: Dictionary = app.level_def(id)
	var pred = d.get("prediction", null)
	if pred is Dictionary:
		var answer: String = pred["options"][int(pred["answer"])]
		await click(answer.substr(0, 20))
		await wait(0.6)
		await shot(tag + "brifing_tahmin")
	await click("Garaja git")
	await wait(1.0)
	await shot(tag + "garaj")
	return true


## Garajda seviyenin çözüm kurulumunu oyuncu gibi kurar: kartlar, düğmeler, kaydırıcılar. Kurulum yine
## de farklı kalırsa (düğme bulunamadıysa) doğrudan yazar ve bunu söyler.
func _set_space_solution(d: Dictionary) -> void:
	var g = screen()
	var sol: Dictionary = d["solution"]
	var su: Dictionary = g.get("setup")
	if String(su["reward"]) != String(sol["reward"]):
		for pair in g.get("reward_cards"):
			if String(pair[0]) == String(sol["reward"]):
				if await click_button(pair[1]):
					_changes.append("ödül: " + String(sol["reward"]))
	if await drag_slider("Gizli katman", float(sol["brain"]["layers"])):
		_changes.append("%d katman" % int(sol["brain"]["layers"]))
	if await drag_slider("Katmandaki nöron", float(sol["brain"]["neurons"])):
		_changes.append("%d nöron" % int(sol["brain"]["neurons"]))
	if await drag_slider("Paralel roket", float(sol.get("rockets", 32))):
		_changes.append("%d roket" % int(sol.get("rockets", 32)))
	await _press_choice(g, "learn_buttons", "learning", String(sol.get("learning", "orta")))
	await _press_choice(g, "expl_buttons", "exploration", String(sol.get("exploration", "orta")))
	await _press_choice(g, "hor_buttons", "horizon", String(sol.get("horizon", "uzun")))
	await _press_choice(g, "control_buttons", "control", String(sol.get("control", "bilgisayar")))
	if String(sol.get("planets", "")) != "":
		await _press_choice(g, "planet_buttons", "planets", String(sol.get("planets", "")))
	await _press_toggle(g, "vel_btn", "velocity_sensor", bool(sol.get("velocity_sensor", true)), true)
	await _press_toggle(g, "grav_btn", "gravity_sensor", bool(sol.get("gravity_sensor", false)), false)
	# Ödülün kaydırıcıları: başlıkları ödül dosyasının param etiketleri
	var params = JSON.parse_string(app.spaceport.reward_params_json(String(sol["reward"])))
	var want: Dictionary = sol.get("params", {}) if sol.get("params", {}) is Dictionary else {}
	if params is Array:
		for p in params:
			var name := String(p["name"])
			var title := String(p["label"]) if String(p["label"]) != "" else name
			var val := float(want.get(name, p["default"]))
			if await drag_slider(title, val):
				_changes.append("%s %s" % [name, val])
	await wait(0.4)
	var now: Dictionary = JSON.parse_string(app.space_setup_json(g.get("setup")))
	var goal: Dictionary = JSON.parse_string(app.space_setup_json(sol))
	if not _same_space_setup(now, goal, d):
		say("UYARI: garajdaki kurulum çözümle aynı değil, doğrudan yazılıyor:\n      şimdi %s\n      çözüm %s" % [JSON.stringify(now), JSON.stringify(goal)])
		g.set("setup", sol.duplicate(true))
		g.call("_changed")


## Çözümle aynı mı (seviyenin göstermediği seçenekler sayılmaz: çekirdek onları kullanmaz)
func _same_space_setup(a: Dictionary, b: Dictionary, d: Dictionary) -> bool:
	var lim: Dictionary = d.get("limits", {})
	var keys := ["reward", "learning", "rockets"]
	if bool(lim.get("exploration_option", false)):
		keys.append("exploration")
	if bool(lim.get("horizon_option", false)):
		keys.append("horizon")
	if bool(lim.get("control_option", false)):
		keys.append("control")
	if bool(lim.get("sensor_option", false)):
		keys.append("velocity_sensor")
	if bool(lim.get("gravity_option", false)):
		keys.append("gravity_sensor")
	if bool(lim.get("planet_option", false)) and String(b.get("planets", "")) != "":
		keys.append("planets")
	for k in keys:
		if str(a.get(k)) != str(b.get(k)):
			return false
	if int(a["brain"]["layers"]) != int(b["brain"]["layers"]) or int(a["brain"]["neurons"]) != int(b["brain"]["neurons"]):
		return false
	var pa: Dictionary = a.get("params", {})
	var pb: Dictionary = b.get("params", {})
	for k in pb:
		if absf(float(pa.get(k, -1e9)) - float(pb[k])) > 1e-3:
			return false
	return true


## Hızlı ileri: tur bütçesi bitene dek (Hızlı ileri bitince oynatılan iniş de bitene dek bekler). Bir
## yıldız "en çok N turda" ise N'yi aşmadan durur (Hızlı ileri 30 tur eğitir).
func space_train() -> void:
	var h = app.spaceport
	var goal := int(screen().get("_round_goal")) if screen().get("_round_goal") != null else 0
	var guard := 0
	while guard < 200:
		guard += 1
		while bool(screen().get("user_ff")):
			await wait(0.2)
		await frames(3)
		var g: int = h.generation()
		if g >= h.budget() or (goal > 0 and g > 0 and g + 30 > goal):
			break
		if not await click("Hızlı ileri"):
			await wait(0.5)
	say("eğitim bitti: %d / %d tur%s" % [h.generation(), h.budget(), " (hedef en çok %d)" % goal if goal > 0 else ""])


## Eğit, sına, sonucu oku. Dönüş: bu sınavın yıldızı (_last'ta ayrıntı)
func space_attempt(tag: String) -> int:
	_last = {"stars": -1, "end": "başlamadı"}
	var t0 := Time.get_ticks_msec()
	if not await click("Eğitime başla"):
		dump("garaj")
		return -1
	await wait(4.5)
	await shot(tag + "_egitim_canli")
	await space_train()
	var train_s := (Time.get_ticks_msec() - t0) / 1000.0
	await wait(2.5)
	await shot(tag + "_egitim_bitti")
	if not await click("Sınava geç"):
		return -1
	await wait(6.0)
	await shot(tag + "_sinav")
	if screen().get("res") == null:
		if not await click("Sonucu göster"):
			return -1
		await wait(1.5)
	await shot(tag + "_sonuc")
	dump(tag + " sonuç")
	var res = screen().get("res")
	if res is Dictionary:
		var ev: Dictionary = res.get("eval", {})
		_last = {"stars": int(res.get("stars", 0)), "end": String(ev.get("end", "?")), "eval": ev,
			"hint": res.get("hint", null), "best": int(res.get("best_round", 0)), "train_s": train_s}
	say("%s: %d yıldız (%s)" % [tag, int(_last["stars"]), _space_text()])
	return int(_last["stars"])


## Sınav ölçüleri
func _space_text() -> String:
	var ev: Dictionary = _last.get("eval", {})
	var out := "%d ★, %s (%s), %.1f sn, değme %s m/s, alana %.1f m%s, yakıt %%%.0f, yere değiş %d, asılı %.1f sn, en yüksek %.0f m" % [
		int(_last.get("stars", 0)), String(_last.get("end", "?")), String(ev.get("planet", "?")), float(ev.get("time_s", 0.0)),
		_fmt(ev.get("touchdown_speed", null), "%.2f") if float(ev.get("touchdown_speed", -1.0)) >= 0.0 else "-",
		float(ev.get("pad_distance", 0.0)), " (alanda)" if bool(ev.get("on_pad", false)) else "",
		float(ev.get("fuel_left", 0.0)), int(ev.get("touchdowns", 0)), float(ev.get("hover_s", 0.0)), float(ev.get("max_alt", 0.0))]
	if ev.get("also_planet", null) != null:
		out += ", aynı beyin %s: %s" % [String(ev["also_planet"]), String(ev.get("also_end", "?")) if not bool(ev.get("also_landed", false)) else "indi %.2f m/s, alana %.1f m" % [float(ev.get("also_touchdown_speed", 0.0)), float(ev.get("also_pad_distance", 0.0))]]
	if ev.has("rounds_used"):
		out += ", %d tur eğitim" % int(ev["rounds_used"])
	out += ", en iyi deneme %d. tur, eğitim %.0f sn" % [int(_last.get("best", 0)), float(_last.get("train_s", 0.0))]
	if _last.get("hint", null) != null:
		out += " │ ipucu: " + String(_last["hint"])
	return out


## Uzay garajında ipucunun çözüm satırının söylediğini yapar (bir oyuncunun yapacağı gibi): ödül kartı
## ("ödülü 'İn ve dur' yap"), beyin ("tek katman, 32 nöron"), ufuk ve gezegen ("ufku 'Uzun' yap",
## "gezegenini 'İkisi' yap"), sensörler ("yerçekimi sensörünü aç"), ödülün kaydırıcıları ("'Yumuşak değme'
## kaydırıcısını artır (ör. 100)"). "Sınava geç" diyen ipucu için garajda bir şey yapılmaz: bot eğitimde
## yıldızın tur hedefini aşmadan sınava girer. Dönüş: bir şey yapıldı mı?
func follow_space_hint(hint: String, d: Dictionary) -> bool:
	var g = screen()
	var did := false
	for c in d.get("rewards", []):
		if hint.contains("'%s' yap" % String(c["title"])) and String(g.get("setup")["reward"]) != String(c["file"]):
			for pair in g.get("reward_cards"):
				if String(pair[0]) == String(c["file"]) and await click_button(pair[1]):
					_changes.append("ödül: " + String(c["title"]))
					did = true
	var h := hint.to_lower()
	if h.contains("tek katman") and await drag_slider("Gizli katman", 1.0):
		_changes.append("1 katman")
		did = true
	var rx := RegEx.new()
	rx.compile("(\\d+) nöron")
	var m := rx.search(hint)
	if m != null and await drag_slider("Katmandaki nöron", float(m.get_string(1))):
		_changes.append("%s nöron" % m.get_string(1))
		did = true
	for item in [["ufku", "hor_buttons", "horizon", {"Kısa": "kisa", "Orta": "orta", "Uzun": "uzun"}],
			["gezegenini", "planet_buttons", "planets", {"Ay": "ay", "Mars": "mars", "İkisi": "ikisi"}]]:
		var r2 := RegEx.new()
		r2.compile(String(item[0]) + " '([^']+)' yap")
		var m2 := r2.search(hint)
		if m2 != null and (item[3] as Dictionary).has(m2.get_string(1)):
			var before := _changes.size()
			await _press_choice(g, String(item[1]), String(item[2]), String(item[3][m2.get_string(1)]))
			did = did or _changes.size() > before
	if h.contains("yerçekimi sensörünü aç"):
		var before := _changes.size()
		await _press_toggle(g, "grav_btn", "gravity_sensor", true, false)
		did = did or _changes.size() > before
	if h.contains("hız sensörünü aç"):
		var before := _changes.size()
		await _press_toggle(g, "vel_btn", "velocity_sensor", true, true)
		did = did or _changes.size() > before
	# Ödülün kaydırıcıları: "'Yumuşak değme' kaydırıcısını artır (ör. 100)", "'…' cezasını büyüt (ör. 5)"
	var rs := RegEx.new()
	rs.compile("'([^']+)' (?:kaydırıcısını|cezasını) [^(.]*\\(ör\\. ([0-9]+(?:,[0-9]+)?)\\)")
	for ms in rs.search_all(hint):
		var title := ms.get_string(1)
		var val := float(ms.get_string(2).replace(",", "."))
		if await drag_slider(title, val):
			_changes.append("%s %s" % [title, _num_text(val)])
			did = true
	if not did and (h.contains("sınava geç") or h.contains("yeniden eğit") or h.contains("her eğitim farklı")):
		did = true
	await wait(0.4)
	return did


func _num_text(x: float) -> String:
	return ("%.2f" % x).rstrip("0").rstrip(".").replace(".", ",")


## Uzay seviyesini oyna: önce hazır kurulumla eğitim ve sınav (ilk eğitimde garaj kilitli). `use_solution`
## doğruysa: ipucunun çözüm kademesini açar, garajda seviyenin çözüm kurulumunu kurar, yeniden eğitir;
## hâlâ üç yıldız yoksa yeni ipucunun çözüm satırını uygular (ör. "en çok 100 turda" için erken sınav,
## küçük beyin, iki gezegen ve yerçekimi sensörü, ödülün kaydırıcıları) ve bir kez daha dener. Dönüş:
## özet satırı (kaçıncı sınavda kaç yıldız)
func _play_space(id: String, tag: String, use_solution: bool) -> String:
	if not await _open_space(id, tag):
		return "%s: açılamadı" % id
	var d: Dictionary = app.level_def(id)
	_changes = []
	var stars_list: Array = [await space_attempt(tag + "hazir")]
	var texts: Array = ["1. sınav (hazır kurulum): " + _space_text()]
	while use_solution and int(stars_list.max()) < 3 and stars_list.size() < 3 and int(stars_list[-1]) >= 0:
		await reveal_hint(tag + "%d" % stars_list.size())
		var hint := current_hint()
		say("ipucu: " + hint)
		if not await click("Garaja dön ve dene"):
			break
		await wait(1.0)
		var before := _changes.size()
		var what := ""
		if stars_list.size() == 1:
			await _set_space_solution(d)
			what = "çözüm kurulumu"
		else:
			await follow_space_hint(hint, d)
			what = ", ".join(_changes.slice(before)) if _changes.size() > before else "aynı kurulumla yeniden eğit"
		await shot(tag + "garaj_%d" % (stars_list.size() + 1))
		stars_list.append(await space_attempt(tag + "sinav%d" % (stars_list.size() + 1)))
		texts.append("%d. sınav („%s” → %s): %s" % [stars_list.size(), hint, what, _space_text()])
	var line := "%d · %s (%s): %d sınav, en iyi %d ★ (%s)\n        %s%s" % [int(d["number"]), d["title"], "çözüm" if use_solution else "başlangıç kurulumu",
		stars_list.size(), maxi(int(stars_list.max()), 0), _stars_text(stars_list), "\n        ".join(texts), ("\n        garajda: " + ", ".join(_changes)) if _changes.size() > 0 else ""]
	say("BİTTİ: " + line)
	return line
