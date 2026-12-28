extends Node

## Keep the last active input across chapters. A connected but idle controller
## should never take the prompts back from the keyboard.
signal changed
signal lost
var active := false
var _device := -1


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	# Some platforms only supply keyboard shortcuts for these two UI actions.
	InputMap.add_action(&"blood_path")
	var shortcut := InputEventKey.new()
	shortcut.physical_keycode = KEY_O
	InputMap.action_add_event(&"blood_path", shortcut)
	_menu_button(&"blood_path", JOY_BUTTON_BACK)
	_menu_button(&"ui_accept", JOY_BUTTON_A)
	_menu_button(&"ui_cancel", JOY_BUTTON_B)
	Input.joy_connection_changed.connect(_connection)
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		_select(pads[0])


func _menu_button(action: StringName, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.device = -1
	event.button_index = button
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		_select(event.device)
	elif event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		if absf(event.axis_value) > 0.32:
			_select(event.device)
	elif active and (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch):
		if event.pressed:
			_select(-1)


func _select(device: int) -> void:
	_device = device
	if active == (device >= 0):
		return
	active = device >= 0
	changed.emit()


func _connection(device: int, connected: bool) -> void:
	if not connected and _device == device:
		_select(-1)
		lost.emit()
