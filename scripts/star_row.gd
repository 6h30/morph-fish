class_name StarRow
extends Control
## Hàng 3 ngôi sao vẽ bằng code (không phụ thuộc phông chữ).

var count := 0
var star_size := 22.0


func _init(c := 0, s := 22.0) -> void:
	count = c
	star_size = s
	custom_minimum_size = Vector2(star_size * 6.4, star_size * 2.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	for i in 3:
		var c := Vector2(star_size * (2.15 * i + 1.0), size.y * 0.5)
		var pts := PackedVector2Array()
		for k in 10:
			var r := star_size if k % 2 == 0 else star_size * 0.45
			var a := -PI / 2.0 + k * PI / 5.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		var on := i < count
		draw_colored_polygon(pts, Color(1.0, 0.82, 0.2) if on else Color(0.1, 0.18, 0.28, 0.7))
		pts.append(pts[0])
		draw_polyline(pts, Color(0.45, 0.28, 0.05) if on else Color(0.35, 0.45, 0.55, 0.8), 2.5)
