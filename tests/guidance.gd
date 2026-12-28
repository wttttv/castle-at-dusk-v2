extends SceneTree

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var save := root.get_node("CastleSave")
	change_scene_to_file(save.level_path(12))
	await scene_changed
	var room := current_scene
	var hud := room.get_node("HUD")
	await process_frame
	if not _expect(not paused and hud._guidance() == "", "No instructions at chapter start"):
		return
	var boss = room.boss
	boss.active = true
	boss.set_physics_process(false)
	boss.move = boss.Move.AIM
	var first: String = hud._guidance()
	if not _expect("шипы" in first, "First thorns show a short hint"):
		return
	hud._process(2.6)
	if not _expect(hud._guidance() == "", "The same attack cannot pin a message"):
		return
	boss.move = boss.Move.REST
	if not _expect("мечом" in hud._guidance(), "New opening is explained once"):
		return
	boss.move = boss.Move.AIM
	if not _expect(hud._guidance() == "" and save.run.lessons.size() == 2, "Repeated warning stays silent"):
		return
	room.restart()
	await scene_changed
	hud = current_scene.get_node("HUD")
	if not _expect(hud._teach_once(first) == "", "Lessons survive a retry"):
		return
	save.settings.hints = false
	if not _expect(hud._teach_once("test") == "" and save.lessons.size() == 2, "Disabled hints do not consume lessons"):
		return
	save.settings.hints = true
	current_scene.new_game()
	await scene_changed
	if not _expect(save.lessons.is_empty(), "A new campaign resets lessons"):
		return
	print("Guidance passed: silent entry, timed reminders, new mechanics, retry, opt-out and reset.")
	quit()


func _expect(condition: bool, msg: String) -> bool:
	if not condition:
		printerr("FAIL: ", msg)
		quit(1)
	return condition
