class_name Event
extends RefCounted
## Sự kiện Giáng Sinh (theo ngày của máy, chạy offline) và màu cá đổi bằng điểm.

const GIFT_EP := 2  # điểm cho mỗi hộp quà nhặt được
## [số hộp cần nhặt, điểm thưởng]; mốc cuối tặng thêm màu cá riêng.
const MILESTONES := [[10, 60], [25, 150], [50, 300]]
const XMAS_SKIN := "noel"

## id -> [tên, giá, dịch màu (0..1), độ đậm, độ sáng]. Giá -1 = chỉ có qua sự kiện.
const SKINS := {
	"": ["Cam gốc", 0, 0.0, 1.0, 1.0],
	"pink": ["Hồng san hô", 150, 0.84, 0.9, 1.05],
	"mint": ["Xanh ngọc", 300, 0.36, 1.0, 1.0],
	"blue": ["Xanh biển", 450, 0.50, 1.05, 1.0],
	"purple": ["Tím đêm", 600, 0.68, 1.0, 0.95],
	"gold": ["Vàng ròng", 900, 0.075, 1.15, 1.3],
	"noel": ["Đỏ Giáng Sinh", -1, 0.91, 1.3, 1.0],
}

## Phụ kiện Giáng Sinh: id -> [tên, số hộp quà cần nhặt để mở]. Đã mở thì giữ luôn, mùa sau vẫn đeo được.
const ACCS := {
	"": ["Không đeo", 0],
	"hat": ["Mũ Noel", 1],
	"scarf": ["Khăn quàng", 3],
	"antler": ["Sừng tuần lộc", 10],
	"nose": ["Mũi đỏ", 20],
}

const SHADER := """
shader_type canvas_item;
uniform float hue = 0.0;
uniform float sat = 1.0;
uniform float val = 1.0;
vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}
vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	vec3 h = rgb2hsv(c.rgb);
	h.x = fract(h.x + hue);
	h.y = clamp(h.y * sat, 0.0, 1.0);
	h.z = clamp(h.z * val, 0.0, 1.0);
	COLOR = vec4(hsv2rgb(h), c.a);
}
"""


## 15/12 đến hết 5/1. Thử ngoài mùa: --xmas, tắt: --noxmas.
static func xmas() -> bool:
	var args := OS.get_cmdline_user_args()
	if args.has("--xmas"):
		return true
	if args.has("--noxmas"):
		return false
	var d := Time.get_date_dict_from_system()
	return (d.month == 12 and d.day >= 15) or (d.month == 1 and d.day <= 5)


## Mùa hiện tại (tháng 1 còn thuộc mùa của năm trước); sang mùa mới thì đếm lại từ đầu.
static func refresh() -> void:
	if not xmas():
		return
	var d := Time.get_date_dict_from_system()
	var season: int = d.year - (1 if d.month == 1 else 0)
	unlock_accs()  # giữ lại món đã đủ hộp trước khi sang mùa mới đếm lại
	if Save.xmas_season != season:
		Save.xmas_season = season
		Save.xmas_gifts = 0
		Save.save_data()


static func unlocked(id: String) -> bool:
	return id == "" or (id == "hat" and xmas()) or Save.accs.has(id) or Save.xmas_gifts >= ACCS[id][1]


## Phụ kiện đang đeo. Chưa chọn gì thì trong mùa Giáng Sinh cá được đội mũ.
static func worn() -> String:
	if Save.acc == "auto":
		return "hat" if xmas() else ""
	return Save.acc if ACCS.has(Save.acc) else ""


## Ghi lại các phụ kiện đã đủ hộp quà; trả về tên món vừa mở (rỗng nếu không có).
static func unlock_accs() -> String:
	var got := ""
	for id: String in ACCS:
		if id != "" and not Save.accs.has(id) and Save.xmas_gifts >= ACCS[id][1]:
			Save.accs.append(id)
			got = ACCS[id][0]
	if got != "":
		Save.save_data()
	return got


## Nhặt một hộp quà; trả về điểm thưởng mốc vừa đạt (0 nếu chưa tới mốc).
static func collect() -> int:
	Save.xmas_gifts += 1
	Save.ep += GIFT_EP
	for i in MILESTONES.size():
		if Save.xmas_gifts == MILESTONES[i][0]:
			Save.ep += MILESTONES[i][1]
			if i == MILESTONES.size() - 1 and not Save.skins.has(XMAS_SKIN):
				Save.skins.append(XMAS_SKIN)
			Save.save_data()
			return MILESTONES[i][1]
	return 0


static func material(id: String) -> ShaderMaterial:
	if id == "" or not SKINS.has(id):
		return null
	var sh := Shader.new()
	sh.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("hue", SKINS[id][2])
	m.set_shader_parameter("sat", SKINS[id][3])
	m.set_shader_parameter("val", SKINS[id][4])
	return m
