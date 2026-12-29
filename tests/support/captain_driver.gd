extends RefCounted

const Blood := preload("res://scripts/blood_path.gd")


static func drive(captain: Node, hero: Node) -> void:
	var distance: float = captain.position.x - hero.position.x
	# Leave room to land beside the captain after vaulting his shield.
	if not hero.is_on_floor() and absf(distance) < 33:
		_walk(-int(signf(distance)))
	else:
		_walk(int(signf(distance)) if absf(distance) > 40 or hero._facing * distance < -4 else 0)
	var counter: bool = captain._telegraph and captain._elapsed >= captain._strike_time - 0.075
	var can_counter: bool = hero.rank(Blood.PARRY) >= 1
	var leap: bool = captain._telegraph and captain._elapsed >= captain._strike_time - 0.23
	if leap and (not can_counter or captain._bash) and hero.is_on_floor():
		Input.action_press(&"jump")
	elif not leap:
		Input.action_release(&"jump")
	var swing: bool = absf(distance) < 52 and (not can_counter or not captain.guard_up or counter)
	if swing != Input.is_action_pressed(&"attack"):
		if swing:
			Input.action_press(&"attack")
		else:
			Input.action_release(&"attack")


static func _walk(direction: int) -> void:
	if direction == -1:
		Input.action_press(&"move_left")
	else:
		Input.action_release(&"move_left")
	if direction == 1:
		Input.action_press(&"move_right")
	else:
		Input.action_release(&"move_right")
