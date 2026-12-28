extends SceneTree

const BASEMENT := "res://scenes/levels/01_basement.tscn"
const HUNTRESS := preload("res://scenes/enemies/huntress.tscn")
const KNIGHT := preload("res://scenes/enemies/terrible_knight.tscn")
const Player := preload("res://scripts/player.gd")
const Enemy := preload("res://scripts/melee_enemy.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not _check(change_scene_to_file(BASEMENT) == OK, "Load the basement"):
		return
	await scene_changed
	var player: Player = current_scene.get_node("Vampire")
	var enemies := current_scene.get_node("Enemies")
	for enemy in enemies.get_children():
		enemy.queue_free()
	await physics_frame
	var huntress := _spawn(HUNTRESS, enemies, 143.0)
	var knight := _spawn(KNIGHT, enemies, 220.0)
	player.position = Vector2(99, 960)
	player.health = 60
	player.blood_drinks = 20
	player.skills.restore([Player.Blood.DASH, Player.Blood.DASH], 20)
	await _frames(4)
	var huntress_x := huntress.position.x
	var knight_x := knight.position.x
	await _dash()
	await _frames(8)
	if not _check(player._dash_time < 0.0 and absf(player.position.x - knight_x) < 16.0,
			"The dash ends while the two bodies are still overlapping"):
		return
	await _frames(18)
	if not _check(is_equal_approx(huntress.position.x, huntress_x) and is_equal_approx(knight.position.x, knight_x),
			"Neither enemy is pushed during the dash or when it ends"):
		return
	if not _check(player.position.x > knight_x + 20.0 and player.collision_mask == 5
			and player.get_collision_layer_value(2),
			"The vampire crosses both enemies and regains solid collisions once clear"):
		return
	if not _check(huntress.health == huntress.max_health - 10 and knight.health == knight.max_health - 10
			and player.health == 66, "Each enemy takes one hit and restores 3 HP"):
		return

	huntress.queue_free()
	knight.queue_free()
	player.position = Vector2(99, 960)
	player.velocity = Vector2.ZERO
	var exit: Area2D = current_scene.get_node("Exit")
	exit.position = Vector2(155, 925)
	await _frames(95)
	var basement := current_scene
	await _dash()
	await _frames(8)
	if not _check(current_scene != basement and current_scene.get("chapter") == 2,
			"The exit detects the vampire during the dash"):
		return
	print("Dash phasing passed: both enemy types, ending in overlap, damage and healing, exit detection.")
	quit(0)


func _spawn(scene: PackedScene, parent: Node, x: float) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.passive = true
	enemy.patrol_radius = 0.0
	enemy.position = Vector2(x, 960)
	parent.add_child(enemy)
	return enemy


func _dash() -> void:
	Input.action_press(&"dash")
	await _frames(3)
	Input.action_release(&"dash")


func _frames(count: int) -> void:
	for _index in range(count):
		await physics_frame


func _check(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", message)
		quit(1)
	return condition
