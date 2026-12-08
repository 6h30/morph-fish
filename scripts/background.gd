class_name Background
extends Node2D
## Nền nước: đổi màu theo độ sâu, rải chấm sinh vật phù du để thấy chuyển động.

var world_width := 1440.0
var world_depth := 8000.0

const BAND := 100.0
const SIDE := 1500.0  # vẽ rộng ra hai bên để khi camera thu nhỏ không lộ nền trống
const SHALLOW := Color(0.35, 0.78, 0.9)
const DEEP := Color(0.02, 0.05, 0.16)

var _specks: Array[Vector3] = []  # x, y, bán kính


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	for i in int(world_depth * world_width / 40000.0):
		_specks.append(Vector3(rng.randf() * world_width, rng.randf() * world_depth, rng.randf_range(2.0, 5.0)))
	_build_art(rng)


func _tex(path: String) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else null


func _sprite(tex: Texture2D, pos: Vector2, scl: Vector2, mod := Color.WHITE, centered := true) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.position = pos
	sp.scale = scl
	sp.modulate = mod
	sp.centered = centered
	add_child(sp)
	return sp


## Hình AI trang trí nền (nếu có): mặt nước, tia sáng, đáy biển, san hô, đá, sứa.
func _build_art(rng: RandomNumberGenerator) -> void:
	var surface := _tex("res://art/bg_surface.png")
	if surface != null:
		for k in range(-1, 2):
			_sprite(surface, Vector2(world_width * 0.5 + k * 1440.0, -20.0), Vector2.ONE, Color.WHITE)
	var rays := _tex("res://art/bg_lightrays.png")
	if rays != null:
		for k in range(-1, 2):
			_sprite(rays, Vector2(world_width * 0.5 + k * 1440.0, 560.0), Vector2(2.0, 2.0), Color(1, 1, 1, 0.55))
	var seabed := _tex("res://art/bg_seabed.png")
	var floor_y := world_depth
	if seabed != null:
		for k in range(-1, 2):
			_sprite(seabed, Vector2(world_width * 0.5 + k * 1440.0, floor_y - 170.0), Vector2.ONE)
	# Vật đứng trên đáy biển
	var ground: Array[Texture2D] = []
	for n in ["coral0", "coral1", "coral2", "coral3", "coral4", "coral5", "rock0", "rock1", "rock2", "rock3", "rock4", "rock5", "deep0", "deep1", "deep3", "deep4", "weed0", "weed1", "weed2", "weed4"]:
		var t := _tex("res://art/decor/%s.png" % n)
		if t != null:
			ground.append(t)
	if not ground.is_empty():
		for i in 26:
			var t := ground[rng.randi() % ground.size()]
			var sc := rng.randf_range(0.8, 1.5)
			var x := rng.randf_range(-200.0, world_width + 200.0)
			var sp := _sprite(t, Vector2(x, floor_y - 40.0 + rng.randf_range(-20.0, 40.0)), Vector2(sc, sc), Color(0.55, 0.6, 0.75))
			sp.offset = Vector2(0.0, -t.get_height() * 0.5)
	# Sứa trôi lơ lửng ở vùng sâu
	var jelly: Array[Texture2D] = []
	for n in ["deep2", "deep5"]:
		var t := _tex("res://art/decor/%s.png" % n)
		if t != null:
			jelly.append(t)
	if not jelly.is_empty():
		for i in 20:
			var t := jelly[rng.randi() % jelly.size()]
			var sc := rng.randf_range(0.7, 1.3)
			_sprite(t, Vector2(rng.randf() * world_width, rng.randf_range(world_depth * 0.45, world_depth * 0.95)), Vector2(sc, sc) * 0.6, Color(0.45, 0.55, 0.85, 0.28))  # mờ, nhỏ để không tưởng là kẻ địch
	# San hô và rong ở vùng nắng / rạn san hô, mờ phía sau
	var reef: Array[Texture2D] = []
	for n in ["coral0", "coral1", "coral3", "weed0", "weed1", "weed3", "coral5"]:
		var t := _tex("res://art/decor/%s.png" % n)
		if t != null:
			reef.append(t)
	if not reef.is_empty():
		for i in 14:
			var t := reef[rng.randi() % reef.size()]
			var sc := rng.randf_range(0.7, 1.2)
			_sprite(t, Vector2(rng.randf() * world_width, rng.randf_range(900.0, 2400.0)), Vector2(sc, sc), Color(1, 1, 1, 0.35))


func _draw() -> void:
	var y := 0.0
	while y < world_depth:
		var c := SHALLOW.lerp(DEEP, clampf(y / world_depth, 0.0, 1.0))
		draw_rect(Rect2(-SIDE, y, world_width + SIDE * 2.0, BAND + 1.0), c)
		y += BAND
	for s in _specks:
		draw_circle(Vector2(s.x, s.y), s.z, Color(1, 1, 1, 0.25))
