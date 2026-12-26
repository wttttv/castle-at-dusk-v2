extends "res://scripts/melee_enemy.gd"

signal slain

const Projectile := preload("res://scripts/fireball.gd")
const ORB := preload("res://scenes/enemies/fireball.tscn")
const HALO := preload("res://assets/game/dusk/halo.png")
const COG := preload("res://assets/game/dusk/cogs.png")
const NAMES := ["Шиповник", "Звездочёт", "Воронья королева"]
const AURAS := [Color("fc4d6e"), Color("ffae55"), Color("88abf8")]
enum Move { REST, AIM, RELEASE, MIGRATE, FALL }

var realm := 12
var active := false
var guard_up := true
var move := Move.REST
var floor_y := 0.0
var _left := 0.0
var _right := 0.0
var _turn := 0
var _duration := 0.0
var _from: Vector2
var _to: Vector2
var _aim_x := 0.0
var _sweep := 1
var _struck := false
var _glint := 0.0
var _orb_pending := false
var _echo := false
var _last_dive := -1.0


func _ready() -> void:
	max_health = [340, 380, 420][realm - 12]
	health = max_health
	_sprite.frame_coords = Vector2i(0, realm - 12)


func awaken(entry: Vector2, edge: float) -> void:
	floor_y = entry.y
	_left = entry.x + 10
	_right = edge
	active = true
	_rest()


func is_drainable() -> bool:
	return false


func can_receive_ward() -> bool:
	return false


func take_damage(amount: int, method := "") -> bool:
	if not active or amount <= 0 or health == 0:
		return false
	if guard_up and method != "reflection":
		if _glint == 0:
			_audio.play_at(global_position, Sound.BLADE_CLASH, -18)
			_glint = 0.18
		return false
	health = maxi(0, health - amount)
	_hit_reaction.begin(signf(position.x - _player.position.x))
	_audio.play_armor_hit(global_position)
	if health == 0:
		active = false
		move = Move.FALL
		_defeat(method)
		_audio.play_at(global_position, Sound.WARD_BREAK, -11, 0.76)
		for child in get_tree().current_scene.get_children():
			if child is Projectile:
				child.queue_free()
		slain.emit()
	return true


func title() -> String:
	return NAMES[realm - 12]


func hint() -> String:
	if move == Move.REST:
		if absf(_player.position.x - position.x) > 280:
			return "Хранитель справа" if position.x > _player.position.x else "Хранитель слева"
		return "Бейте, пока корона открыта"
	if move == Move.MIGRATE:
		return "Следите за светом короны"
	if _echo:
		return "Пикирование повторится! Смените место"
	match realm:
		12: return "Прыгните над шипами или покиньте отмеченную зону"
		13: return "Присядьте под шестернёй и огнём"
		_: return "Уйдите от метки до пикирования"


func _physics_process(delta: float) -> void:
	_animation_time += delta
	_glint = maxf(0, _glint - delta)
	_elapsed += delta
	if health == 0:
		_sprite.self_modulate.a = 1 - smoothstep(0, 0.75, _elapsed)
		_sprite.position.y -= delta * 21
		if _elapsed > 0.76:
			queue_free()
		queue_redraw()
		return
	if active and _player_available():
		match move:
			Move.REST:
				if _elapsed >= _duration:
					_aim()
			Move.AIM:
				if _orb_pending and _elapsed >= 0.53:
					_fire_orb()
				if realm == 14:
					position.y = floor_y - smoothstep(0, 0.7, _elapsed) * 114
				if _elapsed >= _duration:
					_release()
			Move.RELEASE:
				_attack()
				if _elapsed >= _duration:
					if realm == 14 and health * 2 <= max_health and not _echo:
						_aim(true)
					else:
						_migrate()
			Move.MIGRATE:
				var t := smoothstep(0, _duration, _elapsed)
				position = _from.lerp(_to, t)
				if realm == 12:
					_sprite.scale.y = maxf(0.06, absf(1 - t * 2))
					_sprite_anchor.y = -72 * _sprite.scale.y
				else:
					position.y -= sin(t * PI) * (76 if realm == 14 else 26)
				if _elapsed >= _duration:
					_rest()
	var speed := 13 if realm == 14 and guard_up else 8
	_sprite.frame_coords = Vector2i(floori(_animation_time * speed) % 8, realm - 12)
	_hit_reaction.draw_pose(_sprite, _sprite_anchor, delta)
	_sprite.modulate = Color("b0b3e4") if guard_up else Color.WHITE
	queue_redraw()


func _rest() -> void:
	move = Move.REST
	_elapsed = 0
	_duration = 3.38 if _turn == 0 else 3.05
	guard_up = false
	_audio.play_at(position, Sound.WARD_BREAK, -22, 1.07)


func _aim(echo := false) -> void:
	_echo = echo
	if not echo:
		_turn += 1
	move = Move.AIM
	_elapsed = 0
	_duration = 1.15 if health > max_health / 2 else 0.90
	guard_up = true
	_aim_x = clampf(_player.position.x, _left + 30, _right - 30)
	_sweep = 1 if _turn % 2 else -1
	_audio.play_at(position, Sound.KINDLE, -15, 0.88)
	_orb_pending = realm == 13
	if realm == 14:
		_last_dive = position.x if echo else -1.0


func _fire_orb() -> void:
	_orb_pending = false
	var orb := ORB.instantiate() as CharacterBody2D
	orb.position = position - Vector2(0, 41)
	orb.velocity.x = -210 if _player.position.x <= position.x else 210
	orb.rotation = orb.velocity.angle()
	orb.set("damage", 9)
	get_tree().current_scene.add_child(orb)
	_audio.play_at(position, Sound.FIREBALL, -18)


func _release() -> void:
	move = Move.RELEASE
	_struck = false
	_elapsed = 0
	_from = position
	_duration = [0.65, 2.16, 0.52][realm - 12]
	_audio.play_at(_player.position, Sound.HEAVY_SWING, -16)


func gear_x() -> float:
	var t := minf(1, _elapsed / _duration) if move == Move.RELEASE else 0.0
	return lerpf(_left, _right, t if _sweep > 0 else 1 - t)


func _roots() -> Array[float]:
	var roots: Array[float] = [_aim_x]
	if health * 2 <= max_health:
		for side in [-1, 1]:
			var x: float = _aim_x + side * 144
			if x > _left and x < _right:
				roots.append(x)
	return roots


func _attack() -> void:
	var p := _player.position
	var hit := false
	match realm:
		12:
			if floor_y - p.y < 35 and _elapsed < 0.24:
				for x in _roots():
					if absf(x - p.x) < 52:
						hit = true
		13:
			hit = absf(gear_x() - p.x) < 25 and not _player.crouching and floor_y - p.y < 50
		14:
			position = _from.lerp(Vector2(_aim_x, floor_y), minf(1, _elapsed / 0.4))
			hit = _elapsed >= 0.31 and absf(_aim_x - p.x) < 59 and floor_y - p.y < 46
	if hit and not _struck:
		_struck = true
		_player.receive_hit(attack_damage, signf(p.x - position.x))


func _migrate() -> void:
	_from = position
	move = Move.MIGRATE
	_elapsed = 0.0
	_duration = 0.78
	var fraction: float = [0.22, 0.79, 0.47, 0.84][(_turn - 1) % 4]
	_to = Vector2(lerpf(_left, _right, fraction), floor_y)
	_audio.play_at(position, Sound.DASH, -17, 0.77)


func _draw() -> void:
	var tint: Color = AURAS[realm - 12]
	if health <= 0:
		var u := minf(1, _elapsed / 0.76)
		var center := Vector2(0, -117).lerp(to_local(_player.global_position) + Vector2.UP * 36, smoothstep(0.23, 1, u))
		center.y -= sin(u * PI) * 51
		draw_texture_rect(HALO, Rect2(center - Vector2.ONE * 54, Vector2.ONE * 108), false, Color(tint, 0.83))
		for y in range(-10, 11):
			var half := 6 - int(absf(y) * 0.53)
			draw_rect(Rect2(center.round() + Vector2(-half, y), Vector2(half * 2, 1)), Color("ffedac"))
			draw_rect(Rect2(center.round() + Vector2(-half + 1, y), Vector2(half, 1)), tint)
		return
	draw_texture_rect(HALO, Rect2(-122, -189, 244, 244), false, Color(tint, 0.40 + _glint * 2))
	var lift := floor_y - position.y if active else 0.0
	draw_set_transform(Vector2(0, lift))
	Flash.shadow(self, roundi(44 - clampf(lift * 0.14, 0, 20)))
	draw_set_transform(Vector2.ZERO)
	if not active:
		return
	if guard_up:
		for j in 35:
			var a := j * TAU / 35 + _animation_time
			var dot := Vector2(70 * cos(a), 68 * sin(a) - 70)
			draw_rect(Rect2(dot.round(), Vector2(3, 3)), Color("95c8fd") if j % 3 else Color.WHITE)
	if move == Move.MIGRATE:
		var where := _to - position
		draw_texture_rect(HALO, Rect2(where - Vector2(94, 146), Vector2(188, 206)), false, Color(tint, 0.83))
		for i in 12:
			var star := where + Vector2(44 * cos(i * PI / 6), -fposmod(_elapsed * 126 + i * 23, 125))
			draw_rect(Rect2(star.round(), Vector2(2, 5)), Color("ffe292"))
	if move in [Move.REST, Move.MIGRATE]:
		return
	var t := minf(1, _elapsed / _duration)
	var warning := move == Move.AIM
	var y := floor_y - position.y
	if realm == 13:
		var at := Vector2(gear_x() - position.x, y - 43)
		if _orb_pending:
			draw_circle(Vector2(0, -41), 4 + 17 * _elapsed, Color("fff7a2"))
		draw_dashed_line(Vector2(_left - position.x, at.y), Vector2(_right - position.x, at.y),
			Color(tint, 0.53), 1, 6)
		var frame := floori(_animation_time * 23) % 8
		draw_texture_rect_region(COG, Rect2(at - Vector2.ONE * 17, Vector2.ONE * 34), Rect2(frame * 64, 0, 64, 64))
		return
	if realm == 14 and _last_dive >= 0:
		for i in 8:
			var trail := Vector2(_last_dive - position.x + (i % 2 * 2 - 1) * (i * 6 + 14), y - fposmod(_elapsed * 75 + i * 31, 78))
			draw_line(trail, trail + Vector2(4, -10), Color("afbff4a0"), 2)
	for x in _roots() if realm == 12 else [_aim_x]:
		var origin := Vector2(float(x) - position.x, y)
		var radius := 52 if realm == 12 else 59
		var height := 48 if realm == 12 else 106
		draw_rect(Rect2(origin - Vector2(radius, height), Vector2(radius * 2, height)), Color(tint, 0.24))
		for s in [-1, 1]:
			var h := (1 - t) * radius if warning else 0.0
			draw_rect(Rect2(origin + Vector2(h * s, -height), Vector2(2, height)), Color("ffd597"))
		if realm == 12:
			for i in 9:
				var tip := origin + Vector2(-48 + 12 * i, 0)
				var rise := 3 + t * 5 if warning else 46.0 * (1.0 - smoothstep(0.32, 0.96, t))
				draw_line(tip, tip + Vector2(4, -rise), Color("df194d"), 7)
				draw_line(tip, tip + Vector2(4, -rise), Color("ffce93"), 2)
