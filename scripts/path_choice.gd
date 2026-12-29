extends CanvasLayer

## Both doors in a pair award the same fragment. Pausing here also freezes
## the run clock and prevents an enemy from striking behind the portraits.
signal chosen(chapter: int)
const UI := preload("res://scripts/castle_ui.gd")
const Paths := preload("res://scripts/wing_paths.gd")
const Guardian := preload("res://scripts/crown_guardian.gd")
const ORIGINAL := preload("res://assets/game/dusk/wardens.png")
const HIGH := preload("res://assets/game/dusk/tower_wardens.png")
const DETAILS := [
	"Цветущие галереи  ·  шипы", "Часовой механизм  ·  маятники",
	"Ветер  ·  воздушные потоки", "Подъём  ·  колокола и маятники",
	"Подъём  ·  потоки и ловушки", "Крутой подъём  ·  патрули",
]
var fork: int
var _panel := Panel.new()
var _buttons: Array[Button] = []
var _title: Label
var _subtitle: Label
var _back: Button
var _faces: Array[TextureRect] = []
var _captions: Array[Array] = []
var _time := 0.0
var _closed := false


func _ready() -> void:
	layer = 17
	name = "PathChoice"
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color("070619db")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.name = "Panel"
	add_child(_panel)
	_panel.add_theme_stylebox_override("panel", UI.frame())
	_panel.oversampling_with_scale = Control.OVERSAMPLING_WITH_SCALE_ENABLED
	_title = UI.label(_panel, Vector2.ZERO, 0, 23, UI.IVORY)
	_title.text = "Выберите путь"
	_subtitle = UI.label(_panel, Vector2.ZERO, 0, 13)
	_subtitle.text = "Осколок %d из 3   ·   победите одного из хранителей" % (fork - 1)
	for id in CastleSave.FORKS[fork]:
		_card(id)
	_back = UI.action(_panel, "Back", "Назад", _select.bind(0))
	CastleScreen.layout_changed.connect(_layout)
	_layout()
	_buttons.front().grab_focus()


func _card(id: int) -> void:
	var button := UI.action(_panel, "Route%d" % id, "", _select.bind(id))
	_buttons.append(button)
	var atlas := AtlasTexture.new()
	atlas.atlas = ORIGINAL if id < 15 else HIGH
	atlas.region = Rect2(0, id % 3 * 144, 144, 144)
	var frame := TextureRect.new()
	frame.texture = atlas
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.position = Vector2(94, 37)
	frame.size = Vector2(88, 88)
	button.add_child(frame)
	_faces.append(frame)
	# Keep type on the panel's scale so narrow screens rasterize all
	# captions at the same density as the heading and navigation.
	var title := UI.label(_panel, Vector2.ZERO, 276, 18, UI.IVORY)
	var enemy := UI.label(_panel, Vector2.ZERO, 276, 15)
	var detail := UI.label(_panel, Vector2.ZERO, 276, 12, Color("dbd1e4"))
	title.text = Paths.NAMES[id]
	enemy.text = Guardian.NAMES[id - 12]
	detail.text = DETAILS[id - 12]
	_captions.append([title, enemy, detail])


func _layout() -> void:
	var tall := CastleScreen.portrait
	_panel.size = Vector2(322, 526) if tall else Vector2(616, 336)
	var factor := minf(2.12, (CastleScreen.height - 44.0) / _panel.size.y) if tall else 1.0
	_panel.scale = Vector2.ONE * factor
	_panel.position = (CastleScreen.middle() - _panel.size * factor * 0.5).round()
	_title.position = Vector2(0, 19)
	_title.size.x = _panel.size.x
	_subtitle.position = Vector2(0, 51)
	_subtitle.size.x = _panel.size.x
	_subtitle.add_theme_font_size_override("font_size", 11 if tall else 13)
	for i in 2:
		var button := _buttons[i]
		button.size = Vector2(276, 181)
		# The back button is closer geometrically than the other large card.
		# Keep directional focus within the row until the player presses down.
		button.focus_neighbor_left = button.get_path_to(_buttons.front())
		button.focus_neighbor_right = button.get_path_to(_buttons.back())
		button.focus_neighbor_top = button.get_path_to(_buttons.front() if tall else button)
		button.focus_neighbor_bottom = button.get_path_to(_buttons.back() if tall and i == 0 else _back)
		button.position = Vector2(23, 80 + 191 * i) if tall else Vector2(24 + 292 * i, 80)
		for j in 3:
			_captions[i][j].position = button.position + Vector2(0, [13, 127, 150][j])
	_back.focus_neighbor_top = _back.get_path_to(_buttons.back() if tall else _buttons.front())
	_back.focus_neighbor_left = _back.get_path_to(_buttons.front())
	_back.focus_neighbor_right = _back.get_path_to(_buttons.back())
	_back.size = Vector2(152, 40)
	_back.position = Vector2((_panel.size.x - 152) * 0.5, _panel.size.y - 62)


func _process(delta: float) -> void:
	_time += delta
	var x := floori(_time * 7) % 8 if CastleSave.settings.motion else 0
	for face in _faces:
		var sheet := face.texture as AtlasTexture
		if sheet.region.position.x != x * 144:
			sheet.region = Rect2(x * 144, sheet.region.position.y, 144, 144)


func _input(event: InputEvent) -> void:
	if _closed:
		return
	if event.is_action_pressed(&"move_left") or event.is_action_pressed(&"move_right"):
		get_viewport().set_input_as_handled()
		_buttons[1 if event.is_action_pressed(&"move_right") else 0].grab_focus()
	elif event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		_select(0)


func _select(id: int) -> void:
	if _closed:
		return
	_closed = true
	visible = false
	chosen.emit(id)
	queue_free()
