@tool
extends Node2D

const STONE := preload("res://assets/game/dusk/ashlar.png")
const HALO := preload("res://assets/game/dusk/halo.png")
const LANCET := preload("res://assets/game/dusk/lancet.png")
@export var size := Vector2(160, 37)
@export var roof_height := 0.0
@export var slit_window := true


func _draw() -> void:
	if roof_height > 0.0:
		_turret()
	else:
		_parapet()


func _parapet() -> void:
	_stone(Rect2(0, -size.y, size.x, size.y + 2.0))
	for x in range(6, floori(size.x) - 21, 43):
		_stone(Rect2(x, -size.y - 19.0, 23, 20))
		draw_rect(Rect2(x - 2, -size.y - 21.0, 27, 3), Color("7d768d"))
	draw_rect(Rect2(0, -size.y, size.x, 3), Color("6b6277"))
	draw_rect(Rect2(0, -4, size.x, 4), Color("151c27"))


func _turret() -> void:
	_stone(Rect2(0, -size.y, size.x, size.y))
	draw_rect(Rect2(0, -size.y, 4, size.y), Color("55595e"))
	draw_rect(Rect2(size.x - 9.0, -size.y, 9, size.y), Color("191e28"))
	draw_rect(Rect2(-4, -size.y + 8.0, size.x + 8.0, 6), Color("474955"))
	if slit_window:
		var x := roundf(size.x * 0.5)
		var y := 18 - size.y
		draw_texture_rect(HALO, Rect2(x - 64, y - 41, 128, 132), false, Color("f37c5751"))
		draw_rect(Rect2(x - 8, y + 23, 16, 29), Color("ffa155"))
		draw_texture_rect(LANCET, Rect2(x - 15, y, 30, 58), false)
	_draw_roof()


func _draw_roof() -> void:
	var middle := size.x * 0.5
	var end_width := middle + 13.0
	var top := -size.y - roof_height
	draw_rect(Rect2(middle - 1, top - 15, 2, 20), Color("22192f"))
	draw_rect(Rect2(middle - 2, top - 18, 4, 4), Color("df995d"))
	var rows := ceili(roof_height / 8.0)
	for row in range(rows):
		var fraction := float(row + 1) / rows
		var extent := floorf(lerpf(3.0, end_width, fraction) * 0.5) * 2.0
		var y := top + roof_height * row / rows
		var height := roof_height / rows + 0.5
		var band := Rect2(middle - extent, y, extent * 2.0, height)
		draw_rect(band, Color("3c2d49") if row % 2 == 0 else Color("4a354e"))
		draw_rect(Rect2(middle - extent, y, extent, 1), Color("886070"))
		draw_rect(Rect2(middle, y, extent, height), Color(0.10, 0.12, 0.20, 0.34))
		for x in range(9 + row % 2 * 7, int(band.size.x) - 4, 15):
			draw_rect(Rect2(band.position + Vector2(x, 1), Vector2(1, height - 1)), Color("30263d"))
	draw_rect(Rect2(-15, -size.y, size.x + 30, 5), Color("282333"))


func _stone(bounds: Rect2) -> void:
	draw_texture_rect(STONE, bounds, true, Color(1.33, 1.28, 1.31))
