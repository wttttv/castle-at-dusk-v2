extends ColorRect

const DAY_AMBIENT := Color(0.91, 0.86, 0.85)
const NIGHT_AMBIENT := Color(0.54, 0.63, 0.82)

@export var ambient: CanvasModulate

var _wind := 0.0
@onready var _sky := material as ShaderMaterial


func _ready() -> void:
	_sky.set_shader_parameter("bastion", preload("res://assets/game/dusk/spires.png"))
	_sky.set_shader_parameter("storm", get_parent().chapter == 10)
	CastleClock.light_changed.connect(_update_light)
	_update_light(CastleClock.night)


func _process(delta: float) -> void:
	_wind = fposmod(_wind + delta * 5.0, 1080.0)
	_sky.set_shader_parameter("wind", _wind)
	_sky.set_shader_parameter("camera_offset", -get_viewport().get_canvas_transform().origin)


func _update_light(night: float) -> void:
	_sky.set_shader_parameter("night", night)
	ambient.color = DAY_AMBIENT.lerp(NIGHT_AMBIENT, night)
