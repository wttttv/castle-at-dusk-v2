extends SceneTree

const Book := preload("res://scripts/castle_save.gd")
const Special := preload("res://scripts/special_run.gd")
const Wing := preload("res://tests/support/wing_driver.gd")
const Duel := preload("res://tests/support/duel_driver.gd")
const Captain := preload("res://tests/support/captain_driver.gd")
var scratch := "user://rush-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var book := root.get_node("CastleSave")
	book._path = scratch
	var race := Special.new()
	race.kind = Special.Kind.RUSH
	change_scene_to_file(Book.MENU)
	await scene_changed
	if not _expect(not current_scene.has_node("Rush") and race.enter(self) == ERR_UNAUTHORIZED, "No race before winning"):
		return
	book.victory(794.4)
	change_scene_to_file(book.level_path(9))
	await scene_changed
	current_scene.player.blood_drinks = 5
	current_scene.elapsed = 106
	book.teach("Сохранённая подсказка")
	current_scene.main_menu()
	await scene_changed
	var saved: Dictionary = book.run.duplicate(true)
	current_scene.get_node("Rush").pressed.emit()
	current_scene.get_node("Dialog")._list.get_node("Accept").pressed.emit()
	await scene_changed
	await _frames(7)
	if not _expect(current_scene.chapter == 2 and current_scene.boss.active and current_scene.session.race(), "Race starts at captain"):
		return
	var before: float = current_scene.elapsed
	current_scene.player.take_damage(999)
	await scene_changed
	await _frames(7)
	if not _expect(current_scene.chapter == 2 and current_scene.elapsed > before + 5.0
		and current_scene.deaths == 1 and current_scene.boss.active, "Death costs time and repeats only the duel"):
		return
	var wing := Wing.new()
	var duel := Duel.new()
	var stage: Node
	var visited := []
	var started := 0
	for tick in 36000:
		await physics_frame
		if not current_scene:
			wing.release()
			continue
		if current_scene != stage:
			stage = current_scene
			visited.append(stage.chapter)
			wing = Wing.new()
			started = tick
			print("  ", stage.session.index + 1, "  ", stage.level_title, "  ", snappedf(stage.elapsed, 0.1))
			if not _expect(stage.player.blood_drinks == 60 + stage.session.index * 3 and
					stage.player.rank(Book.Blood.DASH) == 2 and stage.player.health == stage.player.max_health, "Heal, carry and recharge"):
				return
			for actor in stage.get_node("Enemies").get_children():
				if actor != stage.boss and not _expect(not actor.is_visible_in_tree() and not actor.can_process(), "No other enemies"):
					return
		if stage.finished:
			break
		if not _expect(book.run == saved and stage.deaths <= 4 and tick - started < 6500, "Stall, excessive deaths or overwritten save"):
			return
		if stage._between or not is_instance_valid(stage.boss) or not stage.boss.active:
			wing.release()
		elif stage.chapter == 2:
			Captain.drive(stage.boss, stage.player)
		elif stage.chapter == 5:
			duel.drive(stage.boss, stage.player)
		else:
			wing.drive(stage, stage.player)
	wing.release()
	if not _expect(stage.finished and visited == Special.ORDER and stage.kills == 8
			and stage.get_node("HUD/Finish").visible and book.rush_best == roundi(stage.elapsed)
			and stage.player.blood_drinks == 84, "All eight opponents, timer and drops"):
		return
	var best: int = book.rush_best
	stage.get_node("HUD/Finish/Copy/Restart").pressed.emit()
	await scene_changed
	await _frames(7)
	if not _expect(current_scene.chapter == 2 and current_scene.deaths == 0 and current_scene.elapsed < 0.5
			and current_scene.kills == 0 and current_scene.player.blood_drinks == 60, "New race starts clean"):
		return
	current_scene.main_menu()
	await scene_changed
	book.finish_rush(best + 17)
	book.restore()
	if not _expect(book.run == saved and book.best_seconds == 794 and book.rush_best == best
			and current_scene.has_node("Rush"), "Campaign, lessons and both records persist"):
		return
	current_scene.get_node("Start").pressed.emit()
	await scene_changed
	if not _expect(current_scene.chapter == 9 and not current_scene.session, "Continue returns to the original chapter"):
		return
	DirAccess.remove_absolute(scratch)
	print("Rush passed: locked start, penalty, eight input-driven victories, replay and two independent records. ", best, " seconds.")
	quit(0)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", message, " in ", current_scene.name)
		if FileAccess.file_exists(scratch):
			DirAccess.remove_absolute(scratch)
		quit(1)
	return condition
