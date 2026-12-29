extends SceneTree

const Player := preload("res://scripts/player.gd")
const Blood := Player.Blood
const Enemy := preload("res://scripts/melee_enemy.gd")
const BASEMENT := "res://scenes/levels/01_basement.tscn"
const TARGET := preload("res://scenes/enemies/huntress.tscn")

var hero: Player
var target: Enemy
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.get_node("CastleClock").process_mode = Node.PROCESS_MODE_DISABLED
	await _dash()
	await _combat()
	await _daylight_bite()
	await _wind()
	if not failed:
		print("Talents passed: dash range, collisions, parry gates, riposte, critical, armor, sun, gust and shelter.")
	quit(1 if failed else 0)


func _arena(gap := 38) -> void:
	change_scene_to_file(BASEMENT)
	await scene_changed
	hero = current_scene.player
	hero.position = Vector2(90, 960)
	hero.health = 60
	for foe in current_scene.get_node("Enemies").get_children():
		foe.queue_free()
	target = TARGET.instantiate()
	target.passive = true
	target.patrol_radius = 0
	target.position = hero.position + Vector2(gap, 0)
	target.max_health = 250
	current_scene.get_node("Enemies").add_child(target)
	await _frames(6)


func _dash_length() -> float:
	var x := hero.position.x
	Input.action_press("dash")
	await _frames(2)
	Input.action_release("dash")
	for i in 12:
		if hero._dash_time < 0:
			break
		await physics_frame
	return hero.position.x - x


func _dash() -> void:
	await _arena(162)
	var base := await _dash_length()
	_expect(hero.dash_interval() == 2.5 and hero.dash_cooldown_remaining > 2.25, "Base dash waits 2.5 seconds")
	await _arena(162)
	hero.blood_drinks = 5
	hero.buy_skill(Blood.DASH)
	var full := await _dash_length()
	print("Dash travel in pixels ", base, " / ", full)
	_expect(absf(base - 123) < 0.1 and absf(full - base) < 0.1 and hero.dash_interval() == 1.5, "Full reach, rank I cuts one second")
	for rank in 3:
		await _arena(48)
		hero.blood_drinks = 20
		for i in rank:
			hero.buy_skill(Blood.DASH)
		await _dash_length()
		if rank <= 1:
			_expect(hero.position.x < target.position.x and target.health == 250 and hero.health == 60,
				"Untrained and rank I stop without harm, healing or phasing")
		else:
			_expect(hero.position.x > target.position.x + 20 and target.health == 240 and hero.health == 63,
				"Only rank II phases, damages once and heals once")


func _fresh_attack() -> void:
	Input.action_press("attack")
	await _frames(2)
	Input.action_release("attack")


func _combat() -> void:
	await _arena()
	hero.blood_drinks = 150
	await _fresh_attack()
	_expect(not hero.can_parry(target.position.x) and not hero.can_parry(target.position.x, true), "No untrained guard")
	await _frames(36)
	hero.buy_skill(Blood.PARRY)
	await _fresh_attack()
	_expect(hero.can_parry(target.position.x) and not hero.can_parry(target.position.x, true), "Melee only at I")
	await _frames(36)
	hero.buy_skill(Blood.PARRY)
	hero.buy_skill(Blood.PARRY)
	var hp := target.health
	await _fresh_attack()
	_expect(hero.can_parry(target.position.x, true), "Ranged guard")
	hero.parry()
	await _frames(36)
	_expect(target.health == hp - 20 and hero._riposte, "Guard swing cannot consume the next hit")
	await _fresh_attack()
	await _frames(36)
	_expect(target.health == hp - 60 and not hero._riposte and hero._special_kind == Blood.PARRY
		and hero.talent_cooldowns[Blood.PARRY] > 5, "Next sword contact doubled once")
	hero.parry()
	_expect(not hero._riposte, "No re-arm during six-second delay")
	await _frames(370)
	hero.parry(true)
	_expect(not hero._riposte, "Returning a projectile grants no charge")
	hero.parry()
	target.position.x += 130
	await _fresh_attack()
	_expect(not hero._riposte and hero.talent_cooldowns[Blood.PARRY] > 5.9, "Commit a charge even on a miss")
	await _frames(37)
	target.position.x -= 130
	hp = target.health
	await _fresh_attack()
	await _frames(36)
	_expect(target.health == hp - 20, "No banked bonus after an empty swing")
	for rank in 3:
		hero.buy_skill(Blood.WEAPON)
		_expect(hero.sword_damage() == [22, 25, 25][rank], "Weapon damage increases by two then three")
	hp = target.health
	_force_chance()
	await _fresh_attack()
	await _frames(15)
	_expect(target.health == hp - 50 and hero._special_time > 0 and hero._special_kind == Blood.WEAPON
			and hero.talent_cooldowns[Blood.WEAPON] > 7.6, "A critical has its own effect and recovery")
	await _frames(23)
	_force_chance()
	await _fresh_attack()
	await _frames(34)
	_expect(target.health == hp - 75, "Critical delay prevents a second roll")
	hero.buy_skill(Blood.ARMOR)
	hero.receive_hit(19, -1)
	_expect(hero.health == 44, "Subtract three damage")
	hero.set_daylight(true)
	_expect(hero.max_health == 85, "Normal daylight cap")
	hero.buy_skill(Blood.ARMOR)
	_expect(hero.max_health == 89, "Sun penalty drops by four points at II")
	hero.buy_skill(Blood.ARMOR)
	await _frames(30)
	_force_chance()
	hero.receive_hit(19, -1)
	_expect(hero.health == 44 and hero._special_kind == Blood.ARMOR and hero._special_time > 0
		and hero.talent_cooldowns[Blood.ARMOR] == 10, "Evasion cancels one hit with its own visual")
	await _frames(30)
	_force_chance()
	hero.receive_hit(19, -1)
	_expect(hero.health == 28, "Armor still works during evasion delay")
	await _frames(610)
	for delay: float in hero.talent_cooldowns.values():
		_expect(delay <= 0, "All talent cooldowns expire in play")


func _force_chance() -> void:
	# Find a deterministic first roll below either chance, using the engine RNG.
	var rng := RandomNumberGenerator.new()
	for i in 100:
		rng.seed = i
		if rng.randf() < 0.19:
			hero._talent_rng.seed = i
			return
	_expect(false, "Cannot find seed")


func _daylight_bite() -> void:
	await _arena(40)
	hero.blood_drinks = 40
	hero.skills.restore([Blood.BITE, Blood.BITE, Blood.ARMOR, Blood.ARMOR], 40)
	hero.set_daylight(true)
	target.health = 24
	Input.action_press("feed")
	await _frames(3)
	Input.action_release("feed")
	await _frames(35)
	_expect(hero.health == 75 and hero.feed_cooldown_remaining > 3.8, "Sun resistance and bite bonus combine")


func _wind() -> void:
	_expect(hero.wind == 0, "No wind in the basement")
	change_scene_to_file(root.get_node("CastleSave").level_path(14))
	await scene_changed
	hero = current_scene.player
	for foe in current_scene.get_node("Enemies").get_children():
		if foe != current_scene.guardian:
			foe.queue_free()
	await _frames(6)
	current_scene.wing_time = 1.8
	var origin := hero.position.x
	await _frames(60)
	_expect(hero.sprite.frame in Player.FRAMES.idle, "Wind drift does not trigger a running animation")
	_expect(hero.position.x > origin + 11 and hero.position.x < origin + 15, "Gentle tailwind")
	current_scene.wing_time = 5.2
	await _frames(3)
	origin = hero.position.x
	await _frames(50)
	_expect(is_equal_approx(hero.position.x, origin), "Lull")
	current_scene.wing_time = 7.9
	await _frames(54)
	_expect(hero.position.x < origin - 7 and hero.position.x > origin - 11, "Gust reverses")
	current_scene.wing_time = 2.0
	Input.action_press("crouch")
	await _frames(6)
	origin = hero.position.x
	await _frames(40)
	_expect(is_equal_approx(hero.position.x, origin), "Crouch braces against wind")
	Input.action_release("crouch")


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(ok: bool, message: String) -> void:
	if not ok:
		printerr("FAIL: ", message)
		failed = true
