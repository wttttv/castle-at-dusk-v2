extends Node2D

## Lives beside the disabled guard. The sigil appears first, then a silhouette
## resolves into the actor. Pausing freezes both the effect and the safe interval.
const HALO := preload("res://assets/game/dusk/halo.png")
const GOLD := Color("ffcd73")
const MIST := Color("b18aff")
const DURATION := 0.62

var _guard: CharacterBody2D
var _tint := Color.WHITE
var _age := 0.0
var _motion := true


static func appear(guard: CharacterBody2D, stage: Node2D) -> void:
	if not guard.is_visible_in_tree() or guard.health <= 0 or guard.emerging:
		return
	var veil := new()
	veil._guard = guard
	veil._tint = guard.modulate
	veil._motion = stage.get_node("/root/CastleSave").settings.motion
	veil.position = stage.to_local(guard.global_position)
	veil.z_index = 4
	stage.add_child(veil)
	guard.begin_summon()
	guard.modulate = Color(veil._tint, 0.0)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_guard):
		queue_free()
		return
	_age += delta
	var t := minf(1, _age / DURATION)
	var color := MIST.lightened(0.35).lerp(Color.WHITE, smoothstep(0.42, 0.86, t))
	_guard.modulate = _tint * Color(color, smoothstep(0.14, 0.88, t))
	if t == 1:
		_guard.modulate = _tint
		_guard.emerging = false
		_guard.process_mode = PROCESS_MODE_INHERIT
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var t := minf(1, _age / DURATION)
	var opacity := smoothstep(0, 0.21, t) * (1.0 - smoothstep(0.52, 1, t))
	var size := 27.0 if not _motion else lerpf(9, 30, smoothstep(0, 0.48, t))
	draw_texture_rect(HALO, Rect2(-54, -91, 108, 112), false, Color(MIST, opacity * 0.76))
	draw_set_transform(Vector2(0, -3), 0, Vector2(1, 0.25))
	draw_arc(Vector2.ZERO, size, 0, TAU, 30, Color(GOLD, opacity), 3)
	draw_arc(Vector2.ZERO, size - 5, 0, TAU, 24, Color(MIST, opacity), 2)
	draw_set_transform(Vector2.ZERO, 0)
	if not _motion:
		return
	for i in 16:
		var age := clampf((t - (i % 5) * 0.042) * 1.24, 0, 1)
		var angle := TAU * i / 16 + age * 2.2
		var at := Vector2(cos(angle) * size * (1 - 0.65 * age), -5 + sin(angle) * 5 - age * (49 + i % 4 * 10))
		draw_rect(Rect2(at.round(), Vector2(2, 3 + i % 4)), Color(GOLD if i % 3 == 0 else MIST, opacity))
