extends SceneTree

const Player := preload("res://scripts/player.gd")
const Blood := Player.Blood
const Enemy := preload("res://scripts/melee_enemy.gd")
const BASEMENT := "res://scenes/levels/01_basement.tscn"
const HUNTRESS := preload("res://scenes/enemies/huntress.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file(BASEMENT)
	await scene_changed
	var hero: Player = current_scene.player
	var hud := current_scene.get_node("HUD")
	var menu := hud.get_node("Pause")
	var frozen: float = current_scene.elapsed
	if not _check("Сила" in hud._skill_key.text and "O" in hud._skill_key.text, "Show the skill shortcut in play"):
		return
	await _shortcut()
	if not _check(paused and menu.has_node("Dialog") and not menu.get_node("Shade").visible
			and current_scene.elapsed == frozen, "Physical O opens skills from the fight and freezes time"):
		return
	await _shortcut(true)
	if not _check(paused and menu.get_node("Dialog").visible, "Held key does not toggle the panel"):
		return
	await _shortcut()
	if not _check(not paused and not menu.visible and not menu.has_node("Dialog"), "Second O returns directly to play"):
		return
	hud._skills.pressed.emit()
	await _frames(3)
	menu.get_node("Dialog")._list.get_node("Back").pressed.emit()
	await _frames(2)
	if not _check(not paused and not menu.visible, "Crest shortcut and Done"):
		return
	hero.blood_drinks = 3
	if not _check(hero.bite_interval() == 4.0 and not hero.dash_unlocked(), "Thirst precedes the dash"):
		return
	hero.blood_drinks = 8
	if not _check(hero.dash_unlocked() and not hero.choose_form(Blood.WING) and hero.dash_form() == "",
			"Base dash has no early specializations"):
		return
	menu._open()
	menu._blood_button.pressed.emit()
	await _frames(3)
	var dialog := menu.get_node("Dialog")
	if not _check(dialog.find_child("wing", true, false).disabled and dialog._list.get_node("Back").has_focus(),
			"Locked path is readable and keyboard focus stays on Back"):
		return
	dialog.close()
	menu._resume()
	hero.position.x = 170
	await _frames(4)
	Input.action_press("feed")
	await _frames(2)
	Input.action_release("feed")
	await _frames(36)
	if not _check(hero.blood_drinks == 9 and hero.dash_form() == Blood.FANG and hero.feed_cooldown_remaining < 4.0
			and hud.dash_icon.texture_progress == Blood.ICONS[Blood.FANG], "A real ninth bite unlocks Fang and its icon"):
		return
	var holder := current_scene.get_node("Enemies")
	for enemy in holder.get_children():
		enemy.queue_free()
	await _frames(2)
	var guard := HUNTRESS.instantiate() as Enemy
	guard.passive = true
	guard.patrol_radius = 0
	guard.position = Vector2(157, 960)
	holder.add_child(guard)
	hero.position = Vector2(99, 960)
	hero.health = 60
	await _frames(3)
	await _dash()
	if not _check(guard.health == 30 and hero.health == 65 and not hero.repeat_ready(),
			"Fang contacts once for 20 and restores 5 HP"):
		return
	menu._open()
	menu._blood_button.pressed.emit()
	await _frames(4)
	dialog = menu.get_node("Dialog")
	var wing := dialog.find_child("wing", true, false) as Button
	wing.pressed.emit()
	var save := root.get_node("CastleSave")
	if not _check(hero.dash_form() == Blood.WING and save.run.form == Blood.WING and hero.dash_readiness() < 0.3,
			"Changing technique preserves the cooldown and saves the choice"):
		return
	dialog.close()
	menu._resume()
	hero.position = Vector2(99, 960)
	hero.velocity = Vector2.ZERO
	guard.grant_ward()
	await _frames(94)
	Input.action_press(&"dash")
	await _frames(5)
	Input.action_release(&"dash")
	if not _check(hero._wing_age > 0 and hero.sprite.self_modulate.a < 0.4 and not hero._dash_particles.emitting,
			"Wing turns into a flock during the first dash"):
		return
	await _frames(8)
	if not _check(hero.repeat_ready() and hero.dash_readiness() == 1 and is_instance_valid(guard._ward)
			and guard.health == 30 and hero.health == 65, "No damage or free healing through a shield"):
		return
	Input.action_press(&"move_left")
	await _dash()
	Input.action_release(&"move_left")
	if not _check(hero._wing_facing == -1 and hero._wing_age > 0 and hero.sprite.self_modulate.a >= 0.95,
			"Second flock turns and the body is visible again"):
		return
	if not _check(hero.position.x < 130 and not hero.repeat_ready() and not hero._try_start_dash(1)
			and hero.dash_cooldown_remaining > 1, "Reverse once without chaining a third dash"):
		return
	await _frames(96)
	if not _check(hero._wing_age < 0, "Flock disperses"):
		return
	save.set_option("motion", false)
	await _dash()
	if not _check(hero._wing_age < 0 and not hero._dash_particles.emitting, "No flock in reduced motion"):
		return
	save.set_option("motion", true)
	await _frames(46)
	if not _check(not hero.repeat_ready() and not hero._try_start_dash(1), "Missed second press cannot be banked"):
		return
	hero.blood_drinks = 24
	hero.health = 80
	hero.receive_hit(14, 1)
	if not _check(hero.health == 68 and hero.sword_damage() == 22 and Blood.next_goal(24) == 0,
			"Edge and armor finish the path"):
		return
	hero.recover_from_fall()
	if not _check(hero.health == 53, "Armor does not cancel the cost of a fall"):
		return
	current_scene._load_level(save.level_path(2), "advance")
	await scene_changed
	await _frames(3)
	if not _check(current_scene.player.dash_form() == Blood.WING and current_scene.player.blood_drinks == 24,
			"Keep the path across levels"):
		return
	save.resume_run()
	await scene_changed
	await _frames(2)
	if not _check(current_scene.player.dash_form() == Blood.WING and not current_scene.player.repeat_ready(),
			"Continue restores the chosen form, never a free repeat"):
		return
	save.run.erase("form")
	save.resume_run()
	await scene_changed
	if not _check(current_scene.player.dash_form() == Blood.FANG, "Old saves default to Fang"):
		return
	current_scene.new_game()
	await scene_changed
	if not _check(current_scene.player.dash_form().is_empty() and current_scene.player.blood_drinks == 0,
			"New game clears all bonuses"):
		return
	print("Blood path passed: milestones, pause, two forms, ward, cooldowns, armor, fall, save and reset.")
	quit(0)


func _shortcut(repeat := false) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_O
		event.pressed = down
		event.echo = repeat and down
		Input.parse_input_event(event)
		await _frames(3)


func _dash() -> void:
	Input.action_press(&"dash")
	await _frames(3)
	Input.action_release(&"dash")
	await _frames(10)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", message)
		quit(1)
	return condition
