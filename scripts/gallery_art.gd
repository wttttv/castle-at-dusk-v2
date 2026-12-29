extends Node2D

const PAINT := preload("res://assets/game/dusk/portraits.png")
const SIZE := Vector2(76, 94)
# Centers are fixed to the masonry between bays, above or beneath the walkways.
const CENTERS := [
	Vector2(105,407), Vector2(224,441), Vector2(1095,258), Vector2(1209,270),
	Vector2(1765,503), Vector2(2104,224), Vector2(3171,183), Vector2(3431,144),
	Vector2(1035,512), Vector2(1157,511), Vector2(3976,151), Vector2(4295,463),
	Vector2(4059,175), Vector2(2263,520), Vector2(3483,472), Vector2(3374,469),
	Vector2(2126,521), Vector2(3341,150)
]
const LOOPS := [2, 5, 7, 9, 11, 13, 14, 15, 16, 17]
var _time := 0.0
var _tick := -1
var _view := Rect2()


func _process(delta: float) -> void:
	var visible_wall := CastleScreen.view()
	if CastleSave.settings.motion:
		_time += delta
	else:
		_time = 0.0
	var clock := floori(_time * 6.0)
	if _view != visible_wall or _tick != clock:
		_view = visible_wall
		_tick = clock
		queue_redraw()


func _draw() -> void:
	for i in CENTERS.size():
		var rect := Rect2(CENTERS[i] - SIZE * 0.5, SIZE)
		if not rect.grow(17).intersects(_view):
			continue
		var peg := Vector2(CENTERS[i].x, rect.position.y - 12)
		for side in [-1, 1]:
			var end := peg + Vector2(23 * side, 13)
			draw_line(peg, end, Color("171224"), 4)
			draw_line(peg, end, Color("9c6645"), 1)
		draw_rect(Rect2(peg - Vector2(3, 3), Vector2(6, 6)), Color("20152c"))
		draw_rect(Rect2(peg - Vector2(2, 2), Vector2(3, 3)), Color("d39255"))
		draw_rect(Rect2(rect.position + Vector2(4, 5), rect.size), Color("0d0b1c91"))
		# People pause between glances. The little ship is always in motion.
		var frame := (_tick + i * 5) % (8 if i in LOOPS else 16)
		var src := Rect2(Vector2(SIZE.x * (frame if frame < 8 else 0), i * SIZE.y), SIZE)
		draw_texture_rect_region(PAINT, rect, src, Color("eee3e1"))
