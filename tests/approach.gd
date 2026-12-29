extends SceneTree

const GALLERY := "res://scenes/levels/03_grand_gallery.tscn"
const WALK := "res://scenes/levels/04_outer_walk.tscn"


func _initialize() -> void:
	preload("res://tests/support/path_driver.gd").install(self)
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file(GALLERY)
	await scene_changed
	var gallery := current_scene
	for foe in gallery.get_node("Enemies").get_children():
		foe.queue_free()
	var hero = gallery.player
	hero.position = gallery.obstacles[0]
	await physics_frame
	var previous: int = hero.health
	await _frames(18)
	if not _check(hero.health == previous - 10, "A vertical pendulum hits an upright player once"):
		return
	hero.position = Vector2(2960, 576)
	Input.action_press("crouch")
	Input.action_press("move_right")
	previous = hero.health
	for i in 1560:
		await physics_frame
		if gallery != current_scene:
			break
		if not _check(hero.health == previous, "Crouch clears the whole lower passage"):
			return
	Input.action_release("crouch")
	Input.action_release("move_right")
	while current_scene == null:
		await process_frame
	if not _check(current_scene.chapter == 13, "Lower gallery entrance reaches the clock tower"):
		return
	change_scene_to_file(WALK)
	await scene_changed
	hero = current_scene.player
	hero.position = Vector2(2350, 466)
	Input.action_press("move_right")
	for i in 78:
		await physics_frame
		if hero.position.x > 2552:
			break
	if not _check(not hero.is_on_floor() and hero.in_updraft and current_scene._beacon.lit, "Updraft lasts through jump grace"):
		return
	Input.action_press("jump")
	await _frames(3)
	if not _check(hero.velocity.y < -570, "A late jump still receives the wind lift"):
		return
	await _frames(49)
	Input.action_release("jump")
	Input.action_release("move_right")
	if not _check(hero.is_on_floor() and absf(hero.position.y - 368) < 1, "First high battlement reachable"):
		return
	hero.take_damage(999)
	await scene_changed
	await _frames(3)
	if not _check(current_scene.player.position.distance_to(Vector2(2350, 466)) < 3, "The beacon is on the safe side of the current"):
		return
	print("Approaches passed: pendulum hit, crouched lower route, late wind jump and checkpoint.")
	quit()


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(ok: bool, message: String) -> bool:
	if not ok:
		printerr("FAIL: ", message)
		quit(1)
	return ok
