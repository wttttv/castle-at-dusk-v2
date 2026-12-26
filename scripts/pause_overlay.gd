extends CanvasLayer

const UI := preload("res://scripts/castle_ui.gd")
const Dialog := preload("res://scripts/castle_dialog.gd")

@onready var pause_copy: VBoxContainer = $Shade/Center/Card/Copy
@onready var daylight: VBoxContainer = $Shade/Center/Card/Daylight
@onready var _level := get_parent().get_parent()
@onready var _resume_button: Button = pause_copy.get_node("Resume")
@onready var _retry_button: Button = pause_copy.get_node("Retry")
var _info: Label
var _point: Label
var _options_button: Button


func _ready() -> void:
	CastlePad.lost.connect(_pause_if_playing)
	$Shade/Center/Card.add_theme_stylebox_override("panel", UI.frame())
	UI.button(daylight.get_node("Continue"))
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
	_options_button = UI.action(row, "Options", "Настройки", _options)
	UI.action(row, "Menu", "В меню", _home)
	_point = UI.label(pause_copy, Vector2.ZERO, 350, 12, Color("c4b8cc"))


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_pause_if_playing()


func _pause_if_playing() -> void:
	if not visible and not get_tree().paused and not _level.finished and not _level._changing_scene:
		_open()


func _input(event: InputEvent) -> void:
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
	_resume_button.grab_focus()


func show_daylight_hint(day_hp: int, day_heal: int) -> void:
	pause_copy.hide()
	daylight.show()
	daylight.get_node("Body").text = "На свету днём у вас до %d HP.\nКровь восстанавливает %d HP вместо 15.\nНочью предел здоровья вернётся к 100." % [day_hp, day_heal]
	_set_paused(true)
	daylight.get_node("Continue").grab_focus()


func _dialog(trigger: Button) -> Dialog:
	$Shade.hide()
	var overlay := Dialog.new()
	add_child(overlay)
	overlay.closed.connect(func():
		$Shade.show()
		trigger.grab_focus()
	)
	return overlay


func _options() -> void:
	_dialog(_options_button).options()


func ask_retry() -> void:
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
	daylight.hide()
	pause_copy.show()


func _set_paused(paused: bool) -> void:
	visible = paused
	get_tree().paused = paused


func _exit_tree() -> void:
	if visible:
		get_tree().paused = false
