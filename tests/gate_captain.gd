extends SceneTree

const Captain := preload("res://scripts/gate_captain.gd")
const Player := preload("res://scripts/player.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file("res://scenes/levels/02_guard_wing.tscn")
	await scene_changed
	var hero: Player = current_scene.player
	var guard: Captain = current_scene.captain
	hero.position = guard.position + Vector2.LEFT * 41
	await _frames(3)
	current_scene._reach_exit(hero)
	if not _check(guard.active and not current_scene._changing_scene, "Door closed until duel is won"):
		return
	for i in 55:
		if guard._telegraph and guard._elapsed >= guard.wind_up - 0.075:
			break
		await physics_frame
	var initial := hero.health
	Input.action_press("attack")
	await _frames(8)
	if not _check(not guard.guard_up and hero.health == initial and current_scene.parries == 1, "Riposte breaks shield"):
		return
	await _frames(17)
	Input.action_release("attack")
	if not _check(guard.health == guard.max_health - Player.ATTACK_DAMAGE, "Same stroke wounds the captain"):
		return
	hero.take_damage(999)
	await scene_changed
	hero = current_scene.player
	guard = current_scene.captain
	await _frames(3)
	var altar: Vector2 = current_scene.get_node("CheckpointAnchor").position
	if not _check(guard.active and guard.guard_up and guard.studs == 3 and hero.position.distance_to(altar) < 3,
			"Retry begins at the lit beacon with a fresh shield"):
		return
	hero.position = guard.position + Vector2.LEFT * 40
	Input.action_press("attack")
	for i in 160:
		await physics_frame
		if not guard.guard_up:
			break
		if not _check(guard.health == guard.max_health and current_scene.get_node("Enemies").get_child_count() == 8,
				"Shield absorbs contacts and sparks never join Enemies"):
			return
	if not _check(not guard.guard_up and guard.studs == 0 and guard.health == guard.max_health and current_scene.parries == 1,
			"Three normal strokes remove the shield once"):
		return
	for i in 1050:
		await physics_frame
		if guard.health == 0 or hero.health == 0:
			break
	Input.action_release("attack")
	if not _check(guard.health == 0 and hero.health == hero.max_health and current_scene.deaths == 1, "Hold-to-strike clears duel"):
		return
	hero.position = current_scene.exit_area.position + Vector2.DOWN * 38
	await scene_changed
	if not _check(current_scene.chapter == 12, "Garden opens after victory"):
		return
	print("Captain passed: deflect, chip damage, reset at beacon, shield return, victory and garden.")
	quit()


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(ok: bool, message: String) -> bool:
	if not ok:
		printerr("FAIL: ", message)
		quit(1)
	return ok
