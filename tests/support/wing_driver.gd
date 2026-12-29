extends RefCounted

## Inputs for the switchbacks and updrafts. No changes to the game state.
const Paths := preload("res://scripts/wing_paths.gd")
const Keeper := preload("res://scripts/crown_guardian.gd")
const Duel := preload("res://scripts/guardian_attack.gd")
const Hero := preload("res://scripts/player.gd")
const ACTIONS := [&"move_left", &"move_right", &"attack", &"crouch", &"jump", &"feed"]

var step := 0
var jumps := 0
var boosts := 0
var _hold := -1
var _walk := 1
var _land_at := INF
var _strike := false
var _low := false
var _drink := false


func release() -> void:
	for key in ACTIONS:
		Input.action_release(key)


func drive(wing, hero: Hero) -> void:
	_strike = false
	_low = false
	_drink = false
	_hold -= 1
	if is_instance_valid(wing.guardian) and wing.guardian.active:
		_engage(wing.guardian, hero)
	elif hero.is_on_floor():
		if hero._fall_reappear > 0 or hero._feed_time >= 0:
			_walk = 0
		else:
			_follow(wing, hero)
	elif is_finite(_land_at):
		_walk = _steer(_land_at - hero.position.x, hero)
	_hold_key(&"move_left", _walk < 0)
	_hold_key(&"move_right", _walk > 0)
	_hold_key(&"jump", _hold > 0)
	_hold_key(&"crouch", _low)
	_hold_key(&"attack", _strike)
	_hold_key(&"feed", _drink and not Input.is_action_pressed(&"feed"))


func _hold_key(key: StringName, down: bool) -> void:
	if Input.is_action_pressed(key) != down:
		if down:
			Input.action_press(key)
		else:
			Input.action_release(key)


func _steer(dx: float, hero: Hero) -> int:
	var coast := hero.velocity.x * absf(hero.velocity.x) / (2 * (1150 if hero.is_on_floor() else 600))
	return int(signf(dx)) if absf(dx) > 5 and signf(dx) * (dx - coast) > 4 else 0


func _jump(wind := false) -> void:
	if _hold >= 0:
		return
	_hold = 33 if wind else 21
	jumps += 1
	if wind:
		boosts += 1


func _ground(path: Array, pos: Vector2) -> int:
	for i in path.size():
		var extent: Vector3 = path[i]
		if absf(pos.y - extent.y) <= 6 and pos.x >= extent.x - 8 and pos.x <= extent.x + extent.z + 8:
			return i
	return -1


func _follow(wing, hero: Hero) -> void:
	var pos := hero.position
	var path: Array = wing.course
	_land_at = INF
	var floor_id := _ground(path, pos)
	if floor_id < 0:
		# A balcony or a guard's head. Continue to the right on the optional routes.
		_walk = -1 if wing.chapter in Paths.TOWERS and step + 1 < path.size() and path[step + 1].x < path[step].x else 1
		var balconies: Array = Paths.BRANCHES[wing.chapter]
		var balcony := _ground(balconies, pos)
		if balcony >= 0 and pos.x > balconies[balcony].x + balconies[balcony].z - 35:
			_jump()
		return
	step = floor_id
	if step == path.size() - 1:
		_walk = 1
		return
	var current: Vector3 = path[step]
	var next: Vector3 = path[step + 1]
	var dx := int(signf(next.x - current.x))
	for foe in wing.get_node("Enemies").get_children():
		var diff: Vector2 = foe.position - pos
		if foe.health <= 0 or not foe.visible or diff.x * dx < -5 or absf(diff.x) > 66 or absf(diff.y) > 27:
			continue
		if foe.is_drainable() and hero.feed_cooldown_remaining <= 0 and hero._feed_reachable(foe):
			_drink = true
		elif absf(diff.x) < 56:
			_strike = true
		_walk = 0 if absf(diff.x) < 41 and hero._facing == dx else dx
		return
	var overlap := minf(current.x + current.z, next.x + next.z) - maxf(current.x, next.x)
	if overlap > 0:
		var middle := maxf(current.x, next.x) + overlap * 0.5
		_walk = _steer(middle - pos.x, hero)
		if absf(middle - pos.x) < 43:
			_land_at = next.x + next.z * 0.5
			_walk = _steer(_land_at - pos.x, hero)
			_jump()
		return
	_walk = dx
	var distance := current.x + current.z - pos.x if dx > 0 else pos.x - current.x
	var boosted: bool = step in Paths.LIFTS.get(wing.chapter, [])
	if distance < (28 if boosted else 34):
		_jump(boosted)


func _engage(keeper: Keeper, hero: Hero) -> void:
	var dx := keeper.position.x - hero.position.x
	_walk = int(signf(dx)) if absf(dx) > 52 or hero._facing * dx < 0 else 0
	match keeper.move:
		Keeper.Move.REST:
			_strike = absf(dx) <= 72
		Keeper.Move.AIM, Keeper.Move.RELEASE:
			if keeper.duel.kind != Duel.Kind.NONE:
				_avoid(keeper, hero, dx)
			elif keeper.realm == 13:
				_walk = 0
				_low = true
			else:
				var avoid := keeper._aim_x - hero.position.x
				var side := 1 if keeper._aim_x < (keeper._right + keeper._left) * 0.5 else -1
				_walk = _steer(avoid + 81 * side, hero)
		Keeper.Move.MIGRATE:
			_walk = _steer(keeper._to.x - hero.position.x, hero)
	var wave := keeper.wave
	if not wave.visible:
		return
	var distance := absf(wave.global_position.x - hero.global_position.x)
	if keeper.realm in [14, 16]:
		if distance <= wave._front() + 57 and distance >= wave._front() - 24 and wave.time > -0.16:
			_low = true
			_strike = false
	elif hero.is_on_floor() and wave.time >= -0.15 and wave.time < wave.TRAVEL[wave.kind]:
		if distance <= 188 and (keeper.realm == 12 or distance <= wave._front() + 130):
			_jump()


func _avoid(keeper: Keeper, hero: Hero, dx: float) -> void:
	var duel := keeper.duel
	var warm := keeper.move == Keeper.Move.AIM
	var remaining := keeper._duration - keeper._elapsed if warm else -keeper._elapsed
	_walk = 0
	if not duel.low():
		_low = true
	elif duel.kind == Duel.Kind.BRIARS:
		# Run through the wave instead of racing it towards the wall.
		var first := (hero.position.x - duel.start) * duel.facing - duel.THORN_RADIUS
		var distance := first - maxf(0, -remaining) * duel.THORN_STEP / duel.BLOOM_GAP
		if hero.is_on_floor() and first > -duel.THORN_RADIUS and distance < 98 and remaining <= 0.19:
			_jump()
		if _hold >= 0 or first < 0:
			_walk = -duel.facing if first > -96 else 0
	elif duel.kind == Duel.Kind.QUILLS:
		var side := 1 if keeper._aim_x < (keeper._right + keeper._left) * 0.5 else -1
		_walk = _steer(keeper._aim_x + 78 * side - hero.position.x, hero)
	elif hero.is_on_floor():
		if duel.kind == Duel.Kind.LANCE:
			remaining += maxf(0, absf(hero.position.x - duel.start) - 86) / duel.CHARGE_SPEED
		elif duel.kind == Duel.Kind.PEAL:
			remaining += maxf(0, absf(dx) - 21) / duel.PULSE_SPEED
		if remaining <= 0.22 and remaining > 0.05:
			_jump()
