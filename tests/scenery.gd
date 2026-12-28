extends SceneTree

var _checked := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var book := root.get_node("CastleSave")
	for chapter in book.ROUTE:
		change_scene_to_file(book.level_path(chapter))
		await scene_changed
		await process_frame
		var room := current_scene
		var glass := room.get_node_or_null("Windows")
		var openings: Array = glass.get_children() if glass else []
		if not _check(room.has_windows == (openings.size() > 0), "Exposure and windows agree"):
			return
		if chapter != 1 and not _check(not room.get_node("HUD")._hint.visible, "No opening instructions"):
			return
		for pane in openings:
			var rect := Rect2(pane.position - pane.opening * Vector2(0.5, 1), pane.opening)
			if not _check(glass.z_index < room.get_node("Decor").z_index, "Window depth"):
				return
			for other in openings:
				if other == pane:
					continue
				var bounds := Rect2(other.position - other.opening * Vector2(0.5, 1), other.opening)
				if not _check(not rect.intersects(bounds), "Window overlap %s / %s" % [pane.name, other.name]):
					return
			for light in room.get_node("Decor").get_children():
				if light.has_node("Light") and not _check(not rect.intersects(Rect2(light.position - Vector2(13, 20), Vector2(26, 40))), "Lamp in glass"):
					return
		for light in room.get_node("Decor").get_children():
			if not light.has_node("Light") or light.support <= 0:
				continue
			var foot: Vector2 = light.position + Vector2.DOWN * light.support
			var grounded := false
			for block in room.get_node("Terrain").get_children():
				if foot.x >= block.position.x and foot.x <= block.position.x + block.size.x and absf(foot.y - block.position.y) <= 2:
					grounded = true
			if not _check(grounded, "Unsupported post %s at %s" % [light.name, foot]):
				return
			_checked += 1
	print("Scenery passed: 14 entrances, windows, illumination layers and %d lamp posts." % _checked)
	quit()


func _check(ok: bool, message: String) -> bool:
	if not ok:
		printerr("FAIL: ", current_scene.name, " ", message)
		quit(1)
	return ok
