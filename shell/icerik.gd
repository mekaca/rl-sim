extends RefCounted
## Seviyelerin, ödül kartlarının ve pistlerin klasörü (content/). Rust çekirdeği bu dosyaları Godot'un
## paketinden değil, gerçek bir klasörden okur; yeri kaynak koddan çalışırken ve hazır pakette farklıdır.


static func klasor() -> String:
	# Kaynak koddan (Godot düzenleyicisinin programıyla): depo kökündeki content/
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://").path_join("../content")
	# Hazır pakette oyunun yanında; Mac'te uygulamanın içinde (addons/paket/paketleyici.gd koyar)
	var oyun := OS.get_executable_path().get_base_dir()
	return oyun.path_join("../Resources/content" if OS.has_feature("macos") else "content").simplify_path()
