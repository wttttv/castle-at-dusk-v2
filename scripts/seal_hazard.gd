extends Node2D

## The marks live in the room. A blade, wave or column checks its actual footprint.
const Art := preload("res://scripts/attack_art.gd")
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
const WATER_TOP := -544.0
const FALL := 0.46
const FLOW := 1.03

var kind := ""
var time := 0.0
var side := 1
var target := 0.0
var span := 0.0
var cycle := 0
var orb_y := -36.0
var _ledges := false
var _width := 0.0
var _hero: Player
var _hit := false
var _cast := false
@onready var _audio := get_node("/root/CastleAudio") as Sound


func setup(hero: Player, effect: String, half_width: float, chapter: int, ledges := false) -> void:
	_hero = hero
	kind = effect
	_width = half_width
	span = PERIOD[kind] - maxf(0, chapter - 8) * 0.11
	_ledges = ledges
	if kind == "orb" and _ledges:
		span = 3.34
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
	if kind == "tide":
		var lane := _width * 2.0 / 3.0
		target = roundf(target / lane) * lane
	elif kind == "orb" and _ledges:
		# Lock the shot to the occupied tier. When entering from the floor
		# show the first volley at the lit mirror instead of underneath it.
		var feet := to_local(_hero.global_position).y
		if feet > -26:
			feet = to_local(get_parent().target_position()).y + 28
		orb_y = -36.0 - (104 if feet < -78 else 52)
	_audio.play_at(global_position, Sound.KINDLE, -23, 0.85 if kind == "fire" else 1.13)


func stop() -> void:
	set_physics_process(false)
	queue_free()


func front() -> float:
	var t := clampf((time - TELL) / TRAVEL, 0, 1)
	return side * (_width + 22) * (1.0 - t * 2.0)


func waterfall() -> Rect2:
	var elapsed := time - TELL
	var bottom := WATER_TOP * (1.0 - pow(clampf(elapsed / FALL, 0, 1), 2))
	var top := WATER_TOP * (1.0 - pow(clampf((elapsed - FLOW) / FALL, 0, 1), 2))
	var radius := _width / 3.0
	return Rect2(target - radius, top, radius * 2.0, bottom - top)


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
		ball.position = Vector2(side * (_width + 9), orb_y)
		# Shelf lips do not absorb magic in the mirror trial.
		if _ledges:
			ball.set_collision_mask_value(1, false)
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
			var column := waterfall()
			var head := pos.y - (20 if _hero.crouching else 38)
			return column.has_area() and absf(pos.x - target) < column.size.x * 0.5 \
				and head < column.end.y and pos.y >= column.position.y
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
	var y := -13.0 if kind == "fire" else orb_y if kind == "orb" else -41.0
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
	var column := waterfall()
	var radius := column.size.x * 0.5
	if time < TELL:
		Art.mark(self, Vector2(target, 0).round(), radius, ICE, time / TELL)
		for j in 17:
			var x := roundf(target - radius + 3 + fposmod(j * 49.0, radius * 2 - 6))
			var y := roundf(-246 + fposmod(j * 31 + time * 218, 234))
			draw_rect(Rect2(x, y, 2, 7 + j % 3), Color(ICE, 0.76))
			draw_rect(Rect2(x, y + 7, 2, 2), Color("e1fdff"))
		for j in 3:
			var tip := Vector2(target + (j - 1) * 35, -101 + roundf(time * 48))
			draw_line(tip - Vector2(6, 6), tip, ICE, 2)
			draw_line(tip, tip + Vector2(6, -6), ICE, 2)
		return
	if not column.has_area():
		return
	var top := roundf(column.position.y)
	var bottom := roundf(column.end.y)
	var left := roundf(column.position.x)
	var right := roundf(column.end.x)
	draw_rect(Rect2(left, top, right - left, bottom - top), Color("179ddd4c"))
	for j in 24:
		var x := lerpf(left, right - 4, j / 23.0)
		var drift := time * (293 + j % 4 * 53) + j * 257
		var length := 12 + j % 5 * 9
		var color := Color("71eaff8a") if j % 4 else Color("e7fffabc")
		for i in 7:
			var y := WATER_TOP + fposmod(drift + i * 81, 567)
			var start := maxf(top, roundf(y - length))
			var end := minf(bottom, roundf(y))
			if end > start:
				draw_rect(Rect2(roundf(x), start, 1 + j % 3, end - start), color)
		if bottom < 0:
			draw_rect(Rect2(roundf(x), bottom - 4, 5, 2 + j % 3), ICE)
			continue
		var spray := fposmod(time * 3.5 + j * 0.31, 1.0)
		var drop := Vector2(roundf(x + ((j % 2) * 2 - 1) * spray * 6), -roundf(spray * (1 - spray) * (31 + j % 6 * 9)))
		draw_rect(Rect2(drop, Vector2(2, 3)), Color("e9ffff"))
		draw_rect(Rect2(roundf(x) - 1, -3 - j % 4, 7, 4), Color("a6faffc4"))
	for x in [left, right - 2]:
		draw_rect(Rect2(x, top, 2, bottom - top), Color("a1ffffd0"))


func _bolt(t: float, active: bool) -> void:
	if time > TELL + 0.32:
		return
	var x := roundf(target)
	Art.mark(self, Vector2(x, 0), 43, Color("f6523d"), t)
	if not active:
		for i in 7:
			var dx := roundf(sin(i * 5 + time * 14) * (1 - t) * 36)
			var p := Vector2(x + dx, -roundf(fposmod(i * 27 - time * 193, 184)) - 13)
			draw_line(p, p + Vector2(3, -6), ICE, 2)
			draw_line(p + Vector2(3, -6), p + Vector2(-1, -5), Color.WHITE)
		return
	var last := Vector2(x, 0)
	for j in range(1, 14):
		var next := Vector2(x + posmod(j * 41 + floori(time * 13) * 13, 26) - 13, -j * 18)
		draw_line(last, next, Color("9985ff82"), 14)
		draw_line(last, next, Color("eeffff"), 4)
		last = next
