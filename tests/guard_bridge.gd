extends SceneTree

const Player := preload("res://scripts/player.gd")
# At full speed one frame is almost four pixels. Negative offsets use jump grace.
const OFFSETS := [66, 54, 42, 30, 18, 6, -6, -18]
const SPANS := {
	"SunkenFloor": "Debris",
	"Debris": "BrokenEdge",
	"BridgeApproach": "BridgePier",
	"BridgePier": "EastRampart",
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file("res://scenes/levels/02_guard_wing.tscn")
	await scene_changed
	var room := current_scene
	# Keep the real terrain and capsule. Enemy attacks and daylight are separate tests.
	room.set_physics_process(false)
	room.get_node("Enemies").queue_free()
	var misses := 0
	for name in SPANS:
		var start := room.get_node("Terrain/" + name)
		var dest := room.get_node("Terrain/" + SPANS[name])
		for offset in OFFSETS:
			if not await _land(room.player, start, dest, offset):
				misses += 1
				printerr("Missed ", name, " at ", offset, " px, position ", room.player.position)
	if misses:
		printerr("FAIL: ", misses, " unsafe takeoffs on the guard wing bridges.")
		quit(1)
		return
	print("Guard wing passed: four gaps, eight takeoff timings each, including late jumps.")
	quit()


func _land(hero: Player, start: Node, dest: Node, offset: int) -> bool:
	var edge: float = start.position.x + start.size.x
	hero.position = Vector2(edge - maxi(offset, 6), start.position.y)
	hero.velocity = Vector2.ZERO
	for i in 3:
		await physics_frame
	hero.velocity.x = Player.SPEED
	Input.action_press("move_right")
	if offset < 0:
		for i in roundi((6 - offset) * 60 / Player.SPEED):
			await physics_frame
	Input.action_press("jump")
	var landed := false
	for i in 60:
		await physics_frame
		if i > 5 and hero.is_on_floor():
			# A long leap can land directly on the adjoining flat corridor.
			landed = absf(hero.position.y - dest.position.y) < 1 and hero.position.x >= dest.position.x
			break
		if hero.position.y > maxf(start.position.y, dest.position.y) + 35:
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	return landed
