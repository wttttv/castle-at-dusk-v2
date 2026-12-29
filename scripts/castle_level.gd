extends Node2D

# Chapter IDs stay stable for existing scenes and analytics.
const Book := preload("res://scripts/castle_save.gd")
const ROUTE := Book.ROUTE
const DoorProp := preload("res://scripts/castle_prop.gd")
const Atmosphere := preload("res://scripts/atmosphere.gd")
const Deflectable := preload("res://scripts/deflectable.gd")
const Walk := preload("res://scripts/hidden_walk.gd")
const Trial := preload("res://scripts/altar_trial.gd")
const Beacon := preload("res://scripts/blood_beacon.gd")
const Captain := preload("res://scripts/gate_captain.gd")
const Regent := preload("res://scripts/throne_regent.gd")
const FIRST_LEVEL := "res://scenes/levels/01_basement.tscn"
const Analytics := preload("res://scripts/game_analytics.gd")
const Special := preload("res://scripts/special_run.gd")
const CAPTAIN_GATE_X := 3616.0
const Player := preload("res://scripts/player.gd")
const PLAYER_TRIGGER_LAYER := 4

@export var chapter := 1
@export var level_title := "Подвал"
@export var world_size := Vector2i(1780, 1050)
@export_file("*.tscn") var next_level: String
@export var has_windows := false
@export var open_air := false
@export_range(1, Player.MAX_HEALTH, 1) var starting_health := Player.MAX_HEALTH

var session: Special
var _between := false
var finished := false
var elapsed := 0.0
var deaths := 0
var kills := 0
var parries := 0
var _checkpoint_blood := -1
var _beacon: Beacon
var trial: Trial
var _saved_point := Book.Point.ENTRANCE
var _saved_wave := 0
var _saved_phase := 1
var _changing_scene := false
var boss: Node2D
var _entry_health := 0
var _entry_feed_cooldown := 0.0
var _entry_blood_drinks := 0
var _entry_skills: Array = []
var _entry_dash_cooldown := 0.0
var _entry_attempt_source := "initial"

@onready var captain := get_node_or_null("Enemies/Captain") as Captain
@onready var regent := get_node_or_null("Enemies/ThroneRegent") as Regent
@onready var player: Player = $Vampire
@onready var exit_area: Area2D = $Exit
@onready var side_exit := get_node_or_null("SideExit") as Area2D
@onready var _analytics: Analytics = get_node("/root/GameAnalytics")


func _ready() -> void:
	CastleClock.sync(elapsed)
	add_child(Atmosphere.new())
	if chapter in Walk.ROUTES and (not session or session.kind == Special.Kind.CHAPTER):
		var walk := Walk.new()
		walk.name = "HiddenWalk"
		add_child(walk)
	player.health = _entry_health if _entry_health > 0 else starting_health
	player.feed_cooldown_remaining = _entry_feed_cooldown
	player.blood_drinks = _entry_blood_drinks
	player.dash_cooldown_remaining = _entry_dash_cooldown
	if has_node("CheckpointAnchor"):
		_beacon = Beacon.new()
		$CheckpointAnchor.add_child(_beacon)
		if _checkpoint_blood >= 0:
			_beacon.lit = true
			player.blood_drinks = _checkpoint_blood
	player.skills.restore(_entry_skills, player.blood_drinks)
	boss = regent if regent else captain if captain else get("guardian")
	if _saved_point == Book.Point.CLEARED and boss:
		_clear_court()
		boss.health = 0
		boss.process_mode = PROCESS_MODE_DISABLED
		boss.hide()
		boss.queue_free()
	elif captain:
		captain.slain.connect(_captain_slain)
	elif regent:
		regent.resume_phase(_saved_phase)
		regent.awakened.connect(_clear_court)
		regent.phase_reached.connect(_phase_reached)
		regent.slain.connect(_regent_slain)
	player.get_node("Camera2D").configure(self)
	var exposed_to_daylight := has_windows or open_air
	$HUD.configure(exposed_to_daylight)
	$HUD.track_player(player)
	$HUD.set_chapter(Book.ordinal(chapter), ROUTE.size(), level_title)
	if session:
		if session.duel():
			_clear_court()
			boss.slain.connect(_end_duel)
		elif session.kind == Special.Kind.SEAL:
			for actor in $Enemies.get_children():
				actor.free()
		if not session.race():
			$HUD.notify("Тестовый бой   ·   F2", 1.6)
	elif _checkpoint_blood >= 0:
		if _saved_point != Book.Point.CLEARED:
			$HUD.notify("Возвращение к алтарю")
		elif chapter == 5:
			$HUD.notify("Подойдите к трону")
		elif side_exit:
			$HUD.notify("Оба прохода открыты")
		else:
			$HUD.notify("Путь свободен   ·   идите направо")
	player.health_changed.connect(_on_player_health_changed)
	player.defeated.connect(_restart_after_defeat)
	player.dash_ability_unlocked.connect(_analytics.dash_unlocked)
	_analytics.foe_defeated.connect(_record_kill)
	player.parried.connect(func(): parries += 1)
	if exposed_to_daylight:
		CastleClock.light_changed.connect(_update_daylight)
		_update_daylight(CastleClock.night)
	$HUD.update_health(player.health, player.max_health)
	_connect_door(exit_area, false)
	if side_exit:
		_connect_door(side_exit, true)
	if not session or session.race():
		_analytics.enter_level(chapter, scene_file_path.get_file().get_basename(),
			player.rank(player.Blood.DASH) >= 2, _entry_attempt_source)
	CastleSave.checkpoint(self)


func crown_count() -> int:
	# All exits from a guardian's wing require its shard. No parallel save state.
	var collected := 0
	for id in ROUTE:
		if id == Book.ALTERNATES.get(chapter, chapter):
			break
		if id in [12, 13, 14]:
			collected += 1
	return collected


func _record_kill(_method: String) -> void:
	kills += 1
	if session and session.kind == Special.Kind.ENEMY:
		$HUD.notify("Противник побеждён   ·   R для повтора", 5.0)


func _on_player_health_changed(current: int, maximum: int) -> void:
	$HUD.update_health(current, maximum)
	if current == 0:
		_analytics.finish_attempt("defeat")


func _update_daylight(night: float) -> void:
	if finished:
		return
	player.set_daylight(night < CastleClock.DAY_THRESHOLD)


func _process(_delta: float) -> void:
	if _changing_scene or finished:
		return
	if session and session.kind == Special.Kind.ENEMY:
		player.position.x = minf(player.position.x, 612)
	player.position.x = clampf(player.position.x, 15.0, world_size.x - 15.0)
	if is_instance_valid(boss) and boss.active:
		CastleAudio.select_theme(CastleAudio.REGENT_THEME if chapter == 5 else CastleAudio.GUARDIAN_THEME)
	else:
		CastleAudio.select_theme(CastleAudio.CASTLE_THEME)


func _physics_process(delta: float) -> void:
	if _changing_scene or finished or _between:
		return
	elapsed += delta
	CastleClock.sync(elapsed)
	if player.position.y > world_size.y + 70.0:
		player.recover_from_fall()
	if not _beacon or player.health <= 0:
		return
	if not _beacon.lit and _reached_checkpoint():
		_beacon.lit = true
		_save_point(Book.Point.ALTAR)
		player.refill_health()
		$HUD.notify("Алтарь зажжён   ·   здоровье восстановлено")
		CastleAudio.play_at(_beacon.global_position, CastleAudio.WARD, -16.0, 0.8)
	if _beacon.lit and is_instance_valid(captain) and captain.health > 0:
		if not captain.active:
			_clear_court()
			captain.awaken()
		player.position.x = clampf(player.position.x, _beacon.global_position.x - 26, CAPTAIN_GATE_X - 42)
		captain.position.x = clampf(captain.position.x, _beacon.global_position.x + 30, CAPTAIN_GATE_X - 97)
	if session and session.kind == Special.Kind.ENEMY:
		return
	if _beacon.lit and chapter in Trial.PATTERNS and trial == null:
		if _saved_wave < Trial.PATTERNS[chapter].size():
			_start_trial()


func _reached_checkpoint() -> bool:
	return player.position.x >= _beacon.global_position.x - 22


func _start_trial() -> void:
	$Enemies.process_mode = Node.PROCESS_MODE_DISABLED
	$Enemies.hide()
	_beacon.hide()
	for child in get_children():
		if child is Deflectable:
			child.queue_free()
	trial = Trial.new()
	add_child(trial)
	# Keep both borders on solid ground even in the asymmetrical foundry.
	trial.global_position = _beacon.global_position + Vector2(130 if chapter == 6 else 50 if chapter == 7 else 0, 0)
	trial.completed.connect(_end_trial)
	trial.wave_saved.connect(_wave_saved)
	trial.start(player, chapter, _saved_wave)


func _save_point(point: Book.Point) -> void:
	_saved_point = point
	_checkpoint_blood = player.blood_drinks
	CastleSave.checkpoint(self)


func _wave_saved(index: int) -> void:
	_saved_wave = index
	_save_point(Book.Point.ALTAR)


func _end_trial() -> void:
	trial.queue_free()
	trial = null
	$Enemies.show()
	for enemy in $Enemies.get_children():
		if enemy.health <= 0:
			enemy.hide()
		elif absf(enemy.global_position.x - player.global_position.x) < 730:
			Trial.Summoning.appear(enemy, self)
	$Enemies.process_mode = Node.PROCESS_MODE_INHERIT
	CastleAudio.play_at(_beacon.global_position, CastleAudio.APPEAR, -15, 0.82)
	_beacon.show()
	player.refill_health()
	$HUD.notify("Печать снята   ·   путь свободен")


func _clear_court() -> void:
	for enemy in $Enemies.get_children():
		if enemy != boss:
			enemy.process_mode = PROCESS_MODE_DISABLED
			enemy.hide()
	for child in get_children():
		if child is Deflectable:
			child.queue_free()


func _captain_slain() -> void:
	_save_point(Book.Point.CLEARED)
	player.refill_health()
	$HUD.notify("Капитан повержен   ·   оба прохода открыты", 3)
	if exit_area.overlaps_body(player):
		_reach_exit(player)


func _phase_reached(index: int) -> void:
	_saved_phase = index
	_save_point(Book.Point.ALTAR)
	$HUD.notify("Оковы разбиты   ·   фаза сохранена", 2.0)


func _regent_slain() -> void:
	_save_point(Book.Point.CLEARED)
	$HUD.notify("Регент пал   ·   подойдите к трону")
	if exit_area.overlaps_body(player):
		_reach_exit(player)


func _end_duel() -> void:
	if _between or _changing_scene or finished:
		return
	_between = true
	$HUD.notify("Победа   ·   +3 капли", 1.15)
	if session.race() and session.index + 1 < Special.ORDER.size():
		await get_tree().create_timer(1.05, false).timeout
		if not is_inside_tree() or _changing_scene:
			return
		session.index += 1
		_special_transition(false)
	else:
		_finish_special()


func _finish_special() -> void:
	finished = true
	player.stop_at_exit(exit_area.position.x if regent else player.position.x)
	CastleAudio.select_theme(CastleAudio.MENU_THEME)
	if session.race():
		CastleSave.finish_rush(elapsed)
		_analytics.finish_attempt("rush_victory")
	$HUD.show_finish()


func _special_transition(retry: bool) -> void:
	if not _changing_scene:
		_changing_scene = true
		_change_special.call_deferred(retry)


func _change_special(retry: bool) -> void:
	var result := session.again(get_tree()) if finished else session.enter(get_tree(), self, retry)
	if result != OK:
		_changing_scene = false
		push_error("Cannot load special session (%d)" % result)


func restart() -> void:
	if session:
		if not _between:
			_special_transition(true)
		return
	_load_level(scene_file_path, "level_restart")


func new_game() -> void:
	if session:
		_special_transition(false)
		return
	_load_level(FIRST_LEVEL, "new_game")


func main_menu() -> void:
	if _changing_scene:
		return
	if not finished:
		CastleSave.checkpoint(self)
		_analytics.finish_attempt("menu")
	_changing_scene = true
	var result := get_tree().change_scene_to_file(Book.MENU)
	if result != OK:
		_changing_scene = false
		push_error("Cannot show main menu (%d)" % result)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"restart") and not finished:
		$HUD/Pause.ask_retry()
	elif event.is_action_pressed(&"ui_accept") and finished:
		new_game()


func exit_locked() -> bool:
	if is_instance_valid(boss) and boss.health > 0:
		return true
	return chapter in Trial.PATTERNS and (_saved_wave < Trial.PATTERNS[chapter].size() or is_instance_valid(trial))


func _reach_exit(body: Node2D, alternate := false) -> void:
	if body != player or _changing_scene or finished or player.health == 0:
		return
	if exit_locked():
		return
	if session:
		if not session.duel():
			_finish_special()
		return
	if chapter in Book.FORKS:
		var destination: int = Book.FORKS[chapter][int(alternate)]
		_load_level(CastleSave.level_path(destination), "advance")
		return
	if not next_level.is_empty():
		_load_level(next_level, "advance")
		return
	finished = true
	player.stop_at_exit(exit_area.position.x)
	for foe in $Enemies.get_children():
		# A final hit at the throne can start the ending before the ash animation.
		if foe.health > 0:
			foe.set_physics_process(false)
	CastleAudio.select_theme(CastleAudio.MENU_THEME)
	CastleSave.victory(elapsed)
	$HUD.show_finish()
	_analytics.finish_attempt("victory")


func _connect_door(area: Area2D, alternate: bool) -> void:
	area.set_collision_mask_value(PLAYER_TRIGGER_LAYER, true)
	area.body_entered.connect(_reach_exit.bind(alternate))
	for prop in $Decor.get_children():
		if prop is DoorProp and prop.kind == DoorProp.DOOR and prop.position.distance_to(area.position) < 70.0:
			var id: int = Book.FORKS[chapter][int(alternate)] if chapter in Book.FORKS else 0
			prop.watch_exit(self, id)


func destination_nearby() -> int:
	if not side_exit or exit_locked():
		return 0
	for door in [exit_area, side_exit]:
		var delta_pos: Vector2 = player.position - door.position
		if absf(delta_pos.x) < 235 and absf(delta_pos.y) < 112:
			return Book.FORKS[chapter][int(door == side_exit)]
	return 0


func _restart_after_defeat() -> void:
	if not finished and not _between:
		deaths += 1
		player.set_physics_process(false)
		if session:
			_special_transition(true)
			return
		_load_level(scene_file_path, "auto_retry")


func _load_level(path: String, source: String) -> void:
	if _changing_scene:
		return
	_changing_scene = true
	_switch_scene.call_deferred(path, source)


func _switch_scene(path: String, source: String) -> void:
	var result := _change_level(path, source)
	if result != OK:
		push_error("Could not open level %s (error %d)" % [path, result])
		_changing_scene = false


func _change_level(path: String, source: String) -> Error:
	var scene := load(path) as PackedScene
	if scene == null:
		return ERR_CANT_OPEN
	var level := scene.instantiate()
	if level == null:
		return ERR_CANT_CREATE
	level.set("_entry_attempt_source", source)
	if source != "new_game":
		level.set("elapsed", elapsed)
		level.set("deaths", deaths)
		level.set("kills", kills)
		level.set("parries", parries)
		level.get_node("Vampire").preferred_form = player.preferred_form
		level.set("_entry_skills", player.skills.history.duplicate())
	if source == "advance":
		level.get_node("Vampire").talent_cooldowns = player.talent_cooldowns.duplicate()
		level.set("_entry_health", player.health)
		level.set("_entry_feed_cooldown", player.feed_cooldown_remaining)
		level.set("_entry_blood_drinks", player.blood_drinks)
		level.set("_entry_dash_cooldown", player.dash_cooldown_remaining)
	elif path == scene_file_path:
		level.set("_entry_blood_drinks", _entry_blood_drinks)
		if source == "auto_retry" and _checkpoint_blood >= 0:
			level.set("_checkpoint_blood", _checkpoint_blood)
			level.set("_saved_point", _saved_point)
			level.set("_saved_wave", _saved_wave)
			level.set("_saved_phase", _saved_phase)
			level.get_node("Vampire").position = _beacon.global_position
	var result := get_tree().change_scene_to_node(level)
	if result != OK:
		level.free()
	return result
