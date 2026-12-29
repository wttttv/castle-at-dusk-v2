extends SceneTree

const Pilot := preload("res://tests/support/wing_driver.gd")
const Keeper := preload("res://scripts/crown_guardian.gd")
const LOCATIONS := ["12_thorn_garden", "13_star_clock", "14_raven_eyrie",
		"15_copper_belfry", "16_lunar_archive", "17_ice_spire"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.get_node("CastleClock").process_mode = Node.PROCESS_MODE_DISABLED
	for i in LOCATIONS.size():
		if change_scene_to_file("res://scenes/levels/%s.tscn" % LOCATIONS[i]) != OK:
			_expect(false, "Scene missing")
			return
		await scene_changed
		await _frames(205)
		var stage := current_scene
		var hero: CharacterBody2D = stage.player
		print("  ", stage.level_title, " start HP ",hero.health, " / ",hero.max_health, " shards ",stage.crown_count(), " pos ",hero.position)
		if not _expect(hero.health == hero.max_health and stage.crown_count() == i % 3
				and not stage.guardian.active, "Entrance is safe and previous shards persist"):
			return
		var checkpoint: Vector2 = stage.get_node("CheckpointAnchor").position
		hero.position = checkpoint
		hero.health = 10
		hero.blood_drinks = 9
		await _frames(6)
		if not _expect(stage._beacon.lit and hero.health == hero.max_health, "Midpoint heals"):
			return
		hero.take_damage(999)
		await scene_changed
		await _frames(205)
		stage = current_scene
		hero = stage.player
		if not _expect(hero.position.distance_to(checkpoint) < 3 and hero.health == hero.max_health
				and hero.blood_drinks == 9, "Midpoint is a safe respawn"):
			return
		var gate: Vector2 = stage._gate
		hero.position = gate
		await _frames(5)
		var guard: Keeper = stage.guardian
		if not _expect(guard.active and not guard.is_drainable() and not guard.can_receive_ward(),
				"Guardian wakes, cannot be drained or enchanted"):
			return
		stage._reach_exit(hero)
		if not _expect(stage.exit_locked() and not stage._changing_scene, "Live guardian bars the door"):
			return
		await _frames(210)
		if not _expect(guard.guard_up and not guard.take_damage(20, "sword"), "Read the shield"):
			return
		var before := guard._elapsed
		paused = true
		await _frames(20)
		paused = false
		if not _expect(is_equal_approx(guard._elapsed, before), "Pause stops the telegraph"):
			return
		await _frames(160)
		if not _expect(hero.health < hero.max_health, "Standing still is unsafe"):
			return
		hero.take_damage(999)
		await scene_changed
		await _frames(6)
		stage = current_scene
		hero = stage.player
		guard = stage.guardian
		if not _expect(stage.deaths == 2 and hero.position.distance_to(gate) < 3
				and guard.active and guard.health == guard.max_health, "Restart the duel at its own checkpoint"):
			return
		var pilot := Pilot.new()
		var hit := false
		var echo := false
		var moves := {}
		for tick in 3400:
			await physics_frame
			if stage != current_scene or not is_instance_valid(guard) or not guard.active:
				break
			var cell: Vector2i = guard.get_node("Sprite").frame_coords
			var glide := guard.move == Keeper.Move.RELEASE and guard.duel.kind == Keeper.Duel.Kind.FLIGHT
			var row := 12 if glide else i % 3 + 3 * guard.move
			if not _expect(cell.y == row and cell.x in range(8), "Wind-up and release match the active stage"):
				return
			moves[guard.move] = true
			if guard.move == Keeper.Move.AIM and guard._echo:
				echo = true
			if hero.health < hero.max_health and not hit:
				print("  Contact ", guard.realm, " move ", guard.move, " duel ", guard.duel.kind,
					" time ", guard._elapsed, " pos ", hero.position, " boss ", guard.position, " wave ", guard.wave.time)
				hit = true
			pilot.drive(stage, hero)
		pilot.release()
		if not _expect(not hit and is_instance_valid(guard) and guard.health == 0
				and stage.crown_count() == i % 3 + 1 and stage.kills == 1, "Each attack is avoidable and awards one shard"):
			return
		if not _expect(moves.size() == 4, "Distinct idle, charge, release and movement poses"):
			return
		if not _expect(echo == (i == 2), "The second dive is telegraphed on low health"):
			return
		await _frames(57)
		if not _expect(not is_instance_valid(guard) and not stage.exit_locked(), "Guardian departs and the exit opens"):
			return
	print("Crown wings passed: six safe entries, twelve checkpoints, warnings, shielding, no-hit duels and three shards.")
	quit(0)


func _frames(count: int) -> void:
	for frame in count:
		await physics_frame


func _expect(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL in ", current_scene.name, ": ", message)
		quit(1)
	return condition
