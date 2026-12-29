extends RefCounted

## A strike gives the suspended body angular velocity. Repeated contacts in
## the same sword animation are ignored, and momentum survives the next hit.
var angle := 0.0
var speed := 0.0
var last_swing := -1


func touch(hit: Vector2, center: Vector2, radius: Vector2, facing: int, swing: int, length: float) -> bool:
	var gap := (center - hit).abs()
	if swing == last_swing or gap.x > 21 + radius.x or gap.y > 15 + radius.y:
		return false
	last_swing = swing
	var impulse := minf(0.69, 46.0 / length) * _frequency(length)
	speed = clampf(speed * 0.48 - facing * impulse, -impulse * 1.25, impulse * 1.25)
	return true


func advance(delta: float, length: float) -> float:
	var omega := _frequency(length)
	var drag := 1.45 if length < 80 else 1.15
	var next := (speed + drag * angle) / omega
	var phase := omega * delta
	var fade := exp(-drag * delta)
	var start := angle
	angle = fade * (start * cos(phase) + next * sin(phase))
	speed = fade * omega * (next * cos(phase) - start * sin(phase)) - drag * angle
	if absf(angle) * length < 0.2 and absf(speed) * length < 0.6:
		reset()
	return angle


func reset() -> void:
	angle = 0.0
	speed = 0.0


func _frequency(length: float) -> float:
	return clampf(sqrt(5300.0 / length), 3.8, 11.5)
