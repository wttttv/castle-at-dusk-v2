extends SceneTree

const Pilot := preload("res://tests/support/wing_driver.gd")
const Stalker := preload("res://scenes/enemies/vampire_hunter.tscn")
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for chapter in [13, 15, 16, 17]:
		change_scene_to_file(root.get_node("CastleSave").level_path(chapter))
		await scene_changed
		var level := current_scene
		for enemy in level.get_node("Enemies").get_children():
			if enemy != level.guardian:
				enemy.queue_free()
		var hero = level.player
		hero.training_guard = true
		hero.position.x = 179
		var hunter = Stalker.instantiate()
		hunter.position = hero.position - Vector2(49, 0)
		level.add_child(hunter)
		var pilot := Pilot.new()
		await physics_frame
		await physics_frame
		hunter.take_damage(5, "sword")
		var running := false
		var caught := false
		var goal := 8 if chapter == 15 else 7
		for frame in 1900:
			await physics_frame
			if pilot.step < goal:
				pilot.drive(level, hero)
			else:
				pilot.release()
			if hunter.pursuing:
				running = true
			if pilot.step >= goal and hunter.position.distance_to(hero.position) < 84.0 and not hunter.pursuing:
				caught = true
				break
		pilot.release()
		print("  ", level.level_title, " step ", pilot.step, " separation ", roundi(hunter.position.distance_to(hero.position)))
		if not running or not caught or pilot.step < goal:
			printerr("FAIL: Pursuit stopped in ", level.level_title)
			failed = true
	if not failed:
		print("Pursuit passed: long chase on four climbs, including gaps, reverse stairs and the feather lift.")
	quit(1 if failed else 0)
