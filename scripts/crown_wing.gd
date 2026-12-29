extends "res://scripts/hazard_course.gd"

const Stone := preload("res://scripts/stone_floor.gd")
const Prop := preload("res://scripts/castle_prop.gd")
const Lantern := preload("res://scenes/props/wall_lantern.tscn")
const Guardian := preload("res://scripts/crown_guardian.gd")
const GuardianScene := preload("res://scenes/enemies/crown_guardian.tscn")
const Flash := preload("res://scripts/combat_flash.gd")
var guardian: Guardian
var _gate: Vector2
var _arrival := false
var _taken := false
var wind_travel := 0.0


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
		if i in Paths.LIFTS.get(chapter, []):
			currents.append(at + Vector2(extent.z - 46, 0))
		var hook := at + Vector2(70 if i > 0 else 264 if chapter == 15 else 212, -116)
		if chapter in Paths.TOWERS and i in Paths.DANGERS[chapter]:
			hook.x = at.x + extent.z - 46
		if chapter == 15 and i in [0, 4, 10, 14, 19]:
			var bell := preload("res://scripts/wing_ornament.gd").new()
			bell.kind = bell.Kind.BELL
			bell.opens_walk = i == 4
			bell.position = at + Vector2(158 if i == 0 else extent.z - 71, -157)
			bell.ceiling = _ceiling(bell.position)
			$Decor.add_child(bell)
		var clear: bool = i != Paths.MIDPOINT[chapter] and i < course.size() - 1
		if clear and extent.z >= (219 if chapter in Paths.TOWERS else 200) and not _under_balcony(hook.x, hook.y):
			var light := Lantern.instantiate() as Node2D
			light.position = hook
			if chapter in Paths.TOWERS:
				light.set("support", _ceiling(hook) - hook.y)
			else:
				light.set("support", at.y - hook.y)
			$Decor.add_child(light)
	for extent: Vector3 in Paths.BRANCHES[chapter]:
		_surface(extent, true)
	var last: Vector3 = course.back()
	_gate = Vector2(last.x + 82, last.y)
	_prop(2, Vector2(51, course.front().y))
	_prop(2, exit_area.position + Vector2.DOWN * 38)
	guardian = GuardianScene.instantiate()
	guardian.realm = chapter
	guardian.position = _gate + Vector2(456, 0)
	guardian.slain.connect(_unlock)
	$Enemies.add_child(guardian)
	player.add_collision_exception_with(guardian)
	if _saved_point in [Book.Point.GUARDIAN, Book.Point.CLEARED]:
		$CheckpointAnchor.position = _gate
		player.position = _gate
		_taken = _saved_point == Book.Point.CLEARED
		_arrival = _taken
	super()


func _ceiling(pin: Vector2) -> float:
	var top := 0.0
	for beam: Vector3 in course:
		if beam.x <= pin.x and beam.x + beam.z >= pin.x and beam.y < pin.y - 44:
			top = maxf(top, beam.y + (14 if beam.z <= 218 else 36))
	return top


func _under_balcony(x: float, y: float) -> bool:
	for balcony: Vector3 in Paths.BRANCHES[chapter]:
		if x > balcony.x - 18 and x < balcony.x + balcony.z + 18 and absf(y - balcony.y - 10) < 38:
			return true
	return false


func _prop(kind: int, pos: Vector2) -> void:
	var prop := Prop.new()
	prop.position = pos
	prop.kind = kind
	prop.accent = Color("416051") if chapter == 12 else Color("4a3971") if chapter in Paths.TOWERS else Color("8b2947")
	$Decor.add_child(prop)


func _surface(extent: Vector3, upper: bool) -> void:
	var slab := Stone.new()
	slab.position = Vector2(extent.x, extent.y)
	var bridge := upper or chapter in Paths.TOWERS
	var step := chapter in Paths.TOWERS and extent.z <= 218
	slab.size = Vector2(extent.z, 16 if step else 22 if upper else 38 if bridge else world_size.y - extent.y)
	slab.gothic = chapter in Paths.TOWERS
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
	if chapter in Paths.TOWERS:
		var crossed := player.position.x <= point.x + 42 if chapter == 15 else player.position.x >= point.x - 42
		return player.position.y < point.y - 85 or (player.position.y <= point.y + 32 and crossed)
	return player.position.x >= point.x - 32


func _physics_process(delta: float) -> void:
	super(delta)
	if finished or player.health <= 0 or _changing_scene:
		return
	if chapter == 14:
		player.wind = _crosswind(wing_time) * (0.45 if _arrival else 1.0)
		var shelter := absf(player.position.x - $CheckpointAnchor.position.x)
		player.wind *= smoothstep(45.0, 98.0, shelter)
		wind_travel += player.wind * 4.8 * delta
	if is_instance_valid(guardian) and guardian.active:
		player.position.x = clampf(player.position.x, _gate.x, exit_area.position.x - 38)
	if not _arrival and player.position.x >= _gate.x - 2 and player.is_on_floor() and absf(player.position.y - _gate.y) < 12:
		_enter_court()


# One mild tailwind, a lull, then a shorter headwind. Both build and
# die away gradually so a jump already in progress stays controllable.
static func _crosswind(time: float) -> float:
	var t := fposmod(time, 12.0)
	if t < 5.0:
		return 30.0 * smoothstep(0, 1.7, t) * (1.0 - smoothstep(3.2, 5, t))
	if t < 6.4 or t > 10.6:
		return 0.0
	return -23.0 * smoothstep(6.4, 7.8, t) * (1.0 - smoothstep(9.1, 10.6, t))


func _enter_court() -> void:
	_arrival = true
	$CheckpointAnchor.position = _gate
	_beacon.lit = true
	_save_point(Book.Point.GUARDIAN)
	player.refill_health()
	_clear_court()
	if is_instance_valid(guardian):
		guardian.awaken(_gate, exit_area.position.x - 38)
		CastleAudio.play_at(_gate, CastleAudio.WARD, -12, 0.72)


func _unlock() -> void:
	_taken = true
	_save_point(Book.Point.CLEARED)
	$HUD.notify("Осколок короны   %d / 3   ·   дверь открыта" % crown_count(), 4)
	player.refill_health()
	if exit_area.overlaps_body(player):
		_reach_exit(player)
	Flash.burst(player, Vector2.UP * 30, Color("ffce70"))


func crown_count() -> int:
	return super() + int(_taken)
