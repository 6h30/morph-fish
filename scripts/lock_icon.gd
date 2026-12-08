class_name LockIcon
extends Control
## Ổ khóa vẽ bằng code cho màn chưa mở.


func _init() -> void:
	custom_minimum_size = Vector2(56, 64)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var ink := Color(0.02, 0.07, 0.16)
	var c := Vector2(size.x * 0.5, size.y * 0.42)
	draw_arc(c, 17.0, PI, TAU, 24, ink, 14.0)
	draw_arc(c, 17.0, PI, TAU, 24, Color(0.75, 0.82, 0.9), 7.0)
	var body := StyleBoxFlat.new()
	body.bg_color = Color(1.0, 0.78, 0.25)
	body.border_color = ink
	body.set_border_width_all(4)
	body.set_corner_radius_all(10)
	draw_style_box(body, Rect2(c.x - 26.0, c.y - 2.0, 52.0, 40.0))
	draw_circle(Vector2(c.x, c.y + 15.0), 6.0, ink)
	draw_rect(Rect2(c.x - 3.0, c.y + 15.0, 6.0, 13.0), ink)
