@tool
extends Node2D

# Hand-pixelled scenery, anchored at the floor, bell yoke or spillway.
enum Kind { KILN, BELL, SLUICE, RAIN, POST }

@export var kind: Kind:
	set(value):
		kind = value
		queue_redraw()

const IRON := Color("#171923")
const EDGE := Color("#635047")
const BRASS := Color("#bc9252")

var _ticks := 0.0
var _frame := 0


func _ready() -> void:
	set_process(false)
	if not Engine.is_editor_hint() and kind != Kind.POST:
		get_node("/root/CastleSave").settings_changed.connect(_motion)
		_motion()
	if kind == Kind.KILN:
		var glow := PointLight2D.new()
		glow.texture = preload("res://assets/game/castle/lantern_glow.tres")
		glow.position = Vector2(0, -31)
		glow.color = Color("#ff7832")
		glow.energy = 0.9
		glow.texture_scale = 0.85
		glow.range_z_min = -3
		glow.range_z_max = 5
		add_child(glow)
	_ticks = fposmod(position.x, 79.0)


func _motion() -> void:
	set_process(get_node("/root/CastleSave").settings.motion)
	if kind == Kind.RAIN:
		visible = is_processing()


func _process(delta: float) -> void:
	_ticks += delta * (24.0 if kind == Kind.RAIN else 12.0)
	var tick := floori(_ticks)
	if tick == _frame:
		return
	_frame = tick
	if kind == Kind.RAIN or get_viewport_rect().grow(128).has_point(get_global_transform_with_canvas().origin):
		queue_redraw()


func _draw() -> void:
	match kind:
		Kind.KILN:
			_kiln()
		Kind.BELL:
			_bell()
		Kind.SLUICE:
			_sluice()
		Kind.RAIN:
			_rain()
		Kind.POST:
			draw_rect(Rect2(-4, -72, 8, 72), IRON)
			draw_rect(Rect2(-3, -64, 2, 64), EDGE)
			for y in [-54, -44, -15]:
				draw_rect(Rect2(-6, y, 12, 4), EDGE)
				draw_rect(Rect2(-5, y, 6, 1), BRASS)
			draw_rect(Rect2(-10, -8, 20, 8), IRON)


func _kiln() -> void:
	# Soot-dark chimney, staggered keystones, then three layers of rising coals.
	draw_rect(Rect2(-33, -420, 66, 420), Color("#241922"))
	for y in range(-400, -85, 16):
		draw_rect(Rect2(-28, y, 56, 14), Color("#3d2c30"))
		draw_rect(Rect2(-22 + posmod(y, 42), y, 2, 14), Color("#291e25"))
	for y in [-214, -158, -116]:
		draw_rect(Rect2(-36, y, 72, 10), IRON)
		draw_rect(Rect2(-34, y, 68, 3), EDGE)
	draw_rect(Rect2(-58, -84, 116, 84), IRON)
	draw_rect(Rect2(-42, -100, 84, 30), IRON)
	for side in [-1, 1]:
		for i in 6:
			var x: int = side * (48 - maxi(0, i - 3) * 7) - 9
			draw_rect(Rect2(x, -16 * (i + 1), 18, 14), Color("#594043"))
			draw_rect(Rect2(x + 2, -16 * (i + 1), 14, 2), EDGE)
			draw_rect(Rect2(x + 7 - side * 6, -16 * (i + 1) + 2, 4, 12), Color("#86433a"))
	for y in range(-76, 0, 4):
		var span := mini(36, 16 + y + 76)
		draw_rect(Rect2(-span, y, span * 2, 4), Color("#722534"))
	for i in 16:
		var height := 18 + posmod(i * 19 + _frame * 4, 34)
		var x := i * 4 - 32
		draw_rect(Rect2(x, -height, 4, height), Color("#df4323"))
		draw_rect(Rect2(x, -height + 14, 4, height - 14), Color("#ff9433"))
		draw_rect(Rect2(x, -height - 8, 2, 4), Color("#ffaf54"))
	for x in range(-30, 32, 12):
		draw_rect(Rect2(x, -60, 4, 60), IRON)
		draw_rect(Rect2(x, -54, 1, 46), Color("#ba5334"))
	for y in [-54, -19, -6]:
		draw_rect(Rect2(-38, y, 76, 6), IRON)
		draw_rect(Rect2(-38, y, 76, 2), EDGE)
	draw_rect(Rect2(-18, -103, 36, 22), EDGE)
	draw_rect(Rect2(-14, -100, 28, 16), IRON)
	for x in [-9, 0, 9]:
		draw_rect(Rect2(x - 1, -96, 3, 8), BRASS)


func _bell() -> void:
	var swing := sin(_frame * 0.17)
	draw_rect(Rect2(-5, -290, 10, 292), IRON)
	for y in range(-290, 0, 14):
		draw_rect(Rect2(-3, y, 6, 8), EDGE, false, 2)
	draw_rect(Rect2(-36, -4, 72, 12), IRON)
	draw_rect(Rect2(-32, -2, 64, 3), EDGE)
	var clapper := roundi(swing * 13.0) * 2
	draw_rect(Rect2(clapper - 6, 68, 12, 16), Color("#775441"))
	draw_rect(Rect2(clapper - 4, 74, 3, 6), BRASS)
	for row in 34:
		var y := 6 + row * 2
		var x := roundi(swing * row * 0.22) * 2
		var span := mini(18, 8 + row * 2) + maxi(0, row - 12) / 3 * 2 + maxi(0, row - 29) * 2
		draw_rect(Rect2(x - span, y, span * 2, 2), IRON)
		if row == 33:
			continue
		var trim := row in [5, 6, 24, 27, 31]
		draw_rect(Rect2(x - span + 2, y, span * 2 - 4, 2), Color("#9a734a") if trim else Color("#59412e"))
		draw_rect(Rect2(x - span + 4, y, span + 2, 2), BRASS if trim else Color("#906440"))
		draw_rect(Rect2(x - span + 6, y, 4, 2), Color("#e8bf77") if trim else BRASS)
		if row >= 10 and row <= 20:
			var width := 1 + 5 - absi(row - 15)
			draw_rect(Rect2(x - width, y, width * 2, 2), BRASS)


func _sluice() -> void:
	# A broken drain sits below the traversable edge. Water never hides a landing.
	draw_rect(Rect2(-32, -10, 64, 40), IRON)
	draw_rect(Rect2(-36, -10, 72, 6), Color("#55575b"))
	draw_rect(Rect2(-28, -2, 56, 22), Color("#313445"))
	for x in range(-24, 24, 8):
		draw_rect(Rect2(x, 0, 6, 20), Color("#132539"))
		draw_rect(Rect2(x, 14, 8, 250), Color("#355875"))
		for i in 5:
			var y := 16 + posmod(x * 13 + _frame * 8 + i * 46, 230)
			draw_rect(Rect2(x, y, 6, 18), Color("#588bad"))
			draw_rect(Rect2(x + 2, y + 4, 2, 6), Color("#9fc6d7"))
	draw_rect(Rect2(-25, 16, 50, 3), Color("#9bc4db"))


func _rain() -> void:
	var bounds: Rect2 = get_viewport_rect() if Engine.is_editor_hint() else get_node("/root/CastleScreen").field
	var corner := get_canvas_transform().affine_inverse() * bounds.position
	for i in 108:
		var x := fposmod(i * 137 + _frame * -7, bounds.size.x)
		var y := fposmod(i * i * 71 + _frame * 16, bounds.size.y)
		var start := (corner + Vector2(x, y)).round()
		draw_line(start, start + Vector2(-4, 9), Color(0.73, 0.82, 0.97, 0.39), 1.0)
