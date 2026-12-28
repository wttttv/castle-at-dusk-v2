extends SceneTree

const BASEMENT := "res://scenes/levels/01_basement.tscn"
const HUNTRESS := preload("res://scenes/enemies/huntress.tscn")
const Player := preload("res://scripts/player.gd")
const Enemy := preload("res://scripts/melee_enemy.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not _expect(change_scene_to_file(BASEMENT) == OK, "Load the basement"):
		return
	await scene_changed
	var level := current_scene
	var player: Player = level.get_node("Vampire")
	var normal_scale := player.sprite.scale
	var tutorial: Enemy = level.get_node("Enemies/CellHuntress")
	tutorial.finish_drain()
	tutorial.take_damage(25)
	await _frames(4)
	player.blood_drinks = 6
	player.feed_cooldown_remaining = 3.0
	player.dash_cooldown_remaining = 1.2
	player.position = Vector2(340, 916)
	player.velocity = Vector2.ZERO
	await _frames(5)
	if not _expect(player.is_on_floor(), "Stand on the platform above the first gap"):
		return
	var platform := player.position
	var health := player.health
	var feed_cooldown := player.feed_cooldown_remaining
	var dash_cooldown := player.dash_cooldown_remaining
	player.position = Vector2(278, 1190)
	player.velocity = Vector2(100, 900)
	await _frames(2)
	if not _expect(current_scene == level and player.position.distance_to(platform) < 3.0
			and player.velocity.length() < 30.0 and player.health == health - 15,
			"Return to the upper platform, clear fall momentum and charge 15 HP"):
		return
	var bar: ProgressBar = level.get_node("HUD/Top/Health/Bar")
	if not _expect(tutorial.health == 0 and player.blood_drinks == 6
			and absf(player.feed_cooldown_remaining - feed_cooldown) < 0.06
			and absf(player.dash_cooldown_remaining - dash_cooldown) < 0.06
			and bar.value == player.health, "Preserve defeated enemies, blood, cooldowns and HUD"):
		return
	var particles: CPUParticles2D = player.get_node("ReappearParticles")
	if not _expect(player._fall_reappear > 0.7 and player.sprite.self_modulate.a == 0
			and player.sprite.scale == normal_scale and player._return_origin.y > 64,
			"The hero stays hidden during takeoff, with no sprite stretch"):
		return

	var protected_health := player.health
	player.take_damage(25)
	player.throw_off(-1.0)
	if not _expect(player.health == protected_health and player.velocity.length() < 30.0,
			"Return protection blocks enemy damage and throws"):
		return
	await _frames(18)
	player.take_damage(25)
	if not _expect(player.health == protected_health, "Protection is still active after 0.3 seconds"):
		return
	var progress := player.return_progress()
	var flight := Player.ReturnFlight.center(player._return_origin, progress)
	if not _expect(flight.y < player._return_origin.y and progress > 0.32 and progress < 0.56,
			"The flock climbs over several frames"):
		return
	paused = true
	await _frames(8)
	paused = false
	if not _expect(is_equal_approx(progress, player.return_progress()), "Pause holds the flight"):
		return
	await _frames(16)
	if not _expect(particles.emitting and player.sprite.self_modulate.a > 0 and player.sprite.self_modulate.a < 1,
			"The burst and kneeling silhouette coincide with the bats' arrival"):
		return
	if "--preview" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/fall_recovery_preview.png")
	await _frames(15)
	if not _expect(player._fall_reappear == 0 and player._fall_invulnerability > 0.4,
			"Control resumes with half a second of protection"):
		return
	await _frames(32)
	player.take_damage(1)
	if not _expect(player.health == protected_health - 1
			and player.get_collision_layer_value(Player.PLAYER_LAYER) and player.collision_mask == 5
			and player.sprite.scale.is_equal_approx(normal_scale) and player.sprite.self_modulate.a == 1.0,
			"Damage, solid collisions and full visibility return after half a second"):
		return

	# The last patch of stone before the edge must remain the return point.
	player.position = Vector2(395, 916)
	player.velocity = Vector2.ZERO
	await _frames(3)
	player.position = Vector2(415, 1190)
	await _frames(2)
	if not _expect(player.position.distance_to(platform) < 3.0 and player.health == protected_health - 16,
			"An unsafe ledge never overwrites the platform return point"):
		return
	await _frames(80)

	# Standing on an enemy must not record its head as the latest platform.
	var hunter := HUNTRESS.instantiate() as Enemy
	hunter.position = Vector2(607, 816)
	hunter.passive = true
	level.get_node("Enemies").add_child(hunter)
	hunter.set_physics_process(false)
	player.position = hunter.position - Vector2(0, 36.0)
	player.velocity = Vector2.ZERO
	await _frames(5)
	if not _expect(player.is_on_floor(), "Stand on a solid enemy's head"):
		return
	player.position = Vector2(280, 1190)
	await _frames(2)
	if not _expect(player.position.distance_to(platform) < 3.0,
			"Return to stone after a fall from an enemy's head"):
		return
	await _frames(80)
	if not _expect(player._try_start_dash(1.0), "Start an unlocked dash"):
		return
	player.position = Vector2(280, 1190)
	await _frames(2)
	if not _expect(player._dash_time < 0.0 and not player.get_node("DashParticles").emitting
			and player._fall_invulnerability > 0.4, "Falling cancels an active dash and grants return protection"):
		return
	await _frames(80)

	var settings := root.get_node("CastleSave")
	settings.set_option("motion", false)
	player.position = Vector2(280, 1190)
	await _frames(3)
	if not _expect(player._fall_reappear > 0 and player._fall_reappear <= Player.REDUCED_RETURN
			and not particles.visible and player.sprite.scale == normal_scale, "Reduced motion uses a short fade"):
		return
	await _frames(46)
	settings.set_option("motion", true)
	player.health = 15
	player.position = Vector2(280, 1190)
	await _frames(2)
	if not _expect(player.health == 0 and current_scene == level and player.position.y < 920.0,
			"A fatal fall returns to the platform and begins the normal defeat animation"):
		return
	await _frames(93)
	if not _expect(current_scene != level and current_scene.scene_file_path == BASEMENT,
			"Losing the last 15 HP follows normal death handling"):
		return
	print("Fall recovery passed: upper platform, 15 HP, bat flight, reduced motion, 0.5 second protection, ledges, enemy heads, dash cancellation and death.")
	quit(0)


func _frames(count: int) -> void:
	for _index in range(count):
		await physics_frame


func _expect(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", message)
		quit(1)
	return condition
