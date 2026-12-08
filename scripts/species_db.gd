class_name SpeciesDB
extends RefCounted
## Danh sách loài cá của M1. Sau này chuyển sang file .tres nếu cần.

## Cá A ăn được cá B khi bán kính A lớn hơn B ít nhất tỷ lệ này.
const EAT_RATIO := 1.15

static var ALL: Array[Species] = _build()
static var BOSSES: Array[Species] = _build_bosses()


static func _make(n: String, r: float, col: Color, bel: Color, wander: float, flee: float, chase: float, sight: float, hunts: bool, school: int, dmin: float, dmax: float, weight: float, gene: StringName, frag: float = 0.1) -> Species:
	var s := Species.new()
	s.display_name = n
	s.radius = r
	s.color = col
	s.belly = bel
	s.wander_speed = wander
	s.flee_speed = flee
	s.chase_speed = chase
	s.sight = sight
	s.hunts = hunts
	s.school_size = school
	s.min_depth_m = dmin
	s.max_depth_m = dmax
	s.spawn_weight = weight
	s.gene = gene
	s.fragility = frag
	return s


static func _build() -> Array[Species]:
	var list: Array[Species] = []
	#                 tên          r    thân                          bụng                          đi   chạy  đuổi sight săn?  bầy  sâu từ-đến  trọng số gen
	list.append(_make("Tép",       11,  Color(0.85, 0.95, 0.65),  Color(1.0, 1.0, 0.85),   90, 230,   0, 260, false, 6,   0, 160, 3.0, &"dash", 0.02))
	list.append(_make("Cá bống",   19,  Color(0.5, 0.85, 0.55),   Color(0.85, 1.0, 0.8),  110, 270,   0, 320, false, 3,   0, 110, 3.0, &"smooth", 0.03))
	list.append(_make("Cá điện",   27,  Color(1.0, 0.9, 0.3),     Color(1.0, 1.0, 0.8),   120, 270,   0, 350, false, 1,  15, 120, 1.2, &"shock", 0.06))
	list.append(_make("Cá nóc",    30,  Color(0.85, 0.7, 0.45),   Color(1.0, 0.95, 0.8),   70, 170,   0, 300, false, 1,   5, 110, 1.2, &"puff", 0.06))
	list.append(_make("Cá vược",   32,  Color(0.45, 0.6, 0.95),   Color(0.8, 0.88, 1.0),  120, 280, 275, 400, true,  1,   8, 160, 2.0, &"jaw", 0.08))
	list.append(_make("Mực",       40,  Color(0.9, 0.5, 0.55),    Color(1.0, 0.85, 0.85), 110, 290,   0, 400, false, 1,  40, 160, 1.0, &"ink", 0.08))
	list.append(_make("Cá thu",    58,  Color(0.7, 0.45, 0.85),   Color(0.9, 0.8, 1.0),   110, 290, 290, 500, true,  1,  30, 160, 1.2, &"stomach", 0.12))
	list.append(_make("Cá mập",   105,  Color(0.5, 0.55, 0.62),   Color(0.85, 0.88, 0.92),100, 300, 305, 650, true,  1,  70, 160, 0.5, &"armor", 0.2))
	return list


static func _boss(n: String, r: float, col: Color, bel: Color, chase: float, sight: float, dmin: float, dmax: float, final: bool) -> Species:
	var b := _make(n, r, col, bel, 120.0, 0.0, chase, sight, true, 1, dmin, dmax, 0.0, &"", 0.0)
	b.boss = true
	b.final_boss = final
	return b


## 3 boss, mỗi boss nằm ở một tầng nước riêng và chỉ xuất hiện một lần mỗi ván.
static func _build_bosses() -> Array[Species]:
	var list: Array[Species] = []
	list.append(_boss("Cá lồng đèn",     140, Color(0.25, 0.2, 0.45),  Color(0.95, 0.65, 0.3),  300, 750,  90, 130, false))
	list.append(_boss("Mực khổng lồ",    170, Color(0.7, 0.18, 0.25),  Color(0.95, 0.6, 0.5),   320, 850, 110, 150, false))
	list.append(_boss("Cá mập khổng lồ", 230, Color(0.22, 0.25, 0.33), Color(0.7, 0.72, 0.8),   330, 950, 130, 160, true))
	return list
