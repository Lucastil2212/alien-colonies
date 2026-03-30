extends RefCounted
class_name TutorialStrings

const PATH := "res://data/strings/en.json"

static var _data: Dictionary = {}
static var _loaded: bool = false


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(PATH):
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return
	var txt := f.get_as_text()
	var j = JSON.new()
	if j.parse(txt) != OK:
		return
	if j.get_data() is Dictionary:
		_data = j.get_data()


static func get_string(key: String, fallback: String = "") -> String:
	_ensure()
	return String(_data.get(key, fallback))


static func help_bb_default() -> String:
	return get_string("help_bb", "")


static func reload() -> void:
	_loaded = false
	_data.clear()
	_ensure()
