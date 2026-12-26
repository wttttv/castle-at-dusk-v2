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


func _ready() -> void:
	material = null
	_chapter = get_parent().chapter
	for bay in ceili(room_size.x / BAY) + 1:
		var x := bay * BAY - 20
		_arches.append(Vector2(x, roundf(_floor_at(x + 128) - (358 if _chapter == 1 else 328))))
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
	# Two bays of overscan keep the far gallery behind the moving camera.
	var camera := get_viewport().get_camera_2d()
	if camera:
		var scroll: Vector2 = get_node("/root/CastleScreen").view().position
		var factor := Vector2(0.18, 0.94) if get_node("/root/CastleSave").settings.motion else Vector2.ONE
		_distant.position = Vector2(fposmod(scroll.x * factor.x, BAY), scroll.y * factor.y).round()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, room_size), wall_color)
	draw_texture_rect(WALL, Rect2(Vector2.ZERO, room_size), true, Color(1, 1, 1, 0.74))
	for patch in masonry_patches:
		draw_texture_rect(WALL, patch, true, Color(1.45, 1.3, 1.53, 0.55))


func _draw_distant() -> void:
	var wash: Color = WASH.get(_chapter, Color.WHITE)
	var opacity := 0.66 if _chapter in [1, 6] else 0.28
	# A continuous gallery far enough back that it never reads as a landing.
	for col in range(-1, _arches.size()):
		var pos := Vector2(col * BAY, -14)
		_distant.draw_texture(AISLE, pos, Color(wash, opacity))


func _draw_ribs() -> void:
	var wash: Color = WASH.get(_chapter, Color.WHITE)
	for pos in _arches:
		var intensity := 0.38 if _chapter in [1, 6] else 0.21
		_ribs.draw_texture_rect(HALO, Rect2(pos + Vector2(-84, -20), Vector2(424, 490)),
			false, Color(wash, intensity))
		_ribs.draw_texture(VAULT, pos, Color(Color.WHITE.lerp(wash, 0.37), 0.86))
