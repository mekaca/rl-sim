extends SceneTree
## Başsız duman testi: oyunu komut satırındaki seçeneklerle açar, eğitimin ilerlediğini denetler ve
## kapanır. CI'da (Windows) ve elle, kurulumun çalıştığını görmek için:
##   godot --headless --path shell --script res://tests/duman_testi.gd -- --no-save --screen=training --level=akademi_06 --setup=solution --warmup=3
## Çıkış kodu 0: eklenti yüklendi, seviye açıldı, en az HEDEF nesil bitti. 1: sorun var (ayrıntı günlükte).

const HEDEF := 3
const SURE_SN := 300.0

var app: Node
var gecen := 0.0


func _initialize() -> void:
	if not ClassDB.class_exists("NnsimAcademy"):
		printerr("duman testi: NnsimAcademy sınıfı yok; Rust eklentisi yüklenmedi (derlendi mi, --import yapıldı mı?)")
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
	var acad = app.get("acad")
	var gen := int(acad.generation()) if acad != null else 0
	if gen >= HEDEF:
		var hist = JSON.parse_string(acad.history_json())
		var son = hist[-1] if hist is Array and not hist.is_empty() else {}
		print("duman testi tamam: %s, %d nesil, %.1f sn; son nesil: %s" % [app.get("level_id"), gen, gecen, JSON.stringify(son).left(300)])
		quit(0)
	elif gecen > SURE_SN:
		printerr("duman testi: %.0f sn içinde %d nesil bitmedi (biten: %d)" % [gecen, HEDEF, gen])
		quit(1)
	return false
