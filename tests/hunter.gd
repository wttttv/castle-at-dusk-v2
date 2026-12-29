extends SceneTree

const Player := preload("res://scripts/player.gd")
const Hunter := preload("res://scripts/vampire_hunter.gd")
const BOLT := preload("res://scripts/quarrel.gd")
const SCENE := preload("res://scenes/enemies/vampire_hunter.tscn")
var initial: int
var hero: Player
var hunter: Hunter


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _start(325)
	await _frames(29)
	if not _check(hunter._bow.visible and hunter._sprite.frame_coords.y == Hunter.BOW_ROW and
			not current_scene.has_node("Quarrel"), "Draw the bow before launch"):
		return
	await _frames(14)
	var shot := current_scene.get_node_or_null("Quarrel") as BOLT
	if not _check(shot and shot.velocity.x < -400 and hero.health == initial, "A flying bolt has travel time"):
		return
	await _frames(48)
	if not _check(hero.health == initial - Hunter.BOLT_DAMAGE, "One bolt hits a standing player once"):
		return

	await _start(288)
	Input.action_press("crouch")
	await _frames(90)
	Input.action_release("crouch")
	if not _check(hero.health == initial and hero.crouching, "A crouch clears a level bolt"):
		return

	await _start(228)
	await _frames(44)
	Input.action_press("jump")
	await _frames(22)
	Input.action_release("jump")
	await _frames(28)
	if not _check(hero.health == initial, "Jump after the sight locks"):
		return

	await _start(242)
	hero.blood_drinks = 20
	hero.skills.restore([Player.Blood.PARRY, Player.Blood.PARRY], 20)
	for i in 82:
		await physics_frame
		shot = current_scene.get_node_or_null("Quarrel") as BOLT
		if shot and shot.position.x <= hero.position.x + 37:
			break
	Input.action_press("attack")
	await _frames(7)
	Input.action_release("attack")
	if not _check(shot and shot.reflected and hunter._stun == 0 and hero.health == initial, "Parry turns a bolt back"):
		return
	await _frames(29)
	if not _check(hunter.health == 42 and not hunter.is_drainable() and hunter._stun == 0,
			"A reflected bolt hurts without stunning or opening an instant bite"):
		return
	hunter.take_damage(20, "sword")
	if not _check(hunter.is_drainable() and hunter.begin_drain(), "One more strike opens the bite"):
		return

	await _start(230)
	await _frames(40)
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(12, 118)
	wall.position = hero.position + Vector2(100, -59)
	wall.add_child(shape)
	current_scene.add_child(wall)
	await _frames(140)
	if not _check(hero.health == initial and not hunter._bow.visible and not current_scene.has_node("Quarrel"),
			"Cover stops the shot and prevents another windup"):
		return

	await _start(36)
	await _frames(27)
	if not _check(hero.health == initial - hunter.attack_damage and not hunter._bow.visible, "Draw a cutlass in melee"):
		return
	await _start(43)
	hero.blood_drinks = 5
	hero.buy_skill(Player.Blood.PARRY)
	await _frames(16)
	Input.action_press("attack")
	await _frames(7)
	Input.action_release("attack")
	if not _check(hunter._stun > 0 and hero.health == initial, "A timed sword stroke deflects the cutlass"):
		return
	await _start(210)
	await _frames(19)
	hunter.take_damage(20, "sword")
	await _frames(4)
	if not _check(not hunter._bow.visible and hunter._animation == &"hurt", "Sword interrupts the draw"):
		return
	await _frames(37)
	if not _check(not current_scene.has_node("Quarrel"), "Interrupted bolt never leaves the bow"):
		return
	await _start(40)
	hunter._cooldown = 4
	await _frames(4)
	Input.action_press("attack")
	for tick in 104:
		await physics_frame
		if hunter._deflect > 0:
			break
	Input.action_release("attack")
	if not _check(hunter._deflect > 0 and hunter.health == 37 and hunter.blood_value() == 2,
			"Two hits land and the hunter deflects the third held swing"):
		return
	await _frames(24)
	if not _check(hero.health == initial - hunter.attack_damage and hunter._guard_delay > 2.5,
			"A visible countercut punishes repeated attacks"):
		return
	hunter.take_damage(20, "sword")
	if not _check(hunter.health == 17, "The next hit can land during recovery"):
		return

	await _start(38)
	hunter._cooldown = 6
	await _frames(5)
	for tick in 3:
		Input.action_press("attack")
		await _frames(4)
		Input.action_release("attack")
		await _frames(52)
	if not _check(hunter.health == 17 and hunter._guard_delay <= 0, "Deliberately spaced swings are not deflected"):
		return
	await _start(42)
	await _frames(5)
	hunter.take_damage(5, "sword")
	hero.position.x = hunter.position.x - 435
	var start := hunter.position.x
	await _frames(105)
	if not _check(hunter.engaged and not hunter.pursuing, "Retreat has a grace period"):
		return
	await _frames(30)
	if not _check(hunter.pursuing and hunter.velocity.x < -Player.SPEED, "Pursuit overrides the crossbow beyond sight"):
		return
	for i in 150:
		await physics_frame
		if not hunter.pursuing:
			break
	if not _check(hunter.position.x < start - 300 and not hunter.pursuing and hunter.engaged, "Chase until back within reach"):
		return
	hero.position.x = 1140
	await _frames(132)
	if not _check(hunter.pursuing and hunter.velocity.x > Player.SPEED, "A second retreat triggers pursuit in reverse"):
		return
	await _start(40)
	await _frames(4)
	hunter.take_damage(58, "sword")
	await _frames(15)
	hero.blood_drinks = 4
	if not _check(hero._try_start_feed(), "Bite the hunter"):
		return
	await _frames(40)
	if not _check(hero.blood_drinks == 6 and hero.skills.points(6) == 1, "Exactly two drops for a successful bite"):
		return
	print("Hunter passed: pursuit, anti-spam guard, counters, aim, flight, crouch, jump, cover, both parries, bite, cutlass and interruption.")
	quit()


func _start(gap: float) -> void:
	change_scene_to_file("res://scenes/levels/03_grand_gallery.tscn")
	await scene_changed
	hero = current_scene.player
	initial = hero.health
	var foes := current_scene.get_node("Enemies")
	for guard in foes.get_children():
		guard.queue_free()
	hunter = SCENE.instantiate()
	hunter.position = Vector2(1140, 576)
	hero.position = hunter.position - Vector2(gap, 0)
	foes.add_child(hunter)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(ok: bool, message: String) -> bool:
	if not ok:
		printerr("FAIL: ", message)
		quit(1)
	return ok
