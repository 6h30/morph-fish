class_name LevelDB
extends RefCounted
## Các màn chơi. Mỗi màn là một đoạn độ sâu riêng, cỡ cá khởi đầu riêng và một mục tiêu.
## goal: "size" (lớn đến cỡ n), "eat" (ăn n con), "boss" (hạ boss số `boss` trong SpeciesDB.BOSSES).
## Sao: 1 = hoàn thành, +1 nếu combo >= COMBO_STAR, +1 nếu xong trong `par` giây.

const COMBO_STAR := 5

const LEVELS := [
	{"name": "Vịnh nắng", "from": 0, "to": 25, "start_r": 24.0, "goal": "size", "n": 44, "drain": 0.8, "par": 50.0},
	{"name": "Rạn san hô", "from": 15, "to": 55, "start_r": 32.0, "goal": "size", "n": 60, "drain": 0.9, "par": 110.0},
	{"name": "Hoàng hôn", "from": 45, "to": 95, "start_r": 44.0, "goal": "eat", "n": 25, "drain": 1.0, "par": 90.0},
	{"name": "Biển tối", "from": 80, "to": 135, "start_r": 100.0, "goal": "boss", "boss": 0, "drain": 0.45, "par": 150.0},
	{"name": "Hang mực", "from": 100, "to": 150, "start_r": 122.0, "goal": "boss", "boss": 1, "drain": 0.45, "par": 150.0},
	{"name": "Vực thẳm", "from": 125, "to": 160, "start_r": 160.0, "goal": "boss", "boss": 2, "drain": 0.5, "par": 170.0},
]


static func goal_text(i: int) -> String:
	var L: Dictionary = LEVELS[i]
	match L.goal:
		"size":
			return TranslationServer.translate("Lớn đến cỡ %d") % L.n
		"eat":
			return TranslationServer.translate("Ăn %d con cá") % L.n
		"boss":
			return TranslationServer.translate("Hạ %s") % TranslationServer.translate(SpeciesDB.BOSSES[L.boss].display_name)
	return ""
