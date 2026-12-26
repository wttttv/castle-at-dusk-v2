extends SceneTree

const Book := preload("res://scripts/castle_save.gd")
var save: Book
var scratch := "user://test-dusk-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	save = root.get_node("CastleSave")
	save._path = scratch
	save.set_option("effects", false)
	save.set_option("motion", false)
	change_scene_to_file(save.level_path(6))
	await scene_changed
	var level = current_scene
	level.player.blood_drinks = 9
	level.elapsed = 53.75
	level.parries = 2
	level.kills = 7
	level.deaths = 1
	level.player.position = level.get_node("CheckpointAnchor").position
	await _frames(3)
	level._wave_saved(1)
	if not _check(FileAccess.file_exists(scratch) and not FileAccess.file_exists(scratch + ".tmp"), "Checkpoint committed"):
		return
	save.restore()
	if not _check(not save.settings.effects and not save.settings.motion and save.settings.music and save.run.wave == 1, "Options and trial saved"):
		return
	if not await _resume():
		return
	level = current_scene
	if not _check(level.chapter == 6 and level.player.blood_drinks == 9 and level.trial.wave == 1 and level.kills == 7
			and level.parries == 2 and level.deaths == 1 and level.elapsed >= 53.75 and root.get_node("CastleClock").night == 1,
			"Resume at wave, including clock and run statistics"):
		return

	change_scene_to_file(save.level_path(13))
	await scene_changed
	level = current_scene
	level.player.position = level._gate
	await _frames(5)
	if not await _resume():
		return
	level = current_scene
	if not _check(level.guardian.active and level.player.position.distance_to(level._gate) < 3 and level.crown_count() == 1,
			"Resume guardian duel at its own gate"):
		return
	level._unlock()
	if not await _resume():
		return
	level = current_scene
	if not _check(not is_instance_valid(level.guardian) and level.crown_count() == 2,
			"A defeated guardian stays defeated"):
		return

	change_scene_to_file(save.level_path(5))
	await scene_changed
	level = current_scene
	level.player.position = level.get_node("CheckpointAnchor").position
	await _frames(3)
	level._phase_reached(3)
	if not await _resume():
		return
	if not _check(current_scene.regent.phase == 3 and current_scene.regent.health == 240,
			"Regent resumes in phase three"):
		return
	current_scene.player.position = current_scene.exit_area.position + Vector2.DOWN * 38
	await _frames(4)
	current_scene.regent.take_damage(240, "sword")
	await _frames(3)
	save.restore()
	if not _check(current_scene.finished and save.run.is_empty() and save.best_seconds > 0, "Win keeps best time, removes Continue"):
		return
	var record := save.best_seconds
	save.victory(record + 61.0)
	if not _check(save.best_seconds == record, "A later, slower win does not erase the record"):
		return

	change_scene_to_file(save.level_path(1))
	await scene_changed
	for key in ["chapter", "point", "health", "phase", "elapsed", "blood", "wave", "entry_blood", "title"]:
		var corrupt := save.run.duplicate()
		corrupt[key] = "res://spoof.tscn" if key != "title" else 0
		if not _check(not save._valid(corrupt), "Reject invalid " + key):
			return
	var forged := save.run.duplicate()
	forged.chapter = 99
	for data in ["", "{", "[]", JSON.stringify({"version": 1, "run": forged}), "x".repeat(4097)]:
		var file := FileAccess.open(scratch, FileAccess.WRITE)
		file.store_string(data)
		file.close()
		save.restore()
		if not _check(save.run.is_empty() and save.resume_run() == ERR_INVALID_DATA, "Ignore damaged or incompatible saves"):
			return
	DirAccess.remove_absolute(scratch)
	print("Save passed: JSON, settings, clock, statistics, wave, guardian, shard, throne, best time and malformed files.")
	quit()


func _resume() -> bool:
	save.restore()
	if not _check(save.resume_run() == OK, "Saved scene loads"):
		return false
	await scene_changed
	await _frames(4)
	return true


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(ok: bool, message: String) -> bool:
	if not ok:
		printerr("FAIL: ", message)
		DirAccess.remove_absolute(scratch)
		quit(1)
	return ok
