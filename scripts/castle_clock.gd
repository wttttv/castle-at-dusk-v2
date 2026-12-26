extends Node

signal light_changed(night: float)

const HOLD_SECONDS := 42.0
const TRANSITION_SECONDS := 2.0
const PERIOD := HOLD_SECONDS + TRANSITION_SECONDS
const DAY_THRESHOLD := 0.12

var night := 0.0
var target_night := 0.0
var _remaining := HOLD_SECONDS


## One time source for the sun, combat, the run timer and a restored checkpoint.
## Using the absolute time also preserves fractional ticks across dawn and dusk.
func sync(seconds: float) -> void:
	if not can_process():
		return
	var instant := snappedf(seconds, 0.000001)
	var part := fposmod(instant, PERIOD)
	var start := float(floori(instant / PERIOD) % 2)
	_remaining = maxf(0, HOLD_SECONDS - part)
	target_night = start if _remaining > 0 else 1.0 - start
	var shade := lerpf(start, target_night, smoothstep(HOLD_SECONDS, PERIOD, part))
	if shade != night:
		night = shade
		light_changed.emit(night)


func seconds_left() -> int:
	return ceili(_remaining)
