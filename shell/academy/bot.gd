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
##   --bot=ucus_03       Uçuş Akademisi'nin o seviyesini seviyenin çözüm kurulumuyla ve ipucuyla oynar
##   --bot=ucus-hepsi    Uçuş Akademisi'nin bütün seviyelerini sırayla oynar ve özet yazar
##   --bot=ucus-hepsi-hazir  aynısı, seviyenin başlangıç (garaj) kurulumuyla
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
## Uçuş Akademisi, Uçak Akademisi ve Robot Laboratuvarı Uzay Üssü gibi oynanır: haritada akademiyi
## seç, seviye, brifing ve tahmin, hazır kurulumla ilk eğitim ve sınav (garaj kilitli); üç yıldız yoksa
## ipucunun çözüm kademesini aç, garajda seviyenin çözüm kurulumunu bir oyuncu gibi kur (Uçuş: ödül
## kartı, beyin, paralel drone, öğrenme hızı, "Eğitimde rüzgâr", ödülün kaydırıcıları; Uçak: ödül kartı,
## beyin, paralel uçak, öğrenme hızı, keşif, müfredat, "Çeşitli yaklaşmalar", ödülün kaydırıcıları;
## Robot: ödül kartı, beyin, paralel robot, öğrenme hızı, seviye izin veriyorsa "Düşünce denemeyi
## bitir", denge sensörü ve eklem hızı sensörleri, motorlar, ödülün kaydırıcıları) ve yeniden eğit;
## hâlâ üç yıldız yoksa yeni ipucunun çözüm satırına uy (ustalık ipuçlarının kalıpları: ödülün
## kaydırıcıları, beyin, seçenek düğmeleri, aç/kapat, paralel sayı, müfredat; "Sınava geç" diyen
## ipucunda garaj değişmez; follow_mastery_hint; Uçuş'ta kalıp yoksa eski ipucu dili) ve bir kez daha
## dene. Eğitim: önce birkaç saniye gerçek zamanlı, sonra bütçe bitene dek Hızlı ileri; hazır kurulum
## ve çözüm bütün bütçeyle eğitilir, bir yıldızın "en çok N tur" hedefi yalnızca ipucu "Sınava geç"
## diyorsa ya da ★★'dan sonraki ustalık ipucunda gözetilir: Hızlı ileri N'yi aşacaksa kalan turlar canlı
## ve en hızlı hızda eğitilir, N. turda eğitim duraklatılır ve sınava geçilir. ★★ sınavında ustalık
## ipucu yerine başka bir ipucu gelirse yazar. Sınav (birkaç saniye izler, sonra "Sonucu göster"),
## sonuç; her sınavın yıldızını ve ölçülerini (Uçuş: parkur ya da
## hedefte geçen süre, kapı, pil; Uçak: kalkış, nokta, teker koyma; Robot: yol, hız, gövde yüksekliği,
## enerji, yana kayma, düşüş; hepsinde eğitilen tur) yaz.
##
## Uzay Üssü'nde: haritada "Uzay Üssü"nü seç, seviye, brifing ve tahmin, hazır kurulumla ilk eğitim ve
## sınav (garaj kilitli), ipucunun çözüm kademesini aç; sonra garajda seviyenin çözüm kurulumunu bir
## oyuncu gibi kur (ödül kartı, beyin, paralel roket, öğrenme hızı; seviye izin
## veriyorsa keşif, ufuk, denetim kipi, hız ve yerçekimi sensörleri, eğitimin gezegeni; ödülün
## kaydırıcıları), eğit (önce birkaç saniye gerçek zamanlı, sonra bütçe bitene dek Hızlı ileri),
## sınav (birkaç saniye izler, sonra "Sonucu göster"), sonucu ve sınav ölçülerini (bitiş, değme hızı,
## iniş alanına uzaklık, kalan yakıt, yere değiş, havada asılı süre) yaz.

const Kesif := preload("res://academy/kesif.gd")
const OdulEditoru := preload("res://academy/odul_editoru.gd")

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
				await click("←  Akademi")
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
				await click("←  Akademi")
				await wait(1.0)
			say("ÖZET:\n      " + "\n      ".join(summary))
		"robot-hepsi", "robot-hepsi-hazir":
			var summary := []
			for l in app.robot_levels:
				if int(l["def"]["number"]) < from_level:
					continue
				var line: String = await _play_air("robot", String(l["def"]["id"]), "r%d_" % int(l["def"]["number"]), level_id == "robot-hepsi")
				summary.append(line)
				await click("←  Akademi")
				await wait(1.0)
			say("ÖZET:\n      " + "\n      ".join(summary))
		"ucak-hepsi", "ucak-hepsi-hazir":
			var summary := []
			for l in app.plane_levels:
				if int(l["def"]["number"]) < from_level:
					continue
				var line: String = await _play_air("ucak", String(l["def"]["id"]), "k%d_" % int(l["def"]["number"]), level_id == "ucak-hepsi")
				summary.append(line)
				await click("←  Akademi")
				await wait(1.0)
			say("ÖZET:\n      " + "\n      ".join(summary))
		"ucus-hepsi", "ucus-hepsi-hazir":
			var summary := []
			for l in app.flight_levels:
				if int(l["def"]["number"]) < from_level:
					continue
				var line: String = await _play_air("ucus", String(l["def"]["id"]), "u%d_" % int(l["def"]["number"]), level_id == "ucus-hepsi")
				summary.append(line)
				await click("←  Akademi")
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
				await click("←  Akademi")
				await wait(1.0)
			say("ÖZET:\n      " + "\n      ".join(summary))
		_:
			var one: String
			if level_id.begins_with("uzay_"):
				one = await _play_space(level_id, "", true)
			elif level_id.begins_with("robot_"):
				one = await _play_air("robot", level_id, "", true)
			elif level_id.begins_with("ucak_"):
				one = await _play_air("ucak", level_id, "", true)
			elif level_id.begins_with("ucus_"):
				one = await _play_air("ucus", level_id, "", true)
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
		await click("←  Akademi")
		await wait(1.0)
	say("ÖZET:\n      " + "\n      ".join(summary))


## Seviyeyi ipuçlarına uyarak oyna. Dönüş: özet satırı
func _play_level(id: String, tag: String) -> String:
	if not await _open_level(id, tag):
		return "%s: açılamadı" % id
	var d: Dictionary = app.level_def(id)
	# "Ödülü Sen Yaz" (free_garage): kart boş bir şablon; oyuncu gibi önce kodu yazar (çözümün kodu)
	var free := bool(d.get("free_garage", false)) and OdulEditoru.edited(d.get("solution", {}))
	if free:
		await _put_reward_code(String(d["solution"]["reward_code"]))
	var steps := []
	var first: int = await attempt(tag + "1_hazir")
	var best: int = maxi(first, 0)
	var stars_list: Array = [first]
	steps.append(("çözümün kodu: " if free else "hazır kurulum: ") + _result_text())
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


## Sonuç ekranındaki ilk çözüm satırı ("→" ile başlar; çözüm kademesi açık olmalı). Kodlu ipucu
## RichTextLabel'dır (kesif.gd, code_para): metni biçimsiz okunur, ters tırnaklar kalır.
func current_hint() -> String:
	for x in nodes():
		if not (x is Label or x is RichTextLabel) or not x.is_visible_in_tree():
			continue
		var t := String((x as RichTextLabel).get_parsed_text()) if x is RichTextLabel else String(x.text)
		if t.begins_with("→"):
			return t.substr(1).strip_edges()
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
	# Kod düzeltme: "Koddaki `A` satırını `B` yap" (ödül editörü); koddaki metin öteki kalıplara karışmasın
	if await _apply_code_edit(hint):
		did = true
	h = _strip_code(hint).to_lower()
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


# ------------------------------------------------------------------ Uçuş, Uçak, Robot: ortak akış

## Uçuş Akademisi ("ucus"), Uçak Akademisi ("ucak") ve Robot Laboratuvarı ("robot") Uzay Üssü gibi
## oynanır: hazır kurulumla ilk eğitim ve sınav (garaj kilitli); üç yıldız yoksa ipucunun çözüm
## kademesini aç, garajda seviyenin çözüm kurulumunu kur ve yeniden eğit; hâlâ üç yıldız yoksa yeni
## ipucunun çözüm satırını uygula (follow_mastery_hint) ve bir kez daha dene. Hazır kurulum ve çözüm
## bütün bütçeyle eğitilir; bir yıldız "en çok N turda" ise N yalnızca ustalık denemesinde gözetilir
## (rounds_train).

## Ustalık ipuçlarındaki seçenek düğmeleri: ipucundaki söz, garajın düğme listesi ([değer, düğme]),
## kurulumdaki ad
const HINT_CHOICES := [
	["öğrenme hızını", "learn_buttons", "learning"],
	["keşfi", "expl_buttons", "exploration"],
	["motorları", "motor_buttons", "motors"],
	["ufku", "hor_buttons", "horizon"],
]
## Tırnaksız anılan açılıp kapanan seçenekler: ipucundaki söz, düğmenin yazısının başı
const HINT_TOGGLES := [
	["denge sensörünü", "Denge sensörü"],
	["eklem hızı sensörlerini", "Eklem hızı sensörleri"],
	["yükseklik tarayıcısını", "Yükseklik tarayıcısı"],
	["pusulayı", "Pusula"],
]
## "paralel … sayısını N yap": ipucundaki ad → kaydırıcının başlığı
const HINT_COUNTS := {"drone": "Paralel drone", "uçak": "Paralel uçak", "robot": "Paralel robot"}
const HINT_LAYERS := {"tek": 1, "bir": 1, "iki": 2, "üç": 3, "1": 1, "2": 2, "3": 3}


## Akademinin çekirdeği
func _air_core(kind: String):
	match kind:
		"ucus":
			return app.hangar
		"ucak":
			return app.airfield
		"robot":
			return app.robotlab
	return null


## Haritada akademiyi aç, seviyeyi seç, brifing ve tahmin, garaja git
func _open_air(kind: String, id: String, tag: String) -> bool:
	if String(app.academy) != kind:
		await pick_academy(kind)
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


## Eğitim ekranının Hızlı ileri'sinin kaç tur eğittiği (ekranın `ff_rounds`u, yoksa FF_ROUNDS sabiti)
func _ff_rounds() -> int:
	var sc = screen()
	if sc != null and sc.get("ff_rounds") != null:
		return int(sc.get("ff_rounds"))
	if sc != null and sc.get_script() != null:
		var consts: Dictionary = sc.get_script().get_script_constant_map()
		if consts.has("FF_ROUNDS"):
			return int(consts["FF_ROUNDS"])
	return 5


## Hızlı ileri: tur bütçesi bitene dek. `use_goal` doğruysa ve bir yıldız "en çok N turda" ise (eğitim
## ekranının `_round_goal`ı) Hızlı ileri N'yi aşacaksa kalan turları canlı ve en hızlı hızda eğitir, N'ye
## varınca duraklatır: sınava tam N turla girer (oyuncunun N. turda "Sınava geç"e basması gibi). Oyuncu
## gibi: önce bütün bütçeyle ★★, tur hedefi ancak ustalık denemesinde.
func rounds_train(core, use_goal: bool = true) -> void:
	var shown := int(screen().get("_round_goal")) if screen().get("_round_goal") != null else 0
	var goal := shown if use_goal else 0
	var ff := _ff_rounds()
	var guard := 0
	while guard < 400:
		guard += 1
		while core.ff_running() and bool(screen().get("user_ff")):
			await wait(0.2)
		await frames(3)
		var g: int = core.generation()
		if g >= core.budget() or (goal > 0 and g >= goal):
			break
		if goal > 0 and g + ff > goal:
			await _live_until(core, goal)
			break
		if not await click("Hızlı ileri"):
			await wait(0.5)
	if goal > 0 and core.generation() < core.budget():
		# Sınava geçene dek canlı eğitim tur saymasın
		await click("Duraklat")
	var note := ""
	if goal > 0:
		note = " (hedef en çok %d)" % goal
	elif shown > 0:
		note = " (★★★'ın en çok %d tur hedefi bu eğitimde gözetilmedi: bütün bütçe)" % shown
	say("eğitim bitti: %d / %d tur%s" % [core.generation(), core.budget(), note])


## Canlı eğitimi eğitim ekranının en hızlı hızında sürdürür; tur sayısı `goal`a varınca hemen duraklatır
## (sonraki tur bitmeden)
func _live_until(core, goal: int) -> void:
	var sb = screen().get("speed_buttons")
	if sb is Array and not (sb as Array).is_empty():
		await click_button(sb[-1])
	var t0 := Time.get_ticks_msec()
	while core.generation() < goal and core.generation() < core.budget() and Time.get_ticks_msec() - t0 < 900000:
		await frames(1)
	await click("Duraklat")


## Eğit, sına, sonucu oku. `use_goal`: yıldızın "en çok N tur" hedefi gözetilsin mi (ustalık denemesi).
## Dönüş: bu sınavın yıldızı (_last'ta ayrıntı)
func air_attempt(kind: String, tag: String, use_goal: bool = false) -> int:
	var core = _air_core(kind)
	_last = {"stars": -1, "end": "başlamadı"}
	var t0 := Time.get_ticks_msec()
	if not await click("Eğitime başla"):
		dump("garaj")
		return -1
	await wait(4.5)
	await shot(tag + "_egitim_canli")
	await rounds_train(core, use_goal)
	var train_s := (Time.get_ticks_msec() - t0) / 1000.0
	await wait(2.5)
	await shot(tag + "_egitim_bitti")
	if not await click("Sınava geç"):
		return -1
	await wait(5.0)
	await shot(tag + "_sinav")
	# Sınav erken biterse oyun sonuç ekranına kendisi geçer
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
			"hint": res.get("hint", null), "hint_when": String(res.get("hint_when", "")),
			"best": int(res.get("best_round", 0)), "train_s": train_s}
	say("%s: %d yıldız (%s)" % [tag, int(_last["stars"]), _air_text(kind)])
	# İki yıldızda ustalık ipucu ("third") beklenir; başka bir ipucu gelirse yazılır
	if int(_last["stars"]) == 2 and _last.get("hint", null) != null and String(_last["hint_when"]) != "third":
		say("UYARI: ★★ sınavında ustalık ipucu değil, '%s' ipucu geldi" % String(_last["hint_when"]))
	return int(_last["stars"])


## Sınavın ölçüleri (akademiye göre)
func _air_text(kind: String) -> String:
	match kind:
		"ucus":
			return _flight_text()
		"ucak":
			return _plane_text()
	return _robot_text()


## Ölçülerin sonu: eğitilen tur, en iyi deneme, eğitimin süresi, ipucu
func _air_tail() -> String:
	var ev: Dictionary = _last.get("eval", {})
	var out := ""
	if ev.has("rounds_used"):
		out += ", %d tur eğitim" % int(ev["rounds_used"])
	out += ", en iyi deneme %d. tur, eğitim %.0f sn" % [int(_last.get("best", 0)), float(_last.get("train_s", 0.0))]
	if _last.get("hint", null) != null:
		var when := String(_last.get("hint_when", ""))
		out += " │ ipucu%s: %s" % [" [%s]" % when if when != "" else "", String(_last["hint"])]
	return out


## Garajda seviyenin çözüm kurulumunu kurar (akademiye göre)
func _set_air_solution(kind: String, d: Dictionary) -> void:
	match kind:
		"ucus":
			await _set_flight_solution(d)
		"ucak":
			await _set_plane_solution(d)
		_:
			await _set_robot_solution(d)


## Seviyeyi oyna: önce hazır kurulumla eğitim ve sınav (ilk eğitimde garaj kilitli). `use_solution`
## doğruysa: ipucunun çözüm kademesini açar, garajda seviyenin çözüm kurulumunu kurar, yeniden eğitir;
## hâlâ üç yıldız yoksa yeni ipucunun çözüm satırını uygular (ustalık ipucu: ödülün kaydırıcıları,
## beyin, seçenekler, "en çok N turda" için erken sınav) ve bir kez daha dener. Hazır kurulum ve çözüm
## bütün bütçeyle eğitilir (oyuncu önce ★★'ı alır); yıldızın "en çok N tur" hedefi yalnızca ipucu
## "Sınava geç" diyorsa ya da ★★'dan sonra gelen ustalık ipucunda gözetilir. Dönüş: özet satırı
## (kaçıncı sınavda kaç yıldız)
func _play_air(kind: String, id: String, tag: String, use_solution: bool) -> String:
	if not await _open_air(kind, id, tag):
		return "%s: açılamadı" % id
	var d: Dictionary = app.level_def(id)
	_changes = []
	# "Ödülü Sen Yaz" (free_garage): kart boş bir şablon; oyuncu gibi önce kodu yazar (çözümün kodu)
	var free := use_solution and bool(d.get("free_garage", false))
	if free:
		await _set_air_solution(kind, d)
	var stars_list: Array = [await air_attempt(kind, tag + "hazir", false)]
	var texts: Array = ["1. sınav (%s): " % ("çözümün kodu" if free else "hazır kurulum") + _air_text(kind)]
	while use_solution and int(stars_list.max()) < 3 and stars_list.size() < 3 and int(stars_list[-1]) >= 0:
		await reveal_hint(tag + "%d" % stars_list.size())
		var hint := current_hint()
		say("ipucu: " + hint)
		if not await click("Garaja dön ve dene"):
			break
		await wait(1.0)
		var before := _changes.size()
		var what := ""
		var use_goal := false
		if stars_list.size() == 1 and not free:
			await _set_air_solution(kind, d)
			what = "çözüm kurulumu"
		else:
			var did: bool = await follow_mastery_hint(hint, d)
			if kind == "ucus" and _changes.size() == before:
				# Ustalık kalıbıyla garajda bir şey değişmediyse Uçuş'un eski ipucu dili ("drone sayısını
				# artır (64)" gibi)
				var old: bool = await follow_flight_hint(hint, d)
				did = did or old
			if not did:
				say("UYARI: ipucundan garajda yapılacak bir şey çıkmadı (ayrıştırılamadı ya da kurulum zaten öyle): " + hint)
			# Tur hedefi: ipucu "Sınava geç" diyorsa ya da ★★'dan sonraki ustalık ipucunda
			use_goal = hint.to_lower().contains("sınava geç") or (int(stars_list.max()) >= 2 and String(_last.get("hint_when", "")) == "third")
			var goal := int(Kesif.round_goal(d)[0])
			var parts: Array = _changes.slice(before)
			if use_goal and goal > 0:
				parts.append("en çok %d turla sınava geç" % goal)
				if _changes.size() == before:
					parts.push_front("aynı kurulum")
			what = ", ".join(parts) if not parts.is_empty() else "aynı kurulumla yeniden eğit"
		await shot(tag + "garaj_%d" % (stars_list.size() + 1))
		stars_list.append(await air_attempt(kind, tag + "sinav%d" % (stars_list.size() + 1), use_goal))
		texts.append("%d. sınav („%s” → %s): %s" % [stars_list.size(), hint, what, _air_text(kind)])
	var line := "%d · %s (%s): %d sınav, en iyi %d ★ (%s)\n        %s%s" % [int(d["number"]), d["title"], "çözüm" if use_solution else "başlangıç kurulumu",
		stars_list.size(), maxi(int(stars_list.max()), 0), _stars_text(stars_list), "\n        ".join(texts), ("\n        garajda: " + ", ".join(_changes)) if _changes.size() > 0 else ""]
	say("BİTTİ: " + line)
	return line


## `pattern`i (küçük harfle yazılmış düzenli ifade) ipucunun küçük harfli hâlinde arar; grupları ipucunun
## kendisinden alır (tırnak içindeki etiketler büyük-küçük harfiyle). Dönüş: her eşleşmenin grupları
func _hint_find(hint: String, pattern: String) -> Array:
	var rx := RegEx.new()
	if rx.compile(pattern) != OK:
		say("DÜZENLİ İFADE HATALI: " + pattern)
		return []
	var out: Array = []
	for m in rx.search_all(hint.to_lower()):
		var groups: Array = []
		for i in range(1, m.get_group_count() + 1):
			var st := m.get_start(i)
			groups.append(hint.substr(st, m.get_end(i) - st) if st >= 0 else "")
		out.append(groups)
	return out


## Yazısı `label` ile başlayan açılıp kapanan düğmeyi istenen duruma getirir. Dönüş: basıldı mı
func _set_toggle(label: String, want: bool) -> bool:
	var key := label.strip_edges().to_lower()
	for n in nodes():
		if n is Button and (n as Button).toggle_mode and n.is_visible_in_tree() and String(n.text).strip_edges().to_lower().begins_with(key):
			if (n as Button).button_pressed == want:
				return false
			if await click_button(n):
				_changes.append("%s %s" % [label, "açık" if want else "kapalı"])
				return true
			return false
	say("DÜĞME YOK: " + label)
	return false


## Başlığı verilen kaydırıcı (slider()); yoksa başlığı bununla başlayan ("Yana kayma" → "Yana kayma cezası")
func _slider_like(title: String) -> HSlider:
	var s := slider(title)
	if s != null:
		return s
	var key := title.strip_edges().to_lower()
	for n in nodes():
		if n is Label and n.is_visible_in_tree() and String(n.text).to_lower().begins_with(key):
			for c in n.get_parent().get_parent().get_children():
				if c is HSlider:
					return c
	return null


func _num_short(x: float) -> String:
	return ("%.4f" % x).rstrip("0").rstrip(".").replace(".", ",")


## Uçuş, Uçak ve Robot garajında ipucunun çözüm satırının söylediğini yapar (bir oyuncunun yapacağı
## gibi). Ustalık ipuçlarının kalıpları (etiketler tek tırnakta, garajda göründüğü gibi):
##   ödül kartı: "ödülü '<kart>' yap"
##   kaydırıcı: "'<etiket>' kaydırıcısını artır (ör. N)", "… azalt (ör. N)", "'<etiket>' cezasını büyüt
##     (ör. N)" (N'de ondalık virgül olabilir: "0,02"; sayı yoksa artır/büyüt yarısı kadar artırır,
##     azalt/küçült yarıya indirir)
##   beyin: "beyni tek katman, N nöron yap", "beyni iki katman, N nöron yap"
##   seçenek düğmeleri: "öğrenme hızını 'Hızlı' yap", "keşfi 'Çok' yap", "motorları 'Orta' yap",
##     "ufku 'Uzun' yap"
##   aç/kapat: "'Eğitimde rüzgâr'ı aç", "'Çeşitli yaklaşmalar'ı aç", "'Düşünce denemeyi bitir'i aç",
##     "denge sensörünü aç", "eklem hızı sensörlerini aç" (ve "kapat")
##   sayı: "paralel drone sayısını N yap" (uçak, robot)
##   müfredat: "müfredatı %N yap" (eski dil: "müfredatı aç" → %50)
##   ders planı: "1. ders düz, 2. ders 4 cm", "geçme yolunu 3 m yap"
##   eğitim ormanları: "eğitim ormanlarını 'Her uçuşta yeni' yap", "eğitim ormanlarını 10 yap"
##   mesafe sensörü: "ışın sayısını 18 yap"
##   meydan turu: "'Rotanın ortası' payını 2 yap"
##   "Sınava geç" diyen ipucu için garajda bir şey yapılmaz: bot eğitimde yıldızın tur hedefini aşmadan
##   sınava girer (rounds_train); "yeniden eğit" diyen ipucu aynı kurulumla yeniden eğitir.
## Garaj açık olmalı. Dönüş: bir şey yapıldı mı (ya da ipucu yalnızca erken sınavı ya da yeniden eğitmeyi
## mi söylüyor)
func follow_mastery_hint(hint: String, d: Dictionary) -> bool:
	var g = screen()
	if hint == "" or g == null or g.get("setup") == null:
		return false
	var did := false
	# Kod düzeltme: "Koddaki `A` satırını `B` yap" (ödül editörü); koddaki metin öteki kalıplara karışmasın
	if await _apply_code_edit(hint):
		did = true
	hint = _strip_code(hint)
	var h := hint.to_lower()
	# Ödül kartı: "ödülü 'Yürü' yap" (önce: kaydırıcılar kartın ödülünün)
	for c in d.get("rewards", []):
		if hint.contains("'%s' yap" % String(c["title"])) and String(g.get("setup")["reward"]) != String(c["file"]):
			for pair in g.get("reward_cards"):
				if String(pair[0]) == String(c["file"]) and await click_button(pair[1]):
					_changes.append("ödül: " + String(c["title"]))
					did = true
	# Beyin: önce katman (nöron kaydırıcısının sınırı katman sayısına bağlı), sonra nöron
	var layers := 0
	var neurons := 0
	var bm := _hint_find(hint, "(tek|bir|iki|üç|[1-3]) katman(?:lı)?(?:, ?| × | x | )([0-9]+) nöron(?![a-zçğıöşü])")
	if not bm.is_empty():
		layers = int(HINT_LAYERS.get(String(bm[0][0]).to_lower(), 0))
		neurons = int(bm[0][1])
	else:
		var lm := _hint_find(hint, "(tek|iki|üç) katman(?![a-zçğıöşü])")
		if not lm.is_empty():
			layers = int(HINT_LAYERS.get(String(lm[0][0]).to_lower(), 0))
		var nm := _hint_find(hint, "([0-9]+) nöron(?![a-zçğıöşü])")
		if not nm.is_empty():
			neurons = int(nm[0][0])
	if layers > 0 and await drag_slider("Gizli katman", float(layers)):
		_changes.append("%d katman" % layers)
		did = true
	if neurons > 0 and await drag_slider("Katmandaki nöron", float(neurons)):
		_changes.append("%d nöron" % neurons)
		did = true
	# Seçenek düğmeleri: "öğrenme hızını 'Hızlı' yap" (düğmenin yazısı tırnaktakiyle başlar: "Orta · 15 Nm")
	for item in HINT_CHOICES:
		for m in _hint_find(hint, String(item[0]) + " '([^']+)' yap"):
			var want := String(m[0]).strip_edges().to_lower()
			var pairs = g.get(String(item[1]))
			if not pairs is Array or (pairs as Array).is_empty():
				say("SEÇENEK YOK: %s '%s'" % [item[0], m[0]])
				continue
			for pair in pairs:
				if String((pair[1] as Button).text).strip_edges().to_lower().begins_with(want):
					var before := _changes.size()
					await _press_choice(g, String(item[1]), String(item[2]), String(pair[0]))
					did = did or _changes.size() > before
					break
	# Açılıp kapanan seçenekler: "'Eğitimde rüzgâr'ı aç", "'Düşünce denemeyi bitir'i kapat"
	for m in _hint_find(hint, "'([^']+)'(?:[ıiuü]|y[ıiuü]|n[ıiuü])? (aç|kapat)(?![a-zçğıöşü])"):
		var okq: bool = await _set_toggle(String(m[0]), String(m[1]).to_lower() == "aç")
		did = did or okq
	# Tırnaksız: "denge sensörünü aç", "denge sensörünü (IMU) ve eklem hızı sensörlerini aç"
	for item in HINT_TOGGLES:
		for m in _hint_find(hint, String(item[0]) + "(?: \\([^)]*\\))?(?: ve [^.;,]*?)? (aç|kapat)(?![a-zçğıöşü])"):
			var okt: bool = await _set_toggle(String(item[1]), String(m[0]).to_lower() == "aç")
			did = did or okt
	# Paralel sayı: "paralel robot sayısını 32 yap"
	for m in _hint_find(hint, "paralel (drone|uçak|robot) sayısını ([0-9]+) yap"):
		var title := String(HINT_COUNTS.get(String(m[0]).to_lower(), ""))
		if title != "" and await drag_slider(title, float(m[1])):
			_changes.append("%s %s" % [title.to_lower(), m[1]])
			did = true
	# Müfredat: "müfredatı %50 yap"; eski dil "müfredatı aç"
	var cm := _hint_find(hint, "müfredatı %([0-9]+) yap")
	if not cm.is_empty():
		if await drag_slider("Müfredat", float(cm[0][0])):
			_changes.append("müfredat %%%s" % cm[0][0])
			did = true
	elif h.contains("müfredatı aç") and slider("Müfredat") != null and slider("Müfredat").value < 1.0:
		if await drag_slider("Müfredat", 50.0):
			_changes.append("müfredat %50")
			did = true
	# Ders planı: "1. ders düz, 2. ders 4 cm", "geçme yolunu 3 m yap"
	for m in _hint_find(hint, "([1-9])\\. ders(?:i)? (düz|[0-9]+ cm)"):
		var high := 0.0 if String(m[1]).to_lower() == "düz" else float(String(m[1]).split(" ")[0])
		if await drag_slider("%s. ders" % m[0], high):
			_changes.append("%s. ders %d cm" % [m[0], int(high)])
			did = true
	# Eğitim ormanları: "eğitim ormanlarını 'Her uçuşta yeni' yap", "eğitim ormanlarını 10 yap"
	for m in _hint_find(hint, "eğitim ormanlarını '?(Her uçuşta yeni|[0-9]+)'? yap"):
		if await _press_forests(g, 0 if String(m[0]).to_lower().begins_with("her") else int(m[0])):
			did = true
	# Mesafe sensörü: "ışın sayısını 18 yap"
	for m in _hint_find(hint, "ışın sayısını ([0-9]+) yap"):
		if await drag_slider("Işın sayısı", float(m[0])):
			_changes.append("%s ışın" % m[0])
			did = true
	# Meydan turu: "'Rotanın ortası' payını 2 yap"
	for m in _hint_find(hint, "'([^']+)' payını ([0-4]) yap"):
		if await drag_slider(String(m[0]), float(m[1])):
			_changes.append("%s payı %s" % [String(m[0]).to_lower(), m[1]])
			did = true
	for m in _hint_find(hint, "geçme yolunu ([0-9]+) m yap"):
		if await drag_slider(PASS_TITLE, float(m[0])):
			_changes.append("geçme yolu %s m" % m[0])
			did = true
	# Ödülün kaydırıcıları (ödül kartı değiştiyse yeni kartın kaydırıcıları): "'Yumuşak değme' kaydırıcısını
	# artır (ör. 100)", "'Harcanan enerji' cezasını büyüt (ör. 0,02)"
	for m in _hint_find(hint, "'([^']+)' (kaydırıcısını|cezasını) (artır|azalt|büyüt|küçült)[^(.;]*(?:\\((?:ör\\.? ?)?(-?[0-9]+(?:[.,][0-9]+)?)\\))?"):
		var title := String(m[0])
		var s := _slider_like(title)
		if s == null:
			say("KAYDIRICI YOK: " + title)
			continue
		var val := s.value
		if String(m[3]) != "":
			val = float(String(m[3]).replace(",", "."))
		elif String(m[2]).to_lower() in ["artır", "büyüt"]:
			val = s.value * 1.5 if s.value > 0.0 else s.min_value + (s.max_value - s.min_value) * 0.25
		else:
			val = s.value * 0.5
		val = clampf(val, s.min_value, s.max_value)
		if not is_equal_approx(s.value, val):
			say("kaydırıcı: %s %s → %s" % [title, s.value, val])
			s.value = val
			await frames(3)
			_changes.append("%s %s" % [title, _num_short(val)])
			did = true
	if not did and (h.contains("sınava geç") or h.contains("yeniden eğit") or h.contains("her eğitim farklı")):
		did = true
	await wait(0.4)
	return did


# ------------------------------------------------------------------ Uçuş Akademisi

## Garajda seviyenin çözüm kurulumunu oyuncu gibi kurar: ödül kartı, beyin, paralel drone, öğrenme hızı,
## seviyede seçenek varsa "Eğitimde rüzgâr" ve mesafe sensörü, ödülün kaydırıcıları. Kurulum yine de
## farklı kalırsa (düğme bulunamadıysa) doğrudan yazar ve bunu söyler.
func _set_flight_solution(d: Dictionary) -> void:
	var g = screen()
	var sol: Dictionary = d["solution"]
	var lim: Dictionary = d["limits"]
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
	if await drag_slider("Paralel drone", float(sol.get("drones", 64))):
		_changes.append("%d drone" % int(sol.get("drones", 64)))
	await _press_choice(g, "learn_buttons", "learning", String(sol.get("learning", "orta")))
	await _press_toggle(g, "wind_btn", "wind_training", bool(sol.get("wind_training", false)), false)
	if d.get("forest", null) is Dictionary:
		await _press_forests(g, int(sol.get("forests", 0)))
	if int(lim.get("max_rays", 0)) > 0:
		if await drag_slider("Işın sayısı", float(sol.get("rays", 0))):
			_changes.append("%d ışın" % int(sol.get("rays", 0)))
		if await drag_slider("Menzil", float(sol.get("ray_range_m", 10))):
			_changes.append("menzil %d m" % int(sol.get("ray_range_m", 10)))
	# Ödülün kaydırıcıları: başlıkları ödül dosyasının param etiketleri
	# Kod düzeltme seviyesi: çözümün kodu kartın dosyası artı düzeltme (solution.reward_code); kaydırıcıları
	# o koddan
	if OdulEditoru.edited(sol):
		if await _put_reward_code(String(sol["reward_code"])):
			_changes.append("ödül kodu: çözümün kodu")
	var params = OdulEditoru.setup_params(app.hangar, sol)
	var want: Dictionary = sol.get("params", {}) if sol.get("params", {}) is Dictionary else {}
	if params is Array:
		for p in params:
			var name := String(p["name"])
			var title := String(p["label"]) if String(p["label"]) != "" else name
			var val := float(want.get(name, p["default"]))
			if await drag_slider(title, val):
				_changes.append("%s %s" % [name, _num_short(val)])
	await wait(0.4)
	var now: Dictionary = JSON.parse_string(app.flight_setup_json(g.get("setup")))
	var goal: Dictionary = JSON.parse_string(app.flight_setup_json(sol))
	if not _same_flight_setup(now, goal, d):
		say("UYARI: garajdaki kurulum çözümle aynı değil, doğrudan yazılıyor:\n      şimdi %s\n      çözüm %s" % [JSON.stringify(now), JSON.stringify(goal)])
		g.set("setup", sol.duplicate(true))
		g.call("_changed")


## "Eğitim ormanları" bölümünde `n` düğmesine basar (0: her uçuşta yeni). Dönüş: değişti mi
func _press_forests(g, n: int) -> bool:
	if int(g.get("setup").get("forests", 0)) == n:
		return false
	for pair in g.get("forest_buttons"):
		if int(pair[0]) == n:
			if await click_button(pair[1]):
				_changes.append("her uçuşta yeni orman" if n == 0 else "%d eğitim ormanı" % n)
				return true
	say("ORMAN DÜĞMESİ YOK: %d" % n)
	return false


## Çözümle aynı mı (seviyenin göstermediği seçenekler sayılmaz)
func _same_flight_setup(a: Dictionary, b: Dictionary, d: Dictionary) -> bool:
	var lim: Dictionary = d.get("limits", {})
	var keys := ["reward", "reward_code", "learning", "drones"]
	if bool(lim.get("wind_option", false)):
		keys.append("wind_training")
	if int(lim.get("max_rays", 0)) > 0:
		keys.append_array(["rays", "ray_range_m"])
	if d.get("forest", null) is Dictionary and int(a.get("forests", 0)) != int(b.get("forests", 0)):
		return false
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


## Sınavın ölçüleri: parkuru bitirdiyse süresi (ve tur süresi), asılı kalmada hedefte geçen süre ve
## sapma, yoksa bitiş nedeni ve geçilen kapı
func _flight_text() -> String:
	var ev: Dictionary = _last.get("eval", {})
	var end := String(_last.get("end", "?"))
	var st := int(_last.get("stars", 0))
	var out := ""
	if int(ev.get("forests", 0)) > 0:
		return "%d ★, %d/%d yeni orman, eğitim ormanları %d/%d, ortalama %.1f sn, en sık: %s" % [st, int(ev["forests_passed"]), int(ev["forests"]),
			int(ev.get("seen_passed", 0)), int(ev.get("seen", 0)), float(ev.get("time_s", 0.0)), end] + _air_tail()
	if end == "finished":
		out = "%d ★, parkur %.1f sn" % [st, float(ev.get("time_s", 0.0))]
		if ev.get("lap_time", null) != null:
			out += " (tur %.1f sn)" % float(ev["lap_time"])
	elif float(ev.get("hover_inside_s", 0.0)) > 0.0:
		out = "%d ★, %s, hedefte %.1f sn, sapma %s m" % [st, end, float(ev["hover_inside_s"]), _fmt(ev.get("hover_err", null), "%.2f")]
	else:
		out = "%d ★, %s, %d kapı, %.1f sn" % [st, end, int(ev.get("gates", 0)), float(ev.get("time_s", 0.0))]
	if float(ev.get("battery_left", 1.0)) < 0.999:
		out += ", pil %%%d" % int(round(float(ev["battery_left"]) * 100.0))
	return out + _air_tail()


## Uçuş'un eski ipucu dili (ustalık kalıbı olmayan ipuçları; garaj açık olmalı): ödül kartı, öğrenme
## hızı, eğitimde rüzgâr, paralel drone sayısı, beyin, zaman ya da enerji cezası, fazla dönme cezası ya
## da yalnızca yeniden eğit. Dönüş: bir şey yapıldı mı?
func follow_flight_hint(hint: String, d: Dictionary) -> bool:
	var h := hint.to_lower()
	if h == "":
		return false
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
			var before := _changes.size()
			await _press_choice(g, "learn_buttons", "learning", want)
			did = did or _changes.size() > before
	# Eğitimde rüzgâr
	if h.contains("eğitimde rüzgâr") and not bool(su.get("wind_training", false)):
		var before := _changes.size()
		await _press_toggle(g, "wind_btn", "wind_training", true, false)
		did = did or _changes.size() > before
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

## Garajda seviyenin çözüm kurulumunu oyuncu gibi kurar: ödül kartı, beyin, paralel uçak, öğrenme hızı,
## seviye izin veriyorsa keşif, müfredat, "Çeşitli yaklaşmalar", "Eğitimde rüzgâr", ödülün kaydırıcıları.
## Seçenek düğmelerine garajın kendi listelerinden basar (öğrenme hızının da keşfin de "Orta"sı var).
## Kurulum yine de farklı kalırsa (düğme bulunamadıysa) doğrudan yazar ve bunu söyler.
func _set_plane_solution(d: Dictionary) -> void:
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
	if await drag_slider("Paralel uçak", float(sol.get("planes", 64))):
		_changes.append("%d uçak" % int(sol.get("planes", 64)))
	await _press_choice(g, "learn_buttons", "learning", String(sol.get("learning", "orta")))
	await _press_choice(g, "expl_buttons", "exploration", String(sol.get("exploration", "orta")))
	if slider("Müfredat") != null:
		if await drag_slider("Müfredat", roundf(float(sol.get("curriculum", 0.0)) * 100.0)):
			_changes.append("müfredat %%%d" % int(roundf(float(sol.get("curriculum", 0.0)) * 100.0)))
	# Meydan turu: eğitim uçuşlarının başladığı yerlerin payları
	if bool(d["limits"].get("starts_option", false)):
		var shares: Array = sol.get("starts", [1, 0, 0])
		for k in shares.size():
			if await drag_slider(START_TITLES[k], float(shares[k])):
				_changes.append("%s payı %d" % [START_TITLES[k].to_lower(), int(shares[k])])
	await _press_toggle(g, "variety_btn", "variety", bool(sol.get("variety", true)), true)
	await _press_toggle(g, "wind_btn", "wind_training", bool(sol.get("wind_training", false)), false)
	# Ödülün kaydırıcıları: başlıkları ödül dosyasının param etiketleri
	# Kod düzeltme seviyesi: çözümün kodu kartın dosyası artı düzeltme (solution.reward_code); kaydırıcıları
	# o koddan
	if OdulEditoru.edited(sol):
		if await _put_reward_code(String(sol["reward_code"])):
			_changes.append("ödül kodu: çözümün kodu")
	var params = OdulEditoru.setup_params(app.airfield, sol)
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
	for k in ["reward", "reward_code", "learning", "exploration", "planes", "wind_training", "variety"]:
		if str(a.get(k)) != str(b.get(k)):
			return false
	if absf(float(a.get("curriculum", 0.0)) - float(b.get("curriculum", 0.0))) > 0.011:
		return false
	var sa: Array = a.get("starts", [1, 0, 0])
	var sb: Array = b.get("starts", [1, 0, 0])
	for k in 3:
		if absf(float(sa[k]) - float(sb[k])) > 1e-3:
			return false
	if int(a["brain"]["layers"]) != int(b["brain"]["layers"]) or int(a["brain"]["neurons"]) != int(b["brain"]["neurons"]):
		return false
	var pa: Dictionary = a.get("params", {})
	var pb: Dictionary = b.get("params", {})
	for k in pb:
		if absf(float(pa.get(k, -1e9)) - float(pb[k])) > 1e-3:
			return false
	return true


## Sınavın görevine göre ölçüleri
func _plane_text() -> String:
	var ev: Dictionary = _last.get("eval", {})
	var end := String(_last.get("end", "?"))
	var out := "%d ★, %s, %.1f sn" % [int(_last.get("stars", 0)), end, float(ev.get("time_s", 0.0))]
	if ev.get("touchdown_sink", null) != null and int(ev.get("waypoints", 0)) > 0:
		# Meydan turu
		return out + ", %d nokta, teker koyma %.2f m/s, durduğu yer %s m" % [int(ev["waypoints"]), float(ev["touchdown_sink"]),
			_fmt(ev.get("stop_along", null), "%.0f")] + _air_tail()
	if ev.get("aim_m", null) != null and ev.get("liftoff_s", null) == null:
		var ta = ev.get("touchdown_along", null)
		out += ", teker koyma %s m/s, nişana göre %s m, eksenden %s m, durduğu yer %s m" % [
			_fmt(ev.get("touchdown_sink", null), "%.2f"),
			"%+.0f" % (float(ta) - float(ev["aim_m"])) if ta != null else "-",
			_fmt(ev.get("touchdown_offset", null), "%.1f"), _fmt(ev.get("stop_along", null), "%.0f")]
	else:
		out += ", kalkış %s sn / pistin %s. m'si, %d nokta, en yüksek %s m" % [_fmt(ev.get("liftoff_s", null), "%.1f"),
			_fmt(ev.get("liftoff_along", null), "%.0f"), int(ev.get("waypoints", 0)), _fmt(ev.get("max_alt", null), "%.0f")]
	return out + _air_tail()


func _fmt(x, f: String) -> String:
	return f % float(x) if x != null else "-"


# ------------------------------------------------------------------ Robot Laboratuvarı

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


## Garajdaki "geçme yolu" kaydırıcısının başlığı (robot_garage.gd)
const PASS_TITLE := "Dersi geçmek için yürünecek yol"
## Meydan turunda başlangıç paylarının kaydırıcıları (ucak_garage.gd, STARTS)
const START_TITLES := ["Pist başı", "Rotanın ortası", "Son yaklaşma"]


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
	await _press_toggle(g, "compass_btn", "compass", bool(sol.get("compass", false)), false)
	await _press_toggle(g, "terrain_btn", "terrain_training", bool(sol.get("terrain_training", false)), false)
	await _press_toggle(g, "push_btn", "push_training", bool(sol.get("push_training", false)), false)
	await _press_toggle(g, "payload_btn", "payload_training", bool(sol.get("payload_training", false)), false)
	# Ders planı: her dersin tahta yüksekliği ve dersi geçme yolu
	if bool(d["limits"].get("lesson_option", false)):
		var hs: Array = sol.get("lessons", [])
		for k in hs.size():
			if await drag_slider("%d. ders" % (k + 1), float(hs[k])):
				_changes.append("%d. ders %d cm" % [k + 1, int(hs[k])])
		if await drag_slider(PASS_TITLE, float(sol.get("pass_m", 4.0))):
			_changes.append("geçme yolu %d m" % int(sol.get("pass_m", 4.0)))
	# Ödülün kaydırıcıları: başlıkları ödül dosyasının param etiketleri
	# Kod düzeltme seviyesi: çözümün kodu kartın dosyası artı düzeltme (solution.reward_code); kaydırıcıları
	# o koddan
	if OdulEditoru.edited(sol):
		if await _put_reward_code(String(sol["reward_code"])):
			_changes.append("ödül kodu: çözümün kodu")
	var params = OdulEditoru.setup_params(app.robotlab, sol)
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
	for k in ["reward", "reward_code", "learning", "exploration", "horizon", "motors", "robots", "end_on_fall", "imu", "joint_speed",
			"scanner", "compass", "terrain_training", "push_training", "payload_training"]:
		if str(a.get(k)) != str(b.get(k)):
			return false
	var la: Array = a.get("lessons", [])
	var lb: Array = b.get("lessons", [])
	if la.size() != lb.size() or absf(float(a.get("pass_m", 4.0)) - float(b.get("pass_m", 4.0))) > 1e-3:
		return false
	for k in la.size():
		if absf(float(la[k]) - float(lb[k])) > 1e-3:
			return false
	if int(a["brain"]["layers"]) != int(b["brain"]["layers"]) or int(a["brain"]["neurons"]) != int(b["brain"]["neurons"]):
		return false
	var pa: Dictionary = a.get("params", {})
	var pb: Dictionary = b.get("params", {})
	for k in pb:
		if absf(float(pa.get(k, -1e9)) - float(pb[k])) > 1e-3:
			return false
	return true


## Sınav ölçüleri
func _robot_text() -> String:
	var ev: Dictionary = _last.get("eval", {})
	var dist := float(ev.get("distance", 0.0))
	var out := "%d ★, %s, %.1f sn, yol %.2f m, hız %.2f m/s, gövde ort. %.2f m (en düşük %.2f), enerji %s J/m, yana %.2f m, düşüş %d" % [
		int(_last.get("stars", 0)), String(_last.get("end", "?")), float(ev.get("time_s", 0.0)), dist,
		float(ev.get("speed", 0.0)), float(ev.get("mean_height", 0.0)), float(ev.get("min_height", 0.0)),
		("%.0f" % float(ev.get("energy_per_m", 0.0))) if dist > 0.5 else "-", float(ev.get("drift", 0.0)), int(ev.get("falls", 0))]
	return out + _air_tail()


# ------------------------------------------------------------------ ödül editörü

## Garajın ödül editörüne (odul_editoru.gd) kodu yazar, oyuncu gibi: kod paneli kapalıysa "Kodu göster /
## düzenle"ye basar, metni koyar ve derletir (kaydırıcılar koddan yeniden kurulur). Dönüş: yazıldı mı
func _put_reward_code(code: String) -> bool:
	var ed = screen().get("editor") if screen() != null else null
	if ed == null:
		say("ÖDÜL EDİTÖRÜ YOK")
		return false
	if not ed.code_panel.visible:
		await click_button(ed.code_btn)
	if not ed.code_view.editable:
		say("KOD DÜZENLENEMİYOR (garaj kilitli)")
		return false
	say("ödül kodu yazılıyor (%d satır)" % String(code).split("\n").size())
	ed.code_view.text = code
	ed.compile_now()
	await frames(3)
	if ed.has_error():
		say("UYARI: ödül kodu derlenmedi: " + ed.error_text())
	return true


## Kod düzeltme ipuçları (ters tırnaklar arasında; A ve B'de tırnak ve parantez olabilir), ipucundaki sırayla:
##   "Koddaki `A` satırını `B` yap": kodun kırpılmış metni A olan ilk satırı, girintisi korunarak B olur
##   "Koddaki `A` satırından sonra `B` satırını ekle": B, A'nın girintisiyle A'dan hemen sonra yeni satır olur
## Kod editöre oyuncu gibi yazılır ve derlenir. Dönüş: kod değişti mi
func _apply_code_edit(hint: String) -> bool:
	var edits: Array = []
	for kind in [["yap", "(?i)koddaki\\s*`([^`]+)`\\s*satırını\\s*`([^`]+)`\\s*yap"],
			["ekle", "(?i)koddaki\\s*`([^`]+)`\\s*satırından\\s+sonra\\s*`([^`]+)`\\s*satırını\\s*ekle"]]:
		var rx := RegEx.new()
		rx.compile(String(kind[1]))
		for m in rx.search_all(hint):
			edits.append([m.get_start(), String(kind[0]), m.get_string(1).strip_edges(), m.get_string(2).strip_edges()])
	if edits.is_empty():
		return false
	edits.sort_custom(func(x, y): return int(x[0]) < int(y[0]))
	var ed = screen().get("editor") if screen() != null else null
	if ed == null:
		say("ÖDÜL EDİTÖRÜ YOK")
		return false
	var lines: PackedStringArray = String(ed.code_view.text).split("\n")
	var did := false
	for e in edits:
		var a := String(e[2])
		var b := String(e[3])
		var found := false
		for i in lines.size():
			if lines[i].strip_edges() == a:
				var indent := lines[i].substr(0, lines[i].length() - lines[i].strip_edges(true, false).length())
				if String(e[1]) == "yap":
					lines[i] = indent + b
					_changes.append("kod: „%s” → „%s”" % [a, b])
				else:
					lines.insert(i + 1, indent + b)
					_changes.append("kod: „%s” satırından sonra „%s”" % [a, b])
				found = true
				did = true
				break
		if not found:
			say("UYARI: kodda bu satır yok: " + a)
	if did:
		await _put_reward_code("\n".join(lines))
	return did


## İpucundan ters tırnaklı kod parçalarını çıkarır (öteki kalıplar kodun metnine takılmasın)
func _strip_code(hint: String) -> String:
	var rx := RegEx.new()
	rx.compile("`[^`]*`")
	return rx.sub(hint, "", true)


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
	# Kod düzeltme seviyesi: çözümün kodu kartın dosyası artı düzeltme (solution.reward_code); kaydırıcıları
	# o koddan
	if OdulEditoru.edited(sol):
		if await _put_reward_code(String(sol["reward_code"])):
			_changes.append("ödül kodu: çözümün kodu")
	var params = OdulEditoru.setup_params(app.spaceport, sol)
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
	var keys := ["reward", "reward_code", "learning", "rockets"]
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
			"hint": res.get("hint", null), "hint_when": String(res.get("hint_when", "")),
			"best": int(res.get("best_round", 0)), "train_s": train_s}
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
		var when := String(_last.get("hint_when", ""))
		out += " │ ipucu%s: %s" % [" [%s]" % when if when != "" else "", String(_last["hint"])]
	return out


## Uzay garajında ipucunun çözüm satırının söylediğini yapar (bir oyuncunun yapacağı gibi): ödül kartı
## ("ödülü 'İn ve dur' yap"), beyin ("tek katman, 32 nöron"), ufuk ve gezegen ("ufku 'Uzun' yap",
## "gezegenini 'İkisi' yap"), sensörler ("yerçekimi sensörünü aç"), ödülün kaydırıcıları ("'Yumuşak değme'
## kaydırıcısını artır (ör. 100)"). "Sınava geç" diyen ipucu için garajda bir şey yapılmaz: bot eğitimde
## yıldızın tur hedefini aşmadan sınava girer. Dönüş: bir şey yapıldı mı?
func follow_space_hint(hint: String, d: Dictionary) -> bool:
	var g = screen()
	var did := false
	# Kod düzeltme: "Koddaki `A` satırını `B` yap" (ödül editörü); koddaki metin öteki kalıplara karışmasın
	if await _apply_code_edit(hint):
		did = true
	hint = _strip_code(hint)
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
	# "Ödülü Sen Yaz" (free_garage): kart boş bir şablon; oyuncu gibi önce kodu yazar (çözümün kodu)
	var free := use_solution and bool(d.get("free_garage", false))
	if free:
		await _set_space_solution(d)
	var stars_list: Array = [await space_attempt(tag + "hazir")]
	var texts: Array = ["1. sınav (%s): " % ("çözümün kodu" if free else "hazır kurulum") + _space_text()]
	while use_solution and int(stars_list.max()) < 3 and stars_list.size() < 3 and int(stars_list[-1]) >= 0:
		await reveal_hint(tag + "%d" % stars_list.size())
		var hint := current_hint()
		say("ipucu: " + hint)
		if not await click("Garaja dön ve dene"):
			break
		await wait(1.0)
		var before := _changes.size()
		var what := ""
		if stars_list.size() == 1 and not free:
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
