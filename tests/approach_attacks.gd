extends SceneTree

const Surge := preload("res://scripts/approach_attack.gd")
const Player := preload("res://scripts/player.gd")
const CHAPTERS := [2, 12, 13, 14, 5]
const EXPECTED := [22, 19, 21, 24, 24]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.get_node("CastleClock").process_mode = Node.PROCESS_MODE_DISABLED
	for i in CHAPTERS.size():
		if not await _check_attack(i):
			return
	print("Approach attacks passed: five warnings, pause, matching lanes, one hit, damage and stair height.")
	quit()


func _check_attack(index: int) -> bool:
	var chapter: int = CHAPTERS[index]
	change_scene_to_file(root.get_node("CastleSave").level_path(chapter))
	await scene_changed
	var room := current_scene
	var hero: Player = room.player
	var boss = room.boss
	var wave: Surge = boss.wave
	match chapter:
		2: hero.position = boss.position - Vector2(137, 0)
		5: hero.position = Vector2(1652, 524)
		_: hero.position = room._gate
	for frame in 540:
		await physics_frame
		if wave.visible:
			break
	if not _expect(wave.visible and wave.kind == index and wave.time < -0.46,
			"The first approach attack has a readable warning"):
		return false
	var start := wave.time
	paused = true
	await _frames(20)
	paused = false
	if not _expect(is_equal_approx(start, wave.time), "Pause freezes the warning"):
		return false
	var dx := -137.0 if chapter == 2 else -117.0 if chapter == 5 else 87.0
	var y := wave._floor(dx)
	if chapter == 5:
		var step: Dictionary = boss._terrain_ray(wave.global_position + Vector2(dx, -100),
				wave.global_position + Vector2(dx, 105))
		if not _expect(not step.is_empty() and y > 6 and absf(step.position.y - wave.global_position.y - y) < 2,
				"Fire descends the actual staircase"):
			return false
	hero.global_position = wave.global_position + Vector2(dx, y)
	var before := hero.health
	while wave.visible and wave.time < -0.025:
		await physics_frame
	if not _expect(hero.health == before, "The preview itself is harmless"):
		return false
	var contacts := 0
	var hp := before
	for frame in 52:
		await physics_frame
		if hero.health < hp:
			contacts += 1
			var radius := 52 if wave.kind == Surge.Kind.THORNS else 18
			if not _expect(absf(absf(dx) - wave._front()) <= radius and wave.time >= 0,
					"Contact is on the drawn attack"):
				return false
			hp = hero.health
	return _expect(contacts == 1 and not wave.visible and before - hp == EXPECTED[index],
			"One impact per crossing (%d received)" % (before - hp))


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", current_scene.name, " ", message)
		quit(1)
	return condition
