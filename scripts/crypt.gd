extends Node2D

const CHAIN := preload("res://assets/game/dusk/chain.png")
const HALO := preload("res://assets/game/dusk/halo.png")

# Criss-crossed iron chains mark the prison. Gaps open towards the guard wing.
func _draw() -> void:
	for bay in 10:
		var x := bay * 256 - 20
		var y: float = get_node("../Backdrop").vault_top(bay)
		var slack := 30 + bay * 17 % 49
		var left := Vector2(x + 7, y + 145)
		for edge in [0, 240]:
			draw_rect(Rect2(left + Vector2(edge - 5, -4), Vector2(15, 13)), Color("121429"))
			draw_rect(Rect2(left + Vector2(edge - 3, -2), Vector2(11, 3)), Color("58546b"))
		for i in 41:
			var u := i / 40.0
			var p := left + Vector2(i * 6, roundf(4 * slack * u * (1.0 - u)))
			draw_rect(Rect2(p, Vector2(7, 5)), Color("11162b"))
			draw_rect(Rect2(p + Vector2(1, 1), Vector2(4, 1)), Color("545472"))
		for i in 2:
			var length := 18 + (bay * 31 + i * 19) % 36
			var u := 0.2 if i == 0 else 0.8
			var a := left + Vector2(240 * u - 13, roundf(4 * slack * u * (1.0 - u)))
			draw_texture_rect_region(CHAIN, Rect2(a, Vector2(32, length)), Rect2(0, 0, 32, length))
			var hook := a + Vector2(16, length)
			draw_rect(Rect2(hook - Vector2(3, 1), Vector2(6, 8)), Color("12152a"))
			draw_texture_rect(HALO, Rect2(hook - Vector2(28, 27), Vector2(56, 56)),
				false, Color(0.39, 0.75, 0.9, 0.18))
