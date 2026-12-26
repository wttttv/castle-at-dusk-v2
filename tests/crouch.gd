extends SceneTree

const Player := preload("res://scripts/player.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file("res://scenes/levels/03_grand_gallery.tscn")
	await scene_changed
	var player: Player = current_scene.get_node("Vampire")
	var mage := current_scene.get_node("Enemies/EastBalconyMage")
	for other in current_scene.get_node("Enemies").get_children():
		if other != mage:
			other.queue_free()
	player.position = mage.position - Vector2(286, 0)
	await _frames(4)
	var feet := player.position
	var initial := player.health
	var body: CollisionShape2D = player.get_node("CollisionShape2D")
	var upright := body.shape
	_key(KEY_S, true)
	await _frames(12)
	if not _check(player.crouching and player.sprite.frame in Player.FRAMES.crouch
			and body.shape.height == Player.CROUCH_HEIGHT and body.position.y == -Player.CROUCH_HEIGHT / 2
			and feet.distance_to(player.position) < 0.1 and player.get_node("DashStrike").shape == upright,
			"S lowers the body without moving feet or shrinking the dash"):
		return
	await _frames(93)
	var shot := current_scene.get_node_or_null("Fireball")
	if not _check(shot != null and shot.position.x < player.position.x and player.health == initial,
			"A real fireball clears the crouching vampire"):
		return
	_key(KEY_S, false)
	await _frames(112)
	if not _check(not player.crouching and body.shape == upright and player.health == initial - mage.attack_damage,
			"Releasing S restores the standing target for the next shot"):
		return
	mage.queue_free()
	_key(KEY_DOWN, true)
	await _frames(10)
	if not _check(player.crouching, "Down arrow also crouches"):
		return
	var idle_pose := player.sprite.frame
	var poses := {}
	Input.action_press(&"move_right")
	for i in 48:
		await physics_frame
		poses[player.sprite.frame] = true
	Input.action_release(&"move_right")
	await _frames(8)
	if not _check(poses.size() == 8 and poses.has_all(Player.FRAMES.crouch)
			and player.sprite.frame == idle_pose, "Cycle all eight low crouch poses, then hold still"):
		return
	feet = player.position
	var roof := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(44, 8)
	roof.add_child(shape)
	roof.position = player.position - Vector2(0, 32)
	current_scene.add_child(roof)
	await _frames(3)
	_key(KEY_DOWN, false)
	Input.action_press(&"jump")
	await _frames(10)
	Input.action_release(&"jump")
	if not _check(player.crouching and player.is_on_floor(), "Cannot stand or jump into a ceiling"):
		return
	Input.action_press(&"move_right")
	await _frames(18)
	if not _check(player.crouching and player.velocity.x == Player.CROUCH_SPEED, "Move slowly under cover"):
		return
	await _frames(30)
	Input.action_release(&"move_right")
	if not _check(not player.crouching and player.position.x > feet.x + 32, "Stand after clearing cover"):
		return
	_key(KEY_S, true)
	await _frames(12)
	Input.action_press(&"attack")
	await _frames(5)
	Input.action_release(&"attack")
	if not _check(not player.crouching and player.sprite.frame in Player.FRAMES.attack, "Stand to attack"):
		return
	await _frames(24)
	Input.action_press(&"jump")
	await _frames(3)
	Input.action_release(&"jump")
	_key(KEY_S, false)
	if not _check(not player.crouching and player.velocity.y < 0, "Jump out of a crouch"):
		return
	print("Crouch passed: both keys, capsule, fireball dodge, clearance, movement, attack and jump.")
	quit(0)


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", message)
		quit(1)
	return condition
