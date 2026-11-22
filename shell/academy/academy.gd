extends Control
## NN-SIM akademileri: Sürüş Akademisi (arabalar, evrim; `NnsimAcademy`) ve Uçuş Akademisi
## (drone'lar, pekiştirmeli öğrenme; `NnsimHangar`). Ekranlar arası geçiş, iki akademinin seviye
## listeleri, oyuncunun ilerlemesi ve garaj kurulumlarının kaydı (user://akademi_ilerleme.json; iki
## akademinin seviye adları ayrı: akademi_*, ucus_*). Uçuş seviyesi seçiliyken brifing, garaj, eğitim
## ve sonuç ekranları uçuş ekranlarıdır (ucus_*.gd); harita ikisinde ortak.
##
## Komut satırı (godot --path shell -- …):
##   --screen=map|briefing|garage|training|exam|result|manual   --level=akademi_06 (ya da ucus_03)
##   --academy=ucus (haritayı Uçuş Akademisi'yle açar)
##   --warmup=N (eğitim ekranında önce N nesil Hızlı ileri)   --setup=solution (hazır çözümle)
##   --unlock-all   --screenshot=/yol/resim.png   --shot-delay=4   --size=1280x720
##   --no-save (oyuncunun ilerlemesini okumaz ve yazmaz: denetim ve ekran görüntüsü koşuları için)
##   --bot=akademi_06|hepsi|hepsi-hazir|ucus_03|ucus-hepsi --bot-shots=/klasör (oyuncu botu düğmelere basarak, ipuçlarına uyarak oynar; bot.gd)
##   --quality=… --fps-limit=… --volume=0..100 (ayarlar.gd)
##
## Klavye: F11 tam ekran, Esc geri (ekranın "←" düğmesi). Ekranlar yumuşakça belirir (bot ve ekran
## görüntüsü koşularında belirmeden açılır).

const UI := preload("res://academy/ui.gd")
const Ayarlar := preload("res://academy/ayarlar.gd")
const Ses := preload("res://academy/ses.gd")
const SCREENS := {
	"map": preload("res://academy/screen_map.gd"),
	"briefing": preload("res://academy/screen_briefing.gd"),
	"garage": preload("res://academy/screen_garage.gd"),
	"training": preload("res://academy/screen_training.gd"),
	"result": preload("res://academy/screen_result.gd"),
	"settings": preload("res://academy/screen_settings.gd"),
}
## Uçuş seviyesi seçiliyken bu ekranlar açılır (harita ortak)
const FLIGHT_SCREENS := {
	"briefing": preload("res://academy/ucus_briefing.gd"),
	"garage": preload("res://academy/ucus_garage.gd"),
	"training": preload("res://academy/ucus_training.gd"),
	"result": preload("res://academy/ucus_result.gd"),
}
const SAVE_PATH := "user://akademi_ilerleme.json"

var acad
## Uçuş Akademisi'nin çekirdeği (NnsimHangar) ve seviyeleri
var hangar
var content_dir := ""
var levels: Array = []
var flight_levels: Array = []
## Haritada açık akademi: "surus" ya da "ucus"
var academy := "surus"
## id → {stars, best_lap, attempts, setup}
var progress: Dictionary = {}
var current: Control
var level_id := ""
var opts: Dictionary = {}
var unlock_all := false
## Doğruysa ilerleme dosyası ne okunur ne yazılır
var no_save := false
var _shot_path := ""
var _shot_delay := 4.0
var _elapsed := 0.0
var _shot_done := false
## Ekranın arka planı (degrade; vurgu rengi akademiyle değişir)
var bg: Control


func _ready() -> void:
	UI.set_academy("surus")
	theme = UI.make_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_make_bg()
	Ses.prepare()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.substr(2).split("=", true, 1)
			opts[kv[0]] = kv[1]
		elif a.begins_with("--"):
			opts[a.substr(2)] = "1"
	unlock_all = opts.has("unlock-all")
	no_save = opts.has("no-save")
	Ayarlar.load_settings(no_save, opts)
	_shot_path = opts.get("screenshot", "")
	_shot_delay = float(opts.get("shot-delay", "4"))
	if opts.has("size"):
		var wh: PackedStringArray = String(opts["size"]).split("x")
		DisplayServer.window_set_size(Vector2i(int(wh[0]), int(wh[1])))
	content_dir = ProjectSettings.globalize_path("res://").path_join("../content")
	acad = NnsimAcademy.new()
	acad.set_content_dir(content_dir)
	var parsed = JSON.parse_string(acad.levels_json())
	levels = parsed if parsed is Array else []
	if ClassDB.class_exists("NnsimHangar"):
		hangar = ClassDB.instantiate("NnsimHangar")
		hangar.set_content_dir(content_dir)
		var fl = JSON.parse_string(hangar.levels_json())
		flight_levels = fl if fl is Array else []
	_load_progress()
	var start: String = opts.get("screen", "map")
	if String(opts.get("academy", "")) == "ucus" or String(opts.get("level", "")).begins_with("ucus_"):
		academy = "ucus"
	var lid: String = opts.get("level", next_level_id())
	if start == "map" and opts.has("level"):
		# Harita o seviye seçili açılır (vitrinde o seviyenin dünyası)
		level_id = lid
	if start != "map":
		select_level(lid)
		if opts.get("setup", "") == "solution":
			var d := level_def(lid)
			if is_flight(lid):
				hangar.set_setup_json(flight_setup_json(d["solution"]))
			else:
				acad.set_setup_json(UI.setup_to_json(d["solution"]))
	var core = core_for(lid)
	match start:
		"training":
			if core.start_training(attempt_seed(lid)):
				go("training", {"mode": "train", "warmup": int(opts.get("warmup", "0"))})
			else:
				go("garage")
		"exam", "result":
			core.start_training(attempt_seed(lid))
			go("training", {"mode": "train", "warmup": int(opts.get("warmup", "5")), "then": start})
		"manual":
			go("garage" if is_flight(lid) else "training", {} if is_flight(lid) else {"mode": "manual"})
		_:
			go(start)
	if opts.has("bot"):
		# Oyuncu botu (oyun denemesi): --bot=akademi_06 --bot-shots=/klasör
		var bot = preload("res://academy/bot.gd").new()
		bot.app = self
		bot.level_id = String(opts["bot"]) if String(opts["bot"]) != "1" else "akademi_06"
		bot.shots_dir = String(opts.get("bot-shots", ""))
		bot.from_level = int(opts.get("bot-from", "1"))
		add_child(bot)


## Pencere arka plana geçince kare hızı düşer (Ayarlar.BACKGROUND_FPS), öne gelince ayardaki sınıra döner
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Ayarlar.apply_fps(false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		Ayarlar.apply_fps(true)


func _process(delta: float) -> void:
	_elapsed += delta
	if _shot_path != "" and not _shot_done and _elapsed >= _shot_delay:
		_shot_done = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shot_path)
		get_tree().quit()


## Ekrana geçer. Her ekran `app` alanını ve `open(args)` yöntemini taşır.
func go(screen: String, args: Dictionary = {}) -> void:
	if current != null:
		current.queue_free()
	# Vurgu rengi: haritada açık akademi, diğer ekranlarda seçili seviyenin akademisi
	var which := academy if screen == "map" or screen == "settings" else ("ucus" if is_flight(level_id) else "surus")
	if UI.set_academy(which):
		theme = UI.make_theme()
		_make_bg()
	var table: Dictionary = FLIGHT_SCREENS if is_flight(level_id) and FLIGHT_SCREENS.has(screen) else SCREENS
	var s: Control = table[screen].new()
	s.set("app", self)
	add_child(s)
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	current = s
	s.call("open", args)
	if not (opts.has("bot") or _shot_path != ""):
		# Yumuşak belirme: saydamdan, hafif aşağıdan
		s.modulate.a = 0.0
		s.position.y = 10.0
		var tw := s.create_tween().set_parallel(true)
		tw.tween_property(s, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "position:y", 0.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _make_bg() -> void:
	if bg != null:
		bg.queue_free()
	bg = UI.backdrop()
	add_child(bg)
	move_child(bg, 0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## F11: tam ekran. Esc: ekranın geri düğmesi ("←" ile başlayan ilk görünür düğme) ya da ekranın
## kendi `go_back` yöntemi.
func _unhandled_input(event: InputEvent) -> void:
	var ke := event as InputEventKey
	if ke == null or not ke.pressed or ke.echo:
		return
	var k := ke.keycode
	if k == KEY_F11:
		Ayarlar.toggle_screen_mode()
		get_viewport().set_input_as_handled()
	elif k == KEY_ESCAPE and current != null:
		if current.has_method("go_back"):
			current.call("go_back")
			get_viewport().set_input_as_handled()
			return
		var b := _find_back(current)
		if b != null and not b.disabled:
			b.pressed.emit()
			get_viewport().set_input_as_handled()


func _find_back(n: Node) -> Button:
	for c in n.get_children():
		if c is Button and (c as Button).is_visible_in_tree() and String((c as Button).text).strip_edges().begins_with("←"):
			return c
		var r := _find_back(c)
		if r != null:
			return r
	return null


# ------------------------------------------------------------------ seviyeler

## Uçuş seviyelerinin adı "ucus_" ile başlar
static func is_flight(id: String) -> bool:
	return id.begins_with("ucus_")


## Seviyenin çekirdeği: uçuşta NnsimHangar, sürüşte NnsimAcademy
func core_for(id: String):
	return hangar if is_flight(id) else acad


## Bir akademinin seviyeleri ("" ise haritada açık olan)
func academy_levels(which: String = "") -> Array:
	var a := which if which != "" else academy
	return flight_levels if a == "ucus" else levels


func _list_of(id: String) -> Array:
	return flight_levels if is_flight(id) else levels


## Uçuş garajının kurulumunu çekirdeğe gidecek JSON'a çevirir (JSON'dan gelen sayılar ondalıklıdır)
static func flight_setup_json(setup: Dictionary) -> String:
	var s := setup.duplicate(true)
	s["rays"] = int(s.get("rays", 0))
	s["ray_range_m"] = float(s.get("ray_range_m", 10.0))
	s["brain"]["layers"] = int(s["brain"]["layers"])
	s["brain"]["neurons"] = int(s["brain"]["neurons"])
	s["drones"] = int(s.get("drones", 64))
	s["wind_training"] = bool(s.get("wind_training", false))
	if not s.has("params") or not s["params"] is Dictionary:
		s["params"] = {}
	return JSON.stringify(s)


func level_entry(id: String) -> Dictionary:
	for l in _list_of(id):
		if l["def"]["id"] == id:
			return l
	return {}


func level_def(id: String) -> Dictionary:
	var e := level_entry(id)
	return e.get("def", {})


func level_index(id: String) -> int:
	var list := _list_of(id)
	for i in list.size():
		if list[i]["def"]["id"] == id:
			return i
	return -1


func stars_of(id: String) -> int:
	return int(progress.get(id, {}).get("stars", 0))


func total_stars(which: String = "surus") -> int:
	var t := 0
	for l in academy_levels(which):
		t += stars_of(l["def"]["id"])
	return t


func unlocked(id: String) -> bool:
	var i := level_index(id)
	if i <= 0 or unlock_all:
		return true
	return stars_of(_list_of(id)[i - 1]["def"]["id"]) > 0


## Sıradaki seviye: açık olup yıldızı olmayan ilk seviye (hepsi bittiyse sonuncusu). `which`:
## akademi ("" ise haritada açık olan)
func next_level_id(which: String = "") -> String:
	var list := academy_levels(which)
	for l in list:
		var id: String = l["def"]["id"]
		if unlocked(id) and stars_of(id) == 0:
			return id
	return list[list.size() - 1]["def"]["id"] if list.size() > 0 else ""


func next_after(id: String) -> String:
	var list := _list_of(id)
	var i := level_index(id)
	if i >= 0 and i + 1 < list.size():
		return list[i + 1]["def"]["id"]
	return ""


## Seviyeyi çekirdeğe yükler; oyuncunun son garaj kurulumu varsa onu geri koyar.
func select_level(id: String) -> void:
	if id == "":
		return
	level_id = id
	var saved = progress.get(id, {}).get("setup", null)
	if is_flight(id):
		academy = "ucus"
		hangar.load_level(id)
		if saved is Dictionary:
			var ferr: String = hangar.set_setup_json(flight_setup_json(saved))
			if ferr != "":
				push_warning("kaydedilmiş kurulum kullanılamadı: " + ferr)
		return
	academy = "surus"
	acad.load_level(id)
	if saved is Dictionary:
		var err: String = acad.set_setup_json(UI.setup_to_json(saved))
		if err != "":
			push_warning("kaydedilmiş kurulum kullanılamadı: " + err)


func remember_setup(setup: Dictionary) -> void:
	var p: Dictionary = progress.get(level_id, {})
	p["setup"] = setup
	progress[level_id] = p
	_save_progress()


## Her eğitim denemesi farklı tohumla başlar (aynı deneme numarası aynı sonucu verir)
func attempt_seed(id: String) -> int:
	var p: Dictionary = progress.get(id, {})
	var n := int(p.get("attempts", 0)) + 1
	p["attempts"] = n
	progress[id] = p
	_save_progress()
	return n


func record_result(id: String, res: Dictionary) -> void:
	var p: Dictionary = progress.get(id, {})
	var stars := int(res.get("stars", 0))
	p["stars"] = maxi(int(p.get("stars", 0)), stars)
	var lap = res.get("report", {}).get("main", {}).get("lap_time", null)
	if lap != null:
		var best = p.get("best_lap", null)
		p["best_lap"] = float(lap) if best == null else minf(float(best), float(lap))
	# Uçuş: parkuru bitirme süresi
	var ev = res.get("eval", null)
	if ev is Dictionary and String(ev.get("end", "")) == "finished":
		var bt = p.get("best_time", null)
		p["best_time"] = float(ev["time_s"]) if bt == null else minf(float(bt), float(ev["time_s"]))
	progress[id] = p
	_save_progress()


func _load_progress() -> void:
	if no_save or not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		progress = d


func _save_progress() -> void:
	if no_save:
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(progress, "  "))
