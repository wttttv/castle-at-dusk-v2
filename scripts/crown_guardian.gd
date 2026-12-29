extends "res://scripts/melee_enemy.gd"

signal slain

const Duel := preload("res://scripts/guardian_attack.gd")
const Projectile := preload("res://scripts/fireball.gd")
const ORB := preload("res://scenes/enemies/fireball.tscn")
const Surge := preload("res://scripts/approach_attack.gd")
const LANDINGS := [Surge.Kind.THORNS, Surge.Kind.COGS, Surge.Kind.FEATHERS,
		Surge.Kind.FIRE, Surge.Kind.FEATHERS, Surge.Kind.BASH]
const DAMAGE := [19, 21, 24, 21, 22, 25]
const OPEN := [2.44, 2.34, 2.24, 2.36, 2.30, 2.16]
const Art := preload("res://scripts/attack_art.gd")
const HALO := preload("res://assets/game/dusk/halo.png")
const COG := preload("res://assets/game/dusk/cogs.png")
const RELICS := preload("res://assets/game/dusk/relics.png")
const DIVE_CONTACT := 0.38
const NAMES := ["Шиповник", "Звездочёт", "Воронья королева", "Звонарь", "Архивариус", "Ледяной маршал"]
const AURAS := [Color("fc4d6e"), Color("ffae55"), Color("88abf8"),
		Color("ff993f"), Color("64f1c7"), Color("78d3ff")]
enum Move { REST, AIM, RELEASE, MIGRATE, FALL }

var duel := Duel.new()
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
var _detent := 0
@onready var wave := Surge.new()
@onready var _marks := Node2D.new()


func _ready() -> void:
	boss_target = true
	_marks.material = CanvasItemMaterial.new()
	_marks.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	add_child(wave)
	attack_damage = DAMAGE[realm - 12]
	max_health = [340, 380, 420, 350, 390, 430][realm - 12]
	health = max_health
	if realm >= 15:
		_sprite.vframes = 12
		_sprite.texture = preload("res://assets/game/dusk/tower_wardens.png")
	_sprite.frame_coords = Vector2i(0, realm % 3)


func awaken(entry: Vector2, edge: float) -> void:
	floor_y = entry.y
	_left = entry.x + 10
	_right = edge
	active = true
	_rest()


func is_drainable() -> bool:
	return active and not guard_up and move == Move.REST and _boss_bite_available()


func can_receive_ward() -> bool:
	return false


func take_damage(amount: int, method := "") -> bool:
	if not active or amount <= 0 or health == 0:
		return false
	if guard_up and method != "reflection":
		if _glint == 0:
			_audio.play_armor_hit(global_position, Sound.Metal.SHIELD)
			_glint = 0.18
		return false
	health = maxi(0, health - amount)
	_hit_reaction.begin(signf(position.x - _player.position.x))
	if realm == 12:
		_audio.play_at(global_position, Sound.ROOTS, -17, 1.56)
	else:
		_audio.play_armor_hit(global_position, Sound.Metal.HEAVY if realm == 13 else Sound.Metal.PLATE)
	if health == 0:
		active = false
		wave.stop()
		move = Move.FALL
		_defeat(method)
		_audio.play_at(global_position, Sound.WARD_BREAK, -11, 0.76)
		for child in get_tree().current_scene.get_children():
			if child is Projectile:
				child.queue_free()
		slain.emit()
	return true


func title() -> String:
	return "%s   ·   %d" % [NAMES[realm - 12], health]


func hint() -> String:
	if duel.kind != Duel.Kind.NONE and move in [Move.AIM, Move.RELEASE]:
		if duel.kind == Duel.Kind.HOUR and _player.rank(Player.Blood.PARRY) >= 1:
			return "Парируйте стрелку, чтобы прервать оба взмаха"
		return Duel.ADVICE[duel.kind]
	if wave.visible:
		match realm:
			12: return "Перепрыгните шипы"
			15: return "Перепрыгните пламя"
			17: return "Перепрыгните ледяной вал"
			13: return "Прыгните над нижними шестернями"
			_: return "Присядьте под перьями"
	if move == Move.REST:
		return "Щит снят   ·   бейте мечом"
	if move == Move.MIGRATE:
		return ""
	if _echo:
		return "Второй бросок   ·   смените место"
	match realm:
		12: return "Перепрыгните шипы"
		13: return "Присядьте под шестернёй"
		_: return "Уйдите от метки пикирования"


func _physics_process(delta: float) -> void:
	if _latched:
		return
	_marks.queue_redraw()
	_tick_stun(delta)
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
		if wave.advance(delta, _player):
			take_damage(20, "reflection")
			if not active:
				return
		match move:
			Move.REST:
				if _elapsed >= _duration:
					_aim()
			Move.AIM:
				if duel.kind in [Duel.Kind.HOUR, Duel.Kind.MINUTE]:
					var tick := mini(3, floori(4 * _elapsed / _duration))
					if tick > _detent:
						_detent = tick
						_audio.play_at(position, Sound.RATCHET, -18.0, 0.89 + 0.13 * tick)
				if _orb_pending and _elapsed >= 0.46:
					_fire_orb()
				if realm == 14 and not duel.melee():
					position.y = floor_y - smoothstep(0, 0.64, _elapsed) * 114
				if _elapsed >= _duration:
					_release()
			Move.RELEASE:
				_attack(delta)
				if not active:
					return
				if move == Move.RELEASE and _elapsed >= _duration:
					if duel.kind == Duel.Kind.HOUR:
						_return_stroke()
					elif realm == 14 and health * 2 <= max_health and not _echo and not duel.melee():
						_aim(true)
					else:
						_migrate()
			Move.MIGRATE:
				var t := smoothstep(0, _duration, _elapsed)
				if realm == 12:
					# The flower stays rooted until its petals are underground.
					position = _from.lerp(_to, smoothstep(0.35, 0.65, t))
				else:
					position = _from.lerp(_to, t)
					position.y -= sin(t * PI) * (76 if realm == 14 else 26)
				if _elapsed >= _duration:
					_rest()
	# The wind-up reaches its final pose just before the hit. The clock's
	# sweeping gear lasts longer and its hands keep turning until it passes.
	var frame := floori(_animation_time * 8) % 8
	if move == Move.RELEASE and (realm == 13 or duel.kind == Duel.Kind.FLIGHT):
		frame = floori(_elapsed * 12) % 8
	elif move != Move.REST:
		frame = clampi(floori(8 * _elapsed / _duration), 0, 7)
	if realm == 17:
		_sprite.flip_h = (duel.facing < 0 if move in [Move.AIM, Move.RELEASE] else _player.position.x < position.x)
	var gliding := move == Move.RELEASE and duel.kind == Duel.Kind.FLIGHT
	_sprite.frame_coords = Vector2i(frame, 12 if gliding else realm % 3 + 3 * move)
	_hit_reaction.draw_pose(_sprite, _sprite_anchor, delta)
	_sprite.modulate = Color("b0b3e4") if guard_up else Color.WHITE
	queue_redraw()


func interrupt_strike(direction: int) -> void:
	stagger()
	_hit_reaction.begin(direction)
	_rest()
	_duration += 0.4


func _rest() -> void:
	move = Move.REST
	_elapsed = 0
	_duration = 2.70 if _turn == 0 else OPEN[realm - 12] - (0.14 if health * 2 <= max_health else 0.0)
	guard_up = false
	_audio.play_at(position, Sound.WARD_BREAK, -22, 1.07)


func _aim(echo := false) -> void:
	_echo = echo
	if not echo:
		_turn += 1
	move = Move.AIM
	_elapsed = 0
	_duration = 0.95 if health * 2 > max_health else 0.77
	guard_up = true
	var margin := 16 if realm == 16 else 30
	_aim_x = clampf(_player.position.x, _left + margin, _right - margin)
	_sweep = 1 if _turn % 2 else -1
	var target := _aim_x if realm == 16 else _player.position.x
	duel.plan(realm, _turn, position.x, target, _left, _right)
	_detent = 0
	if echo:
		duel.kind = Duel.Kind.NONE
	if duel.melee():
		_duration = 0.74 if health * 2 > max_health else 0.63
	var sound := Sound.KINDLE
	if duel.kind == Duel.Kind.HOUR:
		sound = Sound.RATCHET
	elif duel.kind == Duel.Kind.BRIARS:
		sound = Sound.ROOTS
	elif duel.kind == Duel.Kind.FLIGHT:
		sound = Sound.GARGOYLE
	_audio.play_at(position, sound, -15, 0.88)
	_orb_pending = realm == 13 and not duel.melee()
	if realm == 14:
		_last_dive = position.x if echo else -1.0


# The second hand is locked to the original direction. A parry during
# the first blow returns straight to REST and bypasses this follow-up.
func _return_stroke() -> void:
	move = Move.AIM
	_elapsed = 0
	_duration = 0.60
	_detent = 0
	duel.kind = Duel.Kind.MINUTE
	duel.duration = 0.46
	duel.spent = false
	_audio.play_at(position, Sound.CRYSTAL, -18, 1.2)


func _fire_orb() -> void:
	_orb_pending = false
	var orb := ORB.instantiate() as CharacterBody2D
	orb.position = position - Vector2(0, 41)
	orb.velocity.x = -262 if _player.position.x <= position.x else 262
	orb.rotation = orb.velocity.angle()
	orb.set("damage", 16)
	get_tree().current_scene.add_child(orb)
	_audio.play_at(position, Sound.FIREBALL, -18)


func _release() -> void:
	move = Move.RELEASE
	_struck = false
	_elapsed = 0
	_from = position
	if duel.kind != Duel.Kind.NONE:
		_duration = duel.duration
		_audio.play_at(position, Duel.CUES[duel.kind], -11, 0.78 if realm == 15 else 1.0)
		return
	_duration = [0.57, 1.76, 0.50][realm - 12]
	var cue: String = [Sound.ROOTS, Sound.CRYSTAL, Sound.FLOCK][realm - 12]
	_audio.play_at(Vector2(_aim_x, floor_y), cue, -13, 1.24 if _echo else 1.0)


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


func _attack(delta: float) -> void:
	if duel.kind != Duel.Kind.NONE:
		if duel.kind == Duel.Kind.BRIARS:
			var index := floori(_elapsed / Duel.BLOOM_GAP)
			if index < duel.targets.size() and index > _detent:
				_detent = index
				var bud := Vector2(duel.targets[index], floor_y)
				_audio.play_at(bud, Sound.ROOTS, -20.0, 1.05 + index * 0.07)
		duel.advance(self, _player, _elapsed)
		return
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
			var fall := minf(1.0, _elapsed / DIVE_CONTACT)
			position = _from.lerp(Vector2(_aim_x, floor_y), fall * fall)
			if _elapsed >= DIVE_CONTACT and _elapsed - delta < DIVE_CONTACT:
				Flash.burst(self, Vector2.ZERO, AURAS[2], true)
				_audio.play_at(position, Sound.KNIGHT_LANDING, -16, 1.24)
			hit = _elapsed >= DIVE_CONTACT and absf(_aim_x - p.x) < 59 and floor_y - p.y < 46
	if hit and not _struck:
		_struck = true
		_player.receive_hit(attack_damage, signf(p.x - position.x))


func _migrate() -> void:
	_from = position
	move = Move.MIGRATE
	_elapsed = 0.0
	_duration = 0.67
	var fraction: float = [0.22, 0.79, 0.47, 0.84][(_turn - 1) % 4]
	_to = Vector2(lerpf(_left, _right, fraction), floor_y)
	if realm == 12:
		_duration = 0.81
	elif realm == 13:
		# Two escapements: a long traverse and a short retreat after the hands.
		_to.x = clampf(position.x - duel.facing * 95, _left + 55, _right - 55) if duel.melee() else _to.x
		_duration = 0.48 if duel.melee() else 0.83
	elif realm == 14 and duel.kind == Duel.Kind.FLIGHT:
		_to.x = clampf(position.x, _left + 73, _right - 73)
		_duration = 0.47
	elif realm == 15:
		_to.x = clampf(_player.position.x + (157 if _turn % 2 else -157), _left + 45, _right - 45)
	elif realm == 16:
		_to.x = lerpf(_left, _right, 0.75 if _player.position.x < (_left + _right) * 0.5 else 0.25)
	elif realm == 17:
		_to.x = clampf(position.x, _left + 68, _right - 68)
		_duration = 0.55
	# The long attacks already cover the court. No second area hit when
	# landing: following the boss immediately is the reward for dodging.
	if duel.kind not in [Duel.Kind.BRIARS, Duel.Kind.MINUTE, Duel.Kind.FLIGHT]:
		wave.start(LANDINGS[realm - 12], _to, _duration, attack_damage)
	_audio.play_at(position, Sound.APPEAR, -21, 1.22)


func _draw() -> void:
	_draw_boss_drop(141)
	var tint: Color = AURAS[realm - 12]
	if health <= 0:
		var u := minf(1, _elapsed / 0.76)
		var center := Vector2(0, -117).lerp(to_local(_player.global_position) + Vector2.UP * 36, smoothstep(0.23, 1, u))
		center.y -= sin(u * PI) * 51
		draw_texture_rect(HALO, Rect2(center - Vector2.ONE * 54, Vector2.ONE * 108), false, Color(tint, 0.83))
		var size := roundf(40 - smoothstep(0.74, 1, u) * 32)
		draw_texture_rect_region(RELICS, Rect2(center.round() - Vector2.ONE * (size * 0.5), Vector2.ONE * size),
			Rect2((realm % 3) * 56, 0, 56, 56))
		if get_node("/root/CastleSave").settings.motion:
			for j in 17:
				var pos := Vector2(0, -72) + Vector2.from_angle(j * 2.4) * (22 + (54 + j % 4 * 13) * u)
				pos.y -= 30 * u
				draw_rect(Rect2(pos.round(), Vector2(2, 5)), Color(tint if j % 2 else Color("ffecb3"), 1 - u))
		return
	draw_texture_rect(HALO, Rect2(-122, -189, 244, 244), false, Color(tint, 0.40 + _glint * 2))
	var lift := floor_y - position.y if active else 0.0
	draw_set_transform(Vector2(0, lift))
	Flash.shadow(self, roundi(44 - clampf(lift * 0.14, 0, 20)))
	draw_set_transform(Vector2.ZERO)
	if not active:
		return
	if _stun > 0:
		_draw_stars(-135)
	if guard_up:
		for j in 35:
			var a := j * TAU / 35 + _animation_time
			var dot := Vector2(70 * cos(a), 68 * sin(a) - 70)
			draw_rect(Rect2(dot.round(), Vector2(3, 3)), Color("95c8fd") if j % 3 else Color.WHITE)
	if move == Move.MIGRATE:
		var where := _to - position
		draw_texture_rect(HALO, Rect2(where - Vector2(94, 146), Vector2(188, 206)), false, Color(tint, 0.83))
		Duel.Arms.arrival(self, realm, _from - position, where,
			_elapsed / _duration, tint, get_node("/root/CastleSave").settings.motion)


func _draw_marks() -> void:
	if not active or move not in [Move.AIM, Move.RELEASE]:
		return
	var tint: Color = AURAS[realm - 12]
	var t := minf(1.0, _elapsed / _duration)
	var warning := move == Move.AIM
	if duel.kind != Duel.Kind.NONE:
		duel.paint(_marks, _player, warning, _elapsed, _duration, tint)
		return
	var y := floor_y - position.y
	if realm == 13:
		var at := Vector2(gear_x() - position.x, y - 43)
		if _orb_pending:
			_marks.draw_circle(Vector2(0, -41), 4 + 17 * _elapsed, Color("fff7a2"))
		_marks.draw_dashed_line(Vector2(_left - position.x, at.y), Vector2(_right - position.x, at.y),
			Color(tint, 0.6), 1, 6)
		for j in 8:
			var x := _left + fposmod(_sweep * _animation_time * 84 + (_right - _left) * j / 8, _right - _left)
			if (x - gear_x()) * _sweep < 24:
				continue
			var tip := Vector2(x - position.x, at.y).round()
			for side in [-1, 1]:
				_marks.draw_line(tip, tip + Vector2(-4 * _sweep, side * 4), Color("ffe6a9"), 2)
		var frame := floori(_animation_time * 23) % 8
		_marks.draw_texture_rect(HALO, Rect2(at - Vector2.ONE * 35, Vector2.ONE * 70), false, Color(tint, 0.66))
		_marks.draw_texture_rect_region(COG, Rect2(at - Vector2.ONE * 17, Vector2.ONE * 34), Rect2(frame * 64, 0, 64, 64))
		return
	if realm == 14 and _last_dive >= 0:
		for i in 8:
			var trail := Vector2(_last_dive - position.x + (i % 2 * 2 - 1) * (i * 6 + 14), y - fposmod(_elapsed * 75 + i * 31, 78))
			_marks.draw_line(trail, trail + Vector2(4, -10), Color("afbff4a0"), 2)
	for x in _roots() if realm == 12 else [_aim_x]:
		var origin := Vector2(float(x) - position.x, y).round()
		var radius := 52 if realm == 12 else 59
		if realm == 12:
			var rise := smoothstep(_duration - 0.088, _duration, _elapsed) if warning else 1.0 - smoothstep(0.24, 0.43, _elapsed)
			if not warning:
				var glow := Rect2(origin - Vector2(81, 60), Vector2(162, 85))
				_marks.draw_texture_rect(HALO, glow, false, Color(tint, rise * 0.68))
			Art.spikes(_marks, origin, 2, rise, 1.0 if warning else 1.0 - smoothstep(0.39, 0.57, _elapsed))
		if warning or (realm == 14 and _elapsed < DIVE_CONTACT):
			Art.mark(_marks, origin, radius, Color("ff6965") if realm == 12 else Color("8bddff"), t if warning else 1.0)
		if realm == 14 and warning:
			for j in 2:
				var peak := origin + Vector2(0, roundf(-32 + 20 * t - j * 9))
				for side in [-1, 1]:
					var end := peak + Vector2(side * 7, -6)
					_marks.draw_line(peak, end, Art.BASE, 5)
					_marks.draw_line(peak, end, Art.GLINT, 3)
