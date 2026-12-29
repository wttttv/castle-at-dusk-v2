extends CanvasLayer

const UI := preload("res://scripts/castle_ui.gd")
const Testing := preload("res://scripts/testing_panel.gd")
const Dialog := preload("res://scripts/castle_dialog.gd")

@onready var pause_copy: VBoxContainer = $Shade/Center/Card/Copy
@onready var _level := get_parent().get_parent()
@onready var _resume_button: Button = pause_copy.get_node("Resume")
@onready var _retry_button: Button = pause_copy.get_node("Retry")
var _info: Label
var _point: Label
var _options_button: Button
var _blood_button: Button


func _ready() -> void:
	CastlePad.lost.connect(_pause_if_playing)
	$Shade/Center/Card.add_theme_stylebox_override("panel", UI.frame())
	UI.button(_resume_button)
	UI.button(_retry_button, false)
	_resume_button.pressed.connect(_resume)
	_retry_button.pressed.connect(ask_retry)
	UI.shards(pause_copy, 0)
	pause_copy.move_child(pause_copy.get_node("Shards"), 1)
	_info = UI.label(pause_copy, Vector2.ZERO, 350, 14)
	pause_copy.move_child(_info, 2)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	pause_copy.add_child(row)
	_blood_button = UI.action(row, "Blood", "Сила крови", _open_blood)
	_options_button = UI.action(row, "Options", "Настройки", _options)
	if not _level.session or not _level.session.race():
		var tests := UI.action(row, "Tests", "Тесты", _tests)
		tests.tooltip_text = "Панель тестирования  ·  F2"
	UI.action(row, "Menu", "В меню", _home)
	for button in row.get_children():
		button.add_theme_font_size_override("font_size", 13)
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var skin: StyleBox = button.get_theme_stylebox(state)
			skin.content_margin_left = 9
			skin.content_margin_right = 9
	_point = UI.label(pause_copy, Vector2.ZERO, 350, 12, Color("c4b8cc"))


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_pause_if_playing()


func _pause_if_playing() -> void:
	if not visible and not get_tree().paused and not _level.finished and not _level._changing_scene:
		_open()


func _tests() -> void:
	if _level._changing_scene or _level._choosing or (_level._between and not _level.finished) or has_node("Dialog"):
		return
	if _level.session and _level.session.race():
		return
	Testing.open(_level, _level)


func _input(event: InputEvent) -> void:
	if _level.has_node("TestingPanel"):
		return
	if Testing.shortcut(event):
		get_viewport().set_input_as_handled()
		_tests()
		return
	if event.is_action_pressed(&"blood_path") and not _level.finished:
		get_viewport().set_input_as_handled()
		if not visible:
			open_skills()
		elif $Shade.visible:
			_open_blood()
		return
	var close := visible and event.is_action_pressed(&"ui_cancel")
	if (event.is_action_pressed(&"pause") or close) and not _level.finished and not _level._changing_scene:
		get_viewport().set_input_as_handled()
		if visible:
			_resume()
		elif not get_tree().paused:
			_open()


func _open() -> void:
	if _level.player.health <= 0 or _level.finished or _level._changing_scene:
		return
	_set_paused(true)
	CastleSave.checkpoint(_level)
	UI.button(_blood_button, _level.player.skills.points(_level.player.blood_drinks) > 0)
	var taken: int = _level.crown_count()
	for icon in pause_copy.get_node("Shards").get_children():
		icon.self_modulate = Color.WHITE if icon.get_index() < taken else Color("4c455f")
	_info.text = "%s    ·    %s    ·    Осколки  %d / 3" % [_level.level_title, UI.duration(_level.elapsed), taken]
	var point := "начало главы"
	if _level._saved_point == CastleSave.Point.CLEARED:
		point = "бой завершён"
	elif _level._saved_point == CastleSave.Point.GUARDIAN:
		point = "у хранителя"
	elif _level._saved_phase > 1:
		point = "Регент, фаза %d" % _level._saved_phase
	elif _level._saved_wave > 0:
		point = "печать снята" if _level._saved_wave == 3 else "испытание %d / 3" % (_level._saved_wave + 1)
	elif _level._checkpoint_blood >= 0:
		point = "у алтаря"
	_point.text = ("Сохранено" if CastleSave.persistent else "В этой сессии") + "   ·   " + point
	if _level.session:
		var run = _level.session
		pause_copy.get_node("Shards").visible = false
		_info.text = "%s   ·   %s" % [_level.level_title, UI.duration(_level.elapsed)]
		_retry_button.text = "Повторить бой   +5 с" if run.race() else "Повторить тест"
		_point.text = ("Гонка   ·   бой %d из %d" % [run.index + 1, run.ORDER.size()]) if run.race() else "Тест   ·   поход не изменится"
	_resume_button.grab_focus()


func _dialog(trigger: Button = null) -> Dialog:
	$Shade.hide()
	var overlay := Dialog.new()
	add_child(overlay)
	overlay.closed.connect(func():
		$Shade.show()
		if trigger:
			trigger.grab_focus()
		else:
			_resume()
	)
	return overlay


func open_skills() -> void:
	# Return straight to the fight when opened from the HUD, and back to the
	# pause card when it was the caller. Both paths use the same equipment state.
	if visible or get_tree().paused or _level.finished or _level._changing_scene or _level.player.health <= 0:
		return
	_set_paused(true)
	_dialog().blood_path(_level.player)


func _open_blood() -> void:
	_dialog(_blood_button).blood_path(_level.player)


func _options() -> void:
	_dialog(_options_button).options()


func ask_retry() -> void:
	if _level.session:
		if not _level._between:
			_retry()
		return
	if _level._checkpoint_blood < 0:
		_retry()
		return
	if not visible:
		_open()
	if visible:
		_dialog(_retry_button).confirm("Начать главу заново?", "Контрольная точка в этой главе исчезнет.", "В начало главы", _retry)


func _home() -> void:
	_resume()
	_level.main_menu()


func _retry() -> void:
	_resume()
	_level.restart()


func _resume() -> void:
	_set_paused(false)


func _set_paused(paused: bool) -> void:
	visible = paused
	get_tree().paused = paused


func _exit_tree() -> void:
	if visible:
		get_tree().paused = false
