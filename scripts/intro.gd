extends Control

const UI := preload("res://scripts/castle_ui.gd")
const Dialog := preload("res://scripts/castle_dialog.gd")
const GEAR := preload("res://assets/game/dusk/ui_gear.png")
var _resume := false
var _busy := false


func _ready() -> void:
	oversampling_with_scale = OVERSAMPLING_WITH_SCALE_ENABLED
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

	if CastleSave.best_seconds > 0:
		$Record.text = "Лучшее время   " + UI.duration(CastleSave.best_seconds)
	CastleScreen.layout_changed.connect(_layout)
	CastlePad.changed.connect(_layout)
	_layout()
	$Start.grab_focus()


func _layout() -> void:
	var tall: bool = CastleScreen.portrait
	var compact := tall and CastleScreen.height < CastleScreen.TOUCH_HEIGHT
	var y: float = CastleScreen.title_y()
	var actions_y := roundf(y + clampf(CastleScreen.height * 0.27, 339 if compact else 361, 480))
	var button_scale := 1.72 if compact else 2.0
	for button in [$Start, $Options, $New]:
		button.scale = Vector2.ONE * (button_scale if tall else 1.0)
	$Start.position = Vector2(162 if compact else 126, actions_y) if tall else Vector2(60, 300)
	$Options.position = Vector2(520 if compact else 542, actions_y) if tall else Vector2(268, 300)
	$New.position = Vector2($Start.position.x, actions_y + (86 if compact else 110)) if tall else Vector2(60, 352)
	for label in [$Story, $Record, $Help]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if tall else HORIZONTAL_ALIGNMENT_LEFT
		var size_px := 15 if label == $Story else 12
		if tall:
			size_px = (24 if compact else 28) if label == $Story else 22
		label.add_theme_font_size_override("font_size", size_px)
		if tall:
			label.size.x = 704
		else:
			label.reset_size.call_deferred()
	$Story.position = Vector2(32, roundf((y + 230 + actions_y) / 2 - 43)) if tall else Vector2(60, 233)
	$Help.position = Vector2(32, actions_y + 125) if tall else Vector2(60, 366)
	$Record.position = Vector2(32, minf(CastleScreen.height - 37, actions_y + (208 if _resume else 170))) if tall else Vector2(60, 401)
	if not _resume:
		if CastlePad.active:
			$Help.text = "A   •   начать         Start   •   пауза"
		elif tall and DisplayServer.is_touchscreen_available():
			$Help.text = "Прыжок выше, если удерживать кнопку"
		elif DisplayServer.is_touchscreen_available():
			$Help.text = "Управление на экране"
		else:
			$Help.text = "Enter   •   начать         Esc   •   пауза"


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


func _start_game(fresh := false) -> void:
	if _busy:
		return
	_busy = true
	var result: Error
	if _resume and not fresh:
		result = CastleSave.resume_run()
	else:
		result = get_tree().change_scene_to_file(CastleSave.level_path(1))
	if result != OK:
		_busy = false
		$Help.text = "Не удалось открыть главу"
		push_error("Could not start the game (error %d)" % result)
