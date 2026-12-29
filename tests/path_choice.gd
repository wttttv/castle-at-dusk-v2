extends SceneTree

const Book := preload("res://scripts/castle_save.gd")
const Blood := preload("res://scripts/blood_path.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var save := root.get_node("CastleSave")
	var screen := root.get_node("CastleScreen")
	for junction in Book.FORKS:
		for id in Book.FORKS[junction]:
			change_scene_to_file(save.level_path(junction))
			await scene_changed
			if junction == 2:
				current_scene.player.position = current_scene.get_node("CheckpointAnchor").position
				await _frames(4)
				for i in 4:
					current_scene.boss.take_damage(999, "sword")
			current_scene.player.blood_drinks = 20
			current_scene.player.buy_skill(Blood.DASH)
			current_scene._reach_exit(current_scene.player)
			await _frames(4)
			var panel := current_scene.get_node_or_null("PathChoice")
			if not _expect(paused and panel != null, "Pause for a real choice"):
				return
			var time: float = current_scene.elapsed
			for height in [856, 1540, 432]:
				screen.configure(height)
				await _frames(2)
				var bounds := Rect2(0, 0, 768, height)
				for button in panel._buttons + [panel._back]:
					if not _expect(bounds.encloses(button.get_global_rect()), "Card off the screen"):
						return
			if not _expect(time == current_scene.elapsed, "No time penalty for reading"):
				return
			panel._back.pressed.emit()
			await _frames(3)
			if not _expect(not paused and current_scene.chapter == junction, "Cancel"):
				return
			current_scene.player.position = current_scene.exit_area.position
			await _frames(5)
			panel = current_scene.get_node_or_null("PathChoice")
			if not _expect(panel and paused, "Can re-enter after backing out"):
				return
			if id >= 15:
				await _key(KEY_RIGHT)
				if not _expect(panel._buttons[1].has_focus(), "Right selects the second route"):
					return
				await _key(KEY_LEFT)
				if not _expect(panel._buttons[0].has_focus(), "Left returns to first route"):
					return
				await _key(KEY_RIGHT)
				_key(KEY_ENTER)
			else:
				panel.get_node("Panel/Route%d" % id).pressed.emit()
			await scene_changed
			if not _expect(not paused and current_scene.chapter == id and save.run.chapter == id
					and current_scene.player.rank(Blood.DASH) == 1 and current_scene.crown_count() == junction - 2,
					"Travel with equipment and previous shards"):
				return
			current_scene.player.position = current_scene._gate
			await _frames(5)
			if not _expect(save.run.point == Book.Point.GUARDIAN and save.resume_run() == OK, "Save chosen guardian"):
				return
			await scene_changed
			await _frames(4)
			if not _expect(current_scene.chapter == id and current_scene.guardian.active, "Resume correct court"):
				return
			current_scene.guardian.take_damage(999, "sword")
			if not _expect(save.run.point == Book.Point.CLEARED and save.resume_run() == OK, "Save clear"):
				return
			await scene_changed
			await _frames(4)
			if not _expect(not current_scene.exit_locked() and current_scene.crown_count() == junction - 1
					and current_scene.player.blood_drinks == 23, "One shard, three drops, open exit"):
				return
			current_scene._reach_exit(current_scene.player)
			await scene_changed
			if not _expect(current_scene.chapter == 6 + (junction - 2) * 2
					and current_scene.crown_count() == junction - 1, "Branches rejoin at the right level"):
				return
	print("Path choices passed: six doors, three window sizes, cancellation, resume at duel and exit, preserved loadout.")
	quit(0)


func _key(code: Key) -> void:
	for down in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.pressed = down
		Input.parse_input_event(key)
		await _frames(2)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", message, " in ", current_scene.name)
		quit(1)
	return condition
