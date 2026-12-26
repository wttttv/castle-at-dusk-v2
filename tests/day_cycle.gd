extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var clock := root.get_node("CastleClock")
	for fps in [30, 60, 90, 120, 144]:
		var elapsed := 0.0
		for i in 615 * fps:
			elapsed += 1.0 / fps
			clock.sync(elapsed)
		var shade: float = clock.night
		clock.sync(615.0)
		if not _expect(shade == clock.night and shade == 0.5 and clock.seconds_left() == 0,
				"Same dawn at 10:15 during playback and after load at %d fps" % fps):
			return
	for entry in [[0, 0.0, 42], [41.95, 0.0, 1], [43, 0.5, 0], [44, 1.0, 42],
			[86, 1.0, 0], [87, 0.5, 0], [88, 0.0, 42], [880, 0.0, 42]]:
		clock.sync(entry[0])
		if not _expect(clock.night == entry[1] and clock.seconds_left() == entry[2],
				"Night and countdown agree at t=%s" % entry[0]):
			return
	var save := root.get_node("CastleSave")
	change_scene_to_file(save.level_path(2))
	await scene_changed
	current_scene.elapsed = 614.8
	await physics_frame
	await physics_frame
	var level := current_scene
	level.get_node("HUD/Pause")._open()
	var light: float = clock.night
	var instant: float = level.elapsed
	for i in 90:
		await physics_frame
	if not _expect(level.elapsed == instant and clock.night == light and light > 0 and light < 1,
			"Pause freezes a transition"):
		return
	level.get_node("HUD/Pause")._home()
	await scene_changed
	current_scene.get_node("Start").pressed.emit()
	await scene_changed
	if not _expect(clock.night == light and current_scene.elapsed == instant,
			"Continue restores the same instant in the transition"):
		return
	print("Day cycle passed: 5 update rates, dawn, dusk, countdown, pause and reload in mid-transition.")
	quit(0)


func _expect(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", message)
		quit(1)
	return condition
