class_name GeneDB
extends RefCounted
## 8 gen của M2. Mỗi loài cá cho một gen (xem SpeciesDB).

static var BY_ID: Dictionary = _build()


static func get_gene(id: StringName) -> Gene:
	return BY_ID[id]


static func _make(id: StringName, n: String, lbl: String, d: String, act: bool, cd: float, dur: float, col: Color) -> Gene:
	var g := Gene.new()
	g.id = id
	g.display_name = n
	g.label = lbl
	g.desc = d
	g.active = act
	g.cooldown = cd
	g.duration = dur
	g.color = col
	return g


static func _build() -> Dictionary:
	var d := {}
	for g: Gene in [
		_make(&"dash", "Búng tép", "Búng", "Bấm để lao vút một đoạn ngắn", true, 5.0, 0.35, Color(0.85, 0.95, 0.55)),
		_make(&"smooth", "Vảy trơn", "Vảy", "Bơi nhanh hơn 12%", false, 0.0, 0.0, Color(0.5, 0.85, 0.55)),
		_make(&"jaw", "Hàm rộng", "Hàm", "Ăn được cả cá chỉ nhỏ hơn mình một chút", false, 0.0, 0.0, Color(0.45, 0.6, 0.95)),
		_make(&"stomach", "Dạ dày bền", "Dạ", "Đói chậm hơn 35%", false, 0.0, 0.0, Color(0.7, 0.45, 0.85)),
		_make(&"armor", "Giáp sần", "Giáp", "Tự chống một cú đớp chí mạng, 25 giây mới hồi", false, 25.0, 0.0, Color(0.55, 0.6, 0.7)),
		_make(&"shock", "Giật điện", "Điện", "Bấm để làm choáng cá xung quanh 2,5 giây", true, 9.0, 0.0, Color(1.0, 0.9, 0.2)),
		_make(&"puff", "Phồng gai", "Gai", "Bấm để phồng to 3 giây, đổi lại bơi chậm", true, 12.0, 3.0, Color(0.9, 0.7, 0.4)),
		_make(&"ink", "Phun mực", "Mực", "Bấm để phun màn mực, cá săn không thấy bạn trong đó", true, 10.0, 5.0, Color(0.85, 0.4, 0.6)),
	]:
		d[g.id] = g
	return d
