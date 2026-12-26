extends RefCounted

# A test pilot using ordinary game inputs. It cannot change position, damage or cooldowns.
const Player := preload("res://scripts/player.gd")
const Trial := preload("res://scripts/altar_trial.gd")
const Hazard := preload("res://scripts/seal_hazard.gd")
const Gargoyle := preload("res://scripts/gargoyle.gd")
var _release := 0
var _via := 0


func drive(trial: Trial, hero: Player) -> void:
	for action in [&"attack", &"feed", &"move_left", &"move_right", &"crouch"]:
		if Input.is_action_pressed(action):
			Input.action_release(action)
	_release -= 1
	if _release == 0:
		Input.action_release(&"jump")
	if trial._transition > 0 or hero.health <= 0:
		return
	var diff := trial.target_position() - hero.global_position
	var here := trial.to_local(hero.global_position)
	var facing := int(signf(diff.x))
	var walk := 0
	var jump := false
	var strike := false
	if trial.goal == "duel":
		var enemy := trial.foe
		if is_instance_valid(enemy) and enemy.health > 0:
			if enemy is Gargoyle and enemy._flight == Gargoyle.Flight.HOVER:
				var avoid: float = hero.global_position.x - enemy._landing.x
				if absf(avoid) < 72:
					walk = 1 if enemy._landing.x < trial.global_position.x else -1
			elif absf(diff.x) < 52 and absf(diff.y) < 34:
				if enemy.is_drainable() and hero.feed_cooldown_remaining <= 0 and hero._feed_reachable(enemy) and hero.is_on_floor() and Engine.get_physics_frames() % 3 == 0:
					Input.action_press("feed")
				elif hero._facing != facing and facing != 0:
					walk = facing
				else:
					strike = true
			elif absf(diff.x) > 40:
				walk = facing
			elif absf(diff.y) > 30:
				walk = 1 if here.x < 0 else -1
	else:
		var valve := trial.goal == "valves"
		var target := trial.to_local(trial.target_position())
		if hero.is_on_floor():
			_via = 0
			if absf(target.x) < 1 and target.y < -100 and here.y > -44:
				_via = -1 if here.x < 0 else 1
		var detour := _via != 0 and target.y < -100
		if detour:
			target = Vector2(115 * _via, -80)
		var dx := target.x - here.x
		var distance := absf(dx)
		if (valve or detour) and distance > (32 if absf(hero.velocity.x) > 160 else 12):
			walk = int(signf(dx))
		elif not valve and not detour:
			if distance > 44 or (distance > 4 and facing != hero._facing):
				walk = facing
			elif absf(diff.y + 26) < 22:
				strike = true
		if trial._elevated() and hero.is_on_floor():
			jump = target.y - here.y < -49 and (distance < 135 or detour)
	var trap := trial.danger
	var grounded := hero.is_on_floor()
	var eta := (here.x - trap.front()) * -trap.side / (2 * (trial.HALF_WIDTH + 22) / Hazard.TRAVEL)
	if trap.kind in ["fire", "blade"] and here.y > -34 and trap.time > Hazard.TELL - 0.1 and trap.time < Hazard.TELL + Hazard.TRAVEL:
		if eta > -0.02 and eta < (0.32 if walk == 0 else 0.42):
			jump = true
	if trap.kind == "storm" and absf(here.x - trap.target) < 56 and trap.time > 0.58 and trap.time < 1.34:
		walk = -1 if trap.target > 0 else 1
		strike = false
	if jump and grounded and _release <= -2:
		_release = 21
		Input.action_press(&"jump")
	if strike and hero.attack_readiness() > 0.8:
		Input.action_press(&"attack")
	if walk:
		Input.action_press(&"move_left" if walk < 0 else &"move_right")
