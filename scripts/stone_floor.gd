@tool
extends StaticBody2D

const ASHLAR := preload("res://assets/game/dusk/ashlar.png")
const CAP := preload("res://assets/game/dusk/coping.png")
const CORBEL := preload("res://assets/game/dusk/corbel.png")
@export var size := Vector2(160, 48)
@export var rise := 0.0
@export var gothic := false
@export var carpet := false


func _ready() -> void:
	# Inset the shadow caster slightly so light still reaches the visible rim of the stone.
	var left := 2.0
	var right := size.x - 2.0
	var top := 5.0
	var bottom := maxf(0.0, -rise) + size.y - 2.0
	var polygon := OccluderPolygon2D.new()
	polygon.polygon = PackedVector2Array([
		Vector2(left, top - rise * left / size.x),
		Vector2(right, top - rise * right / size.x),
		Vector2(right, bottom),
		Vector2(left, bottom),
	])
	var occluder := LightOccluder2D.new()
	occluder.name = "StoneShadow"
	occluder.occluder = polygon
	occluder.sdf_collision = false
	add_child(occluder)


func _draw() -> void:
	var bottom := maxf(-rise, 0.0) + size.y
	var level := get_parent().get_parent() if is_inside_tree() else null
	var outside: bool = level != null and level.get("open_air") == true
	var course := 1 if carpet else 2 if outside else 0
	var steps := ceili(size.x / 16.0) if not is_zero_approx(rise) else 1
	# All risers share a texture origin, so the blocks run continuously under the steps.
	for i in steps:
		var x := roundf(size.x * i / steps)
		var right := roundf(size.x * (i + 1) / steps)
		var top := roundf(-rise * (i + 0.5) / steps)
		var bounds := Rect2(x, top, right - x, bottom - top)
		_stone(bounds, course)
	if bottom >= 44 and size.x >= 90 and steps == 1:
		var spans := maxi(1, roundi((size.x - 56) / 154))
		for i in spans + 1:
			var x := roundf(28 + (size.x - 56) * i / spans)
			var h := minf(56.0, size.y - 12.0)
			draw_texture_rect_region(CORBEL, Rect2(x - 20, 12, 40, h), Rect2(0, 0, 40, h))


func _stone(rect: Rect2, course: int) -> void:
	var left := rect.position.x
	var top := rect.position.y
	var width := rect.size.x
	var bottom := rect.end.y
	var tint := Color("f6e1de") if gothic else Color("f6f6ff")
	draw_rect(rect, Color("0d0e1e"))
	var row := floorf(top / 96.0) * 96
	while row < bottom:
		var y := maxf(top, row)
		var height := minf(row + 96, bottom) - y
		var x := left
		while x < rect.end.x:
			var u := fposmod(x, 192.0)
			var span := minf(192 - u, rect.end.x - x)
			draw_texture_rect_region(ASHLAR, Rect2(x, y, span, height),
				Rect2(u, y - row, span, height), tint)
			x += span
		row += 96
	var shade_y := minf(bottom, top + 124)
	var shade := Color(0.02, 0.02, 0.07, 0.82)
	var clear := Color(shade, 0)
	draw_polygon(PackedVector2Array([rect.position, Vector2(rect.end.x, top),
		Vector2(rect.end.x, shade_y), Vector2(left, shade_y)]), PackedColorArray([clear, clear, shade, shade]))
	if shade_y < bottom:
		draw_rect(Rect2(left, shade_y, width, bottom - shade_y), shade)
	draw_rect(Rect2(left, bottom - 3, width, 3), Color("0a0a18"))
	var offset := 0.0
	while offset < width:
		var h := minf(rect.size.y, 20)
		var w := minf(width - offset, 192)
		draw_texture_rect_region(CAP, Rect2(left + offset, top, w, h), Rect2(0, course * 20, w, h))
		offset += w
	if is_zero_approx(rise):
		for x in [left, rect.end.x - 3]:
			draw_rect(Rect2(x, top + 1, 3, 10), Color("8c6760"))
			draw_rect(Rect2(x, top + 1, 2, 4), Color("ffd288"))
