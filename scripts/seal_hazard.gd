extends Node2D

## The marks live in the room. A blade, wave or column checks its actual footprint.
const Player := preload("res://scripts/player.gd")
const Sound := preload("res://scripts/castle_audio.gd")
const ORB := preload("res://scenes/enemies/fireball.tscn")
const PYRE := preload("res://assets/game/throne/pyre.png")
const HALO := preload("res://assets/game/dusk/halo.png")
const ICE := Color("71eaff")
const GOLD := Color("ffcd73")
const PERIOD := {"fire": 3.9, "tide": 4.1, "blade": 4.35, "storm": 3.0, "orb": 4.5}
const TELL := 1.15
const TRAVEL := 1.7

var kind := ""
var time := 0.0
var side := 1
var target := 0.0
var span := 0.0
var cycle := 0
var _width := 0.0
var _hero: Player
var _hit := false
var _cast := false
@onready var _audio := get_node("/root/CastleAudio") as Sound


func setup(hero: Player, effect: String, half_width: float, chapter: int) -> void:
	_hero = hero
	kind = effect
	_width = half_width
	span = PERIOD[kind] - maxf(0, chapter - 8) * 0.11
	z_index = 3
	material = CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_reset()


func _reset() -> void:
	_hit = false
	_cast = false
	side *= -1
	cycle += 1
	time = 0.0
	target = clampf(to_local(_hero.global_position).x, -_width + 26, _width - 26)
	_audio.play_at(global_position, Sound.KINDLE, -23, 0.85 if kind == "fire" else 1.13)


func stop() -> void:
	set_physics_process(false)
	queue_free()


func front() -> float:
	var t := clampf((time - TELL) / TRAVEL, 0, 1)
	return side * (_width + 22) * (1.0 - t * 2.0)


func water_height() -> float:
	return 40 * smoothstep(0.0, TELL + 0.3, time) * (1.0 - smoothstep(2.65, 3.42, time))


func _physics_process(delta: float) -> void:
	if _hero.health <= 0:
		return
	time += delta
	if time >= span:
		_reset()
	elif time >= TELL:
		if not _cast:
			_cast = true
			_release()
		if not _hit and _hero._dash_time < 0 and _in_danger():
			_hit = true
			_hero.receive_hit(9, -side)
	queue_redraw()


func _release() -> void:
	if kind == "orb":
		var ball := ORB.instantiate()
		add_child(ball)
		ball.position = Vector2(side * (_width + 9), -41)
		ball.velocity = Vector2(-side * 206, 0)
		ball.rotation = ball.velocity.angle()
		ball.damage = 10
	var cue := Sound.FIRE_HIT
	if kind == "blade":
		cue = Sound.HEAVY_SWING
	elif kind == "orb":
		cue = Sound.FIREBALL
	elif kind == "tide":
		cue = Sound.WATER
	_audio.play_at(global_position, cue, -19)


func _in_danger() -> bool:
	var pos := to_local(_hero.global_position)
	match kind:
		"fire":
			return time < TELL + TRAVEL and absf(pos.x - front()) < 23 and pos.y > -21
		"blade":
			return time < TELL + TRAVEL and absf(pos.x - front()) < 20 and pos.y > -42 and not _hero.crouching
		"tide":
			return time < 2.72 and pos.y > -water_height() + 6
		"storm":
			return absf(pos.x - target) < 43 and time < TELL + 0.17
	return false


func _draw() -> void:
	var x := roundf(front())
	var t := minf(1, time / TELL)
	var active := time >= TELL
	if kind == "storm":
		_bolt(t, active)
		return
	if kind == "tide":
		_tide()
		return
	if time > TELL + TRAVEL:
		return
	var y := -13 if kind == "fire" else -41
	if not active:
		var color := GOLD if kind != "blade" else ICE
		draw_dashed_line(Vector2(-_width, y), Vector2(_width, y), Color(color, t * 0.49), 1.0, 5)
		for j in 3:
			var p := Vector2(side * (_width - 6 - j * 11 - fmod(t * 40, 11)), y)
			draw_line(p + Vector2(side * 5, -6), p, color, 2)
			draw_line(p + Vector2(side * 5, 6), p, color, 2)
		draw_texture_rect(HALO, Rect2(side * _width - 60, y - 60, 120, 120), false, Color(color, 0.65))
		return
	if kind == "fire":
		draw_texture_rect(HALO, Rect2(x - 72, -79, 144, 130), false, Color("f3341970"))
		for i in 3:
			var a := x + side * (i * 11 - 7)
			var h := 34 - 6 * i
			var frame := 1 + (floori(time * 16) + i) % 4
			draw_texture_rect_region(PYRE, Rect2(a - 13, -h, 26, h), Rect2(28 * frame, 0, 28, 32))
	elif kind == "blade":
		var at := Vector2(x, y)
		draw_line(at, at + Vector2(side * 42, 0), Color("69bbff70"), 4)
		for i in 4:
			var dir := Vector2.from_angle(PI * i / 2 + time * 14)
			var points := PackedVector2Array([at, at + (dir * 13).round(),
				at + (dir * 7 + dir.orthogonal() * 4).round()])
			draw_colored_polygon(points, Color.WHITE if i % 2 else ICE)
		draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), GOLD)


func _tide() -> void:
	var h := water_height()
	if h < 1:
		return
	var width := int(_width) + 10
	for x in range(-width, width, 4):
		var height := maxf(1, roundf(h + sin(time * 6 + x * 0.12) * 3))
		draw_rect(Rect2(x, -height, 4, height), Color("1e9aca75"))
		draw_rect(Rect2(x, -height, 4, 2), ICE)
		if x % 20 == 0:
			var y := fposmod(time * 21 + x * 0.98, 36)
			draw_rect(Rect2(x, -y, 2, 2), Color(ICE, 0.66))


func _bolt(t: float, active: bool) -> void:
	if time > TELL + 0.32:
		return
	var x := roundf(target)
	draw_rect(Rect2(x - 43, -207, 86, 207), Color(0.96, 0.17, 0.28, 0.10 + t * 0.19))
	draw_rect(Rect2(x - 43, -4, 86, 4), Color("f6523d"))
	for s in [-1, 1]:
		var d: float = x + s * (1.0 - t) * 42
		draw_rect(Rect2(roundf(d), -209, 2, 208), Color(GOLD, 0.7))
	if not active:
		return
	var last := Vector2(x, 0)
	for j in range(1, 14):
		var next := Vector2(x + posmod(j * 41 + floori(time * 13) * 13, 26) - 13, -j * 18)
		draw_line(last, next, Color("9985ff82"), 14)
		draw_line(last, next, Color("eeffff"), 4)
		last = next
