extends SceneTree

const Book := preload("res://scripts/castle_save.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var save := root.get_node("CastleSave")
	var before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var titles := {}
	for chapter in Book.LEVELS.size():
		var path: String = Book.MENU if chapter == 0 else save.level_path(chapter)
		if not _check(not path.is_empty(), "Missing route to chapter %d" % chapter):
			return
		var packed := load(path) as PackedScene
		if not _check(packed != null, "Load " + path):
			return
		var room := packed.instantiate()
		if chapter != 0:
			if not _check(room.chapter == chapter and not room.level_title.is_empty() and not titles.has(room.level_title),
					"Unique title and chapter for " + path):
				room.free()
				return
			titles[room.level_title] = true
			if not _check(room.has_node("CheckpointAnchor") == (chapter not in [1, 3]),
					"Checkpoint matches save rules in " + path):
				room.free()
				return
			# Both choices must rejoin at the same next chapter.
			var index := Book.ordinal(chapter)
			var expected: String = save.level_path(Book.ROUTE[index]) if index < Book.ROUTE.size() else ""
			if not _check(room.next_level == expected, "Wrong exit from " + path):
				room.free()
				return
			if chapter in Book.FORKS:
				for option in Book.FORKS[chapter]:
					if not _check(Book.ordinal(option) == index + 1, "Broken fork at " + path):
						room.free()
						return
		# A failed or cancelled scene switch frees the room before _ready.
		room.free()
	await process_frame
	var after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	if not _check(after == before, "No orphaned nodes (%d -> %d)" % [before, after]):
		return
	print("Scene lifetime passed: title, 17 linked rooms, distinct labels, anchors and off-tree cleanup.")
	quit(0)


func _check(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", message)
		quit(1)
	return condition
