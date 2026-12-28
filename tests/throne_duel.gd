extends SceneTree

const Pilot := preload("res://tests/support/duel_driver.gd")
const Regent := Pilot.Boss
const Magic := Pilot.Magic
const Player := Pilot.Player
const THRONE := "res://scenes/levels/05_throne_room.tscn"
var _victories := 0
var _harm := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Keep the HP cap constant while we count exactly which attacks land.
	root.get_node("CastleClock").process_mode = Node.PROCESS_MODE_DISABLED
	for reflect in [false, true]:
		if not await _duel(reflect):
			return
	if not await _retry():
		return
	print("Throne passed: all spells, all stages, six locks, sword parries and phase retries.")
	quit(0)


func _duel(reflect: bool) -> bool:
	if not _expect(change_scene_to_file(THRONE) == OK, "Load the throne room"):
		return false
	await scene_changed
	var stage := current_scene
	var boss: Regent = stage.regent
	var hero: Player = stage.player
	if reflect:
		hero.blood_drinks = 20
		hero.skills.restore([Player.Blood.PARRY, Player.Blood.PARRY], 20)
	for enemy in stage.get_node("Enemies").get_children():
		if enemy != boss:
			enemy.queue_free()
	await _frames(250)
	if not _expect(not boss.active and boss.is_on_floor() and not boss.take_damage(5, "sword"),
			"The boss waits for the player"):
		return false
	hero.position = Vector2(1652, 524)
	_victories = 0
	_harm = 0
	boss.slain.connect(func(): _victories += 1)
	hero.health_delta.connect(func(change): _harm += maxi(0, -change))
	var pilot := Pilot.new()
	pilot.take_first = not reflect
	pilot.reflect = reflect
	var perches := {}
	var phases := {}
	var seals := {}
	var last_cast := Magic.Spell.NONE
	var flights := {}
	var return_hp := -1
	for frame in 6400:
		await physics_frame
		if _victories:
			pilot.release()
			if not _expect(boss.health == 0 and not boss.active and perches.size() == 3 and phases.size() == 3
					and pilot.seen.size() == 4 and seals.size() == 2, "All perches, phases, locks and threats"):
				return false
			if reflect and not _expect(flights.size() == 2, "Both blade heights return to the regent"):
				return false
			if not _expect(_harm == (0 if reflect else boss.attack_damage) and stage.parries >= (3 if reflect else 0),
					"Only the deliberately skipped dodge can cause damage (%d harm, %d parries)" % [_harm, stage.parries]):
				return false
			await _frames(76)
			if not _expect(_victories == 1 and not is_instance_valid(boss), "One death and clean despawn"):
				return false
			print("Regent defeated in %.1f s. Volleys %d, parries %d, damage taken %d." % [
				frame / 60.0, pilot.volleys, stage.parries, _harm])
			return true
		if not _expect(stage == current_scene and hero.health > 0, "Survive the duel"):
			return false
		if not boss.active:
			continue
		perches[boss._perch] = true
		phases[boss.phase] = true
		if boss._ritual == Regent.Ritual.BONDS:
			seals[boss.phase] = true
			if not _expect(boss.health == (3 - boss.phase) * Regent.HEALTH_PER_PHASE
					and not boss.take_damage(999, "sword"), "No phase can be skipped"):
				return false
		if boss.magic.kind != last_cast:
			last_cast = boss.magic.kind
			if last_cast != Magic.Spell.NONE:
				var hp := boss.health
				if not _expect(not boss.take_damage(10, "dash") and boss.health == hp
						and not boss.is_drainable(), "Barrier blocks damage and feeding"):
					return false
				for point in boss.magic.marks:
					var real: Dictionary = boss._terrain_ray(Vector2(point.x, 280), Vector2(point.x, 600))
					if not _expect(not real.is_empty() and real.position.distance_to(point) < 1.5, "Telegraph follows stairs"):
						return false
		if boss.magic.is_blade() and boss.magic.returned:
			if return_hp < 0:
				return_hp = boss.health
				if not _expect(boss.magic.z_index > maxi(boss.z_index, hero.z_index), "Riposte must clear both sprites"):
					return false
				if absf(boss.position.x - boss.magic._return_from.x) < 70:
					var peak := boss.magic._flight(0.5)
					if not _expect(peak.y < boss.position.y - 113 and absf(peak.x - boss.position.x) > 40,
							"Point-blank reflection must clear the crown"):
						return false
			if not _expect(return_hp == boss.health, "Deflecting cannot hurt the regent before contact"):
				return false
			if boss.magic.blade_position().distance_to(boss.magic._return_from) > 20:
				flights[boss.magic.kind] = true
		elif return_hp >= 0:
			if not _expect(boss.health < return_hp, "One hit when the blade arrives"):
				return false
			return_hp = -1
		pilot.drive(boss, hero)
	return _expect(false, "Could not finish the duel within 106 seconds")


func _retry() -> bool:
	change_scene_to_file(THRONE)
	await scene_changed
	current_scene.player.position = Vector2(1652, 524)
	await _frames(3)
	for phase in [2, 3]:
		var boss: Regent = current_scene.regent
		var hero: Player = current_scene.player
		if not _expect(boss.active and boss.take_damage(999, "sword") and boss.locks.size() == 3,
				"High damage starts a lock sequence"):
			return false
		var pilot := Pilot.new()
		for frame in 1600:
			await physics_frame
			if boss.phase == phase:
				break
			pilot.drive(boss, hero)
		pilot.release()
		if not _expect(current_scene._saved_phase == phase, "Record the completed locks"):
			return false
		hero.take_damage(999)
		await scene_changed
		await _frames(4)
		boss = current_scene.regent
		hero = current_scene.player
		if not _expect(boss.phase == phase and boss.health == (4 - phase) * Regent.HEALTH_PER_PHASE
				and hero.position.distance_to(current_scene._beacon.global_position) < 2 and not boss.active,
				"Retry begins at the right phase and at the altar"):
			return false
		hero.position = Vector2(1652, 524)
		await _frames(3)
	current_scene.restart()
	await scene_changed
	return _expect(current_scene.regent.phase == 1 and current_scene.regent.health == current_scene.regent.max_health,
		"Manual restart resets the whole duel")


func _frames(count: int) -> void:
	for frame in count:
		await physics_frame


func _expect(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", message)
		quit(1)
	return condition
