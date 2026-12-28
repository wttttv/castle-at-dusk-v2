extends ColorRect

## Shared by the title screen and pause menu. The parent hides its controls
## until the dialog closes so keyboard navigation can't jump behind it.
signal closed

const SkillBook := preload("res://scripts/skill_book.gd")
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
	if _list.has_node("Book"):
		factor = _list.get_node("Book").layout()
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
	var book := SkillBook.new()
	book.name = "Book"
	_list.add_child(book)
	book.configure(hero, close)
	_layout()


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
	var close_skills := _list.has_node("Book") and event.is_action_pressed(&"blood_path")
	if visible and (close_skills or event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")):
		get_viewport().set_input_as_handled()
		close()
