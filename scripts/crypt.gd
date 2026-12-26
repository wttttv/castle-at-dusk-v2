extends Node2D

const CHAIN := preload("res://assets/game/dusk/chain.png")
const HALO := preload("res://assets/game/dusk/halo.png")

# Criss-crossed iron chains mark the prison. Gaps open towards the guard wing.
func _draw() -> void:
	for bay in 10:
		var x := bay * 256 - 20
		var y: float = get_node("../Backdrop")._arches[bay].y
		var slack := 30 + bay * 17 % 49
		for i in 43:
			var u := i / 42.0
			var p := Vector2(x + i * 6, y + 71 + roundf(4 * slack * u * (1.0 - u)))
			draw_rect(Rect2(p, Vector2(7, 5)), Color("11162b"))
			draw_rect(Rect2(p + Vector2(1, 1), Vector2(4, 1)), Color("545472"))
		for i in 2:
			var length := 25 + (bay * 31 + i * 19) % 80
			var a := Vector2(x + 41 + i * 145, y + 50)
			draw_texture_rect_region(CHAIN, Rect2(a, Vector2(32, length)), Rect2(0, 0, 32, length))
			var hook := a + Vector2(16, length)
			draw_rect(Rect2(hook - Vector2(3, 1), Vector2(6, 8)), Color("12152a"))
			draw_texture_rect(HALO, Rect2(hook - Vector2(28, 27), Vector2(56, 56)),
				false, Color(0.39, 0.75, 0.9, 0.18))
