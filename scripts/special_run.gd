extends RefCounted

## A separate, in-memory run. Only these scene instances receive it. Going
## home drops the reference, so Continue still loads the regular save.
enum Kind { RUSH, CHAPTER, DUEL, ENEMY, SEAL }
const Blood := preload("res://scripts/blood_path.gd")
const ORDER := [2, 12, 15, 13, 16, 14, 17, 5]
const START := [Blood.WEAPON, Blood.WEAPON, Blood.DASH, Blood.DASH, Blood.PARRY, Blood.PARRY]
const PENALTY := 5.0
const BLOOD := 60
var kind := Kind.CHAPTER
var chapter := 1
var index := 0
var phase := 1
var wave := 0
var enemy := "hunter"
var loadout: Array = []
var drops := 0
var form := Blood.FANG
var invulnerable := false
var lessons: Array[int] = []


func race() -> bool:
	return kind == Kind.RUSH


func duel() -> bool:
	return kind in [Kind.RUSH, Kind.DUEL]


func again(tree: SceneTree) -> Error:
	index = 0
	lessons.clear()
	return enter(tree)


func enter(tree: SceneTree, previous: Node = null, retry := false) -> Error:
	var book := tree.root.get_node("CastleSave")
	if race() and (book.best_seconds <= 0 or index < 0 or index >= ORDER.size()):
		return ERR_UNAUTHORIZED
	if duel() and not race() and chapter not in ORDER:
		return ERR_INVALID_PARAMETER
	var id: int = ORDER[index] if race() else chapter
	var path: String = book.level_path(id)
	if path.is_empty():
		return ERR_INVALID_PARAMETER
	var packed := load(path) as PackedScene
	if not packed:
		return ERR_CANT_OPEN
	var stage := packed.instantiate()
	stage.session = self
	stage._entry_attempt_source = "race" if race() else "test"
	stage._entry_health = 100
	stage._entry_blood_drinks = BLOOD + 3 * index if race() else drops
	stage._entry_skills = START.duplicate() if race() else loadout.duplicate()
	var hero := stage.get_node("Vampire")
	hero.training_guard = invulnerable and not race()
	hero.preferred_form = Blood.FANG if race() else form
	if previous:
		stage._entry_skills = previous.player.skills.history.duplicate()
		hero.preferred_form = previous.player.preferred_form
		stage.elapsed = previous.elapsed + (PENALTY if race() and retry else 0.0)
		stage.kills = previous.kills
		stage.deaths = previous.deaths
		stage.parries = previous.parries
	if duel() or kind == Kind.SEAL:
		var anchor := stage.get_node_or_null("CheckpointAnchor")
		if not anchor or (kind == Kind.SEAL and id not in stage.Trial.PATTERNS):
			stage.free()
			return ERR_INVALID_PARAMETER
		stage._checkpoint_blood = stage._entry_blood_drinks
		stage._saved_point = book.Point.ALTAR
		hero.position = anchor.position
		if id == 5:
			stage._saved_phase = 1 if race() else clampi(phase, 1, 3)
			hero.position.x = 1656
		elif id >= 12:
			stage._saved_point = book.Point.GUARDIAN
		elif kind == Kind.SEAL:
			stage._saved_wave = clampi(wave, 0, stage.Trial.PATTERNS[id].size() - 1)
	if kind == Kind.ENEMY:
		if id != 6 or enemy not in stage.Trial.GUARDS:
			stage.free()
			return ERR_INVALID_PARAMETER
		var hall := stage.get_node("Enemies")
		for actor in hall.get_children():
			actor.free()
		var target = stage.Trial.GUARDS[enemy].instantiate()
		target.name = "Opponent"
		target.position = Vector2(382, 360)
		hall.add_child(target)
		hero.position = Vector2(154, 360)
	var result := tree.change_scene_to_node(stage)
	if result != OK:
		stage.free()
	return result
