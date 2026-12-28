extends SceneTree

## Synthetic SDL-layout events. This checks action bindings and event routing
## without requiring a physical controller on a build server.
const TEST_DEVICE := 2


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var pad := root.get_node("CastlePad")
	change_scene_to_file("res://scenes/intro.tscn")
	await scene_changed
	var intro := current_scene
	await _button(JOY_BUTTON_DPAD_RIGHT)
	if not _expect(pad.active and intro.get_node("Options").has_focus(), "D-pad navigates to settings"):
		return
	await _button(JOY_BUTTON_A)
	if not _expect(intro.has_node("Dialog"), "A opens settings"):
		return
	await _button(JOY_BUTTON_B)
	if not _expect(not intro.has_node("Dialog") and intro.get_node("Options").has_focus(), "B closes only settings"):
		return
	await _button(JOY_BUTTON_DPAD_LEFT)
	await _button(JOY_BUTTON_A)
	await _frames(4)
	if not _expect(current_scene and current_scene != intro, "A starts the run"):
		return
	var level := current_scene
	var hud := level.get_node("HUD")
	var hero := level.player as CharacterBody2D
	if not _expect(hero.is_on_floor() and not hud._hint.visible and hud.get_node("Abilities/Attack/Key").text == "X",
			"Controller prompts and a grounded start"):
		return
	_motion(JOY_AXIS_LEFT_X, 0.18)
	await _frames(6)
	if not _expect(is_zero_approx(hero.velocity.x), "Dead zone"):
		return
	_motion(JOY_AXIS_LEFT_X, 0.68)
	await _frames(10)
	if not _expect(hero.velocity.x > 0 and hero.velocity.x < hero.SPEED, "Partial stick tilt walks"):
		return
	_motion(JOY_AXIS_LEFT_X, 0.0)
	_down(JOY_BUTTON_DPAD_RIGHT, true)
	await _frames(13)
	_down(JOY_BUTTON_DPAD_RIGHT, false)
	await _frames(12)
	if not _expect(hero.nearby_blood() and "Y" in hud._hint.text, "D-pad reaches the first drink"):
		return
	await _button(JOY_BUTTON_Y)
	await _frames(33)
	if not _expect(hero.blood_drinks == 1, "Y drinks"):
		return
	_motion(JOY_AXIS_LEFT_Y, 0.80)
	await _frames(4)
	if not _expect(hero.crouching, "Down crouches"):
		return
	_motion(JOY_AXIS_LEFT_Y, 0.0)
	await _button(JOY_BUTTON_X)
	if not _expect(not hero.crouching and hero._attack_time >= 0.0, "X strikes"):
		return
	await _frames(34)
	await _button(JOY_BUTTON_A)
	if not _expect(hero.velocity.y < 0, "A jumps"):
		return
	await _frames(47)
	hero.blood_drinks = 6
	await _button(JOY_BUTTON_RIGHT_SHOULDER)
	if not _expect(hero.dash_cooldown_remaining > 0, "RB dashes"):
		return
	await _button(JOY_BUTTON_BACK)
	if not _expect(paused and hud.has_node("Pause/Dialog"), "View opens blood techniques"):
		return
	await _button(JOY_BUTTON_B)
	if not _expect(not paused and not hud.get_node("Pause").visible, "B closes straight to combat"):
		return
	await _button(JOY_BUTTON_START)
	if not _expect(paused and "RB" in hud.get_node("Pause/Shade/Center/Card/Copy/Controls").text, "Start pauses"):
		return
	await _button(JOY_BUTTON_B)
	if not _expect(not paused, "B returns to play"):
		return
	pad._connection(TEST_DEVICE, false)
	await _frames(3)
	if not _expect(paused and not pad.active and hud.get_node("Abilities/Attack/Key").text == "ЛКМ / K",
			"Controller loss pauses play and restores keyboard prompts"):
		return
	print("Controller passed: menus, analog stick, D-pad, crouch, jump, blood, sword, dash, pause and disconnect.")
	quit()


func _button(code: JoyButton) -> void:
	for down in [true, false]:
		_down(code, down)
		await _frames(3)


func _down(code: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = TEST_DEVICE
	event.button_index = code
	event.pressed = down
	Input.parse_input_event(event)


func _motion(axis: JoyAxis, amount: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = TEST_DEVICE
	event.axis = axis
	event.axis_value = amount
	Input.parse_input_event(event)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", message)
		quit(1)
	return condition
