extends SceneTree

const VAMPIRE_SCENE := preload("res://scenes/player/vampire.tscn")
const HUNTRESS_SCENE := preload("res://scenes/enemies/huntress.tscn")
const KNIGHT_SCENE := preload("res://scenes/enemies/terrible_knight.tscn")
const Player := preload("res://scripts/player.gd")
const Enemy := preload("res://scripts/melee_enemy.gd")

var player: Player
var enemy: Enemy


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not await _check_bodies():
		return
	for armored: bool in [false, true]:
		if not await _check_body_landing(armored) or not await _check_throw_off(armored):
			return
	if not await _air_control():
		return
	if not await _vault(false) or not await _vault(true):
		return
	if not await _load(false, 31.0) or not await _takeoff():
		return
	if not await _load(true, 44.0) or not await _takeoff():
		return
	if not await _check_knight_jump_interval():
		return
	if not await _check_low_ceiling():
		return
	if not await _check_huntress_air_hit():
		return
	if not await _check_huntress_air_hit(true):
		return
	if not await _check_landing(false, Vector2(29.0, 0.0), 85):
		return
	if not await _check_landing(false, Vector2(42.0, 0.0), 100):
		return
	if not await _check_landing(true, Vector2(80.0, 0.0), 75):
		return
	if not await _check_landing(true, Vector2(95.0, 0.0), 100):
		return
	if not await _check_landing(true, Vector2(62.0, -44.0), 100):
		return
	print("Jump combat passed: solid bodies, direct landings, rider throws, controlled vaults, opening leaps, knight recovery, narrow landing, wide slam and dodge.")
	quit(0)


func _check_bodies() -> bool:
	if not await _load(false, -49.0):
		return false
	enemy.set_physics_process(false)
	Input.action_press(&"move_right")
	await _frames(28)
	Input.action_release(&"move_right")
	var body_contact := player.get_last_slide_collision()
	if not _expect(body_contact != null and body_contact.get_collider() == enemy,
		"The vampire's walk is blocked by the living huntress"):
		return false
	Input.action_press(&"move_right")
	Input.action_press(&"jump")
	await _frames(21)
	Input.action_release(&"jump")
	Input.action_release(&"move_right")
	if not _expect(player.position.x > enemy.position.x + 19.0 and enemy.health == 50,
		"A jump clears the living huntress"):
		return false
	player.position = enemy.position - Vector2(20.0, 0.0)
	player.velocity = Vector2.ZERO

	var knight: Enemy = KNIGHT_SCENE.instantiate()
	knight.position = enemy.position + Vector2(85.0, 0.0)
	enemy.get_parent().add_child(knight)
	knight.set_physics_process(false)
	await _frames(3)
	body_contact = knight.move_and_collide(Vector2(-90.0, 0.0))
	if not _expect(body_contact != null and body_contact.get_collider() == enemy,
		"The knight's body is blocked by the huntress"):
		return false

	var swing_frames := ceili((Player.FRAMES["attack"].size() / Player.ATTACK_FPS + Player.ATTACK_RECOVERY) * 60.0) + 3
	for _strike in range(ceili(float(enemy.max_health) / Player.ATTACK_DAMAGE)):
		Input.action_press(&"attack")
		await _frames(17)
		Input.action_release(&"attack")
		await _frames(swing_frames - 17)
	if not _expect(enemy.health == 0 and enemy.collision_layer == 0,
		"The vampire can hit the huntress at body contact and pass after defeat"):
		return false
	knight.queue_free()
	Input.action_press(&"move_right")
	await _frames(23)
	Input.action_release(&"move_right")
	return _expect(player.position.x > enemy.position.x + 20.0, "The defeated huntress no longer blocks movement")


func _check_body_landing(armored: bool) -> bool:
	if not await _load(armored, 0.0, 0.0, 145.0):
		return false
	enemy.passive = true
	if not await _land():
		return false
	var expected := Player.MAX_HEALTH - enemy.attack_damage
	if not _expect(player.health == expected, "%s lands (player %s, enemy %s, remaining HP %d, contacts %d)" % [
		enemy.name, player.position, enemy.position, player.health, enemy.get_slide_collision_count()]):
		return false
	await _frames(12)
	return _expect(player.health == expected, "Standing on the vampire does not repeat landing damage")


func _check_throw_off(armored: bool) -> bool:
	if not await _load(armored, 0.0, 105.0):
		return false
	enemy.passive = true
	enemy.patrol_radius = 0.0
	for _frame in range(65):
		await physics_frame
		if enemy.velocity.y < -160.0:
			if not _expect(enemy.health == enemy.max_health - Player.STOMP_DAMAGE, "One small hit per landing"):
				return false
			if not _expect(player.velocity.y < 0.0, "%s jumps and launches the rider" % enemy.name):
				return false
			await _frames(15)
			return _expect(absf(player.position.x - enemy.position.x) > 30.0 and player.health == Player.MAX_HEALTH,
				"The rider is thrown clear without taking contact damage")
	return _expect(false, "%s should jump when the vampire lands on its head" % enemy.name)


func _air_control() -> bool:
	if not await _load(false, 267.0):
		return false
	enemy.passive = true
	await _frames(3)
	Input.action_press("move_right")
	Input.action_press("jump")
	await _frames(6)
	Input.action_press("attack")
	await _frames(11)
	if not _expect(player.velocity.x == Player.SPEED and player.position.y < 378,
			"Sword in flight preserves the jump even from a standing start"):
		return false
	Input.action_release("jump")
	Input.action_release("attack")
	await _frames(27)
	Input.action_release("move_right")
	if not _expect(player.position.x > 660 and player.is_on_floor(), "Travel at least 120 px in a jump from rest"):
		return false
	player.blood_drinks = Player.BLOOD_TO_UNLOCK_DASH
	Input.action_press("dash")
	await _frames(7)
	Input.action_release("dash")
	Input.action_press("jump")
	await _frames(6)
	Input.action_release("jump")
	return _expect(player.velocity.y < -300, "Jump pressed just before the dash ends is consumed")


func _vault(continue_jump: bool) -> bool:
	if not await _load(false, 0.0, 105.0):
		return false
	enemy.passive = true
	enemy.patrol_radius = 0.0
	for tick in 45:
		await physics_frame
		if player.velocity.y > 320:
			Input.action_press("move_right")
		if player._vault_time > 0:
			break
	if not _expect(enemy.health == enemy.max_health - 2, "A running vault also taps the guard once"):
		return false
	if not _expect(player._vault_time > 0 and player.velocity.x > 0 and enemy.is_on_floor(),
			"A moving rider keeps control and the huntress stays grounded"):
		return false
	await _frames(3)
	if continue_jump:
		Input.action_press("jump")
		await _frames(4)
		Input.action_release("jump")
		if not _expect(player._vault_time == 0 and player.velocity.y < -310, "A fresh tap extends the vault"):
			return false
	else:
		await _frames(23)
		if not _expect(player.is_on_floor() and player.position.x - enemy.position.x < 116,
				"Without a tap the rebound lands on the same small platform"):
			return false
	Input.action_release("move_right")
	return true


func _check_huntress_air_hit(lands_on_player := false) -> bool:
	if not await _load(false, 101.0) or not await _takeoff():
		return false
	if not await _descend(120.0):
		return false
	player.position = enemy.position + Vector2(24.0, 17.0)
	player.velocity = Vector2.ZERO
	await _frames(2)
	if not _expect(not enemy.is_on_floor() and player.health == 85,
		"The huntress deals damage during a leap"):
		return false
	var landing_offset := 0.0 if lands_on_player else 29.0
	player.position = Vector2(enemy._jump_goal_x + landing_offset, 440.0)
	if not await _land():
		return false
	if lands_on_player and not _expect(enemy._is_supported_by(enemy, player), "The huntress lands directly on the vampire"):
		return false
	return _expect(player.health == 85, "Landing near the same target does not deal a second hit")


func _check_low_ceiling() -> bool:
	if not await _load(true, 44.0):
		return false
	var ceiling := StaticBody2D.new()
	ceiling.position = enemy.position + Vector2(0.0, -59.0)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(260.0, 12.0)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	ceiling.add_child(collision)
	current_scene.add_child(ceiling)
	await _frames(5)
	return _expect(enemy._state == Enemy.State.ATTACK and enemy.is_on_floor(),
		"The knight opens with a ground swing when the ceiling blocks the jump")


func _check_knight_jump_interval() -> bool:
	if not await _load(true, 131.0) or not await _takeoff() or not await _land():
		return false
	# Keep the vampire at leap range so the knight always has another valid target.
	for frame in range(220):
		player.position = enemy.position + Vector2(118.0, 0.0)
		player.velocity = Vector2.ZERO
		await physics_frame
		if enemy.velocity.y < -150.0 and enemy._jump_hit_pending:
			return _expect(frame >= 155, "A knight waits over 2.5 seconds after landing before leaping at the vampire again")
	return _expect(false, "The knight can use another attack jump after recovering")


func _check_landing(armored: bool, offset: Vector2, expected_health: int) -> bool:
	if not await _load(armored, 131.0 if armored else 101.0) or not await _takeoff():
		return false
	var goal := enemy._jump_goal_x
	if not await _descend(330.0):
		return false
	player.position = Vector2(goal, 440.0) + offset
	player.velocity = Vector2.ZERO
	if not await _land():
		return false
	if not _expect(player.health == expected_health,
		"Expected %d HP after %s lands near %s, got %d" % [expected_health, enemy.name, offset, player.health]):
		return false
	if armored:
		var impact := enemy.get_node_or_null("KnightGroundImpact") as Sprite2D
		if not _expect(impact != null and impact.texture == enemy.ground_impact_texture
			and impact.global_position.distance_to(enemy.global_position) < 2.0,
			"The knight spawns the asset impact on the landing point even on a miss"):
			return false
		await _frames(12)
		if not _expect(impact.frame > 0, "The impact advances through its sprite frames"):
			return false
		await _frames(29)
		if not _expect(not is_instance_valid(impact), "The impact leaves the scene after playback"):
			return false
	return true


func _load(armored: bool, distance: float, player_drop := 0.0, enemy_drop := 0.0) -> bool:
	var arena := Node2D.new()
	var floor := StaticBody2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(1280, 50)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	floor.position = Vector2(500, 465)
	floor.add_child(collision)
	arena.add_child(floor)
	player = VAMPIRE_SCENE.instantiate()
	player.position = Vector2(270.0 + distance, 440.0 - player_drop)
	arena.add_child(player)
	enemy = (KNIGHT_SCENE if armored else HUNTRESS_SCENE).instantiate()
	enemy.position = Vector2(270.0, 440.0 - enemy_drop)
	arena.add_child(enemy)
	if not _expect(change_scene_to_node(arena) == OK, "Load the jump test arena"):
		return false
	await scene_changed
	return true


func _takeoff() -> bool:
	for _index in range(50):
		await physics_frame
		if enemy._state == Enemy.State.ATTACK:
			return _expect(false, "%s should leap before its first ground swing" % enemy.name)
		if not enemy.is_on_floor() and enemy.velocity.y < -150.0 and enemy._jump_hit_pending:
			return _expect(player.health == 100, "The jump begins before the attack hits")
	return _expect(false, "%s starts an attack jump on a flat corridor" % enemy.name)


func _land() -> bool:
	for _index in range(50):
		await physics_frame
		if enemy.is_on_floor():
			return true
	return _expect(false, "%s lands after the jump" % enemy.name)


func _descend(speed: float) -> bool:
	for _index in range(55):
		await physics_frame
		if enemy.velocity.y >= speed:
			return true
	return _expect(false, "%s descends at %s before landing" % [enemy.name, speed])


func _frames(count: int) -> void:
	for _index in range(count):
		await physics_frame


func _expect(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", message)
		quit(1)
	return condition
