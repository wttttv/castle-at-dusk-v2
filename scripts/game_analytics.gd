extends Node

signal foe_defeated(method: String)

var _web: JavaScriptObject
var _run_id := ""
var _previous_run_id := ""
var _level := 0
var _level_id := ""
var _upgrade_reached := false


func _ready() -> void:
	if OS.has_feature("web"):
		_web = JavaScriptBridge.get_interface("window").castleAnalytics


func enter_level(level: int, level_id: String, dash_unlocked: bool, source: String) -> void:
	if _web == null:
		return
	if source == "level_restart":
		finish_attempt("manual_restart")
	_level = level
	_level_id = level_id
	if source == "advance":
		return
	_run_id = _web.createRunId()
	_upgrade_reached = dash_unlocked
	_track("game_start", {"source": source, "upgrade_already_unlocked": dash_unlocked})
	if not _previous_run_id.is_empty() and source in ["level_restart", "new_game"]:
		_track("restart", {"source": source, "previous_run_id": _previous_run_id})


func dash_unlocked() -> void:
	if _run_id.is_empty() or _upgrade_reached:
		return
	_upgrade_reached = true
	_track("upgrade_offered", {"upgrade_id": "blood_dash"})


func enemy_killed(method: String) -> void:
	foe_defeated.emit(method)
	if not _run_id.is_empty():
		_track("enemy_killed", {"kill_method": method})


func finish_attempt(reason: String) -> void:
	if _run_id.is_empty():
		return
	_track("game_over", {"reason": reason})
	_previous_run_id = _run_id
	_run_id = ""


func _track(event: String, params: Dictionary) -> void:
	params["run_id"] = _run_id
	params["level"] = _level
	params["level_id"] = _level_id
	_web.track(event, JSON.stringify(params))
