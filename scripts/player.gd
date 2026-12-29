extends CharacterBody2D

const ReturnFlight := preload("res://scripts/bat_return.gd")
const Blood := preload("res://scripts/blood_path.gd")
const Flash := preload("res://scripts/combat_flash.gd")
const Sound := preload("res://scripts/castle_audio.gd")
const HitReaction := preload("res://scripts/hit_reaction.gd")

const SPEED := 238.0
const CROUCH_SPEED := 62.0
const CROUCH_HEIGHT := 26.0
const CROUCH_STRIDE := 22.0
const GROUND_ACCELERATION := 1500.0
const GROUND_BRAKING := 1150.0
const TURN_ACCELERATION := 2050.0
const AIR_ACCELERATION := 1200.0
const AIR_BRAKING := 600.0
const RUN_LINGER := 0.08
const JUMP_SPEED := 452.0
const UPDRAFT_SPEED := 648.0
const THROW_OFF_SPEED := 290.0
const THROW_OFF_LIFT := 400.0
const VAULT_LIFT := 162.0
const VAULT_GRACE := 0.146
const GRAVITY := 1320.0
const JUMP_GRACE := 0.10
const STEP_STRIDE := 42.0
const SPECIAL_DURATION := 0.41
const GROUND_WIND := 0.44
const MAX_HEALTH := 100
const DAY_MAX_HEALTH := 85
const DAY_FEED_HEAL := 8
const FEED_RANGE := 52.0
const BLOOD_NOTICE_RANGE := 86.0
const FEED_DURATION := 0.50
const FEED_COOLDOWN := 5.0
const FEED_HEAL_FRACTION := 0.15
const REPEAT_WINDOW := 0.72
const EXTRA_HEAL := 5
const DASH_COOLDOWN := 2.5
const DASH_DURATION := 0.16
const DASH_SPEED := 738.0
const DASH_DAMAGE := 10
const DASH_HEAL_PER_HIT := 3
const FANG_DAMAGE := 20
const FANG_HEAL := 5
const GUARD_GRACE := 0.42
const PARRY_WINDOW := 0.135
const FALL_DAMAGE := 15
const FALL_INVULNERABILITY := 0.5
const FALL_REAPPEAR_DURATION := 0.78
const REDUCED_RETURN := 0.24
const PLAYER_LAYER := 2
const ENEMY_LAYER := 3
const DASH_FRAMES := [56, 57, 58, 59, 60, 61, 62, 63]
const STOMP_DAMAGE := 2
const ATTACK_DAMAGE := 20
const ATTACK_FPS := 24.0
const ATTACK_MOVE_FACTOR := 0.62
const ATTACK_RECOVERY := 0.20
const ATTACK_BUFFER := 0.14
const FIRST_STRIKE_FRAME := 3
const LAST_STRIKE_FRAME := 5
const ATTACK_REACH := 29.0
# Each attack row has the same contact columns, regardless of footwork.
const BRACE_FRAME := 97
const LAND_TIME := 0.116
const LAND_FRAME := 96
const AIR_CUT := 104
const STEP_CUT := 120
const SALUTE_FRAME := 136
const COUNTER_FRAME := 152
const AIR_COUNTER_FRAME := 160
const BATS := preload("res://assets/game/dusk/nightflight.png")
const HURT_FRAME := 32
const DEFEAT_FPS := 13.0
const FRAMES := {
	"idle": [0, 1, 2, 3, 4, 5, 6, 7],
	"run": [8, 9, 10, 11, 12, 13, 14, 15],
	"attack": [16, 17, 18, 19, 20, 21, 22, 23],
	"jump": [24, 25, 26, 27],
	"fall": [28, 29, 30, 31],
	"defeat": [40, 41, 42, 43, 44, 45, 46, 47],
	"crouch": [48, 49, 50, 51, 52, 53, 54, 55],
	"feed": [64, 65, 66, 67, 68, 69, 70, 71],
	"riposte": [72, 73, 74, 75, 76, 77, 78, 79],
}

signal health_delta(amount: int)
signal health_changed(current: int, maximum: int)
signal defeated
signal dash_ability_unlocked
signal blood_gained(drops: int, point_earned: bool)
signal parried

var health := MAX_HEALTH
var max_health := MAX_HEALTH
var feed_cooldown_remaining := 0.0
var blood_drinks := 0
var training_guard := false
var skills := Blood.new()
var talent_cooldowns := {Blood.WEAPON: 0.0, Blood.PARRY: 0.0, Blood.ARMOR: 0.0}
var _daylight := false
var _talent_rng := RandomNumberGenerator.new()
var _riposte := false
var _empowered_swing := false
var _critical_checked := false
var _special_time := 0.0
var _special_kind := -1
var _special_facing := 1
var _dash_rank := 0
var wind := 0.0
var dash_cooldown_remaining := 0.0
var preferred_form := Blood.FANG
var _dash_form := ""
var _wing_age := -1.0
var _wing_from := Vector2.ZERO
var _wing_facing := 1
var _repeat_window := 0.0
var _repeat_armed := false
var _repeat_buffer := false
var _dash_time := -1.0
var _dash_restore_mask := 0
var _feed_time := -1.0
var _feed_target: Node2D
var _coyote_time := 0.0
var _vault_time := 0.0
var _jump_buffer := 0.0
var in_updraft := false
var _throne_x := INF
var _coronation_time := 0.0
var _animation := ""
var _animation_time := 0.0
var _run_linger := 0.0
var _move_direction := 1.0
var _facing := 1
var swing_number := 0
var _attack_time := -1.0
var _attack_recovery := 0.0
var _attack_buffer := 0.0
var _attack_held := false
var _hit_grace := 0.0
var _guard_time := 0.0
var _on_ground := false
var _swing_played := false
var _return_swing := false
var _countering := false
var _chain_window := 0.0
var _feeding_buffer := 0.0
var _leading_foot := 0
var _move_hits := {}
var _step_distance := 0.0
var _hit_reaction := HitReaction.new()
var _defeat_time := 0.0
var _fall_invulnerability := 0.0
var _fall_reappear := 0.0
var _return_duration := FALL_REAPPEAR_DURATION
var _return_origin := Vector2.ZERO
var _landing := 0.0
var _motion := true
var crouching := false

@onready var _body: CollisionShape2D = $CollisionShape2D
@onready var _standing_shape := _body.shape as CapsuleShape2D
@onready var _low_shape := _standing_shape.duplicate() as CapsuleShape2D
@onready var sprite: Sprite2D = $Sprite
@onready var strike: ShapeCast2D = $Strike
@onready var _dash_strike: ShapeCast2D = $DashStrike
@onready var _dash_strike_anchor := _dash_strike.position
@onready var _dash_particles: CPUParticles2D = $DashParticles
@onready var _feed_sound: AudioStreamPlayer2D = $FeedSound
@onready var _audio := get_node("/root/CastleAudio") as Sound
@onready var _sprite_anchor := sprite.position
@onready var _last_safe_ground := global_position
@onready var _reappear_particles: CPUParticles2D = $ReappearParticles


func _ready() -> void:
	# Hear from the hero even when the portrait camera sits above the controls.
	$Listener.make_current()
	# The standing capsule is also used by DashStrike.
	_low_shape.height = CROUCH_HEIGHT
	get_node("/root/CastleSave").settings_changed.connect(_apply_settings)
	_apply_settings()


func _apply_settings() -> void:
	_motion = get_node("/root/CastleSave").settings.motion
	_dash_particles.visible = _motion
	_reappear_particles.visible = _motion
	if not _motion:
		_wing_age = -1.0
		_dash_particles.emitting = false
		_reappear_particles.emitting = false
	queue_redraw()
	if not _audio.effects:
		_feed_sound.stop()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"move_left"):
		_move_direction = -1.0
	elif event.is_action_pressed(&"move_right"):
		_move_direction = 1.0


func _physics_process(delta: float) -> void:
	if is_finite(_throne_x):
		_coronation(delta)
		return
	for branch in talent_cooldowns:
		talent_cooldowns[branch] = maxf(0, talent_cooldowns[branch] - delta)
	if _special_time > 0:
		_special_time = maxf(0, _special_time - delta)
		queue_redraw()
	if _wing_age >= 0:
		_wing_age += delta
		if _wing_age > DASH_DURATION + 0.21 or health == 0:
			_wing_age = -1.0
		queue_redraw()
	_landing = maxf(0, _landing - delta)
	_hit_grace = maxf(0.0, _hit_grace - delta)
	_vault_time = maxf(0, _vault_time - delta)
	_guard_time = maxf(0.0, _guard_time - delta)
	_repeat_window = maxf(0.0, _repeat_window - delta)
	if _on_ground != is_on_floor():
		_on_ground = is_on_floor()
		queue_redraw()
	_fall_invulnerability = maxf(0.0, _fall_invulnerability - delta)
	if _fall_reappear > 0:
		_advance_return(delta)
		return
	if _dash_time < 0.0:
		_restore_dash_collision()
	if health == 0:
		_animate_defeat(delta)
		return
	feed_cooldown_remaining = maxf(0.0, feed_cooldown_remaining - delta)
	dash_cooldown_remaining = maxf(0.0, dash_cooldown_remaining - delta)
	_remember_safe_ground()
	# Keep a late tap through the last few frames of a bite or a dash.
	_jump_buffer = JUMP_GRACE if Input.is_action_just_pressed(&"jump") else maxf(0.0, _jump_buffer - delta)
	if _dash_time >= 0.0:
		if _repeat_armed and Input.is_action_just_pressed(&"dash"):
			_repeat_buffer = true
		_update_dash(delta)
		return
	_update_crouch()
	# A bite queued during the follow-through takes priority over a held sword.
	var wants_feed := Input.is_action_just_pressed(&"feed")
	_feeding_buffer = 0.24 if wants_feed and _attack_time >= 0.0 else maxf(0.0, _feeding_buffer - delta)
	if _feed_time >= 0.0 or (not crouching and (wants_feed or _feeding_buffer > 0) and _try_start_feed()):
		_feeding_buffer = 0
		_update_feed(delta)
		return
	var was_grounded := is_on_floor()
	var axis := _move_axis()
	var wants_dash := Input.is_action_just_pressed(&"dash") or (_repeat_buffer and repeat_ready())
	_repeat_buffer = false
	if not crouching and wants_dash and _try_start_dash(axis):
		_update_dash(delta)
		return
	_update_attack_input(axis, delta)
	# The weight of a ground swing must not cut an ongoing jump short.
	var speed := SPEED * ATTACK_MOVE_FACTOR if was_grounded and _attack_time >= 0.0 else SPEED
	if crouching:
		speed = CROUCH_SPEED
	var acceleration := GROUND_ACCELERATION if was_grounded else AIR_ACCELERATION
	if axis == 0.0:
		acceleration = GROUND_BRAKING if was_grounded else AIR_BRAKING
	elif was_grounded and axis * velocity.x < 0.0:
		acceleration = TURN_ACCELERATION
	var drift := wind * (0.0 if crouching else GROUND_WIND if was_grounded else 1.0)
	velocity.x = move_toward(velocity.x, axis * speed + drift, acceleration * delta)
	_run_linger = RUN_LINGER if axis != 0.0 else maxf(0.0, _run_linger - delta)
	_coyote_time = JUMP_GRACE if is_on_floor() else maxf(0.0, _coyote_time - delta)
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, 900.0)
	if not crouching and _jump_buffer > 0.0 and maxf(_coyote_time, _vault_time) > 0.0:
		_vault_time = 0
		velocity.y = -UPDRAFT_SPEED if in_updraft else -JUMP_SPEED
		_jump_buffer = 0.0
		_coyote_time = 0.0
		Flash.burst(self, Vector2.ZERO, Color("ffcd82"), true)
		if in_updraft:
			_audio.play_at(global_position, Sound.UPDRAFT, -16.0)
		else:
			_audio.play_at(global_position, Sound.JUMP, -21.0)
	# Releasing jump early gives a shorter jump over narrow breaks.
	if Input.is_action_just_released(&"jump") and velocity.y < -210.0:
		velocity.y = -210.0
	var fall_speed := velocity.y
	move_and_slide()
	if was_grounded and is_on_floor() and absf(velocity.x) > (5.0 if crouching else 40.0):
		var stride := CROUCH_STRIDE if crouching else STEP_STRIDE
		_step_distance += absf(get_position_delta().x)
		if _step_distance >= stride:
			_step_distance -= stride
			_leading_foot = 1 - _leading_foot
			_audio.play_at(global_position, Sound.STEPS.pick_random(), -29.0 if crouching else -23.0)
	else:
		_step_distance = 0.0
	if not was_grounded and is_on_floor() and fall_speed >= 150.0:
		_landing = LAND_TIME
		_land_on_enemy()
		Flash.burst(self, Vector2.ZERO, Color("b9a789"), true)
		_audio.play_at(global_position, Sound.LANDING, -20.0)

	if _attack_time >= 0.0:
		var frame_index := floori(_attack_time * ATTACK_FPS)
		if frame_index < FRAMES["attack"].size():
			_show_frame(_swing_frame(frame_index), delta)
			if frame_index >= FIRST_STRIKE_FRAME and frame_index <= LAST_STRIKE_FRAME:
				if not _swing_played:
					_swing_played = true
					if _empowered_swing:
						_special(Blood.PARRY)
					_audio.play_at(global_position, Sound.LIGHT_SWINGS.pick_random(), -21.0)
				get_tree().call_group(&"suspended", &"on_sword", strike.global_position, _facing, swing_number)
				_hit_targets(strike, sword_damage(), "sword")
			_attack_time += delta
			return
		_attack_time = -1.0
		_attack_recovery = ATTACK_RECOVERY
		_chain_window = ATTACK_RECOVERY + 0.34
		_animation = ""
	_animate(delta)


func _swing_frame(index: int) -> int:
	if _countering:
		return (COUNTER_FRAME if is_on_floor() else AIR_COUNTER_FRAME) + index
	var second := 8 if _return_swing else 0
	if not is_on_floor():
		return AIR_CUT + second + index
	if absf(get_position_delta().x) > 0.7:
		return STEP_CUT + second + index
	return FRAMES["riposte" if _return_swing else "attack"][index]


func _update_crouch() -> void:
	var action := (Input.is_action_just_pressed(&"jump") or Input.is_action_just_pressed(&"attack")
		or (Input.is_action_just_pressed(&"dash") and dash_readiness() == 1.0)
		or Input.is_action_just_pressed(&"feed"))
	var want_low := (is_on_floor() and Input.is_action_pressed(&"crouch") and not action
		and _attack_time < 0.0 and _feed_time < 0.0 and _jump_buffer == 0.0 and _attack_buffer == 0.0)
	if want_low == crouching:
		return
	# Sweeping the short capsule upward tests exactly the space needed to stand.
	if crouching and test_move(global_transform, Vector2.UP * (_standing_shape.height - CROUCH_HEIGHT)):
		return
	_set_crouching(want_low)


func _set_crouching(low: bool) -> void:
	crouching = low
	_step_distance = 0.0
	_body.shape = _low_shape if crouching else _standing_shape
	_body.position.y = -_body.shape.height * 0.5
	if crouching:
		_audio.play_at(global_position, Sound.CROUCH, -22.0)


func _move_axis() -> float:
	var left := Input.is_action_pressed(&"move_left")
	var right := Input.is_action_pressed(&"move_right")
	if left and right:
		return _move_direction
	if left or right:
		_move_direction = -1.0 if left else 1.0
		return Input.get_axis(&"move_left", &"move_right")
	return 0.0


func _update_attack_input(axis: float, delta: float) -> void:
	_chain_window = maxf(0.0, _chain_window - delta)
	_attack_recovery = maxf(0.0, _attack_recovery - delta)
	var down := Input.is_action_pressed(&"attack")
	var fresh := Input.is_action_just_pressed(&"attack") or (down and not _attack_held)
	_attack_held = down
	_attack_buffer = ATTACK_BUFFER if fresh else maxf(0.0, _attack_buffer - delta)
	if _attack_time >= 0.0:
		return
	if axis != 0.0:
		_facing = 1 if axis > 0.0 else -1
	if crouching or _attack_recovery > 0.0:
		return
	if _attack_buffer <= 0.0 and not down:
		return
	# Only a deliberate press guards. Repeating swings by holding never auto-parry.
	_guard_time = PARRY_WINDOW if _attack_buffer > 0.0 else 0.0
	_countering = false
	_return_swing = not _return_swing and _chain_window > 0.0
	swing_number += 1
	# Commit the charge on the next swing, even on a miss or a guard.
	_empowered_swing = _riposte
	if _empowered_swing:
		_riposte = false
		talent_cooldowns[Blood.PARRY] = Blood.COUNTER_DELAY
	_critical_checked = false
	_attack_time = 0.0
	_attack_buffer = 0.0
	_swing_played = false
	_move_hits.clear()
	strike.position.x = _facing * ATTACK_REACH


func attack_readiness() -> float:
	if _attack_time >= 0.0:
		return 0.0
	return 1.0 - _attack_recovery / ATTACK_RECOVERY


func bite_interval() -> float:
	return FEED_COOLDOWN - (1.0 if rank(Blood.BITE) >= 1 else 0.0)


func sword_damage() -> int:
	return ATTACK_DAMAGE + int([0, 2, 5, 5][rank(Blood.WEAPON)])


func boss_bite_damage() -> int:
	return roundi(sword_damage() * 1.5)


func bite_healing(daylight: bool, bite_rank: int, armor_rank: int) -> int:
	var by_day := 10 if armor_rank >= 2 else DAY_FEED_HEAL
	var base := by_day if daylight else roundi(MAX_HEALTH * FEED_HEAL_FRACTION)
	return base + (EXTRA_HEAL if bite_rank >= 2 else 0)


func dash_form() -> String:
	return preferred_form if rank(Blood.DASH) == 3 else ""


func choose_form(form: String) -> bool:
	if rank(Blood.DASH) < 3 or form not in [Blood.FANG, Blood.WING]:
		return false
	if preferred_form != form:
		preferred_form = form
		_clear_repeat()
	return true


func _clear_repeat() -> void:
	_repeat_armed = false
	_repeat_window = 0.0
	_repeat_buffer = false


func repeat_ready() -> bool:
	return _repeat_window > 0 and dash_form() == Blood.WING


func dash_interval() -> float:
	return DASH_COOLDOWN - (1.0 if rank(Blood.DASH) >= 1 else 0.0)


func dash_readiness() -> float:
	if repeat_ready():
		return 1.0
	return 1.0 - dash_cooldown_remaining / dash_interval()


func _try_start_dash(axis: float) -> bool:
	var repeat := repeat_ready()
	if _dash_time >= 0 or (dash_cooldown_remaining > 0.0 and not repeat):
		return false
	if _attack_time >= 0.0:
		if _attack_time * ATTACK_FPS <= LAST_STRIKE_FRAME:
			return false
		_attack_time = -1.0
		_attack_recovery = ATTACK_RECOVERY
	if axis != 0.0:
		_facing = 1 if axis > 0.0 else -1
	_dash_time = 0.0
	_dash_form = dash_form()
	_repeat_window = 0.0
	_repeat_armed = _dash_form == Blood.WING and not repeat
	dash_cooldown_remaining = dash_interval()
	_dash_rank = rank(Blood.DASH)
	if _dash_rank >= 2:
		_phase_through_enemies()
	_move_hits.clear()
	_attack_buffer = 0.0
	_jump_buffer = 0.0
	_coyote_time = 0.0
	_vault_time = 0.0
	_step_distance = 0.0
	_dash_particles.direction = Vector2(-_facing, 0)
	_dash_particles.emitting = _motion and _dash_form != Blood.WING
	if _dash_form == Blood.WING and _motion:
		_wing_from = global_position
		_wing_age = 0.0
		_wing_facing = _facing
	_audio.play_at(global_position, Sound.DASH, -16.0, 1.27 if repeat else 0.86 if _dash_form == Blood.FANG else 1.0)
	return true


func _update_dash(delta: float) -> void:
	_chain_window = maxf(0.0, _chain_window - delta)
	_attack_recovery = maxf(0.0, _attack_recovery - delta)
	# A moving cast can miss enemies the vampire is already touching.
	_dash_strike.position = _dash_strike_anchor
	_dash_strike.target_position = Vector2.ZERO
	var fang := _dash_form == Blood.FANG
	var damage := FANG_DAMAGE if fang else DASH_DAMAGE
	var hit_count := _hit_targets(_dash_strike, damage, "dash") if _dash_rank >= 2 else 0
	var start := position
	velocity = Vector2(_facing * DASH_SPEED, 0.0)
	move_and_slide()
	# Sweep only over the travel allowed by the terrain.
	var travel := position - start
	_dash_strike.position = _dash_strike_anchor - travel
	_dash_strike.target_position = travel
	if _dash_rank >= 2:
		hit_count += _hit_targets(_dash_strike, damage, "dash")
		_restore_health(hit_count * (FANG_HEAL if fang else DASH_HEAL_PER_HIT))
	var index := mini(floori(_dash_time / DASH_DURATION * DASH_FRAMES.size()), DASH_FRAMES.size() - 1)
	_show_frame(DASH_FRAMES[index], delta)
	if _wing_age >= 0:
		# Dissolve the cloak during the burst. Restore it before control returns.
		var phase := (_dash_time + delta) / DASH_DURATION
		sprite.self_modulate.a *= 1.0 - 0.95 * smoothstep(0.0, 0.34, phase) * (1.0 - smoothstep(0.70, 1.0, phase))
	_dash_time += delta
	if _dash_time >= DASH_DURATION or (is_on_wall() and get_wall_normal().x * _facing < -0.5):
		_end_dash()
	queue_redraw()


func _end_dash() -> void:
	if _dash_time < 0.0:
		return
	_dash_time = -1.0
	if _wing_age >= 0:
		sprite.self_modulate.a = 1.0
	if _repeat_armed:
		_repeat_window = REPEAT_WINDOW
		_repeat_armed = false
	_restore_dash_collision()
	_dash_particles.emitting = false
	velocity.x = clampf(velocity.x, -SPEED, SPEED)
	_animation = ""
	queue_redraw()


func _restore_dash_collision() -> void:
	if get_collision_layer_value(PLAYER_LAYER) or _fall_invulnerability > 0.0:
		return
	# Re-enabling either side while the bodies overlap would push them apart.
	_dash_strike.position = _dash_strike_anchor
	_dash_strike.target_position = Vector2.ZERO
	_dash_strike.force_shapecast_update()
	if not _dash_strike.is_colliding():
		collision_mask = _dash_restore_mask
		set_collision_layer_value(PLAYER_LAYER, true)


func _phase_through_enemies() -> void:
	if get_collision_layer_value(PLAYER_LAYER):
		_dash_restore_mask = collision_mask
		set_collision_mask_value(ENEMY_LAYER, false)
		set_collision_layer_value(PLAYER_LAYER, false)


func _remember_safe_ground() -> void:
	if not is_on_floor() or _dash_time >= 0.0 or crouching:
		return
	var space := get_world_2d().direct_space_state
	# Record stone with room on both sides, so a ledge or an enemy's head cannot become the return point.
	for offset: Vector2 in [Vector2.ZERO, Vector2(-20, 0), Vector2(20, 0)]:
		var reach := 4.0 if offset == Vector2.ZERO else 22.0
		var point := global_position + offset
		var ray := PhysicsRayQueryParameters2D.create(point - Vector2(0, reach), point + Vector2(0, reach), 1)
		var floor_hit := space.intersect_ray(ray)
		if floor_hit.is_empty() or floor_hit["normal"].dot(up_direction) < cos(floor_max_angle):
			return
	_last_safe_ground = global_position


func recover_from_fall() -> void:
	if health == 0 or _fall_reappear > 0:
		return
	_end_feed()
	_end_dash()
	_wing_age = -1.0
	_clear_repeat()
	_set_crouching(false)
	_attack_time = -1.0
	_attack_buffer = 0.0
	_jump_buffer = 0.0
	_coyote_time = 0.0
	_run_linger = 0.0
	_step_distance = 0.0
	velocity = Vector2.ZERO
	_vault_time = 0.0
	_guard_time = 0.0
	_feeding_buffer = 0.0
	var camera := $Camera2D as Camera2D
	var screen := camera.get_screen_center_position()
	var bottom := screen.y + get_viewport_rect().size.y * 0.5 / camera.zoom.y
	var start := Vector2(global_position.x, minf(global_position.y, bottom + 12))
	# Restore the collision body directly onto stone. Only the flock travels
	# through the world, so no exits or intermediate platforms can catch it.
	global_position = _last_safe_ground - Vector2(0, 2)
	_return_origin = start - global_position
	_return_origin.y = maxf(86, _return_origin.y)
	_return_duration = FALL_REAPPEAR_DURATION if _motion else REDUCED_RETURN
	_fall_reappear = _return_duration
	camera.begin_return(screen)
	# Falling always costs HP, even if the previous return's protection has not expired.
	_fall_invulnerability = 0.0
	take_damage(FALL_DAMAGE)
	_fall_invulnerability = _return_duration + FALL_INVULNERABILITY
	_phase_through_enemies()
	_audio.play_at(global_position, Sound.FLOCK, -13.0, 0.93)
	_show_frame(BRACE_FRAME, 0.0)
	queue_redraw()


func return_progress() -> float:
	return 1.0 - _fall_reappear / _return_duration


func _advance_return(delta: float) -> void:
	var before := return_progress()
	_fall_reappear = maxf(0, _fall_reappear - delta)
	velocity = Vector2(0, GRAVITY * delta)
	move_and_slide()
	var t := return_progress()
	if t >= 0.71 and before < 0.71:
		if _motion:
			_reappear_particles.restart()
		_audio.play_at(global_position, Sound.APPEAR, -14.0, 1.25)
	var step := floori(smoothstep(0.7, 1.0, t) * 3)
	_show_frame(LAND_FRAME + step, delta)
	queue_redraw()


func stop_at_exit(throne_x: float) -> void:
	_wing_age = -1.0
	_end_dash.call_deferred()
	_end_feed()
	_throne_x = throne_x
	_hit_grace = 0
	_fall_invulnerability = 0
	_attack_time = -1
	velocity = Vector2.ZERO
	set_process_input(false)


func _coronation(delta: float) -> void:
	# Keep gravity and the real step geometry until both feet reach the dais.
	var remaining := _throne_x - position.x
	if absf(remaining) > 0.5 or not is_on_floor():
		velocity.x = clampf(remaining / delta, -114, 114)
		velocity.y = minf(velocity.y + GRAVITY * delta, 900)
		if absf(remaining) > 0.5:
			_facing = int(signf(remaining))
		move_and_slide()
		_step_distance += absf(get_position_delta().x)
		_animate(delta)
		return
	velocity = Vector2.ZERO
	_facing = -1
	var before := _coronation_time
	_coronation_time += delta
	if before < 0.84 and _coronation_time >= 0.84:
		_audio.play_at(position, Sound.WARD, -12, 0.83)
		Flash.burst(self, Vector2(-1, -56), Color("ffdb83"))
	if _coronation_time < 0.96:
		_show_frame(80 + floori(_coronation_time / 0.12), delta)
	else:
		_show_frame(88 + floori((_coronation_time - 0.96) * 6) % 8, delta)


func set_daylight(exposed: bool) -> void:
	_daylight = exposed
	var limit := (89 if rank(Blood.ARMOR) >= 2 else DAY_MAX_HEALTH) if exposed else MAX_HEALTH
	if max_health == limit:
		return
	max_health = limit
	health = mini(health, max_health)
	health_changed.emit(health, max_health)


func apply_training(run: RefCounted) -> void:
	if run != get_parent().session or run.race():
		return
	_end_dash()
	_clear_repeat()
	_end_feed()
	_attack_time = -1
	_guard_time = 0.0
	_riposte = false
	_empowered_swing = false
	feed_cooldown_remaining = 0.0
	dash_cooldown_remaining = 0.0
	for branch in talent_cooldowns:
		talent_cooldowns[branch] = 0.0
	blood_drinks = run.drops
	skills.restore(run.loadout, blood_drinks)
	preferred_form = run.form
	training_guard = run.invulnerable
	set_daylight(_daylight)
	refill_health()


func rank(branch: int) -> int:
	return skills.levels[branch]


func buy_skill(branch: int) -> bool:
	if health <= 0 or not skills.purchase(branch, blood_drinks):
		return false
	if branch == Blood.ARMOR:
		set_daylight(_daylight)
	if branch == Blood.BITE and rank(branch) == 1:
		feed_cooldown_remaining = maxf(0, feed_cooldown_remaining - 1.0)
	if branch == Blood.DASH and rank(branch) == 1:
		dash_cooldown_remaining = maxf(0, dash_cooldown_remaining - 1.0)
	if branch == Blood.DASH and rank(branch) == 2:
		dash_ability_unlocked.emit()
	get_node("/root/CastleSave").checkpoint(get_parent())
	return true


func can_parry(source_x: float, ranged := false) -> bool:
	if rank(Blood.PARRY) < (2 if ranged else 1):
		return false
	return (_guard_time > 0 and _attack_time >= 0 and _dash_time < 0 and health > 0
		and (source_x - global_position.x) * _facing > 0)


func parry(ranged := false) -> void:
	# Change the pose on contact. Keep the same attack clock, hit list and
	# contact column whether the attacker updates before or after the player.
	_countering = true
	sprite.frame = _swing_frame(sprite.frame_coords.x)
	_guard_time = 0.0
	_hit_grace = 0.24
	Flash.burst(self, Vector2(18 * _facing, -33), Color("8cfcff"))
	_audio.play_at(global_position, Sound.PARRY, -14.5)
	if not ranged and rank(Blood.PARRY) == 3 and talent_cooldowns[Blood.PARRY] <= 0:
		_riposte = true
	parried.emit()


func receive_hit(amount: int, direction: float) -> void:
	# Two enemies landing together count as one hit. Falls and rituals use their own rules.
	if _hit_grace > 0 or _dash_time >= 0 or _fall_invulnerability > 0 or health <= 0:
		return
	_hit_grace = GUARD_GRACE
	if amount > 0 and _proc(Blood.ARMOR, Blood.EVASION_CHANCE, Blood.EVASION_DELAY):
		_special(Blood.ARMOR)
		return
	var reduction := 3 if rank(Blood.ARMOR) >= 1 else 0
	take_damage(maxi(1, amount - reduction) if amount > 0 else 0, direction)


func take_damage(amount: int, direction := 0.0) -> void:
	if training_guard or is_finite(_throne_x) or _fall_invulnerability > 0.0:
		return
	var remaining := maxi(0, health - maxi(0, amount))
	if remaining != health:
		_end_feed()
		if remaining == 0:
			_end_dash()
		health_delta.emit(remaining - health)
		health = remaining
		_animation = ""
		_hit_reaction.begin(direction if not is_zero_approx(direction) else float(-_facing))
		_audio.play_at(global_position, Sound.VAMPIRE_HIT, -17.0)
		health_changed.emit(health, max_health)


func heal(amount: int) -> void:
	if health > 0:
		_restore_health(amount)


func refill_health() -> void:
	if health > 0:
		_restore_health(max_health)


func _restore_health(amount: int) -> void:
	var restored := mini(health + amount, max_health)
	if restored != health:
		health_delta.emit(restored - health)
		health = restored
		health_changed.emit(health, max_health)


func _land_on_enemy() -> void:
	for i in get_slide_collision_count():
		var contact := get_slide_collision(i)
		var body := contact.get_collider()
		if contact.get_normal().dot(up_direction) < cos(floor_max_angle) - 0.001:
			continue
		if body is CharacterBody2D and body.is_in_group(&"enemies"):
			if body.take_damage(STOMP_DAMAGE, "stomp"):
				Flash.burst(self, Vector2.ZERO, Color("ff9e59"), true)
			return


func vault() -> bool:
	# A moving vampire can step off a guard’s shoulder and choose a second leap.
	# Without this, the same knockback crosses both a short ledge and its far rim.
	var axis := _move_axis()
	if axis == 0 or health <= 0 or _feed_time >= 0 or _dash_time >= 0:
		return false
	velocity = Vector2(axis * SPEED, -VAULT_LIFT)
	_vault_time = VAULT_GRACE
	Flash.burst(self, Vector2.ZERO, Color("f6d590"), true)
	_audio.play_at(position, Sound.LANDING, -20.0, 1.24)
	return true


func throw_off(direction: float) -> void:
	if _fall_invulnerability > 0.0:
		return
	_end_feed()
	_end_dash()
	velocity = Vector2(direction * THROW_OFF_SPEED, -THROW_OFF_LIFT)
	_jump_buffer = 0.0
	_coyote_time = 0.0


func nearby_blood() -> Node2D:
	if not is_on_floor() or crouching or _feed_time >= 0 or _dash_time >= 0 or feed_cooldown_remaining > 0:
		return null
	var best_distance := INF
	var nearest: Node2D
	for enemy: Node2D in get_tree().get_nodes_in_group(&"enemies"):
		if not enemy.is_visible_in_tree() or not enemy.is_drainable() or (not enemy.is_on_floor() and not enemy.boss_target) or enemy.is_being_drained():
			continue
		var distance := global_position.distance_squared_to(enemy.global_position)
		if distance < best_distance and _feed_reachable(enemy):
			nearest = enemy
			best_distance = distance
	return nearest


func _try_start_feed() -> bool:
	if _attack_time >= 0:
		return false
	var nearest := nearby_blood()
	if nearest == null or not nearest.begin_drain():
		return false
	_feed_target = nearest
	_animation = ""
	_feed_time = 0.0
	velocity = Vector2.ZERO
	_attack_buffer = 0.0
	_jump_buffer = 0.0
	_run_linger = 0.0
	_facing = 1 if nearest.global_position.x >= global_position.x else -1
	if _audio.effects and DisplayServer.get_name() != "headless":
		_feed_sound.play()
	return true


func _feed_reachable(enemy: Node2D) -> bool:
	if global_position.distance_squared_to(enemy.global_position) > FEED_RANGE * FEED_RANGE:
		return false
	var chest := Vector2(0, -24)
	var ray := PhysicsRayQueryParameters2D.create(global_position + chest, enemy.global_position + chest, 1)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func collect_blood(amount: int) -> void:
	if amount <= 0:
		return
	var before := skills.points(blood_drinks)
	blood_drinks += amount
	var earned := skills.points(blood_drinks) > before
	blood_gained.emit(amount, earned)
	if earned:
		_audio.play_at(global_position, Sound.SKILL, -17.0)


func _update_feed(delta: float) -> void:
	if not is_instance_valid(_feed_target) or not _feed_target.is_being_drained() or not _feed_reachable(_feed_target):
		_end_feed()
		return
	velocity.x = 0.0
	velocity.y += GRAVITY * delta
	move_and_slide()
	_feed_time += delta
	if _feed_time >= FEED_DURATION:
		Flash.burst(self, Vector2(0, -33), Color("fa4163"))
		var boss: bool = _feed_target.boss_target
		var reward: int = _feed_target.blood_value() if not boss else 0
		_feed_target.finish_drain()
		_end_feed()
		collect_blood(reward)
		feed_cooldown_remaining = bite_interval()
		_restore_health(15 if boss else bite_healing(_daylight, rank(Blood.BITE), rank(Blood.ARMOR)))
	else:
		var index := mini(7, floori(8.0 * _feed_time / FEED_DURATION))
		_show_frame(FRAMES.feed[index], delta)
		queue_redraw()


func _end_feed() -> void:
	if _feed_time < 0.0:
		return
	if is_instance_valid(_feed_target):
		_feed_target.cancel_drain()
	_feed_target = null
	_feed_time = -1.0
	_feed_sound.stop()
	queue_redraw()


func _proc(branch: int, chance: float, delay: float) -> bool:
	if rank(branch) < 3 or talent_cooldowns[branch] > 0 or _talent_rng.randf() >= chance:
		return false
	talent_cooldowns[branch] = delay
	return true


func _special(branch: int) -> void:
	_special_kind = branch
	_special_time = SPECIAL_DURATION
	_special_facing = _facing
	if branch == Blood.ARMOR:
		_audio.play_at(position, Sound.EVADE, -17)
	elif branch == Blood.WEAPON:
		_audio.play_at(position, Sound.CRITICAL, -18)
	else:
		_audio.play_at(position, Sound.PARRY, -19, 0.85)
	queue_redraw()


func _draw_special() -> void:
	var t := 1.0 - _special_time / SPECIAL_DURATION
	var origin := Vector2(0, -31)
	var dodge := _special_kind == Blood.ARMOR
	var ink := Color("bd96ff") if dodge else Color("8afaff") if _special_kind == Blood.PARRY else Color("ff424f")
	var alpha := 1.0 - smoothstep(0.33, 1, t)
	if not _motion:
		draw_arc(origin, 31, 0, TAU, 16, Color(ink, alpha), 2)
		return
	if dodge:
		# Two echoes of the current animation part around the incoming blow
		# and merge again before the grace period ends. The body stays put.
		var cel := sprite.texture.get_size() / Vector2(sprite.hframes, sprite.vframes)
		var src := Rect2(Vector2(sprite.frame_coords) * cel, cel)
		var split := sin(PI * pow(t, 0.68))
		var extent := Vector2(-cel.x if sprite.flip_h else cel.x, cel.y)
		draw_texture_rect(ReturnFlight.HALO, Rect2(origin - Vector2(47, 47), Vector2(94, 94)),
				false, Color("8d63ff", split * 0.76))
		for side in [-1, 1]:
			var shift := Vector2(19 * side, -6) * split
			var at := (sprite.position - cel * 0.5 + shift).round()
			draw_texture_rect_region(sprite.texture, Rect2(at, extent), src, Color(1.05, 0.96, 2.6, alpha * 0.70))
		for i in 12:
			var a := TAU * i / 12.0 + t * 1.54
			var pos := origin + Vector2(cos(a) * 1.35, sin(a)) * (22 + 15 * t)
			var tail := pos + Vector2(sin(a), -cos(a)) * (6 + t * 9)
			draw_line(pos.round(), tail.round(), Color(ink, alpha), 3)
			draw_rect(Rect2(pos.round() - Vector2.ONE, Vector2(3, 3)), Color(Color.WHITE, alpha))
	else:
		for i in 17:
			var a := -1.35 + t * 1.32 + i * 0.116
			var dir := Vector2(_special_facing * cos(a), sin(a))
			var end := (origin + dir * (44 + 19 * t)).round()
			draw_line(end, end - dir * (2 + 11 * sin(i * PI / 17)), Color(ink, alpha), 6)
			draw_line(end, end - dir * 3, Color(Color.WHITE, alpha), 6)
		for side in [-1, 1]:
			var v := Vector2(1, side) * (7 + 19 * t)
			var at := origin + Vector2(38 * _special_facing, 0)
			draw_line(at - v, at + v, Color("fff4b8", alpha), 2)


func _draw() -> void:
	if _special_time > 0 and health > 0 and _fall_reappear <= 0:
		_draw_special()
	if _fall_reappear > 0:
		if _motion:
			ReturnFlight.paint(self, _return_origin, return_progress())
		return
	if _on_ground and health > 0:
		Flash.shadow(self, 15)
	if not _motion:
		return
	if _wing_age >= 0:
		ReturnFlight.wing(self, to_local(_wing_from), _wing_facing, _wing_age, DASH_DURATION)
	elif _dash_time >= 0.0:
		_draw_dash_trail()
	if not is_instance_valid(_feed_target):
		return
	var source := to_local(_feed_target.global_position) + Vector2(0, -30)
	var mouth := Vector2(_facing * 8, -40)
	for index in 12:
		var travel := fposmod(_feed_time * 3.2 + index / 12.0, 1.0)
		var dy := sin(travel * PI) * (-14 if index % 2 == 0 else 8)
		var point := (source.lerp(mouth, travel) + Vector2(0, dy)).round()
		draw_texture_rect(preload("res://assets/game/dusk/halo.png"),
			Rect2(point - Vector2(12, 12), Vector2(24, 24)), false, Color("ef134582"))
		draw_rect(Rect2(point, Vector2(3, 3)), Color("ff2b57"))
		draw_rect(Rect2(point, Vector2(2, 1)), Color("ffe0b9"))


func _draw_dash_trail() -> void:
	# Bats spread behind the leading edge, keeping the hit point in view.
	var phase := clampf(_dash_time / DASH_DURATION, 0, 1)
	var interval := sin(phase * PI)
	var tint := Color("e32347")
	if _dash_form == Blood.FANG:
		for j in 2:
			var a := Vector2(_facing * (19 + j * 6), -36 + j * 12)
			var b := a + Vector2(-_facing * 17, -8)
			var c := a + Vector2(-_facing * 27, 21)
			draw_line(b, a, Color("ff3157", interval), 4)
			draw_line(a, c, Color("ff3157", interval), 4)
			draw_line(a, c, Color("ffe6ad", interval), 2)
	for i in 4:
		var frame := posmod(floori(phase * 8) + 2 * i, 8)
		var dx := 15 + phase * (33 + 12 * i)
		var dy := -27 + (i * 13 - 21) * interval - 9 * phase
		var point := Vector2(-_facing * dx, dy).round()
		draw_line(point, point - Vector2(_facing * (9 + i * 4), 0), Color(tint, interval * 0.65), 2)
		draw_texture_rect_region(BATS, Rect2(point - Vector2(13, 10), Vector2(26, 20)),
			Rect2(frame * 26, 0, 26, 20), Color(1.3, 1, 1, interval))


func _animate_defeat(delta: float) -> void:
	velocity.x = 0.0
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, 900.0)
	move_and_slide()
	var frames: Array = FRAMES["defeat"]
	var frame_index := mini(floori(_defeat_time * DEFEAT_FPS), frames.size() - 1)
	_show_frame(frames[frame_index], delta)
	_defeat_time += delta
	if _defeat_time >= frames.size() / DEFEAT_FPS:
		set_physics_process(false)
		defeated.emit()


func _hit_targets(hitbox: ShapeCast2D, damage: int, method: String) -> int:
	var hit_count := 0
	hitbox.force_shapecast_update()
	for index in range(hitbox.get_collision_count()):
		var target := hitbox.get_collider(index)
		if not is_instance_valid(target) or not target.has_method("take_damage"):
			continue
		var id := target.get_instance_id()
		if _move_hits.has(id):
			continue
		var sword: bool = method == "sword" and target.is_in_group(&"enemies")
		var reply: bool = sword and _empowered_swing
		var critical: bool = (sword and not reply and not _critical_checked and rank(Blood.WEAPON) == 3
				and talent_cooldowns[Blood.WEAPON] <= 0 and _talent_rng.randf() < Blood.CRITICAL_CHANCE)
		var hp: int = target.health if sword else 0
		if target.take_damage(damage * (2 if critical or reply else 1), method):
			_move_hits[id] = true
			if sword and target.health < hp:
				_critical_checked = true
				if critical:
					talent_cooldowns[Blood.WEAPON] = Blood.CRITICAL_DELAY
					_special(Blood.WEAPON)
			elif sword:
				continue
			hit_count += 1
			Flash.burst(self, target.global_position - global_position + Vector2(0, -30), Color("ffba63") if method == "sword" else Color("ee3d6c"))
	return hit_count


func _animate(delta: float) -> void:
	var state := "idle"
	if crouching:
		state = "crouch"
	elif not is_on_floor():
		state = "jump" if velocity.y < 0.0 else "fall"
	elif _run_linger > 0.0 or absf(velocity.x) > maxf(10.0, absf(wind) * GROUND_WIND + 0.5):
		state = "run"
	if state != _animation:
		_animation = state
		_animation_time = 0.0
	_animation_time += delta
	var frames: Array = FRAMES[state]
	var index := floori(_animation_time * 7) % frames.size()
	if crouching:
		index = floori(_step_distance * frames.size() / CROUCH_STRIDE) % frames.size()
	elif state == "run":
		index = _leading_foot * 4 + mini(3, floori(_step_distance * 4 / STEP_STRIDE))
	elif state == "jump":
		index = clampi(4 + floori(velocity.y / 115.0), 0, 3)
	elif state == "fall":
		index = mini(3, floori(velocity.y / 115.0))
	var frame: int = frames[index]
	if state == "idle" and _motion:
		var wait := fposmod(_animation_time, 8.0)
		if wait >= 5 and wait < 7:
			frame = SALUTE_FRAME + floori((wait - 5) * 8)
	# Landing is a visual beat only. Input, jumps and new hits win immediately.
	if not crouching and is_on_floor() and _landing > 0:
		var step := mini(3, floori(4 * (1.0 - _landing / LAND_TIME)))
		frame = LAND_FRAME + step + (4 if state == "run" else 0)
	if _hit_reaction.is_bracing() and not crouching:
		frame = HURT_FRAME + _hit_reaction.recoil_frame()
	_show_frame(frame, delta)


func _show_frame(frame: int, delta: float) -> void:
	sprite.flip_h = _facing < 0
	sprite.frame = frame
	_hit_reaction.draw_pose(sprite, Vector2(_facing * _sprite_anchor.x, _sprite_anchor.y), delta)
	if _fall_reappear > 0.0:
		var t := return_progress()
		sprite.self_modulate = Color("ef355f").lerp(Color.WHITE, smoothstep(0.68, 0.99, t))
		sprite.self_modulate.a = smoothstep(0.59 if _motion else 0.0, 0.9, t)
		return
	sprite.self_modulate = Color.WHITE if _fall_invulnerability > 0 else sprite.self_modulate
	var grace := maxf(_fall_invulnerability, _hit_grace)
	var fade := 0.65 + 0.35 * absf(cos(grace * TAU * 4.0)) if _motion else 0.84
	sprite.self_modulate.a = fade if grace > 0 else 1.0
	if _special_time > 0 and _special_kind == Blood.ARMOR and _motion:
		sprite.self_modulate.a *= 1.0 - 0.66 * sin(PI * _special_time / SPECIAL_DURATION)


func is_striking() -> bool:
	return _attack_time >= 0.0 and sprite.frame_coords.x >= FIRST_STRIKE_FRAME and sprite.frame_coords.x <= LAST_STRIKE_FRAME
