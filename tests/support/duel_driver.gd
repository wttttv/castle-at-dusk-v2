extends RefCounted

## Independent input policy shared by the isolated duel and full route test.
const Boss := preload("res://scripts/throne_regent.gd")
const Magic := Boss.Magic
const Player := preload("res://scripts/player.gd")

var take_first := false
var reflect := false
var seen := {}
var volleys := 0
var _hold := -1
var _previous := Magic.Spell.NONE
var _moving := 0
var _low := false
var _swing := false
var _parried := false
var _away := 0


func release() -> void:
	for key in [&"move_left", &"move_right", &"attack", &"crouch", &"jump"]:
		Input.action_release(key)


func _set_action(key: StringName, down: bool) -> void:
	if Input.is_action_pressed(key) != down:
		if down:
			Input.action_press(key)
		else:
			Input.action_release(key)


func _jump() -> void:
	if _hold < 0:
		_hold = 22


func drive(boss: Boss, hero: Player) -> void:
	_moving = 0
	_low = false
	_swing = false
	_hold -= 1
	var bonds := boss._ritual == Boss.Ritual.BONDS
	var target := boss.nearest_lock() if bonds else boss.position
	var dx := target.x - hero.position.x
	var reach := absf(dx)
	if boss._ritual in [Boss.Ritual.EXPOSED, Boss.Ritual.BONDS]:
		if reach > 40 or hero._facing * dx < -2:
			_moving = int(signf(dx))
		if reach < 56:
			if bonds and boss.phase == 2:
				if hero.is_on_floor() and hero.attack_readiness() > 0.96:
					_jump()
				_swing = hero.position.y - target.y < 77 and not hero.is_on_floor()
			else:
				_swing = true
	if boss._ritual == Boss.Ritual.THRUST and hero.is_on_floor():
		var until := boss.wind_up_time() - boss._elapsed
		if until <= 0.20 and until > 0:
			_jump()
	var wave := boss.wave
	if wave.visible and wave.time > -0.13 and wave.time < wave.TRAVEL[wave.kind] and hero.is_on_floor():
		var gap := absf(wave.global_position.x - hero.global_position.x) - wave._front()
		if gap >= -20 and gap <= 124:
			_jump()
	var attack := boss.magic
	if attack.kind != _previous:
		_previous = attack.kind
		if attack.kind != Magic.Spell.NONE:
			seen[attack.kind] = true
			volleys += 1
			_parried = false
			_away = 1 if hero.position.x > boss.position.x else -1
			if hero.position.x < Magic.LEFT + 84 or hero.position.x > Magic.RIGHT - 84:
				_away = 1 if hero.position.x < Magic.LEFT + 84 else -1
	if attack.kind != Magic.Spell.NONE and (not take_first or volleys > 1):
		_evade(attack, hero, bonds)
	_set_action(&"move_left", _moving < 0)
	_set_action(&"move_right", _moving > 0)
	_set_action(&"crouch", _low)
	_set_action(&"jump", _hold > 0)
	_set_action(&"attack", _swing)


func _evade(attack: Magic, hero: Player, bonds: bool) -> void:
	var age := attack.elapsed - attack.warning
	if attack.returned:
		return
	if attack.is_blade():
		var until := (hero.position.x - attack.blade_position().x) * attack.direction * Magic.BLADE_TIME / (Magic.RIGHT - Magic.LEFT)
		if reflect and not bonds:
			if hero._facing == attack.direction:
				_moving = -attack.direction
			if until > 0 and until < 0.142 and not _parried:
				_swing = true
				_parried = true
		elif until >= -0.12 and until <= 0.36:
			if attack.kind == Magic.Spell.HIGH:
				_low = true
				_swing = false
			elif hero.is_on_floor() and until <= 0.30:
				_jump()
	elif attack.kind == Magic.Spell.SPEARS:
		var step := attack.marks[0].x + _away * 80 - hero.position.x
		if absf(step) > 24:
			_moving = int(signf(step))
	elif age >= -0.16 and age < 0.2 and hero.is_on_floor():
		for mark in attack.marks:
			if absf(mark.x - hero.position.x) < 70:
				_jump()
