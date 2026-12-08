class_name FishArt
extends RefCounted
## Hình vẽ cá tạm bằng code, dùng chung cho người chơi và cá NPC. Thay bằng hình AI ở M4.


const FILES := {
	"Tép": "fish_tep", "Cá bống": "fish_bong", "Cá điện": "fish_dien", "Cá nóc": "fish_noc",
	"Cá vược": "fish_vuoc", "Mực": "fish_muc", "Cá thu": "fish_thu", "Cá mập": "fish_map",
	"Cá lồng đèn": "boss_longden", "Mực khổng lồ": "boss_muc", "Cá mập khổng lồ": "boss_map",
	"player": "fish_player",
}
static var _tex := {}


## Hình AI (res://art/<tên>.png, quay sang phải) nếu đã có, không thì null.
static func texture_for(name: String) -> Texture2D:
	if not _tex.has(name):
		var path := "res://art/%s.png" % FILES.get(name, name)
		_tex[name] = load(path) if ResourceLoader.exists(path) else null
	return _tex[name]


## Nạp hình bất kỳ trong art/ theo tên file (không đuôi); null nếu chưa có.
static func get_tex(file: String) -> Texture2D:
	var k := "f:" + file
	if not _tex.has(k):
		var path := "res://art/%s.png" % file
		_tex[k] = load(path) if ResourceLoader.exists(path) else null
	return _tex[k]


## Chỉ số tam giác cho dải 12 lát, lặp lại cho số bản sao cần vẽ (tạo một lần).
static var _idx := {}


static func _indices(n: int, copies: int) -> PackedInt32Array:
	var k := n * 100 + copies
	if not _idx.has(k):
		var out := PackedInt32Array()
		for c in copies:
			var base := c * (n + 1) * 2
			for i in n:
				var a := base + i * 2
				out.append_array(PackedInt32Array([a, a + 2, a + 3, a, a + 3, a + 1]))
		_idx[k] = out
	return _idx[k]


## Vẽ thân uốn bằng MỘT lệnh, kể cả khi lặp nhiều bản lệch nhau để làm viền.
static func _strip(c: CanvasItem, tex: Texture2D, tops: PackedVector2Array, bots: PackedVector2Array, offsets: PackedVector2Array, col: Color) -> void:
	var n := tops.size() - 1
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	points.resize(offsets.size() * (n + 1) * 2)
	uvs.resize(points.size())
	var v := 0
	for off in offsets:
		for i in n + 1:
			var u := float(i) / n
			points[v] = tops[i] + off
			uvs[v] = Vector2(u, 0.0)
			points[v + 1] = bots[i] + off
			uvs[v + 1] = Vector2(u, 1.0)
			v += 2
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), _indices(n, offsets.size()),
		points, PackedColorArray([col]), uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())


static func draw(c: CanvasItem, radius: float, facing: float, wag: float, body: Color, belly: Color, outline: Color, key := "", phase := NAN, amp := 0.3) -> void:
	var tex := texture_for(key) if key != "" else null
	if tex != null:
		# Cá nhỏ được vẽ to hơn một chút cho dễ nhìn (chỉ hình, không đổi luật ăn; thứ tự to nhỏ giữ nguyên).
		var w := radius * 3.3 * lerpf(1.3, 1.0, clampf((radius - 22.0) / 10.0, 0.0, 1.0))
		var h := w * tex.get_height() / tex.get_width()
		if is_nan(phase):
			phase = wag * 3.0
		# Thân uốn như sóng chạy từ đầu về đuôi: đầu lắc nhẹ, đuôi vẫy mạnh.
		# facing là số mượt (-1..1) nên lúc quay đầu cá xoay nghiêng như 3D.
		var n := 12
		var tops := PackedVector2Array()
		var bots := PackedVector2Array()
		for i in n + 1:
			var u := float(i) / n  # 0 đuôi -> 1 đầu (hình quay sang phải)
			var t := 1.0 - u  # 0 ở đầu, 1 ở đuôi
			var bend := amp * h * (0.06 + 0.5 * t * t) * sin(phase + t * 3.4)
			var px := (u - 0.5) * w * facing
			var squash := 1.0 - 0.06 * absf(sin(phase + t * 3.4)) * amp * 2.0
			tops.append(Vector2(px, (-h * 0.5) * squash + bend))
			bots.append(Vector2(px, (h * 0.5) * squash + bend))
		# Viền màu ôm theo dáng cá: xanh ăn được, đỏ nguy hiểm (dày hơn), vàng ngang ngửa.
		# Màu tối (cá vô hại, cá của bạn) hoặc trong suốt thì không viền.
		if outline.a > 0.0 and maxf(outline.r, outline.g) > 0.5:
			var danger := outline.g < 0.2
			var thick := maxf(4.0, radius * 0.08) if danger else maxf(2.5, radius * 0.045)
			var sil := get_tex("sil/" + String(FILES.get(key, key)))
			if sil != null:
				var ring := PackedVector2Array()
				for k in 8:
					ring.append(Vector2.from_angle(TAU * k / 8.0) * thick)
				_strip(c, sil, tops, bots, ring, Color(outline, 1.0 if danger else 0.85))
		_strip(c, tex, tops, bots, PackedVector2Array([Vector2.ZERO]), Color.WHITE)
		return
	var line := maxf(3.0, radius * 0.1)
	var tail_base := Vector2(-radius * 1.1 * facing, 0.0)
	var tail := PackedVector2Array([
		tail_base,
		tail_base + Vector2(-radius * 0.9 * facing, -radius * 0.7 + wag * radius),
		tail_base + Vector2(-radius * 0.9 * facing, radius * 0.7 + wag * radius),
	])
	c.draw_colored_polygon(tail, body)
	c.draw_polyline(PackedVector2Array([tail[0], tail[1], tail[2], tail[0]]), outline, line)

	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.35, 1.0))
	c.draw_circle(Vector2.ZERO, radius + line * 0.8, outline)
	c.draw_circle(Vector2.ZERO, radius, body)
	c.draw_circle(Vector2(0.0, radius * 0.35), radius * 0.6, belly)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var eye := Vector2(radius * 0.75 * facing, -radius * 0.25)
	c.draw_circle(eye, maxf(3.0, radius * 0.27), Color.WHITE)
	c.draw_circle(eye + Vector2(radius * 0.07 * facing, 0.0), maxf(1.5, radius * 0.13), Color(0.08, 0.12, 0.2))
