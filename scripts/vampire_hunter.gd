extends "res://scripts/melee_enemy.gd"

const Quarrel := preload("res://scripts/quarrel.gd")
const BOLT_SCENE := preload("res://scenes/enemies/quarrel.tscn")
const SIGHT := 392.0
const CLOSE := 116.0
const PURSUIT_DELAY := 2.0
const SPRINT := 327.0
const CATCH_UP := 82.0
const RAPID_INTERVAL := 0.74
const GUARD_DELAY := 3.2
const REPLY_WINDUP := 0.34
const WIND := 0.59
const LOCK := 0.24
const SHOT_HEIGHT := Vector2(0, -33)
const BOLT_DAMAGE := 18
const BOW_ROW := 8
const GRIP := [Vector2(4, -26), Vector2(4, -29), Vector2(5, -31), Vector2(6, -33),
		Vector2(6, -33), Vector2(1, -33), Vector2(2, -31), Vector2(4, -26)]
const REST_ANGLES := [0.40, 0.22, 0.09, 0.0, 0.0, -0.10, 0.03, 0.33]

var engaged := false
var pursuing := false
var _away_time := 0.0
var _trail: Array[Vector2] = []
var _consecutive := 0
var _chain_left := 0.0
var _guard_delay := 0.0
var _deflect := 0.0
var _shooting := false
var _aim := Vector2.ZERO
var _reload := 0.0
@onready var _bow: Sprite2D = $Bow


func _guard(delta: float) -> void:
	_shooting = false
	_strike_time = wind_up
	_attack_duration = swing_duration
	if passive or not _player_available():
		super(delta)
		return
	var diff := _player.global_position - global_position
	var gap := absf(diff.x)
	if pursuing:
		_last_seen = _player.global_position
		_alert_time = ALERT_DURATION
		# Follow turns up a staircase rather than charging at the wall below
		# the player. Keep the same landing and collision tests as other guards.
		while not _trail.is_empty() and _trail[0].distance_to(global_position) < 45:
			_trail.pop_front()
		var goal := _last_seen
		if not _trail.is_empty() and absf(diff.y) >= 70:
			goal = _trail[0]
		_follow(goal, SPRINT, delta)
		return
	if gap < CLOSE and absf(diff.y) <= STRIKE_HEIGHT and _clear_chest_ray():
		engaged = true
	if (gap < CLOSE or gap > SIGHT or absf(diff.y) > 106.0
			or not _terrain_ray(global_position + SHOT_HEIGHT, _player.global_position + SHOT_HEIGHT).is_empty()):
		super(delta)
		return
	_facing = signf(diff.x)
	_last_seen = _player.global_position
	_alert_time = ALERT_DURATION
	if _reload > 0.0 or _cooldown > 0.0:
		return
	_aim = _last_seen + SHOT_HEIGHT
	_shooting = true
	_state = State.ATTACK
	_elapsed = 0.0
	_strike_time = WIND
	_attack_duration = WIND + 0.32
	_audio.play_at(global_position, Sound.RATCHET, -15.0)


func _track_escape(delta: float) -> void:
	if not engaged or passive or emerging or health <= 0 or not _player_available() or not is_visible_in_tree():
		return
	var diff := _player.global_position - global_position
	var near := absf(diff.x) < (CATCH_UP if pursuing else CLOSE) and absf(diff.y) < 49
	if near and _clear_chest_ray():
		_away_time = 0
		pursuing = false
		_trail.clear()
		return
	if _player.is_on_floor():
		var at := _player.global_position
		if _trail.is_empty() or _trail.back().distance_to(at) > 66:
			_trail.append(at)
			if _trail.size() > 44:
				_trail.pop_front()
	_away_time += delta
	if not pursuing and _away_time >= PURSUIT_DELAY:
		pursuing = true
		if _shooting and _state == State.ATTACK:
			_shooting = false
			_state = State.GUARD
			_elapsed = 0
			_bow.hide()
		queue_redraw()


func _physics_process(delta: float) -> void:
	_track_escape(delta)
	_chain_left = maxf(0, _chain_left - delta)
	_guard_delay = maxf(0, _guard_delay - delta)
	_deflect = maxf(0, _deflect - delta)
	_reload = maxf(0.0, _reload - delta)
	super(delta)


func blood_value() -> int:
	return 2


func _swing_sound() -> void:
	_audio.play_at(global_position, Sound.CUTLASS, -17.0)


func _play_hit_sound(_away: float) -> void:
	_audio.play_at(global_position, Sound.HUNTER_DEATH if health == 0 else Sound.HUNTER_HIT, -16.0)


func take_damage(amount: int, method := "") -> bool:
	if not emerging and amount > 0 and not method.is_empty():
		engaged = true
	# Count contacts, not input events. Holding the button is the same as
	# clicking quickly. A pause, a flank or a different attack breaks the read.
	if (method != "sword" or not _player_available() or _guard_delay > 0.0 or _stun > 0.0
			or not is_on_floor() or passive or is_being_drained() or emerging or health <= 0
			or amount <= 0 or is_instance_valid(_ward) or (_player.global_position.x - global_position.x) * _facing < 0):
		_chain_left = 0.0
		return super(amount, method)
	_consecutive = 1 if _chain_left <= 0.0 else _consecutive + 1
	_chain_left = RAPID_INTERVAL
	if _consecutive < 3:
		return super(amount, method)
	_chain_left = 0.0
	_guard_delay = GUARD_DELAY
	_deflect = 0.22
	_shooting = false
	_state = State.ATTACK
	_elapsed = 0.0
	_strike_time = REPLY_WINDUP
	_attack_duration = REPLY_WINDUP + 0.35
	Flash.burst(self, Vector2(17 * _facing, -33), Color("ffcb69"))
	_audio.play_at(global_position, Sound.HUNTER_GUARD, -13.0)
	queue_redraw()
	return true


func _jump_lift() -> float:
	if pursuing:
		var air = get_tree().current_scene.get("currents")
		if air is Array:
			for origin: Vector2 in air:
				var gap := global_position - origin
				if absf(gap.x) <= 78 and absf(gap.y) < 9:
					return Player.UPDRAFT_SPEED
	return JUMP_LIFT


func _play_takeoff_sound() -> void:
	if velocity.y < -JUMP_LIFT:
		_audio.play_at(global_position, Sound.UPDRAFT, -21.0)
	else:
		super()


func _try_attack_jump(_distance: float, _delta: float) -> bool:
	# Close with a blade. Keep ordinary jumps across gaps and onto ledges.
	return false


func _wind_up(delta: float) -> void:
	if not _shooting:
		super(delta)
	elif _player_available() and _elapsed < WIND - LOCK:
		var target := _player.global_position + SHOT_HEIGHT
		var pivot := global_position + SHOT_HEIGHT
		if (_facing * (target.x - pivot.x) > 42.0 and absf(target.y - pivot.y) <= 106.0
				and _terrain_ray(pivot, target).is_empty()):
			_aim = target


func _strike() -> void:
	if not _shooting:
		super()
		return
	if not _player_available():
		return
	var pivot := global_position + SHOT_HEIGHT
	var dir := pivot.direction_to(_aim)
	var muzzle := pivot + dir * 28
	if not _terrain_ray(pivot, muzzle).is_empty():
		return
	var bolt := BOLT_SCENE.instantiate() as Quarrel
	get_tree().current_scene.add_child(bolt)
	bolt.global_position = muzzle
	bolt.velocity = dir * Quarrel.SPEED
	bolt.rotation = dir.angle()
	bolt.caster = self
	bolt.damage = BOLT_DAMAGE
	_reload = 1.08
	_audio.play_at(muzzle, Sound.BOLT, -12.0)


func _melee_warning() -> bool:
	return not _shooting


func _health_bar_y() -> int:
	return -73


func _animate(delta: float) -> void:
	super(delta * 1.55 if pursuing and _state == State.GUARD else delta)
	if pursuing and _state == State.GUARD:
		queue_redraw()
	if _deflect > 0.08 and _state == State.ATTACK:
		_sprite.frame_coords = Vector2i(2, Pose.STRIKE)
	_bow.visible = _shooting and _state == State.ATTACK
	if not _bow.visible:
		return
	var n := floori(_elapsed * 5 / WIND) if _elapsed < WIND else mini(7, 5 + floori((_elapsed - WIND) * 3 / 0.32))
	_sprite.frame_coords = Vector2i(n, BOW_ROW)
	var diff := _aim - global_position - SHOT_HEIGHT
	var tilt := atan2(diff.y, absf(diff.x))
	_bow.frame = n
	_bow.scale.x = _facing
	_bow.rotation = _facing * (tilt * (1.0 - absf(REST_ANGLES[n])) + REST_ANGLES[n])
	_bow.position = GRIP[n] * Vector2(_facing, 1)


func _draw() -> void:
	super()
	if pursuing and _state == State.GUARD and is_on_floor() and absf(velocity.x) > 150:
		for i in 3:
			var u := fposmod(_animation_time * 2.5 + i * 0.35, 1)
			var p := Vector2(-_facing * (12 + 23 * u), -2 - 7 * u).round()
			draw_rect(Rect2(p, Vector2(6 - 4 * u, 2)), Color("e6c6a0", 0.7 * (1 - u)))
	if _deflect > 0 and _state == State.ATTACK:
		var t := _deflect / 0.22
		var point := Vector2(20 * _facing, -34)
		for side in [-1, 1]:
			var arm := Vector2(9, side * 12) * (1.45 - t * 0.6)
			draw_line(point - arm, point + arm, Color(Color("ffb64f"), t), 4.0)
			draw_line(point - arm, point + arm, Color(Color("fffbd4"), t), 2.0)
	if not _shooting or _state != State.ATTACK or _elapsed >= WIND:
		return
	var target := to_local(_aim)
	var dir := SHOT_HEIGHT.direction_to(target)
	var dist := SHOT_HEIGHT.distance_to(target)
	var locked := _elapsed >= WIND - LOCK
	var color := Color("ffe99e") if locked else Color("f88445")
	var t := minf(1, _elapsed / (WIND - LOCK))
	for i in range(34, floori(dist * t) - 6, 12):
		var point := (SHOT_HEIGHT + dir * i).round()
		draw_line(point, (point + dir * 4).round(), Color(color, 0.76), 2)
	if locked:
		var muzzle := (SHOT_HEIGHT + dir * 28).round()
		var r := 3.0 + 5.0 * (WIND - _elapsed) / LOCK
		for d: Vector2 in [Vector2.UP, Vector2.RIGHT]:
			draw_line(muzzle - d * r, muzzle + d * r, Color("fff7db"), 2)
			for side: int in [-1, 1]:
				var p := (target + d * side * r).round()
				draw_line(p, p + d * side * 4, color, 2)
