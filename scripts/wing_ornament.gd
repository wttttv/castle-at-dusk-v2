@tool
extends Node2D

# Hand-pixelled scenery, anchored at the floor, bell yoke or spillway.
signal rung

enum Kind { KILN, BELL, SLUICE, RAIN }

@export var kind: Kind:
	set(value):
		kind = value
		queue_redraw()

const Belfry := preload("res://scripts/belfry.gd")
const MASONRY := preload("res://assets/game/dusk/ashlar.png")
const SPILLWAY := preload("res://assets/game/dusk/spillway.png")
const FLUE := preload("res://assets/game/dusk/flue.png")
const HEARTH := preload("res://assets/game/dusk/hearth.png")

@export var opens_walk := false
var ceiling := -40.0
var _ticks := 0.0
var _frame := 0
var _pendulum := preload("res://scripts/swinging_fixture.gd").new()


func _ready() -> void:
	set_process(false)
	if not Engine.is_editor_hint():
		if kind == Kind.BELL:
			add_to_group(&"suspended")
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


func on_sword(at: Vector2, facing: int, swing: int) -> void:
	var center := to_global(Vector2(0, 43).rotated(_pendulum.angle))
	if not _pendulum.touch(at, center, Vector2(31, 33), facing, swing, 55):
		return
	var audio = get_node("/root/CastleAudio")
	audio.play_at(center, audio.BELL, -12, 0.84 + 0.12 * (int(position.x) % 4))
	rung.emit()
	if not is_processing():
		_pendulum.reset()


func _motion() -> void:
	set_process(get_node("/root/CastleSave").settings.motion)
	if not is_processing():
		_pendulum.reset()
		queue_redraw()
	if kind == Kind.RAIN:
		visible = is_processing()


func _process(delta: float) -> void:
	if kind == Kind.BELL and (_pendulum.angle != 0 or _pendulum.speed != 0):
		_pendulum.advance(delta, 55)
		queue_redraw()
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


func _kiln() -> void:
	var chimney := maxf(position.y, 100) - 51.0
	draw_texture_rect(FLUE, Rect2(-36, -chimney - 51, 72, chimney), true, Color("9587a1"))
	draw_texture_rect_region(HEARTH, Rect2(-58, -112, 116, 112), Rect2((_frame % 12) * 116, 0, 116, 112), Color("dfd3de"))


func _bell() -> void:
	Belfry.bell(self, Vector2.ZERO, 1.25, _pendulum.angle, Color("e6d3be"), ceiling)


func _sluice() -> void:
	# Both abutments overlap the masonry behind the gap. No horizontal landing rim.
	const FALL := 230
	draw_texture_rect(MASONRY, Rect2(-56, 32, 112, FALL), true, Color("5b6081"))
	draw_texture_rect(SPILLWAY, Rect2(-56, -18, 112, 80), false, Color("b1b8cf"))
	draw_rect(Rect2(-27, 38, 54, FALL), Color("101e39"))
	for lane in 8:
		var x := lane * 6 - 24
		var lip := 32 + roundi(sin(_frame * 0.53 + lane) * 2)
		var water := Color("255577") if lane % 3 == 0 else Color("285e8b")
		draw_rect(Rect2(x, lip, 6, FALL), water)
		draw_rect(Rect2(x + 1, lip, 2, FALL), Color("366d93"))
		for i in 4:
			var y := 38 + posmod(lane * 173 + _frame * 7 + i * 58 + i * lane, FALL)
			var shine := Color("629cc0") if i % 2 == 0 else Color("4a86ae")
			draw_rect(Rect2(x + 1, y, 2, 14 + i * 3), shine)
			draw_rect(Rect2(x + 4, y - 3, 1, 7), Color("75beda"))
		draw_rect(Rect2(x, lip, 6, 3), Color("6399bc"))
		draw_rect(Rect2(x + 1, lip, 4, 1), Color("b4deef"))
	for i in 9:
		var phase := posmod(i * 11 + _frame, 16)
		var x := (23 + mini(4, phase >> 1)) * (-1 if i % 2 else 1)
		draw_rect(Rect2(x, 35 + phase * phase * 0.42, 2, 3), Color("a3dcf9", 1.0 - phase / 16.0))


func _rain() -> void:
	var bounds: Rect2 = get_viewport_rect() if Engine.is_editor_hint() else get_node("/root/CastleScreen").field
	var corner := get_canvas_transform().affine_inverse() * bounds.position
	for i in 108:
		var x := fposmod(i * 137 + _frame * -7, bounds.size.x)
		var y := fposmod(i * i * 71 + _frame * 16, bounds.size.y)
		var start := (corner + Vector2(x, y)).round()
		draw_line(start, start + Vector2(-4, 9), Color(0.73, 0.82, 0.97, 0.39), 1.0)
