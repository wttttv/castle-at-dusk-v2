extends Control

const UI := preload("res://scripts/castle_ui.gd")
const Dialog := preload("res://scripts/castle_dialog.gd")
const GEAR := preload("res://assets/game/dusk/ui_gear.png")
var _resume := false
var _busy := false


func _ready() -> void:
	CastleClock.set_process(false)
	UI.button($Start)
	UI.button($Options, false)
	$Options.icon = GEAR
	$Options.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	$Options.tooltip_text = "Настройки"
	$Options.pressed.connect(_options)
	UI.button($New, false)
	$New.pressed.connect(_ask_new)
	_resume = not CastleSave.run.is_empty()
	$New.visible = _resume
	if _resume:
		var saved := CastleSave.run
		var part := CastleSave.ROUTE.find(saved.chapter) + 1
		$Story.text = "%02d / %02d    ·    %s\n%s    ·    %s" % [part, CastleSave.ROUTE.size(),
			saved.title, UI.duration(saved.elapsed), _progress(saved)]
		$Start.text = "Продолжить"
		$Help.text = ""
	elif DisplayServer.is_touchscreen_available():
		$Help.text = "Для игры поверните экран горизонтально"
	if CastleSave.best_seconds > 0:
		$Record.text = "Лучшее время   " + UI.duration(CastleSave.best_seconds)
	$Start.grab_focus()


func _progress(saved: Dictionary) -> String:
	match saved.point:
		CastleSave.Point.ENTRANCE:
			return "Начало главы"
		CastleSave.Point.GUARDIAN:
			return "Бой за осколок"
		CastleSave.Point.CLEARED:
			return "Дверь открыта"
	if saved.chapter == 5:
		return "Регент   ·   фаза %d" % saved.phase
	if saved.wave > 0:
		return "Печать снята" if saved.wave == 3 else "Испытание   ·   %d из 3" % (saved.wave + 1)
	return "У алтаря"


func _dialog(trigger: Button) -> Dialog:
	for button in [$Start, $New, $Options]:
		button.hide()
	var overlay := Dialog.new()
	add_child(overlay)
	overlay.closed.connect(func():
		$New.visible = _resume
		$Start.show()
		$Options.show()
		trigger.grab_focus()
	)
	return overlay


func _options() -> void:
	_dialog($Options).options()


func _ask_new() -> void:
	_dialog($New).confirm("Вернуться в подвал?", "Текущий поход будет заменён новым.", "Начать заново", _start_game.bind(true))


func _exit_tree() -> void:
	CastleClock.set_process(true)


func _start_game(fresh := false) -> void:
	if _busy:
		return
	_busy = true
	var result: Error
	if _resume and not fresh:
		result = CastleSave.resume_run()
	else:
		result = get_tree().change_scene_to_file(CastleSave.level_path(1))
		if result == OK:
			CastleClock.reset_to(0)
	if result != OK:
		_busy = false
		$Help.text = "Не удалось открыть главу"
		push_error("Could not start the game (error %d)" % result)
