extends Node2D

## A warning stays on the destination floor while its owner is moving.
## The parent advances this attack on its own combat clock, including pauses.
const Player := preload("res://scripts/player.gd")
const Sound := preload("res://scripts/castle_audio.gd")
const Art := preload("res://scripts/attack_art.gd")
const Flash := preload("res://scripts/combat_flash.gd")
const SURGES := preload("res://assets/game/dusk/surges.png")
const COG := preload("res://assets/game/dusk/cogs.png")
const HALO := preload("res://assets/game/dusk/halo.png")
enum Kind { BASH, THORNS, COGS, FEATHERS, FIRE }
const REACH := [184.0, 104.0, 152.0, 189.0, 166.0]
const TRAVEL := [0.42, 0.22, 0.48, 0.44, 0.54]
const TINT := [Color("ffb454"), Color("ff4260"), Color("ff9c40"), Color("81caff"), Color("ff5935")]
const CUE := [Sound.KNIGHT_LANDING, Sound.ROOTS, Sound.CRYSTAL, Sound.FLOCK, Sound.FIRE_HIT]
const IMPACT := 18.0
const FADE := 0.15

var kind: Kind
var time := 0.0
var _warm := 0.0
var _power := 0
var _surface: Callable
var _side := 0
var _spent := false
@onready var _audio := get_node("/root/CastleAudio") as Sound


func _ready() -> void:
	top_level = true
	z_as_relative = false
	z_index = 6
	material = CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	hide()


func start(style: Kind, point: Vector2, warning: float, power: int, side := 0, surface := Callable()) -> void:
	kind = style
	global_position = point
	_warm = warning
	time = -warning
	_side = side
	_surface = surface
	_power = power
	_spent = false
	show()
	queue_redraw()


func stop() -> void:
	hide()
	_surface = Callable()


func _floor(dx: float) -> float:
	if not _surface.is_valid():
		return 0.0
	var point: Vector2 = _surface.call(global_position.x + dx)
	return point.y - global_position.y


func _front() -> float:
	if kind == Kind.THORNS:
		return 52.0
	return lerpf(12.0, REACH[kind] - IMPACT, clampf(time / TRAVEL[kind], 0, 1))


## Return true only if a travelling edge was parried, never for a ground hazard.
func advance(delta: float, hero: Player) -> bool:
	if not visible:
		return false
	var before := time
	time += delta
	queue_redraw()
	if time >= TRAVEL[kind] + FADE:
		stop()
		return false
	if time < 0:
		return false
	if before < 0:
		_audio.play_at(global_position, CUE[kind], -14.5, 1.18)
		Flash.burst(self, Vector2.UP * (42 if kind == Kind.FEATHERS else 4), TINT[kind], true)
	if time > TRAVEL[kind] or _spent:
		return false
	var local := to_local(hero.global_position)
	var side := signf(local.x)
	if _side != 0 and side != _side:
		return false
	var radius := 52.0 if kind == Kind.THORNS else IMPACT
	if absf(absf(local.x) - _front()) > radius:
		return false
	var above := _floor(local.x) - local.y
	if kind == Kind.FEATHERS:
		if hero.crouching or above > 52.0:
			return false
	elif above > 33.0 or above < -12.0:
		return false
	_spent = true
	if kind in [Kind.BASH, Kind.COGS, Kind.FEATHERS] and hero.can_parry(global_position.x, true):
		hero.parry(true)
		_audio.play_at(hero.global_position, Sound.RICOCHET, -16.0)
		stop()
		return true
	hero.receive_hit(_power, side)
	return false


func _draw() -> void:
	var color: Color = TINT[kind]
	var t := clampf(1 + time / _warm, 0, 1)
	var fade := 1.0 - smoothstep(TRAVEL[kind], TRAVEL[kind] + FADE, time)
	var size: float = REACH[kind]
	for s: int in [-1, 1]:
		if _side != 0 and _side != s:
			continue
		if kind == Kind.THORNS:
			var spot := Vector2(s * 52, 0)
			var rise := smoothstep(-0.09, 0, time) * fade
			Art.spikes(self, spot, 2, rise, fade)
			if time < 0:
				Art.mark(self, spot, 52, color, t)
			continue
		if time < 0:
			# Thin, outward-pointing ticks double as the countdown. Follow every stair.
			for i in 12:
				var x := roundf((i + 1) * s * size / 12)
				var point := Vector2(x, roundf(_floor(x)) - (43 if kind == Kind.FEATHERS else 6))
				var lit := t * 12 >= i
				var tint := Art.GLINT if lit else color
				draw_line(point - Vector2(s * 9, 0), point, Art.BASE, 5)
				draw_line(point - Vector2(s * 9, 0), point, tint, 2)
				if i % 4 == 3:
					for dir: int in [-1, 1]:
						draw_line(point, point + Vector2(-s * 5, dir * 4), tint, 2)
			var cue := Vector2(s * 27, _floor(s * 27) - (43 if kind == Kind.FEATHERS else 16))
			_draw_edge(cue, s, 0.38 + 0.55 * t, 0.56 + 0.36 * t)
		else:
			var x := roundf(_front() * s)
			var center := Vector2(x, roundf(_floor(x)) - (43 if kind == Kind.FEATHERS else 15))
			_draw_edge(center, s, fade, 1.0)


func _draw_edge(center: Vector2, side: int, opacity: float, size: float) -> void:
	var frame := floori((time + _warm) * 24) % 8
	draw_set_transform(center, 0, Vector2(size * side, size))
	draw_texture_rect(HALO, Rect2(-38, -38, 76, 76), false, Color(TINT[kind], opacity * 0.58))
	var tint := Color(Color.WHITE, opacity)
	if kind == Kind.COGS:
		# Hot teeth stand apart from the dark, slow clockwork behind the arena.
		draw_texture_rect_region(COG, Rect2(-16, -16, 32, 32), Rect2(frame * 64, 0, 64, 64),
				Color(1.6, 1.65, 1.4, opacity))
		for tooth in 8:
			var dir := Vector2.from_angle(tooth * PI / 4 + time * 8)
			var point := (dir * 13).round()
			draw_line(point, point + dir * 3, Color("fff9ba", opacity), 2)
	else:
		var row := 0 if kind == Kind.BASH else 1 if kind == Kind.FEATHERS else 2
		draw_texture_rect_region(SURGES, Rect2(-32, -24, 64, 48), Rect2(frame * 64, row * 48, 64, 48), tint)
	draw_set_transform(Vector2.ZERO)
