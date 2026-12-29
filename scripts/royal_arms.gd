extends RefCounted

## Hand-drawn weapons share an eight-pixel grip, so their tips line up
## with the reach of a stationary blow. Angles are mirrored at the wrist.
const ATLAS := preload("res://assets/game/dusk/court_arms.png")
const INK := Color("180f27")
const GOLD := Color("ffcd73")
const CYAN := Color("81fcff")
enum Row { VINE, HOUR, MINUTE, CLAW, TALONS, SCEPTRE, PLUME, SHOOT }


static func stamp(layer: Node2D, row: Row, frame: int, pos: Vector2, side: int,
		angle: float, opacity := 1.0, scale := 1.0) -> void:
	var pivot := Vector2(8, 32)
	if row == Row.PLUME:
		pivot = Vector2(72, 32)
	elif row == Row.SHOOT:
		pivot = Vector2(72, 52)
	var source := Rect2(posmod(frame, 8) * 144, int(row) * 64, 144, 64)
	layer.draw_set_transform(pos.round(), side * angle, Vector2(side, 1) * scale)
	layer.draw_texture_rect_region(ATLAS, Rect2(-pivot, source.size), source, Color(Color.WHITE, opacity))
	layer.draw_set_transform(Vector2.ZERO)


static func parry_mark(layer: Node2D, point: Vector2, until: float, window: float) -> void:
	if until >= 0.32 or until < -0.015:
		return
	var ready := until <= window
	var line := CYAN if ready else GOLD
	var size := maxf(6, until * 61)
	layer.draw_arc(point, size + 1, 0, TAU, 4, INK, 5)
	layer.draw_arc(point, size, 0, TAU, 4, line, 2)
	if ready:
		layer.draw_line(point + Vector2.LEFT * 9, point + Vector2.RIGHT * 9, line, 2)
		layer.draw_line(point + Vector2.UP * 9, point + Vector2.DOWN * 9, line, 2)


static func swing(layer: Node2D, row: Row, side: int, warm: bool, t: float) -> void:
	var f := floori(t * 15)
	var retreat := 0.0 if warm else smoothstep(0.31, 0.93, t)
	var alpha := 1.0 - retreat
	var draw_in := smoothstep(0.76, 1, t) if warm else 1.0
	match row:
		Row.VINE:
			var growth := (0.25 + 0.75 * draw_in) * alpha
			stamp(layer, row, roundi(growth * 7), Vector2(0, -21), side, 0, alpha)
		Row.HOUR, Row.MINUTE:
			var high := row == Row.MINUTE
			var y := -53 if high else -40
			var target := 0.025 if high else 0.20
			# The hand ticks through three detents, then sweeps the last
			# quarter-circle. The blue hand returns from below.
			var arc := 0.38 if high else -1.72
			var tick := minf(3, floorf(t * 4)) / 3.0
			var angle := target
			if warm:
				angle += arc * (1.0 - 0.39 * tick) * (1 - smoothstep(0.84, 1, t))
			else:
				angle -= (0.30 if high else 0.11) * retreat
			var center := Vector2(0, y)
			if (warm and t > 0.85) or (not warm and t < 0.18):
				for i in [3,2,1]:
					stamp(layer, row, f - i, center, side, angle + i * arc * 0.07, 0.11)
			stamp(layer, row, f, center, side, angle, alpha, (0.71 + draw_in * 0.29) * (1 - 0.56 * retreat))
		Row.CLAW:
			var angle := -0.80 * (1 - draw_in) + retreat * 0.48
			stamp(layer, row, f, Vector2(0,-45), side, angle, alpha, 0.47 + 0.53 * draw_in)
		Row.SCEPTRE:
			var strength := draw_in * alpha
			var angle := -1.49 * (1.0 - strength) + 0.18
			var grip := Vector2(side * 26, -40)
			stamp(layer, row, f, grip, side, angle, alpha, 0.49 + 0.32 * strength)


static func glide(layer: Node2D, side: int, seconds: float, motion: bool) -> void:
	if motion:
		for i in 12:
			var age := fposmod(seconds * 3.1 + i * 0.386, 1)
			var pos := Vector2(-side * (27 + 155 * age), -38 - 9 * (i % 7) + age * age * 40)
			if i % 3 == 0:
				stamp(layer, Row.PLUME, i, pos, side, age * 2.6, 1 - age)
			else:
				layer.draw_line(pos, pos - Vector2(side * (9 + i * 2), 0), Color("a9c7ff", 1 - age), 2)
	stamp(layer, Row.TALONS, floori(seconds * 18), Vector2(0, -46), side, 0.1)


## The first undisturbed patch of ground, a ticking dial, a feather
## fan, sound rings, paper or splinters identify where a guard will land.
static func arrival(layer: Node2D, realm: int, from: Vector2, to: Vector2, phase: float,
		tint: Color, motion: bool) -> void:
	var arc := TAU * phase if motion else 0.0
	match realm:
		12:
			for i in 7:
				var age := phase * 7 - i
				if age > 0 and age < 3 and motion:
					var v := from.lerp(to, i / 7.0)
					stamp(layer, Row.SHOOT, i, v, -1 if i % 2 else 1, 0, sin(age*PI/3), 0.5)
			stamp(layer, Row.SHOOT, roundi(7 * phase), to, 1, 0)
		13:
			var center := to + Vector2.UP * 43
			for i in 12:
				var unit := Vector2.from_angle(PI*i/6.0)
				var point := center + unit * 34
				layer.draw_line(point, point + unit * 6, GOLD if i <= phase * 12 else tint.darkened(0.52), 3)
			layer.draw_line(center, center + Vector2.UP.rotated(arc) * 29, GOLD, 2)
			layer.draw_circle(center, 4, tint)
		14:
			for i in 9:
				var v := to + Vector2((i - 4) * 12, -9 - absf(i - 4) * 5 - 9 * sin(arc + i))
				stamp(layer, Row.PLUME, i, v, 1 if i < 4 else -1, -0.5 + 0.24 * sin(arc), 0.85)
		15:
			for ring in 3:
				var k := fposmod(arc / TAU + ring / 3.0, 1.0)
				layer.draw_arc(to, 8 + k * 53, PI, TAU, 22, Color(tint, 1 - k), 3)
		16:
			for i in 9:
				var a := i * TAU / 9.0 + arc
				var at := to + Vector2(38 * cos(a), -26 - i * 7 + 12 * sin(a))
				layer.draw_set_transform(at, a * 2)
				layer.draw_rect(Rect2(-5,-7,11,15), INK)
				layer.draw_rect(Rect2(-4,-6,9,13), Color("ffddae"))
				for y in [-3,0,3]:
					layer.draw_rect(Rect2(-3,y,6,1), tint.darkened(0.61))
				layer.draw_set_transform(Vector2.ZERO)
		17:
			for i in 7:
				var tip := to + Vector2((i - 3) * 16, -25 - 13 * cos(arc + i * 2) - 6 * (i % 3))
				layer.draw_arc(tip, 6, 0, TAU, 4, Color("c9fcff"), 2)
				layer.draw_line(tip - Vector2.UP * 9, tip + Vector2.UP * 9, tint, 2)
