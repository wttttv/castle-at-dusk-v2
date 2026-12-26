extends CanvasLayer

## Touch coordinates are viewport units (768 × 432) after Godot applies stretch.
## Keep the lower centre clear for the avatar and the top row for the HUD.
signal touch_mode_changed(enabled: bool)

const CENTRES := {
	&"move_left": Vector2(44, 384),
	&"crouch": Vector2(112, 384),
	&"move_right": Vector2(180, 384),
	&"jump": Vector2(714, 378),
	&"attack": Vector2(632, 378),
	&"feed": Vector2(674, 302),
	&"dash": Vector2(598, 302),
	&"pause": Vector2(733, 34),
}
const WALK := [&"move_left", &"crouch", &"move_right"]
const ABILITIES := [&"attack", &"feed", &"dash"]
const INK := Color("0d0e19")
const BRASS := Color("c48c52")
const LIGHT := Color("ffda9d")
const PALETTE := {
	"g": BRASS, "y": LIGHT, "r": Color("c33156"), "p": Color("ff8493"),
	"w": Color("fff3dc"), "s": Color("9cb5d3"), "v": Color("875780"),
}
const SIGNS := {
	&"move_left": [
		".....g.....", "....gy.....", "...gyy.....", "..gyyyggggg",
		".gywwwwwwwy", "gywwyyyyyyy", ".gyyyyyyyyg", "..gyygggggg",
		"...gyg.....", "....gg.....", ".....g.....",
	],
	&"jump": [
		".....w.....", "....wyw....", "...wyyyw...", "..wyyyyyw..",
		".wyygggyyw.", "gygg.y.ggyg", "gg..gyg..gg", "....gyg....",
		".....g.....", "..ggggggg..", "..yyyyyyy..",
	],
	&"locked": [
		"....ggg....", "...gyyyg...", "..gy...yg..", "..gy...yg..",
		"..gy...yg..", ".yyyyyyyyy.", ".gyyygyyyg.", ".gyyg.gyyg.",
		".gyyy.yyyg.", ".gyyyyyyyg.", "..ggggggg..",
	],

}

static var _prefer_touch := DisplayServer.is_touchscreen_available()
var touch_mode := false
var _fingers: Dictionary[int, StringName] = {}
var _signs: Dictionary[StringName, Texture2D] = {}
var _meters: Dictionary[StringName, int] = {}
var _locked := true
var _pulse := 0
var _bite := false
@onready var _surface := Node2D.new()
var _emulate_mouse := false
var _base_limit := -1

@onready var _finish: Control = $"../Finish"
@onready var _hero := $"../../Vampire"
@onready var _hud := get_parent()
@onready var _camera: Camera2D = $"../../Vampire/Camera2D"


func _ready() -> void:
	layer = 8
	_emulate_mouse = Input.emulate_mouse_from_touch
	_surface.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_surface.draw.connect(_paint)
	add_child(_surface)
	_finish.visibility_changed.connect(_refresh)
	touch_mode = _prefer_touch
	_refresh()
	_capture_camera.call_deferred()


func _capture_camera() -> void:
	# The level sets camera limits after its children have entered the tree.
	_base_limit = _camera.limit_bottom
	_fit_camera()


func _fit_camera() -> void:
	if _base_limit < 0:
		return
	# Keep the basement spawn and low platforms above the thumb row.
	_camera.limit_bottom = _base_limit + (84 if touch_mode else 0)
	_camera.reset_smoothing()


func _refresh() -> void:
	var playing := not get_tree().paused and not _finish.visible
	# A touch must not also generate a left mouse attack. Menus still need clicks.
	Input.emulate_mouse_from_touch = _emulate_mouse and not playing
	visible = playing and touch_mode
	if not visible:
		_release_all()
	elif _signs.is_empty():
		_build_signs()


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	match what:
		NOTIFICATION_PAUSED, NOTIFICATION_UNPAUSED:
			_refresh()
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			_release_all()


func _exit_tree() -> void:
	_release_all()
	Input.emulate_mouse_from_touch = _emulate_mouse


func _switch_mode(enabled: bool) -> void:
	if enabled == touch_mode:
		return
	_prefer_touch = enabled
	touch_mode = enabled
	_refresh()
	_fit_camera()
	touch_mode_changed.emit(enabled)


func _input(event: InputEvent) -> void:
	if _finish.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_switch_mode(false)
	elif event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			_switch_mode(true)
			var action := _hit(event.position)
			if action == &"pause":
				_pause()
			else:
				_set_finger(event.index, action)
		else:
			_set_finger(event.index, &"")
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index in _fingers:
		# Slide the left thumb to change direction. Keep jumps and attacks captured
		# by their initial finger so small thumb movements can't trigger another.
		if _fingers[event.index] in WALK or _fingers[event.index] == &"":
			var action := _hit(event.position)
			_set_finger(event.index, action if action in WALK else &"", true)
		get_viewport().set_input_as_handled()


func _pause() -> void:
	_release_all()
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = &"pause"
		event.pressed = down
		Input.parse_input_event(event)


func _hit(point: Vector2) -> StringName:
	var nearest := &""
	var best := INF
	for action: StringName in CENTRES:
		var offset: Vector2 = point - CENTRES[action]
		var distance := offset.length_squared()
		if maxf(absf(offset.x), absf(offset.y)) <= _radius(action) + 6 and distance < best:
			best = distance
			nearest = action
	return nearest


func _set_finger(index: int, action: StringName, keep := false) -> void:
	var old: StringName = _fingers.get(index, &"")
	if old == action and (not action.is_empty() or keep):
		return
	_fingers.erase(index)
	if old != &"" and not _fingers.values().has(old):
		Input.action_release(old)
	if action != &"" and not _fingers.values().has(action):
		Input.action_press(action)
	if keep or action != &"":
		_fingers[index] = action
	_surface.queue_redraw()


func _release_all() -> void:
	for index in _fingers.keys():
		_set_finger(index, &"")


func _process(_delta: float) -> void:
	if not visible:
		return
	var locked: bool = not _hero.dash_unlocked()
	if _locked != locked:
		_locked = locked
		_surface.queue_redraw()
	var pulse := roundi((_hud.feed_icon.scale.x - 1.0) * 24)
	if _pulse != pulse or _bite != _hud._ready_to_feed:
		_pulse = pulse
		_bite = _hud._ready_to_feed
		_surface.queue_redraw()
	for action: StringName in ABILITIES:
		var bar: TextureProgressBar = _hud.get(action + "_icon")
		var filled := roundi(bar.value * 32)
		if _meters.get(action, -1) != filled:
			_meters[action] = filled
			_surface.queue_redraw()


func _radius(action: StringName) -> int:
	match action:
		&"pause": return 23
		&"attack", &"jump": return 37
		_: return 30


func _build_signs() -> void:
	_signs[&"pause"] = preload("res://assets/game/dusk/ui_pause.png")
	_signs[&"attack"] = preload("res://assets/game/dusk/ui_sword.png")
	_signs[&"feed"] = preload("res://assets/game/dusk/ui_drop.png")
	_signs[&"dash"] = preload("res://assets/game/dusk/ui_dash.png")
	for action: StringName in SIGNS:
		var image := Image.create_empty(11, 11, false, Image.FORMAT_RGBA8)
		for y in range(11):
			for x in range(11):
				var symbol: String = SIGNS[action][y][x]
				if symbol != ".":
					image.set_pixel(x, y, PALETTE[symbol])
		_signs[action] = ImageTexture.create_from_image(image)
		if action == &"move_left":
			image.flip_x()
			_signs[&"move_right"] = ImageTexture.create_from_image(image)
			image.rotate_90(CLOCKWISE)
			_signs[&"crouch"] = ImageTexture.create_from_image(image)


func _paint() -> void:
	for action: StringName in CENTRES:
		var radius := _radius(action)
		var held := _fingers.values().has(action)
		var centre: Vector2 = CENTRES[action] + Vector2(0, 2 if held else 0)
		var locked := action == &"dash" and _locked
		var amount: int = _meters.get(action, 32)
		var edge := LIGHT if held else Color("ad8054")
		var face := Color("642337ea") if held else Color("11101cc0")
		if action == &"feed" and _bite:
			face = Color("811b3df0")
			edge = Color("ffe6ad")
		_plate(centre, radius, face, edge.darkened(0.35) if locked else edge)
		var size := 22 if action == &"pause" else 33
		if action == &"feed":
			size += _pulse
		var icon := _signs[&"locked" if locked else action]
		var tint := Color("998ca0") if amount < 32 or locked else Color.WHITE
		var pos := centre - Vector2.ONE * floorf(size * 0.5)
		_surface.draw_texture_rect(icon, Rect2(pos, Vector2.ONE * size), false, tint)
		if not locked and amount < 32:
			var start := centre + Vector2(-16, radius - 9)
			_surface.draw_rect(Rect2(start, Vector2(32, 3)), INK)
			_surface.draw_rect(Rect2(start, Vector2(amount, 3)), LIGHT)


func _plate(centre: Vector2, radius: int, face: Color, edge: Color) -> void:
	var r := radius
	var span := 2 * r - 12
	_surface.draw_rect(Rect2(centre + Vector2(6 - r, 2 - r), Vector2(span, 2 * r - 4)), face)
	for sign_x in [-1, 1]:
		var side := centre + Vector2(r - 6 if sign_x == 1 else 2 - r, 6 - r)
		_surface.draw_rect(Rect2(side, Vector2(4, span)), face)
		var vertical := centre + Vector2(r - 2 if sign_x == 1 else -r, 6 - r)
		_surface.draw_rect(Rect2(vertical, Vector2(2, span)), edge)
		var horizontal := centre + Vector2(6 - r, r - 2 if sign_x == 1 else -r)
		_surface.draw_rect(Rect2(horizontal, Vector2(span, 2)), edge)
		for sign_y in [-1, 1]:
			var pin := centre + Vector2(sign_x, sign_y) * (r - 5)
			_surface.draw_rect(Rect2(pin - Vector2(3, 3), Vector2(6, 6)), edge)
			_surface.draw_rect(Rect2(pin - Vector2.ONE, Vector2(2, 2)), LIGHT)
