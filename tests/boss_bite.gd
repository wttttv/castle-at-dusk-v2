extends SceneTree

const Player := preload("res://scripts/player.gd")
const Blood := Player.Blood
const Enemy := preload("res://scripts/melee_enemy.gd")
var hero: Player
var boss: Enemy
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.get_node("CastleClock").process_mode = Node.PROCESS_MODE_DISABLED
	for chapter in [2, 12, 13, 14, 15, 16, 17, 5]:
		await _prepare(chapter)
		hero.blood_drinks = 65
		hero.buy_skill(Blood.BITE)
		hero.buy_skill(Blood.BITE)
		_expect(not boss.is_drainable() and not hero._try_start_feed(), "Rank II is insufficient")
		hero.buy_skill(Blood.BITE)
		hero.buy_skill(Blood.WEAPON)
		hero.buy_skill(Blood.WEAPON)
		if chapter == 2:
			_expect(not boss.is_drainable() and not hero._try_start_feed(), "Captain's shield blocks biting")
			for i in 3:
				boss.take_damage(10, "sword")
		var before := boss.health
		hero.health = 42
		_expect(boss.is_drainable() and hero.nearby_blood() == boss, "One exposed boss is in reach")
		Input.action_press("feed")
		await _frames(3)
		Input.action_release("feed")
		var clock := boss._elapsed
		var point := boss.position
		await _frames(19)
		_expect(boss.is_being_drained() and hero._feed_target == boss and boss._elapsed == clock
			and point == boss.position and hero.health == 42 and boss.health == before, "Freeze attack, no early heal")
		await _frames(12)
		_expect(not boss.is_being_drained() and boss.health == before - 38 and hero.health == 57
				and hero.blood_drinks == 65 and hero.feed_cooldown_remaining > 3.8
				and hero.feed_cooldown_remaining < 4 and not hero._try_start_feed(), "25 × 1.5, 15 HP, four-second cooldown")
		print("  ", boss.name, " ", before - boss.health, " damage, ", hero.health - 42, " restored")
		if chapter != 5:
			boss.take_damage(999, "sword")
			boss.take_damage(999, "sword")
			_expect(hero.blood_drinks == 68 and current_scene._checkpoint_blood == 68,
					"Exactly three drops credited before the cleared gate is saved")
	await _prepare(12)
	hero.blood_drinks = 45
	hero.skills.restore([Blood.BITE, Blood.BITE, Blood.BITE], 45)
	var hp := boss.health
	_expect(hero._try_start_feed(), "Begin interruptible bite")
	await _frames(10)
	hero.receive_hit(8, -1)
	await _frames(25)
	_expect(not boss.is_being_drained() and boss._elapsed > 0.3 and boss.health == hp
		and hero._feed_time < 0 and hero.feed_cooldown_remaining == 0, "Interrupt releases the boss without granting a reward")
	if not failed:
		print("Boss bite passed: all eight bosses, weapon scaling, freeze, recovery, shield and interruption.")
	quit(1 if failed else 0)


func _prepare(chapter: int) -> void:
	change_scene_to_file(root.get_node("CastleSave").level_path(chapter))
	await scene_changed
	hero = current_scene.player
	boss = current_scene.boss
	for foe in current_scene.get_node("Enemies").get_children():
		if foe != boss:
			foe.queue_free()
	if chapter in [12, 13, 14, 15, 16, 17]:
		hero.position = current_scene._gate
		await _frames(6)
	elif chapter == 5:
		await _frames(55)
		hero.position = Vector2(1654, 524)
		await _frames(4)
	hero.position = boss.position - Vector2(41, 0)
	await _frames(5)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message, " in ", current_scene.name, " at ", hero.position, " / ", boss.position)
		failed = true
