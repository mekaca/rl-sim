@tool
extends EditorExportPlugin
## Oyun dışa aktarılırken (tools/paket/paketle.py) pakete Godot'un kendiliğinden almadığı iki klasörü ekler:
##  - assets/: modeller, dokular, gökyüzü, yazı tipleri. Oyun bunları içe aktarmadan, çalışırken okur;
##    klasörde bu yüzden .gdignore var ve Godot orayı atlar. Aynı adreslerle (res://assets/…) .pck
##    dosyasına girerler.
##  - content/: seviyeler, ödül kartları, pistler. Rust çekirdeği gerçek dosya ister; bu yüzden oyunun
##    yanına klasör olarak kopyalanırlar (Mac'te uygulamanın içine). Oyun yerini icerik.gd'den bilir.

const VARLIKLAR := "res://assets"


func _get_name() -> String:
	return "NN-SIM paketi"


func _export_begin(features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
	var varlik := 0
	for yol in _dosyalar(VARLIKLAR):
		var veri := FileAccess.get_file_as_bytes(yol)
		if veri.is_empty():
			push_error("paket: okunamadı ya da boş: " + yol)
			continue
		add_file(yol, veri, false)
		varlik += 1
	# Gerçek yol: "res://../content" listelenirse Godot sessizce projenin köküne döner
	var kaynak := ProjectSettings.globalize_path("res://").path_join("../content").simplify_path()
	var hedef := "Contents/Resources/content" if features.has("macos") else "content"
	var icerik := 0
	for yol in _dosyalar(kaynak):
		add_shared_object(yol, PackedStringArray(), hedef.path_join(yol.trim_prefix(kaynak + "/").get_base_dir()).trim_suffix("/"))
		icerik += 1
	print("paket: %d varlık, %d içerik dosyası eklendi" % [varlik, icerik])


## Klasördeki bütün dosyalar, alt klasörlerle; adı noktayla başlayanlar (.gdignore, .DS_Store) hariç
func _dosyalar(klasor: String) -> PackedStringArray:
	var liste := PackedStringArray()
	for ad in DirAccess.get_files_at(klasor):
		if not ad.begins_with("."):
			liste.append(klasor.path_join(ad))
	for ad in DirAccess.get_directories_at(klasor):
		if not ad.begins_with("."):
			liste.append_array(_dosyalar(klasor.path_join(ad)))
	return liste
