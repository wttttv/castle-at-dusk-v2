extends Sprite2D

## A single heal at a fixed point in the chapter. It never advances blood
## abilities and never spends the charge when the hero is at full health.
const Player := preload("res://scripts/player.gd")
const Audio := preload("res://scripts/castle_audio.gd")
const Flash := preload("res://scripts/combat_flash.gd")
const HALO := preload("res://assets/game/dusk/halo.png")
const HEAL := 30
var _time := 0.0
@onready var _save := get_node("/root/CastleSave")
@onready var _sound: Audio = get_node("/root/CastleAudio")
@onready var _hero := get_node("../Vampire") as Player


func _physics_process(delta: float) -> void:
	_time += delta
	var cel := floori(_time * 9) % 8 if _save.settings.motion else 0
	if frame != cel:
		frame = cel
		queue_redraw()
	var gap := _hero.global_position - global_position
	if absf(gap.x) > 24 or absf(gap.y) > 14 or not _hero.is_on_floor():
		return
	if _hero.health <= 0 or _hero.health >= _hero.max_health:
		return
	frame = 8
	set_physics_process(false)
	_hero.heal(HEAL)
	Flash.burst(self, Vector2.UP * 30, Color("ffba7d"))
	_sound.play_at(global_position, Audio.WARD, -17, 1.16)
	queue_redraw()


func _draw() -> void:
	if frame < 8:
		var color := Color("fb2554", 0.38 + 0.13 * sin(frame * PI / 4))
		draw_texture_rect(HALO, Rect2(-44, -80, 88, 88), false, color)
