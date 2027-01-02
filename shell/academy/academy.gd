extends Control
## NN-SIM akademileri: Sürüş Akademisi (arabalar, evrim; `NnsimAcademy`), Uçuş Akademisi
## (drone'lar, pekiştirmeli öğrenme; `NnsimHangar`), Uçak Akademisi (pervaneli eğitim uçağı,
## pekiştirmeli öğrenme; `NnsimAirfield`), Robot Laboratuvarı (dört bacaklı robot köpek,
## pekiştirmeli öğrenme; `NnsimRobotLab`) ve Uzay Üssü (Ay'a ve Mars'a inen roket, pekiştirmeli
## öğrenme; `NnsimSpaceport`). Ekranlar arası geçiş, akademilerin seviye listeleri, oyuncunun
## ilerlemesi ve garaj kurulumlarının kaydı (user://akademi_ilerleme.json; akademilerin seviye adları
## ayrı: akademi_*, ucus_*, ucak_*, robot_*, uzay_*). Uçuş seviyesi seçiliyken brifing, garaj, eğitim
## ve sonuç ekranları uçuş ekranlarıdır (ucus_*.gd), uçak seviyesi seçiliyken uçak ekranları
## (ucak_*.gd), robot seviyesi seçiliyken robot ekranları (robot_*.gd), uzay seviyesi seçiliyken uzay
## ekranları (uzay_*.gd); harita hepsinde ortak.
##
## Önce keşif (kesif.gd): seviyenin kavramı seviye geçilince açılır; brifingdeki tahmin kaydedilir,
## açıklaması ilk sınavdan sonra gelir; seviye hiç sınanmadıysa garaj kilitli ve hazır kurulum eğitilir
## (`first_training`); sonuçtaki ipucu üç yıldıza ulaşmayan sınavların sayısıyla kademelenir (gözlem,
## soru, çözüm). İlerleme dosyasında seviye başına ayrıca `exams` (sınav sayısı), `misses` (üç yıldıza
## ulaşmayan sınav sayısı) ve `prediction` (brifingdeki tahminin dizini); eski kayıtlarda yoksa 0 ya da
## tahmin yok sayılır.
##
## Komut satırı (godot --path shell -- …):
##   --screen=map|briefing|garage|training|exam|result|manual   --level=akademi_06 (ya da ucus_03, ucak_02, robot_01, uzay_01)
##   --academy=ucus|ucak|robot|uzay (haritayı Uçuş ya da Uçak Akademisi'yle, Robot Laboratuvarı'yla ya da Uzay Üssü'yle açar)
##   --warmup=N (eğitim ekranında önce N nesil ya da tur Hızlı ileri)   --setup=solution (hazır çözümle)
##   --unlock-all (haritadaki kilitler ve ilk eğitim kilidi; bot oynarken ilk eğitim kilidi yine
##     çalışır: bot önce hazır kurulumu eğitir)   --screenshot=/yol/resim.png   --shot-delay=4   --size=1280x720
##   --content=/klasör (seviyeleri başka bir içerik klasöründen okur; kalibrasyon ve deneme için)
##   --no-save (oyuncunun ilerlemesini okumaz ve yazmaz: denetim ve ekran görüntüsü koşuları için)
##   --bot=akademi_06|hepsi|hepsi-hazir|ucus_03|ucus-hepsi|ucus-hepsi-hazir|ucak_03|ucak-hepsi|ucak-hepsi-hazir|
##         robot_03|robot-hepsi|robot-hepsi-hazir|uzay_03|uzay-hepsi|uzay-hepsi-hazir
##     --bot-shots=/klasör (oyuncu botu düğmelere basarak, ipuçlarına uyarak oynar; bot.gd)
##   --duman (açık seviyenin eğitimi üç nesil ya da tur ilerleyince kapanır; hazır paketi denemek için; duman.gd)

const UI := preload("res://academy/ui.gd")
const Ayarlar := preload("res://academy/ayarlar.gd")
const Icerik := preload("res://icerik.gd")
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
## Uçak seviyesi seçiliyken bu ekranlar açılır (harita ortak)
const PLANE_SCREENS := {
	"briefing": preload("res://academy/ucak_briefing.gd"),
	"garage": preload("res://academy/ucak_garage.gd"),
	"training": preload("res://academy/ucak_training.gd"),
	"result": preload("res://academy/ucak_result.gd"),
}
## Robot seviyesi seçiliyken bu ekranlar açılır (harita ortak)
const ROBOT_SCREENS := {
	"briefing": preload("res://academy/robot_briefing.gd"),
	"garage": preload("res://academy/robot_garage.gd"),
	"training": preload("res://academy/robot_training.gd"),
	"result": preload("res://academy/robot_result.gd"),
}
## Uzay seviyesi seçiliyken bu ekranlar açılır (harita ortak)
const SPACE_SCREENS := {
	"briefing": preload("res://academy/uzay_briefing.gd"),
	"garage": preload("res://academy/uzay_garage.gd"),
	"training": preload("res://academy/uzay_training.gd"),
	"result": preload("res://academy/uzay_result.gd"),
}
const SAVE_PATH := "user://akademi_ilerleme.json"

var acad
## Uçuş Akademisi'nin çekirdeği (NnsimHangar) ve seviyeleri
var hangar
## Uçak Akademisi'nin çekirdeği (NnsimAirfield) ve seviyeleri
var airfield
## Robot Laboratuvarı'nın çekirdeği (NnsimRobotLab) ve seviyeleri
var robotlab
## Uzay Üssü'nün çekirdeği (NnsimSpaceport) ve seviyeleri
var spaceport
var content_dir := ""
var levels: Array = []
var flight_levels: Array = []
var plane_levels: Array = []
var robot_levels: Array = []
var space_levels: Array = []
## Haritada açık akademi: "surus", "ucus", "ucak", "robot" ya da "uzay"
var academy := "surus"
## id → {stars, best_lap, attempts (eğitim sayısı), exams (sınav sayısı), misses (üç yıldıza ulaşmayan
## sınav sayısı), prediction (brifingdeki tahmin), setup, …}
var progress: Dictionary = {}
## Sonuç ekranında "İpucunun devamını göster" ile açılan kademe (seviye başına; yeni sınavda sıfırlanır,
## kaydedilmez)
var hint_reveal: Dictionary = {}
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


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Mavi kâğıt zemin ve ince ızgara
	var bg := UI.Zemin.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.substr(2).split("=", true, 1)
			opts[kv[0]] = kv[1]
		elif a.begins_with("--"):
			opts[a.substr(2)] = "1"
	unlock_all = opts.has("unlock-all")
	no_save = opts.has("no-save")
	Ayarlar.load_settings(no_save, opts)
	theme = UI.make_theme()
	UI.Ses.prepare()
	_shot_path = opts.get("screenshot", "")
	_shot_delay = float(opts.get("shot-delay", "4"))
	if opts.has("size"):
		var wh: PackedStringArray = String(opts["size"]).split("x")
		DisplayServer.window_set_size(Vector2i(int(wh[0]), int(wh[1])))
	content_dir = String(opts.get("content", Icerik.klasor()))
	acad = NnsimAcademy.new()
	acad.set_content_dir(content_dir)
	var parsed = JSON.parse_string(acad.levels_json())
	levels = parsed if parsed is Array else []
	if ClassDB.class_exists("NnsimHangar"):
		hangar = ClassDB.instantiate("NnsimHangar")
		hangar.set_content_dir(content_dir)
		var fl = JSON.parse_string(hangar.levels_json())
		flight_levels = fl if fl is Array else []
	if ClassDB.class_exists("NnsimAirfield"):
		airfield = ClassDB.instantiate("NnsimAirfield")
		airfield.set_content_dir(content_dir)
		var pl = JSON.parse_string(airfield.levels_json())
		plane_levels = pl if pl is Array else []
	if ClassDB.class_exists("NnsimRobotLab"):
		robotlab = ClassDB.instantiate("NnsimRobotLab")
		robotlab.set_content_dir(content_dir)
		var rl = JSON.parse_string(robotlab.levels_json())
		robot_levels = rl if rl is Array else []
	if ClassDB.class_exists("NnsimSpaceport"):
		spaceport = ClassDB.instantiate("NnsimSpaceport")
		spaceport.set_content_dir(content_dir)
		var sl = JSON.parse_string(spaceport.levels_json())
		space_levels = sl if sl is Array else []
	_load_progress()
	var start: String = opts.get("screen", "map")
	var lvl_opt := String(opts.get("level", ""))
	if String(opts.get("academy", "")) == "ucus" or lvl_opt.begins_with("ucus_"):
		academy = "ucus"
	elif String(opts.get("academy", "")) == "ucak" or lvl_opt.begins_with("ucak_"):
		academy = "ucak"
	elif String(opts.get("academy", "")) == "robot" or lvl_opt.begins_with("robot_"):
		academy = "robot"
	elif String(opts.get("academy", "")) == "uzay" or lvl_opt.begins_with("uzay_"):
		academy = "uzay"
	var lid: String = opts.get("level", next_level_id())
	if start != "map":
		select_level(lid)
		if opts.get("setup", "") == "solution":
			var d := level_def(lid)
			if is_space(lid):
				var serr: String = spaceport.set_setup_json(space_setup_json(d["solution"]))
				if serr != "":
					push_warning("çözüm kurulumu kullanılamadı: " + serr)
			elif is_robot(lid):
				var rerr: String = robotlab.set_setup_json(robot_setup_json(d["solution"]))
				if rerr != "":
					push_warning("çözüm kurulumu kullanılamadı: " + rerr)
			elif is_plane(lid):
				var perr: String = airfield.set_setup_json(plane_setup_json(d["solution"]))
				if perr != "":
					push_warning("çözüm kurulumu kullanılamadı: " + perr)
			elif is_flight(lid):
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
			var air := is_flight(lid) or is_plane(lid) or is_robot(lid) or is_space(lid)
			go("garage" if air else "training", {} if air else {"mode": "manual"})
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
	if opts.has("duman"):
		add_child(preload("res://academy/duman.gd").new())


func _process(delta: float) -> void:
	_elapsed += delta
	if _shot_path != "" and not _shot_done and _elapsed >= _shot_delay:
		_shot_done = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shot_path)
		get_tree().quit()


## Pencere arka plandayken kare hızı düşer (ayarlar.gd)
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Ayarlar.apply_fps(false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		Ayarlar.apply_fps(true)


## F11: tam ekran. Esc: ekranın geri düğmesi ("←" ile başlayan ilk görünür düğme) ya da ekranın
## kendi `go_back` yöntemi.
func _unhandled_input(event: InputEvent) -> void:
	var ke := event as InputEventKey
	if ke == null or not ke.pressed or ke.echo:
		return
	if ke.keycode == KEY_F11:
		Ayarlar.toggle_screen_mode()
		get_viewport().set_input_as_handled()
	elif ke.keycode == KEY_ESCAPE and current != null:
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


## Ekrana geçer. Her ekran `app` alanını ve `open(args)` yöntemini taşır.
func go(screen: String, args: Dictionary = {}) -> void:
	if current != null:
		current.queue_free()
	var table: Dictionary = SCREENS
	if is_flight(level_id) and FLIGHT_SCREENS.has(screen):
		table = FLIGHT_SCREENS
	elif is_plane(level_id) and PLANE_SCREENS.has(screen):
		table = PLANE_SCREENS
	elif is_robot(level_id) and ROBOT_SCREENS.has(screen):
		table = ROBOT_SCREENS
	elif is_space(level_id) and SPACE_SCREENS.has(screen):
		table = SPACE_SCREENS
	var s: Control = table[screen].new()
	s.set("app", self)
	add_child(s)
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	current = s
	s.call("open", args)
	if not quiet():
		# Yumuşak belirme: saydamdan, hafif aşağıdan
		s.modulate.a = 0.0
		s.position.y = 10.0
		var tw := s.create_tween().set_parallel(true)
		tw.tween_property(s, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "position:y", 0.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Yazı boyutu değişince: tema yeniden kurulur ve ayarlar ekranı yeni boyutla açılır
func refresh_theme() -> void:
	theme = UI.make_theme()
	go("settings")


## Hareket ve kutlama kapalı: bot, ekran görüntüsü ve başsız koşular
func quiet() -> bool:
	return opts.has("bot") or _shot_path != "" or DisplayServer.get_name() == "headless"


# ------------------------------------------------------------------ seviyeler

## Uçuş seviyelerinin adı "ucus_" ile başlar
static func is_flight(id: String) -> bool:
	return id.begins_with("ucus_")


## Uçak seviyelerinin adı "ucak_" ile başlar
static func is_plane(id: String) -> bool:
	return id.begins_with("ucak_")


## Robot seviyelerinin adı "robot_" ile başlar
static func is_robot(id: String) -> bool:
	return id.begins_with("robot_")


## Uzay Üssü seviyelerinin adı "uzay_" ile başlar
static func is_space(id: String) -> bool:
	return id.begins_with("uzay_")


## Seviyenin akademisi: "surus", "ucus", "ucak", "robot" ya da "uzay"
static func academy_of(id: String) -> String:
	if is_flight(id):
		return "ucus"
	if is_plane(id):
		return "ucak"
	if is_robot(id):
		return "robot"
	if is_space(id):
		return "uzay"
	return "surus"


## Seviyenin çekirdeği: uçuşta NnsimHangar, uçakta NnsimAirfield, robotta NnsimRobotLab, uzayda
## NnsimSpaceport, sürüşte NnsimAcademy
func core_for(id: String):
	if is_flight(id):
		return hangar
	if is_plane(id):
		return airfield
	if is_robot(id):
		return robotlab
	if is_space(id):
		return spaceport
	return acad


## Bir akademinin seviyeleri ("" ise haritada açık olan)
func academy_levels(which: String = "") -> Array:
	var a := which if which != "" else academy
	if a == "ucus":
		return flight_levels
	if a == "ucak":
		return plane_levels
	if a == "robot":
		return robot_levels
	if a == "uzay":
		return space_levels
	return levels


func _list_of(id: String) -> Array:
	return academy_levels(academy_of(id))


## Uçuş garajının kurulumunu çekirdeğe gidecek JSON'a çevirir (JSON'dan gelen sayılar ondalıklıdır)
static func flight_setup_json(setup: Dictionary) -> String:
	var s := setup.duplicate(true)
	s["rays"] = int(s.get("rays", 0))
	s["ray_range_m"] = float(s.get("ray_range_m", 10.0))
	s["brain"]["layers"] = int(s["brain"]["layers"])
	s["brain"]["neurons"] = int(s["brain"]["neurons"])
	s["drones"] = int(s.get("drones", 64))
	s["forests"] = int(s.get("forests", 0))
	s["wind_training"] = bool(s.get("wind_training", false))
	if not s.has("params") or not s["params"] is Dictionary:
		s["params"] = {}
	return JSON.stringify(s)


## Uçak garajının kurulumunu çekirdeğe gidecek JSON'a çevirir (NnsimAirfield'in PlaneSetup'ı)
static func plane_setup_json(setup: Dictionary) -> String:
	var s := setup.duplicate(true)
	s["brain"]["layers"] = int(s["brain"]["layers"])
	s["brain"]["neurons"] = int(s["brain"]["neurons"])
	s["planes"] = int(s.get("planes", 64))
	s["learning"] = String(s.get("learning", "orta"))
	s["exploration"] = String(s.get("exploration", "orta"))
	s["curriculum"] = clampf(float(s.get("curriculum", 0.0)), 0.0, 1.0)
	s["wind_training"] = bool(s.get("wind_training", false))
	s["variety"] = bool(s.get("variety", true))
	if s.has("starts"):
		s["starts"] = (s["starts"] as Array).map(func(x) -> float: return float(x))
	if not s.has("params") or not s["params"] is Dictionary:
		s["params"] = {}
	return JSON.stringify(s)


## Robot garajının kurulumunu çekirdeğe gidecek JSON'a çevirir (NnsimRobotLab'ın RobotSetup'ı)
static func robot_setup_json(setup: Dictionary) -> String:
	var s := setup.duplicate(true)
	s["brain"]["layers"] = int(s["brain"]["layers"])
	s["brain"]["neurons"] = int(s["brain"]["neurons"])
	s["robots"] = int(s.get("robots", 64))
	for k in ["learning", "exploration"]:
		s[k] = String(s.get(k, "orta"))
	s["horizon"] = String(s.get("horizon", "uzun"))
	s["motors"] = String(s.get("motors", "guclu"))
	for k in ["end_on_fall", "imu", "joint_speed"]:
		s[k] = bool(s.get(k, true))
	for k in ["terrain_training", "push_training", "payload_training", "scanner", "compass"]:
		s[k] = bool(s.get(k, false))
	if not s.has("params") or not s["params"] is Dictionary:
		s["params"] = {}
	return JSON.stringify(s)


## Uzay garajının kurulumunu çekirdeğe gidecek JSON'a çevirir (NnsimSpaceport'un SpaceSetup'ı)
static func space_setup_json(setup: Dictionary) -> String:
	var s := setup.duplicate(true)
	s["brain"]["layers"] = int(s["brain"]["layers"])
	s["brain"]["neurons"] = int(s["brain"]["neurons"])
	s["rockets"] = int(s.get("rockets", 32))
	s["learning"] = String(s.get("learning", "orta"))
	s["exploration"] = String(s.get("exploration", "orta"))
	s["horizon"] = String(s.get("horizon", "uzun"))
	s["control"] = String(s.get("control", "bilgisayar"))
	s["velocity_sensor"] = bool(s.get("velocity_sensor", true))
	s["gravity_sensor"] = bool(s.get("gravity_sensor", false))
	s["planets"] = String(s.get("planets", ""))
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


## Akademinin yıldızları; isteğe bağlı "Ödülü Sen Yaz" seviyeleri (free_garage) sayılmaz
func total_stars(which: String = "surus") -> int:
	var t := 0
	for l in academy_levels(which):
		if not bool(l["def"].get("free_garage", false)):
			t += stars_of(l["def"]["id"])
	return t


## Akademinin en çok yıldızı (isteğe bağlı seviyeler hariç)
func max_stars(which: String = "surus") -> int:
	var n := 0
	for l in academy_levels(which):
		if not bool(l["def"].get("free_garage", false)):
			n += 3
	return n


## "Ödülü Sen Yaz" seviyesi (`free_garage`): isteğe bağlı, akademiyi bitirmek için gerekmez; ilk eğitim
## kilidi ve tahmin sorusu yok, garajın kod paneli açık
func is_optional(id: String) -> bool:
	return bool(level_def(id).get("free_garage", false))


## Kendinden önceki seviyeden yıldız alınmışsa açık. İsteğe bağlı seviye arada sayılmaz: ondan sonraki
## seviyeyi, ondan önceki zorunlu seviye açar.
func unlocked(id: String) -> bool:
	if unlock_all:
		return true
	var list := _list_of(id)
	var i := level_index(id) - 1
	while i >= 0 and is_optional(list[i]["def"]["id"]):
		i -= 1
	return i < 0 or stars_of(list[i]["def"]["id"]) > 0


## Sıradaki seviye: açık olup yıldızı olmayan ilk seviye; önce zorunlular, sonra isteğe bağlı olan
## (hepsi bittiyse sonuncusu). `which`: akademi ("" ise haritada açık olan)
func next_level_id(which: String = "") -> String:
	var list := academy_levels(which)
	for optional in [false, true]:
		for l in list:
			var id: String = l["def"]["id"]
			if is_optional(id) == optional and unlocked(id) and stars_of(id) == 0:
				return id
	return list[list.size() - 1]["def"]["id"] if list.size() > 0 else ""


func next_after(id: String) -> String:
	var list := _list_of(id)
	var i := level_index(id)
	if i >= 0 and i + 1 < list.size():
		return list[i + 1]["def"]["id"]
	return ""


## Seviyeyi çekirdeğe yükler; oyuncunun son garaj kurulumu varsa onu geri koyar (ilk eğitimde koymaz:
## hazır kurulum eğitilir).
func select_level(id: String) -> void:
	if id == "":
		return
	level_id = id
	var saved = progress.get(id, {}).get("setup", null)
	if first_training(id):
		saved = null
	if is_space(id):
		academy = "uzay"
		spaceport.load_level(id)
		if saved is Dictionary:
			var serr: String = spaceport.set_setup_json(space_setup_json(saved))
			if serr != "":
				push_warning("kaydedilmiş kurulum kullanılamadı: " + serr)
		return
	if is_robot(id):
		academy = "robot"
		robotlab.load_level(id)
		if saved is Dictionary:
			var rerr: String = robotlab.set_setup_json(robot_setup_json(saved))
			if rerr != "":
				push_warning("kaydedilmiş kurulum kullanılamadı: " + rerr)
		return
	if is_plane(id):
		academy = "ucak"
		airfield.load_level(id)
		if saved is Dictionary:
			var perr: String = airfield.set_setup_json(plane_setup_json(saved))
			if perr != "":
				push_warning("kaydedilmiş kurulum kullanılamadı: " + perr)
		return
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


# ------------------------------------------------------------------ önce keşif

## İlk eğitim olduğu gibi: seviye hiç sınanmadıysa ve geçilmediyse garaj kilitli, hazır kurulum eğitilir.
## --setup=solution ve --unlock-all kilidi açar (bot oynarken --unlock-all açmaz: bot kilidi kendisi
## aşar, önce hazır kurulumu eğitir).
func first_training(id: String) -> bool:
	if String(opts.get("setup", "")) == "solution":
		return false
	# "Ödülü Sen Yaz" seviyesi (free_garage): kilit yok, garaj baştan açık
	if is_optional(id):
		return false
	if unlock_all and not opts.has("bot"):
		return false
	var p: Dictionary = progress.get(id, {})
	return int(p.get("stars", 0)) == 0 and int(p.get("exams", 0)) == 0


## Seviyede yapılan sınav sayısı
func exams_of(id: String) -> int:
	return int(progress.get(id, {}).get("exams", 0))


## Seviyede üç yıldıza ulaşmayan sınav sayısı
func misses_of(id: String) -> int:
	return int(progress.get(id, {}).get("misses", 0))


## Sonuç ekranındaki ipucunun kademesi: 1 gözlem, 2 soru, 3 çözüm (üç yıldıza ulaşmayan sınavların
## sayısı; "İpucunun devamını göster" ile açılan daha yüksekse o)
func hint_tier(id: String) -> int:
	return clampi(maxi(misses_of(id), int(hint_reveal.get(id, 0))), 1, 3)


func reveal_hint(id: String, tier: int) -> void:
	hint_reveal[id] = maxi(int(hint_reveal.get(id, 0)), tier)


## Brifingdeki tahmin (seçeneğin dizini; yoksa −1)
func prediction_of(id: String) -> int:
	var k = progress.get(id, {}).get("prediction", null)
	return int(k) if k != null else -1


func record_prediction(id: String, k: int) -> void:
	var p: Dictionary = progress.get(id, {})
	p["prediction"] = k
	progress[id] = p
	_save_progress()


## Tahminin cevabı ve açıklaması açık mı: ilk sınavdan sonra (ya da seviye geçildiyse)
func prediction_revealed(id: String) -> bool:
	return exams_of(id) >= 1 or stars_of(id) >= 1


func remember_setup(setup: Dictionary) -> void:
	var p: Dictionary = progress.get(level_id, {})
	p["setup"] = setup
	progress[level_id] = p
	_save_progress()


## Her eğitim denemesi farklı tohumla başlar (aynı deneme numarası aynı sonucu verir). İlk denemenin
## tohumunu seviye seçebilir (`first_seed`): ilk eğitim, seviyenin anlattığı davranışı göstersin.
func attempt_seed(id: String) -> int:
	var p: Dictionary = progress.get(id, {})
	var n := int(p.get("attempts", 0)) + 1
	p["attempts"] = n
	progress[id] = p
	_save_progress()
	return n + int(level_def(id).get("first_seed", 1)) - 1


func record_result(id: String, res: Dictionary) -> void:
	var p: Dictionary = progress.get(id, {})
	var stars := int(res.get("stars", 0))
	p["stars"] = maxi(int(p.get("stars", 0)), stars)
	# Sınav sayısı (ilk eğitim kilidi, "Tahminin" kartı) ve üç yıldıza ulaşmayanlar (ipucu kademesi)
	p["exams"] = int(p.get("exams", 0)) + 1
	if stars < 3:
		p["misses"] = int(p.get("misses", 0)) + 1
	hint_reveal.erase(id)
	var lap = res.get("report", {}).get("main", {}).get("lap_time", null)
	if lap != null:
		var best = p.get("best_lap", null)
		p["best_lap"] = float(lap) if best == null else minf(float(best), float(lap))
	# Uçuş ve uçak: parkuru ya da rotayı bitirme süresi
	var ev = res.get("eval", null)
	if ev is Dictionary and String(ev.get("end", "")) == "finished":
		var bt = p.get("best_time", null)
		p["best_time"] = float(ev["time_s"]) if bt == null else minf(float(bt), float(ev["time_s"]))
	# Uçak: pistte durduysa en yumuşak teker koyma (alçalma hızı, m/s)
	if ev is Dictionary and String(ev.get("end", "")) == "landed" and ev.get("touchdown_sink", null) != null:
		var bs = p.get("best_sink", null)
		p["best_sink"] = float(ev["touchdown_sink"]) if bs == null else minf(float(bs), float(ev["touchdown_sink"]))
	# Uzay: iniş alanına en yumuşak iniş (değme hızı, m/s)
	if is_space(id) and ev is Dictionary and String(ev.get("end", "")) == "landed" and bool(ev.get("on_pad", false)):
		var bt2 = p.get("best_touchdown", null)
		var ts := float(ev.get("touchdown_speed", 99.0))
		p["best_touchdown"] = ts if bt2 == null else minf(float(bt2), ts)
	# Robot: düşmeden en uzun yürüyüş (m)
	if is_robot(id) and ev is Dictionary and String(ev.get("end", "")) == "timeout":
		var bd = p.get("best_distance", null)
		p["best_distance"] = float(ev["distance"]) if bd == null else maxf(float(bd), float(ev["distance"]))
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
