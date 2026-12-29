extends "res://scripts/melee_enemy.gd"

## The three perches match the flat floors in 05_throne_room. Between phases
## the regent leaves the arena. The locks can be cut in any order.
signal awakened
signal phase_reached(index: int)
signal slain

const Duel := preload("res://scripts/guardian_attack.gd")
const Magic := preload("res://scripts/royal_ritual.gd")
const HALO := preload("res://assets/game/dusk/halo.png")
const CRESTS := preload("res://assets/game/dusk/relics.png")
const CHAIN := preload("res://assets/game/dusk/chain.png")
const PERCHES := [Vector2(1610, 524), Vector2(1936, 470), Vector2(2235, 398)]
const HEALTH_PER_PHASE := 240
const Surge := preload("res://scripts/approach_attack.gd")
const SHIFT_TIME := 0.64
const OPEN_TIMES := [2.50, 2.34, 2.18]
const PATTERNS := [
	[Magic.Spell.FIRE, Magic.Spell.LOW],
	[Magic.Spell.HIGH, Magic.Spell.FIRE],
	[Magic.Spell.SPEARS, Magic.Spell.LOW, Magic.Spell.HIGH],
]
const GOLD := Color("ffcd74")
const TINT := [Color.WHITE, Color("ffd8b4"), Color("ffb7bd")]

enum Ritual { EXPOSED, CAST, SHIFT, BONDS, ASH, THRUST }

var active := false
var phase := 1
var guard_up := false
var magic: Magic
var locks: Array[int] = []
var _ritual := Ritual.EXPOSED
var _turn := 0
var _perch := 1
var _destination := 1
var _step := 1
var _block_flash := 0.0
var _last_swing := -1
var _echo := false
var _in_seals := 0.0
var sceptre := Duel.new()
var _answered := false
var _unsheathed := false
@onready var _steel := Node2D.new()
@onready var wave := Surge.new()


func _ready() -> void:
	boss_target = true
	add_child(wave)
	add_child(_steel)
	_steel.material = CanvasItemMaterial.new()
	_steel.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_steel.draw.connect(_draw_sceptre)


func _draw_sceptre() -> void:
	if _ritual != Ritual.THRUST:
		return
	var wind := wind_up_time()
	if _elapsed < wind:
		sceptre.paint(_steel, _player, true, _elapsed, wind, GOLD)
	else:
		sceptre.paint(_steel, _player, false, _elapsed - wind, sceptre.duration, GOLD)


func wind_up_time() -> float:
	return 0.86 - 0.085 * phase


func can_receive_ward() -> bool:
	return false


func is_drainable() -> bool:
	return active and not guard_up and _ritual == Ritual.EXPOSED and _boss_bite_available()


func resume_phase(index: int) -> void:
	phase = clampi(index, 1, 3)
	health = (4 - phase) * HEALTH_PER_PHASE


func take_damage(amount: int, method := "") -> bool:
	if not active or health <= 0 or amount <= 0 or _ritual == Ritual.BONDS:
		return false
	if guard_up and method != "reflection":
		if _block_flash <= 0:
			_audio.play_armor_hit(global_position, Sound.Metal.SHIELD)
			_block_flash = 0.25
		return false
	var limit := (3 - phase) * HEALTH_PER_PHASE
	health = maxi(health - amount, limit)
	_hit_reaction.begin(-_facing)
	_audio.play_armor_hit(global_position, Sound.Metal.HEAVY)
	if health == 0:
		_ritual = Ritual.ASH
		active = false
		wave.stop()
		magic.stop()
		magic.queue_free()
		_defeat(method)
		_audio.play_at(global_position, Sound.BELL, -8.0, 0.63)
		slain.emit()
	elif health == limit:
		_bind_crown()
	return true


func title() -> String:
	if _ritual == Ritual.BONDS:
		return "Оковы короны   ·   %d / 3" % locks.count(0)
	return "Багровый регент   ·   %s   ·   %d" % [["I", "II", "III"][phase - 1], health]


func hint() -> String:
	if _ritual == Ritual.THRUST:
		return "Парируйте скипетр, чтобы сбить щит" if _player.rank(Player.Blood.PARRY) >= 1 else Duel.ADVICE[Duel.Kind.SCEPTRE]
	if wave.visible:
		return "Перепрыгните волну огня"
	if _ritual == Ritual.BONDS:
		return "Разбейте три герба мечом" if phase == 1 else "Бейте по гербам в прыжке"
	return magic.hint() if _ritual == Ritual.CAST else ""


func _physics_process(delta: float) -> void:
	if _latched:
		return
	_tick_stun(delta)
	_animation_time += delta
	_block_flash = maxf(0.0, _block_flash - delta)
	if health > 0:
		velocity = Vector2(0, GRAVITY * delta)
		move_and_slide()
		if _player_available():
			var dx := _player.global_position.x - global_position.x
			if absf(dx) > 1 and _ritual != Ritual.THRUST:
				_facing = signf(dx)
			if not active and _player.global_position.x >= 1650.0:
				magic = Magic.new()
				get_tree().current_scene.add_child(magic)
				magic.prepare(_player, self)
				active = true
				awakened.emit()
			if active:
				_player.position.x = clampf(_player.position.x, Magic.LEFT, Magic.RIGHT)
				_update_ritual(delta)
	else:
		_elapsed += delta
		if _elapsed >= 1.15:
			queue_free()
			return
	_update_pose(delta)
	_steel.queue_redraw()
	queue_redraw()


func _update_ritual(delta: float) -> void:
	wave.advance(delta, _player)
	_elapsed += delta
	match _ritual:
		Ritual.EXPOSED:
			if _elapsed >= OPEN_TIMES[phase - 1]:
				# At close range the Regent checks an attacker with the sceptre.
				# It cannot loop: the reply always leads back to the spell order.
				var close := absf(_player.position.x - position.x) <= Duel.REACH
				if close and not _answered and (_turn % 2 == 0 or phase == 3):
					_raise_sceptre()
				else:
					_next_spell()
		Ritual.THRUST:
			var age := _elapsed - wind_up_time()
			if age >= 0:
				if not _unsheathed:
					_unsheathed = true
					_audio.play_at(position, Sound.HEAVY_SWING, -12, 0.84)
				sceptre.advance(self, _player, age, _power())
				if _ritual == Ritual.THRUST and age >= sceptre.duration:
					_next_spell()
		Ritual.CAST:
			if magic.advance(delta):
				if magic.returned:
					Flash.burst(self, Vector2.UP * 65, Magic.BLUE)
					take_damage(40, "reflection")
					if _ritual != Ritual.CAST:
						return
				elif phase == 3 and not _echo and _turn % 3 == 2:
					_cast(Magic.Spell.HIGH, true)
					return
				_shift()
		Ritual.SHIFT:
			if _elapsed >= SHIFT_TIME:
				_materialize()
		Ritual.BONDS:
			_update_locks(delta)


func _raise_sceptre() -> void:
	_elapsed = 0
	_ritual = Ritual.THRUST
	guard_up = true
	_unsheathed = false
	sceptre.plan(5, _turn, position.x, _player.position.x, Magic.LEFT, Magic.RIGHT)
	_facing = sceptre.facing
	_audio.play_at(position, Sound.BLADE_CLASH, -16, 0.85)


func interrupt_strike(direction: int) -> void:
	if _ritual != Ritual.THRUST:
		return
	stagger()
	_hit_reaction.begin(direction)
	_ritual = Ritual.EXPOSED
	guard_up = false
	_answered = true
	_elapsed = OPEN_TIMES[phase - 1] - 1.16
	_audio.play_at(position, Sound.WARD_BREAK, -16, 1.16)


func _next_spell() -> void:
	var attacks: Array = PATTERNS[phase - 1]
	_cast(attacks[_turn % attacks.size()])
	_turn += 1


func _cast(kind: Magic.Spell, echo := false) -> void:
	_ritual = Ritual.CAST
	_elapsed = 0
	guard_up = true
	_echo = echo
	magic.start(kind, phase, _power())


func _power() -> int:
	return attack_damage + 2 * (phase - 1)


func _shift() -> void:
	_ritual = Ritual.SHIFT
	_elapsed = 0
	guard_up = true
	if _perch in [0, 2]:
		_step = 1 if _perch == 0 else -1
	_destination = _perch + _step
	# Fire always starts at the announced step, even if the hero denies that landing.
	wave.start(Surge.Kind.FIRE, PERCHES[_destination], SHIFT_TIME, _power(), 0, magic.surface)
	set_collision_layer_value(3, false)
	_audio.play_at(global_position, Sound.APPEAR, -17.0, 1.0)


func _materialize() -> void:
	if absf(PERCHES[_destination].x - _player.position.x) < 52:
		# A player anticipating the teleport can deny a landing, but cannot be crushed.
		_destination = _perch if absf(PERCHES[_perch].x - _player.position.x) >= 52 else (2 if _perch == 0 else 0)
	_answered = false
	_perch = _destination
	global_position = PERCHES[_perch]
	set_collision_layer_value(3, true)
	_ritual = Ritual.EXPOSED
	_elapsed = 0
	guard_up = false
	_audio.play_at(global_position, Sound.WARD_BREAK, -17.0)
	Flash.burst(self, Vector2.UP * 46, GOLD)


func _bind_crown() -> void:
	wave.stop()
	magic.stop()
	_ritual = Ritual.BONDS
	_elapsed = 0
	_in_seals = 0
	guard_up = true
	locks.assign([2, 2, 2] if phase == 1 else [1, 1, 1])
	set_collision_layer_value(3, false)
	_last_swing = _player.swing_number
	_audio.play_at(global_position, Sound.CHAINS, -8, 0.68)
	Flash.burst(self, Vector2.UP * 58, GOLD)


func lock_at(i: int) -> Vector2:
	return PERCHES[i] + Vector2.UP * (32 if phase == 1 else 93)


func nearest_lock() -> Vector2:
	var target := Vector2.INF
	for i in locks.size():
		if locks[i] > 0 and absf(lock_at(i).x - _player.position.x) < absf(target.x - _player.position.x):
			target = lock_at(i)
	return target


func _update_locks(delta: float) -> void:
	if magic.kind != Magic.Spell.NONE:
		if magic.advance(delta):
			_in_seals = 0
	else:
		_in_seals += delta
		if _in_seals >= 1.15:
			magic.start(Magic.Spell.FIRE if phase == 1 else Magic.Spell.LOW, phase, 16)
	if not _player.is_striking() or _last_swing == _player.swing_number:
		return
	var edge := _player.strike.global_position
	for i in locks.size():
		var diff := lock_at(i) - edge
		if locks[i] <= 0 or absf(diff.x) > 39 or absf(diff.y) > 26:
			continue
		_last_swing = _player.swing_number
		locks[i] -= 1
		Flash.burst(self, to_local(lock_at(i)), GOLD)
		if locks[i] == 0:
			_audio.play_at(lock_at(i), Sound.WARD_BREAK, -13, 0.91 + i * 0.12)
		else:
			_audio.play_armor_hit(lock_at(i), Sound.Metal.SHIELD)
		if locks.count(0) == 3:
			magic.stop()
			phase += 1
			_turn = 0
			_player.heal(12)
			phase_reached.emit(phase)
			_shift()
		break


func _update_pose(delta: float) -> void:
	var pose := floori(_animation_time * 7) % 8
	var opacity := 1.0
	match _ritual:
		Ritual.THRUST:
			var t := _elapsed / wind_up_time()
			pose = 40 + floori(4 * t) if t < 1 else 44 + mini(3, floori(4 * (_elapsed - wind_up_time()) / sceptre.duration))
		Ritual.CAST:
			var age := magic.elapsed - magic.warning
			pose = 8 + mini(7, floori(9 * magic.elapsed / magic.warning)) if age < 0 else 16 + mini(7, floori(age * 14))
		Ritual.SHIFT:
			opacity = 1 - smoothstep(0, SHIFT_TIME * 0.69, _elapsed)
			pose = 24 + floori(_elapsed * 10) % 8
		Ritual.BONDS:
			opacity = 1 - smoothstep(0, 0.33, _elapsed)
			pose = 24 + floori(_elapsed * 10) % 8
		Ritual.ASH:
			pose = 32 + mini(7, floori(_elapsed * 8))
	_sprite.frame = pose
	_sprite.flip_h = _facing < 0.0
	_sprite.self_modulate.a = opacity
	_sprite.modulate = TINT[phase - 1]
	_hit_reaction.draw_pose(_sprite, _sprite_anchor, delta)


func _draw() -> void:
	_draw_boss_drop(125)
	if _ritual == Ritual.ASH:
		for i in 48:
			var dir := Vector2.from_angle(i * TAU / 48)
			var pos := Vector2(0, -50) + dir * (20 + 6 * (i % 9)) * _elapsed
			pos.y += (42.0 * _elapsed - 52) * _elapsed
			var tint := GOLD if i % 2 == 0 else Color("f45347")
			draw_rect(Rect2(pos.round(), Vector2(3, 3)), Color(tint, 1.0 - _elapsed / 1.15))
		return
	if _ritual == Ritual.BONDS:
		for i in locks.size():
			if locks[i] > 0:
				_draw_lock(i)
		return
	if _ritual == Ritual.SHIFT:
		var pos := to_local(PERCHES[_destination])
		draw_texture_rect(HALO, Rect2(pos - Vector2(92, 161), Vector2(184, 197)), false, Color("e387527a"))
		for i in 32:
			var at := pos + Vector2(24 * cos(i * PI / 16 + _elapsed * 4), -fposmod(_elapsed * 133 + i * 13, 125))
			draw_rect(Rect2(at.round(), Vector2(3, 4)), GOLD)
		return
	Flash.shadow(self, 22)
	if _stun > 0:
		_draw_stars(-130)
	if guard_up:
		var center := Vector2(0, -55)
		var shield := Color("92eafa").lerp(Color.WHITE, _block_flash * 4.0)
		draw_circle(center, 66, Color(shield, 0.13))
		for i in 60:
			var point := center + Vector2.from_angle(i * TAU / 60 + _animation_time) * 66
			var size := 4 if i % 5 == 0 else 2
			draw_rect(Rect2(point.round(), Vector2(size, size)), shield)


func _draw_lock(i: int) -> void:
	var pos := to_local(lock_at(i)).round()
	draw_texture_rect(HALO, Rect2(pos - Vector2.ONE * 83, Vector2.ONE * 166), false, Color(GOLD, 0.56 + 0.16 * sin(_elapsed * 5 + i)))
	draw_texture_rect(CHAIN, Rect2(pos - Vector2(16, 334), Vector2(32, 312)), true, Color("ffcf78"))
	draw_texture_rect_region(CRESTS, Rect2(pos - Vector2.ONE * 28, Vector2.ONE * 56), Rect2(i * 56, 0, 56, 56))
	for j in locks[i]:
		var point := pos + Vector2(j * 12 - (locks[i] - 1) * 6, -34)
		draw_rect(Rect2(point - Vector2(5, 3), Vector2(10, 6)), Color("100c20"))
		draw_rect(Rect2(point - Vector2(4, 2), Vector2(8, 4)), GOLD)
