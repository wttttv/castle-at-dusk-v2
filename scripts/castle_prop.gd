@tool
extends Node2D

const RELIEFS := preload("res://assets/game/dusk/reliefs.png")
const REGALIA := preload("res://assets/game/dusk/regalia.png")
const EMBLEMS := {2: 0, 5: 1, 7: 2, 9: 3, 11: 4}
const WALL_LANTERN := preload("res://scenes/props/wall_lantern.tscn")
const CELL := preload("res://assets/game/dusk/cell.png")
const PORTALS := preload("res://assets/game/dusk/thresholds.png")
const GATES := preload("res://assets/game/dusk/gates.png")
const HALO := preload("res://assets/game/dusk/halo.png")
const DOOR := 2
const BANNER := 5
const THRONE := 6
const DECOR_NIGHT := Color(0.45, 0.52, 0.69)
const EMBROIDERY := [
	"++.............++",
	"++++....+....++++",
	".+##+..+#+..+##+.",
	"..+##++###++##+..",
	"...+#########+...",
	"....++#####++....",
	"......+###+......",
	".......+#+.......",
	"........+........",
]

@export_enum("Фонарь", "Колонна", "Дверь", "Горгулья", "Люстра", "Знамя", "Трон", "Решётка", "Обломки", "Опора башни:10", "Надвратная башня:11", "Кандалы:12", "Стойка:13", "Наковальня:14") var kind: int
@export var accent := Color("#623039")


var destination := 0
var _exit_level: Node2D
var _lift_time := 0.0
var _gate_step := 0


func _ready() -> void:
	set_process(false)
	material = null
	if kind == 0:
		add_child(WALL_LANTERN.instantiate())
	elif (kind == BANNER or kind == THRONE) and not Engine.is_editor_hint():
		CastleClock.light_changed.connect(_set_decor_light)
		_set_decor_light(CastleClock.night)


func watch_exit(level: Node2D, id := 0) -> void:
	destination = id
	_exit_level = level
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	if not _exit_level or _exit_level.exit_locked():
		return
	var gap: Vector2 = (global_position - _exit_level.player.global_position).abs()
	if gap.x > 348 or (destination > 0 and gap.y > 156):
		return
	_lift_time += delta
	var motion: bool = get_node("/root/CastleSave").settings.motion
	var step := mini(8, floori(_lift_time * 18)) if motion else 8
	if step != _gate_step:
		_gate_step = step
		queue_redraw()
	if _gate_step == 8:
		set_process(false)


func _draw() -> void:
	match kind:
		1:
			draw_texture_rect_region(RELIEFS, Rect2(-56, -126, 112, 126), Rect2(0, 0, 128, 144))
		DOOR:
			if destination > 0:
				var tint: Color = preload("res://scripts/waypost.gd").COLORS[destination - 12]
				draw_texture_rect(HALO, Rect2(-127, -210, 254, 294), false,
						Color(tint, 0.21 + _gate_step * 0.058))
				draw_texture_rect_region(PORTALS, Rect2(-56, -148, 112, 148),
						Rect2(112 * _gate_step, 148 * (destination - 12), 112, 148), Color(1.3, 1.25, 1.2))
				return
			var tile := 0
			if _exit_level:
				tile = 1 if _gate_step == 8 else 3 + _gate_step
				draw_texture_rect(HALO, Rect2(-122, -210, 244, 284), false,
					Color(1, 0.5, 0.2, 0.13 + _gate_step * 0.06))
			draw_texture_rect_region(GATES, Rect2(-43, -116, 86, 116),
				Rect2(96 * tile, 0, 96, 128), Color(1.3, 1.2, 1.15))
		3:
			draw_texture_rect_region(RELIEFS, Rect2(-64, -144, 128, 144), Rect2(384, 0, 128, 144))
		4:
			draw_texture_rect(HALO, Rect2(-93, -20, 186, 128), false, Color("ff9f4d57"))
			draw_texture_rect_region(RELIEFS, Rect2(-64, -48, 128, 144), Rect2(256, 0, 128, 144))
			draw_texture_rect(preload("res://assets/game/dusk/chain.png"), Rect2(-16, -maxf(position.y, 52), 32, maxf(position.y, 52) - 46), true)
		BANNER:
			for x in [-24, 24]:
				draw_rect(Rect2(x - 5, -9, 10, 16), Color("14122b"))
				draw_rect(Rect2(x - 4, -8, 8, 13), Color("4a4052"))
				draw_rect(Rect2(x - 2, -6, 4, 3), Color("ce8b59"))
			_banner()
		THRONE:
			_throne()
		7:
			draw_texture_rect_region(GATES, Rect2(-35, -94, 70, 94), Rect2(192, 0, 96, 128))
		8:
			draw_texture_rect_region(RELIEFS, Rect2(-64, -144, 128, 144), Rect2(128, 0, 128, 144))
		10: _buttress()
		11: _gatehouse()
		12, 13, 14:
			draw_texture_rect_region(CELL, Rect2(-48, -104, 96, 104), Rect2((kind - 12) * 96, 0, 96, 104))


func _set_decor_light(night: float) -> void:
	# The prop still receives local light from windows and lanterns.
	self_modulate = Color.WHITE.lerp(DECOR_NIGHT, night)


func _banner() -> void:
	var brass := Color("#94774a")
	var old_gold := Color("#695033")
	var cloth_edge := accent.darkened(0.54)
	var highlights := [accent.darkened(0.29), accent, accent.darkened(0.2), accent.lightened(0.06), accent.darkened(0.36)]
	var fold_ends := [-16, -8, 2, 12, 28]

	# Draw in two-pixel bands to give the cloth a stepped hem and keep the folds inside it.
	for y in range(6, 112, 2):
		var inset := maxi(0, y - 88)
		var left := -28 + inset
		var right := 28 - inset
		draw_rect(Rect2(left, y, right - left, 2), cloth_edge)
		var fold_start := -28
		for i in range(fold_ends.size()):
			var start := maxi(fold_start, left + 2)
			var end := mini(fold_ends[i], right - 2)
			if end > start:
				draw_rect(Rect2(start, y, end - start, 2), highlights[i])
			fold_start = fold_ends[i]
		if y < 12:
			draw_rect(Rect2(left + 2, y, right - left - 4, 2), old_gold)
		elif y > 90:
			draw_rect(Rect2(left + 2, y, 2, 2), old_gold)
			draw_rect(Rect2(right - 4, y, 2, 2), brass)
		elif y % 6 == 0:
			draw_rect(Rect2(left + 4, y, 2, 2), brass)
			draw_rect(Rect2(right - 6, y, 2, 2), old_gold)

	for y in range(16, 90, 6):
		var x := -18 + posmod(y * 7, 36)
		draw_rect(Rect2(x, y, 4, 2), Color(0.59, 0.33, 0.33, 0.19))
		draw_rect(Rect2(-x - 4, y + 2, 4, 2), Color(0.08, 0.03, 0.04, 0.23))

	var chapter := int(get_parent().get_parent().get("chapter"))
	if chapter in EMBLEMS:
		draw_texture_rect_region(REGALIA, Rect2(-24, 27, 48, 48),
				Rect2(48 * EMBLEMS[chapter], 547, 48, 48), Color("c2b9ba"))
	else:
		_bat_emblem(Vector2(-17, 43), brass, old_gold)

	draw_rect(Rect2(-34, 1, 68, 5), Color("#382d27"))
	draw_rect(Rect2(-32, 1, 64, 2), brass)
	for x in [-34, 30]:
		draw_rect(Rect2(x, 0, 4, 7), old_gold)
		draw_rect(Rect2(x, 1, 4, 2), brass)
	for x in [-22, -8, 8, 22]:
		draw_rect(Rect2(x - 2, 2, 4, 7), cloth_edge)
		draw_rect(Rect2(x - 2, 2, 2, 5), accent.lightened(0.08))


func _bat_emblem(origin: Vector2, bright: Color, muted: Color) -> void:
	for y in range(EMBROIDERY.size()):
		var row: String = EMBROIDERY[y]
		for x in range(row.length()):
			if row[x] != ".":
				var thread := bright if row[x] == "#" else muted
				draw_rect(Rect2(origin + Vector2(x * 2, y * 2), Vector2(2, 2)), thread)


func _throne() -> void:
	draw_texture_rect_region(REGALIA, Rect2(-150, -310, 300, 310),
			Rect2(0, 0, 300, 310), Color("d9baca"))
	var frame := Color("#32262a")
	var bronze := Color("#66503a")
	var brass := Color("#987a4a")
	var brass_edge := Color("#b09864")
	var velvet := accent
	var velvet_shadow := velvet.darkened(0.45)

	# The stepped arch, narrow ribs and brasswork echo the castle window frames.
	_throne_arch(37, -130, -29, frame)
	_throne_arch(34, -126, -32, bronze)
	_throne_arch(32, -124, -35, brass)
	_throne_arch(28, -120, -36, velvet_shadow)
	_throne_arch(26, -118, -38, velvet)
	draw_rect(Rect2(-24, -94, 5, 52), velvet.darkened(0.25))
	draw_rect(Rect2(16, -96, 7, 56), velvet.lightened(0.045))
	_bat_emblem(Vector2(-17, -98), brass_edge, bronze)
	for y in range(-72, -42, 8):
		var offset := 4 if posmod(y, 16) == 8 else 0
		for x in range(-17 + offset, 21, 10):
			draw_rect(Rect2(x, y, 4, 2), velvet_shadow)
			draw_rect(Rect2(x + 1, y - 1, 2, 1), velvet.lightened(0.18))
	for x in [-35, 30]:
		for y in range(-104, -45, 10):
			draw_rect(Rect2(x + 1, y, 3, 2), brass_edge)

	# A shaded seat, carved armrests and a stone plinth at floor level.
	draw_rect(Rect2(-44, -38, 88, 22), frame)
	draw_rect(Rect2(-38, -36, 76, 8), velvet.lightened(0.12))
	draw_rect(Rect2(-40, -28, 80, 6), velvet_shadow)
	draw_rect(Rect2(-41, -23, 82, 3), bronze)
	draw_rect(Rect2(-38, -23, 76, 1), brass)
	for x in [-45, 34]:
		draw_rect(Rect2(x + 1, -49, 10, 40), frame)
		draw_rect(Rect2(x + 3, -48, 5, 36), bronze)
		draw_rect(Rect2(x + 3, -44, 2, 26), brass)
		draw_rect(Rect2(x - 2, -49, 15, 5), brass)
		draw_rect(Rect2(x, -50, 11, 2), brass_edge)
	draw_rect(Rect2(-49, -11, 98, 11), Color("201124"))
	draw_rect(Rect2(-46, -9, 92, 9), Color("52203d"))
	draw_rect(Rect2(-47, -10, 94, 2), brass)
	draw_rect(Rect2(-60, -5, 120, 5), frame)
	draw_rect(Rect2(-58, -4, 116, 2), bronze)
	for x in [-42, -34, 32, 40]:
		draw_rect(Rect2(x, -8, 2, 8), brass_edge)


func _throne_arch(half_span: int, top: int, bottom: int, tint: Color) -> void:
	var left_edge := PackedVector2Array([
		Vector2(-half_span, bottom), Vector2(-half_span, top + 22),
		Vector2(-half_span + 6, top + 22), Vector2(-half_span + 6, top + 14),
		Vector2(-half_span + 13, top + 14), Vector2(-half_span + 13, top + 8),
		Vector2(-7, top + 8), Vector2(-7, top),
	])
	var points := left_edge.duplicate()
	for index in range(left_edge.size() - 1, -1, -1):
		var point := left_edge[index]
		points.append(Vector2(-point.x, point.y))
	draw_colored_polygon(points, tint)


# The covered walk opens onto the roofs through this narrow stone pier.
func _buttress() -> void:
	var stone := Color("282439")
	draw_rect(Rect2(-13, -488, 26, 808), Color("0d0e21"))
	for row in range(-24, 16):
		var y := 20 * row
		draw_rect(Rect2(-10, y, 22, 18), stone)
		draw_rect(Rect2(7, y, 4, 18), Color("453e5b"))
		draw_rect(Rect2(10, y, 2, 18), Color("88778a"))
		draw_rect(Rect2(0, y, 12, 1), Color("675777"))
	for y in range(-400, 310, 160):
		draw_rect(Rect2(-19, y - 16, 38, 17), Color("14132b"))
		draw_rect(Rect2(-17, y - 15, 34, 9), Color("4a4460"))
		draw_rect(Rect2(-17, y - 15, 34, 2), Color("98828c"))
		draw_rect(Rect2(-14, y - 5, 28, 2), Color("857287"))


func _gatehouse() -> void:
	var ashlar := preload("res://assets/game/dusk/ashlar.png")
	draw_texture_rect(ashlar, Rect2(-125, -171, 232, 171), true, Color("ada9b8"))
	draw_rect(Rect2(-125, -171, 232, 171), Color("0e0e2099"))
	for i in 6:
		var x := i * 40 - 126
		draw_rect(Rect2(x, -195, 27, 24), Color("242139"))
		draw_rect(Rect2(x, -196, 27, 3), Color("766078"))
		draw_rect(Rect2(x, -194, 3, 23), Color("413853"))
	draw_rect(Rect2(-130, -172, 238, 12), Color("35334a"))
	draw_rect(Rect2(-130, -172, 238, 3), Color("877581"))
	draw_rect(Rect2(-130, -160, 238, 4), Color("101127"))
	for x in [-120, -57, 57]:
		draw_rect(Rect2(x, -155, 11, 155), Color("131124"))
		draw_rect(Rect2(x, -155, 3, 155), Color("47455c"))
