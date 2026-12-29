extends CanvasLayer

const VIGNETTE := preload("res://assets/game/dusk/vignette.png")
const HALO := preload("res://assets/game/dusk/halo.png")
var _time := 0.0
var _chapter := 0
@onready var _atmosphere := Node2D.new()


func _ready() -> void:
	layer = 2
	_chapter = get_parent().chapter
	add_child(_atmosphere)
	_atmosphere.draw.connect(_draw_air)
	CastleSave.settings_changed.connect(_motion)
	CastleScreen.layout_changed.connect(_atmosphere.queue_redraw)
	_motion()


func _motion() -> void:
	set_process(CastleSave.settings.motion and DisplayServer.get_name() != "headless")
	_atmosphere.queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_atmosphere.queue_redraw()


func _draw_air() -> void:
	_atmosphere.position = CastleScreen.field.position
	var size: Vector2 = CastleScreen.field.size
	var view: Vector2 = -CastleScreen.view().position
	var embers := _chapter in [5, 6, 11, 15]
	var sparks := Color("ff964c") if embers else Color("fff0bc")
	var count := (66 if embers else 36) if CastleSave.settings.motion else 0
	for i in count:
		var t := fposmod(_time * (0.057 + 0.012 * (i % 5)) + i * 0.61, 1)
		var x := fposmod(i * i * 19 + view.x * 0.43 + sin(t * TAU + i) * 21, size.x)
		var y := (1 - t) * (size.y if embers else 192.0) + fposmod(i * 157.0 + view.y * 0.18, size.y)
		var at := Vector2(x, fposmod(y, size.y)).round()
		var tint := Color(sparks, sin(PI * t) * (0.68 if embers else 0.43))
		_atmosphere.draw_rect(Rect2(at, Vector2(1 + i % 2, 1 + i % 2)), tint)
		if embers and i % 4 == 0:
			_atmosphere.draw_texture_rect(HALO, Rect2(at - Vector2(7, 7), Vector2(15, 15)),
				false, Color(sparks, tint.a * 0.4))
	_atmosphere.draw_texture_rect(VIGNETTE, Rect2(Vector2.ZERO, size), false)
