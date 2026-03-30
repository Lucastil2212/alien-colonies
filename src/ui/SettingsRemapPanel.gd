extends PanelContainer

signal panel_closed()

const _LABELS := {
	"cam_left": "Camera left",
	"cam_right": "Camera right",
	"cam_up": "Camera up",
	"cam_down": "Camera down",
	"cam_zoom_in": "Zoom in",
	"cam_zoom_out": "Zoom out",
	"place_route": "Waggle (start route)",
	"toggle_heatmap": "Heatmap cycle",
}

var _status: Label
var _remapping_action: String = ""
var _key_buttons: Dictionary = {}


func _ready() -> void:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	margin.add_child(v)

	var title := Label.new()
	title.text = TutorialStrings.get_string("settings_title", "Controls")
	title.add_theme_font_size_override("font_size", 18)
	v.add_child(title)

	_status = Label.new()
	_status.text = TutorialStrings.get_string("settings_hint", "Click a bind, then press a key.")
	v.add_child(_status)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(420, 280)
	v.add_child(scroll)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(inner)

	for action in InputPersistence.REMAPPABLE:
		var row := HBoxContainer.new()
		inner.add_child(row)
		var ln := Label.new()
		ln.text = _LABELS.get(action, action)
		ln.custom_minimum_size.x = 180
		row.add_child(ln)
		var btn := Button.new()
		btn.text = _fmt_action(action)
		btn.pressed.connect(_on_key_button_pressed.bind(action))
		row.add_child(btn)
		_key_buttons[action] = btn

	var row2 := HBoxContainer.new()
	v.add_child(row2)
	var close := Button.new()
	close.text = TutorialStrings.get_string("settings_close", "Done")
	close.pressed.connect(_on_close)
	row2.add_child(close)


func _fmt_action(action: String) -> String:
	var evs := InputMap.action_get_events(action)
	if evs.is_empty():
		return "—"
	var e: InputEvent = evs[0]
	if e is InputEventKey:
		return OS.get_keycode_string((e as InputEventKey).physical_keycode)
	return "?"


func refresh_buttons() -> void:
	for action in _key_buttons.keys():
		_key_buttons[action].text = _fmt_action(action)


func _on_key_button_pressed(action: String) -> void:
	_remapping_action = action
	_status.text = "Press a key for: %s (Esc to cancel)" % _LABELS.get(action, action)


func _on_close() -> void:
	_remapping_action = ""
	InputPersistence.save_to_disk()
	hide()
	emit_signal("panel_closed")


func _input(event: InputEvent) -> void:
	if not visible or _remapping_action.is_empty():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		accept_event()
		if event.physical_keycode == Key.KEY_ESCAPE:
			_remapping_action = ""
			_status.text = TutorialStrings.get_string("settings_hint", "Click a bind, then press a key.")
			return
		if not InputMap.has_action(_remapping_action):
			InputMap.add_action(_remapping_action)
		var to_clear: Array = InputMap.action_get_events(_remapping_action).duplicate()
		for e in to_clear:
			InputMap.action_erase_event(_remapping_action, e)
		var k := InputEventKey.new()
		k.physical_keycode = event.physical_keycode
		InputMap.action_add_event(_remapping_action, k)
		_key_buttons[_remapping_action].text = _fmt_action(_remapping_action)
		_remapping_action = ""
		_status.text = TutorialStrings.get_string("settings_hint", "Click a bind, then press a key.")
		InputPersistence.save_to_disk()
