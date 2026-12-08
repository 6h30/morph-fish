class_name SafeArea
extends RefCounted
## Chừa chỗ cho tai thỏ / Dynamic Island và thanh vuốt dưới đáy (đơn vị của khung 720 rộng).
## Trả về Vector2(trên, dưới). Thử trên máy tính bằng: -- --safe=90,50


static func insets(vp: Vector2) -> Vector2:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--safe="):
			var p := a.substr(7).split(",")
			return Vector2(p[0].to_float(), p[1].to_float())
	if not OS.has_feature("mobile"):
		return Vector2.ZERO
	var screen := Vector2(DisplayServer.screen_get_size())
	if screen.y <= 0.0:
		return Vector2.ZERO
	var safe := DisplayServer.get_display_safe_area()
	var k := vp.y / screen.y
	return Vector2(maxf(0.0, safe.position.y * k), maxf(0.0, (screen.y - safe.end.y) * k))
