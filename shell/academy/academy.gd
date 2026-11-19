extends Control
## NN-SIM Sürüş Akademisi: ekranlar arası geçiş, seviye listesi, oyuncunun ilerlemesi ve garaj
## kurulumlarının kaydı (user://akademi_ilerleme.json).
##
## Komut satırı (godot --path shell -- …):
##   --screen=map|briefing|garage|training|exam|result|manual   --level=akademi_06
##   --warmup=N (eğitim ekranında önce N nesil Hızlı ileri)   --setup=solution (hazır çözümle)
##   --unlock-all   --screenshot=/yol/resim.png   --shot-delay=4   --size=1280x720
##   --no-save (oyuncunun ilerlemesini okumaz ve yazmaz: denetim ve ekran görüntüsü koşuları için)
##   --bot=akademi_06|hepsi|hepsi-hazir --bot-shots=/klasör (oyuncu botu düğmelere basarak, ipuçlarına uyarak oynar; bot.gd)

const UI := preload("res://academy/ui.gd")
const SCREENS := {
	"map": preload("res://academy/screen_map.gd"),
	"briefing": preload("res://academy/screen_briefing.gd"),
	"garage": preload("res://academy/screen_garage.gd"),
	"training": preload("res://academy/screen_training.gd"),
	"result": preload("res://academy/screen_result.gd"),
}
const SAVE_PATH := "user://akademi_ilerleme.json"

var acad
var content_dir := ""
var levels: Array = []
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


func _ready() -> void:
	theme = UI.make_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.substr(2).split("=", true, 1)
			opts[kv[0]] = kv[1]
		elif a.begins_with("--"):
			opts[a.substr(2)] = "1"
	unlock_all = opts.has("unlock-all")
	no_save = opts.has("no-save")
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
	_load_progress()
	var start: String = opts.get("screen", "map")
	var lid: String = opts.get("level", next_level_id())
	if start != "map":
		select_level(lid)
		if opts.get("setup", "") == "solution":
			var d := level_def(lid)
			acad.set_setup_json(UI.setup_to_json(d["solution"]))
	match start:
		"training":
			if acad.start_training(attempt_seed(lid)):
				go("training", {"mode": "train", "warmup": int(opts.get("warmup", "0"))})
			else:
				go("garage")
		"exam", "result":
			acad.start_training(attempt_seed(lid))
			go("training", {"mode": "train", "warmup": int(opts.get("warmup", "5")), "then": start})
		"manual":
			go("training", {"mode": "manual"})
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
	var s: Control = SCREENS[screen].new()
	s.set("app", self)
	add_child(s)
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	current = s
	s.call("open", args)


# ------------------------------------------------------------------ seviyeler

func level_entry(id: String) -> Dictionary:
	for l in levels:
		if l["def"]["id"] == id:
			return l
	return {}


func level_def(id: String) -> Dictionary:
	var e := level_entry(id)
	return e.get("def", {})


func level_index(id: String) -> int:
	for i in levels.size():
		if levels[i]["def"]["id"] == id:
			return i
	return -1


func stars_of(id: String) -> int:
	return int(progress.get(id, {}).get("stars", 0))


func total_stars() -> int:
	var t := 0
	for l in levels:
		t += stars_of(l["def"]["id"])
	return t


func unlocked(id: String) -> bool:
	var i := level_index(id)
	if i <= 0 or unlock_all:
		return true
	return stars_of(levels[i - 1]["def"]["id"]) > 0


## Sıradaki seviye: açık olup yıldızı olmayan ilk seviye (hepsi bittiyse sonuncusu)
func next_level_id() -> String:
	for l in levels:
		var id: String = l["def"]["id"]
		if unlocked(id) and stars_of(id) == 0:
			return id
	return levels[levels.size() - 1]["def"]["id"] if levels.size() > 0 else ""


func next_after(id: String) -> String:
	var i := level_index(id)
	if i >= 0 and i + 1 < levels.size():
		return levels[i + 1]["def"]["id"]
	return ""


## Seviyeyi çekirdeğe yükler; oyuncunun son garaj kurulumu varsa onu geri koyar.
func select_level(id: String) -> void:
	if id == "":
		return
	level_id = id
	acad.load_level(id)
	var saved = progress.get(id, {}).get("setup", null)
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
