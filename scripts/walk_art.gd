extends RefCounted

const PLATES := preload("res://assets/game/dusk/walk_edges.png")
const WINCH := preload("res://assets/game/dusk/winches.png")
const HALO := preload("res://assets/game/dusk/halo.png")
const CHAIN := preload("res://assets/game/dusk/chain.png")
const STONE := preload("res://assets/game/dusk/ashlar.png")
const INK := Color("110f25")
const GOLD := Color("ffcd77")
const COPPER := Color("ac6742")
const FOAM := Color("a1faff")
const WATER := Color("4abaf8")


static func _slab(layer: Node2D, at: Vector2, width: int, style: int, height := 14) -> void:
	for x in range(0, width, 96):
		var span := mini(96, width - x)
		layer.draw_texture_rect_region(PLATES, Rect2(at + Vector2(x,0), Vector2(span, height)),
			Rect2(0, style * 18, span, 18))
	layer.draw_line(at + Vector2.DOWN, at + Vector2(width,1), FOAM if style == 2 else GOLD, 1)


static func _bolt(layer: Node2D, at: Vector2, tint: Color) -> void:
	layer.draw_rect(Rect2(at - Vector2(6,5), Vector2(12,10)), INK)
	layer.draw_rect(Rect2(at - Vector2(4,4), Vector2(8,7)), tint.darkened(0.52))
	layer.draw_line(at - Vector2(4,4), at + Vector2(4,-4), tint, 2)
	layer.draw_circle(at, 2, INK)
	layer.draw_rect(Rect2(at - Vector2(1,1),Vector2(2,2)), tint)


static func _cable(layer: Node2D, end: Vector2) -> void:
	layer.draw_texture_rect(CHAIN, Rect2(end.x - 8, 0, 16, end.y + 3), true, Color("ffbd91"))


static func ledge(layer: Node2D, at: Vector2, width: int, chapter: int, progress: float) -> void:
	# The foundry lowers its gantries on twin chains. In the two belfries
	# the paired struts unfold outwards from wall-mounted journals.
	var lowered := chapter == 6
	if lowered:
		at.y -= roundf(290 * (1.0 - progress))
		if at.y < -15:
			return
		for x in [16, width - 16]:
			_cable(layer, at + Vector2(x,0))
	elif progress <= 0:
		return
	var actual := width if lowered else roundi(width * progress)
	var origin := at + Vector2(floorf((width - actual) * 0.5), 0)
	if actual < 10:
		return
	for side in [-1,1]:
		var pin := origin + Vector2(15 if side < 0 else actual - 15, 5)
		var knee := pin + Vector2(-side * minf(actual * 0.19, 28), 21)
		var corner := Vector2(knee.x, pin.y)
		if not lowered:
			layer.draw_line(corner, knee, INK, 9)
			layer.draw_line(corner, knee, Color("544060"), 5)
			layer.draw_line(pin, knee, INK, 6)
			layer.draw_line(pin, knee, COPPER, 2)
			_bolt(layer, knee, Color("ab7965"))
	var style := 0 if lowered else 3 if chapter == 15 else 1
	_slab(layer, origin, actual, style, 14 if lowered else 11)
	if actual > 40:
		for x in [15, actual - 15]:
			_bolt(layer, origin + Vector2(x,6), GOLD)
	if progress < 1:
		var shine := Color("fff9bd", sin(progress * PI))
		layer.draw_line(origin,origin + Vector2(actual,0),shine,4)


static func _glint(layer: Node2D, at: Vector2, tint: Color, clock: float) -> void:
	layer.draw_texture_rect(HALO, Rect2(at - Vector2(65,65),Vector2(130,130)), false,
		Color(tint, 0.5 + 0.2 * sin(clock * 5)))
	for i in 3:
		var a := clock * 1.8 + i * TAU / 3.0
		var point := at + Vector2.from_angle(a) * 33
		var v := 3 + roundf(sin(i + clock * 5.0))
		layer.draw_line(point - Vector2(v,0), point + Vector2(v,0), tint, 1)
		layer.draw_line(point - Vector2(0,v+2), point + Vector2(0,v+2), tint, 1)


static func winch(layer: Node2D, pin: Vector2, water: bool, time: float, clock: float) -> void:
	var head := pin - Vector2(34,44)
	if not water:
		for x in [-15,15]:
			_cable(layer, pin + Vector2(x, -40))
	var frame := floori(24 * minf(1, time)) % 8
	layer.draw_texture_rect_region(WINCH, Rect2(head,Vector2(68,96)),
		Rect2(frame * 68, 96 if water else 0, 68, 96))
	if time <= 0:
		_glint(layer, pin, FOAM if water else GOLD, clock)
	else:
		layer.draw_circle(pin, 10, INK)
		layer.draw_polyline(PackedVector2Array([pin + Vector2(-6,0),pin + Vector2(-2,4),
			pin + Vector2(6,-5)]), FOAM if water else GOLD, 3)


static func bell_seal(layer: Node2D, pivot: Vector2, clock: float) -> void:
	var at := pivot + Vector2.DOWN * 42
	_glint(layer, at, GOLD, clock)
	layer.draw_circle(at, 13, INK)
	layer.draw_arc(at, 12, 0, TAU, 20, GOLD, 2)
	layer.draw_line(at + Vector2(-6,6), at + Vector2(6,-6), GOLD, 3)
	layer.draw_line(at + Vector2(-7,-1), at + Vector2(1,7), Color("ff9258"), 2)
	layer.draw_line(at, at + Vector2(6,-6), Color("fff6d9"), 2)


static func aqueduct(layer: Node2D, at: Vector2, width: int, i: int, filled: bool, clock: float) -> void:
	# Carry each span to a real pier in the arcade below it.
	var x: int = [1448,1753,2074,2242][i]
	var foot: int = [438,458,454,446][i]
	var y := int(at.y) + 10
	var height := foot - y
	layer.draw_rect(Rect2(x-23,y,46,height), INK)
	layer.draw_texture_rect(STONE, Rect2(x-20,y,40,height), true, Color("8ba3c4"))
	for side in [-1,1]:
		var edge: int = x + side * 19
		layer.draw_rect(Rect2(edge-3,y,6,height), Color("292b46"))
		layer.draw_rect(Rect2(edge-2,y,2,height), Color("49547b"))
		var run := x - at.x if side < 0 else at.x + width - x
		for j in 8:
			var w := roundf((run - 20) * (1 - sqrt(j / 8.0)))
			var p := Vector2(edge - (w if side < 0 else 0.0), y + j * 7)
			layer.draw_rect(Rect2(p, Vector2(w + 2, 8)), INK)
			layer.draw_rect(Rect2(p + Vector2.ONE, Vector2(w, 5)), Color("313956"))
	for joint in [y+51, foot-10]:
		layer.draw_rect(Rect2(x-28,joint,56,10),INK)
		layer.draw_rect(Rect2(x-26,joint+1,52,5), Color("51597b"))
		layer.draw_line(Vector2(x-26,joint+1), Vector2(x+26,joint+1), Color("7887a1"))
	layer.draw_rect(Rect2(x-8,y,16,height-10),Color("101833"))
	if filled:
		layer.draw_rect(Rect2(x-6,y,12,height-10),Color("1d528e"))
		for j in 12:
			var v := fposmod(clock * 122 + j * 33, height - 23)
			layer.draw_rect(Rect2(x-5+(i+j*7)%10, y+v, 1, 10), WATER)
	_slab(layer, at, width, 2)
	if filled:
		for j in range(6,width-6,9):
			var h := 2 + roundf(sin(clock * 6 + j * 0.06))
			layer.draw_rect(Rect2(at+Vector2(j,-h),Vector2(9,h)), WATER)
			layer.draw_rect(Rect2(at+Vector2(j,-h),Vector2(7,1)), FOAM)


static func fountain(layer: Node2D, at: Vector2, clock: float) -> void:
	var bounds := Rect2(at - Vector2(66,192), Vector2(132,215))
	layer.draw_texture_rect(HALO, bounds, false, Color("53ddff91"))
	for i in 31:
		var t := fposmod(i * 0.431 + clock * (0.74 + i % 4 * 0.04), 1)
		var spread := i % 2 * 2 - 1
		var point := at + Vector2(spread * (3 + 0.53*i + 34*t*t), -162 * t + 7 * sin(i))
		var tint := FOAM if i % 3 == 0 else WATER
		layer.draw_line(point,point+Vector2(spread*3*t, -7 - i%12), Color(tint, 1 - t * 0.78),2)
	for j in 2:
		var y := -68 - j*20 - roundf(sin(clock * 4)*5)
		for s in [-1,1]:
			layer.draw_line(at+Vector2(s*8,y+7),at+Vector2(0,y),INK,6)
			layer.draw_line(at+Vector2(s*8,y+7),at+Vector2(0,y),FOAM,3)
