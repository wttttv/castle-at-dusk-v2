extends Camera2D

## Lead the direction of travel. On short jumps keep the landing visible.
## The altar rooms fit in one shot, so direction changes there never whip the view.
const LEAD := 76.0
const REST := 56.0
const FOLLOW := 0.27
var _level: Node2D
var _floor_y := 0.0
var _lead := 0.0
var _last := Vector2.ZERO
var _return_from := Vector2.ZERO
@onready var _hero := get_parent() as CharacterBody2D


func configure(level: Node2D) -> void:
	_level = level
	limit_left = 0
	limit_top = 0
	limit_right = level.world_size.x
	limit_bottom = level.world_size.y
	snap_to_hero()


func snap_to_hero() -> void:
	_floor_y = _hero.position.y
	_lead = 0
	_last = _hero.position
	position = Vector2(0, -REST)
	reset_smoothing()
	force_update_scroll()


func begin_return(screen: Vector2) -> void:
	_return_from = screen
	_last = _hero.position
	_floor_y = _hero.position.y
	_lead = 0.0
	_follow_return()


func _follow_return() -> void:
	var t: float = _hero.return_progress()
	var progress := smoothstep(0, 0.78, t) if _hero._motion else 1.0
	var target := _hero.position + Vector2.UP * REST
	position = _return_from.lerp(target, progress) - _hero.position
	reset_smoothing()
	force_update_scroll()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_level) or _level.finished:
		return
	if _hero._fall_reappear > 0:
		_follow_return()
		return
	var here := _hero.position
	if here.distance_squared_to(_last) > 160 * 160:
		snap_to_hero()
	_last = here
	var trial = _level.trial
	if is_instance_valid(trial):
		position = trial.global_position - here + Vector2.UP * 83
		_lead = 0
		_floor_y = trial.global_position.y
		return

	if _hero.is_on_floor():
		_floor_y = here.y
	var rise := clampf(_floor_y - here.y, -40, 100)
	var target_y := here.y - REST + rise * (1.0 - FOLLOW)
	var target := clampf(_hero.velocity.x * 0.36, -LEAD, LEAD)
	var boss = _level.boss
	if is_instance_valid(boss) and boss.active:
		# Keep both actors on screen at either end of the shorter attacks.
		var focus: Vector2 = boss.position
		var distance := focus.x - here.x
		target = clampf(distance * 0.41, -164.0, 164.0)
		if _level.chapter == 5:
			if not boss.locks.is_empty() and boss.locks.count(0) < 3:
				target = clampf((boss.nearest_lock().x - here.x) * 0.37, -130, 130)
			target_y = minf(_floor_y, here.y + 44) - 78
		else:
			target_y = boss.floor_y - (109 if _level.chapter == 14 else 78)
	_lead = lerpf(_lead, target, 1.0 - exp(-delta * 6.2))
	position = Vector2(_lead, target_y - here.y)
