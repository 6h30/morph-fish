class_name Daily
extends RefCounted
## Lý do quay lại mỗi ngày: 3 nhiệm vụ đổi theo ngày của máy, quà điểm danh 7 ngày, sổ cá.
## Chạy offline, lưu chung trong Save. Lỡ ngày không bị phạt: bậc quà giữ nguyên.

const REWARD := 40  # điểm mỗi nhiệm vụ
const NEW_SPECIES := 10  # điểm lần đầu ăn được một loài
const GIFTS := [20, 30, 40, 50, 60, 80, 120]

# id -> [số cần đạt, câu mô tả]
const POOL := {
	"eat": [60, "Ăn %d con cá"],
	"shrimp": [30, "Ăn %d con tép"],
	"goby": [12, "Ăn %d con cá bống"],
	"puffer": [3, "Ăn %d con cá nóc"],
	"combo": [8, "Đạt combo x%d"],
	"win": [2, "Thắng %d màn"],
	"gene": [2, "Nhận %d gen"],
}
const SPECIES_MISSION := {"Tép": "shrimp", "Cá bống": "goby", "Cá nóc": "puffer"}


static func today() -> String:
	return Time.get_date_string_from_system()


## Sang ngày mới thì chọn lại 3 nhiệm vụ (cùng ngày luôn ra cùng bộ).
static func refresh() -> void:
	var d := today()
	if Save.mission_day == d and Save.missions.size() == 3:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = d.hash()
	var ids: Array = POOL.keys()
	Save.missions = []
	for i in 3:
		Save.missions.append({"id": ids.pop_at(rng.randi() % ids.size()), "prog": 0})
	Save.mission_day = d
	Save.save_data()


static func need(m: Dictionary) -> int:
	return POOL[m.id][0]


static func done_count() -> int:
	refresh()
	var n := 0
	for m: Dictionary in Save.missions:
		if int(m.prog) >= need(m):
			n += 1
	return n


## Cộng tiến độ; trả về số điểm thưởng nếu vừa hoàn thành nhiệm vụ. `best` = lấy mức cao nhất thay vì cộng dồn.
static func progress(id: String, value: int = 1, best := false) -> int:
	for m: Dictionary in Save.missions:
		if m.id != id or int(m.prog) >= need(m):
			continue
		m.prog = mini(need(m), maxi(int(m.prog), value) if best else int(m.prog) + value)
		if int(m.prog) >= need(m):
			Save.ep += REWARD
			Save.save_data()
			return REWARD
	return 0


## Ghi một con cá vừa ăn vào sổ. Trả về [điểm thưởng nhiệm vụ, có phải loài mới không].
static func on_eat(species_name: String) -> Array:
	var is_new := not Save.book.has(species_name)
	Save.book[species_name] = int(Save.book.get(species_name, 0)) + 1
	if is_new:
		Save.ep += NEW_SPECIES
		Save.save_data()
	var got := progress("eat")
	if SPECIES_MISSION.has(species_name):
		got += progress(SPECIES_MISSION[species_name])
	return [got, is_new]


static func gift_ready() -> bool:
	return today() > Save.gift_day


static func gift_amount() -> int:
	return GIFTS[Save.gift_step % GIFTS.size()]


static func claim_gift() -> void:
	if not gift_ready():
		return
	Save.ep += gift_amount()
	Save.gift_step = (Save.gift_step + 1) % GIFTS.size()
	Save.gift_day = today()
	Save.save_data()
