extends Node2D

## A rooftop shortcut which starts when the vampire boards, not when he walks below.
## This moving deck is separate from the stone used for fall recovery and enemy AI.
const Audio := preload("res://scripts/castle_audio.gd")
const SHEET := preload("res://assets/game/dusk/sky_ferry.png")
const HALO := preload("res://assets/game/dusk/halo.png")
const LAYER := 16
const WEST := Vector2(1242, 349)
const EAST := Vector2(2320, 349)
const LEFT_POST := Vector2(1164, 416)
const RIGHT_POST := Vector2(2486, 458)
const TRIP := 4.7
const DEPART := 0.30
const RETURN := 0.85
const DECK_WIDTH := 148
enum State { READY, ACROSS, DOCKED, BACK }
var state := State.READY
var time := 0.0
var _angle := 0.0
var deck: AnimatableBody2D
@onready var _sound: Audio = get_node("/root/CastleAudio")
@onready var _save := get_node("/root/CastleSave")
@onready var _hero: CharacterBody2D = $"../Vampire"


func _ready() -> void:
	deck = AnimatableBody2D.new()
	deck.name = "Car"
	deck.collision_layer = LAYER
	deck.collision_mask = 0
	deck.position = WEST
	var shape := CollisionShape2D.new()
	var slab := RectangleShape2D.new()
	slab.size = Vector2(DECK_WIDTH, 12)
	shape.shape = slab
	shape.one_way_collision = true
	shape.one_way_collision_margin = 3
	shape.position = Vector2(0, 6)
	deck.add_child(shape)
	add_child(deck)
	deck.draw.connect(_draw_car)
	_hero.collision_mask |= LAYER
	_hero.platform_floor_layers |= LAYER
	_hero.platform_on_leave = CharacterBody2D.PLATFORM_ON_LEAVE_DO_NOTHING


func aboard() -> bool:
	if not _hero.is_on_floor():
		return false
	for i in _hero.get_slide_collision_count():
		var contact := _hero.get_slide_collision(i)
		if contact.get_collider() == deck and contact.get_normal().y < -0.75:
			return true
	return false


func _change(next: State, pitch: float) -> void:
	state = next
	time = 0.0
	_sound.play_at(deck.position, Audio.RATCHET, -16, pitch)
	deck.queue_redraw()


func _physics_process(delta: float) -> void:
	time += delta
	match state:
		State.READY:
			if not aboard():
				time = 0.0
			elif time >= DEPART:
				_change(State.ACROSS, 0.73)
		State.DOCKED:
			if aboard():
				time = 0.0
			elif time >= RETURN:
				_change(State.BACK, 1.07)
		_:
			# Traverse with a short ease at each station. Essential motion remains
			# when decorative particles and rotating spokes are switched off.
			var back := state == State.BACK
			var u := minf(1, time / (TRIP * (0.76 if back else 1.0)))
			var t := u * 0.56 + smoothstep(0, 1, u) * 0.44
			var at := WEST.lerp(EAST, 1.0 - t if back else t)
			deck.position = at
			if u >= 1:
				_change(State.READY if back else State.DOCKED, 0.64)
			if _save.settings.motion:
				_angle = (at.x - WEST.x) / 2.0
				deck.queue_redraw()


func _draw() -> void:
	for y in [199, 243]:
		draw_rect(Rect2(LEFT_POST.x, y - 2, RIGHT_POST.x - LEFT_POST.x, 6), Color("120e20"))
		draw_rect(Rect2(LEFT_POST.x, y - 1, RIGHT_POST.x - LEFT_POST.x, 2), Color("735362"))
		for i in range(int(LEFT_POST.x), int(RIGHT_POST.x), 8):
			draw_rect(Rect2(i, y - 1, 3, 1), Color("d29457"))
	for post in [LEFT_POST, RIGHT_POST]:
		var start := Vector2(post.x - 48, 175)
		var upper := Vector2(96, post.y - 175 - 109)
		draw_texture_rect_region(SHEET, Rect2(start, upper), Rect2(Vector2.ZERO, upper), Color("b8a5ae"))
		draw_texture_rect_region(SHEET, Rect2(start.x, post.y - 109, 96, 109), Rect2(0, 203, 96, 109), Color("b8a5ae"))


func _draw_car() -> void:
	var cell := posmod(floori(_angle), 8) if _save.settings.motion else 0
	var tile := Vector2(113 + (cell % 4) * 44, 189 + floori(cell / 4.0) * 44)
	for x in [-40, 40]:
		deck.draw_texture_rect_region(SHEET, Rect2(x - 22, -144, 44, 44), Rect2(tile, Vector2(44, 44)))
	var bounds := Rect2(-80, -144, 160, 176)
	if state == State.BACK:
		bounds.size.x *= -1
	deck.draw_texture_rect_region(SHEET, bounds, Rect2(112, 0, 160, 176))
	var tint := Color("78ffff59") if state == State.READY else Color("feb2635d")
	deck.draw_texture_rect(HALO, Rect2(-37, -139, 74, 74), false, tint)
