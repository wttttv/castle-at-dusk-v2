extends Control

# Two-pixel grid. The backdrop stays cached while the cape and bats move.
const BATS := [
	["##.........##", ".###.....###.", "..###.#.###..", "...#######...", ".....###....."],
	[".............", ".............", ".####.#.####.", "#############", "#..#.###.#..#"],
	[".............", "......#......", "....#####....", "..#########..", ".##..###..##.", ".#.........#."],
]
const LETTERS := {
	"З":["11110","00001","00001","01110","00001","00001","11110"],
	"А":["01110","10001","10001","11111","10001","10001","10001"],
	"М":["10001","11011","10101","10101","10001","10001","10001"],
	"О":["01110","10001","10001","10001","10001","10001","01110"],
	"К":["10001","10010","10100","11000","10100","10010","10001"],
	"В":["11110","10001","10001","11110","10001","10001","11110"],
	"С":["01111","10000","10000","10000","10000","10000","01111"],
	"У":["10001","10001","10001","01111","00001","00001","11110"],
	"Е":["11111","10000","10000","11110","10000","10000","11111"],
	"Р":["11110","10001","10001","11110","10000","10000","10000"],
	"Х":["10001","10001","01010","00100","01010","10001","10001"],
}
const SPIRES := preload("res://assets/game/dusk/spires.png")
const OVERLOOK := preload("res://assets/game/dusk/overlook.png")
var _time := 0.0


@onready var _sky := Node2D.new()
@onready var _flight_layer := Node2D.new()
@onready var _wordmark := Node2D.new()


func _ready() -> void:
	_sky.draw.connect(_landscape.bind(_sky))
	add_child(_sky)
	_flight_layer.draw.connect(_flight.bind(_flight_layer))
	add_child(_flight_layer)
	_wordmark.draw.connect(_draw_logo)
	add_child(_wordmark)
	CastleScreen.layout_changed.connect(_layout)
	_layout()


func _layout() -> void:
	var tall: bool = CastleScreen.portrait
	var factor := maxf(2, (CastleScreen.title_y() + 72) / 216.0) if tall else 2.0
	_sky.scale = Vector2.ONE * factor
	_sky.position.x = 768 - 384 * factor
	_sky.position.y = minf(0, roundf((CastleScreen.title_y() - 360) * 0.5)) if tall else 0
	_flight_layer.scale = _sky.scale
	_flight_layer.position = _sky.position
	_sky.queue_redraw()
	_flight_layer.queue_redraw()
	_wordmark.queue_redraw()


func _draw_logo() -> void:
	if not CastleScreen.portrait:
		return
	var c := _wordmark
	var y := int(CastleScreen.title_y())
	c.draw_rect(Rect2(0, y + 71, 768, CastleScreen.height - y), Color("0d0e1c"))
	c.draw_texture_rect(SPIRES, Rect2(0, CastleScreen.height - 310, 876, 310), false, Color("7d629388"))
	_title(c, "ЗАМОК", 152, y, 16)
	_title(c, "В СУМЕРКАХ", 160, y + 143, 8)
	c.draw_rect(Rect2(152, y + 229, 464, 3), Color("844753"))
	for i in 23:
		var w := 11 - absi(i - 11)
		c.draw_rect(Rect2(384 - w, y + 219 + i, 1 + w * 2, 1), Color("ffcd84"))


func _process(delta: float) -> void:
	if not CastleSave.settings.motion:
		return
	_time += delta
	_flight_layer.queue_redraw()


func _flight(c: Node2D) -> void:
	for i in 7:
		var cycle := _time * (0.25 + 0.024 * i) + 2.45 * i
		var x := roundi(276 + 80 * cos(cycle))
		var y := roundi(53 + 19 * sin(1.7 * cycle) + 4 * sin(cycle * 5))
		var bat: Array = BATS[[0, 1, 2, 1][(int(_time * 11) + i) % 4]]
		for j in bat.size():
			for k in bat[j].length():
				if bat[j][k] == "#":
					c.draw_rect(Rect2(x + k, y + j, 1, 1), Color("171327"))
	# Keep his boots and the rim of the parapet above the title in portrait.
	var footing := 197
	if CastleScreen.portrait:
		footing = mini(footing, floori((CastleScreen.title_y() - _sky.position.y) / _sky.scale.y) - 7)
	var frame := floori(_time * 9) % 16
	c.draw_texture_rect_region(OVERLOOK, Rect2(270, footing - 107, 114, 144), Rect2(frame * 120, 0, 114, 144))
	for i in 45:
		var t := fposmod(_time * 0.14 + i * 0.21, 1)
		var point := Vector2((i * 43) % 384 + 5 * sin(i + t * 9), 218 - t * 71).round()
		c.draw_rect(Rect2(point, Vector2.ONE), Color(1, 0.53, 0.29, 0.8 * sin(PI * t)))


func _landscape(c: Node2D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 711
	for y in range(0, 216, 3):
		var shade := Color("171629").lerp(Color("76405d"), smoothstep(5, 115, y))
		shade = shade.lerp(Color("ee825e"), smoothstep(90, 165, y))
		c.draw_rect(Rect2(0, y, 384, 3), shade)
	for i in 153:
		c.draw_rect(Rect2(rng.randi_range(0, 383), rng.randi_range(0, 94), 1, 1), Color(1, 0.84, 0.68, rng.randf_range(0.1, 0.86)))
	for r in [63, 54, 47, 42, 40]:
		for y in range(-r, r + 1):
			var x := roundi(sqrt(r * r - y * y))
			var tint := Color("ffbe7a16") if r > 40 else Color("fff1bf").lerp(Color("ffa372"), (y + 40.0) / 80.0)
			c.draw_rect(Rect2(281 - x, 76 + y, x * 2, 1), tint)
	for i in 48:
		c.draw_rect(Rect2(rng.randi_range(180, 375), rng.randi_range(59, 141), rng.randi_range(6, 70), rng.randi_range(1, 3)), Color("f6897544"))
	for layer in 3:
		for x in 384:
			var top := 139 + layer * 17 + roundi(12 * sin(x * 0.05 + layer * 4) + 4 * sin(x * 0.13) + rng.randf_range(-2, 2))
			c.draw_rect(Rect2(x, top, 1, 216 - top), [Color("81435a"), Color("522f50"), Color("30203e")][layer])
	for i in 20:
		var x := rng.randi_range(168, 383)
		_tower(c, x, rng.randi_range(114, 159), rng.randi_range(3, 7), Color("502946"), true)
	var wall := Color("1b172e")
	for tower in [[236,111,8],[252,90,9],[301,89,10],[285,76,8],[268,69,13],[320,109,8],[224,131,5]]:
		_tower(c, tower[0], tower[1], tower[2], wall, false)
	for x in range(221, 326):
		var base := 128 + (x % 6) / 3 * 3
		c.draw_rect(Rect2(x, base, 1, 44), Color("141326"))
		c.draw_rect(Rect2(x, 160 + rng.randi_range(-6, 6), 1, 60), Color("100f1f"))
	for arch in 3:
		for j in 22:
			var h := 9 + roundi(17 - sqrt(121 - (j - 11) ** 2))
			c.draw_rect(Rect2(315 + arch * 22 + j, 145, 1, h if j > 2 else 66), wall)
	_tower(c, 233, 142, 9, Color("100f1f"), false)
	_tower(c, 304, 125, 10, Color("100f1f"), false)
	for x in 384:
		var h := roundi(196 - 10 * cos(x * 0.036) + rng.randf_range(-3, 3))
		c.draw_rect(Rect2(x, h, 1, 220 - h), Color("0d0e1c"))
		if x < 203 and not CastleScreen.portrait:
			c.draw_rect(Rect2(x, 0, 1, 216), Color(0.043, 0.044, 0.097, 0.89 * (1.0 - smoothstep(85, 203, x))))
	for tree in [[0,94],[16,142],[365,132],[379,78],[343,163],[194,166],[181,177]]:
		for y in range(tree[1], 216):
			var width := roundi((y - tree[1]) * 0.12 + ((y - tree[1]) % 10) * 0.45 * rng.randf())
			c.draw_rect(Rect2(tree[0] - width, y, width * 2 + 1, 1), Color("0d0e1c"))
	if CastleScreen.portrait:
		return
	_title(c, "ЗАМОК", 30, 43, 4)
	_title(c, "В СУМЕРКАХ", 30, 81, 2)
	c.draw_rect(Rect2(30, 105, 114, 1), Color("985553"))
	for i in 7:
		var w := 3 - absi(i - 3)
		c.draw_rect(Rect2(87 - w, 102 + i, 1 + w * 2, 1), Color("ffcd84"))


func _tower(c: Node2D, x: int, y: int, width: int, tone: Color, far: bool) -> void:
	var peak := y - width * 3
	c.draw_rect(Rect2(x - width, y, width * 2, 187 - y), tone)
	c.draw_rect(Rect2(x - width, y, 2, 37), tone.lightened(0.095))
	c.draw_rect(Rect2(x - width - 2, y - 2, width * 2 + 4, 4), tone)
	c.draw_rect(Rect2(x, peak - 7, 1, 10), tone)
	if width >= 9:
		for i in 13:
			c.draw_rect(Rect2(x + i, peak - 6 + roundi(sin(i * 0.4)), 1, 5 - i / 3), Color("a32944"))
	for j in range(0, width * 3):
		var w := j / 3
		c.draw_rect(Rect2(x - w, peak + j, 1 + w * 2, 1), tone)
		if j > 7:
			c.draw_rect(Rect2(x - w, peak + j, 2, 1), tone.lightened(0.15))
	if far:
		return
	for k in range(y + 7, 150, 12):
		for j in range(x - width + 4, x + width - 1, 6):
			var lit := (k * j) % 7 < 3
			c.draw_rect(Rect2(j, k, 2, 5), Color("ffac60") if lit else Color("080b1c"))
			c.draw_rect(Rect2(j, k - 1, 1, 3), Color("ffe6a1") if lit else Color("080b1c"))


func _title(c: Node2D, word: String, x: int, y: int, unit: int) -> void:
	for letter in word:
		if letter == " ":
			x += 3 * unit
			continue
		for row in 7:
			for col in 5:
				if LETTERS[letter][row][col] == "1":
					var rect := Rect2(x + col * unit, y + row * unit, unit, unit)
					c.draw_rect(Rect2(rect.position + Vector2(0, 1), rect.size), Color("963044"))
					c.draw_rect(rect, Color("fff1c9").lerp(Color("efad68"), row / 7.0))
		x += 6 * unit
