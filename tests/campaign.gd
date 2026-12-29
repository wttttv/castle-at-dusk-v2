extends SceneTree

const Player := preload("res://scripts/player.gd")
const Pilot := preload("res://tests/support/seal_driver.gd")
const Wings := preload("res://tests/wing_routes.gd")


func _initialize() -> void:
	preload("res://tests/support/path_driver.gd").install(self)
	_run.call_deferred()


func _run() -> void:
	root.get_node("CastleClock").process_mode = Node.PROCESS_MODE_DISABLED # Keep the HP cap fixed for exact damage assertions.
	change_scene_to_file("res://scenes/levels/01_basement.tscn")
	await scene_changed
	var hero: Player = current_scene.get_node("Vampire")
	hero.blood_drinks = 20
	hero.buy_skill(Player.Blood.BITE)
	hero.buy_skill(Player.Blood.BITE)
	hero.health = 42
	hero.position.x = 170
	await _frames(3)
	Input.action_press("feed")
	await _frames(2)
	Input.action_release("feed")
	await _frames(36)
	if not _expect(hero.blood_drinks == 21 and hero.health == 62, "Bite II heals 20 HP"):
		return

	change_scene_to_file("res://scenes/levels/03_grand_gallery.tscn")
	await scene_changed
	var upper := current_scene.get_node("Decor/TowerDoor")
	var lower := current_scene.get_node("Decor/LowerTowerDoor")
	current_scene.player.position = Vector2(4240, 576)
	await _frames(8)
	if not _expect(upper._gate_step > 0 and upper._gate_step < 8 and upper._gate_step == lower._gate_step,
			"Both gallery gates lift together"):
		return
	await _frames(30)
	if not _expect(lower._gate_step == 8 and current_scene.get_node("Decor/Entrance")._gate_step == 0,
			"The entrance stays closed and the exit is lit"):
		return
	current_scene.player.position = current_scene.get_node("LowerExit").position
	await scene_changed
	if not _expect(current_scene.chapter == 13, "Lower gallery door also leads to the clock tower"):
		return

	for chapter in Wings.AREAS:
		change_scene_to_file("res://scenes/levels/%s.tscn" % Wings.AREAS[chapter][0])
		await scene_changed
		var point: Vector2 = current_scene.get_node("CheckpointAnchor").position
		hero = current_scene.player
		hero.health = 18
		hero.blood_drinks = 12
		hero.position = point
		await _frames(4)
		if not _expect(hero.health == hero.max_health and current_scene.trial != null, "Altar starts and heals"):
			return
		current_scene._reach_exit(hero)
		if not _expect(current_scene.exit_locked() and not current_scene._changing_scene, "Unbroken seal blocks exit"):
			return
		var trial = current_scene.trial
		var before: float = trial.danger.time
		paused = true
		await _frames(6)
		paused = false
		if not _expect(is_equal_approx(before, trial.danger.time), "Pause stops the pattern"):
			return
		var pilot := Pilot.new()
		if chapter == 6:
			await _frames(154)
			if not _expect(trial.step == 0 and hero.health == hero.max_health - 9,
					"Standing idle cannot break the core, one wave burns only once"):
				return
		for i in 1900:
			await physics_frame
			if not is_instance_valid(trial) or trial.wave == 1:
				break
			pilot.drive(trial, hero)
		for action in [&"attack", &"feed", &"move_left", &"move_right", &"jump"]:
			Input.action_release(action)
		if not _expect(is_instance_valid(trial) and trial.wave == 1, "Second stage reached in %d" % chapter):
			return
		var saved := hero.blood_drinks
		var elapsed: float = current_scene.elapsed
		hero.take_damage(999)
		await scene_changed
		await _frames(3)
		hero = current_scene.player
		if not _expect(hero.position.distance_to(point) < 3 and hero.blood_drinks == saved and current_scene.deaths == 1
				and current_scene.trial.wave == 1 and current_scene.elapsed >= elapsed,
				"Checkpoint keeps the saved stage, time and blood"):
			return
		current_scene.restart()
		await scene_changed
		if not _expect(current_scene.player.position.x < 200 and current_scene.player.blood_drinks == 0
				and current_scene.trial == null, "Manual restart returns to entrance"):
			return
	change_scene_to_file("res://scenes/levels/05_throne_room.tscn")
	await scene_changed
	current_scene.player.position = Vector2(2340, 398)
	await _frames(4)
	if not _expect(not current_scene.finished, "Live boss locks throne"):
		return
	# Only isolate the last hit here. The full phase and sigil sequence is tested in throne_duel.
	current_scene.regent.resume_phase(3)
	current_scene.regent.take_damage(240, "sword")
	await _frames(3)
	if not _expect(current_scene.finished and current_scene.get_node("HUD/Finish").visible, "Unlock while standing at throne"):
		return
	await _frames(90)
	if not _expect(current_scene.player.sprite.frame in range(88, 96) and current_scene.player.is_on_floor()
			and absf(current_scene.player.position.x - current_scene.exit_area.position.x) < 1,
			"Coronation ends in a crowned idle on the dais"):
		return
	if not _expect(not is_instance_valid(current_scene.regent), "Ash animation completes after the final hit at the throne"):
		return
	current_scene.get_node("HUD/Finish/Copy/Restart").pressed.emit()
	await scene_changed
	if not _expect(current_scene.chapter == 1 and current_scene.elapsed < 0.1 and current_scene.deaths == 0
			and current_scene.player.blood_drinks == 0, "New game clears run"):
		return
	print("Campaign passed: blood, lower door, six checkpoints, damage, pause, retries, throne and new game.")
	quit()


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", message)
		quit(1)
	return condition
