extends RefCounted

## Coordinates are relative to the safe foothold. Individual beats converge
## on the heart, with the last bats folding into the cloak as the hero kneels.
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
