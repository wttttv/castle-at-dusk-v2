extends SceneTree

const Controls := preload("res://scripts/touch_controls.gd")

var _errors := 0
var _controls: Controls


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var mouse_emulation := Input.emulate_mouse_from_touch
	change_scene_to_file("res://scenes/levels/01_basement.tscn")
	await scene_changed
	var hud := current_scene.get_node("HUD")
	_controls = hud.get_node_or_null("Touch")
	if not _controls:
		printerr("Missing HUD/Touch")
		quit(1)
		return
	await _frames(3)
	var hero := current_scene.get_node("Vampire") as CharacterBody2D
	var start := hero.position
	var camera: Camera2D = hero.get_node("Camera2D")
	_touch(0, &"move_right")
	await _frames(8)
	_expect(_controls.visible and _controls.touch_mode and hero.position.x > start.x, "Walk with first thumb")
	_expect(camera.limit_bottom > current_scene.world_size.y, "Floor visible above touch buttons")
	_expect(not Input.is_action_pressed(&"attack") and hero.get("_attack_time") < 0, "No synthetic click")
	_touch(2, &"jump")
	await _frames(5)
	_expect(hero.position.y < start.y and Input.is_action_pressed(&"move_right"), "Run and jump")
	_touch(2, &"jump", false)
	await _frames(2)
	_drag(0, &"move_left")
	await _frames(2)
	_expect(Input.is_action_pressed(&"move_left") and not Input.is_action_pressed(&"move_right"), "Slide to turn")
	_touch(2, &"move_left")
	_touch(0, &"move_left", false)
	await _frames(2)
	_expect(Input.is_action_pressed(&"move_left"), "Second finger on same button")
	_controls.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_expect(not Input.is_action_pressed(&"move_left"), "Lost focus")
	await _frames(60)
	_touch(0, &"crouch")
	await _frames(3)
	_expect(hero.get("crouching"), "Duck")
	var before_slide := hero.position.x
	_drag(0, &"move_right")
	await _frames(8)
	_expect(hero.crouching and hero.position.x > before_slide and Input.is_action_pressed(&"move_right"), "One thumb crawls right")
	_drag(0, &"move_left")
	await _frames(8)
	_expect(hero.crouching and hero.velocity.x < 0, "Reverse without standing")
	_touch(1, &"move_left")
	_drag(0, &"crouch")
	await _frames(2)
	_expect(Input.is_action_pressed(&"move_left"), "Second finger owns the same direction")
	_touch(1, &"move_left", false)
	await _frames(5)
	_expect(hero.crouching and is_zero_approx(hero.velocity.x), "Slide back to hold still")
	_drag(0, &"move_right")
	_touch(0, &"crouch", false, true)
	await _frames(2)
	_expect(not hero.crouching and not Input.is_action_pressed(&"move_right"), "Cancel releases both actions")
	_touch(0, &"feed")
	await _frames(2)
	_expect(Input.is_action_pressed(&"feed"), "Feed")
	_touch(0, &"feed", false)
	await _frames(35)
	_touch(3, &"attack")
	await _frames(3)
	_expect(hero.get("_attack_time") >= 0.0, "Sword")
	_touch(3, &"attack", false)
	await _frames(45)
	hero.set("blood_drinks", 6)
	_touch(2, &"dash")
	await _frames(2)
	_expect(hero.get("dash_cooldown_remaining") > 0, "Blood dash")
	_touch(2, &"dash", false)
	_touch(0, &"move_left")
	_touch(3, &"pause")
	await _frames(3)
	_expect(paused and not _controls.visible and not Input.is_action_pressed(&"move_left"), "Pause cancels walk")
	_expect(Input.emulate_mouse_from_touch == mouse_emulation, "Menus receive touch clicks")
	_touch(0, &"move_left", false)
	_touch(3, &"pause", false)
	var resume: Button = hud.get_node("Pause/Shade/Center/Card/Copy/Resume")
	for down in [true, false]:
		var tap := InputEventScreenTouch.new()
		tap.position = root.get_screen_transform() * resume.get_global_rect().get_center()
		tap.pressed = down
		Input.parse_input_event(tap)
		await _frames(3)
	_expect(not paused and _controls.visible, "Resume with touch")
	_touch(2, &"move_right")
	await _frames(2)
	_key(KEY_K)
	await _frames(2)
	_expect(not _controls.visible and not Input.is_action_pressed(&"move_right"), "Keyboard mode")
	_expect(camera.limit_bottom == current_scene.world_size.y, "Camera restored for keyboard")
	_touch(2, &"move_right", false)
	_touch(4, &"move_left")
	await _frames(2)
	_touch(4, &"move_left", false, true)
	await _frames(2)
	_expect(not Input.is_action_pressed(&"move_left"), "Cancelled touch")
	_touch(5, &"move_left")
	await _frames(2)
	_expect(_controls.visible, "Touch again")
	hud.get_node("Finish").show()
	_expect(not _controls.visible and not Input.is_action_pressed(&"move_left"), "Finish hides controls")
	if not _errors:
		print("Touch passed: multi-touch, drag, jump, crouch, combat, pause, focus and keyboard switching.")
	quit(1 if _errors else 0)


func _touch(index: int, action: StringName, down := true, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.canceled = canceled
	event.position = root.get_screen_transform() * Controls.CENTRES[action]
	event.pressed = down
	Input.parse_input_event(event)


func _drag(index: int, action: StringName) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = index
	drag.position = root.get_screen_transform() * Controls.CENTRES[action]
	Input.parse_input_event(drag)


func _key(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = down
		Input.parse_input_event(event)


func _frames(count: int) -> void:
	for index in range(count):
		await process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_errors += 1
		printerr("Touch failure: ", message)
