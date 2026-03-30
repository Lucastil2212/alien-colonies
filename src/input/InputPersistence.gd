extends RefCounted
class_name InputPersistence

const SAVE_PATH := "user://input_map.cfg"

static var REMAPPABLE := [
	"cam_left", "cam_right", "cam_up", "cam_down",
	"cam_zoom_in", "cam_zoom_out", "place_route", "toggle_heatmap"
]


static func load_from_disk() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return
	for action in REMAPPABLE:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var evs: Array = InputMap.action_get_events(action)
		for e in evs:
			InputMap.action_erase_event(action, e)
		var n: int = int(cf.get_value(action, "n", 0))
		for i in range(n):
			var code: int = int(cf.get_value(action, str(i), 0))
			if code == 0:
				continue
			var k := InputEventKey.new()
			k.physical_keycode = code as Key
			InputMap.action_add_event(action, k)


static func save_to_disk() -> void:
	var cf := ConfigFile.new()
	for action in REMAPPABLE:
		if not InputMap.has_action(action):
			continue
		var evs: Array = InputMap.action_get_events(action)
		var keys: Array[int] = []
		for e in evs:
			if e is InputEventKey:
				keys.append(int((e as InputEventKey).physical_keycode))
		cf.set_value(action, "n", keys.size())
		for i in range(keys.size()):
			cf.set_value(action, str(i), keys[i])
	cf.save(SAVE_PATH)
