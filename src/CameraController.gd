extends Camera2D

@export var move_speed: float = 800.0
@export var zoom_step: float = 1.1
@export var min_zoom: float = 0.5
@export var max_zoom: float = 4.0

func _ready() -> void:
	_ensure_input_actions()

func _process(delta: float) -> void:
	var dir := Vector2.ZERO
	if Input.is_action_pressed("cam_right"):
		dir.x += 1.0
	if Input.is_action_pressed("cam_left"):
		dir.x -= 1.0
	if Input.is_action_pressed("cam_down"):
		dir.y += 1.0
	if Input.is_action_pressed("cam_up"):
		dir.y -= 1.0
	if dir != Vector2.ZERO:
		position += dir.normalized() * move_speed * delta

	if Input.is_action_just_pressed("cam_zoom_in"):
		var z := Vector2(zoom_step, zoom_step)
		zoom = Vector2(zoom.x / z.x, zoom.y / z.y)
	if Input.is_action_just_pressed("cam_zoom_out"):
		var z2 := Vector2(zoom_step, zoom_step)
		zoom = Vector2(zoom.x * z2.x, zoom.y * z2.y)

	zoom.x = clamp(zoom.x, min_zoom, max_zoom)
	zoom.y = clamp(zoom.y, min_zoom, max_zoom)

func _ensure_input_actions() -> void:
	InputPersistence.load_from_disk()
	var defs := [
		{"name": "cam_left", "keys": [Key.KEY_A, Key.KEY_LEFT]},
		{"name": "cam_right", "keys": [Key.KEY_D, Key.KEY_RIGHT]},
		{"name": "cam_up", "keys": [Key.KEY_W, Key.KEY_UP]},
		{"name": "cam_down", "keys": [Key.KEY_S, Key.KEY_DOWN]},
		{"name": "cam_zoom_in", "keys": [Key.KEY_Q]},
		{"name": "cam_zoom_out", "keys": [Key.KEY_E]},
	]
	for d in defs:
		var action_name: String = d["name"]
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		if InputMap.action_get_events(action_name).is_empty():
			for k in d["keys"]:
				var ev := InputEventKey.new()
				ev.physical_keycode = k
				InputMap.action_add_event(action_name, ev)

	# Waggle placement action (R)
	var route_action := "place_route"
	if not InputMap.has_action(route_action):
		InputMap.add_action(route_action)
	if InputMap.action_get_events(route_action).is_empty():
		var evr := InputEventKey.new()
		evr.physical_keycode = Key.KEY_R
		InputMap.action_add_event(route_action, evr)

	# Heatmap toggle (H)
	var heat_action := "toggle_heatmap"
	if not InputMap.has_action(heat_action):
		InputMap.add_action(heat_action)
	if InputMap.action_get_events(heat_action).is_empty():
		var evh := InputEventKey.new()
		evh.physical_keycode = Key.KEY_H
		InputMap.action_add_event(heat_action, evh)
