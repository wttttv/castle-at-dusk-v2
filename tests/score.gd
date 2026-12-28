extends SceneTree

const Sound := preload("res://scripts/castle_audio.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var audio := root.get_node("CastleAudio")
	for file in Sound.GAINS:
		var tune := load(Sound.AUDIO_DIR + file) as AudioStreamOggVorbis
		if not _check(tune and tune.loop and tune.get_length() > 45, "Continuous score " + file):
			return
	for cue in [Sound.GARGOYLE, Sound.ROOTS, Sound.WATER, Sound.BELL, Sound.FLOCK, Sound.APPEAR, Sound.CRYSTAL, Sound.CHAINS, Sound.RICOCHET]:
		var sample := load(Sound.AUDIO_DIR + cue) as AudioStreamWAV
		if not _check(sample and sample.get_length() > 0.3, "Missing cue " + cue):
			return
	for cue in [Sound.PARRY, Sound.CRITICAL, Sound.EVADE, Sound.UPDRAFT, Sound.SKILL,
			Sound.HUNTER_HIT, Sound.HUNTER_DEATH, Sound.HUNTER_GUARD, Sound.CUTLASS]:
		var sample := load(Sound.AUDIO_DIR + cue) as AudioStreamWAV
		if not _check(sample and sample.get_length() > 0.2 and sample.loop_mode == AudioStreamWAV.LOOP_DISABLED,
				"Missing or looping combat cue " + cue):
			return
	for bank in Sound.METAL_BANKS.size():
		var previous := -1
		for i in 12:
			audio.play_armor_hit(Vector2.ZERO, bank)
			var current: int = audio._last_hit[bank]
			if not _check(current != previous, "Repeated metal contact"):
				return
			previous = current
		for hit in Sound.METAL_BANKS[bank]:
			var sample := load(Sound.AUDIO_DIR + hit) as AudioStreamWAV
			if not _check(sample and sample.get_length() > 0.25 and sample.loop_mode == AudioStreamWAV.LOOP_DISABLED, "Metal tail " + hit):
				return
	var save := root.get_node("CastleSave")
	change_scene_to_file(save.MENU)
	await scene_changed
	await process_frame
	if not _check(audio.theme == Sound.MENU_THEME, "No marching pulse over the menu"):
		return
	for chapter in [2, 12, 13, 14, 5]:
		change_scene_to_file(save.level_path(chapter))
		await scene_changed
		await process_frame
		var room := current_scene
		if not _check(audio.theme == Sound.CASTLE_THEME, "Approach plays castle theme"):
			return
		room.boss.set_physics_process(false)
		room.boss.active = true
		await process_frame
		if not _check(audio.theme == (Sound.REGENT_THEME if chapter == 5 else Sound.GUARDIAN_THEME), "Boss score"):
			return
		room.boss.active = false
		await process_frame
		if not _check(audio.theme == Sound.CASTLE_THEME, "Release after duel"):
			return
	var last := current_scene
	last.boss.health = 0
	last._reach_exit(last.player)
	if not _check(last.finished and audio.theme == Sound.MENU_THEME, "Quiet coronation"):
		return
	print("Score passed: four loops, nine new cues, eight metal contacts, five encounters, menu and coronation.")
	quit()


func _check(ok: bool, message: String) -> bool:
	if not ok:
		printerr("FAIL: ", message)
		quit(1)
	return ok
