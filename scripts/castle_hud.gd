extends CanvasLayer

const COMPACT_FOOTER := 565
const UI := preload("res://scripts/castle_ui.gd")
const Trim := preload("res://scripts/hud_trim.gd")
const Blood := preload("res://scripts/blood_path.gd")
const Player := preload("res://scripts/player.gd")

var _player: Player
var _chapter: Label
var _progress: Label
var _skills: Button
var _skill_key: Label
var _hint: Label
var _boss_bar: ProgressBar
var _location := ""
var _lesson := ""
var _lesson_time := 0.0
var _notice := ""
var _notice_time := 0.0
var _touch := false
var _pad := false
@onready var _help: Label = $Pause/Shade/Center/Card/Copy/Controls
@onready var _keyboard_help := _help.text
@onready var _trim := Trim.new()
@onready var _frame := preload("res://scripts/portrait_frame.gd").new()
var _last_second := -1
var _blood := -1
var _spent := -1
var _form := "initial"
var _ready_to_feed := false
var _skill: Label
var _skill_time := 0.0

@onready var time_of_day: Label = $Time/Label
@onready var finish: PanelContainer = $Finish
@onready var health_bar: ProgressBar = $Top/Health/Bar
@onready var health_label: Label = $Top/Health/Value
@onready var blood_bar: ProgressBar = $Top/Blood
@onready var attack_icon: TextureProgressBar = $Abilities/Attack/Icon
@onready var feed_icon: TextureProgressBar = $Abilities/Feed/Icon
@onready var dash_slot: Panel = $Abilities/Dash
@onready var dash_icon: TextureProgressBar = $Abilities/Dash/Icon


func _ready() -> void:
	_boss_bar = ProgressBar.new()
	_boss_bar.position = Vector2(260, 34)
	_boss_bar.show_percentage = false
	_boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar.add_theme_stylebox_override("background", health_bar.get_theme_stylebox("background"))
	_boss_bar.add_theme_stylebox_override("fill", health_bar.get_theme_stylebox("fill"))
	_boss_bar.size = Vector2(248, 24)
	_boss_bar.scale.y = 0.33
	_boss_bar.hide()
	add_child(_boss_bar)
	_chapter = UI.label(self, Vector2(214, 11), 340, 15, UI.IVORY)
	_progress = UI.label(self, Vector2(48, 30), 145, 11)
	_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	# The whole crest and progress meter form one generously sized target.
	_skills = Button.new()
	_skills.name = "BloodPath"
	_skills.flat = true
	_skills.focus_mode = Control.FOCUS_NONE
	_skills.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_skills.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_skills.size = Vector2(203, 46)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		_skills.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_child(_skills)
	_skills.pressed.connect($Pause.open_skills)
	_skill_key = UI.label(_skills, Vector2(137, 23), 64, 11, UI.GOLD)
	_skill_key.add_theme_stylebox_override("normal", UI.frame(UI.SLATE, 7, 2))
	_skills.mouse_entered.connect(func(): _skill_key.modulate = Color(1.6, 1.4, 1.25))
	_skills.mouse_exited.connect(func(): _skill_key.modulate = Color.WHITE)
	_hint = UI.label(self, Vector2(104, 51), 0, 12)
	var hint_box := UI.frame(UI.SLOT, 8, 2)
	hint_box.content_margin_left = 12
	hint_box.content_margin_right = 12
	_hint.add_theme_stylebox_override("normal", hint_box)
	_skill = UI.label(self, Vector2(231, 340), 0, 12, UI.IVORY)
	_skill.add_theme_stylebox_override("normal", hint_box)
	_skill.hide()
	var clock_box := UI.frame(UI.SLOT, 9, 3)
	clock_box.content_margin_left = 32
	clock_box.content_margin_right = 9
	$Time.add_theme_stylebox_override("panel", clock_box)
	$PauseButton.icon = preload("res://assets/game/dusk/ui_pause.png")
	UI.button($PauseButton, false)
	$PauseButton.custom_minimum_size = Vector2(34, 34)
	$PauseButton.add_theme_font_size_override("font_size", 16)
	$PauseButton.pressed.connect($Pause._open)
	for slot in $Abilities.get_children():
		slot.add_theme_stylebox_override("panel", UI.frame(UI.SLOT, 9, 0))
		slot.get_node("Key").label_settings = slot.get_node("Key").label_settings.duplicate()
	add_child(_trim)
	move_child(_trim, 0)
	add_child(_frame)
	for layer in [$Top, $Time, $Pause/Shade, finish, _skill, _progress, _chapter, $Abilities, _hint]:
		layer.oversampling_with_scale = CanvasItem.OVERSAMPLING_WITH_SCALE_ENABLED
	CastleScreen.layout_changed.connect(_layout)
	finish.add_theme_stylebox_override("panel", UI.frame())
	UI.button($Finish/Copy/Restart)
	$Finish/Copy/Restart.pressed.connect(get_parent().new_game)
	$Touch.touch_mode_changed.connect(_input_mode)
	CastlePad.changed.connect(_device_changed)
	_device_changed()


func _device_changed() -> void:
	if CastlePad.active and $Touch.touch_mode:
		$Touch._switch_mode(false)
	_input_mode($Touch.touch_mode)


func _input_mode(touch: bool) -> void:
	_touch = touch
	_pad = CastlePad.active and not touch
	_help.text = ("Стик или крестовина   ·   движение и присед\nA   Прыжок      X   Меч      Y   Кровь      RB   Рывок\nView   Сила крови     5 капель дают 1 очко" if _pad else _keyboard_help)
	$Abilities/Attack/Key.text = "X" if _pad else "ЛКМ / K"
	_skills.tooltip_text = "" if _touch else "Сила крови   ·   " + ("View" if _pad else "O")
	_skill_key.text = "Сила" if _touch else "View" if _pad else "Сила · O"
	_skill_key.add_theme_font_size_override("font_size", 12 if _pad or _touch else 11)
	$PauseButton.tooltip_text = "Пауза  ·  Start" if _pad else "Пауза  ·  Esc"
	_layout()


func _layout() -> void:
	var tall: bool = CastleScreen.portrait
	var factor := 1.72 if tall else 1.0
	var hud_y: float = maxf(98.0, CastleScreen.field.position.y * 0.53)
	var anchor := Vector2(12, roundf(hud_y - factor * 27)) if tall else Vector2.ZERO
	_frame.refresh(get_parent().crown_count())
	_trim.position = anchor
	_trim.scale = Vector2.ONE * factor
	_trim.queue_redraw()
	$Top.position = anchor + Vector2(48, 8) * factor
	$Top.scale = _trim.scale
	_progress.position = anchor + Vector2(48, 30) * factor
	_progress.scale = _trim.scale
	_skills.position = anchor + Vector2(5, 5) * factor
	_skills.scale = _trim.scale
	_skills.visible = not finish.visible
	$Time.scale = Vector2.ONE * (1.62 if tall else 1.0)
	$Time.position = Vector2(404, roundf(hud_y - 26)) if tall else Vector2(570 if _touch else 585, 10)
	_chapter.scale = Vector2.ONE * (1.75 if tall else 1.0)
	_chapter.position = Vector2(87, 5) if tall else Vector2(214, 11)
	_boss_bar.position = Vector2(192, 46) if tall else Vector2(260, 34)
	_boss_bar.scale = Vector2(1.55, 0.45) if tall else Vector2(1.0, 0.33)
	_hint.custom_minimum_size.x = 706 if tall else 0
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if tall else TextServer.AUTOWRAP_OFF
	_hint.add_theme_font_size_override("font_size", 21 if tall else 12)
	_hint.position.y = CastleScreen.field.end.y + 14 if tall else 51
	# Label recomputes its minimum after the wrap mode changes.
	_fit_hint.call_deferred()
	var room := CastleScreen.height - CastleScreen.field.end.y
	var overlap := room <= COMPACT_FOOTER
	_skill.scale = Vector2.ONE * (1.68 if tall else 1.0)
	_skill.position.y = CastleScreen.field.end.y + (18 if overlap else 107) if tall else 340
	_center_skill.call_deferred()
	# Tall keyboard windows have space for a readable hotbar beneath the playfield.
	$Abilities.scale = Vector2.ONE * (2.1 if tall else 1.0)
	$Abilities.pivot_offset = Vector2(89, 45)
	$Abilities.position.y = CastleScreen.height - (roundf(minf(174, 0.34 * room)) + 20 if tall else 58)
	for slot in $Abilities.get_children():
		var key := slot.get_node("Key") as Label
		var units := 2 if tall else 1
		key.label_settings.font_size = 10 * units
		key.scale = Vector2.ONE / units
		key.set_deferred("size", Vector2(46, 14) * units)
	$PauseButton.scale = Vector2.ONE * (1.84 if tall else 1.0)
	$PauseButton.position = Vector2(659, roundf(hud_y - 32)) if tall else Vector2(720, 9)
	$Abilities.visible = not _touch and not finish.visible
	$PauseButton.visible = not _touch and not finish.visible
	$Pause/Shade/Center/Card/Copy/Controls.visible = not _touch
	var zoom := 1.84 if tall else 1.0
	$Pause/Shade.pivot_offset = CastleScreen.middle()
	$Pause/Shade.scale = Vector2.ONE * zoom
	_fit_finish()


func _fit_hint() -> void:
	_hint.reset_size()
	_hint.position.x = floorf((768 - _hint.size.x) * 0.5)


func _fit_finish() -> void:
	if not finish.visible:
		return
	if CastleScreen.portrait:
		var room: float = CastleScreen.height - CastleScreen.field.end.y
		var amount := minf(1.75, (room - 24) / maxf(326, finish.size.y))
		finish.scale = Vector2.ONE * amount
		finish.position = Vector2(384, CastleScreen.field.end.y + room * 0.45) - finish.size * (0.5 * amount)
		finish.position.y = maxf(CastleScreen.field.end.y + 12, finish.position.y)
	else:
		finish.scale = Vector2.ONE
		finish.position = Vector2(55, 216 - finish.size.y * 0.5)


func configure(has_windows: bool) -> void:
	$Time.visible = has_windows
	if has_windows:
		CastleClock.light_changed.connect(_update_clock)
		_update_clock(CastleClock.night)


func set_chapter(index: int, total: int, title: String) -> void:
	_location = "%02d / %02d    ·    %s" % [index, total, title]
	_chapter.text = _location


func _update_clock(night: float) -> void:
	if night < CastleClock.DAY_THRESHOLD:
		time_of_day.text = "ДЕНЬ"
	elif night > 0.88:
		time_of_day.text = "НОЧЬ"
	else:
		time_of_day.text = "СУМЕРКИ"
	var left := CastleClock.seconds_left()
	if left > 0:
		time_of_day.text += "  %d с" % left
	$Time.queue_redraw()
	time_of_day.modulate = Color("#f6d49f").lerp(Color("#afc7ff"), night)


func show_finish() -> void:
	var level := get_parent()
	var list := $Finish/Copy
	var crown := TextureRect.new()
	crown.texture = preload("res://assets/game/dusk/ui_crown.png")
	crown.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	list.add_child(crown)
	list.move_child(crown, 0)
	var summary := UI.label(list, Vector2.ZERO, 330, 15)
	summary.name = "Summary"
	var result_time := UI.duration(level.elapsed)
	if level.session and level.session.race():
		list.get_node("Title").text = "Гонка завершена"
		list.get_node("Restart").text = "Ещё одна гонка"
		summary.text = "Время   %s      ·      Рекорд   %s" % [result_time, UI.duration(CastleSave.rush_best)]
	elif level.session:
		list.get_node("Title").text = "Тест завершён"
		list.get_node("Restart").text = "Повторить"
		summary.text = "Время   %s     ·     Без записи в поход" % result_time
	else:
		summary.text = "Время   %s      ·      Рекорд   %s" % [result_time, UI.duration(CastleSave.best_seconds)]
	list.move_child(summary, 2)
	var detail := UI.label(list, Vector2.ZERO, 330, 13, Color("dfd5e0"))
	detail.text = "Побеждено   %d     ·     Парирований   %d
Капель   %d     ·     Смертей   %d" % [level.kills, level.parries, _player.blood_drinks, level.deaths]
	list.move_child(detail, 3)
	if level.session and not level.session.race():
		UI.action(list, "Tests", "Выбрать тест", $Pause._tests)
	UI.action(list, "Menu", "В главное меню", level.main_menu)
	for control in [_chapter, _boss_bar, _hint, _progress, _trim, _skill, _skills, $Top, $Time, $Abilities, $PauseButton]:
		control.hide()
	finish.show()
	_fit_finish.call_deferred()
	$Finish/Copy/Restart.grab_focus()
	if CastleSave.settings.motion:
		finish.modulate.a = 0
		finish.create_tween().tween_property(finish, "modulate:a", 1.0, 0.45).set_delay(0.24)
		crown.modulate.a = 0
		crown.create_tween().tween_property(crown, "modulate:a", 1.0, 0.42).set_delay(0.58)


func update_health(current: int, maximum: int) -> void:
	_trim.set_health(health_bar, current, maximum)
	health_label.text = "%d / %d" % [current, maximum]
	health_label.modulate = Color("ff6775") if current <= 25 else Color.WHITE


func track_player(player: Player) -> void:
	_player = player
	player.health_delta.connect(_health_effect)
	player.parried.connect(_parry_effect)
	player.blood_gained.connect(_blood_gained)
	blood_bar.max_value = Blood.DROPS
	feed_icon.pivot_offset = feed_icon.size * 0.5
	_process(0.0)


func _blood_gained(drops: int, point_earned: bool) -> void:
	var gain := "+1 капля" if drops == 1 else "+%d капли" % drops
	_float_text(gain, Color("ff98ad"), 18)
	if not point_earned:
		return
	var shortcut := "Капля слева" if _touch else "View" if _pad else "O"
	_skill_tip("+1 очко навыков   ·   %s" % shortcut, 2.8)


func _health_effect(amount: int) -> void:
	_trim.flash()
	_float_text("%+d HP" % amount, Color("ff7583") if amount < 0 else Color("96f7bf"))


func _parry_effect() -> void:
	# Leave the reflected blade's arc unobstructed in the final duel.
	var regent = get_parent().regent
	if is_instance_valid(regent) and regent.active:
		return
	_float_text("Парирование", Color("8cfcff"))


func _float_text(message: String, tint: Color, row := 0) -> void:
	var point := _player.get_global_transform_with_canvas().origin - Vector2(68, 93)
	point.x = clampf(point.x, 8, 624)
	point.y = maxf(CastleScreen.field.position.y + 38 if CastleScreen.portrait else 90, point.y)
	point.y += row
	var item := UI.label(self, point, 136, 15, tint)
	item.text = message
	var fx := item.create_tween().set_parallel()
	if CastleSave.settings.motion:
		fx.tween_property(item, "position:y", maxf(81 + row, point.y - 27), 0.65)
	fx.tween_property(item, "modulate:a", 0.0, 0.35).set_delay(0.3)
	fx.chain().tween_callback(item.queue_free)


func notify(message: String, duration := 2.4) -> void:
	if CastleScreen.portrait:
		_frame.refresh(get_parent().crown_count())
	_notice = message
	_notice_time = duration


func _teach_once(message: String) -> String:
	if message.is_empty() or not CastleSave.settings.hints:
		_lesson = ""
		return ""
	if message != _lesson:
		_lesson = message
		_lesson_time = 0.0
		var run = get_parent().session
		if run and message.hash() not in run.lessons:
			run.lessons.append(message.hash())
			_lesson_time = 2.45
		elif not run and message.hash() not in CastleSave.lessons:
			CastleSave.teach(message)
			_lesson_time = 2.45
	return message if _lesson_time > 0 else ""


func _mode_title(text: String) -> String:
	var level := get_parent()
	var run = level.session
	if not run:
		return text
	if run.race():
		text = text.replace("Капитан караула", "Капитан").replace("Багровый регент", "Регент")
		text = text.replace("Воронья королева", "Королева").replace("Ледяной маршал", "Маршал")
		text = text.replace("   ·   ", " · ").replace("    Щит", "  Щит")
		return "%d/%d  ·  %s  ·  %s" % [run.index + 1, run.ORDER.size(), text, UI.duration(level.elapsed)]
	return "Тест   ·   " + text


func _guidance() -> String:
	var trial = get_parent().trial
	if is_instance_valid(trial):
		_chapter.text = _mode_title(trial.title())
		return _teach_once(trial.hint())
	var boss = get_parent().boss
	_boss_bar.visible = is_instance_valid(boss) and boss.active
	if _boss_bar.visible:
		_trim.set_health(_boss_bar, boss.health, boss.max_health)
		_chapter.text = _mode_title(boss.title())
		return _teach_once(boss.hint())
	_chapter.text = _mode_title(_location if not get_parent().session else get_parent().level_title)
	if _notice_time > 0:
		return _notice
	var level := get_parent()
	var road: int = level.destination_nearby()
	if road > 0:
		return "Вход   ·   " + preload("res://scripts/wing_paths.gd").NAMES[road]
	if not level.side_exit and _player.position.x > level.exit_area.position.x - 175 and absf(_player.position.y - level.exit_area.position.y) < 125:
		return "Подойдите к трону" if level.next_level.is_empty() else "Идите к двери справа"
	if not CastleSave.settings.hints:
		return ""
	if get_tree().has_group(&"magic_wards"):
		for ward: Node2D in get_tree().get_nodes_in_group(&"magic_wards"):
			if ward.is_visible_in_tree() and ward.global_position.distance_squared_to(_player.global_position) < 225 * 225:
				var tip := _teach_once("Щит разбивается только мечом")
				if not tip.is_empty():
					return tip
	if level.chapter == 3:
		var lower := _player.position.y > 440
		if (lower and _player.position.x > 1030 and _player.position.x < 1340) or (_player.position.x > 3020 and _player.position.x < 3280):
			if _touch:
				return _teach_once("Сдвиньте палец с приседа вбок")
			return _teach_once(("Стик вниз" if _pad else "S") + "   ·   поднырнуть под маятник")
	if level.chapter != 1:
		return ""
	var x := _player.position.x
	if x < 225 and level.has_node("Enemies/CellHuntress") and level.get_node("Enemies/CellHuntress").health > 0:
		if _ready_to_feed:
			if _touch:
				return "Нажмите на каплю"
			return ("Y" if _pad else "L или ПКМ") + "  ·  выпить кровь"
		# Let the drop lead the eye. Show a binding only when a bite is possible.
		return ""
	if x < 525:
		if _touch:
			return "Удерживайте прыжок, чтобы подняться выше"
		return ("Стик + A" if _pad else "D + Пробел") + "  ·  высокий прыжок"
	if x < 790:
		if _touch:
			return "Бейте мечом до появления капли"
		var keys := ["X", "Y"] if _pad else ["K", "L"]
		return "%s  ·  меч      %s  ·  укус при капле" % keys
	if x < 1110:
		return "Отпустите прыжок раньше, чтобы прыгнуть короче"
	return ""


func _center_skill() -> void:
	_skill.reset_size()
	_skill.position.x = floorf((768 - _skill.size.x * _skill.scale.x) / 2)


func _skill_tip(message: String, seconds: float) -> void:
	# Leave the top ribbon free for the active trap or duel.
	if seconds < 2 and (_skill_time > 0 or not CastleSave.settings.hints):
		return
	_skill.text = message
	_center_skill()
	_skill_time = seconds
	_skill.show()


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_player) or finish.visible:
		return
	_ready_to_feed = _player.nearby_blood() != null
	if Input.is_action_just_pressed(&"feed") and _player._feed_time < 0 and _player._feeding_buffer <= 0:
		if _player.feed_cooldown_remaining > 0:
			_skill_tip("Кровь   ·   ещё %.1f с" % _player.feed_cooldown_remaining, 0.8)
		elif not _player.is_on_floor() or _player.crouching:
			_skill_tip("Встаньте на землю рядом с врагом", 1.2)
		elif not _ready_to_feed:
			_skill_tip("Ближе к капле", 1.2)


func _process(delta: float) -> void:
	if not is_instance_valid(_player) or finish.visible:
		return
	_lesson_time = maxf(0, _lesson_time - delta)
	_notice_time = maxf(0, _notice_time - delta)
	_skill_time = maxf(0, _skill_time - delta)
	_skill.visible = _skill_time > 0
	var guidance := _guidance()
	if guidance != _hint.text:
		_hint.text = guidance
		_fit_hint()
	_hint.visible = not guidance.is_empty() and not (CastleScreen.portrait and _skill.visible and CastleScreen.height - CastleScreen.field.end.y <= COMPACT_FOOTER)
	if $Time.visible and _last_second != CastleClock.seconds_left():
		_last_second = CastleClock.seconds_left()
		_update_clock(CastleClock.night)
	attack_icon.value = _player.attack_readiness()
	feed_icon.value = 1.0 - _player.feed_cooldown_remaining / _player.bite_interval()
	if _form != _player.dash_form():
		_form = _player.dash_form()
		dash_icon.texture_under = Blood.ICONS[_form]
		dash_icon.texture_progress = Blood.ICONS[_form]
		_blood = -1
	if _player.blood_drinks != _blood or _spent != _player.skills.spent:
		_blood = _player.blood_drinks
		_spent = _player.skills.spent
		_progress.text = "Очки  %d   ·   %d/%d" % [_player.skills.points(_blood), _blood % Blood.DROPS, Blood.DROPS]
		blood_bar.value = _blood % Blood.DROPS
		blood_bar.queue_redraw()
	$Abilities/Attack.modulate = Color(0.90, 1.65, 2.0) if _player._riposte else Color.WHITE
	$Abilities/Attack/Key.text = "×2" if _player._riposte else "X" if _pad else "ЛКМ / K"
	dash_icon.value = _player.dash_readiness()
	dash_slot.modulate = Color.WHITE
	var key := "RB" if _pad else "Shift"
	if _player.repeat_ready():
		dash_slot.modulate = Color(1.05, 1.53, 1.9)
		$Abilities/Dash/Key.text = "Ещё"
	else:
		$Abilities/Dash/Key.text = "%.1f с" % _player.dash_cooldown_remaining if _player.dash_cooldown_remaining > 0 else key
	$Abilities/Feed/Key.text = "%.1f с" % _player.feed_cooldown_remaining if _player.feed_cooldown_remaining > 0 else "Y" if _pad else "ПКМ / L"
	var pulse_scale := 1.0
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if not enemy.is_visible_in_tree() or enemy.blood_pulse_scale <= 1:
			continue
		pulse_scale = maxf(pulse_scale, enemy.blood_pulse_scale)
	feed_icon.scale = Vector2.ONE * (pulse_scale if CastleSave.settings.motion else 1.0)
	$Abilities/Feed.modulate = Color(1.6, 1.28, 1.2) if _ready_to_feed else Color.WHITE
