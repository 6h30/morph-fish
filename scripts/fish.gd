class_name Fish
extends Node2D
## Cá của người chơi: trượt theo thao tác vuốt, ngón tay đi bao nhiêu cá đi bấy nhiêu (chuột khi thử trên máy tính).
## Ăn cá nhỏ để lớn, ăn một số loài để nhận gen (tối đa 3). To thì chậm và nhanh đói.

signal died(reason: String)
signal ate(species: Species)

const START_RADIUS := 24.0
const MAX_SATIETY := 100.0

@export var max_speed := 420.0
@export var responsiveness := 9.0

var base_radius := START_RADIUS
var puff_mult := 1.0
## Bán kính tính cả lúc phồng gai: dùng để so sánh ăn và bị ăn.
var radius: float:
	get:
		return base_radius * puff_mult

var satiety := MAX_SATIETY
var is_hunter := true
var dead := false
var stun := 0.0
var boost_t := 0.0  # giây còn bơi nhanh gấp rưỡi (Ngọc Lam)
var invuln := 0.0
var in_ink := false  # đang ở trong màn mực
var eat_ratio := SpeciesDB.EAT_RATIO
var keep := ""  # loài phải chừa ở màn bảo tồn
var bot_target = null  # chỉ dùng khi chạy thử tự động (--bot)
var ui_blocker := Callable()  # trả về true nếu điểm chạm đang nằm trên nút giao diện

var max_genes := 3
var drain_mult := 1.0
var genes: Array[StringName] = []
var cooldowns := {}  # id gen -> số giây còn lại

var world_width := 1440.0
var world_depth := 8000.0
var world_top := 0.0

var velocity := Vector2.ZERO
var facing := 1.0
var _t := 0.0
var _pulse := 0.0
var _dash_t := 0.0
var _puff_t := 0.0
var _shock_fx := 0.0
var _heading := Vector2.RIGHT
const DRAG_GAIN := 1.25  # vuốt 1 cm thì cá đi 1,25 cm
const FOLLOW := 16.0  # độ bám ngón tay
var _finger := -1
var _drag := Vector2.ZERO  # quãng cá còn phải trượt theo ngón tay
var _face_s := 1.0
var _phase := 0.0
var model: Fish3D


func _ready() -> void:
	add_to_group("fish")
	model = Fish3D.new()
	model.show_behind_parent = true
	add_child(model)


func _input(event: InputEvent) -> void:
	if dead:
		return
	if event is InputEventScreenTouch:
		_press(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_slide(event.index, event.relative)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT:
		_press(0, event.position, event.pressed)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		_slide(0, event.relative)


func _press(index: int, at: Vector2, pressed: bool) -> void:
	if pressed:
		if not (ui_blocker.is_valid() and ui_blocker.call(at)):
			_finger = index
			_drag = Vector2.ZERO
	elif index == _finger:
		_finger = -1


func _slide(index: int, relative: Vector2) -> void:
	if index == _finger:
		var world := get_canvas_transform().affine_inverse().basis_xform(relative)
		_drag = (_drag + world * DRAG_GAIN).limit_length(240.0)


# --- Gen -------------------------------------------------------------------

func has_gene(id: StringName) -> bool:
	return genes.has(id)


func add_gene(id: StringName) -> bool:
	if genes.size() >= max_genes or has_gene(id):
		return false
	genes.append(id)
	return true


func replace_gene(slot: int, id: StringName) -> void:
	if slot >= 0 and slot < genes.size() and not has_gene(id):
		cooldowns.erase(genes[slot])
		genes[slot] = id


func cooldown_fraction(id: StringName) -> float:
	var g := GeneDB.get_gene(id)
	if g.cooldown <= 0.0:
		return 0.0
	return clampf(cooldowns.get(id, 0.0) / g.cooldown, 0.0, 1.0)


func activate(slot: int) -> void:
	if dead or slot < 0 or slot >= genes.size():
		return
	var id := genes[slot]
	var g := GeneDB.get_gene(id)
	if not g.active or cooldowns.get(id, 0.0) > 0.0:
		return
	match id:
		&"dash":
			_dash_t = g.duration
		&"shock":
			_shock_fx = 0.5
			for n: Node2D in get_tree().get_nodes_in_group("fish"):
				if n != self and n.global_position.distance_to(global_position) < 280.0 + radius:
					n.stun = 2.5
		&"puff":
			_puff_t = g.duration
		&"ink":
			var cloud := InkCloud.new()
			cloud.position = position
			get_parent().add_child(cloud)
	cooldowns[id] = g.cooldown
	Sfx.play(String(id))


## Bị đớp: trả về true nếu sống sót nhờ giáp hoặc đang được bảo vệ.
func try_armor() -> bool:
	if invuln > 0.0:
		return true
	if has_gene(&"armor") and cooldowns.get(&"armor", 0.0) <= 0.0:
		cooldowns[&"armor"] = GeneDB.get_gene(&"armor").cooldown
		invuln = 1.8
		return true
	return false


# --- Thân thể --------------------------------------------------------------

## To thì chậm: bán kính gấp đôi thì chậm đi khoảng 16%, tối thiểu còn 70% tốc độ.
func speed_scale() -> float:
	return clampf(pow(START_RADIUS / base_radius, 0.18), 0.82, 1.0)


func eat(prey_radius: float, species: Species = null) -> void:
	base_radius = sqrt(base_radius * base_radius + 0.4 * prey_radius * prey_radius)
	satiety = minf(MAX_SATIETY, satiety + 10.0 + 0.1 * prey_radius * prey_radius)
	_pulse = 1.0
	ate.emit(species)


func die(reason: String) -> void:
	if dead:
		return
	dead = true
	remove_from_group("fish")
	visible = false
	died.emit(reason)


func _process(delta: float) -> void:
	if dead:
		return
	_t += delta
	_face_s = move_toward(_face_s, facing, delta * 6.0)
	_phase += delta * (4.5 + clampf(velocity.length() / max_speed, 0.0, 1.0) * 10.0)
	_pulse =maxf(0.0, _pulse - delta * 4.0)
	invuln = maxf(0.0, invuln - delta)
	_dash_t = maxf(0.0, _dash_t - delta)
	_puff_t = maxf(0.0, _puff_t - delta)
	_shock_fx = maxf(0.0, _shock_fx - delta)
	for k in cooldowns.keys():
		cooldowns[k] = maxf(0.0, cooldowns[k] - delta)
	puff_mult = lerpf(puff_mult, 1.7 if _puff_t > 0.0 else 1.0, 1.0 - exp(-8.0 * delta))
	eat_ratio = 1.05 if has_gene(&"jaw") else SpeciesDB.EAT_RATIO

	in_ink = false
	for c: Node2D in get_tree().get_nodes_in_group("ink"):
		if global_position.distance_to(c.global_position) < c.cloud_radius:
			in_ink = true
			break

	var spd := max_speed * speed_scale()
	if has_gene(&"smooth"):
		spd *= 1.12
	if _puff_t > 0.0:
		spd *= 0.5
	if boost_t > 0.0:
		boost_t = maxf(0.0, boost_t - delta)
		spd *= 1.5
	var dashing := _dash_t > 0.0
	if dashing:
		spd *= 2.6

	var desired := Vector2.ZERO
	var sliding := false
	if bot_target != null:
		var to_target: Vector2 = bot_target - global_position
		if to_target.length() > 8.0:
			_heading = to_target.normalized()
			desired = _heading * spd * (1.0 if dashing else clampf(to_target.length() / 60.0, 0.0, 1.0))
	elif _drag.length() > 0.5:
		sliding = true
		desired = (_drag * FOLLOW).limit_length(spd * (1.0 if dashing else 1.7))
		_heading = _drag.normalized()
		if dashing:
			desired = _heading * spd
	elif dashing:
		desired = _heading * spd

	# Chạm đáy/mặt nước/vách: trượt dọc theo vách với đủ tốc độ, đừng đứng im vì ngón tay chỉ xuống.
	var at_floor := position.y >= world_depth - radius - 1.0
	var at_top := position.y <= world_top + radius + 1.0
	var at_left := position.x <= radius + 1.0
	var at_right := position.x >= world_width - radius - 1.0
	if (at_floor and desired.y > 0.0) or (at_top and desired.y < 0.0):
		var along := absf(desired.x)
		desired = Vector2(signf(desired.x) * maxf(along, desired.length() * 0.9), 0.0) if along > 1.0 else Vector2.ZERO
	if (at_left and desired.x < 0.0) or (at_right and desired.x > 0.0):
		var along_y := absf(desired.y)
		desired = Vector2(0.0, signf(desired.y) * maxf(along_y, desired.length() * 0.9)) if along_y > 1.0 else Vector2.ZERO

	# Đang vuốt thì bám sát ngón tay; hết vuốt thì lướt thêm một chút rồi dừng.
	if sliding:
		velocity = desired  # không trễ, nên cá dừng đúng chỗ ngón tay dừng
	else:
		velocity = velocity.lerp(desired, 1.0 - exp(-(14.0 if dashing else 5.0 if bot_target == null else responsiveness) * delta))
	var before := position
	position += velocity * delta
	position.x = clampf(position.x, radius, world_width - radius)
	position.y = clampf(position.y, world_top + radius, world_depth - radius)
	if position.y >= world_depth - radius or position.y <= world_top + radius:
		velocity.y = 0.0
	if position.x <= radius or position.x >= world_width - radius:
		velocity.x = 0.0
	if sliding:
		var moved := position - before
		_drag -= moved
		# Đụng vách thì bỏ phần vuốt dư theo hướng đó, để vuốt ngược lại là cá đi ngay.
		if absf(moved.x) < 0.01:
			_drag.x = 0.0
		if absf(moved.y) < 0.01:
			_drag.y = 0.0

	var drain := (1.2 + 0.02 * base_radius) * drain_mult
	if has_gene(&"stomach"):
		drain *= 0.65
	satiety -= drain * delta
	if satiety <= 0.0:
		die("Đói quá rồi!")
		return

	if absf(velocity.x) > 40.0:
		facing = signf(velocity.x)
	rotation = lerp_angle(rotation, clampf(velocity.y / max_speed, -1.0, 1.0) * 0.5 * facing, 1.0 - exp(-8.0 * delta))
	queue_redraw()


func _body_color() -> Color:
	var c := Color(1.0, 0.65, 0.2)
	if genes.is_empty():
		return c
	var avg := Color(0, 0, 0)
	for id in genes:
		avg += GeneDB.get_gene(id).color
	avg = avg / genes.size()
	return c.lerp(avg, 0.4)


func _draw() -> void:
	var speed_ratio := clampf(velocity.length() / max_speed, 0.0, 1.0)
	var r := radius * (1.0 + 0.12 * _pulse)
	var w := r * 3.3 * lerpf(1.3, 1.0, clampf((r - 22.0) / 10.0, 0.0, 1.0))
	model.place(w, _face_s, _phase, 0.1 + speed_ratio * 0.16)
	model.modulate = Color(1.8, 1.8, 1.8) if invuln > 0.0 and int(_t * 12.0) % 2 == 0 else Color.WHITE

	if puff_mult > 1.15:
		for i in 14:
			var ang := TAU * i / 14.0
			var dir := Vector2(cos(ang) * 1.35, sin(ang))
			draw_line(dir * r, dir * r * 1.22, Color.WHITE, 4.0)
	if has_gene(&"armor") and cooldowns.get(&"armor", 0.0) <= 0.0:
		draw_arc(Vector2.ZERO, r * 1.75, 0.0, TAU, 32, Color(0.55, 0.9, 1.0, 0.55), 3.0)
	if _shock_fx > 0.0:
		var k := 1.0 - _shock_fx / 0.5
		var ring_r := (280.0 + r) * k
		var st := FishArt.get_tex("fx_shock")
		if st != null:
			draw_set_transform(Vector2.ZERO, k * 2.0, Vector2.ONE)
			draw_texture_rect(st, Rect2(-ring_r, -ring_r, ring_r * 2.0, ring_r * 2.0), false, Color(1, 1, 1, 1.0 - k))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 48, Color(1.0, 0.95, 0.3, 1.0 - k), 6.0)
