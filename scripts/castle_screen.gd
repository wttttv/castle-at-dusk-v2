extends Node

## Keep the course 768 units wide in both orientations. On tall screens
## the HUD and controls live above and below a separate view of the same world.
signal layout_changed
const BASE := Vector2i(768, 432)
const TOUCH_HEIGHT := 984
const MIN_HEIGHT := 856
var portrait := false
var height := BASE.y
var field := Rect2(Vector2.ZERO, Vector2(BASE))
var _queued := false


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	get_window().size_changed.connect(_queue_resize)
	_resize()


func _queue_resize() -> void:
	if not _queued:
		_queued = true
		_resize.call_deferred()


func _resize() -> void:
	_queued = false
	var size := get_window().size
	if size.x < 1 or size.y < 1:
		return
	var touch := DisplayServer.is_touchscreen_available()
	var target := roundi(float(BASE.x) * size.y / size.x)
	var minimum := TOUCH_HEIGHT if touch else MIN_HEIGHT
	configure(target if target >= minimum else BASE.y)


func configure(units: int) -> void:
	if units == height:
		return
	height = units
	portrait = height >= MIN_HEIGHT
	if portrait:
		var margin := roundf(clampf(152 + (height - TOUCH_HEIGHT) * 0.125, 152, 238))
		var span := 432 + 2 * clampi(roundi((height - 1090) * 0.17), 0, 94)
		field = Rect2(0, margin, BASE.x, span)
	else:
		field = Rect2(Vector2.ZERO, Vector2(BASE))
	get_window().content_scale_size = Vector2i(BASE.x, height)
	layout_changed.emit()


func view() -> Rect2:
	return Rect2(field.position - get_viewport().get_canvas_transform().origin, field.size)


func middle() -> Vector2:
	return Vector2(BASE.x * 0.5, height * 0.5)


func title_y() -> float:
	return roundf(minf(750, height * 0.42)) - 72
