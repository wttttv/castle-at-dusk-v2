extends Node2D

const Paths := preload("res://scripts/wing_paths.gd")
const COURTS := preload("res://assets/game/dusk/courts.png")
const COURT_TINT := [Color("c0bed2"), Color("9489a9"), Color("bbb6cb"),
		Color("947f96"), Color("8c9daa"), Color("959cbb")]
const PINE := preload("res://assets/game/dusk/winter.png")
const BOWER := preload("res://assets/game/dusk/bower.png")
const ARCADE := preload("res://assets/game/dusk/arcade.png")
const ROSES := preload("res://assets/game/dusk/roses.png")
const Art := preload("res://scripts/attack_art.gd")
const HALO := preload("res://assets/game/dusk/halo.png")
const WALLS := [preload("res://assets/game/dusk/resonator.png"),
		preload("res://assets/game/dusk/bookstacks.png"), preload("res://assets/game/dusk/hoarfrost.png")]
const DIAL_WALL := preload("res://assets/game/dusk/triforium.png")
const WHEEL := preload("res://assets/game/dusk/astrolabe.png")
const COG := preload("res://assets/game/dusk/cogs.png")
const CHAIN := preload("res://assets/game/dusk/chain.png")
const FEATHERS := preload("res://assets/game/dusk/feathers.png")
const INK := Color("0d0e25")
const GOLD := Color("ffdb88")
const ICE := Color("a6faff")

@onready var _wing := get_parent()
var _front: Node2D
var _realm: int
var _time := 0.0
var _view: Rect2
var _scroll: Vector2
var _bearings: Array[Vector2] = []


func _ready() -> void:
	_realm = _wing.chapter
	if _realm in Paths.PENDULUMS:
		for root: Vector2 in _wing.obstacles:
			var pivot := root + Vector2.UP * 180
			var bearing := Vector2(pivot.x, 0)
			for beam in _wing.get_node("Terrain").get_children():
				if pivot.x < beam.position.x or pivot.x > beam.position.x + beam.size.x:
					continue
				if beam.position.y < pivot.y:
					bearing.y = maxf(bearing.y, minf(pivot.y, beam.position.y + beam.size.y - 2))
			_bearings.append(bearing)
	_front = Node2D.new()
	_front.z_as_relative = false
	_front.z_index = 2
	add_child(_front)
	_front.draw.connect(_draw_dangers)
	set_process(DisplayServer.get_name() != "headless")


func _process(_delta: float) -> void:
	if CastleSave.settings.motion:
		_time = _wing.wing_time
	_view = CastleScreen.view()
	_view.position = _view.position.round()
	_scroll = _view.position if CastleSave.settings.motion else Vector2.ZERO
	queue_redraw()
	_front.queue_redraw()


func _draw() -> void:
	if not _view.has_area():
		return
	match _realm:
		12: _garden()
		13: _observatory()
		14: _roost()
		15, 16, 17: _tower()
	if _realm >= 12:
		_court()
	var screen := _view.grow(180)
	for i in _wing.course.size():
		var extent: Vector3 = _wing.course[i]
		var at := Vector2(extent.x, extent.y)
		if not screen.intersects(Rect2(at, Vector2(extent.z, 1))):
			continue
		if _realm == 12:
			var x := 0
			while x < extent.z:
				var span := minf(256, extent.z - x)
				draw_texture_rect_region(ROSES, Rect2(at + Vector2(x, -21), Vector2(span, 25)),
					Rect2(0, 0, span, 36), Color("87b8c2"))
				x += 256
		elif _realm in Paths.TOWERS:
			_stairs(i, extent)
		elif extent.z >= 280:
			_battlement(at, int(extent.z))
	for origin: Vector2 in _wing.currents:
		if screen.has_point(origin):
			_updraft(origin)


# The last landing is the duelling floor. Keep the centrepiece fixed to it, even
# when the adjacent layers scroll or the camera starts following the player.
func _court() -> void:
	var floor_piece: Vector3 = _wing.course.back()
	var centre := Vector2(roundf(floor_piece.x + floor_piece.z * 0.5), floor_piece.y)
	var bounds := Rect2(centre - Vector2(304, 320), Vector2(608, 320))
	if not _view.intersects(bounds):
		return
	var row := _realm - 12
	draw_texture_rect_region(COURTS, bounds, Rect2(0, row * 320, 608, 320), COURT_TINT[row])
	match _realm:
		12:
			for i in 12:
				var pos := centre + Vector2(cos(i * 5 + _time * 0.6) * 28 + (i % 6 - 2.5) * 74,
						-95 - sin(i * 2 + _time * 0.74) * 29 - (i % 4) * 39).round()
				_spark(pos, Color("f6dc93"), i * 0.71)
		13:
			for i in 2:
				var speed := 0.19 if i else -0.33
				var shade := Color("fbe1a2") if i else Color("92bde6")
				for j in 5:
					var a := i * 2.5 + (_time - j * 0.26) * speed
					var pos := centre + Vector2(cos(a) * 85, -150 + sin(a) * 37 + cos(a) * (49 if i else -49)).round()
					if j == 0:
						draw_circle(pos, 6, INK)
						draw_circle(pos, 4, shade)
						draw_circle(pos + Vector2(1, 1), 3, shade.darkened(0.5))
					else:
						draw_rect(Rect2(pos, Vector2(2, 2)), Color(shade, 0.76 - j * 0.14))
		14:
			for side in [-1, 1]:
				_spark(centre + Vector2(side * 189, -213), Color("ef9266"), 0.0)
		15:
			for i in 9:
				_spark(centre + Vector2(60 * (i - 4), -282), Color("ffc682"), i * 0.75)
		16:
			for i in 13:
				var t := fposmod(_time * 0.13 + i * 0.286, 1.0)
				var pos := centre + Vector2(sin(i * 5 + t * 7) * (t * 54 + 20), -139 - t * 122).round()
				var shade := Color("89e9c9", sin(t * PI) * 0.8)
				draw_rect(Rect2(pos, Vector2(1, 5)), shade)
				draw_rect(Rect2(pos + Vector2(1, i % 3), Vector2(2, 1)), shade)
		17:
			for i in 12:
				var pos := centre + Vector2(0, -178) + (Vector2.from_angle(i * TAU / 12) * 104).round()
				_spark(pos, Color("a6dbff"), i * 2.4)


func _spark(at: Vector2, shade: Color, phase: float) -> void:
	var flash := pow(maxf(0, cos(_time * 1.6 + phase)), 5)
	if flash < 0.05:
		return
	draw_rect(Rect2(at - Vector2(2, 0), Vector2(5, 1)), Color(shade, flash * 0.85))
	draw_rect(Rect2(at - Vector2(0, 3), Vector2(1, 7)), Color(shade, flash * 0.53))


func _garden() -> void:
	var start := _view.position
	var night := CastleClock.night
	var tint := Color("f5f0d7").lerp(Color("8795c3"), night)
	draw_rect(_view.grow(4), Color("0c142a"))
	for i in 2:
		var x := start.x - fposmod(roundf(_scroll.x * 0.21), 1024) + i * 1024
		draw_texture_rect(PINE, Rect2(x, start.y - 16 - roundf(_scroll.y * 0.065), 1024, _view.size.y + 56), false, tint)
	var sun := start + Vector2(560 - _scroll.x * 0.026, 135 - _scroll.y * 0.04).round()
	draw_texture_rect(HALO, Rect2(sun - Vector2.ONE * 163, Vector2.ONE * 326), false,
		Color("fff7a18e").lerp(Color("aae3ff6a"), night))
	draw_circle(sun, 27, Color("fff3bf8a").lerp(Color("dcffffa9"), night))
	for i in 5:
		var x := start.x - fposmod(roundf(_scroll.x * 0.78), 268) + i * 268
		var y := start.y - 54 - roundf(_scroll.y * 0.1)
		draw_texture_rect(ARCADE, Rect2(x, y, 270, maxf(616, _view.end.y - y + 6)), false, Color("86bfcbae"))
		draw_texture_rect(BOWER, Rect2(x, y + 26, 269, 291), false, Color("cadff7"))
	if not CastleSave.settings.motion:
		return
	for i in 21:
		var phase := fposmod(i * 0.477 + _time * 0.08, 1)
		var x := fposmod(i * i * 141 + phase * 167 + 35 * sin(phase * TAU + i) - _scroll.x * 0.88, 790)
		var pos := start + Vector2(x - 10, phase * (_view.size.y + 8)).round()
		draw_rect(Rect2(pos, Vector2(2, 3)), Color("ff909c", sin(PI * phase) * 0.93))


func _observatory() -> void:
	var start := _view.position
	draw_rect(_view.grow(4), Color("14152d"))
	for i in 5:
		var x := start.x - fposmod(roundf(_scroll.x * 0.58), 256) + i * 256
		draw_texture_rect(DIAL_WALL, Rect2(x, start.y - 39, 256, maxf(528, _view.size.y + 43)), false, Color("948dc068"))
	for i in 65:
		var xy := Vector2(fposmod(i * i * 113 - _scroll.x * 0.53, 777),
			fposmod(i * 347 - _scroll.y * 0.38, _view.size.y + 5))
		var pos := start + xy.round()
		var tint := Color("adcaff", 0.38 + sin(i + _time * 1.8) * 0.27)
		draw_rect(Rect2(pos, Vector2(2, 2)), tint)
		if i % 7 == 0:
			draw_rect(Rect2(pos - Vector2(0, 3), Vector2(1, 8)), tint)
			draw_rect(Rect2(pos - Vector2(2, 0), Vector2(6, 1)), tint)
	for i in 4:
		var x := start.x - fposmod(roundf(_scroll.x * 0.78 + 58), 650) + (i - 1) * 650 + 270
		var center := Vector2(x, start.y + 271 - roundf(_scroll.y * 0.10))
		draw_texture_rect(HALO, Rect2(center - Vector2.ONE * 273, Vector2.ONE * 546), false, Color("ba6ef831"))
		draw_texture_rect(WHEEL, Rect2(center - Vector2.ONE * 149, Vector2.ONE * 298), false, Color("bbaaff7d"))
		for j in 2:
			var hand := Vector2.from_angle(_time * (0.25 if j == 0 else 0.031) - 1.2 - j * 2)
			draw_line(center - hand * 17, center + hand * (111 if j == 0 else 76), Color("d79f6a98"), 3 + j * 2)
		draw_circle(center, 7, Color("e99869"))
		for side in [-1, 1]:
			var anchor := center + Vector2(206 * side, 44 * side)
			_gear(self, anchor, 142, side * 0.3, Color("9186ad7a"))
			_gear(self, anchor + Vector2(65 * side, 72), 77, side * -0.61, Color("9176ad83"))
		for offset in [156, 162, 322]:
			draw_texture_rect(CHAIN, Rect2(x + offset, start.y - 2, 19, _view.size.y + 24), true, Color("f6c092ad"))


func _stairs(i: int, step: Vector3) -> void:
	if i == _wing.course.size() - 1:
		return
	var next: Vector3 = _wing.course[i + 1]
	var up := next.x < step.x + step.z and next.x + next.z > step.x
	var dx := signf(next.x - step.x)
	var edge: float = step.x + (step.z - 29 if dx > 0 else 29)
	if up:
		edge = (maxf(next.x, step.x) + minf(step.x + step.z, next.x + next.z)) * 0.5
	if up or i % 2 == 0:
		_chevrons(Vector2(edge, step.y - (24 if up else 36)), Vector2.UP if up else Vector2.RIGHT * dx, GOLD)


func _chevrons(origin: Vector2, axis: Vector2, color: Color) -> void:
	var shift := roundf(2 * sin(4 * _time))
	for j in 2:
		var point := origin + axis * (shift + j * 6)
		for side in [1, -1]:
			var tail: Vector2 = point + axis.orthogonal() * side * 5 - axis * 5
			draw_line(tail, point, INK, 5)
			draw_line(tail, point, color, 2)


func _tower() -> void:
	var j := _realm - 15
	var glow: Color = [Color("ff733c"), Color("5de6ba"), Color("72caff")][j]
	draw_rect(_view.grow(4), Color("171225"))
	var tile := Vector2(432, 480)
	var start := _view.position
	var offset := (_scroll * Vector2(0.66, 0.56)).round().posmodv(tile)
	for row in ceili(_view.size.y / tile.y) + 1:
		for col in ceili(_view.size.x / tile.x) + 1:
			var corner := start - offset + Vector2(col, row) * tile
			draw_texture_rect(WALLS[j], Rect2(corner, tile), false, Color("dddde5ba"))
			var center := corner + Vector2(216, 233)
			if _realm == 15:
				center.y -= 119
			elif _realm == 16:
				center += Vector2(-105, -120)
			var intensity := 0.22 + 0.04 * sin(_time * 1.8 + col * 2)
			draw_texture_rect(HALO, Rect2(center - Vector2.ONE * 163, Vector2.ONE * 326), false, Color(glow, intensity))
	if _realm == 15:
		for i in 4:
			var x := start.x - fposmod(roundf(_scroll.x * 0.82), 368) + i * 368
			for dx in [-52, 52]:
				draw_texture_rect(CHAIN, Rect2(x + dx - 10, start.y - 20, 20, _view.size.y + 46),
					true, Color("d98b739c"))
			var axle := Vector2(x, start.y + 240 - roundf(_scroll.y * 0.064))
			_gear(self, axle, 130, 0.23, Color("d39277c4"))
	elif _realm == 17:
		for i in 48:
			var point := start + Vector2(fposmod(i * i * 139 + _time * 13 - _scroll.x * 0.44, _view.size.x),
					fposmod(181 * i + _time * (15 + i % 4 * 13) - _scroll.y * 0.36, _view.size.y))
			draw_rect(Rect2(point.round(), Vector2(2, 2)), Color("b8f1ff9f"))


func _roost() -> void:
	var start := _view.position
	draw_rect(_view.grow(4), Color("1d104336"))
	var gust: float = _wing.player.wind
	var amount := absf(gust) / 30.0
	if not CastleSave.settings.motion:
		return
	var flock := Vector2(fposmod(_time * 47 - _scroll.x * 0.3, 1060) - 140, 112)
	for i in 9:
		var beat := sin(_time * 5.0 + i * 0.64)
		var at := start + flock + Vector2(i * 22, absf(4 - i) * 10 + sin(1.7 * i + _time) * 9).round()
		for s in [-1, 1]:
			var elbow := at + Vector2(s * 5, -3 + roundf(beat * 2))
			draw_line(at, elbow, INK, 2)
			draw_line(elbow, at + Vector2(10 * s, -3 + roundf(beat * 6)), INK, 1)
	if amount < 0.02:
		return
	for i in 13:
		var pos := start + Vector2(fposmod(-i * i * 37 + _wing.wind_travel - _scroll.x * 0.76, 860) - 46,
			fposmod(i * 107 + 9 * sin(i + _time * 1.6) - _scroll.y * 0.63, 426)).round()
		draw_line(pos, pos - Vector2((25 + i * 3) * gust / 30.0, 3), Color(Color("c1e6ff"), amount * 0.39), 1)
		if i % 3 == 0:
			var frame := floori(_time * 7 + i) % 6
			draw_texture_rect_region(FEATHERS, Rect2(pos - Vector2(8, 7), Vector2(16, 14)),
				Rect2(frame * 32, 0, 32, 28), Color(ICE, amount * 0.69))


func _battlement(at: Vector2, width: int) -> void:
	draw_rect(Rect2(at + Vector2(0, -22), Vector2(width, 22)), Color("191932"))
	for i in range(0, width - 18, 39):
		var pos := at + Vector2(i, -37)
		draw_rect(Rect2(pos, Vector2(18, 17)), Color("191932"))
		draw_rect(Rect2(pos, Vector2(18, 2)), Color("414269"))
		draw_rect(Rect2(pos, Vector2(3, 16)), Color("303052"))
	draw_rect(Rect2(at + Vector2(0, -22), Vector2(width, 2)), Color("3c3657"))


func _updraft(origin: Vector2) -> void:
	draw_texture_rect(HALO, Rect2(origin - Vector2(104, 221), Vector2(207, 265)), false, Color("55e4ff70"))
	for i in 12:
		var t := fposmod(i * 0.269 + _time * (0.64 + i * 0.017), 1)
		var pos := origin + Vector2(43 * cos(i + t * 7) + t * 35, -181 * t - 7).round()
		var shade := Color(ICE, sin(t * PI) * 0.89)
		draw_line(pos, pos + Vector2(-4, 28), Color(shade, shade.a * 0.57), 1)
		draw_texture_rect_region(FEATHERS, Rect2(pos - Vector2(9, 8), Vector2(18, 17)),
			Rect2((floori(t * 11) % 6) * 32, 0, 32, 28), shade)
	draw_rect(Rect2(origin - Vector2(60, 2), Vector2(106, 3)), ICE)
	_chevrons(origin + Vector2(20, -35), Vector2.UP, ICE)


func _gear(layer: Node2D, pos: Vector2, diameter: int, rate: float, color: Color) -> void:
	var frame := posmod(floori(_time * 25 * rate), 8)
	layer.draw_texture_rect_region(COG,
		Rect2((pos - Vector2.ONE * diameter * 0.5).round(), Vector2.ONE * diameter),
		Rect2(frame * 64, 0, 64, 64), color)


func _hanger(pivot: Vector2, bearing: Vector2) -> void:
	var span := pivot.y - bearing.y
	if span < 8:
		return
	_front.draw_rect(Rect2(bearing - Vector2(4, 0), Vector2(8, span)), INK)
	_front.draw_rect(Rect2(bearing - Vector2(2, 0), Vector2(4, span)), Color("59495f"))
	_front.draw_rect(Rect2(bearing - Vector2(2, 0), Vector2(1, span)), Color("936758"))
	for side in [-1, 1]:
		var start := bearing + Vector2(18 * side, 0)
		var end := bearing + Vector2(0, minf(26, span))
		_front.draw_line(start, end, INK, 5)
		_front.draw_line(start, end, Color("795364"), 2)
	_front.draw_rect(Rect2(bearing - Vector2(22, 0), Vector2(44, 5)), INK)
	_front.draw_rect(Rect2(bearing - Vector2(21, 0), Vector2(42, 2)), Color("976250"))
	for offset in range(13, int(span) - 13, 36):
		var collar := bearing + Vector2(-6, offset)
		_front.draw_rect(Rect2(collar, Vector2(12, 6)), INK)
		_front.draw_rect(Rect2(collar + Vector2(1, 1), Vector2(10, 2)), Color("99684b"))


func _draw_dangers() -> void:
	if not _view.has_area():
		return
	for i in _wing.obstacles.size():
		var root: Vector2 = _wing.obstacles[i]
		if _realm in Paths.PENDULUMS:
			var head := _bearings[i]
			if not _view.intersects(Rect2(head - Vector2(132, 0), Vector2(264, root.y - head.y + 28))):
				continue
			var pivot := root + Vector2.UP * 180
			var blade: Vector2 = _wing.pendulum(i)
			_hanger(pivot, head)
			_front.draw_rect(Rect2(pivot - Vector2(14, 9), Vector2(28, 17)), INK)
			_front.draw_rect(Rect2(pivot - Vector2(12, 7), Vector2(24, 13)), Color("4a3e57"))
			for dx in [-10, 9]:
				_front.draw_rect(Rect2(pivot + Vector2(dx, -3), Vector2(2, 6)), Color("ca9258"))
			_front.draw_line(pivot, blade, INK, 5)
			_front.draw_dashed_line(pivot, blade, Color("b79171"), 3, 4)
			_front.draw_circle(pivot, 7, INK)
			_front.draw_circle(pivot, 4, GOLD)
			_front.draw_texture_rect(HALO, Rect2(blade - Vector2.ONE * 38, Vector2.ONE * 76), false, Color("ff5d43b6"))
			_gear(_front, blade, 39, 1.1, Color.WHITE)
			continue
		if _view.grow(80).has_point(root):
			_spikes(root, _wing.hazard_phase(i))


func _spikes(root: Vector2, phase: float) -> void:
	var hot := phase >= 0.38 and phase < 0.79
	var lift := smoothstep(0.33, 0.38, phase) * (1 - smoothstep(0.79, 0.84, phase))
	var tint := Color("fb3758") if _realm == 12 else Color("ff8b41")
	if hot:
		_front.draw_texture_rect(HALO, Rect2(root - Vector2(69, 61), Vector2(138, 82)), false, Color(tint, 0.82))
	Art.spikes(_front, root, 1 if _realm == 12 else 0, lift)
	if phase < 0.38:
		Art.mark(_front, root, 36, tint, smoothstep(0.0, 0.38, phase))
