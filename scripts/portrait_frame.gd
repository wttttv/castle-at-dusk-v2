extends CanvasLayer

## Opaque trims cover the spare height of a portrait viewport, leaving
## the actual game field, its collisions and the chapter camera intact.
const SKYLINE := preload("res://assets/game/dusk/spires.png")
const WINDOW := preload("res://assets/game/dusk/triforium.png")
const RELICS := preload("res://assets/game/dusk/relics.png")
const BRASS := Color("bd804b")
const DARK := Color("100f20")
@onready var _face := Node2D.new()
var _taken := 0


func _ready() -> void:
	layer = 5
	add_child(_face)
	_face.draw.connect(_paint)


func refresh(count: int) -> void:
	_taken = count
	visible = CastleScreen.portrait
	_face.queue_redraw()


func _paint() -> void:
	if not visible:
		return
	var top: float = CastleScreen.field.position.y
	var foot: float = CastleScreen.field.end.y
	var room: float = CastleScreen.height - foot
	_face.draw_rect(Rect2(0, 0, 768, top), DARK)
	_face.draw_rect(Rect2(0, foot, 768, room), DARK)
	_face.draw_texture_rect(SKYLINE, Rect2(0, CastleScreen.height - 310, 876, 310), false, Color("68508083"))
	for i in 3:
		_face.draw_texture_rect_region(WINDOW, Rect2(256 * i, 0, 256, top),
			Rect2(0, 0, 256, top), Color("9892b941"))
	for y in [top - 8, foot]:
		_face.draw_rect(Rect2(0, y, 768, 8), Color("28182b"))
		_face.draw_rect(Rect2(0, y + 3, 768, 2), BRASS)
		for x in [9, 24, 744, 759]:
			_diamond(x, y + 4)
	if room > 660:
		var y := roundf(foot + (room - 350) * 0.59)
		for i in 3:
			var tint := Color.WHITE if i < _taken else Color("534160")
			_face.draw_texture_rect_region(RELICS, Rect2(278 + i * 74, y - 32, 64, 64),
				Rect2(i * 56, 0, 56, 56), tint)
		for x in [99, 524]:
			_face.draw_rect(Rect2(x, y, 145, 2), Color("673a45"))
			_diamond(x + 73, y)


func _diamond(x: float, y: float) -> void:
	for i in range(-5, 6):
		var radius := 5 - absi(i)
		_face.draw_rect(Rect2(x - radius, y + i, 1 + radius * 2, 1), Color("ffdd90") if i < 0 else BRASS)
