extends SceneTree

const Player := preload("res://scripts/player.gd")
const Enemy := preload("res://scripts/melee_enemy.gd")
const Mage := preload("res://scripts/mage.gd")

var player: Player
var mage: Mage
var ally: Enemy


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _load_gallery()
	var initial := player.health
	await _frames(30)
	if not _check(is_instance_valid(ally._ward) and not is_instance_valid(mage._ward),
			"The mage protects the huntress, never itself"):
		return
	await _frames(98)
	if not _check(current_scene.has_node("Fireball") and player.health == initial,
			"The next cast launches a visible projectile before dealing damage"):
		return
	await _frames(60)
	if not _check(player.health == initial - mage.attack_damage and ally.health == ally.max_health,
			"The projectile passes through the ally and hits the vampire once"):
		return
	mage.passive = true
	await _frames(60)
	await _frames(100)
	if not _check(not ally.can_receive_ward() and is_instance_valid(ally._ward), "Only the sword breaks a persistent ward"):
		return
	for method in ["dash", "reflection", "stomp", ""]:
		if not _check(not ally.take_damage(999, method) and ally.health == ally.max_health and is_instance_valid(ally._ward),
				"No shield loss or damage from " + method):
			return

	player.position = ally.position - Vector2(34, 0)
	ally.health = 21
	ally.grant_ward()
	if not _check(not ally.is_drainable() and not ally.begin_drain(), "A ward blocks feeding"):
		return
	Input.action_press(&"attack")
	await _frames(3)
	Input.action_release(&"attack")
	await _frames(23)
	if not _check(ally.health == 21 and ally.is_drainable(), "One complete sword swing only breaks the ward"):
		return
	ally.take_damage(Player.ATTACK_DAMAGE)
	if not _check(ally.health == 1, "The next hit damages the exposed ally"):
		return
	ally.begin_drain()
	ally.grant_ward()
	if not _check(not is_instance_valid(ally._ward), "A ward cannot interrupt an ongoing drain"):
		return

	await _load_gallery()
	ally.queue_free()
	await _frames(15)
	if not _check(mage._state == Enemy.State.ATTACK, "A lone mage winds up a shot"):
		return
	mage.take_damage(Player.ATTACK_DAMAGE)
	await _frames(23)
	if not _check(not current_scene.has_node("Fireball") and mage.begin_drain(),
			"A sword hit interrupts the cast and leaves the mage drainable"):
		return
	mage.finish_drain()
	await _frames(2)
	if not _check(mage.health == 0 and mage.collision_layer == 0, "Finishing the bite removes the mage hitbox"):
		return
	await _frames(58)
	if not _check(not is_instance_valid(mage) and not current_scene.has_node("Fireball"),
			"Defeated mages turn to ash and cannot fire"):
		return

	await _load_gallery()
	ally.queue_free()
	await _frames(40)
	var bolt := current_scene.get_node_or_null("Fireball")
	if not _check(bolt != null, "A lone mage fires without a shield target"):
		return
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(8, 92)
	wall.add_child(shape)
	wall.position = mage.position - Vector2(110, 46)
	current_scene.add_child(wall)
	await _frames(120)
	if not _check(not is_instance_valid(bolt) and player.health == initial and mage._state == Enemy.State.GUARD,
			"Stone stops a moving fireball and blocks new casts"):
		return

	await _load_gallery()
	ally.queue_free()
	mage.position = Vector2(1140, 576)
	player.position = mage.position - Vector2(424, 0)
	await _frames(28)
	if not _check(current_scene.has_node("Fireball"), "A mage can now fire at 424 pixels in under half a second"):
		return
	await _frames(100)
	if not _check(player.health == initial - mage.attack_damage and current_scene.has_node("Fireball"),
			"The long shot hits and the second cast is already on its way"):
		return

	await _load_gallery()
	ally.queue_free()
	await _frames(64)
	Input.action_press(&"jump")
	await _frames(24)
	Input.action_release(&"jump")
	await _frames(25)
	if not _check(player.health == initial and current_scene.has_node("Fireball"),
			"Jumping clears the shot without changing its course"):
		return
	await _load_gallery()
	ally.queue_free()
	player.position = mage.position - Vector2(102, 0)
	await _frames(29)
	if not _check(is_instance_valid(mage._ward) and mage._ward_cooldown > 6 and not mage.begin_drain(),
			"Up close a lone mage casts its own ward"):
		return
	var before := mage.health
	for source in ["dash", "reflection", "stomp"]:
		if not _check(not mage.take_damage(30, source) and is_instance_valid(mage._ward), "Only steel breaks a self-ward"):
			return
	mage.take_damage(30, "sword")
	await _frames(2)
	if not _check(not is_instance_valid(mage._ward) and mage.health == before, "Sword removed ward, no spillover"):
		return
	await _frames(94)
	if not _check(not is_instance_valid(mage._ward) and mage._ward_cooldown > 4, "No repeated self-buff during recovery"):
		return
	print("Mage passed: self-ward, ally selection, long range, persistent ward, sword, feeding, interruption, projectile, cover and dodge.")
	quit(0)


func _load_gallery() -> void:
	change_scene_to_file("res://scenes/levels/03_grand_gallery.tscn")
	await scene_changed
	player = current_scene.get_node("Vampire")
	mage = current_scene.get_node("Enemies/EastBalconyMage")
	ally = current_scene.get_node("Enemies/EastBalconyHuntress")
	for other in current_scene.get_node("Enemies").get_children():
		if other != ally and other != mage:
			other.queue_free()
	ally.passive = true
	ally.patrol_radius = 0.0
	player.position = mage.position - Vector2(286, 0)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", message)
		quit(1)
	return condition
