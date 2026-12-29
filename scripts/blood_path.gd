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
const DETAILS := [
	["Урон меча +2", "Ещё +3 к урону меча", "25% на урон ×2 · раз в 8 с"],
	["Перезарядка укуса −1 с", "Укус восстанавливает ещё 5 ОЗ", "Укус босса · урон меча ×1,5 и +15 ОЗ"],
	["Перезарядка с 2,5 до 1,5 с", "Сквозь врагов · 10 урона и +3 ОЗ", "Выбор между Клыком и Крылом"],
	["Парируйте удары вблизи", "Возвращайте снаряды мечом", "Следующий взмах ×2 · раз в 6 с"],
	["Входящий урон −3", "Днём предел 89 ОЗ, укус +10 ОЗ", "Уклонение 20% · раз в 10 с"],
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
