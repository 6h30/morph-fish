class_name MenuFish
extends Node2D
## Cá trang trí ở màn hình chính: bơi ngang, thân uốn theo sóng, ra khỏi màn thì quay lại từ phía kia.

var key := "fish_tep"
var radius := 30.0
var speed := 60.0
var dir := 1.0
var bob := 18.0
var base_y := 600.0
var _t := randf() * 10.0
var _phase := randf() * 6.0
var _face := 1.0
var hat: SantaHat


func setup(k: String, r: float, spd: float, y: float, d: float, alpha := 1.0) -> MenuFish:
	key = k
	radius = r
	speed = spd
	base_y = y
	dir = d
	_face = d
	modulate.a = alpha
	position = Vector2(randf_range(0.0, 720.0), y)
	bob = r * 0.35
	return self


func _ready() -> void:
	if key == "fish_player":
		material = Event.material(Save.skin)
		if Event.xmas():
			hat = SantaHat.new()
			add_child(hat)


func _process(delta: float) -> void:
	_t += delta
	_phase += delta * (3.5 + speed * 0.025)
	_face = move_toward(_face, dir, delta * 5.0)
	position.x += dir * speed * delta
	position.y = base_y + sin(_t * 0.8) * bob
	rotation = cos(_t * 0.8) * 0.06 * dir
	var margin := radius * 2.2
	if dir > 0.0 and position.x > 720.0 + margin:
		position.x = -margin
	elif dir < 0.0 and position.x < -margin:
		position.x = 720.0 + margin
	queue_redraw()


func _draw() -> void:
	FishArt.draw(self, radius, _face, 0.0, Color.WHITE, Color.WHITE, Color(0, 0, 0, 0), key, _phase, 0.18)
	if hat != null:
		hat.place(radius, _face)
