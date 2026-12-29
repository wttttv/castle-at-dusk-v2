extends SceneTree

const Blood := preload("res://scripts/blood_path.gd")
const Keeper := preload("res://scripts/crown_guardian.gd")
const Duel := Keeper.Duel
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var book := root.get_node("CastleSave")
	for chapter in [12, 13, 14, 15, 16, 17]:
		for trained in [false, true]:
			change_scene_to_file(book.level_path(chapter))
			await scene_changed
			var keeper: Keeper = current_scene.guardian
			var hero = current_scene.player
			hero.position = current_scene._gate
			await _frames(4)
			hero.blood_drinks = 45
			if trained:
				for i in 3:
					hero.buy_skill(Blood.PARRY)
			hero.position = keeper.position - Vector2(48, 0)
			await _frames(3)
			keeper._turn = 1
			keeper._aim()
			var ranged: bool = chapter == 16
			_expect(keeper.duel.melee() != ranged, "Distance or weapon chosen")
			while keeper._duration - keeper._elapsed > 0.06:
				await physics_frame
			if ranged:
				await _frames(4)
			var life: int = hero.health
			Input.action_press("attack")
			await _frames(2)
			Input.action_release("attack")
			await _frames(7)
			if not trained:
				_expect(hero.health < life and not hero._riposte, "Untrained guard fails")
			elif ranged:
				_expect(hero.health == life and not hero._riposte and keeper._stun == 0
					and keeper.health == keeper.max_health - 24, "Paper reflects without a melee reward")
			else:
				_expect(hero.health == life and hero._riposte and keeper._stun > 0.4
					and not keeper.guard_up and keeper.move == Keeper.Move.REST, "Interrupt the strike and expose the boss")
	if not failed:
		print("Guardian melee passed: vine, clock hand, claws, hammer, ice sword and reflected paper with and without training.")
	quit(1 if failed else 0)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", current_scene.name, " ", message)
		failed = true
