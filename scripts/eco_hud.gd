class_name EcoHud
extends Node2D
## Chỉ hiện khi có chuyện: các loài đã suy giảm quá nửa hoặc tuyệt chủng, kèm hình cá để nhận ra.

const SHOW_BELOW := 0.5

var eco: Ecosystem


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if eco == null:
		return
	var x := 0.0
	for s in SpeciesDB.ALL:
		var h: float = eco.health[s]
		if h >= SHOW_BELOW:
			continue
		draw_rect(Rect2(x, 0.0, 84.0, 70.0), Color(0.03, 0.12, 0.24, 0.66))
		var tex := FishArt.texture_for(s.display_name)
		if tex != null:
			var w := 64.0
			var th := w * tex.get_height() / tex.get_width()
			draw_texture_rect(tex, Rect2(x + 10.0, 28.0 - th * 0.5, w, th), false, Color.WHITE if h > 0.0 else Color(0.35, 0.35, 0.4))
		if h <= 0.0:
			draw_line(Vector2(x + 18.0, 8.0), Vector2(x + 66.0, 52.0), Color(1.0, 0.25, 0.25), 6.0)
			draw_line(Vector2(x + 18.0, 52.0), Vector2(x + 66.0, 8.0), Color(1.0, 0.25, 0.25), 6.0)
		else:
			draw_rect(Rect2(x + 10.0, 58.0, 64.0, 7.0), Color(0, 0, 0, 0.5))
			draw_rect(Rect2(x + 10.0, 58.0, 64.0 * h, 7.0), Color(1.0, 0.35, 0.25) if h < Ecosystem.WARN_AT else Color(1.0, 0.75, 0.2))
		x += 92.0
