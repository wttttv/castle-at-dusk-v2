extends Node2D

var lit := false:
	set(value):
		lit = value
		queue_redraw()
var _time := 0.0


func _ready() -> void:
	z_index = -1
	material = CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	get_node("/root/CastleSave").settings_changed.connect(_motion)
	_motion()


func _motion() -> void:
	set_process(get_node("/root/CastleSave").settings.motion)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if get_viewport_rect().grow(80).has_point(get_global_transform_with_canvas().origin):
		queue_redraw()


func _draw() -> void:
	for i in 4:
		var w := 17 - i * 3
		var h := 4 if i != 3 else 32
		draw_rect(Rect2(-w, -i * 4 - h, w * 2, h), Color("332638"))
		draw_rect(Rect2(-w, -i * 4 - h, w * 2, 2), Color("b58051"))
	draw_rect(Rect2(-2, -44, 4, 30), Color("702c45"))
	for i in 5:
		for side in [-1, 1]:
			draw_rect(Rect2(side * (9 + i * 2) - 2, -44 - i * 3, 4, 5), Color("e4b565"))
	var y := roundf(-56 + sin(_time * 3) * 2)
	var tint := Color("fb374d") if lit else Color("ad759d")
	draw_circle(Vector2(0, y), 19 + 3 * sin(_time * 4), Color(tint, 0.14))
	for i in range(-6, 7):
		var w := 7 - absi(i)
		draw_rect(Rect2(-w, y + i * 2, w * 2, 2), tint if i > 0 else tint.lightened(0.35))
		draw_rect(Rect2(-w, y + i * 2, 2, 2), Color("fff0b4"))
	if lit and is_processing():
		for i in 11:
			var t := fposmod(_time * 0.53 + 0.37 * i, 1.0)
			draw_rect(Rect2(roundf(17 * sin(t * 3 + i * 8)), -40 - roundf(58 * t), 2, 2), Color(1, 0.7, 0.35, 1 - t))
