extends Node2D

## A seal has short, player-driven stages. The hazards cycle but never advance the objective.
## Target positions are relative to the altar floor. Elevated stages add real one-way ledges.
const Player := preload("res://scripts/player.gd")
const Enemy := preload("res://scripts/melee_enemy.gd")
const Gargoyle := preload("res://scripts/gargoyle.gd")
const Sound := preload("res://scripts/castle_audio.gd")
const Flash := preload("res://scripts/combat_flash.gd")
const Summoning := preload("res://scripts/summoning.gd")
const Hazard := preload("res://scripts/seal_hazard.gd")
const HALO := preload("res://assets/game/dusk/halo.png")
const SYMBOLS := preload("res://assets/game/dusk/sigils.png")
const STONE := preload("res://assets/game/dusk/coping.png")
const Belfry := preload("res://scripts/belfry.gd")
const GOLD := Color("ffcd73")
const ICE := Color("74edff")
const HALF_WIDTH := 182.0
const RELEASE := 0.82
const LEDGES := [Vector2(-115, -52), Vector2(0, -104), Vector2(115, -52)]
const GUARDS := {
	"hunter": preload("res://scenes/enemies/vampire_hunter.tscn"),
	"lance": preload("res://scenes/enemies/huntress.tscn"),
	"blade": preload("res://scenes/enemies/terrible_knight.tscn"),
	"wing": preload("res://scenes/enemies/gargoyle.tscn"),
	"mage": preload("res://scenes/enemies/mage.tscn")
}
const NAMES := ["Горн", "Звон", "Прилив", "Зеркала", "Гроза", "Клятва"]
# The third field is a sequence of opponents, or a route between the three sockets.
const PATTERNS := {
	6: [
		["cores", "fire", [2, 0, 1]],
		["duel", "fire", ["lance", "blade"]],
		["high", "fire", [0, 1, 2, 1]],
	],
	7: [
		["high", "blade", [0, 1, 2]],
		["duel", "blade", ["wing", "wing"]],
		["high", "storm", [1, 0, 2, 1, 0]],
	],
	8: [
		["valves", "tide", [2, 1, 0]],
		["duel", "blade", ["lance", "mage", "blade"]],
		["valves", "tide", [0, 2, 1, 0]],
	],
	9: [
		["mirrors", "orb", [2, 0, 1, 2]],
		["duel", "orb", ["mage", "wing", "mage"]],
		["high", "orb", [2, 0, 1, 2]],
	],
	10: [
		["duel", "storm", ["wing", "hunter"]],
		["valves", "storm", [1, 2, 0, 1]],
		["duel", "storm", ["wing", "blade", "wing"]],
	],
	11: [
		["duel", "fire", ["blade", "mage", "wing"]],
		["high", "storm", [0, 1, 2, 0]],
		["duel", "orb", ["mage", "hunter", "blade", "wing"]],
	]
}
signal completed
signal wave_saved(wave: int)

var wave := 0
var step := 0
var goal := ""
var targets: Array = []
var foe: Enemy
var danger: Hazard
var charge := 0.0
var hits := 0
var _chapter: int
var _player: Player
var _time := 0.0
var _transition := 0.0
var _delay := 0.0
var _last_swing := -1
var _rung := [-3.0, -3.0, -3.0]
var _ring_side := [-1, -1, -1]
var _platforms: Array[StaticBody2D] = []

@onready var _audio := get_node("/root/CastleAudio") as Sound


func start(hero: Player, chapter: int, resume_wave: int) -> void:
	_chapter = chapter
	_player = hero
	wave = resume_wave
	material = CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_begin()


func _begin() -> void:
	var spec: Array = PATTERNS[_chapter][wave]
	step = 0
	hits = 0
	charge = 0
	goal = spec[0]
	targets = spec[2]
	_delay = 0.48 if goal == "duel" else 0
	if _elevated():
		for ledge: Vector2 in LEDGES:
			_build_ledge(ledge)
	danger = Hazard.new()
	add_child(danger)
	danger.setup(_player, spec[1], HALF_WIDTH, _chapter, _elevated())
	_audio.play_at(global_position, Sound.KINDLE, -18, 0.93)
	queue_redraw()


func _build_ledge(at: Vector2) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(90, 10)
	shape.position = Vector2(0, 5)
	shape.one_way_collision = true
	shape.one_way_collision_margin = 3
	body.position = at
	body.add_child(shape)
	add_child(body)
	_platforms.append(body)


func _elevated() -> bool:
	return goal in ["high", "valves", "mirrors"]


func _socket(index: int) -> Vector2:
	if _elevated():
		return LEDGES[index] - Vector2(0, 28)
	return Vector2((index - 1) * 124, -32)


func target_position() -> Vector2:
	if goal == "duel":
		return foe.global_position if is_instance_valid(foe) else global_position
	return global_position + _socket(targets[mini(step, targets.size() - 1)])


func title() -> String:
	var round_number := wave if _transition > 0 else wave + 1
	return "%s   %d/3     ·     %d / %d" % [NAMES[_chapter - 6], round_number, step, targets.size()]


func hint() -> String:
	if _transition > 0:
		return ""
	match goal:
		"duel":
			if not is_instance_valid(foe):
				return ""
			if foe is Gargoyle:
				return "Бейте горгулью после посадки"
			if foe.spellcaster:
				return "Отразите снаряд мечом"
			return "Победите стражу печати"
		"valves": return "Стойте у затвора до замыкания круга"
		"mirrors": return "Бейте золотое зеркало мечом"
		"high":
			if _chapter == 7:
				return "Ударьте в сияющий колокол"
			return "Бейте золотое зеркало мечом" if _chapter == 9 else "Бейте печати на уступах"
	return "Дважды ударьте по ядру"


func _physics_process(delta: float) -> void:
	if _player.health == 0:
		return
	_time += delta
	var x := global_position.x
	_player.global_position.x = clampf(_player.global_position.x, x - HALF_WIDTH, x + HALF_WIDTH)
	if _transition > 0:
		_transition = maxf(0, _transition - delta)
		if _transition == 0:
			if wave == PATTERNS[_chapter].size():
				set_physics_process(false)
				completed.emit()
				return
			_begin()
	elif goal == "duel":
		_update_guard(delta)
	elif _delay > 0:
		_delay = maxf(0, _delay - delta)
	else:
		_update_target(delta)
	queue_redraw()


func _update_guard(delta: float) -> void:
	if is_instance_valid(foe):
		if foe.health == 0:
			foe = null
			_complete_step()
		else:
			# Leave a body width behind the guard, even after a landing at the boundary.
			var limit := HALF_WIDTH - 30.0
			foe.global_position.x = clampf(foe.global_position.x,
				global_position.x - limit, global_position.x + limit)
		return
	_delay = maxf(0, _delay - delta)
	if _delay > 0:
		return
	var kind: String = targets[step]
	var side := -1 if _player.global_position.x >= global_position.x else 1
	foe = GUARDS[kind].instantiate()
	foe.position = Vector2(side * 154, 0)
	foe.patrol_radius = 12.0
	if foe is Gargoyle:
		foe.left = global_position.x - 156
		foe.right = global_position.x + 156
	elif not foe.spellcaster:
		# Follow even if the player is waiting at the opposite edge of the seal.
		foe._last_seen = _player.global_position
		foe._alert_time = 3.0
		foe._jump_attack_in = 0.65
	foe.attack_damage = mini(foe.attack_damage, 20)
	add_child(foe)
	Summoning.appear(foe, self)
	_audio.play_at(foe.global_position, Sound.APPEAR, -14)


func _update_target(delta: float) -> void:
	var diff := target_position() - _player.global_position
	if goal == "valves":
		var near := absf(diff.x) < 33 and absf(diff.y + 28) < 9 and _player.is_on_floor()
		charge = move_toward(charge, 1.0 if near else 0.0, delta * (1.45 if near else 0.68))
		if charge >= 1:
			_complete_step()
		return
	if _last_swing == _player.swing_number or not _player.is_striking():
		return
	if _chapter == 7 and goal == "high":
		for i in 3:
			if i == targets[step]:
				continue
			var offset := to_global(_socket(i)) - _player.strike.global_position
			if absf(offset.x) <= 33 and absf(offset.y) <= 24:
				_last_swing = _player.swing_number
				_ring(i)
				return
	if absf(diff.x - _player.strike.position.x) > 33 or absf(diff.y + 26) > 24:
		return
	_last_swing = _player.swing_number
	hits += 1
	Flash.burst(self, to_local(target_position()), GOLD)
	if hits >= (2 if goal in ["cores", "mirrors"] else 1):
		_complete_step()
	else:
		_audio.play_armor_hit(target_position(), Sound.Metal.SHIELD)


func _ring(index: int) -> void:
	_rung[index] = _time
	_ring_side[index] = -_player._facing
	_audio.play_at(to_global(_socket(index)), Sound.BELL, -10, [0.85, 1.0, 1.27][index])


func _complete_step() -> void:
	if _chapter == 7 and goal == "high":
		_ring(targets[step])
	elif goal != "duel":
		_audio.play_at(target_position(), Sound.WARD_BREAK, -14, 0.9 + step * 0.08)
	hits = 0
	charge = 0
	step += 1
	_delay = 0.56 if goal == "duel" else 0.16
	if step < targets.size():
		return
	wave += 1
	wave_saved.emit(wave)
	danger.stop()
	for body in _platforms:
		body.queue_free()
	_platforms.clear()
	_player.heal(12)
	_transition = RELEASE
	_audio.play_at(global_position, Sound.WARD, -14, 1.2)


func _draw() -> void:
	for side in [-1, 1]:
		var edge: int = side * (int(HALF_WIDTH) + 10)
		draw_rect(Rect2(edge, -198, 1, 198), Color(GOLD, 0.31))
		for j in 10:
			var y := -roundf(fposmod(j * 20 + _time * 26, 200))
			draw_rect(Rect2(edge - 1, y, 3, 4), Color(GOLD, 1 + y / 205.0))
		draw_texture_rect(HALO, Rect2(edge - 60, -104, 120, 168), false, Color(GOLD, 0.38))
	if _transition > 0:
		# The platforms retract immediately. Leave the final strike audible and
		# visible through its follow-through, before the next wave begins.
		if _chapter == 7 and goal == "high":
			var fade := smoothstep(0.08, 0.63, _transition)
			for i in 3:
				_draw_bell(i, _socket(i), false, fade)
		return
	if _elevated():
		for a: Vector2 in LEDGES:
			var origin := a - Vector2(45, 0)
			for s in [-1, 1]:
				var foot := Vector2(a.x + s * 34, 0)
				var height := -a.y - 14
				draw_rect(Rect2(foot - Vector2(4, height), Vector2(8, height)), Color("141129"))
				draw_rect(Rect2(foot - Vector2(2, height), Vector2(3, height)), Color("4a455e"))
				draw_rect(Rect2(foot - Vector2(7, 5), Vector2(14, 5)), Color("25203b"))
				draw_rect(Rect2(foot - Vector2(6, 5), Vector2(12, 1)), Color("b08565"))
				var bracket := foot + Vector2(0, -height + 14)
				draw_line(bracket, bracket + Vector2(-s * 16, -16), Color("30273d"), 4)
			draw_texture_rect_region(STONE, Rect2(origin, Vector2(90, 16)), Rect2(0, 40, 90, 16))
			draw_rect(Rect2(origin, Vector2(90, 2)), ICE)
			for s in [-1, 1]:
				var p := a + Vector2(s * 32, 16)
				draw_rect(Rect2(p, Vector2(3, 8)), GOLD)
	if goal == "duel":
		return
	for i in 3:
		var active: bool = i == targets[step]
		var at := _socket(i)
		if not active and not _elevated() and goal != "mirrors":
			continue
		var glow := ICE if goal == "valves" else GOLD
		if active:
			var tint := Color(glow, 0.47 + sin(_time * 6) * 0.19)
			draw_texture_rect(HALO, Rect2(at - Vector2(68, 68), Vector2(136, 136)), false, tint)
			for k in 24:
				var p := at + Vector2.from_angle(k * TAU / 24 - PI / 2) * 26
				var lit := charge * 24 > k if goal == "valves" else k % 3 == 0 or hits > 0
				draw_rect(Rect2(p.round() - Vector2.ONE, Vector2(3, 3)), glow if lit else Color(glow, 0.28))
		var tint := Color.WHITE if active else Color("8584b4d7")
		if _chapter == 7:
			_draw_bell(i, at, active, 1.0)
		else:
			var foot := at + Vector2(0, 28 if _elevated() else 32)
			draw_rect(Rect2(foot - Vector2(5, 14), Vector2(10, 14)), Color("19142a"))
			draw_rect(Rect2(foot - Vector2(3, 14), Vector2(3, 14)), Color("8b5254"))
			draw_rect(Rect2(foot - Vector2(13, 5), Vector2(26, 5)), Color("241932"))
			draw_rect(Rect2(foot - Vector2(11, 5), Vector2(22, 2)), glow if active else Color("715161"))
			draw_texture_rect_region(SYMBOLS, Rect2(at - Vector2(26, 26), Vector2(52, 52)),
				Rect2((_chapter - 6) * 64, 0, 64, 64), tint)
		if active:
			for dir in [-1, 1]:
				draw_line(at + Vector2(0, -31), at + Vector2(dir * 5, -36), glow, 3)


func _draw_bell(i: int, at: Vector2, active: bool, fade: float) -> void:
	var age: float = _time - _rung[i]
	var kick := exp(-age * 2.2)
	var motion: bool = get_node("/root/CastleSave").settings.motion
	var angle := sin(age * 13) * kick * 0.65 * int(_ring_side[i]) if motion else 0.0
	var tint := Color.WHITE if active or age < 0.5 else Color("aca3dba0")
	tint.a *= fade
	Belfry.bell(self, at - Vector2(0, 20), 0.71, angle, tint)
	if age < 0.58:
		draw_arc(at, 21 + (age * 57 if motion else 0.0), 0, TAU, 28, Color(GOLD, kick * fade), 2)
