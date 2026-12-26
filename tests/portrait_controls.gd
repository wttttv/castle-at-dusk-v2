extends SceneTree

## Virtual viewports for short phones, tablets and tall phones. Real pointer
## events go through the window transform, including pause/resume at each size.
const Screen := preload("res://scripts/castle_screen.gd")
const Controls := preload("res://scripts/touch_controls.gd")
const HEIGHTS := [984, 1024, 1152, 1363, 1510, 1662, 1844]
var _errors := 0
var _screen: Screen
var _controls: Controls


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_screen = root.get_node("CastleScreen")
	root.size_changed.disconnect(_screen._queue_resize)
	Controls._prefer_touch = true
	_screen.configure(HEIGHTS.back())
	change_scene_to_file("res://scenes/intro.tscn")
	await scene_changed
	await _frames(3)
	var intro := current_scene
	await _press(intro.get_node("Options"))
	_expect(intro.has_node("Dialog"), "Tap title settings")
	if not intro.has_node("Dialog"):
		quit(1)
		return
	await _press(intro.get_node("Dialog")._list.get_node("Back"))
	_expect(not intro.has_node("Dialog"), "Close title settings")
	intro.get_node("Start").pressed.emit()
	await scene_changed
	await _frames(5)
	var hud := current_scene.get_node("HUD")
	var hero := current_scene.get_node("Vampire") as CharacterBody2D
	_controls = hud.get_node("Touch")
	for h: int in HEIGHTS:
		_screen.configure(h)
		await _frames(4)
		_expect(_screen.portrait and _controls.visible, "Touch first")
		_expect(hero.get_node("Listener").is_current(), "Audio follows the hero")
		_expect(_screen.field.has_point(hero.get_global_transform_with_canvas().origin), "Visible spawn")
		for action in Controls.CENTRES:
			var at := _controls.centre_of(action)
			var radius := _controls._radius(action)
			_expect(_controls._hit(at) == action, "Touch zone " + action)
			_expect(at.x - radius >= 0 and at.x + radius <= 768 and at.y + radius <= h, "Fits " + action)
			if action == &"pause":
				_expect(at.y + radius <= _screen.field.position.y, "Pause above field")
			else:
				_expect(at.y - radius > _screen.field.end.y + 80, "Controls below hints")
		var pos := hero.position
		_touch(1, &"move_right")
		await _frames(4)
		_expect(hero.position.x > pos.x, "Walk")
		_touch(2, &"jump")
		await _frames(4)
		_expect(hero.position.y < pos.y, "Jump with the other thumb")
		_touch(0, &"pause")
		await _frames(3)
		_expect(paused and not Input.is_action_pressed(&"move_right"), "Pause releases both thumbs")
		await _press(hud.get_node("Pause/Shade/Center/Card/Copy/Resume"))
		_expect(not paused and _controls.visible, "Resume inside scaled panel")
		if paused:
			break
		_touch(1, &"move_left")
		await _frames(2)
		_screen.configure(Screen.BASE.y)
		await _frames(3)
		_expect(not Input.is_action_pressed(&"move_left") and _controls._fingers.is_empty(), "Turn clears touch")
		_expect(_controls.centre_of(&"jump") == Controls.CENTRES[&"jump"], "Landscape controls restored")
		var camera: Camera2D = hero.get_node("Camera2D")
		_expect(camera.offset.y == 0 and camera.limit_top == 0, "Landscape camera restored")
		await _frames(63)
	await _ending()
	if not _errors:
		print("Portrait passed: %d layouts, taps, jump, pause and rotation with held controls and ending." % HEIGHTS.size())
	quit(1 if _errors else 0)


func _ending() -> void:
	_screen.configure(HEIGHTS.back())
	change_scene_to_file("res://scenes/levels/05_throne_room.tscn")
	await scene_changed
	var level := current_scene
	level.player.position = Vector2(2320, 398)
	await _frames(35)
	level.regent.resume_phase(3)
	level.regent.take_damage(240, "sword")
	await _frames(90)
	var finish := level.get_node("HUD/Finish") as Control
	_expect(finish.visible and not level.get_node("HUD/Touch").visible, "Victory replaces the controls")
	for h: int in [1024, 984, 432, 1662]:
		_screen.configure(h)
		await _frames(3)
		var bounds := finish.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, finish.size)
		_expect(Rect2(0, 0, 768, h).encloses(bounds), "Whole ending visible")
		if _screen.portrait:
			_expect(bounds.position.y >= _screen.field.end.y, "Visible throne")
	await _press(finish.get_node("Copy/Menu"))
	_expect(current_scene != level and current_scene.has_node("Start"), "Tap the menu after rotating")


func _touch(finger: int, action: StringName) -> void:
	_event(finger, _controls.centre_of(action), true)


func _press(control: Control) -> void:
	for down in [true, false]:
		_event(0, control.get_global_transform_with_canvas() * (control.size * 0.5), down)
		await _frames(3)


func _event(finger: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = root.get_screen_transform() * point
	event.pressed = down
	Input.parse_input_event(event)


func _frames(count: int) -> void:
	for frame in count:
		await process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_errors += 1
		printerr("FAIL: ", message, " at height ", _screen.height)
