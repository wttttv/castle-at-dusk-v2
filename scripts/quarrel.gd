extends "res://scripts/deflectable.gd"

const SPEED := 412.0
const SPARKS := [Vector2(-30, -12), Vector2(-9, -17), Vector2(-17, 7), Vector2(6, -16), Vector2(-32, 3)]


func _player_contact() -> void:
	if is_instance_valid(caster):
		caster.engaged = true


func _on_return() -> void:
	$Shaft.modulate = Color("99ffff")
	queue_redraw()


func _on_hit() -> void:
	$Shaft.hide()
	var audio := get_node("/root/CastleAudio") as Sound
	audio.play_at(global_position, Sound.RICOCHET, -22.0, 1.4)


func _draw() -> void:
	var color := Color("78f7ff") if reflected else Color("ffc169")
	if not _burst:
		draw_line(Vector2(-58, 0), Vector2(-28, 0), Color(color, 0.32))
		draw_line(Vector2(-39, -1), Vector2(-20, -1), Color(color, 0.65))
		return
	var t := _time / BURST_TIME
	for v: Vector2 in SPARKS:
		var point := (v * t + Vector2.DOWN * 13 * t * t).round()
		draw_line(point, point + v * (0.25 - 0.20 * t), Color(color, 1.0 - t), 2)
