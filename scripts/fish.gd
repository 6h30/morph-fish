class_name Fish
extends Node2D
## Cá của người chơi: bơi về phía ngón tay (hoặc chuột khi thử trên máy tính).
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
const CRUISE := 0.5
var _face_s := 1.0
var _phase := 0.0
var hat: SantaHat


func _ready() -> void:
	add_to_group("fish")
	material = Event.material(Save.skin)
	if Event.xmas():
		hat = SantaHat.new()
		add_child(hat)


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

	var pointing := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var aim := get_global_mouse_position()
	if pointing and ui_blocker.is_valid() and ui_blocker.call(get_viewport().get_mouse_position()):
		pointing = false
	if bot_target != null:
		pointing = true
		aim = bot_target

	var desired := Vector2.ZERO
	if pointing:
		var to_target := aim - global_position
		var dist := to_target.length()
		if dist > 8.0:
			# Càng gần ngón tay càng chậm để không bị lắc qua lại.
			var ramp := 60.0 if bot_target != null else 80.0
			var slow := 1.0 if dashing else clampf(dist / ramp, 0.0, 1.0)
			_heading = to_target.normalized()
			desired = _heading * spd * slow
	elif not dashing:
		# Nhấc tay ra thì cá vẫn thong thả bơi theo hướng cũ, đỡ phải giữ ngón tay mãi.
		desired = _heading * spd * CRUISE
	if dashing and desired == Vector2.ZERO:
		desired = Vector2(facing, 0.0) * spd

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

	velocity = velocity.lerp(desired, 1.0 - exp(-(14.0 if dashing else responsiveness) * delta))
	position += velocity * delta
	position.x = clampf(position.x, radius, world_width - radius)
	position.y = clampf(position.y, world_top + radius, world_depth - radius)
	if position.y >= world_depth - radius or position.y <= world_top + radius:
		velocity.y = 0.0
	if position.x <= radius or position.x >= world_width - radius:
		velocity.x = 0.0

	var drain := (1.2 + 0.02 * base_radius) * drain_mult
	if has_gene(&"stomach"):
		drain *= 0.65
	satiety -= drain * delta
	if satiety <= 0.0:
		die("Đói quá rồi!")
		return

	if absf(velocity.x) > 25.0:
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
	var wag := sin(_t * (6.0 + speed_ratio * 10.0)) * (0.25 + speed_ratio * 0.35)
	var r := radius * (1.0 + 0.12 * _pulse)
	var body := _body_color()
	if invuln > 0.0 and int(_t * 12.0) % 2 == 0:
		body = body.lerp(Color.WHITE, 0.6)
	FishArt.draw(self, r, _face_s, wag, body, body.lerp(Color.WHITE, 0.5), Color(0.08, 0.12, 0.2), "player", _phase, 0.12 + speed_ratio * 0.22)
	if hat != null:
		hat.place(r, _face_s)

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
