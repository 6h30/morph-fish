class_name LevelDB
extends RefCounted
## Các màn chơi. Mỗi màn là một đoạn độ sâu riêng, cỡ cá khởi đầu riêng và một mục tiêu.
## goal: "size" (lớn đến cỡ n), "eat" (ăn n con), "boss" (hạ boss số `boss` trong SpeciesDB.BOSSES),
## "survive" (sống sót n giây), "golden" (bắt n cá vàng), "protect" (ăn n con, loài `keep` chỉ được ăn `limit` con).
## Sao: 1 = hoàn thành, +1 nếu combo >= COMBO_STAR, +1 nếu xong trong `par` giây
## (màn sống sót: +1 nếu ăn đủ `par` con).

const COMBO_STAR := 5
const WEEKLY := -2  # thử thách tuần
const WEEKLY_REWARD := 150

const LEVELS := [
	{"name": "Vịnh nắng", "from": 0, "to": 25, "start_r": 24.0, "goal": "size", "n": 44, "drain": 0.8, "par": 50.0},
	{"name": "Rạn san hô", "from": 15, "to": 55, "start_r": 32.0, "goal": "size", "n": 60, "drain": 0.9, "par": 110.0},
	{"name": "Hoàng hôn", "from": 45, "to": 95, "start_r": 44.0, "goal": "eat", "n": 25, "drain": 1.0, "par": 90.0},
	{"name": "Biển tối", "from": 80, "to": 135, "start_r": 100.0, "goal": "boss", "boss": 0, "drain": 0.45, "par": 150.0},
	{"name": "Hang mực", "from": 100, "to": 150, "start_r": 122.0, "goal": "boss", "boss": 1, "drain": 0.45, "par": 150.0},
	{"name": "Vực thẳm", "from": 125, "to": 160, "start_r": 160.0, "goal": "boss", "boss": 2, "drain": 0.5, "par": 170.0},
	{"name": "Rong xanh", "from": 10, "to": 50, "start_r": 34.0, "goal": "survive", "n": 60, "drain": 1.4, "par": 20.0},
	{"name": "Bãi cá vàng", "from": 20, "to": 60, "start_r": 40.0, "goal": "golden", "n": 3, "drain": 0.55, "par": 35.0},
	{"name": "Khu bảo tồn", "from": 10, "to": 55, "start_r": 36.0, "goal": "protect", "n": 24, "keep": "Cá bống", "limit": 5, "drain": 0.7, "par": 100.0},
	{"name": "Đêm đói", "from": 50, "to": 100, "start_r": 55.0, "goal": "survive", "n": 75, "drain": 1.6, "par": 25.0},
	{"name": "Dòng vàng", "from": 60, "to": 110, "start_r": 66.0, "goal": "golden", "n": 5, "drain": 0.55, "par": 60.0},
	{"name": "Vườn mực", "from": 45, "to": 100, "start_r": 60.0, "goal": "protect", "n": 35, "keep": "Mực", "limit": 2, "drain": 0.9, "par": 130.0},
]

## Thử thách tuần: mỗi tuần một luật lạ, xoay vòng. `only` = chỉ có các loài này.
const CHALLENGES := [
	{"name": "Tuần đói gấp đôi", "from": 0, "to": 80, "start_r": 30.0, "goal": "eat", "n": 40, "drain": 2.0, "par": 0.0},
	{"name": "Tuần biển tép", "from": 0, "to": 60, "start_r": 28.0, "goal": "eat", "n": 70, "drain": 1.2, "par": 0.0, "only": ["Tép", "Cá vược"]},
	{"name": "Tuần không gen", "from": 0, "to": 100, "start_r": 32.0, "goal": "eat", "n": 45, "drain": 1.0, "par": 0.0, "no_genes": true},
	{"name": "Tuần săn cá mập", "from": 60, "to": 110, "start_r": 90.0, "goal": "size", "n": 140, "drain": 0.8, "par": 0.0},
]


## Số tuần tính từ thứ Hai, theo ngày của máy.
static func week() -> int:
	var day := Time.get_unix_time_from_datetime_string(Time.get_date_string_from_system()) / 86400
	return int((day + 3) / 7)


static func get_level(i: int) -> Dictionary:
	if i == WEEKLY:
		return CHALLENGES[week() % CHALLENGES.size()]
	return LEVELS[i] if i >= 0 else {}


static func goal_text(i: int) -> String:
	var L := get_level(i)
	var t := func(s: String) -> String: return TranslationServer.translate(s)
	match L.goal:
		"size":
			return t.call("Lớn đến cỡ %d") % L.n
		"eat":
			return t.call("Ăn %d con cá") % L.n
		"boss":
			return t.call("Hạ %s") % t.call(SpeciesDB.BOSSES[L.boss].display_name)
		"survive":
			return t.call("Sống sót %d giây") % L.n
		"golden":
			return t.call("Bắt %d cá vàng") % L.n
		"protect":
			return t.call("Ăn %d con, chừa %s") % [L.n, t.call(L.keep)]
	return ""
