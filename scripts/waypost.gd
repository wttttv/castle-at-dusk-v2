extends Node2D

## A post is part of the level, not a clickable control. Read it while
## approaching the first jump, then follow the matching crest to the door.
const Paths := preload("res://scripts/wing_paths.gd")
const UI := preload("res://scripts/castle_ui.gd")
const MARKS := preload("res://assets/game/dusk/waymarks.png")
const COLORS := [Color("ff8891"), Color("ffd783"), Color("babfff"),
		Color("ffb065"), Color("89ffda"), Color("acf5ff")]
const INK := Color("0d0a19")
var _roads: Array
var _offset := 0


func _ready() -> void:
	var chapter: int = get_parent().get_parent().chapter
	# The first gallery sign is on the stairs, high in the initial view.
	if chapter == 3 and position.x < 1000:
		_offset = 28
	self_modulate = Color(1.17, 1.14, 1.10)
	var pair: Array = CastleSave.FORKS[chapter]
	_roads = pair if chapter == 4 else [pair[1], pair[0]]
	for i in 2:
		var id: int = _roads[i]
		var at := Vector2(-60, -125 + _offset + i * 36)
		var title := UI.label(self, at, 125, 12, Color("fff3cc"))
		title.text = Paths.NAMES[id]
		title.add_theme_constant_override("outline_size", 2)
		title.light_mask = 0
		title.self_modulate = Color(1.33, 1.32, 1.32)


func _draw() -> void:
	draw_rect(Rect2(-8, -150 + _offset, 16, 150 - _offset), INK)
	draw_rect(Rect2(-6, -146 + _offset, 12, 146 - _offset), Color("362333"))
	draw_rect(Rect2(-5, -147 + _offset, 2, 146 - _offset), Color("885047"))
	for h in [0, -14, -66 + _offset, -140 + _offset]:
		draw_rect(Rect2(-10, h - 7, 20, 7), INK)
		draw_rect(Rect2(-9, h - 6, 18, 3), Color("755042"))
		draw_rect(Rect2(-7, h - 6, 8, 1), Color("f5b96d"))
	for i in 2:
		var n: int = _roads[i] - 12
		var tint: Color = COLORS[n]
		var y := -117 + _offset + i * 36
		var side := 2 * i - 1
		var bend := y + 9 * side
		var shape := PackedVector2Array([Vector2(-78, y-15), Vector2(70, y-15),
				Vector2(93, bend), Vector2(70, y+15), Vector2(-78, y+15), Vector2(-78, y-15)])
		draw_colored_polygon(shape, Color("261c29"))
		draw_polyline(shape, INK, 5)
		draw_polyline(shape, Color("ac734c"), 1)
		draw_line(Vector2(-72, y-12), Vector2(68, y-12), tint.darkened(0.52))
		draw_line(Vector2(-72, y+11), Vector2(68, y+11), Color("110f1e"), 2)
		draw_texture_rect_region(MARKS, Rect2(-88, y-16, 32, 32), Rect2(n*32, 0, 32, 32))
		var tip := Vector2(77, bend)
		draw_line(Vector2(66, y), tip, tint, 2)
		draw_polyline(PackedVector2Array([tip + Vector2(-7, 0), tip, tip + Vector2(0, -side*7)]), tint, 2)
