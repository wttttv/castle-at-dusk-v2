extends Control

## Keep keyboard focus on the same skill through a purchase or rotation.
const UI := preload("res://scripts/castle_ui.gd")
const Blood := preload("res://scripts/blood_path.gd")
const ICONS := [
	preload("res://assets/game/dusk/ui_sword.png"),
	preload("res://assets/game/dusk/ui_drop.png"),
	preload("res://assets/game/dusk/ui_dash.png"),
	preload("res://assets/game/dusk/ui_parry.png"),
	preload("res://assets/game/dusk/ui_armor.png"),
]
const NUMBERS := ["I", "II", "III"]
const PAGE_WIDTH := 394
const MINT := Color("a1e7c2")
const MUTED := Color("b9aaca")

var _hero: Node
var _branch := Blood.WEAPON
var _exchange: Label
var _points: Label
var _drops: Label
var _tabs: Array[Button] = []
var _rows: Array[Panel] = []
var _buy: Button
var _back: Button
var _fang: Button
var _wing: Button
var _tip: Label
var _detail := Control.new()


func configure(hero: Node, back: Callable) -> void:
	_hero = hero
	var title := UI.label(self, Vector2(6, 1), 182, 22, UI.IVORY)
	title.text = "Сила крови"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_exchange = UI.label(self, Vector2.ZERO, 182, 13, MUTED)
	_exchange.text = "5 капель дают 1 очко"
	_points = UI.label(self, Vector2.ZERO, 197, 18)
	_drops = UI.label(self, Vector2.ZERO, 197, 13, MUTED)
	for i in Blood.NAMES.size():
		var tab := UI.action(self, "Branch%d" % i, Blood.NAMES[i], _select.bind(i))
		tab.icon = ICONS[i]
		tab.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tab.add_theme_constant_override("h_separation", 10)
		tab.focus_entered.connect(_select.bind(i))
		tab.draw.connect(_draw_rank.bind(i))
		_tabs.append(tab)
	add_child(_detail)
	_detail.size = Vector2(PAGE_WIDTH, 265)
	for i in 3:
		var row := Panel.new()
		_detail.add_child(row)
		row.position.y = i * 72
		row.size = Vector2(PAGE_WIDTH, 68)
		var heading := UI.label(row, Vector2(13, 5), 260, 14)
		heading.name = "Tier"
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var cost := UI.label(row, Vector2(PAGE_WIDTH - 114, 5), 100, 13)
		cost.name = "Cost"
		cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var effect := UI.label(row, Vector2(13, 25), PAGE_WIDTH - 26, 13, UI.IVORY)
		effect.name = "Effect"
		effect.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_rows.append(row)
	_buy = UI.action(_detail, "Buy", "", _purchase, true)
	_buy.add_theme_stylebox_override("disabled", UI.frame(UI.SLATE, 10, 7))
	_buy.add_theme_color_override("font_disabled_color", MUTED)
	_buy.position = Vector2(0, 218)
	_buy.size = Vector2(PAGE_WIDTH, 44)
	_fang = UI.action(_detail, "Fang", "Клык", _equip.bind(Blood.FANG))
	_wing = UI.action(_detail, "Wing", "Крыло", _equip.bind(Blood.WING))
	_fang.icon = Blood.ICONS[Blood.FANG]
	_wing.icon = Blood.ICONS[Blood.WING]
	_fang.position = _buy.position
	_wing.position = Vector2(201, 218)
	_fang.size = Vector2(193, 44)
	_wing.size = _fang.size
	_tip = UI.label(self, Vector2.ZERO, PAGE_WIDTH, 13, MUTED)
	_back = UI.action(self, "Back", "Готово", back)
	_select(0)
	_tabs[0].grab_focus()


func layout() -> float:
	var tall := CastleScreen.portrait
	custom_minimum_size = Vector2(PAGE_WIDTH, 663) if tall else Vector2(620, 350)
	var width := custom_minimum_size.x
	_exchange.position = Vector2(5, 28) if tall else Vector2(222, 23)
	_exchange.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if tall else HORIZONTAL_ALIGNMENT_CENTER
	_points.position = Vector2(width - 198, 0)
	_drops.position = Vector2(width - 198, 25)
	for i in _tabs.size():
		_tabs[i].position = Vector2(0, 57 + (49 if tall else 50) * i)
		_tabs[i].size = Vector2(PAGE_WIDTH if tall else 211, 45)
	_detail.position = Vector2(0, 310) if tall else Vector2(226, 57)
	_tip.position = Vector2(_detail.position.x, _detail.position.y + 271)
	_back.position = Vector2(0, custom_minimum_size.y - 42)
	_back.size = Vector2(_tabs[0].size.x, 42)
	queue_redraw()
	return minf(1.76, (CastleScreen.height - 30.0) / 701.0) if tall else 1.0


func _draw() -> void:
	var w := custom_minimum_size.x
	draw_rect(Rect2(3, 48, w - 6, 1), Color("926247"))
	for i in Blood.DROPS:
		var x := 268 + i * 19
		if w > 500:
			draw_rect(Rect2(x, 11, 15, 5), Color("f45369") if i < _hero.blood_drinks % Blood.DROPS else Color("4a3552"))


func _draw_rank(i: int) -> void:
	var tab := _tabs[i]
	for gem in 3:
		var at := Vector2(tab.size.x - 42 + gem * 11, 22)
		var full: bool = _hero.rank(i) > gem
		tab.draw_colored_polygon(PackedVector2Array([at + Vector2.UP * 5, at + Vector2.RIGHT * 4,
				at + Vector2.DOWN * 5, at + Vector2.LEFT * 4]), UI.GOLD if full else Color("100f22"))
		if full:
			tab.draw_rect(Rect2(at - Vector2(1, 3), Vector2(2, 3)), Color.WHITE)


func _select(branch: int) -> void:
	_branch = branch
	var rank: int = _hero.rank(branch)
	var drops: int = _hero.blood_drinks
	var available: int = _hero.skills.points(drops)
	var cost: int = _hero.skills.price(branch)
	_points.text = "Очки навыков   %d" % available
	_drops.text = "Капли   %d / %d   ·   всего %d" % [drops % Blood.DROPS, Blood.DROPS, drops]
	for i in _tabs.size():
		var tab := _tabs[i]
		UI.button(tab, branch == i)
		tab.add_theme_font_size_override("font_size", 14)
		tab.queue_redraw()
	for i in _rows.size():
		var row := _rows[i]
		var accent := MINT if i < rank else UI.GOLD if i == rank else MUTED
		row.add_theme_stylebox_override("panel", UI.plaque(Color("161427"), Color("926247") if i == rank else Color("41334c")))
		row.get_node("Tier").text = NUMBERS[i] + "    " + Blood.TITLES[branch][i]
		row.get_node("Cost").text = "Изучено" if i < rank else _price(Blood.COST[i])
		row.get_node("Effect").text = _effect(branch, i)
		for item in ["Tier", "Cost"]:
			row.get_node(item).add_theme_color_override("font_color", accent)
	var forms := rank == 3 and branch == Blood.DASH
	_fang.visible = forms
	_wing.visible = forms
	_buy.visible = not forms
	_buy.disabled = cost == 0 or available < cost
	_buy.focus_mode = Control.FOCUS_NONE if _buy.disabled else Control.FOCUS_ALL
	if not cost:
		_buy.text = "Ветка изучена"
	elif _buy.disabled:
		var missing := cost - available
		var deficit := missing * Blood.DROPS - drops % Blood.DROPS
		_buy.text = "Нужно ещё %s   ·   %s" % [_price(missing), _drop_count(deficit)]
	else:
		_buy.text = "Изучить %s   ·   %s" % [NUMBERS[rank], _price(cost)]
	_tip.text = [
		"Критический и ответный удары не складываются.",
		"Если вас ударят во время укуса, лечение прервётся.",
		"Улучшения сохраняют дальность рывка.",
		"Промах и удар в щит тоже тратят усиление.",
		"Броня не защищает от падения в пропасть.",
	][branch]
	if forms:
		UI.button(_fang, _hero.dash_form() == Blood.FANG)
		UI.button(_wing, _hero.dash_form() == Blood.WING)
		_tip.text = "Выбран Клык. Форму можно сменить бесплатно." if _hero.dash_form() == Blood.FANG else "Крыло сохраняет урон и лечение второй ступени."
	elif rank == 3:
		var delay: float = _hero.talent_cooldowns.get(branch, _hero.feed_cooldown_remaining)
		if delay > 0:
			_tip.text = "Восстановление   %.1f с" % delay
		elif branch == Blood.PARRY and _hero._riposte:
			_tip.text = "Следующий удар мечом нанесёт двойной урон"
	for tab in _tabs:
		tab.focus_neighbor_right = tab.get_path_to(_fang if forms else _back if _buy.disabled else _buy)
	for button in [_buy, _fang]:
		button.focus_neighbor_left = button.get_path_to(_tabs[branch])
		button.focus_neighbor_bottom = button.get_path_to(_back)
	_wing.focus_neighbor_bottom = _wing.get_path_to(_back)
	queue_redraw()


func _effect(branch: int, tier: int) -> String:
	# Quote the same rounded values the hero will use after learning this rank.
	var text: String = Blood.DETAILS[branch][tier]
	if branch == Blood.BITE:
		if tier == 1:
			var armor: int = _hero.rank(Blood.ARMOR)
			return text % [_hero.bite_healing(false, 2, armor), _hero.bite_healing(true, 2, armor)]
		if tier == 2:
			return text % _hero.boss_bite_damage()
	if branch == Blood.ARMOR and tier == 1:
		var bite: int = _hero.rank(Blood.BITE)
		return text % [_hero.bite_healing(true, bite, 2), _hero.bite_healing(true, bite, 1)]
	return text


func _drop_count(n: int) -> String:
	if n % 10 == 1 and n % 100 != 11:
		return "%d капля" % n
	if n % 10 in [2, 3, 4] and n % 100 not in [12, 13, 14]:
		return "%d капли" % n
	return "%d капель" % n


func _price(amount: int) -> String:
	if amount == 1:
		return "1 очко"
	return "%d очков" % amount if amount > 4 else "%d очка" % amount


func _purchase() -> void:
	if _hero.buy_skill(_branch):
		CastleAudio.play_purchase(_hero.rank(_branch))
		_select(_branch)
		if _fang.visible:
			_fang.grab_focus()
		elif _buy.disabled:
			_tabs[_branch].grab_focus()


func _equip(form: String) -> void:
	if _hero.choose_form(form):
		CastleSave.checkpoint(_hero.get_parent())
		_select(_branch)
