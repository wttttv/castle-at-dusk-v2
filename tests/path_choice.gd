extends SceneTree

const Book := preload("res://scripts/castle_save.gd")
const Pilot := preload("res://tests/playthrough.gd")
const Blood := preload("res://scripts/blood_path.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var save := root.get_node("CastleSave")
	for junction in Book.FORKS:
		for id in Book.FORKS[junction]:
			change_scene_to_file(save.level_path(junction))
			await scene_changed
			if junction == 2:
				current_scene.player.position = current_scene.get_node("CheckpointAnchor").position
				await _frames(4)
				for i in 4:
					current_scene.boss.take_damage(999, "sword")
			current_scene.player.blood_drinks = 20
			current_scene.player.buy_skill(Blood.DASH)
			var level := current_scene
			var hero = level.player
			var side: bool = id >= 15
			var target = level.side_exit if side else level.exit_area
			for enemy in level.get_node("Enemies").get_children():
				enemy.queue_free()
			var starts := {2: Vector2(3470,382), 3: Vector2(2905,312), 4: Vector2(2675,368)}
			hero.position = starts[junction]
			await _frames(3)
			var steps: Array = Pilot.SIDE_JUMPS[junction] if side else []
			if junction == 4 and not side:
				steps = Pilot.JUMPS[4].slice(6)
			# Recover from a missed ledge without dying or using an upgraded dash.
			var upper_road: bool = (junction == 4 and not side) or (junction != 4 and side)
			if upper_road:
				var backtracks := {
					2: [Vector2(4290,458), 3570, []],
					3: [Vector2(2905,576), 2440, [2496.0,2684.0]],
					4: [Vector2(3090,510), 2920, [2960.0]],
				}
				var way: Array = backtracks[junction]
				hero.position = way[0]
				await _frames(3)
				Input.action_press("move_left")
				for tick in 250:
					await physics_frame
					if hero.position.x < way[1]:
						break
				Input.action_release("move_left")
				if not _expect(hero.position.x < way[1] and hero._fall_reappear == 0, "Return to the junction"):
					return
				if junction == 4:
					steps = steps.slice(1)
				steps = way[2] + steps
			var at := 0
			var release_tick := -1
			var seen := false
			Input.action_press("move_right")
			for tick in 750:
				await physics_frame
				if level != current_scene:
					break
				if not _expect(not paused and hero._fall_reappear == 0, "Door must be reachable by walking and jumping"):
					return
				if tick == release_tick:
					Input.action_release("jump")
				if at < steps.size() and hero.is_on_floor() and hero.position.x >= steps[at]:
					Input.action_press("jump")
					release_tick = tick + (33 if hero.in_updraft else 20)
					at += 1
				if level.destination_nearby() == id and hero.position.distance_to(target.position) < 198:
					seen = true
			Input.action_release("move_right")
			Input.action_release("jump")
			if level == current_scene:
				printerr("FAIL: stuck en route to ",id," at ",hero.position, " jump ", at)
				quit(1)
				return
			while not current_scene:
				await process_frame
			if not _expect(seen and at == steps.size(), "Used selected door " + str(id)):
				return
			if not _expect(not paused and current_scene.chapter == id and save.run.chapter == id
					and current_scene.player.rank(Blood.DASH) == 1 and current_scene.crown_count() == junction - 2,
					"Travel with equipment and previous shards"):
				return
			current_scene.player.position = current_scene._gate
			await _frames(5)
			if not _expect(save.run.point == Book.Point.GUARDIAN and save.resume_run() == OK, "Save chosen guardian"):
				return
			await scene_changed
			await _frames(4)
			if not _expect(current_scene.chapter == id and current_scene.guardian.active, "Resume correct court"):
				return
			current_scene.guardian.take_damage(999, "sword")
			if not _expect(save.run.point == Book.Point.CLEARED and save.resume_run() == OK, "Save clear"):
				return
			await scene_changed
			await _frames(4)
			if not _expect(not current_scene.exit_locked() and current_scene.crown_count() == junction - 1
					and current_scene.player.blood_drinks == 23, "One shard, three drops, open exit"):
				return
			current_scene._reach_exit(current_scene.player)
			await scene_changed
			if not _expect(current_scene.chapter == 6 + (junction - 2) * 2
					and current_scene.crown_count() == junction - 1, "Branches rejoin at the right level"):
				return
	print("Path choices passed: six physical doors by movement, return paths, no menu, resume at duel and exit, preserved loadout.")
	quit(0)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", message, " in ", current_scene.name)
		quit(1)
	return condition
