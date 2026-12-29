extends SceneTree

## Give every attack its own fresh arena. Approach from the left with no
## passive damage reductions. The same key press should do nothing before
## learning the parry, then stun the boss and arm exactly one counter.
const Keeper := preload("res://scripts/crown_guardian.gd")
const King := preload("res://scripts/throne_regent.gd")
const Captain := preload("res://scripts/gate_captain.gd")
const Blade := Keeper.Duel
const Player := preload("res://scripts/player.gd")
enum Defense { NONE, EVADE, PARRY }
var hero: Player
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.get_node("CastleClock").process_mode = Node.PROCESS_MODE_DISABLED
	for mode in [Defense.NONE, Defense.EVADE, Defense.PARRY]:
		await _charge(mode)
		await _sceptre(mode)
		await _hands(mode)
		await _swoop(mode)
	await _roots()
	if not failures:
		print("Court weapons passed: captain, sceptre, two clock hands, passing talons and timed roots.")
	quit(1 if failures else 0)


func _room(chapter: int, mode: Defense) -> void:
	var book := root.get_node("CastleSave")
	change_scene_to_file(book.level_path(chapter))
	await scene_changed
	hero = current_scene.player
	if mode == Defense.PARRY:
		hero.blood_drinks = 45
		for i in 3:
			hero.buy_skill(Player.Blood.PARRY)
	if chapter >= 12:
		hero.position = current_scene._gate
		await _wait(5)


func _defend(mode: Defense, duck := false) -> void:
	# The player has 0.135 s of guard. Turn the first six frames of that
	# interval into an attack in both the trained and the untrained trial.
	if mode == Defense.EVADE:
		Input.action_press("crouch" if duck else "jump")
	else:
		Input.action_press("attack")
	await _wait(12 if mode != Defense.EVADE else 24)
	for key in ["attack", "jump", "crouch"]:
		Input.action_release(key)


func _outcome(mode: Defense, boss: Node, label: String) -> void:
	if mode == Defense.NONE:
		_expect(hero.health < hero.max_health and current_scene.parries == 0, label + " connects")
	elif mode == Defense.EVADE:
		_expect(hero.health == hero.max_health and current_scene.parries == 0, label + " dodge")
	else:
		_expect(hero.health == hero.max_health and current_scene.parries == 1
			and boss._stun > 0 and not boss.guard_up and hero._riposte, label + " counter")


func _charge(mode: Defense) -> void:
	await _room(2, mode)
	var guard: Captain = current_scene.captain
	hero.position = guard.position + Vector2.LEFT * 148
	guard.health = guard.max_health / 2
	var origin := guard.position.x
	for tick in 45:
		await physics_frame
		if guard._rush:
			break
	_expect(guard._rush and not guard._bash and guard._telegraph, "Captain changes stance")
	await _wait(17)
	_expect(guard.position.x > origin + 30, "Steps back before rushing")
	for tick in 40:
		if guard._strike_time - guard._elapsed < (0.21 if mode == Defense.EVADE else 0.08):
			break
		await physics_frame
	await _defend(mode)
	_expect(guard.position.x < origin - 80, "Closes the gap")
	_outcome(mode, guard, "Charge")


func _sceptre(mode: Defense) -> void:
	await _room(5, mode)
	var boss: King = current_scene.regent
	for enemy in current_scene.get_node("Enemies").get_children():
		if enemy != boss:
			enemy.queue_free()
	hero.position = boss.position - Vector2(59, 0)
	for tick in 205:
		await physics_frame
		if boss._ritual == King.Ritual.THRUST:
			break
	_expect(boss._ritual == King.Ritual.THRUST and boss.guard_up, "Thrust before nearby cast")
	for tick in 55:
		if boss.wind_up_time() - boss._elapsed < (0.20 if mode == Defense.EVADE else 0.08):
			break
		await physics_frame
	await _defend(mode)
	_outcome(mode, boss, "Sceptre")
	if mode == Defense.PARRY:
		_expect(boss._ritual == King.Ritual.EXPOSED, "Opening after interrupt")
	await _wait(73)
	_expect(boss._ritual == King.Ritual.CAST and boss.magic.kind == King.Magic.Spell.FIRE,
		"Continue the spell pattern without repeated thrusts")


func _hands(mode: Defense) -> void:
	await _room(13, mode)
	var keeper: Keeper = current_scene.guardian
	hero.position = keeper.position - Vector2(56,0)
	keeper._turn = 1
	keeper._aim()
	_expect(keeper.duel.kind == Blade.Kind.HOUR and not keeper._orb_pending, "No orb inside the clock combo")
	for tick in 58:
		await physics_frame
		if keeper._duration - keeper._elapsed < 0.20:
			break
	Input.action_press("jump")
	await _wait(21)
	Input.action_release("jump")
	await _wait(15)
	_expect(hero.health == hero.max_health and keeper.duel.kind == Blade.Kind.MINUTE,
		"Leaping over the hour hand leaves the return strike active")
	for tick in 42:
		await physics_frame
		if keeper._duration - keeper._elapsed < 0.08:
			break
	await _defend(mode, true)
	_outcome(mode, keeper, "Minute hand")


func _swoop(mode: Defense) -> void:
	await _room(14, mode)
	var keeper: Keeper = current_scene.guardian
	hero.position = keeper.position - Vector2(245, 0)
	keeper._turn = 2
	keeper._aim()
	_expect(keeper.duel.kind == Blade.Kind.FLIGHT, "Flight from distance")
	for tick in 135:
		await physics_frame
		if keeper.move == Keeper.Move.RELEASE and keeper.position.x - hero.position.x < Blade.TALON_REACH + 38:
			break
	await _defend(mode, true)
	_outcome(mode, keeper, "Flight")
	if mode == Defense.PARRY:
		var place := keeper.position
		await _wait(21)
		_expect(keeper.move == Keeper.Move.REST and place == keeper.position, "Parry stops flight on contact")


func _roots() -> void:
	await _room(12, Defense.NONE)
	var keeper: Keeper = current_scene.guardian
	hero.position = keeper.position - Vector2(268, 0)
	keeper._turn = 2
	keeper._aim()
	var move := keeper.duel
	_expect(move.kind == Blade.Kind.BRIARS and move.targets.size() >= 4, "Advancing root line")
	hero.position.x = move.targets[3]
	for tick in 100:
		await physics_frame
		if keeper.move == Keeper.Move.RELEASE and keeper._elapsed > 2.8 * Blade.BLOOM_GAP:
			break
	_expect(hero.health == hero.max_health, "Unopened bud cannot hit")
	await _wait(7)
	_expect(hero.max_health - hero.health == keeper.attack_damage, "Third delay opens fourth bud")
	await _wait(84)
	_expect(not keeper.wave.visible, "No extra landing attack on a long root pattern")


func _wait(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(condition: bool, detail: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", current_scene.name, " ", detail, " HP ", hero.health, " pos ", hero.position)
