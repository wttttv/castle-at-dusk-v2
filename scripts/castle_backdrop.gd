@tool
extends Node2D

const WALL := preload("res://assets/game/dusk/mortar.png")
const VAULT := preload("res://assets/game/dusk/arcade.png")
const AISLE := preload("res://assets/game/dusk/triforium.png")
const HALO := preload("res://assets/game/dusk/halo.png")
const BAY := 256
const WASH := {
	1: Color("85ddee"), 2: Color("d7b6e4"), 3: Color("f5b5bc"),
	4: Color("99c8ee"), 5: Color("e57d89"), 6: Color("ff6745"),
	7: Color("ace1ff"), 9: Color("daaeff"), 11: Color("f789a7")
}

@export var room_size := Vector2(1800, 900)
@export var wall_color := Color("#101c20")
@export var masonry_patches: Array[Rect2] = []
@onready var _distant := Node2D.new()
@onready var _ribs := Node2D.new()
var _chapter := 1
var _arches: Array[Vector2] = []
var _span: Array[Vector2] = []


func _ready() -> void:
	material = null
	_chapter = get_parent().chapter
	# The ribs belong to the same stone wall as the glass. In a double-height
	# gallery, stop the upper pillars at the balcony instead of crossing lower panes.
	var windows := get_node("../Windows").get_children()
	if get_parent().has_windows and not windows.is_empty():
		for pane in windows:
			var span := 254.0
			var bottom := room_size.y
			for other in windows:
				if other == pane:
					continue
				var dx := absf(other.position.x - pane.position.x)
				if dx < 72 and other.position.y > pane.position.y:
					bottom = minf(bottom, pane.position.y + 48)
				elif absf(other.position.y - pane.position.y) < 154:
					span = minf(span, dx)
			var top := roundf(pane.position.y - pane.opening.y - 62)
			span = maxf(span, pane.opening.x + 8)
			_arches.append(Vector2(roundf(pane.position.x - span * 0.5), top))
			_span.append(Vector2(span, bottom - top))
	else:
		for bay in ceili(room_size.x / BAY) + 1:
			var x := bay * BAY - 20
			var y := roundf(_floor_at(x + 128) - (358 if _chapter == 1 else 328))
			_arches.append(Vector2(x, y))
			_span.append(Vector2(BAY, room_size.y - y))
	_distant.draw.connect(_draw_distant)
	add_child(_distant)
	_ribs.draw.connect(_draw_ribs)
	add_child(_ribs)
	set_process(not Engine.is_editor_hint())


func _floor_at(x: float) -> float:
	var nearest := INF
	var ground := room_size.y - 100
	for stone in get_node("../Terrain").get_children():
		var offset := clampf(x - stone.position.x, 0, stone.size.x)
		var distance := absf(stone.position.x + offset - x)
		if distance < nearest:
			ground = stone.position.y - offset * stone.rise / stone.size.x
			nearest = distance
	return ground


func _process(_delta: float) -> void:
	var scroll: Vector2 = get_node("/root/CastleScreen").view().position
	# Move only distant stone. All anchors, chains and leaded glass stay in world space.
	var factor := Vector2(0.24, 0.13) if get_node("/root/CastleSave").settings.motion else Vector2.ZERO
	_distant.position = (scroll * factor).round()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, room_size), wall_color)
	draw_texture_rect(WALL, Rect2(Vector2.ZERO, room_size), true, Color(1, 1, 1, 0.74))
	for patch in masonry_patches:
		draw_texture_rect(WALL, patch, true, Color(1.45, 1.3, 1.53, 0.55))


func _draw_distant() -> void:
	var wash: Color = WASH.get(_chapter, Color.WHITE)
	var opacity := 0.72 if _chapter in [1, 6] else 0.48
	var area := Rect2(-BAY * 8, -528, room_size.x + BAY * 9, room_size.y + 1056)
	_distant.draw_texture_rect(AISLE, area, true, Color(wash, opacity))


func _draw_ribs() -> void:
	var wash: Color = WASH.get(_chapter, Color.WHITE)
	var tint := Color(Color.WHITE.lerp(wash, 0.4), 0.80)
	var intensity := 0.35 if _chapter in [1, 6] else 0.16
	for i in _arches.size():
		var at := _arches[i]
		var span := _span[i]
		_ribs.draw_texture_rect(HALO, Rect2(at - Vector2(80, 20), Vector2(span.x + 160, 490)),
			false, Color(wash, intensity))
		# Preserve capitals and arch curvature while extending the shaft to the floor.
		var head := minf(170, roundf(span.x * 0.75))
		_ribs.draw_texture_rect_region(VAULT, Rect2(at, Vector2(span.x, head)), Rect2(0, 0, 256, 180), tint)
		var y := head
		while y < span.y:
			var height := minf(400, span.y - y)
			_ribs.draw_texture_rect_region(VAULT, Rect2(at + Vector2(0, y), Vector2(span.x, height)),
				Rect2(0, 180, 256, height), tint)
			y += height
