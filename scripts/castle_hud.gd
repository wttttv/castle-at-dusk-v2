extends CanvasLayer

const UI := preload("res://scripts/castle_ui.gd")
const Player := preload("res://scripts/player.gd")

var _player: Player
var _chapter: Label
var _progress: Label
var _hint: Label
var _boss_bar: ProgressBar
var _location := ""
var _notice := ""
var _notice_time := 0.0
var _touch := false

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
	_boss_bar.add_theme_stylebox_override("background", health_bar.get_theme_stylebox("background"))
	_boss_bar.add_theme_stylebox_override("fill", health_bar.get_theme_stylebox("fill"))
	_boss_bar.size = Vector2(248, 24)
	_boss_bar.scale.y = 0.33
	_boss_bar.hide()
	add_child(_boss_bar)
	_chapter = UI.label(self, Vector2(214, 11), 340, 15, UI.IVORY)
	_progress = UI.label(self, Vector2(17, 33), 190, 11)
	_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_hint = UI.label(self, Vector2(104, 49), 560, 14)
	var hint_box := UI.plaque()
	hint_box.border_width_left = 0
	hint_box.border_width_right = 0
	hint_box.border_width_top = 0
	hint_box.set_content_margin_all(4)
	_hint.add_theme_stylebox_override("normal", hint_box)
	finish.add_theme_stylebox_override("panel", UI.frame())
	UI.button($Finish/Copy/Restart)
	$Finish/Copy/Restart.pressed.connect(get_parent().new_game)
	$Touch.touch_mode_changed.connect(_input_mode)
	_input_mode($Touch.touch_mode)


func _input_mode(touch: bool) -> void:
	_touch = touch
	$Abilities.visible = not touch
	$Time.offset_right = -74 if touch else -18
	$Time.offset_left = -183 if touch else -127
	$Pause/Shade/Center/Card/Copy/Controls.visible = not touch


func configure(has_windows: bool) -> void:
	$Time.visible = has_windows
	if has_windows:
		CastleClock.light_changed.connect(_update_clock)
		_update_clock(CastleClock.night)


func set_chapter(index: int, total: int, title: String, objective: String) -> void:
	_location = "%02d / %02d    ·    %s" % [index, total, title]
	_chapter.text = _location
	if index > 1:
		notify(objective, 3.8)


func _update_clock(night: float) -> void:
	if night < CastleClock.DAY_THRESHOLD:
		time_of_day.text = "ДЕНЬ"
	elif night > 0.88:
		time_of_day.text = "НОЧЬ"
	else:
		time_of_day.text = "СУМЕРКИ"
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
	summary.text = "Время   %s      ·      Рекорд   %s" % [UI.duration(level.elapsed), UI.duration(CastleSave.best_seconds)]
	list.move_child(summary, 2)
	var detail := UI.label(list, Vector2.ZERO, 330, 13, Color("dfd5e0"))
	detail.text = "Побеждено   %d     ·     Парирований   %d
Капель   %d     ·     Смертей   %d" % [level.kills, level.parries, _player.blood_drinks, level.deaths]
	list.move_child(detail, 3)
	UI.action(list, "Menu", "В главное меню", level.main_menu)
	for control in [_chapter, _boss_bar, _hint, _progress, $Top, $Time, $Abilities]:
		control.hide()
	finish.show()
	$Finish/Copy/Restart.grab_focus()
	if CastleSave.settings.motion:
		finish.modulate.a = 0
		finish.create_tween().tween_property(finish, "modulate:a", 1.0, 0.45).set_delay(0.24)
		crown.modulate.a = 0
		crown.create_tween().tween_property(crown, "modulate:a", 1.0, 0.42).set_delay(0.58)


func update_health(current: int, maximum: int) -> void:
	health_bar.max_value = maximum
	health_bar.value = current
	health_label.text = "%d / %d" % [current, maximum]
	health_label.modulate = Color("ff6775") if current <= 25 else Color.WHITE


func track_player(player: Player) -> void:
	_player = player
	player.health_delta.connect(_health_effect)
	player.blood_empowered.connect(func(): notify("Алое сердце   ·   кровь теперь лечит на 5 HP больше", 4))
	player.dash_ability_unlocked.connect(func(): notify("Рывок открыт! Проходите сквозь врагов и лечитесь.", 4))
	blood_bar.max_value = Player.BLOOD_TO_UNLOCK_DASH
	feed_icon.pivot_offset = feed_icon.size * 0.5
	_process(0.0)


func _health_effect(amount: int) -> void:
	var point := _player.get_global_transform_with_canvas().origin - Vector2(50, 93)
	var item := UI.label(self, point, 92, 15, Color("ff7583") if amount < 0 else Color("96f7bf"))
	item.text = "%+d HP" % amount
	var fx := item.create_tween().set_parallel()
	fx.tween_property(item, "position:y", point.y - 27, 0.65)
	fx.tween_property(item, "modulate:a", 0.0, 0.35).set_delay(0.3)
	fx.chain().tween_callback(item.queue_free)


func notify(message: String, duration := 2.4) -> void:
	_notice = message
	_notice_time = duration


func _guidance() -> String:
	var trial = get_parent().trial
	if is_instance_valid(trial):
		_chapter.text = trial.title()
		return trial.hint()
	var boss = get_parent().boss
	_boss_bar.visible = is_instance_valid(boss) and boss.active
	if _boss_bar.visible:
		_boss_bar.max_value = boss.max_health
		_boss_bar.value = boss.health
		_chapter.text = boss.title()
		return boss.hint()
	_chapter.text = _location
	if _notice_time > 0:
		return _notice
	var level := get_parent()
	if _player.position.x > level.exit_area.position.x - 175 and absf(_player.position.y - level.exit_area.position.y) < 125:
		return "Подойдите к трону" if level.next_level.is_empty() else "Идите к двери справа"
	if not CastleSave.settings.hints:
		return ""
	if level.chapter == 3:
		if _player.position.x < 800:
			return "Разбейте щит мага первым ударом меча"
		var lower := _player.position.y > 440
		if lower and _player.position.x > level.exit_area.position.x - 170:
			return "В башню ведут обе двери"
		if (lower and _player.position.x < 1460) or (_player.position.x > 2920 and _player.position.x < 3590):
			return "Присядьте и пройдите под маятником" if _touch else "S или ↓   ·   пройдите под маятником пригнувшись"
	if level.chapter != 1:
		return ""
	var x := _player.position.x
	if x < 225 and level.has_node("Enemies/CellHuntress") and level.get_node("Enemies/CellHuntress").health > 0:
		if _player.position.distance_to(level.get_node("Enemies/CellHuntress").position) <= Player.FEED_RANGE:
			return "Нажмите на каплю справа, чтобы выпить кровь" if _touch else "L или ПКМ  ·  выпейте кровь и восстановите здоровье"
		return "Стрелка вправо  ·  подойдите к охотнице с каплей" if _touch else "D или стрелка вправо  ·  подойдите к охотнице с каплей"
	if x < 525:
		return "Удерживайте прыжок, чтобы подняться выше" if _touch else "D + Пробел  ·  прыгните вперёд и удерживайте для высоты"
	if x < 790:
		return "Бейте мечом до появления капли" if _touch else "K  ·  удар мечом     L  ·  выпейте кровь, когда появится капля"
	if x < 1110:
		return "Отпустите прыжок раньше, чтобы прыгнуть короче"
	return ""


func _process(delta: float) -> void:
	if not is_instance_valid(_player) or finish.visible:
		return
	_notice_time = maxf(0, _notice_time - delta)
	_hint.text = _guidance()
	_hint.visible = not _hint.text.is_empty()
	attack_icon.value = _player.attack_readiness()
	feed_icon.value = 1.0 - _player.feed_cooldown_remaining / Player.FEED_COOLDOWN
	var unlocked := _player.dash_unlocked()
	if _player.blood_drinks >= Player.BLOOD_TO_EMPOWER:
		_progress.text = "Алое сердце   ·   +5 HP за кровь"
	elif unlocked:
		_progress.text = "Алое сердце    %d / %d" % [_player.blood_drinks, Player.BLOOD_TO_EMPOWER]
	else:
		_progress.text = "Рывок    %d / %d капель" % [_player.blood_drinks, Player.BLOOD_TO_UNLOCK_DASH]
	blood_bar.max_value = Player.BLOOD_TO_EMPOWER if unlocked else Player.BLOOD_TO_UNLOCK_DASH
	blood_bar.value = _player.blood_drinks
	dash_icon.value = _player.dash_readiness()
	dash_slot.modulate = Color.WHITE if unlocked else Color(0.78, 0.74, 0.81, 0.8)
	$Abilities/Dash/Key.text = "Shift" if unlocked else "%d / 6" % _player.blood_drinks
	$Abilities/Feed/Key.text = "%.1f с" % _player.feed_cooldown_remaining if _player.feed_cooldown_remaining > 0 else "ПКМ / L"
	var pulse_scale := 1.0
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		pulse_scale = maxf(pulse_scale, enemy.blood_pulse_scale)
	feed_icon.scale = Vector2.ONE * pulse_scale
