extends Node2D

func _ready() -> void:
	print("VIEWPORT SIZE: ", get_viewport_rect().size)

func _draw() -> void:
	var s := get_viewport_rect().size
	draw_rect(Rect2(0, 0, s.x, s.y), Color(0, 0.5, 1))
	draw_circle(s / 2.0, 200, Color(1, 0, 0))
	draw_circle(Vector2(200, 200), 100, Color(0, 1, 0))
