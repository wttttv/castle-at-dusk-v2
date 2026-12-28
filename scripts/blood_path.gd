extends RefCounted

## A completed bite grants one drop. Thresholds never consume drops.
const THIRST := 3
const DASH := 6
const CHOICE := 9
const HEART := 12
const EDGE := 18
const ARMOR := 24

const FANG := "fang"
const WING := "wing"
const ICONS := {
	"": preload("res://assets/game/dusk/ui_dash.png"),
	FANG: preload("res://assets/game/dusk/ui_fang.png"),
	WING: preload("res://assets/game/dusk/ui_wing.png"),
}
const NAMES := {THIRST: "Жажда", DASH: "Рывок", CHOICE: "Техника", HEART: "Сердце", EDGE: "Клинок", ARMOR: "Броня"}
const BENEFITS := {
	THIRST: "Укус готов на 1 с раньше",
	DASH: "Рывок сквозь врагов",
	CHOICE: "Две техники рывка на выбор",
	HEART: "Укус лечит ещё на 5 ОЗ",
	EDGE: "Урон меча +2",
	ARMOR: "Входящий урон −2, кроме падений",
}


static func next_goal(drops: int) -> int:
	for threshold: int in NAMES:
		if drops < threshold:
			return threshold
	return 0


static func form_name(form: String) -> String:
	return "Крыло" if form == WING else "Клык"
