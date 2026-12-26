extends SceneTree

const Controls := preload("res://scripts/touch_controls.gd")
const Screen := preload("res://scripts/castle_screen.gd")
const HEIGHTS := [856, 882, 984, 1190, 1662, 432]
var _errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Controls._prefer_touch = false
	var screen := root.get_node("CastleScreen") as Screen
	root.size_changed.disconnect(screen._queue_resize)
	var save := root.get_node("CastleSave")
	change_scene_to_file(save.level_path(2))
	await scene_changed
	var hud := current_scene.get_node("HUD")
	# Let the longest version of each label take up its natural space.
	hud.notify("Удерживайте прыжок у края, чтобы подняться к верхней площадке", 60)
	for height in HEIGHTS:
		screen.configure(height)
		await _frames(5)
		var bar := _bounds(hud.get_node("Abilities"))
		var pause := _bounds(hud.get_node("PauseButton"))
		var canvas := Rect2(0, 0, 768, height)
		_expect(not hud._touch and hud.get_node("Abilities").visible, "Width never switches the input device")
		_expect(canvas.encloses(bar) and canvas.encloses(pause), "Keys and pause within window")
		_expect(not pause.intersects(_bounds(hud.get_node("Time"))), "Clock clear of pause")
		_expect(not bar.intersects(_bounds(hud._hint)), "Two-line tip above hotbar")
		for slot in hud.get_node("Abilities").get_children():
			_expect(_bounds(slot).encloses(_bounds(slot.get_node("Key"))), "Hotkey within panel at " + str(height))
		if screen.portrait:
			_expect(bar.position.y >= screen.field.end.y and pause.end.y <= screen.field.position.y, "Controls outside field")
		else:
			_expect(hud._hint.size.x < 706 and hud._hint.size.y < 38, "Reset wrap after widening")
	save.best_seconds = 666
	change_scene_to_file(save.MENU)
	await scene_changed
	var title := current_scene
	for height in HEIGHTS:
		screen.configure(height)
		await _frames(4)
		var prev := Rect2()
		for path in ["Story", "Start", "New", "Record"]:
			var item := _bounds(title.get_node(path))
			_expect(Rect2(0, 0, 768, height).encloses(item), path + " fits at " + str(height))
			_expect(not item.intersects(prev), path + " is clear at " + str(height))
			prev = item
		_expect(not _bounds(title.get_node("Start")).intersects(_bounds(title.get_node("Options"))), "Separate options button")
	if _errors == 0:
		print("Narrow window passed: keyboard, menu, record, clock, hints and hotbar at six sizes.")
	quit(1 if _errors else 0)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _bounds(node: Control) -> Rect2:
	return node.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, node.size)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_errors += 1
		printerr("FAIL: ", message)
