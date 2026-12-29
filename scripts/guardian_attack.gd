extends RefCounted

## A move commits to a direction and target before its wind-up. The same
## distances drive the drawings and contacts, including a lance in flight.
const Art := preload("res://scripts/attack_art.gd")
const Sound := preload("res://scripts/castle_audio.gd")
const Player := preload("res://scripts/player.gd")
const Flash := preload("res://scripts/combat_flash.gd")
const INK := Color("180f27")
const ICE := Color("b4faff")
const GOLD := Color("ffcd73")
const PAPER := Color("ffe4ac")
const GREEN := Color("6cfbd4")
const PULSE_SPEED := 334.0
const PAGE_SPEED := 421.0
const CHARGE_SPEED := 652.0
const REACH := 126.0

enum Kind { NONE, VINE, CLAW, HAMMER, SWEEP, PEAL, PAGES, QUILLS, LANCE }
const CUES := ["", Sound.ROOTS, Sound.CUTLASS, Sound.KNIGHT_LANDING, Sound.HEAVY_SWING,
		Sound.BELL, Sound.FLOCK, Sound.CRYSTAL, Sound.BLADE_CLASH]
const ADVICE := ["", "Перепрыгните лозу", "Присядьте под когтями", "Прыгните над молотом",
		"Перепрыгните клинок", "Перепрыгните звуковую волну", "Присядьте под страницами",
		"Отойдите от пера", "Перепрыгните копьё"]
var kind := Kind.NONE
var facing := 1
var start := 0.0
var finish := 0.0
var left := 0.0
var right := 0.0
var targets: Array[float] = []
var duration := 0.0
var spent := false


func plan(realm: int, turn: int, x: float, aim: float, low: float, high: float) -> void:
	kind = Kind.NONE
	start = x
	left = low
	right = high
	facing = 1 if aim >= x else -1
	spent = false
	targets.clear()
	var close := turn % 2 == 0 and absf(aim - x) <= REACH
	var far := maxf(x - left, right - x)
	duration = 0.49
	match realm:
		12:
			if close:
				kind = Kind.VINE
		14:
			if close:
				kind = Kind.CLAW
		15:
			kind = Kind.HAMMER if close else Kind.PEAL
			if not close:
				duration = far / PULSE_SPEED + 0.15
		16:
			if turn % 2:
				kind = Kind.QUILLS
				duration = 0.68
				for at in [aim, aim - 154, aim + 154]:
					if at >= left and at <= right:
						targets.append(at)
			else:
				kind = Kind.PAGES
				duration = far / PAGE_SPEED + 0.15
		17:
			kind = Kind.SWEEP if close else Kind.LANCE
			if not close:
				finish = clampf(aim + facing * 132, left, right)
				duration = absf(finish - start) / CHARGE_SPEED + 0.34


func melee() -> bool:
	return kind in [Kind.VINE, Kind.CLAW, Kind.HAMMER, Kind.SWEEP, Kind.LANCE]


func low() -> bool:
	return kind not in [Kind.CLAW, Kind.PAGES]


func travel(time: float) -> float:
	return minf(absf(finish - start), time * CHARGE_SPEED) * facing


func front(time: float) -> float:
	return time * (PAGE_SPEED if kind == Kind.PAGES else PULSE_SPEED)


# The tip hits before the body reaches a target. A successful melee guard
# interrupts the entire move. Deflecting paper sends the damage back only.
func advance(boss: Node2D, hero: Player, time: float) -> void:
	if kind == Kind.LANCE:
		boss.position.x = start + travel(time)
	if spent:
		return
	var diff := hero.position.x - boss.position.x
	var elevation := boss.position.y - hero.position.y
	var hit := false
	if low() and elevation >= 39:
		return
	if not low() and (hero.crouching or elevation > 54):
		return
	match kind:
		Kind.LANCE:
			hit = time < duration - 0.23 and diff * facing >= -14 and diff * facing <= 86
		Kind.PEAL, Kind.PAGES:
			hit = absf(absf(diff) - front(time)) <= 21
		Kind.QUILLS:
			for mark in targets:
				if absf(hero.position.x - mark) < 40 and time >= 0.09 and time < 0.30:
					hit = true
		_:
			hit = time < 0.17 and diff * facing >= -8 and diff * facing <= REACH
	if not hit:
		return
	spent = true
	if melee() and hero.can_parry(boss.position.x):
		hero.parry()
		boss.interrupt_strike(facing)
	elif kind == Kind.PAGES and hero.can_parry(boss.position.x, true):
		hero.parry(true)
		Flash.burst(boss, Vector2.UP * 43, GREEN)
		boss.take_damage(24, "reflection")
	else:
		hero.receive_hit(boss.attack_damage, signf(diff) if diff else float(facing))


func paint(layer: Node2D, hero: Player, warning: bool, time: float, length: float, tint: Color) -> void:
	var t := minf(1, time / length)
	if melee():
		if warning:
			var width := REACH if kind != Kind.LANCE else absf(finish - start) + 86
			Art.mark(layer, Vector2(facing * width * 0.5, 0), width * 0.5, tint, t)
			var until := length - time
			var learned := hero.rank(Player.Blood.PARRY) >= 1
			var ready := learned and until <= Player.PARRY_WINDOW
			var center := Vector2(facing * 62, -23 if low() else -46)
			var line := Color("81fcff") if ready else GOLD
			for i in 3:
				var tip := center + Vector2(facing * (i * 13 + 19 * t), 0)
				for s in [-1, 1]:
					var end := tip + Vector2(-facing * 6, 5 * s)
					layer.draw_line(tip, end, INK, 5)
					layer.draw_line(tip, end, line, 2)
			if learned and until < 0.32:
				var point := Vector2(facing * 48, -56)
				var size := maxf(6, until * 61)
				layer.draw_arc(point, size + 1, 0, TAU, 4, INK, 5)
				layer.draw_arc(point, size, 0, TAU, 4, line, 2)
				if ready:
					layer.draw_line(point + Vector2.LEFT * 9, point + Vector2.RIGHT * 9, line, 2)
					layer.draw_line(point + Vector2.UP * 9, point + Vector2.DOWN * 9, line, 2)
		elif kind == Kind.LANCE:
			_lance(layer, time)
		else:
			_slash(layer, t, tint)
		return
	if kind == Kind.QUILLS:
		for target in targets:
			var root := Vector2(target - start, 0)
			if warning:
				Art.mark(layer, root, 40, GREEN, t)
			var drop := smoothstep(0, 0.10, time) if not warning else 0.0
			var tip := root + Vector2.UP * ((115 + 42 * (1 - t)) * (1 - drop) + 3)
			var alpha := 1.0 if warning else 1.0 - smoothstep(0.31, 0.57, time)
			_quill(layer, tip, alpha)
			if drop == 1 and alpha > 0:
				layer.draw_arc(root, 38, PI, TAU, 16, Color(GREEN, alpha * 0.7), 3)
				for side in [-1, 1]:
					layer.draw_line(root, root + Vector2(side * 40, -7), Color(PAPER, alpha), 3)
		return
	if spent and kind == Kind.PAGES:
		return
	for side in [-1, 1]:
		var altitude := -42 if kind == Kind.PAGES else -14
		var point := Vector2(side * (0 if warning else front(time)), altitude)
		if warning:
			var end := Vector2(right - start if side == 1 else left - start, altitude)
			layer.draw_dashed_line(point, end, Color(tint, 0.65), 2, 8)
			for i in 4:
				var tip := point + Vector2(side * (42 + i * 19 + t * 38), 0)
				for s in [-1, 1]:
					layer.draw_line(tip, tip + Vector2(-7 * side, 5 * s), GOLD, 2)
		elif point.x + start >= left - 12 and point.x + start <= right + 12:
			if kind == Kind.PAGES:
				_leaf(layer, point, side, time)
			else:
				for i in 3:
					var root := point + Vector2(-side * i * 7, 14)
					var angle := -PI * 0.5 if side > 0 else -PI
					var radius := 25 - i * 5
					layer.draw_arc(root, radius, angle, angle + PI * 0.5, 9, INK, 7)
					layer.draw_arc(root, radius, angle, angle + PI * 0.5, 9, GOLD if i else PAPER, 3)


func _lance(layer: Node2D, time: float) -> void:
	var tip := Vector2(facing * 86, -26)
	layer.draw_line(Vector2(0, -57), tip, INK, 9)
	layer.draw_line(Vector2(0, -57), tip, GOLD, 4)
	layer.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-39 * facing, -1),
			tip + Vector2(-30 * facing, -10), tip + Vector2(-32 * facing, -21)]), ICE)
	for i in 6:
		var y := 10 + 7 * i
		var streak := Vector2(-facing * (45 + fposmod(time * 510 + i * 48, 62)), -y)
		layer.draw_line(streak, streak + Vector2(facing * 26, 0), Color("9eefff88"), 2)


func _slash(layer: Node2D, t: float, tint: Color) -> void:
	var radius := REACH + 28 * minf(t * 3, 1)
	var alpha := 1 - smoothstep(0.24, 0.78, t)
	var at := Vector2((REACH - radius) * facing, -48 if not low() else -25)
	for i in (3 if kind == Kind.CLAW else 1):
		var center := at + Vector2(0, i * 8)
		var arc := 0.0 if facing > 0 else PI
		var a := arc - 0.44 + t * 0.2
		var b := arc + 0.14 + t * 0.2
		layer.draw_arc(center, radius, a, b, 18, Color(INK, alpha), 8)
		layer.draw_arc(center, radius, a, b, 18, Color(tint, alpha), 5)
		layer.draw_arc(center, radius, a, b, 18, Color(PAPER, alpha), 2)
	if kind in [Kind.VINE, Kind.HAMMER]:
		for i in 7:
			var point := Vector2(facing * (24 + i * 15), -5)
			var height := (18 + i % 3 * 5) * alpha
			layer.draw_colored_polygon(PackedVector2Array([point, point + Vector2(5 * facing, -height),
				point + Vector2(facing * 9, 0)]), Color(tint, alpha))


static func _quill(layer: Node2D, tip: Vector2, alpha: float) -> void:
	var top := tip + Vector2(16, -69)
	layer.draw_colored_polygon(PackedVector2Array([tip + Vector2(4, -14), top + Vector2(-15, 23),
			top, top + Vector2(3, 24), tip + Vector2(9, -17)]), Color(GREEN, alpha))
	layer.draw_line(tip, top, Color(PAPER, alpha), 2)
	for j in 4:
		var root := tip.lerp(top, j * 0.125 + 0.34)
		layer.draw_line(root, root + Vector2(9, -6), Color(INK, alpha), 2)


static func _leaf(layer: Node2D, point: Vector2, side: int, time: float) -> void:
	layer.draw_line(point, point - Vector2(side * 55, 0), Color("53e7ba95"), 3)
	layer.draw_set_transform(point, sin(time * 18) * 0.25)
	layer.draw_rect(Rect2(-13, -11, 26, 22), INK)
	layer.draw_rect(Rect2(-11, -9, 22, 18), GREEN)
	layer.draw_rect(Rect2(-10, -8, 20, 16), PAPER)
	for i in 4:
		layer.draw_rect(Rect2(-7, -5 + i * 3, 11 + i % 2 * 3, 1), INK)
	layer.draw_set_transform(Vector2.ZERO)
