extends "res://scripts/melee_enemy.gd"

const Enemy := preload("res://scripts/melee_enemy.gd")
const Fireball := preload("res://scripts/fireball.gd")
const FIREBALL_SCENE := preload("res://scenes/enemies/fireball.tscn")
const WARD_REACH := 435.0
const CAST_HEIGHT := 168.0
const WARD_COOLDOWN := 7.0
const FIREBALL_HEIGHT := Vector2(0, -41)

var _ward_cooldown := 0.0
var _ward_target: Enemy
var _casting_ward := false
var _shots := 0
var _aim := Vector2.ZERO


func _physics_process(delta: float) -> void:
	_ward_cooldown = maxf(0.0, _ward_cooldown - delta)
	super(delta)


func _guard(_delta: float) -> void:
	if passive or not _player_available():
		return
	var offset := _player.global_position - global_position
	if offset.length() > attack_start_reach or absf(offset.y) > CAST_HEIGHT or not _clear_chest_ray():
		return
	if absf(offset.x) > 1.0:
		_facing = signf(offset.x)
	if _cooldown > 0.0:
		return
	_ward_target = _find_ally() if _ward_cooldown == 0.0 else null
	_casting_ward = _ward_target != null
	_aim = _player.global_position + FIREBALL_HEIGHT
	_state = State.ATTACK
	_elapsed = 0.0
	_audio.play_at(global_position, Sound.KINDLE, -19.0, 1.3 if _casting_ward else 1.0)


func _can_protect(ally: Enemy) -> bool:
	if not is_instance_valid(ally) or not ally.can_receive_ward():
		return false
	if ally == self:
		return true
	var chest := Vector2(0, -21)
	return global_position.distance_to(ally.global_position) <= WARD_REACH and (
		_terrain_ray(global_position + chest, ally.global_position + chest).is_empty())


func _find_ally() -> Enemy:
	var best: Enemy
	var best_distance := INF
	for ally: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if ally == self or not _can_protect(ally):
			continue
		var distance := _player.global_position.distance_squared_to(ally.global_position)
		if distance < best_distance:
			best = ally
			best_distance = distance
	# Shield a vulnerable ally first. A lone caster opens with a bolt at range,
	# but may raise a ward immediately if the hero has already closed in.
	if not best and (_shots >= 2 or global_position.distance_to(_player.global_position) <= 165) and _can_protect(self):
		return self
	return best


func _wind_up(_delta: float) -> void:
	# Leave the last part of the cast and the entire flight open to a dodge.
	if not _casting_ward and _player_available() and _elapsed < _strike_time - 0.2:
		_aim = _player.global_position + FIREBALL_HEIGHT


func _strike() -> void:
	if not _player_available():
		return
	if _casting_ward:
		if _can_protect(_ward_target):
			_ward_target.grant_ward()
		_ward_cooldown = WARD_COOLDOWN
		_shots = 0
		return
	var origin := global_position + FIREBALL_HEIGHT
	if (_aim.x - origin.x) * _facing < 0:
		return
	var bolt := FIREBALL_SCENE.instantiate() as Fireball
	# Keep shots alive independently of the caster, but only on the current floor.
	get_tree().current_scene.add_child(bolt)
	bolt.global_position = origin
	bolt.velocity = origin.direction_to(_aim) * Fireball.SPEED
	bolt.rotation = bolt.velocity.angle()
	_shots += 1
	bolt.caster = self
	bolt.damage = attack_damage
	_audio.play_at(origin, Sound.FIREBALL, -13.0)


func _play_hit_sound(_away: float) -> void:
	_audio.play_at(global_position, Sound.MAGE_HURT, -13.0, 0.68 if health == 0 else 1.0)


func _animate(delta: float) -> void:
	if _state == State.ATTACK or _animation == &"attack":
		queue_redraw()
	super(delta)


func _draw() -> void:
	super()
	if _state != State.ATTACK or _elapsed >= _strike_time:
		return
	var amount := _elapsed / _strike_time
	var tint := Color("65e9ff") if _casting_ward else Color("ff832c")
	var tip := Vector2(13 * _facing, -46) if _sprite.frame_coords.x == 0 else Vector2(8 * _facing, -52)
	draw_circle(tip, 8 + 7 * amount, Color(tint, 0.26))
	draw_circle(tip, 4 + 4 * amount, tint)
	for i in 6:
		var dir := Vector2.from_angle(i * TAU / 6 + amount * 3)
		var pos := tip + dir * (19 - amount * 11)
		draw_rect(Rect2(pos.round(), Vector2(2, 2)), tint)
