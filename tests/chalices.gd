extends SceneTree

## Start each approach on solid ground. Keep real gravity, one-way platforms and
## jumps but remove patrolling enemies to measure the pickup in isolation.
const APPROACHES := {
	12: [Vector2(2645, 508), [2684, 2836]],
	3: [Vector2(2905, 312), [3217]],
	13: [Vector2(108, 1694), []],
	9: [Vector2(746, 476), [866, 1048, 1232]],
	14: [Vector2(4540, 425), [4544, 4640]],
	5: [Vector2(104, 470), []],
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var book := root.get_node("CastleSave")
	root.get_node("CastleClock").process_mode = Node.PROCESS_MODE_DISABLED
	for chapter in APPROACHES:
		change_scene_to_file(book.level_path(chapter))
		await scene_changed
		var stage := current_scene
		for enemy in stage.get_node("Enemies").get_children():
			if enemy != stage.boss:
				enemy.queue_free()
		if chapter in [3, 12, 14]:
			stage.obstacles.clear()
		var hero := stage.player as CharacterBody2D
		var cup := stage.get_node("Chalice") as Sprite2D
		hero.position = APPROACHES[chapter][0]
		for i in 10:
			await physics_frame
		hero.blood_drinks = 5
		hero.health = 12
		var jumps: Array = APPROACHES[chapter][1]
		var takeoff := 0
		var release := -1
		Input.action_press(&"move_right")
		for tick in 230:
			await physics_frame
			if cup.frame == 8:
				break
			if tick == release:
				Input.action_release(&"jump")
			if takeoff < jumps.size() and hero.is_on_floor() and hero.position.x >= jumps[takeoff]:
				Input.action_press(&"jump")
				release = tick + 19
				takeoff += 1
		Input.action_release(&"move_right")
		Input.action_release(&"jump")
		if cup.frame != 8 or hero.health != 42 or hero.blood_drinks != 5 or takeoff != jumps.size():
			printerr("FAIL: chalice in ", chapter, ", at ", hero.position, " after ", takeoff, " jumps, ", hero.health, " HP")
			quit(1)
			return
		hero.position = cup.position
		hero.velocity = Vector2.ZERO
		for i in 20:
			await physics_frame
		if hero.health != 42:
			printerr("FAIL: used chalice twice in ", chapter)
			quit(1)
			return
	# A full bar leaves the last chalice available, then healing respects the cap.
	change_scene_to_file(book.level_path(5))
	await scene_changed
	var player := current_scene.player as CharacterBody2D
	var last := current_scene.get_node("Chalice") as Sprite2D
	player.position = last.position
	for i in 4:
		await physics_frame
	if last.frame == 8:
		printerr("FAIL: full health consumed the charge")
		quit(1)
		return
	player.take_damage(7)
	await physics_frame
	await physics_frame
	if player.health != player.max_health or last.frame != 8:
		printerr("FAIL: overheal or missing restoration")
		quit(1)
		return
	print("Chalices passed: six landings, one charge, day cap, no spending at full HP, no blood progression.")
	quit()
