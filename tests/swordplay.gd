extends SceneTree

const Player := preload("res://scripts/player.gd")
const Enemy := preload("res://scripts/melee_enemy.gd")
var hero: Player
var parries := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file("res://scenes/levels/01_basement.tscn")
	await scene_changed
	hero = current_scene.player
	hero.blood_drinks = 5
	hero.buy_skill(Player.Blood.PARRY)
	var guard: Enemy = current_scene.get_node("Enemies/PassageHuntress")
	for foe in current_scene.get_node("Enemies").get_children():
		if foe != guard:
			foe.queue_free()
	guard.position = hero.position + Vector2(36, 0)
	guard._jump_attack_in = 20
	hero.parried.connect(func(): parries += 1)
	for i in 45:
		await physics_frame
		if guard._state == Enemy.State.ATTACK and guard._elapsed >= guard.wind_up - 0.08:
			break
	if not _check(guard._telegraph, "Spear telegraph is visible before damage"):
		return
	Input.action_press("attack")
	await _frames(8)
	if not _check(parries == 1 and hero.health == 85 and guard._state == Enemy.State.HURT
			and guard._animation == &"stun" and guard._stun > 0.4
			and hero.sprite.frame in range(Player.COUNTER_FRAME, Player.COUNTER_FRAME + 8),
			"Guard timing staggers the attacker and raises the vampire's blade"):
		return
	var frames := {}
	for tick in 36:
		frames[guard._sprite.frame_coords.x] = true
		await physics_frame
	if not _check(frames.size() == 8 and guard._stun == 0.0, "Full stagger animation completes once"):
		return
	if not _check(guard.health == 10 and hero.sprite.frame in Player.FRAMES.riposte
			and not hero.can_parry(guard.position.x), "Held sword chains without a second guard"):
		return
	Input.action_press("feed")
	await _frames(2)
	Input.action_release("feed")
	Input.action_release("attack")
	await _frames(42)
	if not _check(hero.blood_drinks == 7 and hero.health == 100, "Queued bite beats repeat attack"):
		return
	hero.receive_hit(15, 1)
	hero.receive_hit(25, 1)
	if not _check(hero.health == 85, "Overlapping hits leave one recovery interval"):
		return
	await _frames(28)
	hero.receive_hit(15, -1)
	if not _check(hero.health == 70, "Damage protection ends"):
		return
	change_scene_to_file("res://scenes/levels/03_grand_gallery.tscn")
	await scene_changed
	hero = current_scene.player
	hero.blood_drinks = 20
	hero.skills.restore([Player.Blood.PARRY, Player.Blood.PARRY], 20)
	var mage: Enemy = current_scene.get_node("Enemies/EastBalconyMage")
	for other in current_scene.get_node("Enemies").get_children():
		if other != mage:
			other.queue_free()
	hero.position = mage.position - Vector2(260, 0)
	hero.parried.connect(func(): parries += 1)
	for i in 110:
		await physics_frame
		var bolt := current_scene.get_node_or_null("Fireball")
		if bolt and bolt.position.x < hero.position.x + 34:
			Input.action_press("attack")
			break
	await _frames(9)
	Input.action_release("attack")
	if not _check(parries == 2 and hero.health == hero.max_health and mage._animation != &"stun" and mage._stun == 0.0, "A fresh attack reflects the projectile"):
		return
	await _frames(46)
	if not _check(mage.health == 0, "Reflected fireball reaches the caster"):
		return
	print("Swordplay passed: parry, return stroke, feed priority, grace and reflected fireball.")
	quit()


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(ok: bool, message: String) -> bool:
	if not ok:
		printerr("FAIL: ", message)
		quit(1)
	return ok
