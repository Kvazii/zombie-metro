extends Node2D

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var s := get_viewport_rect().size
	draw_rect(Rect2(0, 0, s.x, s.y), Color(0.05, 0.05, 0.15))
	draw_rect(Rect2(100, 100, 400, 400), Color(1, 0, 0))
	draw_circle(s / 2.0, 250, Color(0, 0, 1))
	draw_circle(Vector2(200, 200), 100, Color(0, 1, 0))
