extends Node
## Dữ liệu lưu giữa các ván (autoload "Save"): điểm tiến hóa, gen đã gặp, nâng cấp vĩnh viễn.

const PATH := "user://morphfish.json"
const MAX_SIZE_LVL := 5
const MAX_HUNGER_LVL := 4
const MAX_SLOT_LVL := 1
const GENE_COST := 40
const SLOT_COST := 150

var ep := 0
var discovered: Array = []  # id gen (chuỗi) đã từng gặp khi ăn
var owned_start: Array = []  # gen đã mua để xuất phát
var start_gene := ""
var lvl_size := 0
var lvl_hunger := 0
var lvl_slot := 0
var best_depth := 0
var best_size := 0
var boss_kills := 0
var runs := 0
var tutorial_done := false
var muted := false
var lang := ""  # "" = theo ngôn ngữ máy, "vi" hoặc "en"
var stars: Array = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]  # sao đã đạt ở từng màn (0 = chưa qua)
var book: Dictionary = {}  # tên loài -> số con đã ăn
var mission_day := ""
var missions: Array = []  # [{id, prog}]
var gift_day := ""
var gift_step := 0
var skins: Array = [""]  # màu cá đã có
var skin := ""
var accs: Array = []  # phụ kiện Giáng Sinh đã mở
var acc := "auto"
var xmas_season := 0
var xmas_gifts := 0
var week_done := -1  # tuần đã nhận thưởng thử thách
var week_seen := -1  # tuần của kỷ lục thử thách
var week_best := 0
var play_level := 0  # màn sắp chơi: 0..11, -1 = lặn vô tận, -2 = thử thách tuần (không lưu)


func _ready() -> void:
	load_data()


func level_unlocked(i: int) -> bool:
	if i < 0:  # lặn vô tận mở sau khi qua màn 2
		return int(stars[1]) > 0
	return i == 0 or int(stars[i - 1]) > 0


## Màn nên chơi tiếp: màn đầu tiên chưa qua (hoặc màn cuối).
func next_level() -> int:
	for i in stars.size():
		if int(stars[i]) == 0:
			return i
	return stars.size() - 1


func size_cost() -> int:
	return 25 * (lvl_size + 1)


func hunger_cost() -> int:
	return 30 * (lvl_hunger + 1)


func buy_skin(id: String) -> void:
	var price: int = Event.SKINS[id][1]
	if not skins.has(id):
		if price < 0 or not _spend(price):
			return
		skins.append(id)
	skin = id
	save_data()


func add_discovered(id: StringName) -> void:
	if not discovered.has(String(id)):
		discovered.append(String(id))
		save_data()


func _spend(cost: int) -> bool:
	if ep < cost:
		return false
	ep -= cost
	save_data()
	return true


func buy_size() -> bool:
	if lvl_size >= MAX_SIZE_LVL or not _spend(size_cost()):
		return false
	lvl_size += 1
	save_data()
	return true


func buy_hunger() -> bool:
	if lvl_hunger >= MAX_HUNGER_LVL or not _spend(hunger_cost()):
		return false
	lvl_hunger += 1
	save_data()
	return true


func buy_slot() -> bool:
	if lvl_slot >= MAX_SLOT_LVL or not _spend(SLOT_COST):
		return false
	lvl_slot += 1
	save_data()
	return true


func buy_start_gene(id: String) -> bool:
	if owned_start.has(id) or not discovered.has(id) or not _spend(GENE_COST):
		return false
	owned_start.append(id)
	start_gene = id
	save_data()
	return true


func toggle_start_gene(id: String) -> void:
	if owned_start.has(id):
		start_gene = "" if start_gene == id else id
		save_data()


func save_data() -> void:
	var d := {
		"ep": ep, "discovered": discovered, "owned_start": owned_start, "start_gene": start_gene,
		"lvl_size": lvl_size, "lvl_hunger": lvl_hunger, "lvl_slot": lvl_slot,
		"tutorial_done": tutorial_done, "muted": muted, "lang": lang, "best_depth": best_depth, "best_size": best_size, "boss_kills": boss_kills, "runs": runs, "stars": stars,
		"book": book, "mission_day": mission_day, "missions": missions, "gift_day": gift_day, "gift_step": gift_step,
		"skins": skins, "skin": skin, "accs": accs, "acc": acc, "xmas_season": xmas_season, "xmas_gifts": xmas_gifts, "week_done": week_done, "week_seen": week_seen, "week_best": week_best,
	}
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


func load_data() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return
	var d: Variant = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return
	ep = int(d.get("ep", 0))
	discovered = d.get("discovered", [])
	owned_start = d.get("owned_start", [])
	start_gene = String(d.get("start_gene", ""))
	lvl_size = int(d.get("lvl_size", 0))
	lvl_hunger = int(d.get("lvl_hunger", 0))
	lvl_slot = int(d.get("lvl_slot", 0))
	best_depth = int(d.get("best_depth", 0))
	best_size = int(d.get("best_size", 0))
	boss_kills = int(d.get("boss_kills", 0))
	runs = int(d.get("runs", 0))
	tutorial_done = bool(d.get("tutorial_done", false))
	muted = bool(d.get("muted", false))
	lang = String(d.get("lang", ""))
	book = d.get("book", {})
	mission_day = String(d.get("mission_day", ""))
	missions = d.get("missions", [])
	gift_day = String(d.get("gift_day", ""))
	gift_step = int(d.get("gift_step", 0))
	skins = d.get("skins", [""])
	skin = String(d.get("skin", ""))
	accs = d.get("accs", [])
	acc = String(d.get("acc", "auto"))
	xmas_season = int(d.get("xmas_season", 0))
	xmas_gifts = int(d.get("xmas_gifts", 0))
	week_done = int(d.get("week_done", -1))
	week_seen = int(d.get("week_seen", -1))
	week_best = int(d.get("week_best", 0))
	var st: Array = d.get("stars", [])
	for i in mini(st.size(), stars.size()):
		stars[i] = int(st[i])
