extends Node2D

const CREST := preload("res://assets/game/dusk/ui_crest.png")
const CLOCK := preload("res://assets/game/dusk/ui_clock.png")
const DARK := Color("100f20d9")
const HONEY := Color("ffdb93")
var _time := 0.0
var _sparks := 0.0
@onready var _hud := get_parent()


func _ready() -> void:
	_hud.blood_bar.draw.connect(_segments)
	_hud._boss_bar.draw.connect(_phases)
	_hud.get_node("Time").draw.connect(_sky)


func _process(delta: float) -> void:
	_time += delta
	_sparks = maxf(0, _sparks - delta)
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(_hud._player):
		return
	var low: bool = _hud._player.health <= 25
	var glow := 0.5 + 0.5 * sin(_time * 6) if low and CastleSave.settings.motion else 0.0
	var tint := Color.WHITE.lerp(Color(1.6, 0.8, 0.86), glow)
	if _sparks > 0 and CastleSave.settings.motion:
		tint = tint.lerp(Color(1.8, 1.8, 1.6), _sparks / 0.24)
	draw_colored_polygon(PackedVector2Array([Vector2(23, 7), Vector2(206, 7), Vector2(212, 13),
		Vector2(212, 24), Vector2(194, 34), Vector2(174, 34), Vector2(161, 48),
		Vector2(23, 48), Vector2(11, 35), Vector2(11, 17)]), DARK)
	draw_line(Vector2(24, 7), Vector2(199, 7), Color("9b6456"), 1)
	draw_line(Vector2(26, 48), Vector2(155, 48), Color("835047"), 1)
	draw_texture(CREST, Vector2(7, 7), tint)


func _segments() -> void:
	var blood: ProgressBar = _hud.blood_bar
	for i in range(1, int(blood.max_value)):
		var x := roundf(i * blood.size.x / blood.max_value)
		blood.draw_rect(Rect2(x - 1, 0, 1, 4), Color("23132b"))


func _phases() -> void:
	var boss: ProgressBar = _hud._boss_bar
	if _hud.get_parent().chapter == 5:
		for i in [1, 2]:
			var x := roundf(i * boss.size.x / 3)
			boss.draw_rect(Rect2(x - 2, 0, 4, boss.size.y), DARK)
			boss.draw_rect(Rect2(x - 1, 0, 2, boss.size.y), HONEY)


func _sky() -> void:
	var clock := _hud.get_node("Time") as PanelContainer
	var phase := 0 if CastleClock.night < CastleClock.DAY_THRESHOLD else 2 if CastleClock.night > 0.88 else 1
	clock.draw_texture_rect_region(CLOCK, Rect2(7, 4, 24, 24), Rect2(24 * phase, 0, 24, 24))
	var left := CastleClock.seconds_left()
	if left > 0:
		var ratio := float(left) / CastleClock.HOLD_SECONDS
		var tint := HONEY if phase == 0 else Color("92bfff")
		clock.draw_rect(Rect2(10, clock.size.y - 4, roundf((clock.size.x - 20) * ratio), 1), tint)


func flash() -> void:
	_sparks = 0.24
