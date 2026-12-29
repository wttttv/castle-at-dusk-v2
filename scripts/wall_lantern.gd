@tool
extends Node2D

const LAMP := preload("res://assets/game/dusk/lantern.png")
const CHAIN := preload("res://assets/game/dusk/lamp_chain.png")
const HALO := preload("res://assets/game/dusk/halo.png")

@onready var light: PointLight2D = $Light
@onready var _steady_energy := light.energy
@onready var _flame_position := light.position
@onready var _phase := fposmod(global_position.dot(Vector2(0.043, 0.081)), TAU)

# Positive length reaches the paving, negative length reaches the overhead beam.
@export var support := 0.0
var _time := 0.0
var _flicker := 0.0
var _pendulum := preload("res://scripts/swinging_fixture.gd").new()
var _rest: Vector2


func _ready() -> void:
	set_process(false)
	if not Engine.is_editor_hint():
		_rest = position
		if support < 0:
			add_to_group(&"suspended")
		get_node("/root/CastleSave").settings_changed.connect(_motion)
		_motion()


func _motion() -> void:
	set_process(get_node("/root/CastleSave").settings.motion)
	if not is_processing():
		_flicker = 0.0
		_pendulum.reset()
		if support < 0:
			rotation = 0
			position = _rest
		light.energy = _steady_energy * 0.6
		light.position = _flame_position
	queue_redraw()


func on_sword(at: Vector2, facing: int, swing: int) -> void:
	if support >= 0 or not _pendulum.touch(at, global_position, Vector2(12, 19), facing, swing, -support):
		return
	var audio = get_node("/root/CastleAudio")
	audio.play_at(global_position, audio.CHAINS, -22.0, 1.55)
	if not is_processing():
		_pendulum.reset()


func _process(delta: float) -> void:
	_time += delta
	if support < 0 and (_pendulum.speed != 0 or _pendulum.angle != 0):
		rotation = _pendulum.advance(delta, -support)
		# Rotate chain, lamp and its light together around the overhead pin.
		var pin := Vector2(0, support)
		position = _rest + pin - pin.rotated(rotation)
	var field: Rect2 = get_node("/root/CastleScreen").field
	if not field.grow(140).has_point(get_global_transform_with_canvas().origin):
		return
	var drift := sin(_time * 3.2 + _phase)
	_flicker = 0.62 * sin(_time * 9.1 + _phase * 2.0) + 0.38 * sin(_time * 17.3 + _phase)
	light.energy = _steady_energy * (0.6 + 0.13 * drift + 0.09 * _flicker)
	light.position = _flame_position + Vector2(_flicker * 1.35, -drift * 0.7)
	queue_redraw()


func _mount() -> void:
	if support < 0:
		# Repeat whole links from the lantern upwards so even a short chain
		# always joins the bail. A forged lug is sunk into the beam above it.
		draw_texture_rect(CHAIN, Rect2(-5, support, 10, -support - 12), true)
		draw_rect(Rect2(-9, support - 2, 18, 7), Color("121020"))
		draw_rect(Rect2(-8, support, 16, 2), Color("946655"))
		draw_rect(Rect2(-4, support + 3, 8, 4), Color("453248"))
		for x in [-5, 5]:
			draw_rect(Rect2(x - 1, support + 1, 2, 2), Color("d09560"))
		draw_rect(Rect2(-4, -19, 8, 7), Color("16101d"))
		draw_rect(Rect2(-3, -18, 6, 2), Color("b98158"))
		draw_rect(Rect2(-1, -17, 2, 4), Color("745064"))
	elif support > 0:
		draw_rect(Rect2(-4, 8, 8, support - 6), Color("100f23"))
		draw_rect(Rect2(-2, 13, 2, support - 13), Color("70515a"))
		for y in [16.0, support - 22, support - 12]:
			draw_rect(Rect2(-6, y, 12, 6), Color("191529"))
			draw_rect(Rect2(-5, y + 1, 10, 2), Color("ab7254"))
		draw_rect(Rect2(-11, support - 7, 22, 8), Color("171327"))
		draw_rect(Rect2(-9, support - 6, 18, 2), Color("745064"))
	else:
		# An iron backplate and a triangular wall bracket behind the flame.
		var side := 1 if int(position.x) % 4 < 2 else -1
		var base := Vector2(18 * side, 6)
		draw_rect(Rect2(base - Vector2(6, 20), Vector2(12, 40)), Color("121125"))
		draw_rect(Rect2(base - Vector2(4, 18), Vector2(8, 36)), Color("48425c"))
		draw_rect(Rect2(base - Vector2(3, 17), Vector2(2, 34)), Color("766078"))
		for y in [-14, 14]:
			draw_rect(Rect2(base + Vector2(-1, y - 1), Vector2(3, 3)), Color("d79760"))
		for offset in [0, 12]:
			var anchor := base + Vector2(0, offset)
			draw_line(anchor, Vector2(0, 6), Color("121121"), 5)
			draw_line(anchor, Vector2(0, 6), Color("a96e46"), 1)


func _draw() -> void:
	_mount()
	var frame := posmod(floori((_time + _phase) * 11), 8)
	var glow := Color(1.0, 0.49, 0.17, 0.54 + 0.08 * _flicker)
	draw_texture_rect(HALO, Rect2(-79, -79, 158, 158), false, glow)
	draw_texture_rect_region(LAMP, Rect2(-13, -20, 26, 40),
		Rect2(frame * 32, 0, 32, 48), Color(1.24, 1.27, 1.3))
	if not is_processing():
		return
	for j in 3:
		var y := fposmod(_time * 16 + j * 11 + _phase * 10, 34)
		var at := Vector2(roundf(6 * sin(y * 0.2 + j)), -13 - roundf(y))
		draw_rect(Rect2(at, Vector2(1, 2)), Color(1.0, 0.78, 0.34, 1 - y / 34))
