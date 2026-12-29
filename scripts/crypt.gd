extends Node2D

const MICE := preload("res://assets/game/dusk/burrow.png")
const CHAIN := preload("res://assets/game/dusk/chain.png")
const HALO := preload("res://assets/game/dusk/halo.png")

# Holes are measured from the right edge, so a mouse never runs past its stone.
const RUNS := {&"LowerChamber": 82, &"ShaftCenter": 46, &"WellUpperLanding": 72}
var _runs := PackedFloat32Array()
var _holes: Array[Vector2] = []
var _drips: Array[Vector3] = []
var _hiding := PackedFloat32Array()
var _time := 0.0
@onready var _life := Node2D.new()
@onready var _hero: Node2D = $"../Vampire"


func _ready() -> void:
	for stone_name in RUNS:
		var stone := $"../Terrain".get_node(NodePath(stone_name))
		_holes.append(stone.position + Vector2(stone.size.x - 26, 0))
		_runs.append(RUNS[stone_name])
		_hiding.append(0.0)
	# Drips start on individual iron links and splash on the closest floor.
	for i in [0, 2, 5, 6, 8]:
		var hook := _hook(i, 0 if i == 5 else 1)
		var floor_y: float = $"../Backdrop"._floor_at(hook.x)
		if hook.y < floor_y:
			_drips.append(Vector3(hook.x, hook.y + 4, floor_y))
	add_child(_life)
	_life.draw.connect(_animate)
	CastleSave.settings_changed.connect(_motion)
	_motion()


func _motion() -> void:
	set_process(CastleSave.settings.motion and DisplayServer.get_name() != "headless")
	_life.queue_redraw()


func _process(delta: float) -> void:
	var prev := floori(_time * 30)
	_time += delta
	for i in _holes.size():
		var diff := _hero.position - _holes[i]
		var close := absf(diff.y) < 70 and diff.x > -_runs[i] - 33 and diff.x < 93
		if close or _hiding[i] > 0.0:
			_hiding[i] = minf(1, _hiding[i] + delta * 3.4)
		# Do not reverse a running pose when the player walks away.
		if absf(diff.x) > 720:
			_hiding[i] = 0.0
	if prev != floori(_time * 30):
		_life.queue_redraw()


func _animate() -> void:
	var moving: bool = CastleSave.settings.motion
	var view := CastleScreen.view().grow(148)
	for i in _holes.size():
		var hole := _holes[i]
		if not view.has_point(hole):
			continue
		_life.draw_texture_rect_region(MICE, Rect2(hole - Vector2(24, 34), Vector2(48, 34)),
				Rect2(201, 30, 48, 34))
		var t := _hiding[i] if moving else 0.0
		if t >= 1:
			continue
		var step := floori(_time * 16)
		var frame := step % 8 if t > 0 else posmod(floori(_time * 2) + i, 4)
		var at := hole - Vector2(24 + roundf(_runs[i] * (1 - t)), 24)
		_life.draw_texture_rect_region(MICE, Rect2(at, Vector2(48, 24)),
				Rect2(frame * 48, 0 if t > 0 else 24, 48, 24), Color(Color.WHITE, 1 - smoothstep(0.67, 1, t)))
	if not moving:
		return
	for i in _drips.size():
		var drop := _drips[i]
		if not view.has_point(Vector2(drop.x, drop.z)):
			continue
		var t := fposmod(_time * (0.44 + 0.08 * i) + 0.31 * i, 1)
		if t < 0.33:
			var y := roundf(lerpf(drop.y, drop.z - 6, (t / 0.33) ** 2))
			_life.draw_rect(Rect2(drop.x, y, 2, 5), Color("9bd1e7a5"))
		elif t < 0.51:
			var u := (t - 0.33) / 0.18
			var width := roundf(3 + 16 * u)
			var tint := Color("a3d6e5", 0.6 * (1 - u))
			_life.draw_rect(Rect2(drop.x - width, drop.z - 1, width * 2, 1), tint)
			for side in [-1, 1]:
				_life.draw_rect(Rect2(drop.x + side * width, drop.z - 2 - roundf(sin(PI * u) * 7), 2, 2), tint)


func _hook(bay: int, index: int) -> Vector2:
	var y: float = $"../Backdrop".vault_top(bay)
	var slack := 30 + bay * 17 % 49
	var length := _chain_length(bay, index)
	return Vector2(bay * 256 + 38 + 144 * index, y + 145 + roundf(0.64 * slack) + length)


func _chain_length(bay: int, index: int) -> int:
	return 18 + (bay * 31 + index * 19) % 36


# Criss-crossed iron chains mark the prison. Gaps open towards the guard wing.
func _draw() -> void:
	for bay in 10:
		var x := bay * 256 - 20
		var y: float = get_node("../Backdrop").vault_top(bay)
		var slack := 30 + bay * 17 % 49
		var left := Vector2(x + 7, y + 145)
		for edge in [0, 240]:
			draw_rect(Rect2(left + Vector2(edge - 5, -4), Vector2(15, 13)), Color("121429"))
			draw_rect(Rect2(left + Vector2(edge - 3, -2), Vector2(11, 3)), Color("58546b"))
		for i in 41:
			var u := i / 40.0
			var p := left + Vector2(i * 6, roundf(4 * slack * u * (1.0 - u)))
			draw_rect(Rect2(p, Vector2(7, 5)), Color("11162b"))
			draw_rect(Rect2(p + Vector2(1, 1), Vector2(4, 1)), Color("545472"))
		for i in 2:
			var length := _chain_length(bay, i)
			var hook := _hook(bay, i)
			var a := hook - Vector2(16, length)
			draw_texture_rect_region(CHAIN, Rect2(a, Vector2(32, length)), Rect2(0, 0, 32, length))
			draw_rect(Rect2(hook - Vector2(3, 1), Vector2(6, 8)), Color("12152a"))
			draw_texture_rect(HALO, Rect2(hook - Vector2(28, 27), Vector2(56, 56)),
				false, Color(0.39, 0.75, 0.9, 0.18))
