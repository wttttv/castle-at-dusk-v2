extends SceneTree

const Book := preload("res://scripts/castle_save.gd")
const Hazard := preload("res://scripts/seal_hazard.gd")
const Trial := preload("res://scripts/altar_trial.gd")
const Player := preload("res://scripts/player.gd")


func _initialize() -> void:
	_run.call_deferred()


func _load_trial(chapter: int, wave: int) -> Trial:
	change_scene_to_file("res://scenes/levels/" + Book.LEVELS[chapter] + ".tscn")
	await scene_changed
	current_scene._saved_wave = wave
	current_scene.player.position = current_scene.get_node("CheckpointAnchor").position
	await physics_frame
	await physics_frame
	return current_scene.trial


func _run() -> void:
	root.get_node("CastleClock").process_mode = Node.PROCESS_MODE_DISABLED
	for wave in [0, 2]:
		var trial := await _load_trial(8, wave)
		var trap := trial.danger
		var hero: Player = current_scene.player
		if not _expect(trap.kind == "tide", "Both valve rounds use the falls"):
			return
		for i in 3:
			hero.position = trial.position + Trial.LEDGES[i]
			trap._reset()
			var center := trap.target
			trap.time = Hazard.TELL + 0.1
			if not _expect(not trap._in_danger(), "Droplets and the falling front leave a dodge window"):
				return
			trap.time = Hazard.TELL + Hazard.FALL
			if not _expect(trap._in_danger() and is_equal_approx(trap.waterfall().size.x * 3, 2 * Trial.HALF_WIDTH),
					"Each waterfall hits the selected ledge and covers one third"):
				return
			hero.position = trial.position + Trial.LEDGES[(i+1) % 3]
			if not _expect(not trap._in_danger() and trap.target == center, "Jumping aside evades a locked column"):
				return
			hero.position = trial.position + Vector2(center, 0)
			trap.time = Hazard.TELL + Hazard.FALL + Hazard.FLOW + 0.01
			if not _expect(not trap._in_danger(), "No lingering damage after the water drains"):
				return
	for i in 3:
		var trial := await _load_trial(9, 0 if i == 0 else 2)
		var hero: Player = current_scene.player
		hero.position = trial.position + Trial.LEDGES[i]
		var trap := trial.danger
		trap._reset()
		trap.side = 1 if i != 2 else -1
		trap.time = Hazard.TELL - 0.08
		var hp := hero.health
		for tick in 115:
			await physics_frame
			if hero.health < hp:
				break
		if not _expect(hero.health == hp - 10 and absf(hero.position.y - trial.position.y - Trial.LEDGES[i].y) < 3,
				"Real fireball reaches a standing player across the shelf at %d" % i):
			return
	for wave in [0, 2]:
		var trial := await _load_trial(7, wave)
		trial.step = trial.targets.size() - 1
		var last: int = trial.targets[trial.step]
		trial._complete_step()
		for tick in 17:
			await physics_frame
		var age: float = trial._time - trial._rung[last]
		if not _expect(age > 0.21 and age < 0.4 and trial._transition > 0.45
				and trial._platforms.is_empty() and trial.hint().is_empty() and ("%d/3" % (wave + 1)) in trial.title(),
				"The last bell still rings after retracting the ledges"):
			return
	print("Seal hazards passed: six waterfall columns, three hits on the shelves and both bell endings.")
	quit(0)


func _expect(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", message)
		quit(1)
	return condition
