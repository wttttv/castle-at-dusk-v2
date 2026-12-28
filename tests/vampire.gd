extends SceneTree

const Player := preload("res://scripts/player.gd")
var hero: Player


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file("res://scenes/levels/01_basement.tscn")
	await scene_changed
	hero = current_scene.player
	hero.blood_drinks = 5
	hero.buy_skill(Player.Blood.PARRY)
	for foe in current_scene.get_node("Enemies").get_children():
		foe.queue_free()
	await _frames(3)
	var sprite := hero.sprite
	if not _check(sprite.texture.get_size() / Vector2(sprite.hframes, sprite.vframes) == Vector2(144, 96)
			and sprite.vframes == 21 and sprite.position.y == -48, "Sheet and ground anchor agree"):
		return
	await _frames(342)
	if not _check(sprite.frame in range(Player.SALUTE_FRAME, Player.COUNTER_FRAME) and not hero.is_striking() and hero.swing_number == 0,
			"The idle flourish is harmless"):
		return
	Input.action_press("jump")
	await _frames(2)
	if not _check(sprite.frame in Player.FRAMES.jump and hero.velocity.y < 0, "Interrupt the flourish with a jump"):
		return
	Input.action_press("attack")
	await _frames(10)
	if not _check(hero.is_striking() and sprite.frame in range(Player.AIR_CUT + 3, Player.AIR_CUT + 6),
			"The slash also contacts on columns 3 to 5 in midair"):
		return
	Input.action_release("jump")
	Input.action_release("attack")
	for i in 50:
		await physics_frame
		if hero.is_on_floor():
			break
	if not _check(sprite.frame in range(Player.LAND_FRAME, Player.LAND_FRAME + 4), "There is a planted landing pose"):
		return
	Input.action_press("jump")
	await _frames(2)
	if not _check(hero.velocity.y < 0 and sprite.frame in Player.FRAMES.jump, "Landing never locks movement"):
		return
	Input.action_release("jump")
	Input.action_press("attack")
	await _frames(3)
	if not _check(hero.can_parry(hero.position.x + 25), "The guard is open in the air"):
		return
	var before := sprite.frame_coords.x
	hero.parry()
	if not _check(sprite.frame == Player.AIR_COUNTER_FRAME + before and not hero.is_striking(),
			"The blade comes up immediately without starting a second attack"):
		return
	await _frames(8)
	if not _check(hero.is_striking() and sprite.frame in range(Player.AIR_COUNTER_FRAME + 3, Player.AIR_COUNTER_FRAME + 6),
			"The airborne counter keeps contact timing"):
		return
	Input.action_release("attack")
	await _frames(65)
	Input.action_press("move_right")
	await _frames(7)
	Input.action_press("attack")
	await _frames(10)
	if not _check(hero.is_striking() and sprite.frame in range(Player.STEP_CUT + 3, Player.STEP_CUT + 6),
			"A moving swing and a standing one use the same timing"):
		return
	Input.action_release("move_right")
	Input.action_release("attack")
	await _frames(30)
	root.get_node("CastleSave").set_option("motion", false)
	await _frames(344)
	if not _check(sprite.frame in Player.FRAMES.idle, "Reduced motion removes the flourish"):
		return
	Input.action_press("dash")
	await _frames(4)
	if not _check(sprite.frame in Player.DASH_FRAMES and not hero._dash_particles.emitting
			and not hero._reappear_particles.visible, "Reduced motion keeps the dash without particles"):
		return
	Input.action_release("dash")
	print("Vampire passed: 168 poses, flourish, air and step attacks, landing cancel and quiet dash.")
	quit(0)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", message)
		quit(1)
	return condition
