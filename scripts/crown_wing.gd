extends "res://scripts/castle_level.gd"

const Paths := preload("res://scripts/wing_paths.gd")
const Stone := preload("res://scripts/stone_floor.gd")
const Prop := preload("res://scripts/castle_prop.gd")
const Lantern := preload("res://scenes/props/wall_lantern.tscn")
const Scenery := preload("res://scripts/wing_scenery.gd")
const Guardian := preload("res://scripts/crown_guardian.gd")
const GuardianScene := preload("res://scenes/enemies/crown_guardian.tscn")
const Flash := preload("res://scripts/combat_flash.gd")
var guardian: Guardian
var course: Array
var obstacles: Array[Vector2] = []
var currents: Array[Vector2] = []
var scenery: Scenery
var _gate: Vector2
var _arrival := false
var _taken := false
var _wind_seen := false
var _last_hazard_hit: Dictionary = {}
var wing_time := 0.0


func _ready() -> void:
	course = Paths.MAPS[chapter]
	for i in course.size():
		var extent: Vector3 = course[i]
		var at := Vector2(extent.x, extent.y)
		_surface(extent, false)
		if i in Paths.FOES[chapter]:
			var kind: String = Paths.FOES[chapter][i]
			var actor := Trial.GUARDS[kind].instantiate() as CharacterBody2D
			var offset := 0.87 if i == 0 else 0.81 if i == Paths.MIDPOINT[chapter] else 0.60
			actor.position = at + Vector2(extent.z * offset, 0)
			actor.name = "%s%d" % [kind, i]
			actor.set("patrol_radius", minf(extent.z * 0.2, 58) if kind != "mage" else 0.0)
			$Enemies.add_child(actor)
		if i in Paths.DANGERS[chapter]:
			obstacles.append(at + Vector2(roundf(extent.z * 0.35), 0))
		if chapter == 14 and i in Paths.WINDS:
			currents.append(at + Vector2(extent.z - 46, 0))
		var hook := at + Vector2(70 if i > 0 else 212, -116)
		if extent.z >= 200 and not _under_balcony(hook.x, hook.y):
			var light := Lantern.instantiate() as Node2D
			light.position = hook
			light.set("suspended", true)
			$Decor.add_child(light)
		if extent.z > 370 and i > 0 and i + 1 < course.size() and chapter != 12:
			_prop(5, at + Vector2(0.75 * extent.z, -223))
	for extent: Vector3 in Paths.BRANCHES[chapter]:
		_surface(extent, true)
	var last: Vector3 = course.back()
	_gate = Vector2(last.x + 82, last.y)
	_prop(2, Vector2(51, course.front().y))
	_prop(2, exit_area.position + Vector2.DOWN * 38)
	scenery = Scenery.new()
	scenery.z_index = -4
	add_child(scenery)
	guardian = GuardianScene.instantiate()
	guardian.realm = chapter
	guardian.position = _gate + Vector2(456, 0)
	guardian.slain.connect(_unlock)
	$Enemies.add_child(guardian)
	player.add_collision_exception_with(guardian)
	if _checkpoint_blood >= 0 and player.position.distance_to(_gate) < 12:
		$CheckpointAnchor.position = _gate
	super()


func _under_balcony(x: float, y: float) -> bool:
	for balcony: Vector3 in Paths.BRANCHES[chapter]:
		if x > balcony.x - 18 and x < balcony.x + balcony.z + 18 and absf(y - balcony.y - 10) < 38:
			return true
	return false


func _prop(kind: int, pos: Vector2) -> void:
	var prop := Prop.new()
	prop.position = pos
	prop.kind = kind
	prop.accent = Color("416051") if chapter == 12 else Color("4a3971") if chapter == 13 else Color("8b2947")
	$Decor.add_child(prop)


func _surface(extent: Vector3, upper: bool) -> void:
	var slab := Stone.new()
	slab.position = Vector2(extent.x, extent.y)
	var bridge := upper or chapter == 13
	var step := chapter == 13 and extent.z <= 218
	slab.size = Vector2(extent.z, 16 if step else 22 if upper else 38 if bridge else world_size.y - extent.y)
	slab.gothic = chapter == 13
	var box := CollisionShape2D.new()
	box.shape = RectangleShape2D.new()
	box.shape.size = slab.size
	box.position = slab.size * 0.5
	box.one_way_collision = bridge
	box.one_way_collision_margin = 3
	slab.add_child(box)
	$Terrain.add_child(slab)


func _reached_checkpoint() -> bool:
	var point: Vector2 = $CheckpointAnchor.position
	if chapter == 13:
		return player.position.y <= point.y + 48 and player.position.x >= point.x - 42
	return player.position.x >= point.x - 32


func _physics_process(delta: float) -> void:
	super(delta)
	if finished or player.health <= 0 or _changing_scene:
		return
	wing_time += delta
	player.in_updraft = false
	for origin in currents:
		var offset := player.position - origin
		if absf(offset.x) <= 68 and offset.y > -26 and offset.y <= 8:
			player.in_updraft = true
			if not _wind_seen:
				_wind_seen = true
				$HUD.notify("Прыгайте с края потока и держите прыжок", 2.8)
	for i in obstacles.size():
		if player.global_position.distance_squared_to(obstacles[i]) < 160.0 * 160.0:
			_check_hazard(i)
	if is_instance_valid(guardian) and guardian.active:
		player.position.x = clampf(player.position.x, _gate.x, exit_area.position.x - 38)
	if not _arrival and player.position.x >= _gate.x - 2 and player.is_on_floor() and absf(player.position.y - _gate.y) < 12:
		_enter_court()


func _enter_court() -> void:
	_arrival = true
	$CheckpointAnchor.position = _gate
	_beacon.lit = true
	_checkpoint_blood = player.blood_drinks
	player.refill_health()
	for other in $Enemies.get_children():
		if other != guardian:
			other.process_mode = PROCESS_MODE_DISABLED
			other.hide()
	for child in get_children():
		if child is Fireball:
			child.queue_free()
	if is_instance_valid(guardian):
		guardian.awaken(_gate, exit_area.position.x - 38)
		CastleAudio.play_at(_gate, CastleAudio.WARD, -12, 0.72)


func _unlock() -> void:
	_taken = true
	$HUD.notify("Осколок короны   %d / 3   ·   дверь открыта" % crown_count(), 4)
	player.refill_health()
	if exit_area.overlaps_body(player):
		_reach_exit(player)
	Flash.burst(player, Vector2.UP * 30, Color("ffce70"))


func _reach_exit(body: Node2D) -> void:
	if not is_instance_valid(guardian) or guardian.health <= 0:
		super(body)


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
	if chapter == 13:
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


func crown_count() -> int:
	return super() + int(_taken)
