class_name SantaHat
extends Node2D
## Mũ ông già Noel vẽ bằng code, gắn trên đầu cá trong mùa Giáng Sinh.


## Đặt mũ lên đầu cá bán kính r đang quay theo `facing` (-1..1).
func place(r: float, facing: float) -> void:
	position = Vector2(r * 0.62 * facing, -r * 0.92)
	scale = Vector2(signf(facing) if facing != 0.0 else 1.0, 1.0) * r / 40.0
	rotation = 0.22 * facing


func _draw() -> void:
	var ink := Color(0.02, 0.07, 0.16)
	var cone := PackedVector2Array([Vector2(-19, 0), Vector2(-7, -24), Vector2(-24, -30), Vector2(3, -34), Vector2(20, 0)])
	draw_colored_polygon(cone, Color(0.9, 0.15, 0.16))
	cone.append(cone[0])
	draw_polyline(cone, ink, 3.0)
	draw_circle(Vector2(-24, -30), 9.0, ink)
	draw_circle(Vector2(-24, -30), 6.5, Color.WHITE)
	var band := StyleBoxFlat.new()
	band.bg_color = Color.WHITE
	band.border_color = ink
	band.set_border_width_all(3)
	band.set_corner_radius_all(6)
	draw_style_box(band, Rect2(-24, -5, 49, 13))
