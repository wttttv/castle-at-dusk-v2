extends RefCounted

const GOLD := Color("ffda9d")
const IVORY := Color("fff1d3")
const INK := Color("11101cf2")

const PANEL := preload("res://assets/game/dusk/panel.png")
const CRIMSON := preload("res://assets/game/dusk/ui_crimson.png")
const SLATE := preload("res://assets/game/dusk/ui_slate.png")
const FOCUS := preload("res://assets/game/dusk/ui_focus.png")
const SLOT := preload("res://assets/game/dusk/ui_slot.png")
const RELICS := preload("res://assets/game/dusk/relics.png")


static func plaque(background := INK, rim := Color("936140")) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = rim
	box.set_border_width_all(1)
	box.border_width_bottom = 2
	box.set_content_margin_all(9)
	box.content_margin_left = 16
	box.content_margin_right = 16
	return box


static func frame(texture: Texture2D = PANEL, cut := 19, padding := 19) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = texture
	box.texture_margin_left = cut
	box.texture_margin_right = cut
	box.texture_margin_top = cut
	box.texture_margin_bottom = cut
	box.set_content_margin_all(padding)
	return box


static func button(control: Button, primary := true) -> void:
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	control.add_theme_font_size_override("font_size", 15)
	control.add_theme_constant_override("outline_size", 3)
	control.add_theme_color_override("font_outline_color", Color("160d21"))
	control.custom_minimum_size.y = maxf(control.custom_minimum_size.y, 40)
	for state in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
		control.add_theme_color_override(state, IVORY)
	for kind in ["normal", "hover", "pressed", "hover_pressed"]:
		var bg := frame(CRIMSON if primary else SLATE, 10, 7)
		bg.content_margin_left = 7 if control.text.is_empty() else 14
		bg.content_margin_right = bg.content_margin_left
		if kind == "hover":
			bg.modulate_color = Color(1.34, 1.24, 1.12)
		elif kind != "normal":
			bg.modulate_color = Color(0.76, 0.78, 0.93)
		control.add_theme_stylebox_override(kind, bg)
	control.add_theme_stylebox_override("focus", frame(FOCUS, 10, 0))


static func action(parent: Node, id: String, caption: String, pressed: Callable, primary := false) -> Button:
	var btn := Button.new()
	btn.name = id
	btn.text = caption
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button(btn, primary)
	parent.add_child(btn)
	btn.pressed.connect(pressed)
	return btn


static func duration(seconds: float) -> String:
	var total := roundi(seconds)
	return "%02d:%02d" % [total / 60, total % 60]


static func shards(parent: Node, taken: int) -> void:
	var strip := HBoxContainer.new()
	strip.name = "Shards"
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.add_theme_constant_override("separation", 13)
	parent.add_child(strip)
	for i in 3:
		var gem := TextureRect.new()
		var tile := AtlasTexture.new()
		tile.atlas = RELICS
		tile.region = Rect2(56 * i, 0, 56, 56)
		gem.texture = tile
		gem.custom_minimum_size = Vector2(40, 40)
		gem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gem.self_modulate = Color.WHITE if i < taken else Color("4c455f")
		strip.add_child(gem)


static func label(parent: Node, pos: Vector2, width: float, font_size := 13, tint := GOLD) -> Label:
	var item := Label.new()
	item.position = pos
	item.size.x = width
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", tint)
	item.add_theme_color_override("font_outline_color", Color("100d19"))
	item.add_theme_constant_override("outline_size", 4)
	parent.add_child(item)
	return item
