@tool
extends StaticBody2D

const ASHLAR := preload("res://assets/game/dusk/ashlar.png")
const CAP := preload("res://assets/game/dusk/coping.png")
const CORBEL := preload("res://assets/game/dusk/corbel.png")
@export var size := Vector2(160, 48)
@export var rise := 0.0
@export var gothic := false
@export var carpet := false
@export var built_in_support := false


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
	# In the cellars and shafts there is no walkable route below these piers.
	# Keep the vertical stone behind the lip and leave every actual gap open.
	if level and level.get("chapter") in [1, 2, 7, 11] and size.x >= 60 and not gothic:
		var depth: float = level.world_size.y - position.y - bottom
		if depth > 4:
			_bearings(bottom, depth)
	# Narrow balconies need a visible bearing even when the approach is a gap.
	if bottom <= 52 and size.x >= 78 and steps == 1 and not built_in_support:
		var fixtures := maxi(1, roundi(size.x / 174.0))
		for i in fixtures + 1:
			var x := roundf(18 + (size.x - 36) * i / fixtures)
			var inset := minf(6, bottom * 0.3)
			var anchor := Vector2(x, bottom - inset)
			draw_texture_rect(CORBEL, Rect2(anchor - Vector2(12, 0), Vector2(24, 28)), false, Color("8c849e"))
			if (outside and bottom <= 24) or (level and level.get("chapter") in [4, 9]):
				var depth := 44.0
				if level.get("world_size") != null:
					depth = maxf(depth, level.world_size.y - position.y - bottom)
				for slab in get_parent().get_children():
					if slab == self or slab.position.y <= position.y + bottom:
						continue
					if position.x + x >= slab.position.x and position.x + x <= slab.position.x + slab.size.x:
						var y: float = slab.position.y - slab.rise * (position.x + x - slab.position.x) / slab.size.x
						depth = minf(depth, y - position.y - bottom + 2)
				var post := Rect2(x - 6, bottom, 12, depth)
				draw_rect(post, Color("131124"))
				draw_rect(Rect2(x - 4, bottom, 3, depth), Color("34314b"))
				draw_rect(Rect2(x + 2, bottom, 1, depth), Color("4a3651"))
				draw_rect(Rect2(x - 8, bottom, 16, 5), Color("624556"))
			elif gothic:
				# Bolt the consoles to the rear masonry, clear of the playable surface.
				var plate := anchor + Vector2(0, 17)
				draw_rect(Rect2(plate - Vector2(9, 6), Vector2(18, 12)), Color("141328"))
				draw_rect(Rect2(plate - Vector2(8, 5), Vector2(16, 8)), Color("524153"))
				for side in [-5, 5]:
					var bolt := plate + Vector2(side, -1)
					draw_circle(bolt, 2, Color("171327"))
					draw_circle(bolt, 1, Color("c48c54"))
				if level and level.get("chapter") == 13:
					var direction := 1 if i < fixtures else -1
					var end := Vector2(x + direction * 34, bottom - 2)
					draw_line(plate, end, Color("100f24"), 6)
					draw_line(plate, end, Color("6c4e52"), 2)
					draw_circle(plate, 4, Color("151125"))
					draw_circle(plate, 2, Color("b47443"))
	elif bottom >= 44 and size.x >= 90 and steps == 1:
		var spans := maxi(1, roundi((size.x - 56) / 154))
		for i in spans + 1:
			var x := roundf(28 + (size.x - 56) * i / spans)
			var h := minf(56.0, size.y - 12.0)
			draw_texture_rect_region(CORBEL, Rect2(x - 20, 12, 40, h), Rect2(0, 0, 40, h))


func _bearings(bottom: float, depth: float) -> void:
	var spans := maxi(1, roundi(size.x / 134))
	var width := minf(59, roundf(size.x / spans * 0.43))
	for i in spans:
		var x := roundf((i + 0.5) * size.x / spans - width * 0.5)
		draw_rect(Rect2(x - 2, bottom, width + 4, depth), Color("0d0e20"))
		draw_texture_rect(ASHLAR, Rect2(x, bottom, width, depth), true, Color("767589"))
		draw_rect(Rect2(x + 2, bottom, 1, depth), Color("37314b"))
		draw_rect(Rect2(x + width - 7, bottom, 7, depth), Color("0c0b1caa"))
		for j in 3:
			var lip := 14 - 5 * j
			var y := bottom + 7 * j
			draw_rect(Rect2(x - lip, y, width + lip * 2, 8), Color("100f24"))
			draw_rect(Rect2(x - lip + 1, y + 1, width + lip * 2 - 2, 4), Color("2c293f"))
			draw_rect(Rect2(x - lip + 1, y + 1, width + lip * 2 - 2, 1), Color("4a4052"))
		var shade := Color(0.02, 0.02, 0.07, 0.82)
		var clear := Color(shade, 0.0)
		var end := bottom + minf(146, depth)
		draw_polygon(PackedVector2Array([Vector2(x - 2, bottom), Vector2(x + width + 2, bottom),
			Vector2(x + width + 2, end), Vector2(x - 2, end)]), PackedColorArray([clear, clear, shade, shade]))
		if bottom + depth > end:
			draw_rect(Rect2(x - 2, end, width + 4, bottom + depth - end), shade)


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
