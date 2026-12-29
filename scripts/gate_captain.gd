extends "res://scripts/melee_enemy.gd"

## First lesson in deflection. A patient guard can break the shield in one
## parry. Players who prefer continuous attacks can chip away its three studs.
signal slain
const STUDS := 3
const Art := preload("res://scripts/attack_art.gd")
const LUNGE_WARNING := 0.68
const LUNGE_START := 0.41
const Surge := preload("res://scripts/approach_attack.gd")
@onready var wave := Surge.new()
var _bash := false
var _rush := false
var _rush_ready := true
var _origin := 0.0
var _target := 0.0
var _brace := 0.0
var active := false
var guard_up := true
var studs := STUDS
var _broken := 0.0
var _glint := 0.0
@onready var floor_y := position.y
@onready var _buckler: Sprite2D = $Shield


func _ready() -> void:
	boss_target = true
	add_child(wave)


func awaken() -> void:
	active = true
	_audio.play_at(position, Sound.HEAVY_SWING, -16.0, 0.8)


func is_drainable() -> bool:
	return active and not guard_up and _broken > 0 and _boss_bite_available()


func title() -> String:
	return "Капитан караула   ·   %d" % health + ("    Щит %d/3" % studs if guard_up else "")


func hint() -> String:
	if not guard_up:
		return "Щит выбит   ·   бейте мечом"
	if _rush and _state == State.ATTACK:
		return "Парируйте выпад в конце рывка" if _player.rank(Player.Blood.PARRY) >= 1 else "Перепрыгните выпад капитана"
	if wave.visible:
		return "Перепрыгните волну или отразите её" if _player.rank(Player.Blood.PARRY) >= 2 else "Перепрыгните волну от щита"
	if _player.rank(Player.Blood.PARRY) == 0:
		return "Три удара по щиту · отступите перед взмахом"
	if _state == State.ATTACK and _elapsed < _strike_time:
		return "Ударьте, когда ромб сожмётся"
	return "Парируйте или бейте по щиту"


func _guard(delta: float) -> void:
	if not active or not guard_up or not _player_available():
		return
	var dx := _player.position.x - position.x
	_facing = -1 if dx < 0 else 1
	_strike_time = wind_up
	_rush = false
	if _cooldown <= 0 and _rush_ready and health * 2 <= max_health and _can_hit_player(176):
		# Commit to the spot where the player stood. No homing after a dodge.
		_state = State.ATTACK
		_bash = false
		_rush = true
		_rush_ready = false
		_origin = position.x
		_target = _origin + _facing * maxf(absf(dx) - 33.0, 0)
		_elapsed = 0
		_strike_time = LUNGE_WARNING
		_attack_duration = LUNGE_WARNING + 0.44
		_audio.play_at(position, Sound.CHAINS, -15.0, 1.15)
	elif _cooldown <= 0 and _brace <= 0 and absf(dx) >= 70 and _can_hit_player(178):
		_state = State.ATTACK
		_elapsed = 0
		_bash = true
		_brace = 2.45
		_attack_duration = wind_up + 0.49
		wave.start(Surge.Kind.BASH, global_position, wind_up, attack_damage, int(_facing))
		_audio.play_armor_hit(position, Sound.Metal.SHIELD)
	elif not _can_hit_player(attack_start_reach):
		_walk(_player.position.x, chase_speed, delta)
	elif _cooldown <= 0:
		_bash = false
		_attack_duration = swing_duration
		_state = State.ATTACK
		_elapsed = 0


func _wind_up(delta: float) -> void:
	if _rush:
		var step_back := _origin - 45 * _facing
		var goal := lerpf(_origin, step_back, smoothstep(0, 0.24, _elapsed))
		if _elapsed > LUNGE_START:
			goal = lerpf(step_back, _target, smoothstep(LUNGE_START, LUNGE_WARNING, _elapsed))
			if _elapsed - delta <= LUNGE_START:
				_audio.play_at(position, Sound.DASH, -17.0, 0.79)
				Flash.burst(self, Vector2.UP * 5, Color("fdb769"), true)
		velocity.x = clampf((goal - position.x) / delta, -1140, 1140)
	elif not _bash:
		super(delta)


func _melee_warning() -> bool:
	return not _bash


func _strike() -> void:
	if _bash:
		return
	super()
	if _state == State.HURT:
		_break_guard(true)


func _break_guard(riposte: bool) -> void:
	guard_up = false
	wave.stop()
	_bash = false
	_rush = false
	_rush_ready = true
	_stud_flash(true)
	_state = State.HURT
	_elapsed = 0
	_broken = 1.95 if riposte else 1.35
	_hit_reaction.begin(-_facing)
	_audio.play_at(position, Sound.CHAINS, -11, 0.89)


func _stud_flash(shatter: bool) -> void:
	_glint = 0.12
	Flash.burst(self, _buckler.position, Color("7fe9ff") if shatter else Color("ffc660"))


func take_damage(amount: int, method := "") -> bool:
	if not active or health <= 0 or amount <= 0:
		return false
	if not guard_up:
		return super(amount, method)
	if method == "stomp":
		return false
	studs -= 1
	if studs <= 0:
		_break_guard(false)
	else:
		_stud_flash(false)
		_audio.play_armor_hit(position, Sound.Metal.SHIELD)
	return true


func _play_hit_sound(_away: float) -> void:
	_audio.play_armor_hit(global_position, Sound.Metal.HEAVY)


func _defeat(method: String) -> void:
	active = false
	wave.stop()
	super(method)
	slain.emit()


func _physics_process(delta: float) -> void:
	if _latched:
		return
	_glint = maxf(0, _glint - delta)
	_brace = maxf(0, _brace - delta)
	if active and _player_available() and wave.advance(delta, _player):
		_break_guard(true)
	if active and not guard_up and not is_being_drained():
		_broken = maxf(0, _broken - delta)
		if _broken == 0:
			guard_up = true
			studs = STUDS
			_cooldown = 0.19
			_audio.play_at(position, Sound.WARD, -17)
	super(delta)
	_buckler.visible = guard_up and health > 0
	var lunging := _state == State.ATTACK and _elapsed >= _strike_time - 0.1
	_buckler.position = Vector2((1 if lunging else 15) * _facing, -29 + roundf(sin(_animation_time * 7.0) * 2))
	_buckler.rotation = 0.0
	if _bash and _state == State.ATTACK:
		var punch := smoothstep(-0.15, 0, wave.time) * (1.0 - smoothstep(0.06, 0.33, wave.time))
		_buckler.position = Vector2(_facing * (13 + roundf(18 * punch)), -34 + roundf(12 * punch))
		_buckler.rotation = _facing * (punch - 0.4) * 0.48
	_buckler.modulate = Color.WHITE.lerp(Color(1.7, 1.7, 1.7), _glint / 0.12)
	queue_redraw()


func _health_bar_y() -> int:
	return -95


func _draw() -> void:
	super()
	if not active:
		return
	if _rush and _state == State.ATTACK:
		_draw_lunge()
	if guard_up:
		for i in STUDS:
			var x := 10 * (i - 1)
			draw_rect(Rect2(x - 4, -89, 8, 8), Color("171327"))
			var tint := Color("ffcc73") if i < studs else Color("414562")
			draw_rect(Rect2(x - 3, -88, 6, 6), tint)
			draw_rect(Rect2(x - 2, -88, 4, 1), tint.lightened(0.5))
	elif _stun <= 0:
		for i in 3:
			var a := _animation_time * 6 + TAU * i / 3
			var dot := Vector2(17 * cos(a), -96 + 5 * sin(a)).round()
			draw_rect(Rect2(dot, Vector2(3, 5)), Color("ffdb83"))


func _draw_lunge() -> void:
	var age := _elapsed - LUNGE_WARNING
	if age < 0:
		var reach := absf(_target - position.x) + strike_reach
		Art.mark(self, Vector2(_facing * reach * 0.5, 0), reach * 0.5, Color("ffa463"), _elapsed / LUNGE_WARNING)
	for j in 6:
		var span := 13 + 36 * smoothstep(0.18, LUNGE_START, _elapsed)
		var tip := Vector2(-_facing * (9 + fposmod(_elapsed * 92 + j * 13, span)), -12 - j * 8)
		var tint := Color("ffac56") if j % 2 else Art.GLINT
		draw_line(tip, tip + Vector2(_facing * span * 0.7, 0), Color(tint, 1 - smoothstep(0, 0.18, age)), 2)
	if age >= 0 and age < 0.18:
		var a := 0.0 if _facing > 0 else PI
		var c := Vector2(0, -26)
		for j in 3:
			draw_arc(c, strike_reach - j * 3, a - 0.61, a + 0.42, 18,
				Color(Art.GLINT if j == 0 else Color("f78037"), 1 - age / 0.18), 3)
