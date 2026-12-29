extends CharacterBody2D

const Player := preload("res://scripts/player.gd")
const Sound := preload("res://scripts/castle_audio.gd")
const MAX_AGE := 2.12
const BURST_TIME := 0.22

var caster: CharacterBody2D
var damage: int
var _time := 0.0
var _burst := false
var reflected := false


func _physics_process(delta: float) -> void:
	_time += delta
	if _burst:
		_update_burst(_time / BURST_TIME)
		queue_redraw()
		if _time >= BURST_TIME:
			queue_free()
		return
	if _time >= MAX_AGE:
		queue_free()
		return
	_update_flight()
	var hit := move_and_collide(velocity * delta)
	if hit == null:
		return
	var target := hit.get_collider()
	var player := target as Player
	if player != null and player.is_physics_processing():
		_player_contact()
		if player.can_parry(global_position.x, true):
			player.parry(true)
			reflected = true
			_time = 0.0
			collision_mask = 5
			velocity *= -1.35
			rotation = velocity.angle()
			_on_return()
			return
		player.receive_hit(damage, signf(velocity.x))
	elif reflected and target and target.has_method("take_damage"):
		target.take_damage(35, "reflection")
	_burst = true
	_time = 0.0
	_on_hit()
	queue_redraw()


func _player_contact() -> void:
	pass


func _update_flight() -> void:
	pass


func _on_return() -> void:
	pass


func _on_hit() -> void:
	pass


func _update_burst(_progress: float) -> void:
	pass
