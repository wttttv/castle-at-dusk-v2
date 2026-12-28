extends SceneTree

var _checked := 0
var _turrets := 0
var _chains := 0
var _drains := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var book := root.get_node("CastleSave")
	var props := load("res://scripts/castle_prop.gd")
	for chapter in book.ROUTE:
		change_scene_to_file(book.level_path(chapter))
		await scene_changed
		await process_frame
		var room := current_scene
		var glass := room.get_node_or_null("Windows")
		var openings: Array = glass.get_children() if glass else []
		if not _check(room.has_windows == (openings.size() > 0), "Exposure and windows agree"):
			return
		if not _check(not room.get_node("HUD")._hint.visible, "No opening instructions"):
			return
		var architecture := room.get_node_or_null("Architecture")
		if architecture:
			for turret in architecture.get_children():
				if turret.roof_height <= 0 or not turret.slit_window:
					continue
				var center: float = turret.position.x + turret.size.x * 0.5
				_turrets += 1
				for object in room.get_node("Decor").get_children():
					var clearance := 42 if object.has_node("Light") else 70 if object.get("kind") == 3 else 0
					if not _check(absf(object.position.x - center) >= clearance, "%s obscures %s" % [object.name, turret.name]):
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
			if not room.has_windows and not room.open_air and light.get_script() == props:
				if not _check(light.kind != 7, "Window-shaped grate in closed room"):
					return
			if light.get_script() == preload("res://scripts/wing_ornament.gd") and light.kind == light.Kind.SLUICE:
				if not _check(_drain(room, light.position), "Displaced spillway " + str(light.name)):
					return
				_drains += 1
			if not light.has_node("Light") or is_zero_approx(light.support):
				continue
			if light.support < 0:
				if not _check(_suspended(room, light.position, light.support), "Broken chain " + str(light.position)):
					return
				_chains += 1
				continue
			var foot: Vector2 = light.position + Vector2.DOWN * light.support
			var grounded := false
			for block in room.get_node("Terrain").get_children():
				if foot.x >= block.position.x and foot.x <= block.position.x + block.size.x and absf(foot.y - block.position.y) <= 2:
					grounded = true
			if not _check(grounded, "Unsupported post %s at %s" % [light.name, foot]):
				return
			_checked += 1
	if not _check(_drains == 10 and _chains > 0 and _turrets > 0, "Aqueduct, tower and rooftop coverage"):
		return
	print("Scenery passed: 14 entrances, glazing, %d lamp posts, %d chains, %d spillways and %d turrets." %
		[_checked, _chains, _drains, _turrets])
	quit()


func _drain(room: Node, pos: Vector2) -> bool:
	var sides := 0
	for slab in room.get_node("Terrain").get_children():
		var reach: float = minf(absf(slab.position.x - pos.x), absf(slab.position.x + slab.size.x - pos.x))
		if reach >= 40 and reach <= 54 and pos.y >= slab.position.y + 28 and pos.y < slab.position.y + slab.size.y:
			sides |= 1 if slab.position.x < pos.x else 2
	return sides == 3


func _suspended(room: Node, hook: Vector2, support: float) -> bool:
	var ceiling := 0.0
	for slab in room.get_node("Terrain").get_children():
		if slab.position.x <= hook.x and hook.x < slab.position.x + slab.size.x and slab.position.y < hook.y:
			ceiling = maxf(ceiling, slab.position.y + slab.size.y)
	return absf(hook.y + support - ceiling) <= 2 and support <= -18


func _check(ok: bool, message: String) -> bool:
	if not ok:
		printerr("FAIL: ", current_scene.name, " ", message)
		quit(1)
	return ok
