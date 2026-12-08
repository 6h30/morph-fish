class_name InkCloud
extends Node2D
## Màn mực do gen Phun mực tạo ra. Người chơi đứng trong đó thì cá săn không thấy.

var cloud_radius := 170.0
var life := 5.0


func _ready() -> void:
	add_to_group("ink")
	z_index = 2


func _process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var tex := FishArt.get_tex("fx_ink")
	if tex != null:
		var w := cloud_radius * 2.6
		var h := w * tex.get_height() / tex.get_width()
		draw_set_transform(Vector2.ZERO, life * 0.1, Vector2.ONE)
		draw_texture_rect(tex, Rect2(-w * 0.5, -h * 0.5, w, h), false, Color(1, 1, 1, clampf(life, 0.0, 1.0) * 0.85))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var a := clampf(life, 0.0, 1.0) * 0.5
	var col := Color(0.12, 0.05, 0.2, a)
	draw_circle(Vector2.ZERO, cloud_radius, col)
	for i in 6:
		var ang := TAU * i / 6.0 + life * 0.3
		draw_circle(Vector2.from_angle(ang) * cloud_radius * 0.6, cloud_radius * 0.45, col)
