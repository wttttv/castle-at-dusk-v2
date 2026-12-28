extends RefCounted

## Shared ground tell. The posts mark the exact hit interval, the two gold
## lines meet just as it becomes dangerous. Never paint over the actor.
const SPIKES := preload("res://assets/game/dusk/thorns.png")
const BASE := Color("180f27")
const GLINT := Color("ffedb2")


static func mark(layer: Node2D, at: Vector2, radius: float, color: Color, progress: float) -> void:
	var r := roundf(radius)
	var charge := roundf(clampf(progress, 0, 1) * r)
	layer.draw_rect(Rect2(at - Vector2(r, 6), Vector2(r * 2, 6)), BASE)
	layer.draw_rect(Rect2(at - Vector2(r, 5), Vector2(r * 2, 3)), color)
	for s in [-1, 1]:
		var edge := at + Vector2(s * r, -4)
		layer.draw_rect(Rect2(edge - Vector2(charge if s > 0 else 0, 1), Vector2(charge, 2)), GLINT)
		var pin := edge + Vector2(0, -6)
		layer.draw_line(edge, pin, BASE, 5)
		layer.draw_line(edge, pin, color, 3)
		layer.draw_line(pin, pin + Vector2(-4 * s, -3), color, 2)
		layer.draw_rect(Rect2(pin - Vector2.ONE, Vector2(2, 2)), GLINT)


static func spikes(layer: Node2D, at: Vector2, row: int, rise: float, fade := 1.0) -> void:
	var frame := clampi(roundi(rise * 9), 0, 9)
	layer.draw_texture_rect_region(SPIKES, Rect2(at - Vector2(56, 40), Vector2(112, 48)),
		Rect2(frame * 112, row * 48, 112, 48), Color(Color.WHITE, fade))
