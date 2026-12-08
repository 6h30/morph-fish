class_name Ecosystem
extends RefCounted
## Hệ sinh thái trong một ván: mỗi loài có "sức khỏe quần thể" từ 0 đến 1.
## Bị ăn nhiều thì tụt, nghỉ thì từ từ hồi. Về 0 là tuyệt chủng trong ván này:
## loài đó ngừng xuất hiện, không còn lấy được gen của nó, và cá săn thiếu mồi cũng thưa dần.

signal endangered(species: Species)
signal extinct(species: Species)

const REGEN_PER_SEC := 0.006
const WARN_AT := 0.25

var health := {}  # Species -> float
var _warned := {}


func _init() -> void:
	for s in SpeciesDB.ALL:
		health[s] = 1.0


func is_extinct(s: Species) -> bool:
	return health.get(s, 1.0) <= 0.0


func on_eaten(s: Species, by_player: bool) -> void:
	if s.boss or not health.has(s) or is_extinct(s):
		return
	var h: float = maxf(0.0, health[s] - s.fragility * (1.0 if by_player else 0.4))
	health[s] = h
	if h <= 0.0:
		extinct.emit(s)
	elif h < WARN_AT and not _warned.get(s, false):
		_warned[s] = true
		endangered.emit(s)


func tick(delta: float) -> void:
	for s in SpeciesDB.ALL:
		var h: float = health[s]
		if h > 0.0 and h < 1.0:
			health[s] = minf(1.0, h + REGEN_PER_SEC * delta)
			if health[s] > WARN_AT + 0.15:
				_warned[s] = false


## Hệ số nhân tỷ lệ sinh ra của loài: theo quần thể, và với cá săn còn theo lượng mồi còn lại.
func spawn_mult(s: Species) -> float:
	var m: float = health.get(s, 1.0)
	if s.hunts:
		var total := 0.0
		var n := 0
		for o in SpeciesDB.ALL:
			if s.radius > o.radius * SpeciesDB.EAT_RATIO:
				total += health[o]
				n += 1
		if n > 0:
			m *= lerpf(0.25, 1.0, total / n)
	return m
