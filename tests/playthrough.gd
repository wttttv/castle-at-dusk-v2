extends SceneTree

const Wings := preload("res://tests/wing_routes.gd")
const WingPilot := preload("res://tests/support/wing_driver.gd")
const ROUTE := [1, 2, 12, 6, 7, 3, 13, 8, 9, 4, 14, 10, 11, 5]
const BASEMENT := "res://scenes/levels/01_basement.tscn"
const JUMPS := {
	1: [252.0, 393.0, 514.0, 815.0, 933.0, 1059.0, 1189.0, 1750.0, 1917.0, 2065.0],
	2: [797.0, 1007.0, 2125.0, 2332.0],
	3: [971.0, 1273.0, 1591.0, 2516.0, 2730.0],
	4: [708.0, 992.0, 1250.0, 1483.0, 2175.0, 2504.0, 2865.0, 3141.0, 3533.0, 3821.0, 4092.0],
	5: [],
}

var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not _check(change_scene_to_file(BASEMENT) == OK, "Load basement"):
		return
	await scene_changed
	var basement := current_scene
	var clock := root.get_node("CastleClock")
	if not _check(basement.get_node("Windows").get_child_count() == 0, "Basement has no windows"):
		return
	await _key(KEY_T)
	if not _check(clock.get("target_night") == 0.0, "T does not change light in the basement"):
		return
	await _key(KEY_R)
	await _frames(5)
	if not _check(current_scene != basement and current_scene.scene_file_path == BASEMENT, "R restarts the current level"):
		return
	# A missed jump costs HP and returns to the ledge in the same live scene.
	basement = current_scene
	_clear_route(basement)
	var vampire := basement.get_node("Vampire") as CharacterBody2D
	var health_before_fall: int = vampire.get("health")
	Input.action_press(&"move_right")
	for _frame in range(180):
		await physics_frame
		if vampire.get("health") < health_before_fall:
			break
	Input.action_release(&"move_right")
	await _frames(5)
	var after_fall: Vector2 = current_scene.get_node("Vampire").position
	if not _check(current_scene == basement and vampire.get("health") == health_before_fall - 15
			and after_fall.x > 200.0 and after_fall.x < 265.0 and after_fall.y < 962.0,
		"Recover when falling off the route (position %s)" % after_fall):
		return
	await _key(KEY_R)
	await _frames(5)

	for chapter in ROUTE:
		var level := current_scene
		_clear_route(level)
		if not _check(level.get("chapter") == chapter, "Open chapter %d in sequence" % chapter):
			return
		if chapter == 2:
			var hint: Control = level.get_node("HUD/Pause/Shade/Center/Card/Daylight")
			if not _check(paused and hint.is_visible_in_tree(), "The daylight hint pauses the first floor after the basement"):
				return
			await _key(KEY_ENTER)
			await _frames(2)
			if not _check(not paused and not hint.is_visible_in_tree(), "Enter closes the daylight hint and resumes play"):
				return
		if not await _check_lanterns(level):
			return
		if level.get("has_windows") and not await _check_windows(level, clock):
			return
		var title: String = level.get("level_title")
		if not await _cross_level(level, chapter):
			return
		print("Passed chapter %d: %s" % [chapter, title])

	if not _check(current_scene.get_node("HUD/Finish").visible, "The throne shows the finish panel"):
		return
	await _key(KEY_ENTER)
	await _frames(5)
	if not _check(current_scene.scene_file_path == BASEMENT, "Enter returns to the basement"):
		return
	print("Castle playthrough passed: all fourteen levels, lanterns, windows, restart and ending.")
	quit(0)


func _cross_wing(level: Node, chapter: int) -> bool:
	var pilot := WingPilot.new()
	for i in 3600:
		await physics_frame
		if not is_instance_valid(level) or level != current_scene:
			pilot.release()
			while not current_scene:
				await process_frame
			return _check(current_scene.chapter == ROUTE[ROUTE.find(chapter) + 1]
				and pilot.step == WingPilot.Paths.MAPS[chapter].size() - 1
				and pilot.boosts == (3 if chapter == 14 else 0), "All crown platform routes end at their exit")
		if not _check(level.player._fall_reappear == 0, "Fell in wing %d at step %d" % [chapter, pilot.step]):
			return false
		pilot.drive(level, level.player)
	return _check(false, "Blocked on step %d in wing %d" % [pilot.step, chapter])


func _cross_level(level: Node, chapter: int) -> bool:
	if chapter in WingPilot.Paths.MAPS:
		return await _cross_wing(level, chapter)
	var body: CharacterBody2D = level.get_node("Vampire")
	var jumps: Array = JUMPS[chapter] if chapter in JUMPS else Wings.JUMPS[chapter]
	var next_jump := 0
	var release_frame := -1
	var last_position := body.position
	for frame in range(1900):
		await physics_frame
		if not is_instance_valid(level) or current_scene != level or level.get("finished"):
			Input.action_release(&"move_right")
			Input.action_release(&"jump")
			while current_scene == null:
				await process_frame
			if chapter != 5 and not _check(current_scene.get("chapter") == ROUTE[ROUTE.find(chapter) + 1] and next_jump == jumps.size(),
				"Chapter %d: next scene %s after %d of %d jumps (last position %s)" % [
					chapter, current_scene.name, next_jump, jumps.size(), last_position]):
				return false
			return true
		last_position = body.position
		Input.action_press(&"move_right")
		if frame == release_frame:
			Input.action_release(&"jump")
		if next_jump < jumps.size() and body.position.x >= jumps[next_jump] and body.is_on_floor():
			Input.action_press(&"jump")
			release_frame = frame + (33 if body.in_updraft else 19)
			next_jump += 1
	Input.action_release(&"move_right")
	Input.action_release(&"jump")
	return _check(false, "Stuck in chapter %d at %s (jump %d of %d)" % [chapter, body.position, next_jump, jumps.size()])


func _clear_route(level: Node) -> void:
	# The recorded jump schedule exercises the level geometry.
	if level.chapter in Wings.AREAS:
		level.set("_saved_wave", preload("res://scripts/altar_trial.gd").PATTERNS[level.chapter].size())
	for enemy in level.get_node("Enemies").get_children():
		enemy.queue_free()


func _check_windows(level: Node, clock: Node) -> bool:
	var window := level.get_node("Windows").get_child(0)
	var glow: PointLight2D
	var sky: ColorRect
	for child in window.get_children():
		if child is PointLight2D:
			glow = child
		elif child is ColorRect:
			sky = child
	if not _check(glow != null and sky != null, "Window projects light and shows an exterior"):
		return false
	var initial := float(clock.get("target_night"))
	var initial_energy := glow.energy
	await _key(KEY_T)
	if not _check(clock.get("target_night") == initial, "T does not switch time on floors with windows"):
		return false
	current_scene.elapsed = 41.95 if initial == 0 else 85.95
	await _frames(132)
	var night := float(clock.get("night"))
	var blend: float = sky.material.get_shader_parameter("night")
	var correct_energy := glow.energy < initial_energy if night == 1.0 else glow.energy > initial_energy
	return _check(night == 1.0 - initial and is_equal_approx(blend, night) and correct_energy,
		"The exterior and the light on the floor change together")


func _check_lanterns(level: Node) -> bool:
	var lights := level.get_node("Decor").find_children("Light", "PointLight2D", true, false)
	if not _check(not lights.is_empty(), "Chapter has real wall lights"):
		return false
	var lamp: PointLight2D = lights.front()
	var initial := lamp.energy
	await _frames(16)
	return _check(lamp.shadow_enabled and absf(lamp.energy - initial) > 0.005
		and level.get_node("Terrain").find_child("StoneShadow", true, false) != null,
		"Wall light flickers and geometry can cast shadows")


func _key(code: Key) -> void:
	var press := InputEventKey.new()
	press.keycode = code
	press.physical_keycode = code
	press.pressed = true
	Input.parse_input_event(press)
	await process_frame
	var release := press.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)


func _frames(count: int) -> void:
	for i in range(count):
		await physics_frame


func _check(condition: bool, message: String) -> bool:
	if not condition and not _failed:
		_failed = true
		printerr("FAIL: ", message)
		quit(1)
	return condition
