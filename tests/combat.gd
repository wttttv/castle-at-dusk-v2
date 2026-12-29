extends SceneTree

const LEVELS := ["01_basement", "02_guard_wing", "03_grand_gallery", "04_outer_walk", "05_throne_room"]
const COUNTS := [6, 8, 13, 8, 7]
const Player := preload("res://scripts/player.gd")
const Enemy := preload("res://scripts/melee_enemy.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var clock := root.get_node("CastleClock")
	clock.process_mode = Node.PROCESS_MODE_DISABLED
	clock.set("night", 1.0)
	if not await _check_player_input():
		return
	if not await _check_extended_pursuit():
		return
	for index in range(LEVELS.size()):
		if not await _load(index) or not await _check_patrols(COUNTS[index]):
			return
	if not await _check_jump(0, "CellHuntress", Vector2(211, 960), Vector2(337, 916)):
		return
	if not await _check_jump(2, "FirstBalconyKnight", Vector2(1254, 394), Vector2(1410, 386)):
		return
	if not await _check_knight() or not await _check_follow_through():
		return
	if not await _load(0):
		return
	var player: Player = current_scene.get_node("Vampire")
	var hunter: Enemy = current_scene.get_node("Enemies/PassageHuntress")
	var initial_health := player.health
	hunter._jump_attack_in = 10.0
	_freeze_other_enemies(hunter)
	var start := hunter.position.x
	player.position = hunter.position + Vector2(-96, 0)
	var sprite: Sprite2D = hunter.get_node("Sprite")
	var winding_up := func() -> bool: return sprite.frame_coords.y == Enemy.Pose.STRIKE
	if not _expect(await _until(winding_up, 95) and hunter.position.x < start and player.health == initial_health,
		"The huntress approaches and winds up before dealing damage"):
		return
	player.position = hunter.position + Vector2(35, 0)
	await _frames(32)
	if not _expect(player.health == initial_health, "Moving behind the windup avoids the attack"):
		return
	if not _expect(await _until(func() -> bool: return player.health < initial_health, 95),
		"The next swing can hit the vampire"):
		return
	var bar: ProgressBar = current_scene.get_node("HUD/Top/Health/Bar")
	var after_hit := initial_health - hunter.attack_damage
	if not _expect(player.health == after_hit and bar.value == after_hit, "One spear hit deals 15 damage and updates HP"):
		return
	await _frames(2)
	if not _expect(player.sprite.rotation > 0.07, "The vampire recoils away from the spear"):
		return

	player.position = hunter.position + Vector2(-35, 0)
	_click(true)
	await _frames(14)
	_click(false)
	if not _expect(hunter.health == hunter.max_health - Player.ATTACK_DAMAGE
		and absf(sprite.rotation) > 0.07 and sprite.frame_coords.y == Enemy.Pose.RECOIL,
		"The vampire's sword damages and interrupts the huntress"):
		return
	for _strike in range(ceili(float(hunter.health) / Player.ATTACK_DAMAGE)):
		if not await _wait_for_attack(player):
			return
		_click(true)
		await _frames(14)
		_click(false)
	if not _expect(hunter.health == 0 and hunter.collision_layer == 0 and sprite.frame_coords.y == Enemy.Pose.ASH,
		"The final sword hit defeats the huntress and disables her hitbox"):
		return

	if not await _load(0):
		return
	var original_id := current_scene.get_instance_id()
	player = current_scene.get_node("Vampire")
	hunter = current_scene.get_node("Enemies/PassageHuntress")
	_freeze_other_enemies(hunter)
	player.position = hunter.position + Vector2(-35, 0)
	if not _expect(await _until(func() -> bool: return player.health == 0, 545), "Repeated hits reduce HP to zero"):
		return
	await _frames(8)
	if not _expect(current_scene.get_instance_id() == original_id and player.sprite.frame in Player.FRAMES.defeat,
		"The vampire plays a defeat pose before the level reloads"):
		return
	var reloaded := func() -> bool: return current_scene != null and current_scene.get_instance_id() != original_id
	if not _expect(await _until(reloaded, 45), "The floor reloads when the defeat animation finishes"):
		return
	player = current_scene.get_node("Vampire")
	bar = current_scene.get_node("HUD/Top/Health/Bar")
	if not _expect(current_scene.get("chapter") == 1 and player.health == initial_health and bar.value == initial_health,
		"The basement restarts with its configured HP"):
		return
	print("Combat passed: 41 placements, patrols, pursuit up a step and over a gap, damage and restart.")
	quit(0)


func _check_player_input() -> bool:
	if not await _load(1):
		return false
	for enemy in current_scene.get_node("Enemies").get_children():
		enemy.queue_free()
	var player: Player = current_scene.get_node("Vampire")
	var attack_icon: TextureProgressBar = current_scene.get_node("HUD/Abilities/Attack/Icon")
	await _frames(3)
	_key(KEY_D, true)
	await _frames(1)
	if not _expect(player.velocity.x > 0.0 and player.velocity.x < Player.SPEED, "Running accelerates over several steps"):
		return false
	_key(KEY_A, true)
	await _frames(1)
	if not _expect(player.sprite.flip_h and player.sprite.frame in Player.FRAMES.run,
		"The latest direction wins while reversing (facing %s, frame %d, velocity %s)" % [
			player._facing, player.sprite.frame, player.velocity.x]):
		return false
	_key(KEY_A, false)
	_key(KEY_D, false)
	await _frames(2)
	if not _expect(is_zero_approx(player.velocity.x) and player._animation == "run",
		"The run pose survives a brief neutral gap at zero speed"):
		return false
	_key(KEY_D, true)
	await _frames(14)
	_key(KEY_D, false)
	await _frames(2)
	if not _expect(player.velocity.x > 0.0 and player.velocity.x < Player.SPEED and player.sprite.frame in Player.FRAMES.run,
		"A short input gap preserves momentum and the run pose"):
		return false
	_key(KEY_D, true)
	await _frames(5)
	_click(true)
	await _frames(8)
	_click(false)
	if not _expect(is_equal_approx(player.velocity.x, Player.SPEED * Player.ATTACK_MOVE_FACTOR),
		"A moving vampire slows during the sword swing"):
		return false
	if not _expect(attack_icon.value == 0.0, "The attack icon darkens during a swing"):
		return false
	if not _expect(await _until(func() -> bool: return player._attack_recovery > 0.0, 24), "Recovery starts after the swing"):
		return false
	var recovery_frames := ceili(Player.ATTACK_RECOVERY * 60.0)
	var near_ready := func() -> bool: return player._attack_recovery <= 0.06
	if not _expect(await _until(near_ready, recovery_frames + 2) and attack_icon.value > 0.0 and attack_icon.value < 1.0,
		"The attack icon fills during the real cooldown"):
		return false
	_click(true)
	await _frames(2)
	_click(false)
	if not _expect(player._attack_time < 0.0, "The cooldown prevents an immediate second swing"):
		return false
	if not _expect(await _until(func() -> bool: return player._attack_time >= 0.0, 7),
		"A click near the end of the cooldown starts the next swing when ready"):
		return false
	_key(KEY_D, false)
	await _frames(42)
	return _expect(is_zero_approx(player.velocity.x) and player.sprite.frame in Player.FRAMES.idle and is_equal_approx(attack_icon.value, 1.0),
		"The vampire settles into idle and the attack icon returns to ready")


func _check_jump(level_index: int, enemy_name: String, start: Vector2, destination: Vector2) -> bool:
	if not await _load(level_index):
		return false
	var player: Player = current_scene.get_node("Vampire")
	var enemy: Enemy = current_scene.get_node("Enemies/" + enemy_name)
	var initial_health := player.health
	enemy.passive = false
	player.position = destination
	enemy.position = start
	_freeze_other_enemies(enemy)
	var rising := func() -> bool: return enemy.velocity.y < -150.0
	if not _expect(await _until(rising, 130) and player.health == initial_health,
		"%s notices the player across terrain and takes off" % enemy_name):
		return false
	var landed := func() -> bool:
		return enemy.is_on_floor() and absf(enemy.position.y - destination.y) < 1.0 and absf(enemy.position.x - destination.x) < 75.0
	if not _expect(await _until(landed, 100), "%s lands on the intended platform at %s" % [enemy_name, enemy.position]):
		return false
	return _expect(await _until(func() -> bool: return player.health < initial_health, 110),
		"%s can resume the fight after landing" % enemy_name)


func _check_extended_pursuit() -> bool:
	if not await _load(1):
		return false
	var player: Player = current_scene.get_node("Vampire")
	var hunter: Enemy = current_scene.get_node("Enemies/UpperCorridorHuntress")
	_freeze_other_enemies(hunter)
	hunter._spawn = Vector2(200, 440)
	hunter.position = Vector2(440, 440)
	hunter._jump_attack_in = 10.0
	player.position = Vector2(537, 440)
	return _expect(await _until(func() -> bool: return player.health == 85, 90) and hunter.position.x > 460.0,
		"The huntress crosses the old patrol leash and strikes a visible target")


func _check_knight() -> bool:
	if not await _load(1):
		return false
	var knight: Enemy = current_scene.get_node("Enemies/BridgeKnight")
	knight._jump_attack_in = 10.0
	_freeze_other_enemies(knight)
	var player: Player = current_scene.get_node("Vampire")
	player.position = knight.position + Vector2(-44, 0)
	var sword := knight.get_node("Sprite") as Sprite2D
	var winding_up := func() -> bool: return sword.frame_coords.y == Enemy.Pose.STRIKE
	if not _expect(knight.health == 75 and await _until(winding_up, 25), "Knight readies his own sword animation"):
		return false
	player.position = knight.position + Vector2(43, 0)
	await _frames(22)
	if not _expect(player.health == 100, "Moving behind the knight during windup avoids his swing"):
		return false
	if not _expect(await _until(func() -> bool: return player.health < 100, 128)
		and player.health == 75 and sword.frame_coords == Vector2i(4, Enemy.Pose.STRIKE), "The knight deals 25 HP on the contact frame"):
		return false
	player.position = knight.position + Vector2(-38, 0)
	knight._cooldown = 10.0
	for strike in range(ceili(float(knight.max_health) / Player.ATTACK_DAMAGE)):
		if not await _wait_for_attack(player):
			return false
		_click(true)
		await _frames(14)
		_click(false)
		var remaining := maxi(0, knight.max_health - (strike + 1) * Player.ATTACK_DAMAGE)
		if not _expect(knight.health == remaining, "The sword reduces knight HP to %d (got %d)" % [remaining, knight.health]):
			return false
	await _frames(48)
	return _expect(not is_instance_valid(knight), "The defeated knight fades out")


func _check_follow_through() -> bool:
	if not await _load(1):
		return false
	var knight: Enemy = current_scene.get_node("Enemies/BridgeKnight")
	var hero: Player = current_scene.player
	hero.blood_drinks = 5
	hero.buy_skill(Player.Blood.PARRY)
	knight._jump_attack_in = 10.0
	_freeze_other_enemies(knight)
	hero.position = knight.position - Vector2(40, 0)
	Input.action_press("attack")
	await _frames(55)
	Input.action_release("attack")
	if not _expect(knight.health == knight.max_health - 2 * Player.ATTACK_DAMAGE and hero.health == 75,
			"Holding attack trades the second slash with the descending sword"):
		return false
	if not await _until(func() -> bool:
			return knight._state == Enemy.State.ATTACK and knight._elapsed < knight.wind_up \
				and knight._elapsed >= knight.wind_up - 0.075, 115):
		return _expect(false, "Knight readies a second blow")
	Input.action_press("attack")
	await _frames(8)
	Input.action_release("attack")
	return _expect(knight._stun > 0 and hero.health == 75, "A fresh parry beats the armored follow-through")


func _freeze_other_enemies(active_enemy: Enemy) -> void:
	for other in active_enemy.get_parent().get_children():
		if other != active_enemy:
			other.set_physics_process(false)


func _wait_for_attack(player: Player) -> bool:
	var frames := ceili((Player.FRAMES["attack"].size() / Player.ATTACK_FPS + Player.ATTACK_RECOVERY) * 60.0) + 3
	return _expect(await _until(func() -> bool: return player.attack_readiness() == 1.0, frames),
		"The attack becomes ready for the next hit")


func _check_patrols(count: int) -> bool:
	var player := current_scene.get_node("Vampire") as CharacterBody2D
	player.set_physics_process(false)
	var enemies := current_scene.get_node("Enemies").get_children()
	if not _expect(enemies.size() == count, "Expected enemy count on %s" % current_scene.name):
		return false
	var starts: Array[Vector2] = []
	for hunter: Enemy in enemies:
		starts.append(hunter.position)
	await _frames(160)
	for index in range(enemies.size()):
		var hunter: Enemy = enemies[index]
		var traveled := absf(hunter.position.x - starts[index].x)
		if hunter.patrol_radius == 0.0:
			if not _expect(traveled < 0.1 and hunter.is_on_floor(), "%s guards its post" % hunter.name):
				return false
			continue
		if not _expect(traveled > 1.0 and traveled <= hunter.patrol_radius + 0.1
			and hunter.is_on_floor(), "%s patrols the platform" % hunter.name):
			return false
	return true


func _load(index: int) -> bool:
	var path := "res://scenes/levels/%s.tscn" % LEVELS[index]
	if not _expect(change_scene_to_file(path) == OK, "Load %s" % LEVELS[index]):
		return false
	await scene_changed
	return true


func _click(pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	Input.parse_input_event(event)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _until(condition: Callable, limit: int) -> bool:
	for _frame in range(limit):
		await physics_frame
		if condition.call():
			return true
	return false


func _frames(count: int) -> void:
	for _frame in range(count):
		await physics_frame


func _expect(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", message)
		quit(1)
	return condition
