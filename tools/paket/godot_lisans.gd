extends SceneTree
## Godot'un ve içindeki kitaplıkların telif ve lisans metinlerini bir dosyaya yazar (lisanslar.py çağırır):
##   godot --headless --script tools/paket/godot_lisans.gd -- /yol/godot.txt


func _initialize() -> void:
	var s := PackedStringArray([Engine.get_license_text().strip_edges(), ""])
	for k in Engine.get_copyright_info():
		s.append("- " + String(k["name"]))
		for p in k["parts"]:
			for c in p["copyright"]:
				s.append("    © " + String(c))
			s.append("    Lisans: " + String(p["license"]))
	var metinler := Engine.get_license_info()
	for ad in metinler:
		s.append_array(["", "---- %s ----" % ad, "", String(metinler[ad]).strip_edges()])
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string("\n".join(s) + "\n")
	f.close()
	quit()
