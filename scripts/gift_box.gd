class_name GiftBox
extends Node2D
## Hộp quà trôi trong nước mùa Giáng Sinh; cá của người chơi chạm vào là nhặt.

const R := 26.0
var _t := randf() * 10.0
var _base := Vector2.ZERO


func _ready() -> void:
	_base = position


func _process(delta: float) -> void:
	_t += delta
	position = _base + Vector2(sin(_t * 0.7) * 24.0, sin(_t * 1.4) * 12.0)
	rotation = sin(_t) * 0.15
	queue_redraw()


func _draw() -> void:
	var ink := Color(0.02, 0.07, 0.16)
	draw_circle(Vector2.ZERO, R * (1.55 + 0.1 * sin(_t * 4.0)), Color(1.0, 0.95, 0.5, 0.25))
	draw_rect(Rect2(-R, -R * 0.6, R * 2.0, R * 1.6), Color(0.88, 0.14, 0.18))
	draw_rect(Rect2(-R, -R * 0.6, R * 2.0, R * 1.6), ink, false, 4.0)
	draw_rect(Rect2(-R * 1.15, -R * 0.85, R * 2.3, R * 0.5), Color(0.95, 0.25, 0.25))
	draw_rect(Rect2(-R * 1.15, -R * 0.85, R * 2.3, R * 0.5), ink, false, 4.0)
	draw_rect(Rect2(-R * 0.18, -R * 0.85, R * 0.36, R * 1.85), Color(1.0, 0.82, 0.25))
	for s in [-1.0, 1.0]:
		draw_circle(Vector2(s * R * 0.32, -R * 1.05), R * 0.27, ink)
		draw_circle(Vector2(s * R * 0.32, -R * 1.05), R * 0.18, Color(1.0, 0.82, 0.25))
