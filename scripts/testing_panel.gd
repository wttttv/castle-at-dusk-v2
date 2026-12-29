extends CanvasLayer

## The panel edits a draft. Leaving it never edits a running hero or save.
## Launching a room creates a separate in-memory session with that loadout.
const UI := preload("res://scripts/castle_ui.gd")
const Run := preload("res://scripts/special_run.gd")
const Blood := Run.Blood
const Trial := preload("res://scripts/altar_trial.gd")
const Guardian := preload("res://scripts/crown_guardian.gd")
const Paths := preload("res://scripts/wing_paths.gd")
const TABS := ["Главы", "Боссы", "Враги", "Печати", "Навыки"]
const TITLES := ["", "Подвал", "Караульное крыло", "Парадная галерея", "Кровельный обход",
		"Тронный зал", "Литейная", "Колокольня", "Акведук", "Лунная часовня",
		"Грозовые крыши", "Алая цитадель"]
const ENEMIES := {"hunter": "Охотник на вампиров", "lance": "Копейщица", "blade": "Рыцарь",
		"mage": "Маг", "wing": "Гаргулья"}
const FACES := {
	"hunter": preload("res://assets/game/dusk/hunter.png"),
	"lance": preload("res://assets/game/dusk/huntress.png"),
	"blade": preload("res://assets/game/dusk/knight.png"),
	"mage": preload("res://assets/game/dusk/magus.png"),
	"wing": preload("res://assets/game/dusk/gargoyle.png"),
}
const TASKS := {"duel": "Стража", "cores": "Ядра", "high": "Уступы", "valves": "Затворы", "mirrors": "Зеркала"}
const RANKS := ["—", "I", "II", "III"]
const GAP := 6
const INSET := 21
const TOP := 109
var _panel := Panel.new()
var _title: Label
var _note: Label
var _back: Button
var _apply: Button
var _status: Label
var _god: Button
var _grid := Control.new()
var _tab_buttons: Array[Button] = []
var _page := 0
var _width := 0
var _tall := false
var _draft := Run.new()
var _skills := Blood.new()
var _level: Node
var _focus: Control
var _paused_before := false
var _busy := false


static func shortcut(event: InputEvent) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and (
		event.keycode == KEY_F2 or event.physical_keycode == KEY_F2)


static func open(parent: Node, room: Node = null) -> void:
	if parent.has_node("TestingPanel"):
		return
	var menu = load("res://scripts/testing_panel.gd").new()
	menu.name = "TestingPanel"
	menu._level = room
	parent.add_child(menu)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 24
	_paused_before = get_tree().paused
	get_tree().paused = true
	_focus = get_viewport().gui_get_focus_owner()
	if _level:
		_draft.drops = _level.player.blood_drinks
		_draft.form = _level.player.preferred_form
		_skills.restore(_level.player.skills.history, _draft.drops)
		var prev = _level.session
		if prev:
			_draft.invulnerable = prev.invulnerable
			_page = prev.kind - 1
	var dim := ColorRect.new()
	dim.color = Color("050513ef")
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_panel)
	_panel.name = "Panel"
	_panel.oversampling_with_scale = Control.OVERSAMPLING_WITH_SCALE_ENABLED
	_panel.add_theme_stylebox_override("panel", UI.frame())
	_title = UI.label(_panel, Vector2(INSET, 14), 285, 19, UI.IVORY)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_title.text = "Панель тестирования"
	_note = UI.label(_panel, Vector2(INSET, 41), 300, 12)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_note.text = "Поход и рекорды не изменятся"
	_back = _button(_panel, "Back", "Закрыть", close)
	if _level and _level.session and not _level.finished:
		_apply = _button(_panel, "Apply", "Применить", _apply_to_test, true)
	for label in [_title, _note]:
		label.oversampling_with_scale = Control.OVERSAMPLING_WITH_SCALE_ENABLED
		label.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for i in TABS.size():
		_tab_buttons.append(_button(_panel, "Tab%d" % i, TABS[i], _choose.bind(i)))
	_grid.name = "Grid"
	_panel.add_child(_grid)
	_status = UI.label(_panel, Vector2.ZERO, 210, 12, UI.IVORY)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_god = _button(_panel, "God", "", _toggle)
	CastleScreen.layout_changed.connect(_layout)
	_layout()


func _button(parent: Node, key: String, caption: String, action: Callable, selected := false) -> Button:
	var btn := UI.action(parent, key, caption, action, selected)
	_style(btn, selected)
	return btn


func _style(btn: Button, marked: bool) -> void:
	UI.button(btn, marked)
	btn.custom_minimum_size.y = 28
	btn.add_theme_font_size_override("font_size", 13)
	for key in ["normal", "pressed", "hover", "hover_pressed"]:
		var box := btn.get_theme_stylebox(key)
		box.content_margin_top = 3
		box.content_margin_bottom = 3
		box.content_margin_left = 6
		box.content_margin_right = 6


func _layout() -> void:
	_tall = CastleScreen.portrait
	_panel.size = Vector2(424, 563) if _tall else Vector2(704, 394)
	var zoom := minf(1.75, (CastleScreen.height - 22.0) / _panel.size.y) if _tall else 1.0
	_panel.scale = Vector2.ONE * zoom
	_panel.position = (CastleScreen.middle() - _panel.size * zoom * 0.5).round()
	_width = int(_panel.size.x) - INSET * 2
	_back.position = Vector2(_panel.size.x - INSET - 91, 20)
	_back.size = Vector2(91, 34)
	if _apply:
		_apply.size = Vector2(95, 34)
		_apply.position = _back.position - Vector2(102, 0)
		_title.add_theme_font_size_override("font_size", 16 if _tall else 19)
		_title.position.y = 18 if _tall else 14
	for i in _tab_buttons.size():
		var tab := _tab_buttons[i]
		var stride := (_width + GAP) / 5.0
		tab.position = Vector2(INSET + roundf(stride * i), 65)
		tab.size = Vector2(roundf(stride) - GAP, 35)
	_grid.position = Vector2(INSET, TOP)
	_grid.size = Vector2(_width, _panel.size.y - TOP - 61)
	_god.position = _panel.size - Vector2(INSET + 162, 52)
	_god.size = Vector2(162, 34)
	_status.position = Vector2(INSET, _god.position.y + 8)
	_choose(_page)


func _choose(page: int) -> void:
	_page = page
	for i in _tab_buttons.size():
		_style(_tab_buttons[i], i == page)
	for old in _grid.get_children():
		_grid.remove_child(old)
		old.queue_free()
	match _page:
		0: _chapters()
		1: _bosses()
		2: _enemies()
		3: _trials()
		4: _loadout()
	_refresh()
	_tab_buttons[page].grab_focus()


func _cell(index: int, columns: int, rows: int, key: String, title: String, action: Callable, selected := false) -> Button:
	var stride := (_grid.size + Vector2.ONE * GAP) / Vector2(columns, rows)
	var btn := _button(_grid, key, title, action, selected)
	btn.position = (stride * Vector2(index % columns, floorf(float(index) / columns))).round()
	btn.size = stride.floor() - Vector2.ONE * GAP
	return btn


func _chapters() -> void:
	var j := 0
	for id in CastleSave.ROUTE:
		var ids := [id]
		if id in [12, 13, 14]:
			ids.append(id + 3)
		for chapter in ids:
			var title: String = TITLES[chapter] if chapter < 12 else Paths.NAMES[chapter]
			var prefix := "%02d" % CastleSave.ordinal(chapter)
			if ids.size() > 1:
				prefix += "А" if id == chapter else "Б"
			_cell(j, 2 if _tall else 3, 9 if _tall else 6, "Level%d" % chapter,
				prefix + "   " + title, _launch.bind(Run.Kind.CHAPTER, chapter))
			j += 1


func _bosses() -> void:
	var j := 0
	for chapter in Run.ORDER:
		var caption: String = "Капитан караула" if chapter == 2 else "Регент" if chapter == 5 else Guardian.NAMES[chapter - 12]
		for part in (3 if chapter == 5 else 1):
			var text: String = caption + ("   ·   " + RANKS[part + 1] if chapter == 5 else "")
			var cell := _cell(j, 2, 5, "Duel%d_%d" % [chapter, part], text, _launch.bind(Run.Kind.DUEL, chapter, part))
			if chapter == 2:
				_badge(cell, preload("res://assets/game/dusk/captain.png"), Rect2(27, 0, 74, 74))
			elif chapter == 5:
				_badge(cell, preload("res://assets/game/dusk/sovereign.png"), Rect2(24, 0, 112, 112))
			else:
				var art := preload("res://assets/game/dusk/wardens.png") if chapter < 15 else preload("res://assets/game/dusk/tower_wardens.png")
				_badge(cell, art, Rect2(0, 144 * (chapter % 3), 144, 144))
			j += 1


func _enemies() -> void:
	for i in ENEMIES.size():
		var id: String = ENEMIES.keys()[i]
		var cell := _cell(i, 1 if _tall else 2, 5 if _tall else 3, id, ENEMIES[id], _launch.bind(Run.Kind.ENEMY, 6, 0, id))
		_badge(cell, FACES[id], Rect2(0, 0, 96, 96) if id == "wing" else Rect2(24, 0, 80, 80))


func _badge(cell: Button, image: Texture2D, area: Rect2) -> void:
	var atlas := AtlasTexture.new()
	atlas.atlas = image
	atlas.region = area
	cell.icon = atlas
	cell.expand_icon = true
	cell.add_theme_constant_override("icon_max_width", 34 if _tall and _page == 1 else 60)
	cell.add_theme_constant_override("h_separation", 3)


func _trials() -> void:
	var i := 0
	for chapter in Trial.PATTERNS:
		for phase in Trial.PATTERNS[chapter].size():
			var task: String = Trial.PATTERNS[chapter][phase][0]
			var kind: String = TASKS[task]
			if task == "high" and chapter in [7, 9]:
				kind = "Колокола" if chapter == 7 else "Зеркала"
			var title := "%s %d   ·   %s" % [Trial.NAMES[chapter - 6], phase + 1, kind]
			_cell(i, 2 if _tall else 3, 9 if _tall else 6, "Seal%d_%d" % [chapter, phase], title,
					_launch.bind(Run.Kind.SEAL, chapter, phase))
			i += 1


func _loadout() -> void:
	var stride := (_grid.size.y + GAP) / (7.0 if _tall else 6.0)
	var label_width := 112 if _tall else 153
	for branch in Blood.NAMES.size():
		var y := roundf(stride * branch)
		var heading := UI.label(_grid, Vector2(0, y + roundf(stride * 0.5) - 13), label_width, 13)
		heading.text = Blood.NAMES[branch]
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var cell_width := (_width + GAP - label_width) / 4.0
		for rank in 4:
			var button := _button(_grid, "Skill%d_%d" % [branch, rank], RANKS[rank], _rank.bind(branch, rank))
			button.position = Vector2(label_width + roundf(rank * cell_width), y)
			button.size = Vector2(floorf(cell_width) - GAP, floorf(stride) - GAP)
	var cols := 2 if _tall else 4
	var rows := 7 if _tall else 6
	_cell(5 * cols, cols, rows, "All", "Всё III", _all.bind(3))
	_cell(5 * cols + 1, cols, rows, "Clear", "Сбросить", _all.bind(0))
	_cell(5 * cols + 2, cols, rows, "Blood", "+5 капель", _grant)
	_cell(5 * cols + 3, cols, rows, "Form", "", _switch_form)


func _rank(branch: int, rank: int) -> void:
	var levels := _skills.levels.duplicate()
	levels[branch] = rank
	_set_ranks(levels)


func _all(rank: int) -> void:
	var levels := _skills.levels.duplicate()
	levels.fill(rank)
	_draft.drops = 0
	_set_ranks(levels)


func _set_ranks(levels: PackedInt32Array) -> void:
	var order: Array[int] = []
	for branch in levels.size():
		for n in levels[branch]:
			order.append(branch)
	var spare := _draft.drops - _skills.spent * Blood.DROPS
	_skills.restore(order, 999)
	_draft.drops = _skills.spent * Blood.DROPS + maxi(0, spare)
	_refresh()


func _grant() -> void:
	_draft.drops = mini(_draft.drops + Blood.DROPS, 999)
	_refresh()


func _switch_form() -> void:
	_draft.form = Blood.WING if _draft.form == Blood.FANG else Blood.FANG
	if _skills.levels[Blood.DASH] < 3:
		_rank(Blood.DASH, 3)
	_refresh()


func _toggle() -> void:
	_draft.invulnerable = not _draft.invulnerable
	_refresh()


func _refresh() -> void:
	_god.text = "Бессмертие  ВКЛ" if _draft.invulnerable else "Бессмертие  ВЫКЛ"
	_style(_god, _draft.invulnerable)
	_status.text = "Капли %d    ·    Свободно очков %d" % [_draft.drops, _skills.points(_draft.drops)]
	if _apply:
		_note.text = "Применить в текущем тесте"
	else:
		_note.text = "Выберите навыки, затем бой или главу" if _page == 4 else "Поход и рекорды не изменятся"
	if _page != 4:
		return
	for branch in Blood.NAMES.size():
		for rank in 4:
			_style(_grid.get_node("Skill%d_%d" % [branch, rank]), rank == _skills.levels[branch])
	var form := _grid.get_node("Form") as Button
	form.text = "Рывок III   ·   " + ("Крыло" if _draft.form == Blood.WING else "Клык")


func _apply_to_test() -> void:
	if not _apply or _busy or not _level.session or _level.session.race():
		return
	var session = _level.session
	session.drops = _draft.drops
	session.loadout = _skills.history.duplicate()
	session.invulnerable = _draft.invulnerable
	session.form = _draft.form
	_level.player.apply_training(session)
	close()


func _launch(mode: Run.Kind, id: int, step := 0, foe := "") -> void:
	if _busy:
		return
	_busy = true
	_draft.kind = mode
	_draft.chapter = id
	_draft.wave = step
	_draft.phase = step + 1
	_draft.enemy = foe
	_draft.loadout = _skills.history.duplicate()
	if _level and not _level.session and not _level.finished:
		CastleSave.checkpoint(_level)
		get_node("/root/GameAnalytics").finish_attempt("menu")
	var tree := get_tree()
	var result := _draft.enter(tree)
	if result == OK:
		tree.paused = false
	else:
		_busy = false
		_note.text = "Не удалось открыть выбранное испытание"


func close() -> void:
	if _busy:
		return
	_busy = true
	get_tree().paused = _paused_before
	if is_instance_valid(_focus) and _focus.is_visible_in_tree():
		_focus.grab_focus()
	queue_free()


func _input(event: InputEvent) -> void:
	if shortcut(event) or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		close()
