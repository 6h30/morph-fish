class_name Pickup
extends Node2D
## Vật phẩm đặc biệt trôi trong nước; cá của người chơi chạm vào là nhận.
## PEARL: Ngọc Trai, lớn nhanh. SHELL: Sò Vàng, no ngay. BLUE: Ngọc Lam, bơi vút một lúc.

enum Kind { PEARL, SHELL, BLUE }

const R := 24.0
var kind := Kind.PEARL
var _t := randf() * 10.0
var _base := Vector2.ZERO


func _ready() -> void:
	_base = position


func _process(delta: float) -> void:
	_t += delta
	position = _base + Vector2(sin(_t * 0.6) * 18.0, sin(_t * 1.3) * 14.0)
	queue_redraw()


func _draw() -> void:
	var ink := Color(0.02, 0.07, 0.16)
	var glow := 1.0 + 0.12 * sin(_t * 4.0)
	match kind:
		Kind.PEARL:
			draw_circle(Vector2.ZERO, R * 1.9 * glow, Color(1.0, 1.0, 1.0, 0.18))
			draw_circle(Vector2.ZERO, R * 1.4 * glow, Color(0.9, 0.95, 1.0, 0.25))
			draw_circle(Vector2.ZERO, R * 0.85, Color(0.96, 0.96, 1.0))
			draw_arc(Vector2.ZERO, R * 0.85, 0.0, TAU, 28, ink, 4.0)
			draw_circle(Vector2(-R * 0.3, -R * 0.3), R * 0.25, Color(1, 1, 1))
			draw_circle(Vector2(R * 0.25, R * 0.3), R * 0.15, Color(0.8, 0.85, 1.0, 0.8))
		Kind.SHELL:
			draw_circle(Vector2.ZERO, R * 1.6 * glow, Color(1.0, 0.85, 0.3, 0.22))
			var fan := PackedVector2Array()
			for i in 13:
				var a := PI + PI * float(i) / 12.0
				fan.append(Vector2(cos(a), sin(a)) * R * 1.05 + Vector2(0.0, R * 0.35))
			fan.append(Vector2(0.0, R * 0.55))
			draw_colored_polygon(fan, Color(1.0, 0.78, 0.2))
			draw_polyline(fan, ink, 4.0)
			for i in range(1, 5):
				var a := PI + PI * float(i) / 5.0
				draw_line(Vector2(0.0, R * 0.5), Vector2(cos(a), sin(a)) * R * 0.95 + Vector2(0.0, R * 0.35), Color(0.85, 0.5, 0.1), 3.0)
			draw_circle(Vector2(0.0, R * 0.2), R * 0.3, Color(1, 1, 1))
		Kind.BLUE:
			draw_circle(Vector2.ZERO, R * 1.7 * glow, Color(0.3, 0.8, 1.0, 0.22))
			var gem := PackedVector2Array([Vector2(0, -R * 1.0), Vector2(R * 0.8, 0), Vector2(0, R * 1.0), Vector2(-R * 0.8, 0)])
			draw_colored_polygon(gem, Color(0.25, 0.75, 1.0))
			draw_polyline(PackedVector2Array([gem[0], gem[1], gem[2], gem[3], gem[0]]), ink, 4.0)
			draw_line(Vector2(0, -R), Vector2(0, R), Color(1, 1, 1, 0.5), 2.0)
			draw_line(Vector2(-R * 0.8, 0), Vector2(R * 0.8, 0), Color(1, 1, 1, 0.5), 2.0)
