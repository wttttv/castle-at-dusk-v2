@tool
extends Node2D

const WALL := preload("res://assets/game/dusk/courses.png")
const REGALIA := preload("res://assets/game/dusk/regalia.png")
const REVEAL := preload("res://assets/game/dusk/embrasure.png")
const SILL := preload("res://assets/game/dusk/sill.png")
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
var _chapter := 1
var _windows: Array[Node] = []
var _bays: Array[Rect2] = []
var _aprons: Array[Rect2] = []


func _ready() -> void:
	material = null
	_chapter = get_parent().chapter
	if get_parent().has_windows:
		_windows = get_node("../Windows").get_children()
	for pane in _windows:
		# The arch and its courses are painted onto the actual wall. Only the
		# view beyond the glass scrolls. Leave room for adjacent pairs of jambs.
		var width := roundf(pane.opening.x * 160 / 112)
		var bottom := room_size.y
		var top := roundf(pane.position.y - pane.opening.y * 224 / 208)
		for other in _windows:
			if other == pane:
				continue
			var dx := absf(other.position.x - pane.position.x)
			var other_top := roundf(other.position.y - other.opening.y * 224 / 208)
			if other_top > pane.position.y and dx < width * 0.5 + other.opening.x * 0.68:
				bottom = minf(bottom, other_top + 2)
			elif other_top < pane.position.y and other.position.y > top:
				width = minf(width, dx)
		width = maxf(width, pane.opening.x + 6)
		var left := roundf(pane.position.x - width * 0.5)
		_bays.append(Rect2(left, top, width, pane.position.y - top))
		_aprons.append(Rect2(left, pane.position.y - 3, width, bottom - pane.position.y + 3))


func vault_top(bay: int) -> float:
	return roundf(_floor_at(bay * BAY + 108) - (358 if _chapter == 1 else 328))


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


func _draw() -> void:
	var wall := Rect2(Vector2.ZERO, room_size)
	var wash: Color = WASH.get(_chapter, Color.WHITE)
	var tint := Color.WHITE.lerp(wash, 0.34)
	draw_rect(wall, wall_color)
	draw_texture_rect(WALL, wall, true, Color(tint, 0.92))
	for patch in masonry_patches:
		draw_rect(patch, Color(wash, 0.028))
	if _windows.is_empty():
		# Sealed masonry in the cellar and foundry has no moving façade either.
		draw_texture_rect(AISLE, wall, true, Color(wash, 0.64))
		for bay in ceili(room_size.x / BAY) + 1:
			var x := bay * BAY - 20
			var y := vault_top(bay)
			draw_texture_rect(HALO, Rect2(x - 80, y - 20, BAY + 160, 490), false, Color(wash, 0.30))
			draw_texture_rect_region(VAULT, Rect2(x, y, BAY, 180), Rect2(0, 0, BAY, 180), Color(tint, 0.82))
			var start := y + 180
			while start < room_size.y:
				var h := minf(400, room_size.y - start)
				draw_texture_rect_region(VAULT, Rect2(x, start, BAY, h), Rect2(0, 180, BAY, h), Color(tint, 0.82))
				start += h
	for apron in _aprons:
		_draw_piers(apron, tint)
	for bay in _bays:
		draw_texture_rect(REVEAL, bay, false, tint)
	if _chapter == 2:
		# A single rail for the four high lancets of the guard hall.
		draw_texture_rect_region(REGALIA, Rect2(2900, 77, 576, 112),
				Rect2(0, 320, 576, 112), Color("bea49e"))
	elif _chapter == 11:
		# Only groups of three have room above the opening for a valance.
		for i in range(1, _bays.size() - 1):
			var a := _bays[i - 1]
			var b := _bays[i]
			var c := _bays[i + 1]
			if a.end.y == b.end.y and b.end.y == c.end.y:
				var pos := Vector2(a.position.x - 12, b.position.y - 52)
				var bounds := Rect2(pos, Vector2(c.end.x - a.position.x + 24, 112))
				draw_texture_rect_region(REGALIA, bounds, Rect2(0, 432, 560, 112), Color("c49fa5"))
	# A structural lintel above the chains, visible in the upper galleries.
	draw_rect(Rect2(0, 0, room_size.x, 8), Color("171427"))
	draw_rect(Rect2(0, 5, room_size.x, 2), Color("463e55"))


func _draw_piers(bounds: Rect2, tint: Color) -> void:
	var remaining := bounds.size.y
	var at := bounds.position
	var source_y := 0.0
	while remaining > 0:
		var height := minf(160 - source_y, remaining)
		draw_texture_rect_region(SILL, Rect2(at, Vector2(bounds.size.x, height)), Rect2(0, source_y, 160, height), tint)
		remaining -= height
		at.y += height
		source_y = 80.0
