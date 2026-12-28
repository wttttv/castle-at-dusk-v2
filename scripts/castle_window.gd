@tool
extends Node2D

const SHADER := preload("res://shaders/window_view.gdshader")
const CLOUDS := preload("res://assets/game/castle/clouds.png")
const MOUNTAINS := preload("res://assets/game/castle/mountains.png")
const FOREST := preload("res://assets/game/castle/forest.png")
const TRACERY := preload("res://assets/game/dusk/lancet.png")
const HALO := preload("res://assets/game/dusk/halo.png")
const DAY_LIGHT := Color("#ddd8b4")
const NIGHT_LIGHT := Color("#8baafa")

@export var opening := Vector2(102, 174)
@export_enum("Двор", "Лес и горы", "Крыши", "Небо") var view_kind: int
@export var view_shift := 0.0
@export var show_moon := false
@export var light_offset := Vector2(0, 46)
@export var light_size := Vector2(270, 228)
@export var bars := true

@onready var _sky := ColorRect.new()
@onready var _frame := Node2D.new()
@onready var _lamp := PointLight2D.new()


func _ready() -> void:
	if not get_parent().get_parent().has_windows:
		hide()
		set_process(false)
		return
	set_process(not Engine.is_editor_hint())
	process_priority = 80
	var shader_material := ShaderMaterial.new()
	shader_material.shader = SHADER
	shader_material.set_shader_parameter("view_kind", view_kind)
	shader_material.set_shader_parameter("view_shift", view_shift)
	shader_material.set_shader_parameter("show_moon", show_moon)
	shader_material.set_shader_parameter("cloud_art", CLOUDS)
	shader_material.set_shader_parameter("hill_art", MOUNTAINS)
	shader_material.set_shader_parameter("wood_art", FOREST)
	shader_material.set_shader_parameter("ironwork", 0.9 if bars else 0.55)
	var scale_factor := opening / TRACERY.get_size()
	var glass := Rect2(Vector2(-28, -132) * scale_factor, Vector2(56, 117) * scale_factor)
	shader_material.set_shader_parameter("opening_ratio", glass.size.x / glass.size.y)
	_sky.position = glass.position
	_sky.size = glass.size
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky.material = shader_material
	add_child(_sky)

	_frame.draw.connect(_draw_frame)
	add_child(_frame)

	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.47, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.43), Color(1, 1, 1, 0)])
	var glow := GradientTexture2D.new()
	glow.gradient = gradient
	glow.width = int(light_size.x)
	glow.height = int(light_size.y)
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	_lamp.texture = glow
	_lamp.position = light_offset
	_lamp.range_z_min = -4
	_lamp.range_z_max = 5
	add_child(_lamp)
	set_night(0.0)
	if not Engine.is_editor_hint():
		CastleClock.light_changed.connect(set_night)
		set_night(CastleClock.night)


func _process(_delta: float) -> void:
	var room: Rect2 = get_node("/root/CastleScreen").view()
	var offset := global_position.x - room.get_center().x
	if absf(offset) < 550:
		var shift := offset if get_node("/root/CastleSave").settings.motion else 0.0
		_sky.material.set_shader_parameter("drift", roundf(shift * 0.10) / 75.0)


func set_night(night: float) -> void:
	(_sky.material as ShaderMaterial).set_shader_parameter("night", night)
	_lamp.color = DAY_LIGHT.lerp(NIGHT_LIGHT, night)
	_lamp.energy = lerpf(0.96, 0.24, night)


	_frame.self_modulate = Color.WHITE.lerp(Color(0.65, 0.77, 1.0), night)


func _draw_frame() -> void:
	var pos := Vector2(-opening.x * 0.5, -opening.y)
	_frame.draw_texture_rect(TRACERY, Rect2(pos, opening), false, Color(1.13, 1.08, 1.15))
	var glow := Color("ffbf7e") if get_parent().get_parent().chapter in [2, 5, 11] else Color("adbefb")
	_frame.draw_texture_rect(HALO, Rect2(pos - opening * 0.5, opening * 2), false, Color(glow, 0.24))
	var start := pos + opening * Vector2(0.30, 0.49)
	for x in [0.0, 0.25]:
		var a := start + Vector2(opening.x * x, 0)
		var b := a + Vector2(opening.x * 0.14, 0)
		_frame.draw_polygon(PackedVector2Array([a, b, b + Vector2(-52, 180), a + Vector2(-104, 180)]),
			PackedColorArray([Color(glow, 0.14), Color(glow, 0.10), Color(glow, 0), Color(glow, 0)]))
