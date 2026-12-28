extends Node2D

const PINE := preload("res://assets/game/dusk/winter.png")
const BOWER := preload("res://assets/game/dusk/bower.png")
const ARCADE := preload("res://assets/game/dusk/arcade.png")
const ROSES := preload("res://assets/game/dusk/roses.png")
const HALO := preload("res://assets/game/dusk/halo.png")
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


func _ready() -> void:
	_realm = _wing.chapter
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
		elif _realm == 13:
			_stairs(i, extent)
		elif extent.z >= 280:
			_battlement(at, int(extent.z))
	for origin: Vector2 in _wing.currents:
		if screen.has_point(origin):
			_updraft(origin)


func _garden() -> void:
	var start := _view.position
	var night := CastleClock.night
	var tint := Color("f5f0d7").lerp(Color("8795c3"), night)
	draw_rect(_view.grow(4), Color("0c142a"))
	for i in 2:
		var x := start.x - fposmod(roundf(_scroll.x * 0.21), 1024) + i * 1024
		draw_texture_rect(PINE, Rect2(x, start.y - 16, 1024, _view.size.y + 28), false, tint)
	var sun := start + Vector2(514 - 94 * cos(_scroll.x * 0.001), 135).round()
	draw_texture_rect(HALO, Rect2(sun - Vector2.ONE * 163, Vector2.ONE * 326), false,
		Color("fff7a18e").lerp(Color("aae3ff6a"), night))
	draw_circle(sun, 27, Color("fff3bf8a").lerp(Color("dcffffa9"), night))
	for i in 5:
		var x := start.x - fposmod(roundf(_scroll.x * 0.78), 268) + i * 268
		var y := start.y - 54 - roundf(_scroll.y * 0.1)
		draw_texture_rect(ARCADE, Rect2(x, y, 270, 616), false, Color("86bfcbae"))
		draw_texture_rect(BOWER, Rect2(x, start.y - 28, 269, 291), false, Color("cadff7"))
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
		var center := Vector2(x, start.y + 203 - roundf(_scroll.y * 0.038))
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


func _roost() -> void:
	var start := _view.position
	draw_rect(_view.grow(4), Color("1d104336"))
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
	for i in 12:
		var pos := start + Vector2(fposmod(-i * i * 37 + _time * 105 - _scroll.x * 0.76, 860) - 64,
			fposmod(i * 107 + 9 * sin(i + _time * 1.6) - _scroll.y * 0.63, 426)).round()
		draw_line(pos, pos - Vector2(25 + i * 3, 4), Color("c1e6ff47"), 1)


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


func _draw_dangers() -> void:
	if not _view.has_area():
		return
	for i in _wing.obstacles.size():
		var root: Vector2 = _wing.obstacles[i]
		if not _view.grow(205).has_point(root):
			continue
		if _realm in [3, 13]:
			var pivot := root + Vector2.UP * 180
			var blade: Vector2 = _wing.pendulum(i)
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
		_spikes(root, _wing.hazard_phase(i))


func _spikes(root: Vector2, phase: float) -> void:
	var hot := phase >= 0.38 and phase < 0.79
	var rising := smoothstep(0.06, 0.38, phase)
	var lift := smoothstep(0.345, 0.4, phase) * (1 - smoothstep(0.77, 0.83, phase))
	var tint := Color("fb3758") if _realm == 12 else Color("ff8b41")
	_front.draw_rect(Rect2(root - Vector2(36, 4), Vector2(72, 7)), INK)
	if phase < 0.38:
		_front.draw_rect(Rect2(root - Vector2(36 * rising, 3), Vector2(72 * rising, 3)), GOLD)
		_front.draw_rect(Rect2(root - Vector2(36, 24), Vector2(72, 22)), Color(tint, rising * 0.27))
	if hot:
		_front.draw_texture_rect(HALO, Rect2(root - Vector2(69, 73), Vector2(138, 91)), false, Color(tint, 0.72))
	for i in 7:
		var base := root + Vector2(i * 10 - 30, 0)
		var height := 4 + lift * (19 + i % 2 * 6)
		var tip := base + Vector2(6 if _realm == 12 else -8, -roundf(height))
		_front.draw_colored_polygon(PackedVector2Array([base - Vector2(5, 0), tip, base + Vector2(5, 0)]), tint)
		_front.draw_line(base, tip, Color("ffeeaa") if hot else Color("ea7c6d"), 2)
