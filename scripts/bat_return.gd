extends RefCounted

## Coordinates are relative to the safe foothold. Individual beats converge
## on the heart, with the last bats folding into the cloak as the hero kneels.
const FEATHERS := preload("res://assets/game/dusk/feathers.png")
const MOON_BATS := preload("res://assets/game/dusk/wingflight.png")
const BATS := preload("res://assets/game/dusk/nightflight.png")
const HALO := preload("res://assets/game/dusk/halo.png")
const HEART := Vector2(0, -30)


static func center(origin: Vector2, t: float) -> Vector2:
	var u := smoothstep(0, 0.83, t)
	var side := 1 if origin.x >= 0 else -1
	return origin.lerp(HEART, u) + Vector2(side * 28, -62) * sin(PI * u)


static func paint(layer: Node2D, origin: Vector2, t: float) -> void:
	var pulse := sin(t * PI)
	var eye := center(origin, t).round()
	var halo := Rect2(eye - Vector2.ONE * 66, Vector2.ONE * 132)
	layer.draw_texture_rect(HALO, halo, false, Color("ef174b", 0.92 * pulse))
	for i in 12:
		var age := clampf(t - i * 0.012, 0, 1)
		var heading := i * 2.4 + age * (9 + i % 3)
		var radius := sin(age * PI) * (31 + i % 3 * 10) * (1.0 - smoothstep(0.52, 0.81, age))
		var offset := Vector2(cos(heading), sin(heading) * 0.64) * radius
		var point := (center(origin, age) + offset).round()
		var frame := posmod(floori(t * 15) + 3 * i, 8)
		var alpha := smoothstep(0, 0.09, age) * (1 - smoothstep(0.64, 0.84, age))
		var tail := center(origin, maxf(0, age - 0.045)) + offset.rotated(-0.25)
		layer.draw_line(tail.round(), point, Color("ea174c", 0.6 * alpha), 2)
		layer.draw_texture_rect_region(BATS, Rect2(point - Vector2(13, 10), Vector2(26, 20)),
			Rect2(frame * 26, 0, 26, 20), Color(1.45, 1, 1, alpha))
		layer.draw_rect(Rect2(tail.round(), Vector2(2, 2)), Color("ffce76", alpha))
	if t > 0.55:
		var a := smoothstep(0.55, 0.84, t)
		for s in [-1, 1]:
			var x: float = roundf((1 - a) * 36) * s
			layer.draw_line(Vector2(x, -2), Vector2(0, -2), Color("ff9283", pulse), 2)


## The front of the flock tracks the real collision body. The last bats follow
## the ground already crossed by the dash and return to the moving cloak.
static func wing(layer: Node2D, origin: Vector2, facing: int, elapsed: float, dash_length: float) -> void:
	var release := smoothstep(0, 0.057, elapsed)
	var merge := smoothstep(dash_length * 0.70, dash_length + 0.20, elapsed)
	var pulse := release * (1.0 - merge)
	var lead := Vector2(facing * 6, -29)
	var center_glow := Rect2(lead - Vector2.ONE * 62, Vector2.ONE * 124)
	layer.draw_texture_rect(HALO, center_glow, false, Color("49bfe2", 0.64 * pulse))
	for i in range(11, -1, -1):
		var lag := (i * 7 % 12) / 12.0
		var age := maxf(0, elapsed - lag * 0.04)
		var flap := posmod(floori(age * 31) + i * 3, 8)
		var swing := age * (13 + i % 4) + i * 2.4
		var spread := smoothstep(0, 0.052, age) * (1.0 - smoothstep(dash_length * 0.68, dash_length + 0.17, age))
		var tail := minf(110.0, absf(origin.x)) * lag * (1.0 - merge)
		var flight := Vector2(facing * (cos(swing) * (10 + lag * 9) * spread - tail),
			(sin(swing) * (15 + lag * 13) - 6 - lag * 7) * spread)
		var point := (lead + flight).round()
		var tint := Color(1.0, 1.0, 1.0, spread)
		var trail := (point - Vector2(facing * (10 + 16 * lag), 4.0 * cos(swing))).round()
		layer.draw_line(trail, point, Color("73d7ff", pulse * spread * 0.62), 2)
		if i % 3 == 1:
			var feather := (trail + Vector2(-facing * 12 * lag, 85 * age + 3)).round()
			layer.draw_texture_rect_region(FEATHERS, Rect2(feather - Vector2(8, 7), Vector2(16, 14)),
				Rect2((floori(age * 21) + i) % 6 * 32, 0, 32, 28), Color(Color("8beaff"), spread))
		var size := Vector2(38, 28) if i == 0 else Vector2(26, 20)
		layer.draw_texture_rect_region(MOON_BATS, Rect2(point - size * 0.5, size),
			Rect2(flap * 32, 0, 32, 24), tint)
		layer.draw_rect(Rect2(trail, Vector2(2, 2)), Color("ffce93", spread))
