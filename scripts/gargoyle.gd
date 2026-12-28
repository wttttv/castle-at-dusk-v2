extends "res://scripts/melee_enemy.gd"

# A stone sentinel commits to a landing before taking off. Breaking its dive grounds it.
enum Flight { RISE, HOVER, DIVE, PERCH }
const SPAN := [0.53, 0.90, 0.36, 1.94]
const HALO := preload("res://assets/game/dusk/halo.png")
var left := -INF
var right := INF
var _flight := Flight.RISE
var _time := 0.0
var _origin: Vector2
var _destination: Vector2
var _landing := Vector2.ZERO
var _struck := false


func _ready() -> void:
	left = maxf(left, global_position.x - 218)
	right = minf(right, global_position.x + 218)
	_origin = global_position
	_destination = global_position + Vector2.UP * 107
	_landing = _origin
	velocity = Vector2.ZERO
	_audio.play_at(_origin, Sound.FLOCK, -22, 1.24)


func is_drainable() -> bool:
	return _flight == Flight.PERCH and super()


func _physics_process(delta: float) -> void:
	_tick_stun(delta)
	_elapsed += delta
	if health <= 0:
		_sprite.position.y -= delta * 14
		_sprite.self_modulate.a = 1 - smoothstep(0.0, 0.46, _elapsed)
		if _elapsed > 0.46:
			queue_free()
		return
	if is_being_drained():
		return
	if _state == State.HURT and _elapsed >= HURT_DURATION and _stun <= 0:
		_state = State.GUARD
	_time += delta
	_animation_time += delta
	var t := minf(1, _time / SPAN[_flight])
	match _flight:
		Flight.RISE:
			global_position = _origin.lerp(_destination, 1 - (1 - t) * (1 - t))
			if t >= 1:
				_aim_dive()
		Flight.HOVER:
			global_position.y = _destination.y + sin(t * TAU) * 5
			if t >= 1:
				_flight = Flight.DIVE
				_time = 0.0
				_origin = global_position
				_struck = false
				_audio.play_at(_origin, Sound.FLOCK, -17, 1.5)
		Flight.DIVE:
			global_position = _origin.lerp(_landing, t * (1.45 - t * 0.45))
			if not _struck and _player_available():
				var dx := _player.global_position - global_position
				if absf(dx.x) < 38 and absf(dx.y) < 35:
					_struck = true
					if _player.can_parry(global_position.x):
						_player.parry()
						take_damage(20, "counter")
						stagger()
					else:
						_player.receive_hit(attack_damage, signf(dx.x))
			if t >= 1:
				_perch()
		Flight.PERCH:
			velocity = Vector2(0, GRAVITY * delta)
			move_and_slide()
			if t >= 1 and _state != State.HURT:
				_flight = Flight.RISE
				_time = 0
				_origin = global_position
				var x := left + 18 if _origin.x > (left + right) * 0.5 else right - 18
				_destination = Vector2(x, _origin.y - 107)
	var row := 0 if _flight == Flight.RISE else 1 if _flight == Flight.DIVE else 2 if _flight == Flight.PERCH else 0
	if _stun > 0:
		_sprite.frame_coords = Vector2i(_stun_frame(), 3)
	else:
		_sprite.frame_coords = Vector2i(floori(13 * _animation_time) % 8, row)
	_hit_reaction.draw_pose(_sprite, _sprite_anchor, delta)
	_on_ground = _flight == Flight.PERCH
	queue_redraw()


func _aim_dive() -> void:
	_flight = Flight.HOVER
	_time = 0
	if _player_available():
		var target := _player.global_position
		_landing.x = clampf(target.x, left, right)
		_facing = signf(target.x - global_position.x)
	_audio.play_at(global_position, Sound.GARGOYLE, -12, 0.90)


func _play_hit_sound(_away: float) -> void:
	_audio.play_at(global_position, Sound.ROOTS if health <= 0 else Sound.ARMOR_HITS[2], -16, 0.79)


func _perch() -> void:
	_flight = Flight.PERCH
	_time = 0
	velocity = Vector2(0, 8)
	move_and_slide()
	Flash.burst(self, Vector2.ZERO, Color("fdb45b"), true)
	_audio.play_at(global_position, Sound.KNIGHT_LANDING, -14, 0.85)


func _draw() -> void:
	super()
	if health <= 0 or _flight not in [Flight.HOVER, Flight.DIVE]:
		return
	var end := to_local(_landing).round()
	var t := minf(1.0, _time / SPAN[Flight.HOVER]) if _flight == Flight.HOVER else 1.0
	var color := Color("ffac56") if t < 0.72 else Color("ff5c4d")
	draw_texture_rect(HALO, Rect2(end - Vector2(65, 30), Vector2(130, 60)), false, Color(color, 0.7))
	for side in [-1, 1]:
		var edge := end + Vector2(side * (44 - t * 9), -4)
		draw_line(edge, edge + Vector2(-side * 9, -6), color, 3)
		draw_line(edge, edge + Vector2(-side * 20, 0), color, 2)
	draw_dashed_line(Vector2(0, -16), end - Vector2(0, 6), Color(color, 0.62), 2, 5)
