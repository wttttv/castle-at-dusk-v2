extends SceneTree

const Ferry := preload("res://scripts/sky_ferry.gd")
const Player := preload("res://scripts/player.gd")
var car: Ferry
var hero: Player
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for stop in ["end", "early", "fall"]:
		root.get_node("CastleSave").set_option("motion", stop != "early")
		change_scene_to_file("res://scenes/levels/10_storm_roofs.tscn")
		await scene_changed
		hero = current_scene.player
		car = current_scene.get_node("SkyFerry")
		for enemy in current_scene.get_node("Enemies").get_children():
			enemy.queue_free()
		hero.position = Vector2(1220, 416)
		await _frames(35)
		_check(hero.is_on_floor() and car.state == Ferry.State.READY and not car.aboard(), "Walk underneath")
		var ground := hero.position
		Input.action_press("jump")
		await _frames(22)
		Input.action_release("jump")
		await _frames(43)
		_check(car.aboard() and car.state == Ferry.State.ACROSS, "Jump through deck and board")
		await _frames(97)
		_check(hero.position.x > 1530 and hero.position.distance_to(car.deck.position) < 30 and
			car.aboard() and hero._last_safe_ground.distance_to(ground) < 1.0, "Stay with lift without moving safe stone")
		if failed:
			break
		match stop:
			"end":
				await _frames(208)
				_check(car.state == Ferry.State.DOCKED and car.aboard() and
					absf(hero.position.x - Ferry.EAST.x) < 29, "Wait for rider to leave")
				Input.action_press("move_right")
				await _frames(38)
				Input.action_release("move_right")
				await _frames(37)
				_check(hero.position.x > 2400 and hero.is_on_floor() and absf(hero.position.y - 458) < 2,
					"Step off onto the east roof")
			"early":
				Input.action_press("jump")
				await _frames(23)
				Input.action_release("jump")
				await _frames(54)
				_check(hero.position.y > 408 and hero.is_on_floor() and not car.aboard(),
					"Early jump rejoins the lower route")
			"fall":
				for tick in 180:
					if hero.position.x >= 2096:
						break
					await physics_frame
				var health := hero.health
				Input.action_press("jump")
				await _frames(21)
				Input.action_release("jump")
				await _frames(148)
				_check(health - hero.health == 15 and hero.position.distance_to(ground) < 3 and
					hero.is_on_floor(), "Jump above the chasm and return to fixed roof")
		await _frames(510)
		_check(car.state == Ferry.State.READY and car.deck.position == Ferry.WEST, "Return to west station")
		if failed:
			break
	if not failed:
		print("Sky ferry passed: one-way boarding, both stops, early dismount, safe stone, automatic return and reduced motion.")
	quit(1 if failed else 0)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(value: bool, detail: String) -> void:
	if not value:
		printerr("FAIL: ", detail, " hero ", hero.position, " car ", car.deck.position, " state ", car.state)
		failed = true
