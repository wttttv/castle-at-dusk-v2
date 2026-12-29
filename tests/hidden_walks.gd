extends SceneTree

## Input-only traversal from the first interaction to the next stretch of
## uninterrupted floor, without dash or upgrades. Isolate geometry from combat.
const Walk := preload("res://scripts/hidden_walk.gd")
const Player := preload("res://scripts/player.gd")
const Pilot := preload("res://tests/support/wing_driver.gd")
const JUMPS := {
	6: [700,876,1112,1356,1623,1844],
	7: [1030,1154,1326,1563,1751],
	8: [1334,1535,1766,2094],
}
const FINISH := {6: 2160, 7: 2195, 8: 2435}
const START := {6: Vector2(650,368), 7: Vector2(973,1086), 8: Vector2(1284,438), 15: Vector2(1710,1205)}
var hero: Player
var route: Walk
var missed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var book := root.get_node("CastleSave")
	for reduced in [false, true]:
		book.set_option("motion", not reduced)
		for chapter in START:
			change_scene_to_file(book.level_path(chapter))
			await scene_changed
			hero = current_scene.player
			route = current_scene.get_node("HiddenWalk")
			for enemy in current_scene.get_node("Enemies").get_children():
				if chapter != 15 or enemy != current_scene.guardian:
					enemy.queue_free()
			hero.position = START[chapter]
			await _frames(8)
			_expect(not route.opened and not hero.in_updraft and not current_scene.has_node("BalconyChalice"),
				"No free lift or reward")
			hero.health = 42
			if route.bell:
				Input.action_press("jump")
				await _frames(13)
			Input.action_press("attack")
			await _frames(2)
			Input.action_release("attack")
			await _frames(10)
			Input.action_release("jump")
			await _frames(63)
			_expect(route.opened and hero.is_on_floor(), "Open by real sword contact")
			if not route.opened:
				break
			for i in route.edges.size():
				var plate = route._shapes[i]
				_expect(not plate.disabled and plate.one_way_collision and is_equal_approx(
					plate.global_position.y - plate.shape.size.y*0.5, route.edges[i].y), "Opening gives solid footing")
			if chapter == 15:
				await _spire()
			else:
				await _walk(chapter)
			if missed:
				break
		if missed:
			break
	if not missed:
		print("Hidden walks passed: winch, two bells, fountain, three chalices, return to the course, reduced motion.")
	quit(1 if missed else 0)


func _walk(chapter: int) -> void:
	var jump := 0
	var release := -1
	var visited := {}
	var spring := false
	Input.action_press("move_right")
	for t in 525:
		await physics_frame
		if hero.is_on_floor():
			for i in route.edges.size():
				if absf(hero.position.y - route.edges[i].y) < 1:
					visited[i] = true
			if hero.position.x >= FINISH[chapter] or hero._fall_reappear > 0:
				break
			if jump < JUMPS[chapter].size() and hero.position.x >= JUMPS[chapter][jump]:
				if hero.in_updraft:
					spring = true
				Input.action_press("jump")
				release = t + (34 if hero.in_updraft else 21)
				jump += 1
		if t == release:
			Input.action_release("jump")
	Input.action_release("move_right")
	Input.action_release("jump")
	_expect(visited.size() == route.edges.size() and jump == JUMPS[chapter].size(),
		"Every landing %s, jumps %d" % [visited, jump])
	_expect(hero.position.x > FINISH[chapter] - 1 and hero.is_on_floor() and hero._fall_reappear <= 0,
		"Reach permanent floor")
	_expect(hero.health == 72 and current_scene.get_node("BalconyChalice").frame == 8,
		"Pick up a single heal en route")
	_expect(spring == (chapter == 8) and not hero.in_updraft, "The jet only works near the opened valve")


func _spire() -> void:
	var pilot := Pilot.new()
	for goal: Vector2 in [Vector2(1840,1136), Vector2(1935,1067), Vector2(1855,997), Vector2(1765,925)]:
		Input.action_press("jump")
		for t in 56:
			await physics_frame
			if t >= 3 and hero.is_on_floor():
				break
			var steer := pilot._steer(goal.x - hero.position.x, hero)
			pilot._hold_key(&"move_left", steer < 0)
			pilot._hold_key(&"move_right", steer > 0)
			if t == 23:
				Input.action_release("jump")
		pilot.release()
		await _frames(3)
		_expect(hero.is_on_floor() and absf(hero.position.y - goal.y) < 1, "Belfry lift to " + str(goal))
		if missed:
			return
	Input.action_press("move_left")
	await _frames(24)
	Input.action_release("move_left")
	_expect(current_scene._beacon.lit, "The shortcut lights the original checkpoint")


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		missed = true
		printerr("FAIL: ", current_scene.name, " ", message, " hero ", hero.position, " HP ",hero.health)
