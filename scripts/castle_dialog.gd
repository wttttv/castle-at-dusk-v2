extends ColorRect

## Shared by the title screen and pause menu. The parent hides its controls
## until the dialog closes so keyboard navigation can't jump behind it.
signal closed

const Blood := preload("res://scripts/blood_path.gd")
const UI := preload("res://scripts/castle_ui.gd")
const NAMES := {
	"music": "Музыка", "effects": "Звуки боя и шагов",
	"motion": "Движение фона и частиц", "hints": "Подсказки по управлению",
}
@onready var _list := VBoxContainer.new()


func _ready() -> void:
	name = "Dialog"
	color = Color("060613ce")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.frame())
	center.add_child(card)
	_list.custom_minimum_size.x = 354
	_list.add_theme_constant_override("separation", 9)
	card.add_child(_list)
	CastleScreen.layout_changed.connect(_layout)
	_layout()


func _layout() -> void:
	oversampling_with_scale = OVERSAMPLING_WITH_SCALE_ENABLED
	var factor := 1.82 if CastleScreen.portrait else 1.0
	pivot_offset = CastleScreen.middle()
	scale = Vector2.ONE * factor


func options() -> void:
	UI.label(_list, Vector2.ZERO, 330, 21, UI.IVORY).text = "Настройки"
	for key in NAMES:
		var action := UI.action(_list, key, NAMES[key], _toggle.bind(key))
		action.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var state := UI.label(action, Vector2.ZERO, 53, 14)
		state.name = "State"
		state.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 12)
		_display(key)
	UI.action(_list, "Back", "Готово", close, true)
	_list.get_node("music").grab_focus()


func _display(key: String) -> void:
	var enabled: bool = CastleSave.settings[key]
	var action := _list.get_node(key) as Button
	action.text = NAMES[key]
	var state := action.get_node("State") as Label
	state.text = "Вкл" if enabled else "Выкл"
	state.modulate = Color.WHITE if enabled else Color("b0a7ba")


func _toggle(key: String) -> void:
	CastleSave.set_option(key, not CastleSave.settings[key])
	_display(key)


func blood_path(hero: Node) -> void:
	var total: int = hero.blood_drinks
	var available := total >= Blood.CHOICE
	_list.add_theme_constant_override("separation", 6)
	var title := HBoxContainer.new()
	title.alignment = BoxContainer.ALIGNMENT_CENTER
	_list.add_child(title)
	var drop := TextureRect.new()
	drop.texture = preload("res://assets/game/dusk/ui_drop.png")
	drop.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	title.add_child(drop)
	UI.label(title, Vector2.ZERO, 0, 20, UI.IVORY).text = "Сила крови   ·   %d" % total
	UI.label(_list, Vector2.ZERO, 0, 13).text = "Каждый завершённый укус даёт каплю"
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 5)
	_list.add_child(grid)
	for n: int in Blood.NAMES:
		var tint := UI.IVORY if total >= n else Color("afa4be")
		var mark := UI.label(grid, Vector2.ZERO, 0, 13, UI.GOLD if total >= n else tint)
		mark.text = str(n)
		mark.custom_minimum_size.x = 24
		mark.add_theme_stylebox_override("normal", UI.frame(UI.CRIMSON if total >= n else UI.SLATE, 7, 0))
		var skill := UI.label(grid, Vector2.ZERO, 0, 13, tint)
		skill.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		skill.text = Blood.NAMES[n]
		var perk := UI.label(grid, Vector2.ZERO, 0, 13, tint)
		perk.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		perk.text = Blood.BENEFITS[n]
	var label := UI.label(_list, Vector2.ZERO, 0, 14)
	label.name = "Equipped"
	var forms := HBoxContainer.new()
	forms.name = "Forms"
	forms.add_theme_constant_override("separation", 10)
	_list.add_child(forms)
	for form in [Blood.FANG, Blood.WING]:
		var tile := VBoxContainer.new()
		tile.size_flags_horizontal = SIZE_EXPAND_FILL
		forms.add_child(tile)
		var btn := UI.action(tile, form, Blood.form_name(form), _equip.bind(hero, form))
		btn.icon = Blood.ICONS[form]
		btn.disabled = not available
		btn.add_theme_stylebox_override("disabled", UI.frame(UI.SLATE, 10, 7))
		btn.add_theme_color_override("font_disabled_color", Color("b4a9bd"))
		var detail := UI.label(tile, Vector2.ZERO, 0, 12, Color("ddd3e5"))
		detail.text = "20 урона за рывок\n+5 ОЗ за цель" if form == Blood.FANG else "Ещё один рывок\nв течение 0,72 с"
	var back := UI.action(_list, "Back", "Готово", close, not available)
	_refresh_forms(hero)
	if available:
		forms.find_child(hero.dash_form(), true, false).grab_focus()
	else:
		back.grab_focus()


func _equip(hero: Node, form: String) -> void:
	if hero.choose_form(form):
		CastleSave.checkpoint(hero.get_parent())
		_refresh_forms(hero)


func _refresh_forms(hero: Node) -> void:
	var current: String = hero.dash_form()
	_list.get_node("Equipped").text = "Выбор с 9 капель" if current.is_empty() else "Техника рывка   ·   " + Blood.form_name(current)
	for form in [Blood.FANG, Blood.WING]:
		var btn := _list.get_node("Forms").find_child(form, true, false) as Button
		UI.button(btn, form == current)


func confirm(title: String, prompt: String, caption: String, confirm_action: Callable) -> void:
	UI.label(_list, Vector2.ZERO, 330, 20, UI.IVORY).text = title
	UI.label(_list, Vector2.ZERO, 330, 14).text = prompt
	UI.action(_list, "Accept", caption, confirm_action, true)
	UI.action(_list, "Cancel", "Отмена", close).grab_focus()


func close() -> void:
	hide()
	closed.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	var close_skills := _list.has_node("Forms") and event.is_action_pressed(&"blood_path")
	if visible and (close_skills or event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")):
		get_viewport().set_input_as_handled()
		close()
