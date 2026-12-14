extends Node2D

func _ready() -> void:
	print("HELLO FROM GODOT 4.4")

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1080, 1920), Color(0, 0.5, 1))
	draw_circle(Vector2(540, 960), 200, Color(1, 0, 0))
	draw_circle(Vector2(200, 200), 100, Color(0, 1, 0))
