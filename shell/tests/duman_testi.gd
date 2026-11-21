extends SceneTree
## Başsız duman testi: oyunu komut satırındaki seçeneklerle açar, eğitimin ilerlediğini denetler ve
## kapanır. CI'da (Windows) ve elle, kurulumun çalıştığını görmek için:
##   godot --headless --path shell --script res://tests/duman_testi.gd -- --no-save --screen=training --level=akademi_06 --setup=solution --warmup=3
##   godot --headless --path shell --script res://tests/duman_testi.gd -- --no-save --screen=training --level=ucus_03 --setup=solution --warmup=3
##   godot --headless --path shell --script res://tests/duman_testi.gd -- --no-save --screen=training --level=ucak_02 --setup=solution --warmup=3
##   godot --headless --path shell --script res://tests/duman_testi.gd -- --no-save --screen=training --level=robot_01 --setup=solution --warmup=3
##   godot --headless --path shell --script res://tests/duman_testi.gd -- --no-save --screen=training --level=uzay_01 --setup=solution --warmup=3
## Seviye adı "ucus_" ile başlıyorsa Uçuş Akademisi (NnsimHangar), "ucak_" ile başlıyorsa Uçak
## Akademisi (NnsimAirfield), "robot_" ile başlıyorsa Robot Laboratuvarı (NnsimRobotLab), "uzay_"
## ile başlıyorsa Uzay Üssü (NnsimSpaceport) denenir; dördünde de nesil yerine tur sayılır.
## Çıkış kodu 0: eklenti yüklendi, seviye açıldı, en az HEDEF nesil (ya da tur) bitti. 1: sorun var
## (ayrıntı günlükte).

const HEDEF := 3
const SURE_SN := 300.0

var app: Node
var gecen := 0.0
var ucus := false
var ucak := false
var robot := false
var uzay := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--level=") and a.substr(8).begins_with("ucus_"):
			ucus = true
		if a.begins_with("--level=") and a.substr(8).begins_with("ucak_"):
			ucak = true
		if a.begins_with("--level=") and a.substr(8).begins_with("robot_"):
			robot = true
		if a.begins_with("--level=") and a.substr(8).begins_with("uzay_"):
			uzay = true
	var sinif := "NnsimHangar" if ucus else ("NnsimAirfield" if ucak else ("NnsimRobotLab" if robot else ("NnsimSpaceport" if uzay else "NnsimAcademy")))
	if not ClassDB.class_exists(sinif):
		printerr("duman testi: %s sınıfı yok; Rust eklentisi yüklenmedi (derlendi mi, --import yapıldı mı?)" % sinif)
		quit(1)
		return
	var scene: PackedScene = load("res://academy/academy.tscn")
	if scene == null:
		printerr("duman testi: academy.tscn yüklenemedi")
		quit(1)
		return
	app = scene.instantiate()
	root.add_child(app)


func _process(delta: float) -> bool:
	if app == null:
		return true
	gecen += delta
	var core = app.get("hangar") if ucus else (app.get("airfield") if ucak else (app.get("robotlab") if robot else (app.get("spaceport") if uzay else app.get("acad"))))
	var gen := int(core.generation()) if core != null else 0
	var birim := "tur" if ucus or ucak or robot or uzay else "nesil"
	if gen >= HEDEF:
		var hist = JSON.parse_string(core.history_json())
		var son = hist[-1] if hist is Array and not hist.is_empty() else {}
		print("duman testi tamam: %s, %d %s, %.1f sn; son %s: %s" % [app.get("level_id"), gen, birim, gecen, birim, JSON.stringify(son).left(300)])
		quit(0)
	elif gecen > SURE_SN:
		printerr("duman testi: %.0f sn içinde %d %s bitmedi (biten: %d)" % [gecen, HEDEF, birim, gen])
		quit(1)
	return false
