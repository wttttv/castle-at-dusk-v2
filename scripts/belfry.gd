@tool
extends RefCounted

const BRONZE := preload("res://assets/game/dusk/vesper.png")
const INK := Color("191426")
const EDGE := Color("846152")
const GOLD := Color("dfa459")


static func bell(layer: Node2D, pivot: Vector2, scale: float, angle: float, tint: Color, ceiling := -40.0) -> void:
	# Leave the beam and its load chain fixed, rotate the casting about the axle.
	layer.draw_set_transform(pivot, 0, Vector2.ONE * scale)
	var height := ceili((layer.to_global(pivot).y - ceiling) / scale)
	height = clampi(height, 18, 2048)
	layer.draw_rect(Rect2(-2, -height, 4, height), INK * tint)
	for y in range(-9, -height, -12):
		layer.draw_rect(Rect2(-3, y - 10, 6, 8), EDGE * tint, false, 2)
		layer.draw_rect(Rect2(-3, y - 10, 2, 4), GOLD * tint)
	layer.draw_rect(Rect2(-23, -5, 46, 10), INK * tint)
	layer.draw_rect(Rect2(-21, -3, 42, 5), Color("62343a") * tint)
	layer.draw_rect(Rect2(-21, -3, 42, 1), EDGE * tint)
	for x in [-18, -8, 8, 18]:
		layer.draw_rect(Rect2(x - 2, -5, 4, 10), EDGE * tint)
		layer.draw_rect(Rect2(x - 1, -3, 2, 3), GOLD * tint)
	layer.draw_set_transform(pivot, angle, Vector2.ONE * scale)
	layer.draw_texture(BRONZE, Vector2(-32, -4), tint)
	var axle := pivot + Vector2(0, 51 * scale).rotated(angle)
	layer.draw_set_transform(axle, -angle * 1.9, Vector2.ONE * scale)
	layer.draw_rect(Rect2(-2, 0, 4, 10), INK * tint)
	layer.draw_circle(Vector2(0, 9), 5, INK * tint)
	layer.draw_circle(Vector2(0, 9), 3.5, EDGE * tint)
	layer.draw_rect(Rect2(-2, 7, 2, 3), GOLD * tint)
	layer.draw_set_transform(Vector2.ZERO, 0)
