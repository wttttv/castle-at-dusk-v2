extends SceneTree

const Book := preload("res://scripts/castle_save.gd")
const CARD := "HUD/Pause/Shade/Center/Card/Copy"
var save: Book


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	save = root.get_node("CastleSave")
	change_scene_to_file(Book.MENU)
	await scene_changed
	var intro := current_scene
	intro.get_node("Options").pressed.emit()
	await _frames(3)
	var dialog := intro.get_node("Dialog")
	for key in ["motion", "hints", "effects", "music"]:
		dialog._list.get_node(key).pressed.emit()
	if not _check(not save.settings.hints and not save.settings.music and not save.settings.motion
			and not root.get_node("CastleAudio").effects, "Independent options"):
		return
	await _action("pause")
	if not _check(not intro.has_node("Dialog") and intro.get_node("Options").has_focus(), "Close settings with Escape"):
		return
	intro.get_node("Start").pressed.emit()
	await scene_changed
	await _frames(5)
	if not _check(not current_scene.get_node("HUD")._hint.visible, "Tutorial can be disabled"):
		return
	current_scene.player.blood_drinks = 6
	current_scene._reach_exit(current_scene.player)
	await scene_changed
	await _frames(3)
	var level := current_scene
	if not _check(not paused and level.chapter == 2, "Skip daylight prompt when hints disabled"):
		return
	level.player.position = level.get_node("CheckpointAnchor").position
	await _frames(4)
	await _action("restart")
	var pause := level.get_node("HUD/Pause")
	if not _check(paused and pause.has_node("Dialog") and pause.get_node("Dialog")._list.get_node("Cancel").has_focus(),
			"R protects the current checkpoint"):
		return
	await _action("pause")
	if not _check(paused and not pause.has_node("Dialog") and level.get_node(CARD + "/Retry").has_focus(),
			"Cancel leaves the game paused"):
		return
	pause._options_button.pressed.emit()
	pause.get_node("Dialog")._list.get_node("Back").pressed.emit()
	await _frames(4)
	await _action("pause")
	if not _check(not paused, "Pause resumes separately from the settings panel"):
		return
	pause.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var t: float = level.elapsed
	await _frames(20)
	if not _check(paused and level.elapsed == t, "Loss of focus stops combat and clock"):
		return
	pause._home()
	await scene_changed
	intro = current_scene
	if not _check(not paused and intro.get_node("New").visible and intro.get_node("Start").text == "Продолжить", "Show the saved run"):
		return
	intro.get_node("New").pressed.emit()
	intro.get_node("Dialog")._list.get_node("Cancel").pressed.emit()
	await _frames(4)
	intro.get_node("Start").pressed.emit()
	await scene_changed
	await _frames(3)
	if not _check(current_scene.chapter == 2 and current_scene.captain.active and current_scene.player.blood_drinks == 6,
			"Continue from altar after cancel"):
		return
	current_scene.main_menu()
	await scene_changed
	current_scene.get_node("New").pressed.emit()
	current_scene.get_node("Dialog")._list.get_node("Accept").pressed.emit()
	await scene_changed
	if not _check(current_scene.chapter == 1 and current_scene.player.skills.history.is_empty() and current_scene.player.blood_drinks == 0 and current_scene.elapsed < 0.1
			and not save.settings.hints, "New game clears the run and preserves options"):
		return
	print("Menus passed: preferences, loss of focus, cancel, Continue, manual restart and new game.")
	quit()


func _action(action: StringName) -> void:
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(3)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(ok: bool, message: String) -> bool:
	if not ok:
		printerr("FAIL: ", message)
		quit(1)
	return ok
