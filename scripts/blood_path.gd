extends RefCounted

## Each entry records one purchase, in order. Rolling back to a checkpoint
## truncates the purchases at the same blood budget as the restored run.
enum { WEAPON, BITE, DASH, PARRY, ARMOR }
const DROPS := 5
const COST := [1, 3, 5]
const NAMES := ["Оружие", "Укус", "Рывок", "Парирование", "Броня"]
const CRITICAL_CHANCE := 0.25
const CRITICAL_DELAY := 8.0
const EVASION_CHANCE := 0.20
const EVASION_DELAY := 10.0
const COUNTER_DELAY := 6.0
const TITLES := [
	["Острый клинок", "Тяжёлый удар", "Критический удар"],
	["Частый укус", "Лечение", "Укус босса"],
	["Быстрый рывок", "Сквозь врагов", "Две формы"],
	["Ближний бой", "Отражение", "Ответный удар"],
	["Защита от ударов", "Защита от солнца", "Уклонение"],
]
const DETAILS := [
	["Каждый удар мечом наносит 22 урона вместо 20.\nЭффект действует и на земле, и в прыжке.",
	"Меч наносит 25 урона вместо 22.\nЧетырёх ударов хватит на врага со 100 ОЗ.",
	"С шансом 25% меч наносит 50 урона вместо 25.\nПосле срабатывания нужно подождать 8 с."],
	["Между укусами проходит 4 с вместо 5 с.\nДля укуса подойдите к врагу с каплей.",
	"Укус обычного врага лечит на 5 ОЗ больше.\nНочью вы вернёте 20 ОЗ, днём — 13 ОЗ.",
	"Укусите босса без щита. На 0,5 с он замрёт.\nУрон равен 1,5 удара мечом. Вы вернёте 15 ОЗ."],
	["Рывок готов через 1,5 с вместо 2,5 с.\nВраг на пути всё ещё остановит вас.",
	"Вы проходите сквозь врагов. Каждый получает\n10 урона и возвращает вам 3 ОЗ.",
	"Клык наносит 20 урона и лечит на 5 ОЗ за цель.\nКрыло даёт второй рывок в течение 0,72 с."],
	["Повернитесь к врагу. Когда ромб станет синим,\nударьте мечом, чтобы отбить атаку и оглушить врага.",
	"Отбейте снаряд мечом перед попаданием.\nОн полетит обратно, но стрелок не оглушится.",
	"После парирования вблизи следующий взмах\nнаносит двойной урон. Перезарядка — 6 с."],
	["Каждый удар врага наносит на 3 урона меньше.\nДаже слабый удар снимает хотя бы 1 ОЗ.",
	"Днём предел здоровья растёт с 85 до 89 ОЗ.\nУкус обычного врага днём лечит ещё на 2 ОЗ.",
	"С шансом 20% вы избежите всего урона от удара.\nПосле уклонения нужно подождать 10 с."],
]
const FANG := "fang"
const WING := "wing"
const ICONS := {
	"": preload("res://assets/game/dusk/ui_dash.png"),
	FANG: preload("res://assets/game/dusk/ui_fang.png"),
	WING: preload("res://assets/game/dusk/ui_wing.png"),
}

var levels := PackedInt32Array([0, 0, 0, 0, 0])
var history: Array[int] = []
var spent := 0


func points(drops: int) -> int:
	return maxi(0, floori(float(drops) / DROPS) - spent)


func price(branch: int) -> int:
	var rank := levels[branch]
	return COST[rank] if rank < COST.size() else 0


func purchase(branch: int, drops: int) -> bool:
	if branch < 0 or branch >= levels.size():
		return false
	var cost := price(branch)
	if not cost or points(drops) < cost:
		return false
	spent += cost
	levels[branch] += 1
	history.append(branch)
	return true


func restore(order: Variant, drops: int) -> void:
	levels.fill(0)
	history = []
	spent = 0
	if not order is Array:
		return
	for entry in order.slice(0, NAMES.size() * COST.size()):
		if not (entry is int or entry is float) or not is_finite(entry) or entry < 0 or entry >= NAMES.size() or floorf(entry) != entry:
			break
		if not purchase(int(entry), drops):
			break


func snapshot(drops: int) -> Array[int]:
	if spent * DROPS <= drops:
		return history.duplicate()
	var saved = get_script().new()
	saved.restore(history, drops)
	return saved.history
