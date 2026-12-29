extends Node

## One safe point per run. A save contains numbers, never scene paths or arbitrary
## world positions. Loading a gate uses the current level's own marker.
const Blood := preload("res://scripts/blood_path.gd")
const ROUTE := [1, 2, 12, 6, 7, 3, 13, 8, 9, 4, 14, 10, 11, 5]
# Only one of each pair can be visited in a run. Their exits, shard and
# chapter counter have the same meaning, while saves retain the real scene.
const FORKS := {2: [12, 15], 3: [13, 16], 4: [14, 17]}
const ALTERNATES := {15: 12, 16: 13, 17: 14}
const LEVELS := [
	"", "01_basement", "02_guard_wing", "03_grand_gallery", "04_outer_walk",
	"05_throne_room", "06_iron_foundry", "07_bell_tower", "08_great_aqueduct",
	"09_moon_chapel", "10_storm_roofs", "11_scarlet_keep", "12_thorn_garden",
	"13_star_clock", "14_raven_eyrie", "15_copper_belfry", "16_lunar_archive", "17_ice_spire",
]
const MENU := "res://scenes/intro.tscn"
const VERSION := 1
const SAVE_PATH := "user://dusk.json"
const DEFAULTS := {"music": true, "effects": true, "motion": true, "hints": true}
const LIMITS := {
	"chapter": 17, "point": 3, "wave": 3, "phase": 3, "health": 100,
	"entry_blood": 10000, "blood": 10000, "elapsed": 864000, "deaths": 100000,
	"parries": 1000000, "kills": 1000000,
}

enum Point { ENTRANCE, ALTAR, GUARDIAN, CLEARED }
signal settings_changed

var settings := DEFAULTS.duplicate()
var run := {}
var lessons: Array[int] = []
var best_seconds := 0
var rush_best := 0
var persistent := false
var _path := ""
var _web_slot: JavaScriptObject


func _ready() -> void:
	# Automated runs must never touch a player's local slot.
	if DisplayServer.get_name() != "headless":
		_path = SAVE_PATH
		persistent = OS.is_userfs_persistent()
		if OS.has_feature("web"):
			_web_slot = JavaScriptBridge.get_interface("window").castleSlot
		restore()


static func ordinal(chapter: int) -> int:
	return ROUTE.find(ALTERNATES.get(chapter, chapter)) + 1


func level_path(chapter: int) -> String:
	return "res://scenes/levels/%s.tscn" % LEVELS[chapter] if ordinal(chapter) > 0 else ""


func restore() -> void:
	lessons.clear()
	run.clear()
	settings = DEFAULTS.duplicate()
	best_seconds = 0
	rush_best = 0
	# A fresh browser slot can still have an older user:// save to migrate.
	var serialized := ""
	if _web_slot != null:
		var contents = _web_slot.read()
		if contents is String:
			serialized = contents
		else:
			_web_slot = null
	if serialized.is_empty():
		if _path.is_empty() or not FileAccess.file_exists(_path):
			return
		var file := FileAccess.open(_path, FileAccess.READ)
		if not file or file.get_length() > 4096:
			return
		serialized = file.get_as_text()
	var json := JSON.new()
	if serialized.length() > 4096 or json.parse(serialized) != OK or not json.data is Dictionary:
		return
	var data: Dictionary = json.data
	var version = data.get("version")
	if not (version is int or version is float) or version != VERSION:
		return
	var options = data.get("settings")
	if options is Dictionary:
		for key in settings:
			if options.get(key) is bool:
				settings[key] = options[key]
	var record = data.get("best")
	if _in_range(record, LIMITS.elapsed) and floorf(record) == record:
		best_seconds = int(record)
	var sprint = data.get("rush")
	if best_seconds and _in_range(sprint, LIMITS.elapsed) and floorf(sprint) == sprint:
		rush_best = int(sprint)
	if _valid(data.get("run")):
		run = data.run
		if run.get("lessons") is Array:
			for key in run.lessons.slice(0, 48):
				if _in_range(key, 4294967295) and key == floorf(key):
					lessons.append(int(key))
			run.lessons = lessons
		for field in LIMITS:
			if field != "elapsed":
				run[field] = int(run[field])


func _in_range(value: Variant, limit: int) -> bool:
	return (value is float or value is int) and is_finite(value) and value >= 0 and value <= limit


func _valid(state: Variant) -> bool:
	if not state is Dictionary or not state.get("title") is String:
		return false
	var title: String = state.title
	if title.length() > 40 or title.strip_edges().is_empty() or title.strip_escapes() != title:
		return false
	for field in LIMITS:
		var value = state.get(field)
		if not _in_range(value, LIMITS[field]) or (field != "elapsed" and floorf(value) != value):
			return false
	var id := int(state.chapter)
	if ordinal(id) == 0 or state.phase == 0 or state.health == 0 or state.blood < state.entry_blood:
		return false
	if state.point == Point.ENTRANCE:
		return state.phase == 1 and state.wave == 0 and state.blood == state.entry_blood
	if id in [1, 3] or (state.wave > 0 and id not in range(6, 12)) or (state.phase > 1 and id != 5):
		return false
	if state.point == Point.GUARDIAN:
		return id in [12, 13, 14] or id in ALTERNATES
	if state.point == Point.CLEARED:
		return state.phase == 3 if id == 5 else id in [2, 12, 13, 14] or id in ALTERNATES
	return true


func set_option(key: String, on: bool) -> void:
	if not settings.has(key) or settings[key] == on:
		return
	settings[key] = on
	settings_changed.emit()
	_store()


func teach(message: String) -> void:
	var key := message.hash()
	if key in lessons:
		return
	lessons.append(key)
	if not run.is_empty():
		run.lessons = lessons
		_store()


func checkpoint(level: Node) -> void:
	if level.get("session") != null or level.finished or level.scene_file_path != level_path(level.chapter):
		return
	if level._entry_attempt_source in ["new_game", "initial"] and level.chapter == 1 and level.elapsed == 0:
		lessons.clear()
	var entry: int = level._entry_blood_drinks
	var life: int = level._entry_health if level._entry_health > 0 else level.starting_health
	run = {
		"lessons": lessons, "form": level.player.preferred_form,
		"skills": level.player.skills.snapshot(maxi(entry, level._checkpoint_blood)),
		"chapter": level.chapter, "title": level.level_title, "point": level._saved_point,
		"health": life, "entry_blood": entry, "blood": maxi(entry, level._checkpoint_blood),
		"wave": level._saved_wave, "phase": level._saved_phase,
		"elapsed": level.elapsed, "kills": level.kills, "parries": level.parries, "deaths": level.deaths,
	}
	_store()


func victory(seconds: float) -> void:
	var total := maxi(1, roundi(seconds))
	if best_seconds == 0 or total < best_seconds:
		best_seconds = total
	run.clear()
	_store()


func finish_rush(seconds: float) -> void:
	var total := maxi(1, roundi(seconds))
	if best_seconds > 0 and (rush_best == 0 or total < rush_best):
		rush_best = total
		_store()


func resume_run() -> Error:
	if not _valid(run):
		return ERR_INVALID_DATA
	var scene := load(level_path(run.chapter)) as PackedScene
	if not scene:
		return ERR_CANT_OPEN
	var level := scene.instantiate()
	level._entry_attempt_source = "continue"
	level._entry_blood_drinks = run.entry_blood
	level._entry_skills = run.get("skills", []) if run.get("skills") is Array else []
	if run.get("form") == Blood.WING:
		level.get_node("Vampire").preferred_form = Blood.WING
	level._saved_point = run.point
	if run.point == Point.ENTRANCE:
		level._entry_health = run.health
	else:
		level._checkpoint_blood = run.blood
		level._saved_wave = run.wave
		level._saved_phase = run.phase
		level.get_node("Vampire").position = level.get_node("CheckpointAnchor").position
	for field in ["elapsed", "kills", "parries", "deaths"]:
		level.set(field, run[field])
	var result := get_tree().change_scene_to_node(level)
	if result != OK:
		level.free()
	return result


func _store() -> void:
	if _path.is_empty():
		return
	var serialized := JSON.stringify({"version": VERSION, "run": run, "settings": settings, "best": best_seconds, "rush": rush_best})
	if _web_slot != null:
		persistent = _web_slot.write(serialized)
		return
	var pending := _path + ".tmp"
	var file := FileAccess.open(pending, FileAccess.WRITE)
	if not file:
		persistent = false
		return
	file.store_string(serialized)
	file.flush()
	var written := file.get_error() == OK
	file.close()
	if not written or DirAccess.rename_absolute(pending, _path) != OK:
		persistent = false
	elif persistent and OS.has_feature("web"):
		JavaScriptBridge.force_fs_sync()
