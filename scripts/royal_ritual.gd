extends Node2D

## The ritual is in world space. Telegraph, collision and rendering all use
## the ground profile sampled from the actual staircase when the duel begins.
const Player := preload("res://scripts/player.gd")
const Sound := preload("res://scripts/castle_audio.gd")
const Flash := preload("res://scripts/combat_flash.gd")
const PYRE := preload("res://assets/game/throne/pyre.png")
const SPELLS := preload("res://assets/game/dusk/royal_spells.png")
const HALO := preload("res://assets/game/dusk/halo.png")
const EDGE := Color("ff665b")
const BLUE := Color("78edff")
const GOLD := Color("ffda85")
const LEFT := 1474.0
const RIGHT := 2430.0
const RADIUS := 42.0
const BLADE_TIME := 1.94
const GAP := 6.0
const BEHIND_ACTORS := 3

enum Spell { NONE, FIRE, LOW, HIGH, SPEARS }

var kind := Spell.NONE
var elapsed := 0.0
var warning := 0.0
var span := 0.0
var direction := 1
var marks: Array[Vector2] = []
var returned := false
var _regent: CharacterBody2D
var _return_from := Vector2.ZERO
var _return_time := 0.0
var _return_span := 0.0
var _already_hit := false
var _height := PackedFloat32Array()
var _player: Player
var _damage := 0
var _sound: Sound


func prepare(hero: Player, boss: CharacterBody2D) -> void:
	_regent = boss
	_player = hero
	_sound = get_node("/root/CastleAudio")
	z_index = BEHIND_ACTORS
	var first := LEFT - 100
	for i in ceili((RIGHT - LEFT + 200) / GAP) + 2:
		var x := first + i * GAP
		var hit: Dictionary = boss._terrain_ray(Vector2(x, 280), Vector2(x, 600))
		_height.append(hit.get("position", Vector2(x, 398)).y)


func surface(x: float) -> Vector2:
	var sample := clampf((x - LEFT + 100) / GAP, 0, _height.size() - 2)
	var index := floori(sample)
	return Vector2(x, lerpf(_height[index], _height[index + 1], sample - index))


func start(spell: Spell, phase: int, damage: int) -> void:
	kind = spell
	z_index = BEHIND_ACTORS
	elapsed = 0.0
	returned = false
	_already_hit = false
	_damage = damage
	warning = 1.0 if phase == 1 else 0.88 if phase == 2 else 0.79
	span = BLADE_TIME if is_blade() else 0.55
	direction = 1 if _player.position.x > (LEFT + RIGHT) * 0.5 else -1
	marks.clear()
	if not is_blade():
		marks.append(surface(_player.position.x))
		if phase > 1:
			var gap := 168 if kind == Spell.SPEARS else 143
			for side in [-1, 1]:
				var x: float = _player.position.x + gap * side
				if x >= LEFT - 10 and x <= RIGHT + 10:
					marks.append(surface(x))
		_sound.play_at(marks[0], Sound.KINDLE, -14, 0.86)
	else:
		_sound.play_at(_player.position, Sound.BLADE_CLASH, -18, 0.83 if kind == Spell.LOW else 1.17)
	queue_redraw()


func stop() -> void:
	z_index = BEHIND_ACTORS
	kind = Spell.NONE
	marks.clear()
	queue_redraw()


func is_blade() -> bool:
	return kind in [Spell.LOW, Spell.HIGH]


func _flight(t: float) -> Vector2:
	var target := _regent.global_position + Vector2.UP * 65
	# A point-blank reflection needs room to turn. Bow out past the
	# silhouettes before curving back to the breastplate.
	var near := 1.0 - smoothstep(44, 165, absf(_return_from.x - target.x))
	var side := 1 if _return_from.x >= target.x else -1
	var bend := Vector2(side * 57 * near, -41 - 49 * near)
	return _return_from.lerp(target, t) + bend * (4 * t * (1.0 - t))


func blade_position() -> Vector2:
	if returned:
		return _flight(clampf(_return_time / _return_span, 0, 1))
	var t := clampf((elapsed - warning) / span, 0, 1)
	var x := lerpf(LEFT, RIGHT, t if direction == 1 else 1.0 - t)
	return surface(x) + Vector2.UP * (44 if kind == Spell.HIGH else 17)


func hint() -> String:
	var reflect := " или отразите его" if is_instance_valid(_player) and _player.rank(Player.Blood.PARRY) >= 2 else ""
	match kind:
		Spell.LOW: return "Прыгните над красным лезвием" + reflect
		Spell.HIGH: return "Присядьте под синим лезвием" + reflect
		Spell.SPEARS: return "Встаньте между клинками до их падения"
		Spell.FIRE: return "Уходите от огня или прыгайте перед вспышкой"
	return ""


## A parried blade stays live until it reaches the regent. Only its arrival deals damage.
func advance(delta: float) -> bool:
	elapsed += delta
	queue_redraw()
	var t := elapsed - warning
	if t < 0:
		return false
	if t < delta:
		_sound.play_at(_player.position, Sound.HEAVY_SWING if is_blade() else Sound.FIRE_HIT, -14)
	if not _already_hit:
		if is_blade():
			_meet_blade()
		elif t >= 0.08 and t <= 0.29:
			_meet_marks()
	if returned:
		_return_time += delta
		if _return_time < _return_span:
			return false
	if t >= span or returned:
		stop()
		return true
	return false


func _meet_blade() -> void:
	var blade := blade_position()
	var dx := blade.x - _player.position.x
	if absf(dx) > 24:
		return
	var jump := surface(_player.position.x).y - _player.position.y
	if kind == Spell.HIGH and (_player.crouching or jump > 57):
		return
	if kind == Spell.LOW and jump > 35:
		return
	_already_hit = true
	if _player.can_parry(blade.x, true):
		_player.parry(true)
		z_index = maxi(_player.z_index, _regent.z_index) + 1
		_return_from = blade
		_return_time = 0.0
		_return_span = clampf(blade.distance_to(_regent.global_position) / 860, 0.38, 0.59)
		returned = true
		_sound.play_at(blade, Sound.RICOCHET, -20)
		Flash.burst(_player, Vector2.UP * 30, BLUE)
	else:
		_player.receive_hit(_damage, direction)


func _meet_marks() -> void:
	var x := _player.position.x
	if kind == Spell.FIRE and surface(x).y - _player.position.y > 44:
		return
	for point in marks:
		if absf(x - point.x) <= RADIUS:
			_already_hit = true
			_player.receive_hit(_damage, signf(x - point.x))
			return


func _draw() -> void:
	if kind == Spell.NONE:
		return
	if is_blade():
		_draw_blade()
	else:
		for point in marks:
			_draw_mark(point)


func _draw_return() -> void:
	var now := minf(1, _return_time / _return_span)
	var frame := posmod(floori(_return_time * -35) * direction, 8)
	var center := _flight(now).round()
	for i in range(7, 0, -1):
		var t := now - i * 0.033
		if t < 0:
			continue
		var point := _flight(t).round()
		draw_line(point, _flight(t + 0.034).round(), Color(BLUE, (8 - i) * 0.066), 16 - i * 2)
		draw_line(point, _flight(t + 0.034).round(), Color(GOLD, (8 - i) * 0.13), 3)
		var spark := point + Vector2(sin(t * 43) * 7, cos(t * 28) * 11)
		draw_rect(Rect2(spark.round(), Vector2(2, 2)), GOLD)
	draw_texture_rect(HALO, Rect2(center - Vector2.ONE * 60, Vector2.ONE * 120), false, GOLD)
	draw_texture_rect_region(SPELLS, Rect2(center - Vector2.ONE * 24, Vector2.ONE * 48),
		Rect2(frame * 64, 64, 64, 64))
	draw_arc(center, 20, -now * 14, -now * 14 + 4.3, 18, GOLD, 2)


func _draw_blade() -> void:
	if returned:
		_draw_return()
		return
	var high := kind == Spell.HIGH
	var tint := BLUE if high else EDGE
	var altitude := 44 if high else 17
	var center := blade_position()
	var front := -get_viewport().get_canvas_transform().origin
	var start := maxi(0, floori((front.x - LEFT - 24) / GAP))
	var end := mini(ceili((RIGHT - LEFT) / GAP), start + 140)
	var telegraph := elapsed < warning
	var opacity := 0.55 if telegraph else 0.25
	for i in range(start, end):
		var x := LEFT + i * GAP
		if (x - center.x) * direction < -6:
			continue
		var point := surface(x).round() - Vector2(0, altitude)
		if posmod(i - floori(elapsed * direction * 13), 16) == 0:
			for s in [-1, 1]:
				draw_line(point + Vector2(4 * direction, 0), point + Vector2(-4 * direction, s * 5), tint, 2)
		elif i % 2:
			draw_rect(Rect2(point, Vector2(6, 2)), Color(tint, opacity))
	if not telegraph:
		for i in range(1, 7):
			var tail := surface(center.x - 8 * direction * i) - Vector2(0, altitude)
			draw_circle(tail, 15 - i * 2, Color(tint, 0.56 - 0.08 * i))
	draw_texture_rect(HALO, Rect2(center - Vector2.ONE * 52, Vector2.ONE * 104), false, Color(tint, 0.87))
	var frame := posmod(floori(elapsed * 26) * direction, 8)
	draw_texture_rect_region(SPELLS, Rect2(center.round() - Vector2.ONE * 24, Vector2.ONE * 48),
		Rect2(frame * 64, 64 if high else 0, 64, 64))


func _draw_mark(point: Vector2) -> void:
	var t := elapsed - warning
	var fire := kind == Spell.FIRE
	if t < 0:
		var progress := elapsed / warning
		var tint := EDGE if fire else BLUE
		for i in 14:
			var at := surface(point.x - 39 + 6 * i).round()
			draw_rect(Rect2(at - Vector2(3, 5), Vector2(6, 5)), tint.darkened(0.35))
			if absf(i - 6.5) <= 7 * progress:
				draw_rect(Rect2(at - Vector2(3, 5), Vector2(6, 3)), GOLD)
			if fire:
				var lift := 7 + fposmod(elapsed * 52 + 19 * i, 28.0)
				draw_rect(Rect2(at - Vector2(1, roundf(lift)), Vector2(2, 4)), tint.lightened(0.5))
			elif i in [2, 6, 11]:
				var lift := 15.0 + fposmod(97 - elapsed * 94, 92)
				draw_line(at - Vector2(0, lift), at - Vector2(0, lift + 6), Color(tint, 0.78), 2)
		for s in [-1, 1]:
			var stake := surface(point.x + RADIUS * s).round()
			draw_line(stake, stake - Vector2(0, 13), tint, 2)
	if not fire:
		for i in 3:
			var at := surface(point.x - 27 + 27 * i).round()
			var y := 144 + (i % 2) * 14 + sin(elapsed * 8 + i) * 4
			y = lerpf(y, 22.0, smoothstep(-0.09, 0.10, t))
			var alpha := 1 - smoothstep(0.28, 0.54, t)
			draw_texture_rect_region(SPELLS, Rect2(at - Vector2(32, y + 32), Vector2.ONE * 64),
				Rect2(floori(elapsed * 12) % 8 * 64, 128, 64, 64), Color(Color.WHITE, alpha))
	elif t >= 0:
		var frame := mini(7, floori(t * 8 / span))
		for i in 14:
			var pos := surface(point.x - 39 + 6 * i).round()
			draw_texture_rect_region(PYRE, Rect2(pos - Vector2(3, 56), Vector2(6, 58)),
				Rect2(frame * 28 + i * 2, 0, 2, 32))
