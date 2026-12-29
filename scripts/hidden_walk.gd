extends Node2D

## Four optional shortcuts. Each list describes the actual traversable edges,
## in order from the mechanism. Opening a route never locks the lower path.
const WalkArt := preload("res://scripts/walk_art.gd")
const Ornament := preload("res://scripts/wing_ornament.gd")
const Cup := preload("res://scenes/props/blood_chalice.tscn")
const Audio := preload("res://scripts/castle_audio.gd")
const Flash := preload("res://scripts/combat_flash.gd")
const ROUTES := {
	6: [Vector3(757,350,146), Vector3(962,298,180), Vector3(1202,254,182),
		Vector3(1445,289,204), Vector3(1707,327,164), Vector3(1936,379,166)],
	7: [Vector3(1064,1015,112), Vector3(1232,958,116), Vector3(1412,905,182),
		Vector3(1656,862,118), Vector3(1838,809,230)],
	8: [Vector3(1400,310,161), Vector3(1623,255,170), Vector3(1856,216,268),
		Vector3(2190,290,165)],
	15: [Vector3(1759,1136,96), Vector3(1882,1067,152), Vector3(1844,997,71)],
}
const DEVICES := {6: Vector2(684,333), 8: Vector2(1310,386)}
const CUPS := {6: Vector2(1314,254), 7: Vector2(1954,809), 8: Vector2(1993,216)}
const JET := Vector2(1350, 438)
const RISE := 0.39
const DELAY := 0.12
const THICKNESS := 10.0

var chapter := 0
var edges: Array = []
var pin: Vector2
var bell: Ornament
var opened := false
var clock := 0.0
var slides: Array[float] = []
var _shapes: Array[CollisionShape2D] = []
var _time := 0.0
var _presented := false
var _last_frame := -1
@onready var _room := get_parent()
@onready var _sound: Audio = get_node("/root/CastleAudio")
@onready var _save := get_node("/root/CastleSave")


func _ready() -> void:
	chapter = _room.chapter
	edges = ROUTES[chapter]
	z_index = 1
	if chapter in DEVICES:
		pin = DEVICES[chapter]
		add_to_group(&"suspended")
	else:
		# Use the moving clapper's existing hit test, so every audible hit
		# on this bell works even when it is on its return swing.
		for item in _room.get_node("Decor").get_children():
			if item is Ornament and item.kind == Ornament.Kind.BELL and item.opens_walk:
				bell = item
				break
		if not bell:
			push_error("Missing bell for shortcut in chapter %d" % chapter)
			queue_free()
			return
		pin = bell.position + Vector2.DOWN * 43
		bell.rung.connect(open, CONNECT_ONE_SHOT)
	for step: Vector3 in edges:
		var body := StaticBody2D.new()
		body.position = Vector2(step.x, step.y)
		body.collision_mask = 0
		var collider := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(step.z, THICKNESS)
		collider.shape = rect
		collider.position = rect.size * 0.5
		collider.one_way_collision = true
		collider.one_way_collision_margin = 3
		collider.disabled = chapter != 8
		body.add_child(collider)
		add_child(body)
		_shapes.append(collider)
		slides.append(1.0 if chapter == 8 else 0.0)


func on_sword(at: Vector2, _facing: int, _swing: int) -> void:
	var off := at - pin
	if not opened and absf(off.x) < 48 and absf(off.y) < 44:
		open()


func open() -> void:
	if opened:
		return
	opened = true
	var accent := Color("71e4ff") if chapter == 8 else Color("ffce72")
	Flash.burst(self, pin, accent)
	if chapter in DEVICES:
		_sound.play_at(pin, Audio.WATER if chapter == 8 else Audio.CHAINS, -12, 0.94)
	# Defer additions: the activation can occur in an actor's sword query.
	if chapter == 8:
		_present_cup.call_deferred()
	queue_redraw()


func _present_cup() -> void:
	if _presented or chapter not in CUPS:
		return
	_presented = true
	var cup := Cup.instantiate() as Sprite2D
	cup.name = "BalconyChalice"
	cup.position = CUPS[chapter]
	_room.add_child(cup)
	Flash.burst(self, cup.position - Vector2(0, 20), Color("ff9966"))


func _physics_process(delta: float) -> void:
	if _room.finished or _room._changing_scene:
		return
	var motion: bool = _save.settings.motion
	if motion:
		clock += delta
	else:
		clock = 0.0
	if opened:
		_time += delta
		if chapter == 8:
			var offset: Vector2 = _room.player.position - JET
			_room.player.in_updraft = absf(offset.x) <= 68 and offset.y > -26 and offset.y <= 8
		elif slides.back() < 1:
			for i in edges.size():
				if slides[i] >= 1:
					continue
				var age := _time - i * DELAY
				slides[i] = smoothstep(0, RISE, age) if motion else 1.0
				if slides[i] >= 1:
					_shapes[i].set_deferred("disabled", false)
					var p: Vector3 = edges[i]
					if motion:
						_sound.play_at(Vector2(p.x, p.y), Audio.RATCHET, -20, 0.8 + 0.07 * i)
					if chapter in CUPS and CUPS[chapter].y == p.y:
						_present_cup.call_deferred()
			queue_redraw()
	if DisplayServer.get_name() == "headless":
		return
	var frame := floori(clock * 24)
	if frame != _last_frame:
		_last_frame = frame
		if _room.player.position.x < edges.back().x + 720:
			queue_redraw()


func _draw() -> void:
	for i in edges.size():
		var extent: Vector3 = edges[i]
		var at := Vector2(extent.x, extent.y)
		var width := roundi(extent.z)
		if chapter == 8:
			WalkArt.aqueduct(self, at, width, i, opened, clock)
		else:
			WalkArt.ledge(self, at, width, chapter, slides[i])
	if bell:
		if not opened:
			WalkArt.bell_seal(self, bell.position, clock)
	else:
		WalkArt.winch(self, pin, chapter == 8, _time, clock)
	if chapter == 8 and opened:
		WalkArt.fountain(self, JET, clock)
