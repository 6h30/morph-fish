class_name Critter
extends Node2D
## Cá NPC. Ba trạng thái: chạy trốn (có kẻ săn lớn hơn gần đó) > đuổi mồi (nếu là loài săn) > lang thang.
## Việc ăn nhau do main.gd xử lý, ở đây chỉ lo di chuyển.

var species: Species
var radius := 20.0
var is_hunter := false
var golden := false  # cá vàng phải rượt bắt
var y_range := Vector2.ZERO  # cá vàng không được bơi ra khỏi màn
var stun := 0.0  # giây còn bị choáng (gen Giật điện, giáp)
var player: Fish
var world_width := 1440.0
var world_depth := 8000.0

var velocity := Vector2.ZERO
var facing := 1.0
var _face_s := 1.0  # hướng đã làm mượt, để quay đầu như xoay 3D
var _phase := 0.0
var _heading := Vector2.RIGHT
var _wander_timer := 0.0
var _t := randf() * 10.0


func setup(s: Species, p: Fish, w: float, d: float) -> void:
	species = s
	radius = s.radius * (1.0 if s.boss else randf_range(0.92, 1.08))
	is_hunter = s.hunts
	player = p
	world_width = w
	world_depth = d
	_heading = Vector2.from_angle(randf() * TAU)
	facing = 1.0 if randf() < 0.5 else -1.0


func _ready() -> void:
	add_to_group("fish")


func _process(delta: float) -> void:
	_t += delta
	_face_s = move_toward(_face_s, facing, delta * 6.0)
	_phase += delta * (4.0 + clampf(velocity.length() / maxf(species.flee_speed, 1.0), 0.0, 1.0) * 9.0)
	if stun > 0.0:
		stun -= delta
		velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * delta))
		position += velocity * delta
		if _on_screen():
			queue_redraw()
		return
	var threat: Node2D = null
	var threat_gap := INF
	var prey: Node2D = null
	var prey_gap := INF
	var mates := Vector2.ZERO
	var mate_count := 0

	for n: Node2D in get_tree().get_nodes_in_group("fish"):
		if n == self:
			continue
		if n is Fish and n.in_ink:
			continue  # người chơi đang nấp trong màn mực
		var r: float = n.radius
		var gap := global_position.distance_to(n.global_position) - r - radius
		if gap > species.sight:
			continue
		if n.is_hunter and r > radius * (n.eat_ratio if n is Fish else SpeciesDB.EAT_RATIO):
			if gap < threat_gap:
				threat = n
				threat_gap = gap
		elif is_hunter and radius > r * SpeciesDB.EAT_RATIO:
			if gap < prey_gap:
				prey = n
				prey_gap = gap
		if species.school_size > 1 and n is Critter and n.species == species and gap < 220.0:
			mates += n.global_position
			mate_count += 1

	var dir := Vector2.ZERO
	var speed := species.wander_speed
	if golden and player != null and not player.dead and position.distance_to(player.position) < 420.0:
		threat = player
	if threat != null:
		dir = (global_position - threat.global_position).normalized()
		speed = species.flee_speed
		if golden:  # nhanh nhưng vẫn đuổi kịp, hay lạng sang bên để khỏi chạy thẳng vào góc
			speed = 250.0
			dir = dir.rotated(sin(_t * 2.0) * 0.6)
	elif prey != null:
		dir = (prey.global_position - global_position).normalized()
		speed = species.chase_speed
	else:
		_wander_timer -= delta
		if _wander_timer <= 0.0:
			_wander_timer = randf_range(1.5, 3.5)
			_heading = _heading.rotated(randf_range(-1.0, 1.0))
		dir = _heading
		if mate_count > 0:
			var to_center := mates / mate_count - global_position
			if to_center.length() > 40.0:
				dir = (dir + to_center.normalized() * 0.8).normalized()

	dir = (dir + _boundary_push() * 2.0).normalized()

	velocity = velocity.lerp(dir * speed, 1.0 - exp(-4.0 * delta))
	position += velocity * delta
	position.x = clampf(position.x, radius, world_width - radius)
	position.y = clampf(position.y, radius, world_depth - radius)
	if golden:
		position.y = clampf(position.y, y_range.x, y_range.y)
	if absf(velocity.x) > 20.0:
		facing = signf(velocity.x)
	if _on_screen():
		queue_redraw()


## Đẩy nhẹ cá ra khỏi tường và giữ cá trong tầng nước của loài.
func _boundary_push() -> Vector2:
	var push := Vector2.ZERO
	var margin := 150.0
	if position.x < margin:
		push.x += 1.0
	elif position.x > world_width - margin:
		push.x -= 1.0
	if position.y < margin:
		push.y += 1.0
	elif position.y > world_depth - margin:
		push.y -= 1.0
	var depth_m := position.y / 50.0
	if depth_m < species.min_depth_m:
		push.y += 0.7
	elif depth_m > species.max_depth_m:
		push.y -= 0.7
	return push


## Viền xanh: ăn được. Viền đỏ: sẽ bị ăn. Viền vàng: ngang ngửa. Viền tối: vô hại.
func _outline_color() -> Color:
	if player != null and species.display_name == player.keep:
		return Color(0.55, 0.8, 1.0)  # loài cần giữ: viền xanh dương, đừng ăn
	if player == null or player.dead:
		return Color(0.08, 0.12, 0.2)
	if player.radius > radius * player.eat_ratio:
		return Color(0.2, 0.9, 0.3)
	if is_hunter:
		if radius > player.radius * SpeciesDB.EAT_RATIO:
			return Color(0.95, 0.15, 0.15)
		return Color(0.98, 0.85, 0.15)
	return Color(0.08, 0.12, 0.2)


## Cá ở ngoài màn hình thì khỏi vẽ lại (vẫn bơi bình thường).
func _on_screen() -> bool:
	var p := get_global_transform_with_canvas().origin
	var m := radius * 6.0 * get_viewport().get_canvas_transform().get_scale().x + 40.0
	return get_viewport_rect().grow(m).has_point(p)


func _draw() -> void:
	if golden:
		draw_circle(Vector2.ZERO, radius * (2.0 + 0.25 * sin(_t * 8.0)), Color(1.0, 0.85, 0.2, 0.4))
		self_modulate = Color(1.6, 1.25, 0.35)
	var speed_ratio := clampf(velocity.length() / maxf(species.flee_speed, 1.0), 0.0, 1.0)
	var wag := sin(_t * (5.0 + speed_ratio * 10.0)) * (0.2 + speed_ratio * 0.4)
	var oc := _outline_color()
	FishArt.draw(self, radius, _face_s, wag, species.color, species.belly, oc, species.display_name, _phase, 0.12 + speed_ratio * 0.2)
	if oc.r > 0.9 and oc.g < 0.2:  # nguy hiểm: thêm dấu "!" để không chỉ dựa vào màu
		var f: Font = Fonts.DISPLAY
		var sz := int(clampf(radius * 0.9, 28.0, 70.0))
		draw_string_outline(f, Vector2(-sz * 0.25, -radius * 1.45), "!", HORIZONTAL_ALIGNMENT_LEFT, -1.0, sz, 8, Color(0, 0, 0, 0.8))
		draw_string(f, Vector2(-sz * 0.25, -radius * 1.45), "!", HORIZONTAL_ALIGNMENT_LEFT, -1.0, sz, Color(1.0, 0.25, 0.2))
	if stun > 0.0:
		for i in 3:
			var ang := _t * 6.0 + TAU * i / 3.0
			draw_circle(Vector2(cos(ang), sin(ang)) * radius * 1.5, 5.0, Color(1.0, 0.95, 0.3))
