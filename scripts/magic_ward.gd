extends Node2D

signal expired

const CYAN := Color("78edff")
const WHITE := Color("daffff")

var _time := 0.0
var _broken := false
var _glint := 0.0


func _ready() -> void:
	z_index = 2
	add_to_group(&"magic_wards")


func deflect() -> bool:
	if _glint > 0.0:
		return false
	_glint = 0.24
	return true


func shatter() -> void:
	remove_from_group(&"magic_wards")
	_broken = true
	_time = 0.0
	expired.emit()
	queue_redraw()


func _physics_process(delta: float) -> void:
	_time += delta
	_glint = maxf(0, _glint - delta)
	if _broken and _time >= 0.24:
		queue_free()
	queue_redraw()


func _draw() -> void:
	if _broken:
		var progress := _time / 0.24
		for i in 12:
			var dir := Vector2.from_angle(i * TAU / 12)
			var pos := dir * (26.0 + (15 + i % 3 * 5) * progress)
			draw_line(pos, pos + dir.rotated(0.7) * 7, Color(WHITE, 1.0 - progress), 2)
		return

	var radius := 27.0 + sin(_time * 5) * 0.8
	var opacity := 0.9 + 0.1 * cos(_time * 3)
	var flash := maxf(_glint / 0.24, 1.0 - smoothstep(0.0, 0.3, _time))
	draw_circle(Vector2.ZERO, radius, Color("49bfff", opacity * (0.13 + flash * 0.4)))
	draw_circle(Vector2.ZERO, radius, Color("3188ef", 0.45 * opacity), false, 4)
	draw_circle(Vector2.ZERO, radius, Color(CYAN, opacity), false, 1)
	for i in 4:
		var a := i * PI / 2 + _time * 0.7
		draw_arc(Vector2.ZERO, radius - 3, a + 0.24, a + 1.05, 12, Color(CYAN, opacity * 0.8), 1)
		var pos := Vector2.from_angle(a) * radius
		var gem := PackedVector2Array([pos + Vector2.UP * 5, pos + Vector2.RIGHT * 3,
			pos + Vector2.DOWN * 5, pos + Vector2.LEFT * 3])
		draw_colored_polygon(gem, Color(WHITE, opacity))
