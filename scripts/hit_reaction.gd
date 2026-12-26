extends RefCounted

const DURATION := 0.25
const BRACE_TIME := 0.095

var _elapsed := DURATION
var _direction := 1.0


func begin(direction: float) -> void:
	_direction = -1.0 if direction < 0.0 else 1.0
	_elapsed = 0.0


func is_bracing() -> bool:
	return _elapsed < BRACE_TIME


func recoil_frame() -> int:
	return clampi(roundi(_elapsed * 7.0 / BRACE_TIME), 0, 7)


func draw_pose(sprite: Sprite2D, anchor: Vector2, delta: float) -> void:
	if _elapsed >= DURATION and sprite.rotation == 0.0:
		sprite.position = anchor
		return
	var phase := _elapsed / DURATION
	var recoil := 1.0 - smoothstep(0.0, 1.0, phase)
	var lean := deg_to_rad(10.0 * _direction * recoil)
	var lift := -1.5 * sin(phase * PI) if phase < 1.0 else 0.0
	sprite.rotation = lean
	sprite.position = anchor.rotated(lean) + Vector2(_direction * 3.5 * recoil, lift)
	var flash := 1.0 - smoothstep(0.0, 0.38, phase)
	var color := Color.WHITE.lerp(Color(1.3, 0.58, 0.56), flash)
	color.a = sprite.self_modulate.a
	sprite.self_modulate = color
	_elapsed = minf(DURATION, _elapsed + delta)
