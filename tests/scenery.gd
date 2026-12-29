extends SceneTree

var _panes := 0
var _checked := 0
var _turrets := 0
var _chains := 0
var _drains := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var book := root.get_node("CastleSave")
	var props := load("res://scripts/castle_prop.gd")
	for chapter in book.ROUTE + book.ALTERNATES.keys():
		change_scene_to_file(book.level_path(chapter))
		await scene_changed
		await process_frame
		var room := current_scene
		if chapter == 3:
			var gallery = room.get_node("Paintings")
			if not _check(gallery.CENTERS.size() == 18 and gallery.PAINT.get_height() == 18 * 94,
					"Each gallery frame has its own painting"):
				return
			for center: Vector2 in gallery.CENTERS:
				var picture := Rect2(center - Vector2(38, 63), Vector2(76, 110))
				for other: Vector2 in gallery.CENTERS:
					if other != center and not _check(not picture.has_point(other) and
							not picture.intersects(Rect2(other - Vector2(38,63), Vector2(76,110))), "Overlapping frames " + str(center)):
						return
				for item in room.get_node("Decor").get_children():
					if item.get_script() == preload("res://scripts/waypost.gd") and not _check(
							not picture.intersects(Rect2(item.position - Vector2(90, 150), Vector2(186, 150))), "Sign across painting"):
						return
					if item.has_node("Light") and item.support < 0:
						var hanging := Rect2(item.position + Vector2(-4, item.support), Vector2(8, -item.support + 14))
						if not _check(not picture.intersects(hanging), "Chain across painting " + str(center)):
							return
				for frame in room.get_node("Backdrop")._bays:
					if not _check(not picture.intersects(frame), "Painting on window " + str(center)):
						return
				for floor_node in room.get_node("Terrain").get_children():
					var left := maxf(picture.position.x, floor_node.position.x)
					var right := minf(picture.end.x, floor_node.position.x + floor_node.size.x)
					if right <= left:
						continue
					var edge := right if floor_node.rise > 0 else left
					var y: float = floor_node.position.y
					var top: float = y - floor_node.rise * (edge - floor_node.position.x) / floor_node.size.x
					var base: float = y + floor_node.size.y + maxf(-floor_node.rise, 0)
					if not _check(picture.end.y <= top or picture.position.y >= base, "Painting through stone " + str(center)):
						return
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
			var facade := room.get_node("Backdrop")
			var slot: int = pane.get_index()
			var frame: Rect2 = facade._bays[slot]
			var footing: Rect2 = facade._aprons[slot]
			if not _check(facade.global_transform == glass.global_transform and not facade.is_processing(), "Moving masonry"):
				return
			if not _check(absf(frame.get_center().x - pane.position.x) <= 0.5 and frame.end.y == pane.position.y and frame.intersects(footing), "Detached window"):
				return
			_panes += 1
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
			if not light.has_node("Light"):
				continue
			if not _check(absf(light.support) > 24, "Missing lamp support " + str(light.name)):
				return
			if chapter in preload("res://scripts/wing_paths.gd").PENDULUMS and not _check(_clears_pendulums(room, light), "Pendulum through " + str(light.name)):
				return
			if light.support < 0:
				var links := Rect2(light.position + Vector2(-4, light.support), Vector2(8, -light.support))
				for pane in openings:
					var window := Rect2(pane.position - pane.opening * Vector2(0.5, 1), pane.opening)
					if not _check(not links.intersects(window), "Chain through glass " + str(light.name)):
						return
				if not _check(_suspended(room, light.position, light.support), "Broken chain " + str(light.position)):
					return
				if room.has_node("CheckpointAnchor"):
					var beacon: Vector2 = room.get_node("CheckpointAnchor").position
					if not _check(not links.grow(14).intersects(Rect2(beacon - Vector2(26, 82), Vector2(52, 82))), "Lamp in checkpoint"):
						return
				for object in room.get_node("Decor").get_children():
					var bell: bool = object.get_script() == preload("res://scripts/wing_ornament.gd") and object.kind == object.Kind.BELL
					var chandelier: bool = object.get_script() == props and object.kind == 4
					if bell or chandelier:
						var fixture := Rect2(object.position - Vector2(44, 44), Vector2(88, 98))
						if not _check(not links.intersects(fixture), "Chain crosses " + str(object.name)):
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
	print("Scenery passed: 17 entrances, %d window bays, %d lamp posts, %d chains, %d spillways and %d turrets." %
		[_panes, _checked, _chains, _drains, _turrets])
	quit()


func _clears_pendulums(room: Node, light: Node2D) -> bool:
	var lamp := light.position
	var anchor: Vector2 = lamp + Vector2.DOWN * light.support
	var start: float = room.wing_time
	for i in room.obstacles.size():
		var pivot: Vector2 = room.obstacles[i] + Vector2.UP * 180
		if absf(lamp.x - pivot.x) > 180:
			continue
		# Sample the actual blade and rod across an entire swing.
		for tick in 90:
			room.wing_time = start + tick / 30.0
			var blade: Vector2 = room.pendulum(i)
			room.wing_time = start
			var near := Geometry2D.get_closest_points_between_segments(anchor, lamp, pivot, blade)
			if near[0].distance_to(near[1]) < 10:
				return false
			if Geometry2D.get_closest_point_to_segment(lamp, pivot, blade).distance_to(lamp) < 26:
				return false
			if Geometry2D.get_closest_point_to_segment(blade, lamp, anchor).distance_to(blade) < 27:
				return false
			if lamp.distance_to(blade) < 44:
				return false
	return true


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
			ceiling = maxf(ceiling, slab.position.y + slab.size.y + maxf(-slab.rise, 0))
	return absf(hook.y + support - ceiling) <= 2 and support <= -18


func _check(ok: bool, message: String) -> bool:
	if not ok:
		printerr("FAIL: ", current_scene.name, " ", message)
		quit(1)
	return ok
