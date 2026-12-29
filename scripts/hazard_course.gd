extends "res://scripts/castle_level.gd"

## The gallery and outer walk introduce the same traps and currents as the
## clock tower and eyrie. Drawing and collisions share one physics clock.
const Paths := preload("res://scripts/wing_paths.gd")
const Scenery := preload("res://scripts/wing_scenery.gd")
@export var obstacles: Array[Vector2] = []
@export var currents: Array[Vector2] = []
var course: Array = []
var wing_time := 0.0
var _wind_seen := false
var _last_hazard_hit: Dictionary = {}


func _ready() -> void:
	if chapter == 3:
		var art := preload("res://scripts/gallery_art.gd").new()
		art.name = "Paintings"
		art.z_index = -1
		add_child(art)
	var scenery := Scenery.new()
	scenery.z_index = 0 if chapter in [3, 4] else -4
	add_child(scenery)
	super()


func _physics_process(delta: float) -> void:
	super(delta)
	if finished or player.health <= 0 or _changing_scene:
		return
	wing_time += delta
	player.in_updraft = false
	for origin in currents:
		var offset := player.position - origin
		# Cover the same short grace period as a regular jump off a ledge.
		if absf(offset.x) <= 78 and offset.y > -26 and offset.y <= 8:
			player.in_updraft = true
			if not _wind_seen:
				_wind_seen = true
				$HUD.notify("На голубых перьях зажмите прыжок у края", 2.8)
	for i in obstacles.size():
		if player.global_position.distance_squared_to(obstacles[i]) < 160.0 * 160.0:
			_check_hazard(i)


func hazard_phase(index: int) -> float:
	return fposmod(wing_time * 0.35 + index * 0.23, 1)


func pendulum(index: int) -> Vector2:
	var angle := sin(hazard_phase(index) * TAU) * 0.72
	return obstacles[index] + Vector2(0, -180) + Vector2(sin(angle), cos(angle)) * 144


func _check_hazard(i: int) -> void:
	var cycle := floori(wing_time * 0.35 + i * 0.23)
	if _last_hazard_hit.get(i, -1) == cycle:
		return
	var pos := player.global_position
	if chapter in Paths.PENDULUMS:
		var center := pos + Vector2.UP * (12 if player.crouching else 26)
		if center.distance_squared_to(pendulum(i)) < 22 * 22:
			_last_hazard_hit[i] = cycle
			player.receive_hit(10, signf(center.x - pendulum(i).x))
		return
	var diff := pos - obstacles[i]
	var phase := hazard_phase(i)
	if absf(diff.x) < 36 and absf(diff.y + 8) < 17 and phase >= 0.38 and phase < 0.79:
		_last_hazard_hit[i] = cycle
		player.receive_hit(9, signf(diff.x))
