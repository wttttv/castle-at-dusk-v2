extends SceneTree

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file("res://scenes/intro.tscn")
	await scene_changed
	await process_frame
	if not _check(current_scene.get_node("Start").has_focus(), "Start gets keyboard focus"):
		return
	current_scene.get_node("Start").pressed.emit()
	await scene_changed
	var player := current_scene.get_node("Vampire")
	var hud := current_scene.get_node("HUD")
	await _frames(3)
	if not _check(not hud._hint.visible and hud._hint.text.is_empty(), "Silent arrival in the cell"):
		return
	Input.action_press("move_right")
	await _frames(13)
	Input.action_release("move_right")
	await _frames(8)
	if not _check("ПКМ" in hud._hint.text, "Prompt updates on reaching the huntress"):
		return
	Input.action_press("feed")
	await _frames(2)
	Input.action_release("feed")
	await _frames(34)
	if not _check(player.health == 100 and "Пробел" in hud._hint.text and "1 / 3" in hud._progress.text,
			"First drain heals and teaches the next move"):
		return
	var pause := hud.get_node("Pause")
	var key := InputEventAction.new()
	key.action = "pause"
	key.pressed = true
	Input.parse_input_event(key)
	await _frames(2)
	if not _check(paused and pause.visible, "Pause opens"):
		return
	pause.get_node("Shade/Center/Card/Copy/Retry").pressed.emit()
	await scene_changed
	if not _check(not paused and current_scene.get_node("Vampire").health == 85, "Retry from menu"):
		return
	print("First steps passed: intro, prompt range, drain, progress, jump hint and retry.")
	quit()


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(ok: bool, message: String) -> bool:
	if not ok:
		printerr("FAIL: ", message)
		quit(1)
	return ok
