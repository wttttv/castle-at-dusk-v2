extends Node2D

const CREST := preload("res://assets/game/dusk/ui_crest.png")
const FEATHERS := preload("res://assets/game/dusk/feathers.png")
const CLOCK := preload("res://assets/game/dusk/ui_clock.png")
const DARK := Color("100f20d9")
const HONEY := Color("ffdb93")
const TRAIL_LENGTH := 0.40
var _time := 0.0
var _caption := ""
var _pulsing := false
var _gust := 0
var _trails: Dictionary[ProgressBar, Vector2] = {}
var _sparks := 0.0
@onready var _hud := get_parent()


func _ready() -> void:
	_hud.blood_bar.draw.connect(_segments)
	for bar: ProgressBar in [_hud.health_bar, _hud._boss_bar]:
		bar.draw.connect(_draw_trail.bind(bar))
	_hud._boss_bar.draw.connect(_phases)
	_hud.get_node("Time").draw.connect(_sky)


func _process(delta: float) -> void:
	_time += delta
	if _hud.get_parent().chapter == 14 and is_instance_valid(_hud._player):
		var next := roundi(_hud._player.wind / 10.0)
		if _gust != next:
			_gust = next
			_hud.get_node("Time").queue_redraw()
	var motion: bool = CastleSave.settings.motion
	var pulse: bool = motion and is_instance_valid(_hud._player) and _hud._player.health <= 25
	if pulse or _pulsing or _sparks > 0 or _caption != _hud._chapter.text:
		_caption = _hud._chapter.text
		_pulsing = pulse
		_sparks = maxf(0, _sparks - delta)
		queue_redraw()
	if _trails.is_empty():
		return
	for bar: ProgressBar in _trails.keys():
		_trails[bar].y -= delta
		if not motion or _trails[bar].y <= 0:
			_trails.erase(bar)
		bar.queue_redraw()


func set_health(bar: ProgressBar, current: int, maximum: int) -> void:
	if bar.max_value != maximum or bar.value < current or not CastleSave.settings.motion:
		_trails.erase(bar)
	elif bar.value > current:
		# The red edge always displays actual HP. Gold marks only the recent loss.
		_trails[bar] = Vector2(_tail_ratio(bar), TRAIL_LENGTH)
	bar.max_value = maximum
	bar.value = current


func _tail_ratio(bar: ProgressBar) -> float:
	if not _trails.has(bar):
		return bar.ratio
	var tail := _trails[bar]
	return lerpf(bar.ratio, tail.x, smoothstep(0, TRAIL_LENGTH - 0.12, tail.y))


func _draw_trail(bar: ProgressBar) -> void:
	if _trails.has(bar):
		var start := roundf(bar.ratio * bar.size.x)
		var width := roundf(_tail_ratio(bar) * bar.size.x) - start
		bar.draw_rect(Rect2(start, 1, width, bar.size.y - 2), HONEY)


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
	if not CastleScreen.portrait:
		var half := minf(165, ceilf(_hud._chapter.get_minimum_size().x * 0.5) + 10)
		var l := 384 - half
		var r := 384 + half
		draw_colored_polygon(PackedVector2Array([Vector2(l, 8), Vector2(r, 8), Vector2(r + 12, 22),
			Vector2(r, 35), Vector2(l, 35), Vector2(l - 12, 22)]), DARK)
		for x in [l - 2, r + 2]:
			draw_rect(Rect2(x - 1, 21, 3, 3), Color("b37950"))


func _segments() -> void:
	var blood: ProgressBar = _hud.blood_bar
	for i in range(1, int(blood.max_value)):
		var x := roundf(i * blood.size.x / blood.max_value)
		blood.draw_rect(Rect2(x - 1, 0, 1, 4), Color("23132b"))


func _phases() -> void:
	var boss: ProgressBar = _hud._boss_bar
	for y in [-3, boss.size.y]:
		boss.draw_rect(Rect2(0, y, boss.size.x, 3), Color("b67651"))
	for x in [0, boss.size.x]:
		for offset in range(-5, 6):
			var height := 1 + (5 - absi(offset)) * 3
			boss.draw_rect(Rect2(x + offset, 12 - height, 1, height * 2), HONEY if offset < 0 else Color("b67651"))
		boss.draw_rect(Rect2(x - 1, 8, 3, 9), Color("5b1d3e"))
	if _hud.get_parent().chapter == 5:
		for i in [1, 2]:
			var x := roundf(i * boss.size.x / 3)
			boss.draw_rect(Rect2(x - 2, 0, 4, boss.size.y), DARK)
			boss.draw_rect(Rect2(x - 1, 0, 2, boss.size.y), HONEY)


func _sky() -> void:
	var clock := _hud.get_node("Time") as PanelContainer
	if _hud.get_parent().chapter == 14:
		_wind_indicator(clock)
	var phase := 0 if CastleClock.night < CastleClock.DAY_THRESHOLD else 2 if CastleClock.night > 0.88 else 1
	clock.draw_texture_rect_region(CLOCK, Rect2(7, 4, 24, 24), Rect2(24 * phase, 0, 24, 24))
	var left := CastleClock.seconds_left()
	if left > 0:
		var ratio := float(left) / CastleClock.HOLD_SECONDS
		var tint := HONEY if phase == 0 else Color("92bfff")
		clock.draw_rect(Rect2(10, clock.size.y - 4, roundf((clock.size.x - 20) * ratio), 1), tint)


# Attach the vane to the sky clock, not the scrolling scenery. Reading
# direction must also work with the moving feathers disabled.
func _wind_indicator(clock: PanelContainer) -> void:
	var y := clock.size.y - 1
	var x := roundf(clock.size.x * 0.5)
	var base := Vector2(x, y)
	var plate := PackedVector2Array([base + Vector2(-32, 0), base + Vector2(32, 0),
		base + Vector2(27, 16), base + Vector2(-27, 16)])
	clock.draw_colored_polygon(plate, DARK)
	clock.draw_polyline([plate[1], plate[2], plate[3], plate[0]], Color("966447"), 1.0)
	clock.draw_texture_rect_region(FEATHERS, Rect2(base + Vector2(-24, 0), Vector2(18, 15)),
		Rect2(0, 0, 32, 28), Color("a8edff"))
	if not _gust:
		clock.draw_rect(Rect2(base + Vector2(3, 7), Vector2(13, 2)), Color("96829b"))
		return
	var dir := signi(_gust)
	for i in absi(_gust):
		var p := base + Vector2(9 + (i - 1) * 8 * dir, 8)
		clock.draw_polyline([p + Vector2(-4 * dir, -4), p, p + Vector2(-4 * dir, 4)], Color("abedff"), 2.0)


func flash() -> void:
	_sparks = 0.24
