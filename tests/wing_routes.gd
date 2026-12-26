extends SceneTree

const JUMPS := {
	6: [1250, 1516, 2302, 2512, 3610, 3920, 4116],
	7: [1150, 1330, 2230, 2420, 3420, 3620, 3994, 4184, 5020],
	8: [698, 1004, 1612, 1844, 2090, 3110, 3340, 3596, 4750, 5040],
	9: [2250, 2450, 3188, 3390, 5202],
	10: [1000, 1240, 2038, 2290, 2504, 3702, 3936, 4812, 5034, 5300],
	11: [1370, 1590, 2522, 3214, 3480, 4616, 4858],
}

const AREAS := {
	6: ["06_iron_foundry", 11, "07_bell_tower"],
	7: ["07_bell_tower", 12, "03_grand_gallery"],
	8: ["08_great_aqueduct", 13, "09_moon_chapel"],
	9: ["09_moon_chapel", 15, "04_outer_walk"],
	10: ["10_storm_roofs", 13, "11_scarlet_keep"],
	11: ["11_scarlet_keep", 16, "05_throne_room"],
}

const CHOIR := [
	866, 1048, 1232, 1628, 1878, 2250, 2450, 3188, 3390, 3524, 3684, 3880, 4388, 5202,
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.get_node("CastleClock").process_mode = Node.PROCESS_MODE_DISABLED
	var routes := AREAS.keys()
	routes.append(9) # One more pass over both balconies of the chapel.
	for i in routes.size():
		var chapter: int = routes[i]
		var take_balconies := i == routes.size() - 1
		var data: Array = AREAS[chapter]
		var path := "res://scenes/levels/%s.tscn" % data[0]
		if change_scene_to_file(path) != OK:
			_fail("Load " + path)
			return
		await scene_changed
		var level := current_scene
		var player: CharacterBody2D = level.get_node("Vampire")
		var guards := level.get_node("Enemies").get_children()
		if guards.size() != data[1] or level.get("chapter") != chapter:
			_fail("Incorrect enemy count or chapter in " + path)
			return
		var health: int = player.get("health")
		var checkpoint: Vector2 = level.get_node("CheckpointAnchor").position
		for frame in 160:
			await physics_frame
		if player.get("health") != health or not player.is_on_floor():
			_fail("Unsafe entrance in " + path)
			return
		for guard: CharacterBody2D in guards:
			if not guard.is_on_floor() or guard.position.distance_to(checkpoint) < 206.0:
				_fail("Unsafe patrol at " + str(guard.name))
				return
			guard.queue_free()

		level.set("_saved_wave", preload("res://scripts/altar_trial.gd").PATTERNS[chapter].size())
		# This pass isolates collision geometry, including the low route under the choir.
		var jumps: Array = CHOIR if take_balconies else JUMPS[chapter]
		var landings := [Vector2(1440, 374), Vector2(4200, 380)]
		var index := 0
		var release := -1
		var crossed := false
		Input.action_press(&"move_right")
		for frame in 1800:
			await physics_frame
			if not is_instance_valid(level) or level != current_scene:
				crossed = true
				break
			if player.get("_fall_reappear") > 0.0:
				_fail("Fall in chapter %d before jump %d" % [chapter, index + 1])
				return
			if take_balconies and not landings.is_empty() and player.position.distance_to(landings.front()) < 4.0:
				landings.pop_front()
			if frame == release:
				Input.action_release(&"jump")
			if index < jumps.size() and player.position.x >= jumps[index] and player.is_on_floor():
				Input.action_press(&"jump")
				release = frame + 19
				index += 1
		Input.action_release(&"jump")
		Input.action_release(&"move_right")
		if not crossed:
			_fail("Blocked at %s in %s" % [player.position, path])
			return
		while current_scene == null:
			await process_frame
		if take_balconies and not landings.is_empty():
			_fail("The upper route missed a balcony")
			return
		if index != jumps.size() or not current_scene.scene_file_path.ends_with("/%s.tscn" % data[2]):
			_fail("Unexpected exit in " + path)
			return
		print("Passed %s with %d patrols and %d jumps" % [data[0], data[1], index])
	print("Wing routes passed: six approaches and the chapel balconies.")
	quit(0)


func _fail(reason: String) -> void:
	printerr("FAIL: ", reason)
	quit(1)
