extends CharacterBody2D

const Player := preload("res://scripts/player.gd")
const Sound := preload("res://scripts/castle_audio.gd")
const SPEED := 265.0
const MAX_AGE := 2.12

var caster: CharacterBody2D
var damage: int
var _time := 0.0
var _burst := false
var reflected := false


func _physics_process(delta: float) -> void:
	_time += delta
	if _burst:
		$Glow.energy = 1.6 * (1.0 - smoothstep(0.0, 0.22, _time))
		queue_redraw()
		if _time >= 0.22:
			queue_free()
		return
	if _time >= MAX_AGE:
		queue_free()
		return
	$Flame.frame = floori(_time * 18) % 8
	var hit := move_and_collide(velocity * delta)
	if hit == null:
		return
	var target := hit.get_collider()
	var player := target as Player
	if player != null and player.is_physics_processing():
		if player.can_parry(global_position.x):
			player.parry()
			if is_instance_valid(caster):
				caster.stagger()
			reflected = true
			_time = 0.0
			collision_mask = 5
			velocity *= -1.35
			rotation = velocity.angle()
			$Glow.color = Color("7bd7ff")
			$Flame.modulate = Color("a5eaff")
			return
		player.receive_hit(damage, signf(velocity.x))
	elif reflected and target and target.has_method("take_damage"):
		target.take_damage(35, "reflection")
	_burst = true
	_time = 0.0
	$Flame.hide()
	var audio := get_node("/root/CastleAudio") as Sound
	audio.play_at(global_position, Sound.FIRE_HIT, -13.0)
	queue_redraw()


func _draw() -> void:
	if not _burst:
		return
	var progress := _time / 0.22
	draw_circle(Vector2.ZERO, 12 * (1.0 - progress), Color("fff7a4"))
	for i in 10:
		var dir := Vector2.from_angle(i * TAU / 10)
		var pos := dir * (6 + (12 + i % 4 * 3) * progress)
		draw_line(pos, pos + dir * 5, Color("ff8720", 1.0 - progress), 3)
