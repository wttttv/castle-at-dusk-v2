extends SceneTree

const BASEMENT := "res://scenes/levels/01_basement.tscn"
const Player := preload("res://scripts/player.gd")
const Enemy := preload("res://scripts/melee_enemy.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not _expect(change_scene_to_file(BASEMENT) == OK, "Load the basement"):
		return
	await scene_changed
	var player: Player = current_scene.get_node("Vampire")
	var hud := current_scene.get_node("HUD")
	var icon: TextureProgressBar = hud.get_node("Abilities/Feed/Icon")
	var start_health := player.health
	if not _expect(start_health == 85 and hud.health_bar.value == 85 and player.max_health == 100,
		"The vampire starts the basement wounded"):
		return
	var tutorial: Enemy = current_scene.get_node("Enemies/CellHuntress")
	var hunter: Enemy = current_scene.get_node("Enemies/PassageHuntress")
	var knight: Enemy = current_scene.get_node("Enemies/ServiceKnight")
	hunter.take_damage(25)
	knight.take_damage(52)
	if not _expect(tutorial.health == 25 and tutorial.max_health == 50 and tutorial.is_drainable()
		and not hunter.is_drainable() and not knight.is_drainable(), "Only the tutorial enemy is eligible on the boundary"):
		return
	hunter.take_damage(1)
	knight.take_damage(1)
	if not _expect(hunter.is_drainable() and knight.is_drainable(), "A huntress at 24 HP and a knight at 22 HP qualify"):
		return
	await _frames(7)
	if not _expect(tutorial.blood_pulse_scale == 1.0 and icon.scale == Vector2.ONE, "The drops stay still at spawn outside the hint radius"):
		return
	player.position = tutorial.position - Vector2(69.0, 0.0)
	await _frames(5)
	if not _expect(tutorial.blood_pulse_scale > 1.0 and icon.scale.x > 1.0,
		"Both drops start pulsing before the vampire enters feeding range"):
		return
	await _press_feed()
	if not _expect(not tutorial.is_being_drained(), "Right-click out of range does nothing"):
		return
	player.position = tutorial.position - Vector2(32, 0)
	await _frames(90)
	if not _expect(player.health == start_health and tutorial.health == 25, "The nearby tutorial huntress stays passive"):
		return
	player.position = tutorial.position - Vector2(32, 0)
	await _frames(2)
	player.velocity.x = 96.0
	await _press_feed()
	if not _expect(tutorial.is_being_drained() and player._feed_target == tutorial
		and player.health == start_health and is_zero_approx(player.velocity.x), "Right-click stops the player and starts the channel"):
		return
	var channel_x := player.position.x
	Input.action_press(&"move_right")
	await _frames(4)
	Input.action_release(&"move_right")
	if not _expect(is_equal_approx(player.position.x, channel_x), "Movement input does not break the channel"):
		return
	player.take_damage(2)
	if not _expect(not tutorial.is_being_drained() and player.feed_cooldown_remaining == 0.0,
		"Damage interrupts the channel and releases the target"):
		return
	await _press_feed()
	await _frames(30)
	var healed_health := mini(Player.MAX_HEALTH, start_health - 2 + roundi(Player.MAX_HEALTH * Player.FEED_HEAL_FRACTION))
	if not _expect(tutorial.health == 0 and tutorial.collision_layer == 0 and player.health == healed_health
		and player.feed_cooldown_remaining > Player.FEED_COOLDOWN - 0.1,
		"Completion defeats the target, restores the configured HP and starts the cooldown"):
		return
	var first_fill := icon.value
	if not _expect(first_fill < 0.08, "The feeding icon darkens at the start of cooldown"):
		return
	if not _expect(icon.scale == Vector2.ONE, "The feeding icon stops pulsing when the nearby enemy is defeated"):
		return

	hunter.position = tutorial.position + Vector2(2, 0)
	hunter.passive = true
	await _frames(8)
	await _press_feed()
	if not _expect(hunter.health == 24 and not hunter.is_being_drained() and icon.value > first_fill,
		"The cooldown blocks a second drain and the icon fills as the cooldown elapses"):
		return
	current_scene.elapsed = 42.0
	await _frames(130)
	if not _expect(player.max_health == Player.MAX_HEALTH and player.health == healed_health,
		"The change to night has no effect in the basement"):
		return
	current_scene.elapsed = 86.0
	await _frames(130)
	if not _expect(player.max_health == Player.MAX_HEALTH and player.health == healed_health,
		"Daylight also has no effect in the basement"):
		return
	var remaining := player.feed_cooldown_remaining
	var exit: Area2D = current_scene.get_node("Exit")
	player.position = exit.global_position
	player.velocity = Vector2.ZERO
	await scene_changed
	player = current_scene.get_node("Vampire")
	var health_bar: ProgressBar = current_scene.get_node("HUD/Top/Health/Bar")
	var day_entry_health := mini(healed_health, Player.DAY_MAX_HEALTH)
	if not _expect(current_scene.get("chapter") == 2 and player.health == day_entry_health and health_bar.value == day_entry_health
		and health_bar.max_value == Player.DAY_MAX_HEALTH
		and absf(player.feed_cooldown_remaining - remaining) < 0.12,
		"The exit preserves HP and cooldown and applies daylight on the floor with windows"):
		return
	var continue_button: Button = current_scene.get_node("HUD/Pause/Shade/Center/Card/Daylight/Continue")
	continue_button.pressed.emit()
	for enemy: Enemy in get_nodes_in_group(&"enemies"):
		enemy.passive = true
	await _frames(ceilf(remaining * 60.0) + 2)
	icon = current_scene.get_node("HUD/Abilities/Feed/Icon")
	if not _expect(player.feed_cooldown_remaining == 0.0 and is_equal_approx(icon.value, 1.0),
		"The cooldown runs out and the icon is fully filled"):
		return
	knight = current_scene.get_node("Enemies/EntryKnight")
	knight.take_damage(53)
	player.health = 60
	player.position = knight.position - Vector2(32, 0)
	await _frames(2)
	await _press_feed()
	await _frames(31)
	var day_healed := 60 + Player.DAY_FEED_HEAL
	if not _expect(knight.health == 0 and player.health == day_healed and health_bar.value == day_healed,
		"The ability can be used again and heals less in daylight"):
		return
	current_scene.elapsed = 130.0
	await _frames(130)
	if not _expect(player.max_health == Player.MAX_HEALTH and health_bar.max_value == Player.MAX_HEALTH
		and player.health == day_healed, "Night restores the limit without awarding HP"):
		return
	player.health = 94
	current_scene.elapsed = 174.0
	await _frames(130)
	if not _expect(player.health == Player.DAY_MAX_HEALTH and health_bar.value == Player.DAY_MAX_HEALTH
		and health_bar.max_value == Player.DAY_MAX_HEALTH, "Dawn caps existing HP at 85 and updates the bar"):
		return
	print("Blood drain passed: thresholds, tutorial, range, interruption, healing, cooldown HUD and level transition.")
	quit(0)


func _press_feed() -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await physics_frame
	var release := event.duplicate() as InputEventMouseButton
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()
	await physics_frame


func _frames(count: int) -> void:
	for _index in range(count):
		await physics_frame


func _expect(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", message)
		quit(1)
	return condition
