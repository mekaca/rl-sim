extends Node
## Duman testi: açık seviyenin eğitimi ilerliyor mu diye bakar ve oyunu kapatır. Oyuna `--duman`
## seçeneğiyle eklenir; hazır paket böyle denenir (paketteki Godot dışarıdan betik çalıştırmaz).
## Kaynak koddan aynı denetimi tests/duman_testi.gd açar. Örnek:
##   NN-SIM --headless -- --no-save --screen=training --level=ucus_03 --setup=solution --warmup=3 --duman
## Çıkış kodu 0: eklenti yüklendi, seviye açıldı, en az HEDEF nesil (ya da tur) bitti. 1: sorun var
## (ayrıntı günlükte).

const HEDEF := 3
const SURE_SN := 300.0

var gecen := 0.0


func _process(delta: float) -> void:
	gecen += delta
	var app := get_parent()
	var id := String(app.level_id)
	var core = app.core_for(id)
	var biten := int(core.generation()) if core != null else 0
	var birim := "nesil" if app.academy_of(id) == "surus" else "tur"
	if biten >= HEDEF:
		var hist = JSON.parse_string(core.history_json())
		var son = hist[-1] if hist is Array and not hist.is_empty() else {}
		print("duman testi tamam: %s, %d %s, %.1f sn; son %s: %s" % [id, biten, birim, gecen, birim, JSON.stringify(son).left(300)])
		get_tree().quit(0)
		set_process(false)
	elif gecen > SURE_SN:
		printerr("duman testi: %.0f sn içinde %d %s bitmedi (biten: %d)" % [gecen, HEDEF, birim, biten])
		get_tree().quit(1)
		set_process(false)
