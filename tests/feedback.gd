extends SceneTree

var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file("res://scenes/levels/01_basement.tscn")
	await scene_changed
	var hud := current_scene.get_node("HUD")
	var bar: ProgressBar = hud.health_bar
	var hero := current_scene.get_node("Vampire")
	await _frames(3)
	_check(bar.value == 85 and hud._trim._trails.is_empty(), "Starting health is not a hit")
	hero.take_damage(15)
	_check(bar.value == 70 and is_equal_approx(hud._trim._tail_ratio(bar), 0.85), "HP drops before the trail")
	await _frames(16)
	var trail: float = hud._trim._tail_ratio(bar)
	_check(trail > bar.ratio and trail < 0.85, "The trail catches up")
	hero.heal(30)
	_check(bar.value == 100 and hud._trim._trails.is_empty(), "Healing clears the trail")
	hero.set_daylight(true)
	_check(bar.max_value == 85 and bar.ratio == 1 and hud._trim._trails.is_empty(), "Sunrise is not a hit")
	hero.take_damage(12)
	await _frames(27)
	_check(hud._trim._trails.is_empty(), "No lingering trail")
	change_scene_to_file("res://scenes/levels/05_throne_room.tscn")
	await scene_changed
	current_scene.player.position = Vector2(1652, 524)
	await _frames(5)
	hud = current_scene.get_node("HUD")
	bar = hud._boss_bar
	_check(bar.visible and bar.value == 720 and hud._trim._trails.is_empty(), "Boss meter starts clean")
	current_scene.regent.take_damage(40, "sword")
	await _frames(2)
	_check(bar.value == 680 and hud._trim._tail_ratio(bar) > bar.ratio, "Boss has a separate trail")
	root.get_node("CastleSave").set_option("motion", false)
	await _frames(3)
	current_scene.player.take_damage(15)
	_check(hud._trim._trails.is_empty() and hud.health_bar.value == current_scene.player.health,
			"Reduced motion hides trails without delaying health")
	change_scene_to_file("res://scenes/levels/10_storm_roofs.tscn")
	await scene_changed
	var lantern := current_scene.get_node("Decor/Lantern134")
	var rain := current_scene.get_node("Decor/Rain")
	var sky := current_scene.get_node("Sky")
	await _frames(8)
	_check(not rain.visible and lantern._time == 0 and sky._wind == 0 and not current_scene._beacon.is_processing(),
			"Weather, lanterns and beacon stop while motion is off")
	root.get_node("CastleSave").set_option("motion", true)
	await _frames(8)
	_check(rain.visible and lantern._time > 0 and sky._wind > 0 and current_scene._beacon.is_processing(),
			"Effects resume without changing scenes")
	root.get_node("CastleSave").set_option("motion", false)
	change_scene_to_file("res://scenes/levels/13_star_clock.tscn")
	await scene_changed
	var start: Vector2 = current_scene.pendulum(0)
	await _frames(12)
	_check(start.distance_to(current_scene.pendulum(0)) > 2, "Dangerous pendulums keep moving")
	if not _failed:
		print("Feedback passed: damage, sunrise, boss, reduced motion and legible threats.")
	quit(int(_failed))


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failed = true
		printerr("FAIL: ", message)
