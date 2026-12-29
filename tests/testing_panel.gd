extends SceneTree

const Book := preload("res://scripts/castle_save.gd")
const Run := preload("res://scripts/special_run.gd")
const Blood := Run.Blood
const Trial := preload("res://scripts/altar_trial.gd")
var saved: Dictionary
var book: Book
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	book = root.get_node("CastleSave")
	var screen := root.get_node("CastleScreen")
	change_scene_to_file(book.level_path(12))
	await scene_changed
	current_scene.player.position = current_scene._gate
	await _frames(5)
	current_scene.main_menu()
	await scene_changed
	saved = book.run.duplicate(true)
	current_scene.get_node("Tests").pressed.emit()
	await _frames(3)
	var panel = current_scene.get_node("TestingPanel")
	for height in [432, 856, 1040, 1640, 432]:
		screen.configure(height)
		for tab in panel.TABS.size():
			panel._tab_buttons[tab].pressed.emit()
			await _frames(2)
			var window := Rect2(0, 0, 768, height)
			for button in panel._grid.get_children() + panel._tab_buttons + [panel._god, panel._back]:
				var bounds: Rect2 = button.get_global_rect()
				_expect(window.encloses(bounds), "Clipped " + button.name)
				if button is Button:
					for other in panel._grid.get_children():
						if other is Button and other != button:
							_expect(not bounds.grow(-1).intersects(other.get_global_rect()), "Overlap " + button.name)
			if failed:
				quit(1)
				return
	panel._grid.get_node("All").pressed.emit()
	panel._grid.get_node("Skill1_1").pressed.emit()
	panel._grid.get_node("Form").pressed.emit()
	panel._grid.get_node("Blood").pressed.emit()
	panel._god.pressed.emit()
	panel._tab_buttons[2].pressed.emit()
	panel._grid.get_node("hunter").pressed.emit()
	await scene_changed
	await _frames(8)
	var hero = current_scene.player
	_expect(hero.skills.levels == PackedInt32Array([3, 1, 3, 3, 3]) and hero.dash_form() == Blood.WING
			and hero.skills.points(hero.blood_drinks) == 1, "Custom ranks and extra blood")
	hero.take_damage(999)
	_expect(hero.health == hero.max_health and not paused, "Test-only guard")
	_key()
	await _frames(3)
	panel = current_scene.get_node("TestingPanel")
	panel._tab_buttons[4].pressed.emit()
	panel._grid.get_node("Clear").pressed.emit()
	panel._grid.get_node("Skill2_1").pressed.emit()
	panel._god.pressed.emit()
	panel._apply.pressed.emit()
	await _frames(5)
	_expect(hero == current_scene.player and not paused and not hero.training_guard and hero.blood_drinks == 5
		and hero.rank(Blood.DASH) == 1 and hero.rank(Blood.WEAPON) == 0, "In-place skill reset in sandbox")
	for kind in Trial.GUARDS:
		await _launch(2, kind)
		var hall := current_scene.get_node("Enemies")
		_expect(hall.get_child_count() == 1 and hall.get_child(0).scene_file_path == Trial.GUARDS[kind].resource_path,
				"Single " + kind)
	for chapter in Trial.PATTERNS:
		for wave in 3:
			await _launch(3, "Seal%d_%d" % [chapter, wave])
			_expect(current_scene.trial and current_scene.trial.wave == wave
				and current_scene.trial.goal == Trial.PATTERNS[chapter][wave][0], "Exact wave " + str(wave))
	for chapter in Run.ORDER:
		for part in (3 if chapter == 5 else 1):
			await _launch(1, "Duel%d_%d" % [chapter, part])
			_expect(current_scene.boss and current_scene.boss.active and current_scene.chapter == chapter, "Specific opponent")
			if chapter == 5:
				_expect(current_scene.boss.phase == part + 1, "Regent phase")
	# The final phase is deliberately dispatched in training.
	current_scene.boss.take_damage(999, "sword")
	await _frames(10)
	_expect(current_scene.finished and book.best_seconds == 0 and book.rush_best == 0, "Test cannot unlock the race")
	current_scene.get_node("HUD/Finish/Copy/Tests").pressed.emit()
	await _frames(2)
	_expect(current_scene.has_node("TestingPanel"), "Return to panel from a finished duel")
	current_scene.get_node("TestingPanel").close()
	await _frames(2)
	current_scene.get_node("HUD/Finish/Copy/Restart").pressed.emit()
	await scene_changed
	await _frames(5)
	_expect(current_scene.boss.phase == 3 and not current_scene.finished, "Repeat the selected phase")
	for chapter in range(1, Book.LEVELS.size()):
		await _launch(0, "Level%d" % chapter)
		_expect(current_scene.chapter == chapter and current_scene.session.kind == Run.Kind.CHAPTER, "Test chapter")
		_expect(current_scene.has_node("HiddenWalk") == (chapter in [6, 7, 8, 15]), "Same optional walks as the campaign")
	var pause := current_scene.get_node("HUD/Pause")
	pause._open()
	pause._tests()
	await _frames(2)
	_key()
	await _frames(3)
	_expect(paused and pause.visible and not current_scene.has_node("TestingPanel"), "Return to pause")
	pause._home()
	await scene_changed
	_expect(not paused and not current_scene.has_node("Rush") and book.run == saved, "Protected save and locked menu")
	current_scene.get_node("Start").pressed.emit()
	await scene_changed
	await _frames(5)
	_expect(not current_scene.session and current_scene.chapter == 12 and current_scene.guardian.active
		and not current_scene.player.training_guard and current_scene.player.blood_drinks == 0, "Continue ordinary campaign")
	if not failed:
		print("Testing panel passed: 17 levels, 8 bosses, 3 final phases, 5 enemies, 18 waves, skills, F2, guard and isolation.")
	quit(1 if failed else 0)


func _launch(tab: int, id: String) -> void:
	_key()
	await _frames(2)
	var panel = current_scene.get_node("TestingPanel")
	panel._tab_buttons[tab].pressed.emit()
	panel._grid.get_node(id).pressed.emit()
	await scene_changed
	await _frames(8)
	_expect(not paused and book.run == saved and current_scene.session and not current_scene.session.race(), "Training isolation")


func _key() -> void:
	for down in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_F2
		key.pressed = down
		Input.parse_input_event(key)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		if not failed:
			printerr("FAIL: ", current_scene.name, " ", message)
		failed = true
