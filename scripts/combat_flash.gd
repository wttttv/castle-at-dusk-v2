extends Node2D

var _age := 0.0
var _tint: Color
var _ground: bool


static func shadow(actor: Node2D, width: int) -> void:
	for i in 3:
		actor.draw_rect(Rect2(-width + i * 3, -1 - i, width * 2 - i * 6, 2 + i * 2), Color("0704194f"))


static func burst(origin: Node2D, offset: Vector2, tint: Color, ground := false) -> void:
	if not origin.get_node("/root/CastleSave").settings.motion:
		return
	# Sparks outlive a slain guard. Keep them out of Enemies and in world space.
	var layer := origin.get_tree().current_scene as Node2D
	if not layer:
		layer = origin.get_parent() as Node2D
	if not layer:
		return
	var spark := new()
	spark._ground = ground
	spark._tint = tint
	spark.z_index = 7
	spark.position = layer.to_local(origin.global_position + offset)
	layer.add_child(spark)


func _process(delta: float) -> void:
	_age += delta
	if _age >= 0.24:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var t := _age / 0.24
	for i in 10:
		var direction := Vector2.from_angle(0.35 + i * TAU / 10)
		var p := direction * (5 + t * (13 + i % 4 * 3))
		if _ground:
			p.y = -absf(p.y) * (1.0 - t) * 0.9 - 2
		var width := 2 if t > 0.48 else 3
		var tint := Color(_tint, 1.0 - t * t)
		draw_rect(Rect2(p.round(), Vector2(width, width)), tint)
		if not _ground and i % 2 == 0:
			draw_line(p.round(), (p * (0.25 + 0.75 * t)).round(), tint, 2)
	if t < 0.32 and not _ground:
		draw_rect(Rect2(-2, -11, 4, 22), Color("fff7db"))
		draw_rect(Rect2(-9, -2, 18, 4), Color("fff7db"))
