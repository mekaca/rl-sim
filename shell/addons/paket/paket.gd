@tool
extends EditorPlugin
## Paketleyiciyi (paketleyici.gd) Godot'un dışa aktarmasına tanıtır. Düzenleyicide başka işi yoktur.

const Paketleyici := preload("res://addons/paket/paketleyici.gd")

var _paketleyici: EditorExportPlugin


func _enter_tree() -> void:
	_paketleyici = Paketleyici.new()
	add_export_plugin(_paketleyici)


func _exit_tree() -> void:
	remove_export_plugin(_paketleyici)
	_paketleyici = null
