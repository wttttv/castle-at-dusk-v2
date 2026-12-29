extends CharacterBody2D

const Flash := preload("res://scripts/combat_flash.gd")
const Analytics := preload("res://scripts/game_analytics.gd")
const Player := preload("res://scripts/player.gd")
const Sound := preload("res://scripts/castle_audio.gd")
const HitReaction := preload("res://scripts/hit_reaction.gd")
const Ward := preload("res://scripts/magic_ward.gd")
const BLOOD_DROP := preload("res://assets/game/dusk/ui_drop.png")
const TERRAIN_MASK := 1
const GRAVITY := 1320.0
const ALERT_REACH := 206.0
const ALERT_HEIGHT := 132.0
const ALERT_DURATION := 1.55
const STRIKE_HEIGHT := 27.0
const JUMP_LIFT := 492.0
const SHAKE_JUMP_LIFT := 340.0
const SHAKE_CLEARANCE := 32.0
const JUMP_MAX_SPEED := 218.0
const JUMP_RISE := 70.0
const JUMP_DROP := 66.0
const LANDING_OFFSETS := [26.0, 42.0, 58.0, 74.0, 90.0, 106.0, 122.0, 138.0, 156.0]
const HUNTRESS_AIR_RADIUS := 26.0
const HUNTRESS_LANDING_RADIUS := 34.0
const KNIGHT_LANDING_RADIUS := 88.0
const LANDING_HEIGHT := 22.0
const JUMP_ATTACK_INTERVAL := 1.38
const KNIGHT_JUMP_ATTACK_INTERVAL := 3.5
const KNIGHT_JUMP_LANDING_RECOVERY := 0.68
const HURT_DURATION := 0.20
const STUN_DURATION := 0.62
const DEATH_DURATION := 0.8
const BLOOD_PULSE_PERIOD := 0.85
const BLOOD_PULSE_GROWTH := 0.16

enum State { GUARD, ATTACK, LAND, HURT, DRAINED, DEFEATED }

@export_range(0.0, 220.0, 1.0) var patrol_radius := 60.0
@export var patrol_speed := 48.0
@export var chase_speed := 122.0
@export var max_health := 50
@export var attack_damage := 15
@export var attack_start_reach := 42.0
@export var strike_reach := 50.0
@export var recovery := 0.47
@export var armored := false
@export var follow_through := 0.0
@export var passive := false
@export_range(0.01, 1.0, 0.01) var starting_health_ratio := 1.0
@export var allow_drain_at_threshold := false

@export_group("Animation")
@export var ground_impact_texture: Texture2D
@export var wind_up := 0.34
@export var swing_duration := 0.68
@export var spellcaster := false

# Row numbers in art/court.mjs. A single sheet keeps every pose anchored at the soles.
enum Pose { IDLE, RUN, STRIKE, LEAP, RECOIL, ASH, SLAM, KNEEL }

@onready var health := clampi(roundi(max_health * starting_health_ratio), 1, max_health)
var blood_pulse_scale := 1.0
var _blood_pulse_phase := 0.0
var _state := State.GUARD
var _elapsed := 0.0
var _cooldown := 0.0
var _facing := -1.0
var _patrol_direction := -1.0
var _animation: StringName
var _animation_time := 0.0
var _last_seen := Vector2.ZERO
var _alert_time := 0.0
var _opening_attack_pending := true
var _jump_retry := 0.0
var _jump_goal_x := INF
var _jump_landing := Vector2.INF
var _telegraph := false
var _on_ground := false
var _jump_speed := 0.0
var _jump_hit_pending := false
var _jump_hit_player := false
var _shake_jump_pending := false
var _jump_attack_in := 0.0
var _hit_reaction := HitReaction.new()
var _stun := 0.0
var boss_target := false
var _latched := false
var _ward: Ward
var emerging := false

@onready var _spawn := global_position
@onready var _player := get_tree().get_first_node_in_group("player") as Player
@onready var _sprite: Sprite2D = $Sprite
@onready var _sprite_anchor := _sprite.position
@onready var _audio := get_node("/root/CastleAudio") as Sound
@onready var _attack_duration := swing_duration
@onready var _strike_time := wind_up


func stagger() -> void:
	if health <= 0 or is_being_drained() or emerging:
		return
	_stun = STUN_DURATION
	_state = State.HURT
	_elapsed = 0.0
	_cooldown = maxf(_cooldown, STUN_DURATION + 0.28)
	_jump_hit_pending = false
	_shake_jump_pending = false
	_hit_reaction.begin(-_facing)
	queue_redraw()


func _tick_stun(delta: float) -> void:
	if _stun > 0.0:
		_stun = maxf(0, _stun - delta)
		queue_redraw()


func _stun_frame() -> int:
	return mini(7, floori(8.0 * (1.0 - _stun / STUN_DURATION)))


func _physics_process(delta: float) -> void:
	_tick_stun(delta)
	var previous_elapsed := _elapsed
	_elapsed += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	_jump_retry = maxf(0.0, _jump_retry - delta)
	_jump_attack_in = maxf(0.0, _jump_attack_in - delta)
	_alert_time = maxf(0.0, _alert_time - delta)
	velocity.x = 0.0
	var grounded := is_on_floor()
	var shaking := grounded and (_state == State.GUARD or _state == State.ATTACK) and _shake_rider()
	if shaking:
		_state = State.GUARD
		_elapsed = 0.0
	match _state:
		State.GUARD:
			if grounded and not shaking:
				_guard(delta)
		State.ATTACK:
			if _elapsed < _strike_time:
				_wind_up(delta)
			if previous_elapsed < _strike_time and _elapsed >= _strike_time:
				_strike()
			if _elapsed >= _attack_duration:
				_state = State.GUARD
				_cooldown = recovery
		State.LAND:
			if _elapsed >= (0.40 if armored else 0.22):
				_state = State.GUARD
		State.HURT:
			if _elapsed >= HURT_DURATION and _stun <= 0:
				_state = State.GUARD
		State.DEFEATED:
			if _elapsed >= DEATH_DURATION and is_on_floor():
				queue_free()
				return

	if not grounded:
		if is_finite(_jump_goal_x):
			_steer_jump(delta)
		velocity.y = minf(900.0, velocity.y + GRAVITY * delta)
	var fall_speed := velocity.y
	move_and_slide()
	if not grounded and is_on_floor():
		if (fall_speed > 0.0 and health > 0 and _state != State.DRAINED and not _jump_hit_player
				and _player_available() and _is_supported_by(self, _player)):
			_deal_jump_damage()
		_finish_jump(fall_speed)
		_jump_hit_player = false
	elif _jump_hit_pending and not armored and not is_on_floor():
		if _try_jump_hit(HUNTRESS_AIR_RADIUS, HUNTRESS_AIR_RADIUS, true):
			_jump_hit_pending = false
	var warning := (_state == State.ATTACK and _elapsed < _strike_time) or _jump_hit_pending
	if warning or _telegraph or _on_ground != is_on_floor():
		_on_ground = is_on_floor()
		_telegraph = warning
		queue_redraw()
	_animate(delta)


func begin_summon() -> void:
	emerging = true
	process_mode = PROCESS_MODE_DISABLED
	if _state == State.ATTACK:
		_state = State.GUARD
		_elapsed = 0.0
		_animate(0.0)
	_cooldown = maxf(_cooldown, 0.22)
	queue_redraw()


func can_receive_ward() -> bool:
	return not emerging and is_visible_in_tree() and health > 0 and not is_being_drained() and not is_instance_valid(_ward)


func grant_ward() -> void:
	if not can_receive_ward():
		return
	_ward = Ward.new()
	_ward.position.y = -31.0 if armored or spellcaster else -26.0
	_ward.scale = Vector2.ONE * (1.18 if armored or spellcaster else 1.0)
	add_child(_ward)
	_ward.expired.connect(_end_ward)
	_audio.play_at(global_position, Sound.WARD, -15.0)
	queue_redraw()


func _end_ward() -> void:
	_ward = null
	queue_redraw()


func take_damage(amount: int, method := "") -> bool:
	if emerging or health == 0 or amount <= 0:
		return false
	if is_instance_valid(_ward):
		if method != "sword":
			if _ward.deflect():
				_audio.play_at(global_position, Sound.WARD, -17.0, 1.31)
			return false
		_audio.play_at(global_position, Sound.WARD_BREAK, -14.0)
		_ward.shatter()
		# Count the contact so the same swing cannot hit again on its next frame.
		return true
	health = maxi(0, health - amount)
	queue_redraw()
	if method == "reflection" and health > 0:
		# An incoming projectile does not cancel the next cast, walk or strike.
		_hit_reaction.begin(-_facing)
		_play_hit_sound(-_facing)
		return true
	if method == "stomp" and health > 0:
		# A tap on the shoulders does not cancel the rider throw or stun-lock a guard.
		_hit_reaction.begin(-_facing)
		return true
	_jump_hit_pending = false
	_shake_jump_pending = false
	var away := signf(global_position.x - _player.global_position.x) if is_instance_valid(_player) else 0.0
	_hit_reaction.begin(away if away != 0.0 else -_facing)
	_play_hit_sound(away)
	# Plate can carry an already descending blade through a frontal slash.
	# Damage still lands. A kill, a flanking strike or a parry always stops it.
	var remaining := _strike_time - _elapsed
	if (health > 0 and method == "sword" and away * _facing < 0 and _state == State.ATTACK
			and remaining > 0.0 and remaining <= follow_through):
		Flash.burst(self, Vector2(9 * _facing, -36), Color("ffce72"))
		return true
	_elapsed = 0.0
	if health == 0:
		_defeat(method)
	else:
		_state = State.HURT
		_cooldown = maxf(_cooldown, HURT_DURATION + (0.02 if follow_through > 0 else 0.12))
	return true


func _play_hit_sound(away: float) -> void:
	if armored:
		var sword_extended := _state == State.ATTACK and _elapsed >= _strike_time and _elapsed < _strike_time + 0.10
		var blades_meet := sword_extended and away * _facing < 0.0 and _can_hit_player(strike_reach)
		if blades_meet:
			_audio.play_at(global_position, Sound.BLADE_CLASH, -18.0)
		else:
			_audio.play_armor_hit(global_position)
	else:
		var reaction := Sound.HUNTRESS_DEFEAT if health == 0 else Sound.HUNTRESS_HURT
		_audio.play_at(global_position, reaction, -15.0)


func blood_value() -> int:
	return 1


func _boss_bite_available() -> bool:
	return health > 0 and _player_available() and _player.rank(Player.Blood.BITE) == 3 and not _latched


func _draw_boss_drop(height: float) -> void:
	if is_drainable() and _player.feed_cooldown_remaining <= 0:
		var size := Vector2(18, 18) * blood_pulse_scale
		draw_texture_rect(BLOOD_DROP, Rect2(Vector2(0, -height) - size * 0.5, size), false)


func is_drainable() -> bool:
	if emerging or health <= 0 or is_instance_valid(_ward):
		return false
	var threshold := max_health * (30 if armored else 50)
	var scaled_health := health * 100
	return scaled_health < threshold or (allow_drain_at_threshold and scaled_health == threshold)


func begin_drain() -> bool:
	if boss_target:
		_latched = is_drainable()
		queue_redraw()
		return _latched
	if not is_drainable() or not is_on_floor() or _state == State.DRAINED:
		return false
	_stun = 0
	_state = State.DRAINED
	_elapsed = 0.0
	_jump_goal_x = INF
	_jump_hit_pending = false
	_shake_jump_pending = false
	velocity.x = 0.0
	return true


func is_being_drained() -> bool:
	return _latched or _state == State.DRAINED


func cancel_drain() -> void:
	if boss_target:
		_latched = false
		queue_redraw()
		return
	if is_being_drained():
		_state = State.GUARD


func finish_drain() -> void:
	if _latched:
		_latched = false
		take_damage(roundi(_player.sword_damage() * 1.5), "blood_drain")
		return
	if is_being_drained():
		health = 0
		_defeat("blood_drain")
		queue_redraw()


func _defeat(method: String) -> void:
	if _state == State.DEFEATED:
		return
	if boss_target and is_instance_valid(_player):
		_player.collect_blood(3)
	_stun = 0
	_state = State.DEFEATED
	_elapsed = 0.0
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", TERRAIN_MASK)
	if not method.is_empty():
		var analytics: Analytics = get_node("/root/GameAnalytics")
		analytics.enemy_killed(method)


func _melee_warning() -> bool:
	return not spellcaster


func _health_bar_y() -> int:
	return -76 if armored or spellcaster else -59


func _draw() -> void:
	if health <= 0:
		return
	if _on_ground:
		Flash.shadow(self, 18 if armored else 12)
	var top := _health_bar_y()
	if passive and is_drainable():
		top = -48
	if _stun > 0:
		_draw_stars(top - 10)
	var casting := _state == State.ATTACK and _elapsed < _strike_time
	if not boss_target and (health < max_health or casting or _jump_hit_pending):
		draw_rect(Rect2(-18, top, 36, 5), Color("140f22"))
		draw_rect(Rect2(-16, top + 1, 32, 3), Color("413046"))
		var width := roundf(32.0 * health / max_health)
		draw_rect(Rect2(-16, top + 1, width, 3), Color("cc4354"))
		draw_rect(Rect2(-16, top + 1, width, 1), Color("fa8c73"))
	if is_drainable() and (not boss_target or _player.feed_cooldown_remaining <= 0):
		var size := Vector2(17, 17) * blood_pulse_scale
		draw_texture_rect(BLOOD_DROP, Rect2(Vector2(0, top - 10) - size * 0.5, size), false)
	if casting and _melee_warning():
		var t := _elapsed / _strike_time
		var point := Vector2(_facing * (23 if armored else 31), -42 if armored else -31)
		# The shrinking diamond leads into the actual guard interval. A cyan
		# cross also changes shape so timing never depends on colour alone.
		var until := _strike_time - _elapsed
		var learned := _player_available() and _player.rank(Player.Blood.PARRY) >= 1
		var ready := learned and until <= Player.PARRY_WINDOW
		var flare := Color("83ffff") if ready else Color("ffdc83")
		if learned and until <= 0.29:
			var r := 4 + roundi(14 * maxf(0, until - Player.PARRY_WINDOW) / (0.29 - Player.PARRY_WINDOW))
			for side in [-1, 1]:
				for other in [-1, 1]:
					draw_line(point + Vector2(side * r, 0), point + Vector2(0, r * other), Color("9af8ff"), 2)
		draw_texture_rect(preload("res://assets/game/dusk/halo.png"), Rect2(point - Vector2(32, 32),
			Vector2(64, 64)), false, Color("49eafaed") if ready else Color(1.0, 0.35, 0.10, 0.55 + t * 0.45))
		var radius := 3 + roundi(t * 7)
		draw_rect(Rect2(point - Vector2(1, radius), Vector2(2, 2 * radius)), flare)
		draw_rect(Rect2(point - Vector2(radius, 1), Vector2(2 * radius, 2)), flare)
		draw_rect(Rect2(-16, top + 6, roundf(32 * t), 2), flare)
	if _jump_hit_pending and _jump_landing.is_finite() and _state == State.GUARD:
		var p := to_local(_jump_landing).round()
		var radius := KNIGHT_LANDING_RADIUS if armored else HUNTRESS_LANDING_RADIUS
		var t := clampf((velocity.y + JUMP_LIFT) / (JUMP_LIFT * 2), 0.0, 1.0)
		draw_rect(Rect2(p - Vector2(radius, 5), Vector2(2 * radius, 5)), Color("ef392c66"))
		for side in [-1, 1]:
			var edge := p + Vector2(radius * side, -6)
			draw_rect(Rect2(edge, Vector2(2, 7)), Color("ffc071"))
			draw_rect(Rect2(p + Vector2(-radius * t if side < 0 else 0.0, -3),
				Vector2(radius * t, 3)), Color("ff863d"))
			draw_line(p + Vector2(0, -8), p + Vector2(5 * side, -13), Color("ffe1a0"), 2)


func _draw_stars(y: int) -> void:
	var phase := 1.0 - _stun / STUN_DURATION
	var radius := 18.0 + 5.0 * sin(phase * PI)
	for i in 3:
		var angle := phase * TAU + TAU * i / 3
		var point := Vector2(radius * cos(angle), y + 5 * sin(angle) + 10 * sin(phase * PI)).round()
		draw_rect(Rect2(point - Vector2(3, 1), Vector2(7, 3)), Color("2c1227"))
		draw_rect(Rect2(point - Vector2(1, 4), Vector2(3, 9)), Color("2c1227"))
		draw_line(point + Vector2.UP * 3, point + Vector2.DOWN * 3, Color("ffbf54"))
		draw_line(point + Vector2.LEFT * 2, point + Vector2.RIGHT * 2, Color("ffe592"))
		draw_rect(Rect2(point - Vector2.ONE, Vector2(2, 2)), Color("ffffcd"))


func _process(delta: float) -> void:
	var next_scale := 1.0
	if (is_drainable() and _player_available()
			and global_position.distance_squared_to(_player.global_position) <= Player.BLOOD_NOTICE_RANGE * Player.BLOOD_NOTICE_RANGE):
		_blood_pulse_phase = fposmod(_blood_pulse_phase + delta * TAU / BLOOD_PULSE_PERIOD, TAU)
		next_scale += (1.0 - cos(_blood_pulse_phase)) * 0.5 * BLOOD_PULSE_GROWTH
	else:
		_blood_pulse_phase = 0.0
	if next_scale != blood_pulse_scale:
		blood_pulse_scale = next_scale
		queue_redraw()


func _shake_rider() -> bool:
	if _shake_jump_pending:
		_shake_jump_pending = false
		velocity.y = -SHAKE_JUMP_LIFT
		_play_takeoff_sound()
		return true
	if not _player_available() or not _player.is_on_floor():
		return false
	var offset := _player.global_position - global_position
	if absf(offset.x) > SHAKE_CLEARANCE or offset.y >= 0.0 or offset.y < -60.0:
		return false
	if not _is_supported_by(_player, self):
		return false
	if _player.vault():
		_jump_retry = 0.38
		_cooldown = 0.32
		return true
	var direction := signf(offset.x) if absf(offset.x) > 1.0 else _facing
	if _player.test_move(_player.global_transform, Vector2(direction * SHAKE_CLEARANCE, 0.0)):
		direction = -direction
	_player.throw_off(direction)
	# Give the rider a physics step to move before the enemy follows upward.
	_shake_jump_pending = true
	return true


func _is_supported_by(body: CharacterBody2D, support: CharacterBody2D) -> bool:
	var floor_dot := cos(body.floor_max_angle) - 0.001
	for index in range(body.get_slide_collision_count()):
		var contact := body.get_slide_collision(index)
		if contact.get_collider() == support and contact.get_normal().dot(body.up_direction) >= floor_dot:
			return true
	# A stationary or snapped body may have no slide contact this frame.
	var contact := KinematicCollision2D.new()
	return (body.test_move(body.global_transform, -body.up_direction * 2.0, contact)
		and contact.get_collider() == support and contact.get_normal().dot(body.up_direction) >= floor_dot)


func _guard(delta: float) -> void:
	if passive:
		return
	if _can_detect_player():
		if _alert_time == 0.0:
			_opening_attack_pending = true
		_last_seen = _player.global_position
		_alert_time = ALERT_DURATION
		var distance := _player.global_position.x - global_position.x
		if absf(distance) > 1.0:
			_facing = signf(distance)
		if _try_attack_jump(distance, delta):
			return
		if _cooldown == 0.0 and _can_hit_player(strike_reach):
			_state = State.ATTACK
			_elapsed = 0.0
			_opening_attack_pending = false
			return
		if _can_hit_player(attack_start_reach):
			return
	if _alert_time > 0.0 and _player_available():
		_follow(_last_seen, chase_speed, delta)
		return
	var left := _spawn.x - patrol_radius
	var right := _spawn.x + patrol_radius
	if global_position.x < left - 1.0 or global_position.x > right + 1.0:
		_follow(_spawn, patrol_speed, delta)
		return

	var endpoint := left if _patrol_direction < 0.0 else right
	if absf(global_position.x - endpoint) <= 0.1 or is_on_wall():
		_patrol_direction = -_patrol_direction
		endpoint = left if _patrol_direction < 0.0 else right
	if not _walk(endpoint, patrol_speed, delta):
		_patrol_direction = -_patrol_direction


func _follow(target: Vector2, speed: float, delta: float) -> void:
	var target_is_higher := global_position.y - target.y > 23.0
	# Pursue a known landing instead of jumping to intercept a player above a pit.
	var chasing := _alert_time > 0 and _player_available()
	var can_try_jump := _jump_retry == 0.0 and (not chasing or _player.is_on_floor())
	if target_is_higher and can_try_jump:
		_jump_retry = 0.16
		if _plan_jump(target, delta, true):
			return
	if not _walk(target.x, speed, delta) and can_try_jump:
		# The way uphill can start with a gap to a platform at the current height.
		_jump_retry = 0.16
		_plan_jump(target, delta, false)


func _walk(target_x: float, speed: float, delta: float) -> bool:
	var distance := target_x - global_position.x
	if absf(distance) <= 0.1:
		return true
	var direction := signf(distance)
	var ahead := global_position + Vector2(direction * 16.0, 0.0)
	if is_on_wall() and direction * get_wall_normal().x < 0.0:
		return false
	if not _floor_at(ahead, 21.0, 22.0).is_finite():
		return false
	_facing = direction
	velocity.x = clampf(distance / delta, -speed, speed)
	return true


func _try_attack_jump(distance: float, delta: float) -> bool:
	if not _player.is_on_floor() or _jump_retry > 0.0 or _jump_attack_in > 0.0 or _cooldown > 0.0:
		return false
	var min_range := 76.0 if armored else 60.0
	var max_range := 176.0 if armored else 156.0
	if absf(distance) > max_range or (not _opening_attack_pending and absf(distance) < min_range):
		return false
	if absf(global_position.y - _player.global_position.y) > LANDING_HEIGHT or not _clear_chest_ray():
		return false
	var target := _player.global_position - Vector2(_facing * (40.0 if armored else 27.0), 0.0)
	_jump_retry = 0.16
	return _plan_jump(target, delta, false, true)


func _jump_lift() -> float:
	return JUMP_LIFT


func _plan_jump(target: Vector2, delta: float, uphill: bool, attack_jump := false) -> bool:
	var lift := _jump_lift()
	var rise := 138.0 if lift > JUMP_LIFT else JUMP_RISE
	var direction := signf(target.x - global_position.x)
	var directions := [direction] if absf(target.x - global_position.x) >= 12.0 else [-1.0, 1.0]
	var offsets := [0.0] + LANDING_OFFSETS if attack_jump else LANDING_OFFSETS
	var best_score := INF if attack_jump else _distance_to_target(global_position, target) - 8.0
	var attack_radius := KNIGHT_LANDING_RADIUS if armored else HUNTRESS_LANDING_RADIUS
	var solution := Vector2.INF
	var solution_speed := 0.0
	# Plan against the castle. Characters remain solid during the actual jump.
	var motion := PhysicsTestMotionParameters2D.new()
	var excluded: Array[RID] = [_player.get_rid()]
	for enemy: CharacterBody2D in get_tree().get_nodes_in_group(&"enemies"):
		excluded.append(enemy.get_rid())
	motion.exclude_bodies = excluded
	motion.margin = safe_margin
	var contact := PhysicsTestMotionResult2D.new()
	for side: float in directions:
		for offset: float in offsets:
			var ahead := global_position + Vector2(side * offset, 0.0)
			var landing := _floor_at(ahead, rise, JUMP_DROP)
			if not landing.is_finite() or (uphill and landing.y >= global_position.y - 17.0):
				continue
			if attack_jump and (absf(landing.y - _last_seen.y) > LANDING_HEIGHT
					or landing.distance_squared_to(_last_seen) > attack_radius * attack_radius):
				continue
			var score := _distance_to_target(landing, target)
			if score >= best_score or not _has_footing(landing):
				continue
			var height_change := landing.y - global_position.y
			var flight_time := (lift + sqrt(lift * lift + 2.0 * GRAVITY * height_change)) / GRAVITY
			var horizontal_speed := offset / maxf(flight_time - delta, delta)
			if horizontal_speed > JUMP_MAX_SPEED:
				continue
			if not _jump_path_clear(landing, horizontal_speed, flight_time, delta, motion, contact, lift):
				continue
			best_score = score
			solution = landing
			solution_speed = horizontal_speed
	if not solution.is_finite():
		return false
	_jump_goal_x = solution.x
	_jump_landing = solution
	_jump_speed = solution_speed
	# A knight can still navigate steps while the damaging leap recharges.
	_jump_hit_pending = not armored or _jump_attack_in == 0.0
	if _jump_hit_pending:
		_jump_attack_in = KNIGHT_JUMP_ATTACK_INTERVAL if armored else JUMP_ATTACK_INTERVAL
	_opening_attack_pending = false
	if not attack_jump:
		_facing = signf(solution.x - global_position.x)
	velocity.y = -lift
	_steer_jump(delta)
	_play_takeoff_sound()
	return true


func _play_takeoff_sound() -> void:
	_audio.play_at(global_position, Sound.JUMP, -20.0 if armored else -24.0, 0.78 if armored else 1.08)


func _distance_to_target(from: Vector2, to: Vector2) -> float:
	return absf(from.x - to.x) + 1.5 * absf(from.y - to.y)


func _has_footing(landing: Vector2) -> bool:
	# Leave enough stone under both sides of the collision capsule.
	for side in [-14, 14]:
		if not _floor_at(landing + Vector2(side, 0), 12.0, 12.0).is_finite():
			return false
	return true


func _jump_path_clear(landing: Vector2, speed: float, flight_time: float, delta: float,
		motion: PhysicsTestMotionParameters2D, contact: PhysicsTestMotionResult2D, lift: float) -> bool:
	# Repeat the physics steps without moving, using the enemy's actual collision shape.
	var simulated := global_transform
	var vertical_speed := -lift
	for _frame in range(ceili((flight_time + 0.10) / delta)):
		var horizontal := clampf(landing.x - simulated.origin.x, -speed * delta, speed * delta)
		var step := Vector2(horizontal, vertical_speed * delta)
		motion.from = simulated
		motion.motion = step
		if PhysicsServer2D.body_test_motion(get_rid(), motion, contact):
			var position_at_hit := simulated.origin + contact.get_travel()
			var at_landing := absf(position_at_hit.x - landing.x) < 14.0 and absf(position_at_hit.y - landing.y) < 9.0
			return step.y > 0.0 and contact.get_collision_normal().y <= -0.70 and at_landing
		simulated.origin += step
		vertical_speed += GRAVITY * delta
	return false


func _steer_jump(delta: float) -> void:
	velocity.x = clampf((_jump_goal_x - global_position.x) / delta, -_jump_speed, _jump_speed)


func _finish_jump(fall_speed: float) -> void:
	var planned := is_finite(_jump_goal_x)
	_jump_goal_x = INF
	if planned:
		_jump_retry = KNIGHT_JUMP_LANDING_RECOVERY if armored else 0.16
	var ground := _floor_at(global_position, 1.0, 2.0)
	var strike_ready := _jump_hit_pending
	_jump_hit_pending = false
	if not ground.is_finite():
		return
	if planned and _state == State.GUARD and (strike_ready or not armored):
		_state = State.LAND
		_elapsed = 0.0
		_cooldown = recovery
		if strike_ready:
			if armored:
				_play_ground_impact(ground)
				_try_jump_hit(KNIGHT_LANDING_RADIUS, LANDING_HEIGHT)
				return
			_try_jump_hit(HUNTRESS_LANDING_RADIUS, LANDING_HEIGHT)
	if fall_speed > 160.0:
		_audio.play_at(global_position, Sound.LANDING, -29.0)


func _try_jump_hit(radius: float, height: float, forward_only := false) -> bool:
	if _jump_hit_player or not _player_available():
		return false
	var offset := _player.global_position - global_position
	if forward_only:
		# Aim the diving spear below the huntress's chest.
		offset.y -= 14.0
	if absf(offset.y) > height or offset.length_squared() > radius * radius:
		return false
	if (forward_only and offset.x * _facing < -8.0) or not _clear_chest_ray():
		return false
	_deal_jump_damage()
	return true


func _deal_jump_damage() -> void:
	var direction := signf(_player.global_position.x - global_position.x)
	_player.receive_hit(attack_damage, direction)
	_jump_hit_player = true


func _play_ground_impact(ground: Vector2) -> void:
	_audio.play_at(ground, Sound.KNIGHT_LANDING, -16.0)
	var impact := Sprite2D.new()
	impact.name = "KnightGroundImpact"
	impact.texture = ground_impact_texture
	impact.hframes = 9
	impact.offset.y = -37.0
	impact.scale = Vector2(KNIGHT_LANDING_RADIUS * 2.0 / 112.0, 0.53)
	impact.modulate = Color(0.90, 0.79, 0.69, 0.92)
	impact.top_level = true
	impact.z_as_relative = false
	impact.z_index = 3
	add_child(impact, true)
	impact.global_position = ground
	var animation := impact.create_tween()
	animation.tween_property(impact, "frame", 8, 0.44)
	animation.tween_property(impact, "modulate:a", 0.0, 0.15)
	animation.tween_callback(impact.queue_free)


func _floor_at(at: Vector2, rise: float, drop: float) -> Vector2:
	var hit := _terrain_ray(at - Vector2(0, rise), at + Vector2(0, drop))
	if hit.is_empty() or hit.normal.y > -0.70:
		return Vector2.INF
	return hit.position


func _wind_up(delta: float) -> void:
	if _can_hit_player(strike_reach + 18.0):
		var distance := (_player.global_position.x - global_position.x) * _facing
		if distance > attack_start_reach and _player.velocity.x * _facing > 20.0:
			_walk(_player.global_position.x, chase_speed * 0.65, delta)


func _swing_sound() -> void:
	if armored:
		_audio.play_at(global_position, Sound.HEAVY_SWING, -20.0)
	else:
		_audio.play_at(global_position, Sound.LIGHT_SWINGS[0], -26.0)


func _strike() -> void:
	_swing_sound()
	if not _can_hit_player(strike_reach):
		return
	var distance := _player.global_position.x - global_position.x
	if distance * _facing >= -5.0:
		if _player.can_parry(global_position.x):
			_player.parry()
			stagger()
		else:
			_player.receive_hit(attack_damage, _facing)


func _player_available() -> bool:
	return is_instance_valid(_player) and _player.health > 0 and _player._fall_reappear <= 0 and _player.is_physics_processing()


func _can_detect_player() -> bool:
	if not _player_available():
		return false
	var offset := _player.global_position - global_position
	if absf(offset.x) > ALERT_REACH or absf(offset.y) > ALERT_HEIGHT:
		return false
	# Look over a raised step, while still respecting solid floors and walls.
	return _clear_chest_ray() or _terrain_ray(global_position - Vector2(0, 56),
		_player.global_position - Vector2(0, 46)).is_empty()


func _can_hit_player(reach: float) -> bool:
	if not _player_available():
		return false
	var offset := _player.global_position - global_position
	return absf(offset.x) <= reach and absf(offset.y) <= STRIKE_HEIGHT and _clear_chest_ray()


func _clear_chest_ray() -> bool:
	if global_position.is_equal_approx(_player.global_position):
		return true
	var chest := Vector2(0, -21)
	return _terrain_ray(global_position + chest, _player.global_position + chest).is_empty()


func _terrain_ray(start: Vector2, end: Vector2) -> Dictionary:
	var query := PhysicsRayQueryParameters2D.create(start, end, TERRAIN_MASK)
	query.hit_from_inside = true
	return get_world_2d().direct_space_state.intersect_ray(query)


func _animate(delta: float) -> void:
	var pose := Pose.IDLE
	var column := floori(_animation_time * 7) % 8
	var animation := &"idle"
	if not is_on_floor() and not spellcaster:
		pose = Pose.LEAP
		animation = &"jump"
		column = clampi(floori(4.0 + velocity.y / 119.0), 0, 7)
		if _jump_hit_pending and velocity.y >= 0.0:
			animation = &"jump_attack"
			pose = Pose.SLAM
			column = mini(5, floori(velocity.y / 72.0))
	elif absf(velocity.x) > 1.0 and not spellcaster:
		pose = Pose.RUN
		animation = &"run"
		column = floori(_animation_time * clampf(absf(velocity.x) / 8.0, 5, 16)) % 8
	elif passive and is_drainable() and not spellcaster:
		pose = Pose.KNEEL
		animation = &"kneel"
	match _state:
		State.ATTACK:
			pose = Pose.STRIKE
			animation = &"attack"
			var contact := 4 if armored else 3
			if _elapsed < _strike_time:
				column = floori(_elapsed * contact / _strike_time)
			else:
				var follow := (_elapsed - _strike_time) / maxf(0.01, _attack_duration - _strike_time)
				column = mini(7, contact + floori(follow * (8 - contact)))
		State.LAND:
			pose = Pose.SLAM
			animation = &"jump_attack"
			column = 6 if _elapsed < 0.13 else 7
		State.HURT, State.DRAINED:
			pose = Pose.RECOIL
			animation = &"hurt"
			column = 0 if _state == State.DRAINED else mini(7, floori(8 * _elapsed / HURT_DURATION))
		State.DEFEATED:
			pose = Pose.ASH
			animation = &"death"
			column = mini(7, floori(8 * _elapsed / DEATH_DURATION))
	if _stun > 0.0:
		pose = _sprite.vframes - 1
		animation = &"stun"
		column = _stun_frame()
	if _animation != animation:
		_animation = animation
		_animation_time = 0.0
	_animation_time += delta
	_sprite.frame_coords = Vector2i(column, pose)
	_sprite.flip_h = _facing < 0.0
	_hit_reaction.draw_pose(_sprite, _sprite_anchor, delta)
