extends SceneTree

const Pilot := preload("res://tests/support/wing_driver.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var book := root.get_node("CastleSave")
	for chapter in [15, 16, 17]:
		var next: int = 6 + 2 * (chapter - 15)
		change_scene_to_file(book.level_path(chapter))
		await scene_changed
		var pilot := Pilot.new()
		var level := current_scene
		var steps := {}
		var peak := 0
		var last_move := 0
		var mid := false
		var entrance := false
		var boosts := 0
		var jumps := 0
		for tick in 10000:
			await physics_frame
			if not current_scene:
				pilot.release()
				continue
			if current_scene.chapter == next:
				break
			if current_scene != level:
				pilot.release()
				boosts += pilot.boosts
				jumps += pilot.jumps
				pilot = Pilot.new()
				level = current_scene
				last_move = tick
				peak = -1
				if level.chapter != chapter or level.deaths > 4:
					_fail("Wrong exit or too many retries from %d at %d" % [chapter, peak])
					return
			var hero = level.player
			pilot.drive(level, hero)
			steps[pilot.step] = true
			if level._beacon.lit and not level._arrival:
				mid = true
			if level._arrival:
				entrance = true
			if pilot.step > peak:
				last_move = tick
				peak = pilot.step
			if not entrance and tick - last_move > 1150:
				print("  health ",hero.health," facing ",hero._facing," movement ",pilot._walk, " land ",pilot._land_at," strikes ",hero.swing_number)
				for foe in level.get_node("Enemies").get_children():
					if foe.position.distance_to(hero.position) < 280:
						print("  ",foe.name," ",foe.health, " ",foe.position)
				_fail("Stuck in %s at %s, step %d, peak %d" % [level.level_title, hero.position, pilot.step, peak])
				return
		pilot.release()
		if not current_scene or current_scene.chapter != next or not mid or not entrance or current_scene.player.blood_drinks < 3:
			_fail("Missing checkpoint, duel, drops or exit for %d" % chapter)
			return
		if chapter == 16 and pilot.boosts + boosts < 3:
			_fail("Archive lifts were not used")
			return
		print("  ", chapter, " ledges ", steps.size(), " jumps ", jumps + pilot.jumps,
			" deaths ", current_scene.deaths, " elapsed ", snappedf(current_scene.elapsed, 0.1))
	print("Tower routes passed: all three ascents, duels and exits using player input.")
	quit(0)


func _fail(reason: String) -> void:
	printerr("FAIL: ", reason)
	quit(1)
