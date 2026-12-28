extends SceneTree

const Book := preload("res://scripts/castle_save.gd")
const Trial := preload("res://scripts/altar_trial.gd")
const Enemy := preload("res://scripts/melee_enemy.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for chapter in [6, 7, 8, 9, 10, 11]:
		change_scene_to_file("res://scenes/levels/" + Book.LEVELS[chapter] + ".tscn")
		await scene_changed
		current_scene._saved_wave = 0 if chapter in [10, 11] else 1
		current_scene.player.position = current_scene.get_node("CheckpointAnchor").position
		await _frames(31)
		var trial: Trial = current_scene.trial
		var guard := trial.foe
		if not _expect(is_instance_valid(guard) and guard.emerging and not guard.can_process() and
				not guard.take_damage(999, "sword") and not guard.is_drainable() and guard.modulate.a < 0.1,
				"Guard arrives without an active hitbox in %d" % chapter):
			return
		await _frames(17)
		if not _expect(guard.modulate.a > 0.1 and guard.modulate.a < 1 and not guard.can_receive_ward(),
				"Visible but harmless silhouette"):
			return
		var opacity := guard.modulate.a
		paused = true
		await _frames(12)
		paused = false
		if not _expect(guard.modulate.a == opacity, "Pause freezes materialization"):
			return
		await _frames(24)
		if not _expect(not guard.emerging and guard.can_process() and guard.modulate.a == 1, "Guard becomes active"):
			return
		var patrols: Array[Node] = current_scene.get_node("Enemies").get_children()
		var altar_x: float = current_scene.player.position.x
		patrols.sort_custom(func(a, b): return absf(a.position.x - altar_x) < absf(b.position.x - altar_x))
		var survivor: Enemy = patrols[0]
		var fallen: Enemy = patrols[1]
		fallen.take_damage(999, "sword")
		current_scene._saved_wave = 3
		current_scene._end_trial()
		await _frames(16)
		if not _expect(not fallen.visible and survivor.emerging and survivor.modulate.a < 1,
				"Fallen patrols stay dead, survivors fade in"):
			return
		await _frames(26)
		if not _expect(survivor.can_process() and not survivor.emerging and survivor.modulate.a == 1,
				"Original patrols resume"):
			return
	print("Summoning passed: six altars, harmless arrival, pause, restored patrols and no resurrection.")
	quit(0)


func _frames(count: int) -> void:
	for frame in count:
		await physics_frame


func _expect(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", message)
		quit(1)
	return condition
