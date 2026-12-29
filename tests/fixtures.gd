extends SceneTree

const Ornament := preload("res://scripts/wing_ornament.gd")
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var book := root.get_node("CastleSave")
	change_scene_to_file(book.level_path(7))
	await scene_changed
	var room := current_scene
	room._saved_wave = room.Trial.PATTERNS[7].size()
	for enemy in room.get_node("Enemies").get_children():
		enemy.queue_free()
	var hero := room.get_node("Vampire")
	await _strike_bells(room, hero, 7)
	var lamp := room.get_node("Decor/Lantern456")
	var rest: Vector2 = lamp.position
	var pin := Vector2(0, lamp.support)
	var pivot: Vector2 = lamp.to_global(pin)
	lamp.on_sword(rest, 1, 100)
	await _frames(13)
	_expect(lamp.position.x > rest.x + 10 and lamp.to_global(pin).distance_to(pivot) < 0.1, "Detached chain")
	await _frames(330)
	_expect(lamp.position.distance_to(rest) < 0.25, "No damping")
	lamp.on_sword(rest, -1, 101)
	await _frames(11)
	_expect(lamp.position.x < rest.x - 10, "Direction")
	book.set_option("motion", false)
	await _frames(5)
	_expect(lamp.position == rest and lamp.rotation == 0, "Reduced motion")
	book.set_option("motion", true)
	change_scene_to_file(book.level_path(15))
	await scene_changed
	room = current_scene
	hero = room.get_node("Vampire")
	hero.training_guard = true
	for enemy in room.get_node("Enemies").get_children():
		if enemy != room.guardian:
			enemy.queue_free()
	await _strike_bells(room, hero, 5)
	if not failed:
		print("Fixtures passed: twelve jump strikes, one impact per swing, fixed pin, damping and reduced motion.")
	quit(1 if failed else 0)


func _strike_bells(room: Node, hero: Node, expected: int) -> void:
	var count := 0
	for bell in room.get_node("Decor").get_children():
		if not bell is Ornament or bell.kind != Ornament.Kind.BELL:
			continue
		count += 1
		hero.position = bell.position + Vector2(-29, 154)
		hero.velocity = Vector2.ZERO
		await _frames(8)
		_expect(hero.is_on_floor(), "No ground under " + str(bell.name))
		Input.action_press("jump")
		await _frames(13)
		Input.action_press("attack")
		await _frames(2)
		Input.action_release("attack")
		await _frames(9)
		Input.action_release("jump")
		var body = bell._pendulum
		_expect(body.angle < -0.07 and body.last_swing == hero.swing_number, "Unreachable " + str(bell.name))
		var velocity: float = body.speed
		bell.on_sword(bell.global_position + Vector2(0, 40), -1, hero.swing_number)
		_expect(velocity == body.speed, "Double contact")
		await _frames(30)
	_expect(count == expected, "Missing bells in " + room.level_title)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
