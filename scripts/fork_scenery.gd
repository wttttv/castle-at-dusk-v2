extends Node2D

## Both destinations first appear in the architecture of the approach.
## Fixed masonry stays in world space. Only the petals and snow drift.
const STONE := preload("res://assets/game/dusk/ashlar.png")
const WALL := preload("res://assets/game/dusk/hoarfrost.png")
const ROSES := preload("res://assets/game/dusk/roses.png")
const BOWER := preload("res://assets/game/dusk/bower.png")
const RESONATOR := preload("res://assets/game/dusk/resonator.png")
const WHEEL := preload("res://assets/game/dusk/astrolabe.png")
const HALO := preload("res://assets/game/dusk/halo.png")
const BOOKS := preload("res://assets/game/dusk/bookstacks.png")
const INK := Color("0d0e23")
const COLD := Color("76aecb")
const BRASS := Color("ac734c")
var _time := 0.0
@onready var _air := Node2D.new()
@onready var _level := get_parent().get_parent()


func _ready() -> void:
	add_child(_air)
	_air.draw.connect(_particles)
	set_process(_level.chapter != 3 and DisplayServer.get_name() != "headless")


func _process(delta: float) -> void:
	if not CastleSave.settings.motion:
		if _time > 0:
			_time = 0
			_air.queue_redraw()
		return
	if CastleScreen.view().end.x < (3630 if _level.chapter == 2 else 2780):
		return
	_time += delta
	_air.queue_redraw()


func _particles() -> void:
	if not CastleSave.settings.motion:
		return
	var petal: bool = _level.chapter == 2
	var bounds := Rect2(3890, 257, 989, 214) if petal else Rect2(2910, 403, 1475, 306)
	for i in (27 if petal else 65):
		var t := fposmod(_time * (0.12 + (i % 7) * 0.019) + i * 0.431, 1)
		var x := fposmod(i * 83.0 + t * (70 if petal else -144) + sin(i + TAU*t) * 19, bounds.size.x)
		var p := bounds.position + Vector2(x, t * bounds.size.y).round()
		var tint := Color("ff799a") if petal else Color("adf9ff")
		_air.draw_rect(Rect2(p, Vector2(3 if petal else 2, 2)), Color(tint, sin(t * PI) * 0.84))


func _draw() -> void:
	match _level.chapter:
		2: _cloister()
		3: _gallery()
		4: _bridge()


func _band(x: float, y: float, width: float, tint: Color) -> void:
	draw_rect(Rect2(x - 3, y - 2, width + 6, 10), INK)
	draw_rect(Rect2(x - 2, y, width + 4, 5), tint.darkened(0.5))
	draw_rect(Rect2(x - 2, y, width + 4, 1), tint)
	for side in [x, x+width-4]:
		draw_rect(Rect2(side, y+1, 4, 3), tint.darkened(0.18))


func _cloister() -> void:
	for i in 4:
		var x := 3770 + i * 288
		draw_texture(RESONATOR, Vector2(x, -32), Color("ca987abb"))
		_band(x, 282, 286, BRASS)
	for x in [3770, 4058, 4346, 4634, 4922]:
		draw_rect(Rect2(x-8, -8, 16, 300), INK)
		draw_rect(Rect2(x-5, -8, 9, 300), Color("5b3539"))
		draw_line(Vector2(x-4,0), Vector2(x-4,288), Color("ae6950"), 2)
		for y in [55,193,270]:
			_band(x-9,y,18,BRASS)
	for x in [3920,4184,4448,4712]:
		draw_texture_rect(BOWER, Rect2(x, 290, 265, 205), false, Color("bce0ce"))
	for span in [Vector3(3940,496,214),Vector3(4270,458,550)]:
		for start in range(0,int(span.z),256):
			var w := minf(256, span.z - start)
			draw_texture_rect_region(ROSES, Rect2(span.x + start, span.y - 27, w, 30), Rect2(0,0,w,36))
	# Keep the lower path open. The choir loft is secured to the back wall.
	for i in 4:
		var platform := _level.get_node("Terrain/Minstrels%d" % i)
		for dir in [-1,1]:
			var x: float = platform.position.x + (18 if dir == -1 else platform.size.x - 18)
			var tip := Vector2(x, platform.position.y + 48)
			var joint := tip + Vector2(-dir*33, -24)
			draw_line(tip, joint, INK, 7)
			draw_line(tip, joint, Color("955744"), 2)


func _gallery() -> void:
	# Two bays of books take the place of stained glass near the archive.
	for x in [3855, 4143]:
		draw_texture(BOOKS, Vector2(x,-47), Color("859bafca"))
		_band(x, 246, 288, Color("638887"))
	draw_texture_rect(WHEEL, Rect2(4324, 386, 187, 187), false, Color("cda7787d"))
	for x in [1061, 3344]:
		var y := 120 if x < 2000 else 0
		draw_rect(Rect2(x-36,y,260,201), Color("1b143272"))
		_band(x-36,y,260,Color("795254"))
		for dx in [-34,-25,-14,201,211,219]:
			var top := Vector2(x+dx,y+4)
			draw_line(top, top+Vector2(0,178), Color("42152d"), 10)
			draw_line(top, top+Vector2(0,178), Color("983545"), 2)
			draw_line(top+Vector2(-3,158),top+Vector2(3,158),BRASS,3)


func _bridge() -> void:
	for i in range(2,7):
		var slab := _level.get_node("Terrain/Battlement%d" % i)
		var x: int = roundi(slab.position.x)
		var w: int = roundi(slab.size.x)
		var y: int = roundi(slab.position.y + slab.size.y)
		var columns := 2 if w > 248 else 1
		for j in columns:
			var center := x + roundi((j + 0.5) * w / columns)
			_pier(center, y, w / float(columns) * 0.49)
		_band(x+3,y-7,w-6,Color("7d6a80"))
		for j in range(11,w-9,11):
			var end := y + 3 + posmod(j*23 + i*11, 7 if i == 2 else 24)
			_ice(Vector2(x+j,y),end-y)
	# Behind the lower door the outer wall joins the underside of the keep.
	draw_texture_rect(WALL,Rect2(4148,368,256,240),false,Color("b1ccfc"))
	_band(4142,364,151,Color("667798"))
	for j in 6:
		draw_rect(Rect2(4145 + j*9, 363 - j*4, 57 - 9*j, 4), Color("171730"))
	for x in [4148,4390]:
		draw_rect(Rect2(x-3,367,19,239),INK)
		draw_rect(Rect2(x,367,11,239),Color("2a3455"))
		draw_line(Vector2(x+2,367),Vector2(x+2,606),Color("675f87"),2)
		for y in [394,433,557,590]:
			_band(x-2,y,16,Color("567086"))
	_band(4143,398,265,COLD)
	for slab in _level.get_node("Terrain").get_children():
		if slab.position.x < 2892 or slab.position.y < 500:
			continue
		var length: int = roundi(slab.size.x)
		for i in range(0,length,8):
			var h := 2 + posmod(11*i + length,5)
			var p: Vector2 = slab.position + Vector2(i,-h)
			draw_rect(Rect2(p, Vector2(mini(8,length-i),h+1)), Color("578398"))
			draw_rect(Rect2(p, Vector2(mini(8,length-i),2)),Color("bce8ef"))


func _pier(x: int, y: int, span: float) -> void:
	var height: float = _level.world_size.y - y
	draw_rect(Rect2(x-30,y,60,height),INK)
	draw_texture_rect(STONE,Rect2(x-27,y,54,height), true, Color("b0a7d2"))
	draw_rect(Rect2(x-27,y,54,height),Color("10102c99"))
	for s in [-1,1]:
		var edge := Vector2(x+s*24,y)
		draw_line(edge,edge+Vector2.DOWN*height, Color("3c3962"),3)
		for i in 8:
			var w := (span-24) * pow(1.0-i/8.0,2)
			var x0 := roundf(edge.x - (w if s < 0 else 0))
			draw_rect(Rect2(x0,y+6*i,w+2,7),INK)
			draw_rect(Rect2(x0+1,y+6*i,w,4),Color("353054"))
	for dy in [6,45,56,182]:
		if dy < height:
			_band(x-33,y+dy,66,Color("5e5d8a"))


func _ice(p: Vector2, height: int) -> void:
	var point := p + Vector2(1,height)
	draw_colored_polygon(PackedVector2Array([p-Vector2(4,0),p+Vector2(4,0),point]),Color("477799"))
	draw_line(p-Vector2(2,0),point,Color("93c7ea"),1)
