extends SceneTree

const Book := preload("res://scripts/castle_save.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var save := root.get_node("CastleSave")
	var before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var path: String = Book.MENU
	var titles := {}
	for chapter in [0] + Book.ROUTE:
		if chapter != 0 and not _check(path == save.level_path(chapter), "Route and Continue lead to the same scene"):
			return
		var packed := load(path) as PackedScene
		if not _check(packed != null, "Load " + path):
			return
		var room := packed.instantiate()
		if chapter == 0:
			path = save.level_path(1)
		else:
			if not _check(room.chapter == chapter and not room.level_title.is_empty() and not titles.has(room.level_title),
					"Unique title and chapter for " + path):
				room.free()
				return
			titles[room.level_title] = true
			if not _check(room.has_node("CheckpointAnchor") == (chapter not in [1, 3]),
					"Checkpoint matches save rules in " + path):
				room.free()
				return
			path = room.next_level
		# A failed or cancelled scene switch frees the room before _ready.
		room.free()
	await process_frame
	var after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	if not _check(path.is_empty() and after == before, "No hanging exits or orphaned nodes (%d -> %d)" % [before, after]):
		return
	print("Scene lifetime passed: title, 14 linked rooms, distinct labels, anchors and off-tree cleanup.")
	quit(0)


func _check(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", message)
		quit(1)
	return condition
