extends "res://scripts/deflectable.gd"

const SPEED := 265.0


func _update_flight() -> void:
	$Flame.frame = floori(_time * 18) % 8


func _on_return() -> void:
	$Glow.color = Color("7bd7ff")
	$Flame.modulate = Color("a5eaff")


func _on_hit() -> void:
	$Flame.hide()
	var audio := get_node("/root/CastleAudio") as Sound
	audio.play_at(global_position, Sound.FIRE_HIT, -13.0)


func _update_burst(progress: float) -> void:
	$Glow.energy = 1.6 * (1.0 - smoothstep(0.0, 1.0, progress))


func _draw() -> void:
	if not _burst:
		return
	var progress := _time / BURST_TIME
	draw_circle(Vector2.ZERO, 12 * (1.0 - progress), Color("fff7a4"))
	for i in 10:
		var dir := Vector2.from_angle(i * TAU / 10)
		var pos := dir * (6 + (12 + i % 4 * 3) * progress)
		draw_line(pos, pos + dir * 5, Color("ff8720", 1.0 - progress), 3)
