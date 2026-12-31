extends SceneTree
## Başsız duman testi: oyunu komut satırındaki seçeneklerle açar, eğitimin ilerlediğini denetler ve
## kapanır. CI'da (Windows) ve elle, kurulumun çalıştığını görmek için:
##   godot --headless --path shell --script res://tests/duman_testi.gd -- --no-save --screen=training --level=akademi_06 --setup=solution --warmup=3
##   godot --headless --path shell --script res://tests/duman_testi.gd -- --no-save --screen=training --level=ucus_03 --setup=solution --warmup=3
##   godot --headless --path shell --script res://tests/duman_testi.gd -- --no-save --screen=training --level=ucak_02 --setup=solution --warmup=3
##   godot --headless --path shell --script res://tests/duman_testi.gd -- --no-save --screen=training --level=robot_01 --setup=solution --warmup=3
##   godot --headless --path shell --script res://tests/duman_testi.gd -- --no-save --screen=training --level=uzay_01 --setup=solution --warmup=3
## Seviyenin akademisi adından bilinir; Sürüş'te nesil, öbür dördünde tur sayılır. Eğitimi izleyen ve
## oyunu kapatan kısım academy/duman.gd'dedir (hazır paket de onunla denenir).
## Çıkış kodu 0: eklenti yüklendi, seviye açıldı, en az üç nesil (ya da tur) bitti. 1: sorun var
## (ayrıntı günlükte).


func _initialize() -> void:
	for sinif in ["NnsimAcademy", "NnsimHangar", "NnsimAirfield", "NnsimRobotLab", "NnsimSpaceport"]:
		if not ClassDB.class_exists(sinif):
			printerr("duman testi: %s sınıfı yok; Rust eklentisi yüklenmedi (derlendi mi, --import yapıldı mı?)" % sinif)
			quit(1)
			return
	var scene: PackedScene = load("res://academy/academy.tscn")
	if scene == null:
		printerr("duman testi: academy.tscn yüklenemedi")
		quit(1)
		return
	var app := scene.instantiate()
	root.add_child(app)
	app.add_child(load("res://academy/duman.gd").new())
