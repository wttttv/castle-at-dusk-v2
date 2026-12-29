extends SceneTree

# Automated traversal, with all enemies, collisions, daylight and retries enabled.
# Use the same platform takeoff points as the separate geometry tests.
const Blood := preload("res://scripts/blood_path.gd")
# Spend only drops earned by this run, exactly as the book does.
const BUILD := [Blood.PARRY, Blood.BITE, Blood.WEAPON, Blood.ARMOR, Blood.PARRY,
	Blood.WEAPON, Blood.BITE, Blood.BITE, Blood.DASH, Blood.DASH, Blood.ARMOR, Blood.PARRY]
const Wings := preload("res://tests/wing_routes.gd")
const WingPilot := preload("res://tests/support/wing_driver.gd")
const Route := preload("res://tests/playthrough.gd")
const DuelPilot := preload("res://tests/support/duel_driver.gd")
const ACTIONS := [&"attack", &"feed", &"jump", &"move_right", &"move_left", &"crouch"]

var _seal_pilot := preload("res://tests/support/seal_driver.gd").new()
var _args := OS.get_cmdline_user_args()
var _branches := 7 if "--towers" in _args else 5 if "--mixed" in _args else 0
var _via_ferry := "--ferry" in _args
var _crossed := false
var _swift := "--swift" in _args
# Perturb the ordinary corridors. Guardians, trials and the switchbacks keep
# their own control policies so a comparison isolates the approach to each one.
var _early := "--early" in _args
var _late := "--late" in _args
var _jump_shift := -16 if _early else 12 if _late else 0
var _decision_frames := 10 if _early else 11 if _late else 4
var _release_jump := -1
var _frame := 0
var _wing_pilot: WingPilot
var _duel_pilot: DuelPilot
var _falls := 0
var _was_falling := false
var _visited := []
var _last_known := -1


func _initialize() -> void:
	for option in _args:
		if option.begins_with("--forks="):
			_branches = clampi(int(option.trim_prefix("--forks=")), 0, 7)
	_run.call_deferred()


func _run() -> void:
	if change_scene_to_file(Route.BASEMENT) != OK:
		_fail("Cannot load basement")
		return
	var runs := 6 if "--marathon" in _args else 2 if "--twice" in _args else 1
	var level: Node
	var start_frame := 0
	var last_progress := 0
	var furthest := 0.0
	for tick in (72000 * runs):
		await physics_frame
		_frame = tick
		if not current_scene:
			for action in ACTIONS:
				Input.action_release(action)
			continue
		if current_scene != level:
			level = current_scene
			_wing_pilot = WingPilot.new() if level.chapter in WingPilot.Paths.MAPS else null
			_duel_pilot = DuelPilot.new()
			_duel_pilot.reflect = _swift and level.player.rank(Blood.PARRY) >= 2
			if _visited.is_empty() or _visited.back() != level.chapter:
				_visited.append(level.chapter)
			print("Entering %s at %.1f s, last segment %.1f s, deaths %d, blood %d" % [
				level.level_title, level.elapsed, (tick - start_frame) / 60.0,
				level.deaths, level.player.blood_drinks])
			start_frame = tick
			last_progress = tick
			furthest = level.player.position.x
			if paused:
				_fail("Unexpected pause on entry")
				return
		if level.finished:
			if _via_ferry and not _crossed:
				_fail("The rider missed the cable car")
				return
			var expected := Route.ROUTE.duplicate()
			for bit in 3:
				if _branches & (1 << bit):
					expected[expected.find(12 + bit)] = 15 + bit
			if _visited != expected or not level.get_node("HUD/Finish").visible:
				_fail("Incomplete route: " + str(_visited))
				return
			print("Throne claimed in %.1f s. Kills %d, parries %d, falls %d, deaths %d, blood %d" % [
				level.elapsed, level.kills, level.parries, _falls, level.deaths, level.player.blood_drinks])
			print("Objects %d, orphan nodes %d, static bytes %d" % [Performance.get_monitor(Performance.OBJECT_COUNT),
				Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), OS.get_static_memory_usage()])
			runs -= 1
			if runs == 0:
				print("Live route passed: all fourteen chapters and coronation.")
				quit()
				return
			for action in ACTIONS:
				Input.action_release(action)
			_visited.clear()
			_crossed = false
			_falls = 0
			_release_jump = -1
			level.get_node("HUD/Finish/Copy/Restart").pressed.emit()
			await scene_changed
			continue
		var hero = level.player
		if hero.health > 0 and hero.skills.history.size() < BUILD.size():
			var branch: int = BUILD[hero.skills.history.size()]
			if hero.skills.points(hero.blood_drinks) >= hero.skills.price(branch):
				if not hero.buy_skill(branch):
					_fail("Skill book rejected an earned purchase")
					return
				print("  ", Blood.NAMES[branch], " ", hero.rank(branch), " at ", int(level.elapsed), " s")
		if hero._fall_reappear > 0 and not _was_falling:
			_falls += 1
			print("  Return to %s in %s, %.1f s. HP %d" % [hero._last_safe_ground, level.level_title, level.elapsed, hero.health])
		_was_falling = hero._fall_reappear > 0
		if _wing_pilot:
			if tick - start_frame > 7100 or level.deaths > 20:
				_fail("Stalled at %s in %s, landing %d" % [hero.position, level.level_title, _wing_pilot.step])
				return
			if hero.health > 0:
				_wing_pilot.drive(level, hero)
			continue
		if is_instance_valid(level.captain) and level.captain.active:
			var captain = level.captain
			last_progress = tick
			furthest = hero.position.x
			preload("res://tests/support/captain_driver.gd").drive(captain, hero)
			continue
		if is_instance_valid(level.regent) and level.regent.active and hero.health > 0:
			last_progress = tick
			furthest = hero.position.x
			_duel_pilot.drive(level.regent, hero)
			continue
		Input.action_release(&"attack")
		Input.action_release(&"feed")
		if _frame == _release_jump:
			Input.action_release(&"jump")
		if Input.is_action_pressed(&"crouch") and not is_instance_valid(level.trial):
			Input.action_release(&"crouch")
		if hero.health <= 0:
			continue
		if is_instance_valid(level.trial):
			last_progress = tick
			furthest = hero.position.x
			var progress: int = level.trial.wave * 10 + level.trial.step
			if _last_known != progress:
				_last_known = progress
				print("  Seal %d.%d (%s), t=%.1f, %d HP" % [level.trial.wave, level.trial.step, level.trial.goal, level.elapsed, hero.health])
			_seal_pilot.drive(level.trial, hero)
			continue
		if hero.position.x > furthest + 6.0:
			furthest = hero.position.x
			last_progress = tick
		if tick > last_progress + 680 or level.deaths > 20:
			_fail("Stalled at %s in %s" % [hero.position, level.level_title])
			return
		_drive(level, hero)



func _walk(direction: int) -> void:
	if direction == -1:
		Input.action_press(&"move_left")
	else:
		Input.action_release(&"move_left")
	if direction == 1:
		Input.action_press(&"move_right")
	else:
		Input.action_release(&"move_right")


func _jump(boosted: bool) -> void:
	Input.action_press(&"jump")
	_release_jump = _frame + (33 if boosted else 19)


func _drive(level, hero) -> void:
	var pos: Vector2 = hero.position
	if _via_ferry and level.chapter == 10 and not _crossed and pos.x >= 1160:
		var car = level.get_node("SkyFerry")
		if car.aboard() and car.state == car.State.DOCKED:
			_crossed = true
			print("  Sky ferry crossed with ", hero.health, " HP")
		else:
			if hero.is_on_floor() and pos.y > 408 and pos.x < 1260:
				_jump(false)
			_walk(1 if pos.x < 1196 else 0)
			return
	var jumps: Array = Wings.JUMPS[level.chapter] if level.chapter in Wings.JUMPS else Route.JUMPS[level.chapter]
	if level.chapter in Route.SIDE_JUMPS and _branches & (1 << (level.chapter - 2)):
		var cut: int = 6 if level.chapter == 4 else jumps.size()
		jumps = jumps.slice(0, cut) + Route.SIDE_JUMPS[level.chapter]
	if level.chapter == 3 and pos.y > 408 and pos.x > 2270:
		# A knight can knock the runner down a storey. Two air shafts
		# reconnect the lower hall to the shelves above the balcony.
		jumps = [2490.0, 2660.0, 2878.0] + Route.SIDE_JUMPS[3] if _branches & 2 else []
	var dx := INF
	for takeoff in jumps:
		var x := float(takeoff) + _jump_shift
		if x > pos.x - 50:
			dx = x - pos.x
			break
	var floor_now: bool = hero.is_on_floor()
	var direction := 1
	var dodge := false
	for enemy in level.get_node("Enemies").get_children():
		if not enemy.is_visible_in_tree():
			continue
		var dist: Vector2 = enemy.position - pos
		if enemy.health <= 0 or absf(dist.x) > 82 or absf(dist.y) > 31:
			continue
		if not floor_now or dist.x < -5.0:
			continue
		# Vault guards on flat stretches, fight them if a ledge is too close.
		if _swift and dx > 195 and dist.x < 72 and not enemy.passive and not enemy.is_drainable() and enemy.is_on_floor():
			dodge = true
			break
		if _frame % _decision_frames == 0 and dist.x < (55 if _jump_shift else 60):
			if enemy.is_drainable() and hero.feed_cooldown_remaining <= 0 and hero._feed_reachable(enemy):
				Input.action_press(&"feed")
			elif hero.attack_readiness() > 0.86 and not (enemy.follow_through > 0 and enemy._telegraph):
				Input.action_press(&"attack")
		# Wait for the cyan cross instead of trading hits with a descending longsword.
		if (enemy.follow_through > 0 and enemy._telegraph and not enemy._jump_hit_pending
				and dist.x < enemy.strike_reach and enemy.wind_up - enemy._elapsed <= 0.095):
			Input.action_press(&"attack")
		if dist.x < 37 and hero._facing > 0:
			direction = 0
		break
	# A solid stair can be closer than the shifted coordinate. A human can
	# still jump at its face and for a few ticks beyond an open ledge.
	var blocked: bool = _jump_shift != 0 and hero.is_on_wall() and dx < 50
	var can_leap: bool = floor_now or (_jump_shift != 0 and hero._coyote_time > 0)
	if (dx <= 0 or dodge or blocked) and can_leap and direction == 1 and hero._fall_reappear <= 0:
		_jump(hero.in_updraft)
	_walk(-1 if pos.x > level.exit_area.position.x + 20 else direction)


func _fail(reason: String) -> void:
	printerr("FAIL: ", reason)
	quit(1)
