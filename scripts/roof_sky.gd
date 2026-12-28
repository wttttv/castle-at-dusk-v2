extends ColorRect

const DAY_AMBIENT := Color(0.91, 0.86, 0.85)
const NIGHT_AMBIENT := Color(0.54, 0.63, 0.82)

@export var ambient: CanvasModulate

var _wind := 0.0
@onready var _sky := material as ShaderMaterial


func _ready() -> void:
	_sky.set_shader_parameter("world_origin", position)
	_sky.set_shader_parameter("world_size", size)
	process_priority = 80
	_sky.set_shader_parameter("bastion", preload("res://assets/game/dusk/spires.png"))
	_sky.set_shader_parameter("storm", get_parent().chapter == 10)
	CastleSave.settings_changed.connect(_motion)
	_motion()
	CastleClock.light_changed.connect(_update_light)
	_update_light(CastleClock.night)


func _motion() -> void:
	_sky.set_shader_parameter("parallax", CastleSave.settings.motion)


func _process(delta: float) -> void:
	if CastleSave.settings.motion:
		_wind = fposmod(_wind + delta * 5.0, 1080.0)
	_sky.set_shader_parameter("wind", _wind)
	_sky.set_shader_parameter("camera_offset", CastleScreen.view().position.round())


func _update_light(night: float) -> void:
	_sky.set_shader_parameter("night", night)
	ambient.color = DAY_AMBIENT.lerp(NIGHT_AMBIENT, night)
	# Cool masonry at night, but retain the red cape and warning colours.
	get_node("../Vampire").modulate = Color.WHITE.lerp(Color(1.47, 1.33, 1.14), night)
	get_node("../Enemies").modulate = Color.WHITE.lerp(Color(1.33, 1.25, 1.12), night)
