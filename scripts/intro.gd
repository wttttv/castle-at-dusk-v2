extends Control

const UI := preload("res://scripts/castle_ui.gd")
const Dialog := preload("res://scripts/castle_dialog.gd")
const Testing := preload("res://scripts/testing_panel.gd")
const Special := preload("res://scripts/special_run.gd")
const GEAR := preload("res://assets/game/dusk/ui_gear.png")
var _resume := false
var _busy := false
var _rush: Button
var _tests: Button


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
	_tests = UI.action(self, "Tests", "Тесты  ·  F2", _open_tests)
	_tests.add_theme_font_size_override("font_size", 12)
	_resume = not CastleSave.run.is_empty()
	$New.visible = _resume
	if _resume:
		var saved := CastleSave.run
		var part := CastleSave.ordinal(saved.chapter)
		$Story.text = "%02d / %02d    ·    %s\n%s    ·    %s" % [part, CastleSave.ROUTE.size(),
			saved.title, UI.duration(saved.elapsed), _progress(saved)]
		$Start.text = "Продолжить"
		$Help.text = ""

	if CastleSave.best_seconds > 0:
		_rush = UI.action(self, "Rush", "Гонка с боссами", _ask_rush)
		_rush.add_theme_font_size_override("font_size", 13 if _resume else 15)
		$Help.hide()
		$Record.text = "Поход   " + UI.duration(CastleSave.best_seconds)
		if CastleSave.rush_best > 0:
			$Record.text += "     ·     Гонка   " + UI.duration(CastleSave.rush_best)
	CastleScreen.layout_changed.connect(_layout)
	CastlePad.changed.connect(_layout)
	_layout()
	$Start.grab_focus()


func _layout() -> void:
	var tall: bool = CastleScreen.portrait
	_tests.size = Vector2(114, 40)
	_tests.scale = Vector2.ONE * (1.55 if tall else 1.0)
	_tests.position = Vector2(559, 30) if tall else Vector2(633, 371)
	var compact := tall and CastleScreen.height < CastleScreen.TOUCH_HEIGHT
	var y: float = CastleScreen.title_y()
	var actions_y := roundf(y + clampf(CastleScreen.height * 0.27, 339 if compact else 361, 480))
	var button_scale := 1.72 if compact else 2.0
	for button in [$Start, $Options, $New]:
		button.scale = Vector2.ONE * (button_scale if tall else 1.0)
	$Start.position = Vector2(162 if compact else 126, actions_y) if tall else Vector2(60, 300)
	$Options.position = Vector2(520 if compact else 542, actions_y) if tall else Vector2(268, 300)
	$New.position = Vector2($Start.position.x, actions_y + (86 if compact else 110)) if tall else Vector2(60, 352)
	if _rush:
		if _resume:
			$New.add_theme_font_size_override("font_size", 13)
			$New.size.x = 109
		_rush.scale = $New.scale
		_rush.size = Vector2(141 if _resume else 258, 42)
		_rush.position = $New.position + Vector2(117 * $New.scale.x if _resume else 0.0, 0)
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
	$Record.position = Vector2(32, minf(CastleScreen.height - 37, actions_y + (208 if _resume or _rush else 170))) if tall else Vector2(60, 401)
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
	if _rush:
		_rush.hide()
	for button in [$Start, $New, $Options, _tests]:
		button.hide()
	var overlay := Dialog.new()
	add_child(overlay)
	overlay.closed.connect(func():
		$New.visible = _resume
		if _rush:
			_rush.show()
		$Start.show()
		$Options.show()
		_tests.show()
		trigger.grab_focus()
	)
	return overlay


func _open_tests() -> void:
	if not _busy and not has_node("Dialog"):
		Testing.open(self)


func _input(event: InputEvent) -> void:
	if Testing.shortcut(event) and not has_node("TestingPanel"):
		get_viewport().set_input_as_handled()
		_open_tests()


func _options() -> void:
	_dialog($Options).options()


func _ask_rush() -> void:
	if not _rush or CastleSave.best_seconds <= 0:
		return
	var prompt := "8 дуэлей подряд. Между ними — полное лечение.\nОружие, рывок и парирование сразу на II уровне.\nЗа повтор боя +5 с. Поход останется сохранён."
	_dialog(_rush).confirm("Гонка с боссами", prompt, "Начать гонку", _start_rush)


func _start_rush() -> void:
	if _busy or CastleSave.best_seconds <= 0:
		return
	var run := Special.new()
	run.kind = Special.Kind.RUSH
	_busy = true
	if run.enter(get_tree()) != OK:
		_busy = false
		push_error("Cannot begin the boss rush")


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
