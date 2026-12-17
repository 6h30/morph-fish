extends Node2D
## Một ván chơi: cá NPC có AI, 5 vùng nước, 3 boss, hệ sinh thái (ăn quá tay thì loài tuyệt chủng),
## gen, và kết thúc ván bằng điểm tiến hóa để nâng cấp vĩnh viễn ở màn hình chính.

const WORLD_WIDTH := 1440.0
const WORLD_DEPTH := 8000.0
const PX_PER_METER := 50.0
const TARGET_CRITTERS := 32
const DESPAWN_DIST := 2800.0
const ZONES := [
	{"name": "Vùng nắng", "from": 0},
	{"name": "Rạn san hô", "from": 20},
	{"name": "Hoàng hôn", "from": 50},
	{"name": "Biển tối", "from": 90},
	{"name": "Vực thẳm", "from": 130},
]

var fish: Fish
var cam: Camera2D
var eco := Ecosystem.new()
var depth_label: Label
var satiety_bar: ProgressBar
var over_label: Label
var over_panel: Control
var pause_btn: Button
var pause_panel: Control
var mute_btn: Button
var hint_label: Label
var _hint_stage := 0
var _hint_t := 0.0
var _held := 0.0
var over_dark := false
var announce_label: Label
var combo_label: Label
var combo := 0
var _combo_t := 0.0
const COMBO_WINDOW := 2.5
var gene_hud: GeneHud
var hud_card: Panel
var eco_hud: EcoHud
var over_time := -1.0
var run_over := false
var stats := {"eaten": 0, "max_depth": 0.0, "bosses": 0, "max_combo": 0, "combo_bonus": 0}
var _announce_t := 0.0
var _zone_max := -1  # vùng sâu nhất đã tới, chỉ báo khi xuống vùng mới
var _bosses_spawned := {}
var _spawn_timer := 0.0
var _despawn_timer := 0.0
var _bot := OS.get_cmdline_user_args().has("--bot")
var lv := -1  # số màn đang chơi, -1 = lặn vô tận
var L := {}
var band_top := 0.0
var band_bottom := WORLD_DEPTH
var _start_r := Fish.START_RADIUS
var _run_t := 0.0
var goal_label: Label
var retry_btn: Button
var star_row: StarRow
var _bot_log := 0.0
var _mission_ep := 0  # thưởng nhiệm vụ nhận được trong ván này
var _golden := 0  # cá vàng đã bắt
var _kept := 0  # số con loài cần giữ đã lỡ ăn
var _golden_wait := 1.0
var _xmas := false
var _box_wait := 3.0
var _boxes_run := 0
var _revived := false  # mỗi ván chỉ hồi sinh một lần
var _offer: Control


func _ready() -> void:
	randomize()
	Daily.refresh()
	Event.refresh()
	_xmas = Event.xmas()
	var bg := Background.new()
	bg.world_width = WORLD_WIDTH
	bg.world_depth = WORLD_DEPTH
	add_child(bg)

	fish = Fish.new()
	fish.position = Vector2(WORLD_WIDTH * 0.5, 300.0)
	fish.world_width = WORLD_WIDTH
	fish.world_depth = WORLD_DEPTH
	for a in OS.get_cmdline_user_args():  # debug: --at=<mét> đặt cá ở độ sâu cho trước
		if a.begins_with("--at="):
			fish.position.y = a.substr(5).to_float() * 50.0
	lv = -1 if _bot else Save.play_level
	for a in OS.get_cmdline_user_args():  # debug: --level=<số màn, -1 vô tận>
		if a.begins_with("--level="):
			lv = a.substr(8).to_int()
	if lv >= LevelDB.LEVELS.size():
		lv = LevelDB.LEVELS.size() - 1
	L = LevelDB.get_level(lv)
	if not L.is_empty():
		band_top = L.from * PX_PER_METER
		band_bottom = L.to * PX_PER_METER
		fish.position.y = band_top + 300.0
		fish.world_top = band_top
		fish.world_depth = band_bottom
	fish.keep = L.get("keep", "")
	fish.died.connect(_on_player_died)
	fish.ate.connect(_on_player_ate)
	add_child(fish)
	if not _bot:
		_apply_meta_upgrades()
	if not L.is_empty():
		fish.base_radius = L.start_r + (0.0 if _bot else 2.0 * Save.lvl_size)
		fish.drain_mult *= L.drain
	_start_r = fish.base_radius
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			fish.position.y = a.substr(5).to_float() * 50.0

	var bub := FishArt.get_tex("fx_bubble1")
	if bub != null:
		var pr := CPUParticles2D.new()
		pr.texture = bub
		pr.amount = 14
		pr.lifetime = 5.0
		pr.preprocess = 5.0
		pr.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		pr.emission_rect_extents = Vector2(450.0, 20.0)
		pr.position = Vector2(0.0, 700.0)
		pr.direction = Vector2(0.0, -1.0)
		pr.spread = 12.0
		pr.gravity = Vector2.ZERO
		pr.initial_velocity_min = 90.0
		pr.initial_velocity_max = 170.0
		pr.scale_amount_min = 0.2
		pr.scale_amount_max = 0.6
		pr.color = Color(1, 1, 1, 0.55)
		pr.local_coords = false
		pr.z_index = -1
		fish.add_child(pr)

	var pl := FishArt.get_tex("fx_plank1")
	if pl != null:
		var pp := CPUParticles2D.new()
		pp.texture = pl
		pp.amount = 24
		pp.lifetime = 8.0
		pp.preprocess = 8.0
		pp.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		pp.emission_rect_extents = Vector2(500.0, 700.0)
		pp.direction = Vector2(1.0, 0.3)
		pp.spread = 60.0
		pp.gravity = Vector2.ZERO
		pp.initial_velocity_min = 8.0
		pp.initial_velocity_max = 25.0
		pp.scale_amount_min = 0.3
		pp.scale_amount_max = 0.8
		pp.color = Color(1, 1, 1, 0.6)
		pp.local_coords = false
		pp.z_index = -1
		fish.add_child(pp)

	cam = Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 9.0
	cam.position = Vector2(0.0, 250.0)  # nhìn lệch xuống dưới cá một chút
	cam.limit_left = 0
	cam.limit_right = int(WORLD_WIDTH)
	# Khung camera luôn đủ cao (kể cả màn dài, khi thu nhỏ) và không vượt khỏi biển, tránh hở mảng xám.
	var span := 2900.0
	var lo := band_top
	var hi := maxf(band_bottom, band_top + span)
	if hi > WORLD_DEPTH:
		hi = WORLD_DEPTH
		lo = minf(lo, hi - span)
	cam.limit_top = int(lo)
	cam.limit_bottom = int(hi)
	fish.add_child(cam)

	eco.endangered.connect(func(s: Species) -> void:
		_announce(tr("%s sắp tuyệt chủng!") % tr(s.display_name))
		Sfx.play("warn"))
	eco.extinct.connect(func(s: Species) -> void:
		_announce(tr("%s đã tuyệt chủng!") % tr(s.display_name))
		Sfx.play("warn", -3.0, 0.7))

	_build_hud()
	_apply_safe_area()
	_populate_initial()
	Sfx.start_ambient()
	if lv >= 0:
		_announce(tr("Màn %d: %s") % [lv + 1, tr(L.name)])
	elif lv == LevelDB.WEEKLY:
		_announce(tr(L.name))
	if _xmas:
		var sky := CanvasLayer.new()
		sky.layer = 0
		add_child(sky)
		var view := get_viewport_rect().size
		sky.add_child(Snow.new(view.x, view.y))
	if OS.get_cmdline_user_args().has("--eco"):  # debug: xem ô loài nguy cấp
		eco.health[SpeciesDB.ALL[0]] = 0.4
		eco.health[SpeciesDB.ALL[1]] = 0.1
		eco.health[SpeciesDB.ALL[2]] = 0.0
	if OS.get_cmdline_user_args().has("--win"):  # debug: xem màn thắng
		get_tree().create_timer(1.5).timeout.connect(func(): stats.max_combo = 6; _finish("Hoàn thành!", true))


## Nâng cấp vĩnh viễn mua ở màn hình chính có hiệu lực từ đầu ván.
func _apply_meta_upgrades() -> void:
	fish.base_radius = Fish.START_RADIUS + 2.0 * Save.lvl_size
	fish.drain_mult = 1.0 - 0.06 * Save.lvl_hunger
	fish.max_genes = 3 + Save.lvl_slot
	if Save.start_gene != "" and not L.get("no_genes", false):
		fish.add_gene(StringName(Save.start_gene))


## Đẩy phần trên xuống dưới tai thỏ, phần dưới lên khỏi thanh vuốt.
func _apply_safe_area() -> void:
	var s := SafeArea.insets(get_viewport_rect().size)
	gene_hud.safe = s
	for n in [hud_card, depth_label, satiety_bar, goal_label]:
		n.position.y += s.x
	eco_hud.position.y += s.x
	for c: Control in [pause_btn, combo_label, announce_label]:
		c.offset_top += s.x
		c.offset_bottom += s.x
	hint_label.offset_top -= s.y
	hint_label.offset_bottom -= s.y


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)

	# Một khung duy nhất: mục tiêu, thanh no, độ sâu và cỡ.
	var card := Panel.new()
	card.position = Vector2(14, 14)
	card.size = Vector2(560, 150)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cs := StyleBoxFlat.new()
	cs.bg_color = Color(0.03, 0.12, 0.24, 0.66)
	cs.border_color = Color(0.02, 0.07, 0.16, 0.95)
	cs.set_border_width_all(4)
	cs.set_corner_radius_all(24)
	card.add_theme_stylebox_override("panel", cs)
	hud.add_child(card)
	hud_card = card

	depth_label = Label.new()
	depth_label.position = Vector2(32, 108)
	depth_label.add_theme_font_size_override("font_size", 28)
	Fonts.display(depth_label)
	hud.add_child(depth_label)

	satiety_bar = ProgressBar.new()
	satiety_bar.position = Vector2(30, 76)
	satiety_bar.custom_minimum_size = Vector2(528, 26)
	satiety_bar.size = Vector2(528, 26)
	satiety_bar.max_value = Fish.MAX_SATIETY
	satiety_bar.show_percentage = false
	var fill: StyleBox = StyleBoxFlat.new()
	fill.bg_color = Color(1.0, 0.65, 0.2)
	fill.set_corner_radius_all(8)
	var back: StyleBox = StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.35)
	back.set_corner_radius_all(8)
	var bt := FishArt.get_tex("ui_bar_back")
	var ft := FishArt.get_tex("ui_bar_fill")
	if bt != null and ft != null:
		back = StyleBoxTexture.new()
		back.texture = bt
		fill = StyleBoxTexture.new()
		fill.texture = ft
		for sb: StyleBoxTexture in [back, fill]:
			sb.texture_margin_left = 24
			sb.texture_margin_right = 24
		satiety_bar.size = Vector2(528, 30)
	satiety_bar.add_theme_stylebox_override("fill", fill)
	satiety_bar.add_theme_stylebox_override("background", back)
	hud.add_child(satiety_bar)

	goal_label = Label.new()
	goal_label.position = Vector2(32, 18)
	goal_label.add_theme_font_size_override("font_size", 32)
	goal_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4))
	Fonts.display(goal_label)
	hud.add_child(goal_label)

	eco_hud = EcoHud.new()
	eco_hud.eco = eco
	eco_hud.position = Vector2(14, 174)
	hud.add_child(eco_hud)

	gene_hud = GeneHud.new()
	gene_hud.fish = fish
	gene_hud.taken.connect(func() -> void:
		if not _bot:
			_mission_reward(Daily.progress("gene")))
	hud.add_child(gene_hud)
	fish.ui_blocker = Callable(gene_hud, "is_over_ui")
	_build_pause(hud)

	announce_label = Label.new()
	announce_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	announce_label.offset_top = 380
	announce_label.offset_bottom = 470
	announce_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	announce_label.add_theme_font_size_override("font_size", 40)
	announce_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	announce_label.add_theme_constant_override("outline_size", 8)
	announce_label.modulate.a = 0.0
	var ab := FishArt.get_tex("ui_banner")
	if ab != null:
		var np := NinePatchRect.new()
		np.texture = ab
		np.patch_margin_left = 70
		np.patch_margin_right = 70
		np.patch_margin_top = 70
		np.patch_margin_bottom = 70
		np.show_behind_parent = true
		np.set_anchors_preset(Control.PRESET_CENTER)
		np.anchor_left = 0.5
		np.anchor_right = 0.5
		np.anchor_top = 0.5
		np.anchor_bottom = 0.5
		np.offset_left = -300.0
		np.offset_right = 300.0
		np.offset_top = -55.0
		np.offset_bottom = 55.0
		announce_label.add_child(np)
		announce_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		announce_label.add_theme_color_override("font_color", Color(0.06, 0.15, 0.3))
		announce_label.remove_theme_color_override("font_outline_color")
		announce_label.add_theme_constant_override("outline_size", 0)
	Fonts.display(announce_label)
	hud.add_child(announce_label)

	combo_label = Label.new()
	combo_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	combo_label.offset_top = 236
	combo_label.offset_bottom = 316
	combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combo_label.pivot_offset = Vector2(360, 40)
	combo_label.add_theme_font_size_override("font_size", 44)
	combo_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	combo_label.add_theme_color_override("font_outline_color", Color(0.3, 0.1, 0.0, 0.9))
	combo_label.add_theme_constant_override("outline_size", 10)
	combo_label.modulate.a = 0.0
	Fonts.display(combo_label)
	hud.add_child(combo_label)

	over_panel = Control.new()
	over_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	over_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over_panel.visible = false
	hud.add_child(over_panel)
	var pt := FishArt.get_tex("ui_banner")
	if pt != null:
		var np := NinePatchRect.new()
		np.texture = pt
		np.patch_margin_left = 70
		np.patch_margin_right = 70
		np.patch_margin_top = 70
		np.patch_margin_bottom = 70
		np.set_anchors_preset(Control.PRESET_CENTER)
		np.offset_left = -330.0
		np.offset_right = 330.0
		np.offset_top = -330.0
		np.offset_bottom = 330.0
		over_panel.add_child(np)
		var rt := FishArt.get_tex("ui_btn_retry")
		retry_btn = _over_button("Chơi lại", rt, -310.0, 0.0, 215.0, 56, 36, _replay)
		over_panel.add_child(retry_btn)
		over_panel.add_child(_over_button("Menu", rt, 20.0, 300.0, 215.0, 56, 32, _to_menu))
		star_row = StarRow.new(0, 30.0)
		star_row.set_anchors_preset(Control.PRESET_CENTER_TOP)
		star_row.anchor_top = 0.5
		star_row.anchor_bottom = 0.5
		star_row.offset_left = -96.0
		star_row.offset_right = 96.0
		star_row.offset_top = -385.0
		star_row.offset_bottom = -315.0
		star_row.visible = false
		over_panel.add_child(star_row)
		over_dark = true
	over_label = Label.new()
	over_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	over_label.add_theme_font_size_override("font_size", 40 if over_dark else 46)
	if over_dark:
		over_label.add_theme_color_override("font_color", Color(0.06, 0.15, 0.3))
		over_label.offset_bottom = -90.0
		over_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		over_label.offset_left = 80.0
		over_label.offset_right = -80.0
	else:
		over_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		over_label.add_theme_constant_override("outline_size", 10)
	over_label.visible = false
	hud.add_child(over_label)


func _announce(text: String) -> void:
	announce_label.text = text
	_announce_t = 3.0
	if _bot:
		print("ANNOUNCE ", text)


func _process(delta: float) -> void:
	var depth_m := fish.position.y / PX_PER_METER
	depth_label.text = tr("Sâu %d m  ·  Cỡ %d") % [int(depth_m), int(fish.base_radius)]
	satiety_bar.value = fish.satiety
	_announce_t = maxf(0.0, _announce_t - delta)
	announce_label.modulate.a = clampf(_announce_t, 0.0, 1.0)
	_combo_t = maxf(0.0, _combo_t - delta)
	if _combo_t <= 0.0:
		combo = 0
	combo_label.modulate.a = clampf(_combo_t / 0.5, 0.0, 1.0) if combo >= 2 else 0.0

	var z := clampf(pow(Fish.START_RADIUS / fish.base_radius, 0.45), 0.55, 1.0)
	cam.zoom = cam.zoom.lerp(Vector2.ONE * z, 1.0 - exp(-3.0 * delta))

	_update_hints(delta)
	if not fish.dead and not run_over:
		stats.max_depth = maxf(stats.max_depth, depth_m)
		_run_t += delta
		_update_zone(depth_m)
		_check_boss_spawn(depth_m)
		_update_golden(delta)
		_update_gifts(delta)
		_check_goal()
		eco.tick(delta)
		if _bot:
			_run_bot(delta)
		_resolve_eating()
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_timer = 0.4
			if _critter_count() < TARGET_CRITTERS:
				_spawn_group_offscreen()
		_despawn_timer -= delta
		if _despawn_timer <= 0.0:
			_despawn_timer = 1.0
			_despawn_far()
	elif over_time >= 0.0:
		over_time += delta


## Cập nhật dòng mục tiêu và kiểm tra đã hoàn thành màn chưa (mục tiêu hạ boss xét ở _on_boss_eaten).
func _check_goal() -> void:
	if L.is_empty():
		goal_label.text = "Xuống đáy, hạ vua biển"
		return
	match L.goal:
		"size":
			goal_label.text = tr("Mục tiêu: cỡ %d / %d") % [mini(int(fish.base_radius), L.n), L.n]
			if fish.base_radius >= L.n:
				_win_goal()
		"eat":
			goal_label.text = tr("Mục tiêu: ăn %d / %d") % [mini(stats.eaten, L.n), L.n]
			if stats.eaten >= L.n:
				_win_goal()
		"boss":
			goal_label.text = tr("Mục tiêu: hạ %s") % tr(SpeciesDB.BOSSES[L.boss].display_name)
		"survive":
			goal_label.text = tr("Sống sót: còn %d giây") % maxi(0, ceili(L.n - _run_t))
			if _run_t >= L.n:
				_win_goal()
		"golden":
			goal_label.text = tr("Cá vàng: %d / %d") % [_golden, L.n]
			if _golden >= L.n:
				_win_goal()
		"protect":
			goal_label.text = tr("Ăn %d / %d · %s: %d / %d") % [mini(stats.eaten, L.n), L.n, tr(L.keep), _kept, L.limit]
			if _kept > L.limit:
				fish.die("Bạn đã ăn quá nhiều loài cần giữ!")
			elif stats.eaten >= L.n:
				_win_goal()


func _win_goal() -> void:
	if lv == LevelDB.WEEKLY:
		_finish("Hoàn thành thử thách tuần!", true)
	else:
		_finish(tr("Hoàn thành màn %d!") % (lv + 1), true)


## Màn cá vàng: luôn có đúng một con trong màn, bắt xong thì con mới bơi ra.
func _update_golden(delta: float) -> void:
	if L.is_empty() or L.goal != "golden":
		return
	for n in get_tree().get_nodes_in_group("fish"):
		if n is Critter and n.golden:
			return
	_golden_wait -= delta
	if _golden_wait > 0.0:
		return
	_golden_wait = 2.0
	var c := Critter.new()
	c.setup(SpeciesDB.ALL[1], fish, WORLD_WIDTH, WORLD_DEPTH)
	c.golden = true
	c.y_range = Vector2(band_top + 100.0, band_bottom - 100.0)
	c.radius = 20.0
	c.position = _random_spot(500.0, 800.0)
	add_child(c)


## Một chỗ cách cá người chơi một đoạn, nằm trong màn.
func _random_spot(near: float, far: float) -> Vector2:
	var p := fish.position + Vector2.from_angle(randf() * TAU) * randf_range(near, far)
	p.x = clampf(p.x, 100.0, WORLD_WIDTH - 100.0)
	p.y = clampf(p.y, band_top + 120.0, band_bottom - 120.0)
	return p


## Giáng Sinh: thỉnh thoảng có hộp quà trôi tới, tối đa 3 hộp cùng lúc và 8 hộp mỗi ván.
func _update_gifts(delta: float) -> void:
	if not _xmas:
		return
	var boxes := get_tree().get_nodes_in_group("gifts")
	for box: Node2D in boxes:
		if box.position.distance_to(fish.position) < fish.radius * 1.2 + GiftBox.R:
			box.remove_from_group("gifts")
			box.queue_free()
			_bite_fx(box.position, 40.0)
			Sfx.play("gene", -10.0, 1.5)
			if not _bot:
				var got := Event.collect()
				_announce(tr("Quà Giáng Sinh! +%d") % (got + Event.GIFT_EP))
		elif box.position.distance_to(fish.position) > 1800.0:
			box.remove_from_group("gifts")
			box.queue_free()
	_box_wait -= delta
	if _box_wait > 0.0 or boxes.size() >= 3 or _boxes_run >= 8:
		return
	_box_wait = 9.0
	_boxes_run += 1
	var g := GiftBox.new()
	g.position = _random_spot(350.0, 700.0)
	g.add_to_group("gifts")
	add_child(g)


func _next_level() -> void:
	Save.play_level = mini(lv + 1, LevelDB.LEVELS.size() - 1)
	_replay()


func _unhandled_input(event: InputEvent) -> void:
	if not over_dark and over_time > 0.8 and event is InputEventMouseButton and event.pressed:
		get_tree().change_scene_to_file("res://scenes/menu.tscn")


# --- Tạm dừng, chơi lại, gợi ý ván đầu -------------------------------------

func _over_button(text: String, tex: Texture2D, x0: float, x1: float, y: float, h: float, fs: int, fn: Callable) -> Control:
	var b := Button.new()
	b.set_anchors_preset(Control.PRESET_CENTER)
	b.offset_left = x0
	b.offset_right = x1
	b.offset_top = y
	b.offset_bottom = y + h + 40.0
	b.text = text
	b.add_theme_font_size_override("font_size", fs)
	var col := Color(0.05, 0.2, 0.3)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, col)
	for st in ["normal", "hover", "pressed"]:
		var sb: StyleBox
		if tex != null:
			var tb := StyleBoxTexture.new()
			tb.texture = tex
			tb.modulate_color = Color.WHITE if st != "pressed" else Color(0.8, 0.8, 0.8)
			sb = tb
		else:
			var fb := StyleBoxFlat.new()
			fb.bg_color = Color(0.4, 0.85, 0.8)
			fb.set_corner_radius_all(18)
			sb = fb
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(fn)
	return b


func _replay() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _to_menu() -> void:
	if not _bot:
		Save.save_data()  # giữ tiến độ nhiệm vụ và sổ cá khi bỏ ván giữa chừng
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _build_pause(hud: CanvasLayer) -> void:
	pause_btn = Button.new()
	pause_btn.text = "II"
	pause_btn.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_btn.anchor_left = 1.0
	pause_btn.anchor_right = 1.0
	pause_btn.offset_left = -108.0
	pause_btn.offset_right = -14.0
	pause_btn.offset_top = 14.0
	pause_btn.offset_bottom = 108.0
	pause_btn.add_theme_font_size_override("font_size", 40)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.4)
	sb.set_corner_radius_all(47)
	pause_btn.add_theme_stylebox_override("normal", sb)
	pause_btn.add_theme_stylebox_override("hover", sb)
	pause_btn.add_theme_stylebox_override("pressed", sb)
	pause_btn.pressed.connect(func() -> void: _set_pause(true))
	hud.add_child(pause_btn)

	pause_panel = Control.new()
	pause_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_panel.visible = false
	hud.add_child(pause_panel)
	var shade := ColorRect.new()
	shade.color = Color(0, 0.05, 0.15, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_panel.add_child(shade)
	var tex := FishArt.get_tex("ui_btn_play")
	pause_panel.add_child(_over_button("Tiếp tục", tex, -250.0, 250.0, -230.0, 90, 44, func() -> void: _set_pause(false)))
	mute_btn = _over_button("", tex, -250.0, 250.0, -70.0, 90, 40, _toggle_mute)
	pause_panel.add_child(mute_btn)
	pause_panel.add_child(_over_button("Về menu", tex, -250.0, 250.0, 90.0, 90, 40, _to_menu))
	_refresh_mute()

	hint_label = Label.new()
	hint_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint_label.anchor_left = 0.0
	hint_label.anchor_right = 1.0
	hint_label.offset_left = 30.0
	hint_label.offset_right = -30.0
	hint_label.offset_top = -330.0
	hint_label.offset_bottom = -220.0
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.add_theme_font_size_override("font_size", 32)
	hint_label.add_theme_color_override("font_color", Color.WHITE)
	var hb := StyleBoxFlat.new()
	hb.bg_color = Color(0.0, 0.1, 0.25, 0.75)
	hb.set_corner_radius_all(20)
	hb.content_margin_left = 18
	hb.content_margin_right = 18
	hint_label.add_theme_stylebox_override("normal", hb)
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_label.visible = false
	hud.add_child(hint_label)


func _set_pause(on: bool) -> void:
	if run_over:
		return
	get_tree().paused = on
	pause_panel.visible = on
	if on:
		pause_panel.move_to_front()  # để banner thông báo không đè lên nút
	pause_btn.visible = not on


func _toggle_mute() -> void:
	Save.muted = not Save.muted
	Sfx.muted = Save.muted
	if Save.muted:
		Sfx.stop_ambient()
	else:
		Sfx.start_ambient()
	Save.save_data()
	_refresh_mute()


func _refresh_mute() -> void:
	mute_btn.text = "Âm thanh: TẮT" if Save.muted else "Âm thanh: BẬT"


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and not _bot:
		Save.save_data()
	# Mất tiêu điểm (cuộc gọi, về màn hình chủ) thì tự tạm dừng.
	if (what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED) and not _bot and not run_over and pause_panel != null \
			and not Services.ad_showing and not is_instance_valid(_offer):
		_set_pause(true)


## Gợi ý ngắn cho người chơi mới ở ván đầu, mỗi gợi ý chỉ hiện một lần.
func _update_hints(delta: float) -> void:
	if _bot or Save.tutorial_done or run_over:
		return
	_hint_t += delta
	match _hint_stage:
		0:
			if _hint_t > 1.0:
				_show_hint("Chạm và kéo ngón tay để bơi")
				_hint_stage = 1
				_hint_t = 0.0
		1:
			if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				_held += delta
			if _held > 1.5 or _hint_t > 12.0:
				_show_hint("Viền XANH: ăn được.  Dấu ! đỏ: chạy đi!")
				_hint_stage = 2
				_hint_t = 0.0
		2:
			if _hint_t > 7.0 or stats.eaten >= 2:
				_show_hint("")
				_hint_stage = 3
				_hint_t = 0.0
		3:
			if fish.satiety < Fish.MAX_SATIETY * 0.6:
				_show_hint("Thanh cam là độ no. Hết thanh là chết đói, hãy ăn tiếp!")
				_hint_stage = 4
				_hint_t = 0.0
		4:
			if _hint_t > 6.0:
				_show_hint("")
				_hint_stage = 5
				Save.tutorial_done = true
				Save.save_data()


func _show_hint(text: String) -> void:
	hint_label.text = text
	hint_label.visible = text != ""


# --- Vùng nước và boss ---------------------------------------------------

func _update_zone(depth_m: float) -> void:
	var idx := 0
	for i in ZONES.size():
		if depth_m >= ZONES[i].from:
			idx = i
	if idx > _zone_max:
		if _zone_max >= 0:
			_announce(ZONES[idx].name)
			Sfx.play("zone", -10.0)
		_zone_max = idx


func _check_boss_spawn(depth_m: float) -> void:
	for b in SpeciesDB.BOSSES:
		if _bosses_spawned.has(b):
			continue
		if not L.is_empty():
			# Trong màn chỉ có boss của mục tiêu, và nó chỉ hiện khi cá bạn đã khá lớn.
			if not (L.goal == "boss" and SpeciesDB.BOSSES[L.boss] == b) or fish.radius < b.radius / SpeciesDB.EAT_RATIO * 0.85:
				continue
		elif depth_m < b.min_depth_m - 10.0:
			continue
		_bosses_spawned[b] = true
		var c := Critter.new()
		c.setup(b, fish, WORLD_WIDTH, WORLD_DEPTH)
		var y := randf_range(b.min_depth_m * PX_PER_METER + 150.0, b.max_depth_m * PX_PER_METER - 150.0)
		if absf(y - fish.position.y) < 700.0:
			y = minf(fish.position.y + 900.0, minf(b.max_depth_m * PX_PER_METER, band_bottom) - 100.0)
		y = clampf(y, band_top + 150.0, band_bottom - 100.0)
		if not L.is_empty():  # xuất hiện ở đầu bên kia của màn, cách xa người chơi
			y = clampf(fish.position.y + (1000.0 if fish.position.y < (band_top + band_bottom) * 0.5 else -1000.0), band_top + 120.0, band_bottom - 120.0)
		c.position = Vector2(randf_range(200.0, WORLD_WIDTH - 200.0), y)
		add_child(c)
		_announce(tr("%s xuất hiện!") % tr(b.display_name))
		Sfx.play("boss")


# --- Ăn nhau -------------------------------------------------------------

func _can_eat(big: Node2D, small: Node2D) -> bool:
	var ratio: float = big.eat_ratio if big == fish else SpeciesDB.EAT_RATIO
	if big.radius < small.radius * ratio:
		return false
	return big.is_hunter and big.stun <= 0.0


func _resolve_eating() -> void:
	var all := get_tree().get_nodes_in_group("fish")
	for i in all.size():
		var a: Node2D = all[i]
		if a.is_queued_for_deletion():
			continue
		for j in range(i + 1, all.size()):
			var b: Node2D = all[j]
			if b.is_queued_for_deletion() or a.is_queued_for_deletion():
				continue
			var big := a
			var small := b
			if b.radius > a.radius:
				big = b
				small = a
			if not _can_eat(big, small):
				continue
			# Miệng ở phía trước: chỉ cần chạm vào quanh thân con lớn.
			if big.global_position.distance_to(small.global_position) < big.radius * 0.9 + small.radius * 0.2:
				_eat(big, small)


func _eat(big: Node2D, small: Node2D) -> void:
	if small == fish:
		if fish.try_armor():
			Sfx.play("armor")
			big.stun = 1.5  # giáp chống được cú đớp và làm kẻ săn choáng
			return
		fish.die("Bị cá lớn ăn mất!")
		return
	small.remove_from_group("fish")
	small.queue_free()
	var sp: Species = small.species if small is Critter else null
	if sp != null:
		eco.on_eaten(sp, big == fish)
	if big == fish:
		fish.eat(small.radius, sp)
		_bite_fx(small.global_position, small.radius)
		_combo_t = COMBO_WINDOW
		combo += 1
		stats.max_combo = maxi(stats.max_combo, combo)
		var cpitch := 1.0 + minf(combo - 1, 8) * 0.06
		Sfx.play("eat", -8.0, clampf(40.0 / maxf(small.radius, 8.0), 0.6, 1.6) * cpitch)
		if combo >= 2:
			# Ăn liền tay: thêm độ no và điểm tiến hóa, chữ nảy lên cho đã mắt.
			fish.satiety = minf(Fish.MAX_SATIETY, fish.satiety + minf(combo - 1, 6) * 1.5)
			if combo >= 3:
				stats.combo_bonus += 1
			combo_label.text = "COMBO x%d" % combo
			combo_label.scale = Vector2.ONE * 1.5
			combo_label.create_tween().tween_property(combo_label, "scale", Vector2.ONE, 0.2)
			if combo in [5, 10, 15]:
				Sfx.play("gene", -10.0, 1.3)
		stats.eaten += 1
		if small is Critter and small.golden:
			_golden += 1
			fish.satiety = Fish.MAX_SATIETY
			_announce(tr("Bắt được cá vàng! %d / %d") % [_golden, L.n])
			Sfx.play("win", -6.0, 1.4)
		if L.get("goal", "") == "protect" and sp != null and sp.display_name == L.keep:
			_kept += 1
			if _kept <= L.limit:
				_announce(tr("Đừng ăn %s! %d / %d") % [tr(L.keep), _kept, L.limit])
				Sfx.play("warn")
		if not _bot and sp != null:
			var res := Daily.on_eat(sp.display_name)
			_mission_reward(res[0] + Daily.progress("combo", combo, true))
			if res[1] and not sp.boss:
				_announce(tr("Loài mới trong sổ: %s") % tr(sp.display_name))
		if sp != null and sp.boss:
			_on_boss_eaten(sp)


## Tia sáng nhỏ nở ra rồi tan tại chỗ vừa ăn.
func _bite_fx(pos: Vector2, r: float) -> void:
	var t := FishArt.get_tex("fx_bite")
	if t == null:
		return
	var sp := Sprite2D.new()
	sp.texture = t
	sp.position = pos
	sp.z_index = 5
	var base := clampf(r / 40.0, 0.4, 2.5)
	sp.scale = Vector2.ONE * base * 0.4
	add_child(sp)
	var tw := sp.create_tween()
	tw.set_parallel(true)
	tw.tween_property(sp, "scale", Vector2.ONE * base * 1.1, 0.35)
	tw.tween_property(sp, "modulate:a", 0.0, 0.35)
	tw.chain().tween_callback(sp.queue_free)


func _on_boss_eaten(b: Species) -> void:
	stats.bosses += 1
	if not _bot:
		Save.boss_kills += 1
	if not L.is_empty():
		if L.goal == "boss" and SpeciesDB.BOSSES[L.boss] == b:
			_finish(tr("Hạ gục %s!") % tr(b.display_name), true)
		return
	if b.final_boss:
		_finish("Chiến thắng! Bạn đã nuốt vua biển!", true)
		return
	_announce(tr("Hạ gục %s!") % tr(b.display_name))
	Sfx.play("win", -4.0)
	# Phần thưởng: một gen ngẫu nhiên chưa có.
	var pool: Array[StringName] = []
	for id: StringName in GeneDB.BY_ID:
		if not fish.has_gene(id):
			pool.append(id)
	if not pool.is_empty():
		gene_hud.offer_id = &""
		gene_hud.offer(pool[randi() % pool.size()])


func _on_player_ate(species: Species) -> void:
	if species == null or species.gene == &"":
		return
	if L.get("no_genes", false):
		return
	if not _bot:
		Save.add_discovered(species.gene)
	if fish.has_gene(species.gene):
		return
	# Lần đầu có gen thì chắc chắn được đề nghị, sau đó chỉ một nửa số lần ăn.
	if fish.genes.is_empty() or randf() < 0.5:
		gene_hud.offer(species.gene)


## Báo ngay khi vừa xong một nhiệm vụ ngày (điểm đã được cộng).
func _mission_reward(points: int) -> void:
	if points <= 0:
		return
	_mission_ep += points
	_announce(tr("Xong nhiệm vụ ngày! +%d điểm") % points)
	Sfx.play("win", -8.0, 1.2)


## Câu khích lệ khi thua: còn thiếu bao nhiêu nữa.
func _missing_text() -> String:
	if L.is_empty():
		return ""
	match L.goal:
		"eat":
			return tr("Còn %d con nữa là qua màn!") % maxi(1, L.n - stats.eaten)
		"size":
			return tr("Còn %d cỡ nữa là qua màn!") % maxi(1, L.n - int(fish.base_radius))
		"survive":
			return tr("Chỉ còn %d giây nữa thôi!") % maxi(1, ceili(L.n - _run_t))
		"golden":
			return tr("Còn %d cá vàng nữa là qua màn!") % maxi(1, L.n - _golden)
		"protect":
			return tr("Còn %d con nữa là qua màn!") % maxi(1, L.n - stats.eaten)
	return tr("Lớn thêm rồi quay lại hạ nó!")


func _on_player_died(reason: String) -> void:
	if not _revived and not _bot and not run_over and Services.ad_ready():
		_offer_revive(reason)
	else:
		_finish(reason, false)


## Hỏi trước khi tính điểm: xem quảng cáo để bơi tiếp, hay dừng ở đây.
func _offer_revive(reason: String) -> void:
	_revived = true
	_announce_t = 0.0
	announce_label.modulate.a = 0.0
	get_tree().paused = true
	pause_btn.visible = false
	_offer = Control.new()
	_offer.process_mode = Node.PROCESS_MODE_ALWAYS
	_offer.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_panel.get_parent().add_child(_offer)
	var shade := ColorRect.new()
	shade.color = Color(0, 0.05, 0.15, 0.75)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_offer.add_child(shade)
	var title := Label.new()
	title.text = tr(reason) + "\n" + _missing_text()
	title.set_anchors_preset(Control.PRESET_CENTER)
	title.offset_left = -330.0
	title.offset_right = 330.0
	title.offset_top = -330.0
	title.offset_bottom = -130.0
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 40)
	_offer.add_child(title)
	var tex := FishArt.get_tex("ui_btn_play")
	_offer.add_child(_over_button("Xem video để hồi sinh", tex, -290.0, 290.0, -60.0, 100, 38, func() -> void:
		Services.show_ad(func(ok: bool) -> void:
			_close_offer()
			if ok:
				_revive()
			else:
				_finish(reason, false))))
	_offer.add_child(_over_button("Thôi, xem kết quả", tex, -230.0, 230.0, 120.0, 70, 30, func() -> void:
		if Services.ad_showing:
			return
		_close_offer()
		_finish(reason, false)))


func _close_offer() -> void:
	_offer.queue_free()
	get_tree().paused = false


func _revive() -> void:
	fish.dead = false
	fish.visible = true
	fish.add_to_group("fish")
	fish.satiety = Fish.MAX_SATIETY
	fish.invuln = 3.0
	if L.get("goal", "") == "protect":
		_kept = mini(_kept, L.limit)
	pause_btn.visible = true
	_announce(tr("Bơi tiếp nào!"))


## Sau ván: xem quảng cáo để nhận thêm đúng số điểm vừa kiếm được.
func _add_double_button(ep: int) -> void:
	if ep <= 0 or not Services.ad_ready():
		return
	var tex := FishArt.get_tex("ui_btn_play")
	var holder: Array[Button] = []
	var b: Button = _over_button(tr("Xem video: thêm %d điểm") % ep, tex, -270.0, 270.0, 350.0, 64, 30, func() -> void:
		holder[0].disabled = true
		Services.show_ad(func(ok: bool) -> void:
			if ok:
				Save.ep += ep
				Save.save_data()
				Sfx.play("gene")
				holder[0].text = tr("Đã nhận thêm %d điểm") % ep
			else:
				holder[0].disabled = false))
	holder.append(b)
	over_panel.add_child(b)


## Kết thúc ván: tính điểm tiến hóa, lưu, hiện tổng kết.
func _finish(reason: String, victory: bool) -> void:
	if run_over:
		return
	run_over = true
	pause_btn.visible = false
	Sfx.stop_ambient()
	Sfx.play("win" if victory else "die")
	var depth_m := int(stats.max_depth)
	var size_gain := int(fish.base_radius - _start_r)
	var depth_gain := depth_m - int(L.get("from", 0))
	var win_bonus := 300 if victory else 0
	var star_count := 0
	var new_stars := 0
	if lv >= 0:
		win_bonus = 0
		if victory:
			star_count = 1
			if stats.max_combo >= LevelDB.COMBO_STAR:
				star_count += 1
			if (stats.eaten >= L.par) if L.goal == "survive" else (_run_t <= L.par):
				star_count += 1
			var old := int(Save.stars[lv])
			new_stars = maxi(0, star_count - old)
			win_bonus = (80 + 40 * lv if old == 0 else 30 + 10 * lv) + 20 * new_stars
	var ep := int(depth_gain * 0.4 + size_gain * 0.8 + stats.bosses * 60 + stats.eaten * 0.2 + stats.combo_bonus + win_bonus)
	if _bot:
		print("BOT END: %s lv=%d t=%.0fs r=%.1f depth=%dm eaten=%d bosses=%d ep=%d stars=%d genes=%s" % [reason, lv, _run_t, fish.base_radius, depth_m, stats.eaten, stats.bosses, ep, star_count, fish.genes])
		get_tree().quit()
		return
	if lv == LevelDB.WEEKLY:
		win_bonus = 0
		var week := LevelDB.week()
		if Save.week_seen != week:
			Save.week_seen = week
			Save.week_best = 0
		Save.week_best = maxi(Save.week_best, stats.eaten)
		if victory and Save.week_done != week:
			Save.week_done = week
			Save.ep += LevelDB.WEEKLY_REWARD
	if victory and lv != -1:
		_mission_reward(Daily.progress("win"))
	if lv >= 0 and victory:
		Save.stars[lv] = maxi(int(Save.stars[lv]), star_count)
	if victory and lv >= 0 and lv + 1 < LevelDB.LEVELS.size() and retry_btn != null:
		retry_btn.text = "Màn tiếp"
		for c in retry_btn.pressed.get_connections():
			retry_btn.pressed.disconnect(c.callable)
		retry_btn.pressed.connect(_next_level)
	if star_row != null and lv >= 0 and victory:
		star_row.count = star_count
		star_row.visible = over_dark
		star_row.queue_redraw()
	Save.ep += ep
	Save.runs += 1
	if Save.runs >= 2:
		Save.tutorial_done = true
	Save.best_depth = maxi(Save.best_depth, depth_m)
	Save.best_size = maxi(Save.best_size, int(fish.base_radius))
	Save.save_data()
	if lv == -1:
		Services.submit(Services.BOARD_DEPTH, Save.best_depth)
	var total_stars := 0
	for s in Save.stars:
		total_stars += int(s)
	Services.submit(Services.BOARD_STARS, total_stars)
	_add_double_button(ep)
	var tail := "" if over_dark else tr("\n\nChạm để về màn hình chính")
	var sub := ""
	if lv >= 0 and victory:
		var third := "\nSao thêm: combo x%d · ăn %d con" if L.goal == "survive" else "\nSao thêm: combo x%d · dưới %d giây"
		sub = tr(third) % [LevelDB.COMBO_STAR, int(L.par)]
	elif victory and lv == LevelDB.WEEKLY:
		sub = tr("\nThưởng tuần này đã vào túi!")
	elif not victory and not L.is_empty():
		sub = "\n" + _missing_text()
	if _mission_ep > 0:
		sub += tr("\nThưởng nhiệm vụ: +%d") % _mission_ep
	over_label.text = tr("%s%s\n\nCỡ %d · sâu %d m\nĐã ăn %d · combo cao nhất x%d\n\n+%d điểm tiến hóa%s") % [tr(reason), sub, int(fish.base_radius), depth_m, stats.eaten, stats.max_combo, ep, tail]
	over_label.visible = true
	over_panel.visible = over_dark
	over_time = 0.0


# --- Sinh cá -------------------------------------------------------------

func _critter_count() -> int:
	return get_tree().get_nodes_in_group("fish").size() - (0 if fish.dead else 1)


func _pick_species(depth_m: float) -> Species:
	var cands: Array[Species] = []
	for s in SpeciesDB.ALL:
		if depth_m >= s.min_depth_m and depth_m <= s.max_depth_m and not eco.is_extinct(s) and (not L.has("only") or s.display_name in L.only):
			cands.append(s)
	if cands.is_empty():  # tầng này không có loài được phép thì lấy tép
		return SpeciesDB.ALL[0]
	# Luôn có một phần số cá mới là thứ người chơi ăn được, để không bị đói vô vọng.
	if randf() < 0.6:
		var edible: Array[Species] = []
		for s in cands:
			if fish.radius > s.radius * fish.eat_ratio:
				edible.append(s)
		if not edible.is_empty():
			cands = edible
	var total := 0.0
	for s in cands:
		total += s.spawn_weight * eco.spawn_mult(s)
	if total <= 0.0:
		return cands[0]
	var roll := randf() * total
	for s in cands:
		roll -= s.spawn_weight * eco.spawn_mult(s)
		if roll <= 0.0:
			return s
	return cands[0]


func _spawn_group(pos: Vector2) -> void:
	var s := _pick_species(pos.y / PX_PER_METER)
	for i in s.school_size:
		var c := Critter.new()
		c.setup(s, fish, WORLD_WIDTH, WORLD_DEPTH)
		var offset := Vector2.ZERO
		if s.school_size > 1:
			offset = Vector2(randf_range(-70.0, 70.0), randf_range(-70.0, 70.0))
		c.position = pos + offset
		add_child(c)


func _spawn_group_offscreen() -> void:
	var view_half := get_viewport_rect().size * 0.5 / cam.zoom.y
	var dist := view_half.length() + randf_range(80.0, 600.0)
	var pos := fish.position + Vector2.from_angle(randf() * TAU) * dist
	pos.x = clampf(pos.x, 60.0, WORLD_WIDTH - 60.0)
	pos.y = clampf(pos.y, band_top + 60.0, band_bottom - 60.0)
	# Sau khi bị kẹp vào biên mà vẫn nằm trong khung nhìn thì bỏ qua.
	if absf(pos.x - fish.position.x) < view_half.x + 100.0 and absf(pos.y - fish.position.y) < view_half.y + 100.0:
		return
	_spawn_group(pos)


func _populate_initial() -> void:
	# Đầu ván luôn có mồi gần cá để không bị đói ngay.
	for i in 3:
		var near := fish.position + Vector2.from_angle(randf() * TAU) * randf_range(350.0, 650.0)
		near.x = clampf(near.x, 80.0, WORLD_WIDTH - 80.0)
		var s := SpeciesDB.ALL[i % 2]
		for k in s.school_size:
			var c := Critter.new()
			c.setup(s, fish, WORLD_WIDTH, WORLD_DEPTH)
			c.position = near + Vector2(randf_range(-70.0, 70.0), randf_range(-70.0, 70.0))
			add_child(c)
	for i in 14:
		var y_lo := maxf(band_top + 120.0, fish.position.y - 900.0) if not L.is_empty() else 120.0
		var y_hi := minf(band_bottom - 120.0, fish.position.y + 1800.0) if not L.is_empty() else 2600.0
		var pos := Vector2(randf_range(80.0, WORLD_WIDTH - 80.0), randf_range(y_lo, maxf(y_lo + 1.0, y_hi)))
		if pos.distance_to(fish.position) < 350.0:
			continue
		_spawn_group(pos)


func _despawn_far() -> void:
	for n: Node2D in get_tree().get_nodes_in_group("fish"):
		if n is Critter and not n.species.boss and n.global_position.distance_to(fish.global_position) > DESPAWN_DIST:
			n.remove_from_group("fish")
			n.queue_free()


## Bot thử nghiệm: chạy khỏi cá lớn, đuổi cá nhỏ gần nhất ăn được. Chỉ bật bằng --bot.
func _run_bot(delta: float) -> void:
	var best: Node2D = null
	var best_d := INF
	var danger: Node2D = null
	var danger_d := 500.0
	for n: Node2D in get_tree().get_nodes_in_group("fish"):
		if n == fish:
			continue
		if L.get("goal", "") == "protect" and n is Critter and n.species.display_name == L.keep:
			continue
		var d := n.global_position.distance_to(fish.global_position)
		if n.is_hunter and n.radius > fish.radius * SpeciesDB.EAT_RATIO + 2.0:
			if d < danger_d:
				danger = n
				danger_d = d
		elif fish.radius > n.radius * SpeciesDB.EAT_RATIO + 1.0 and (d * (0.2 if n is Critter and n.golden else 1.0)) < best_d:
			best = n
			best_d = d * (0.2 if n is Critter and n.golden else 1.0)
	if danger != null:
		fish.bot_target = fish.global_position + (fish.global_position - danger.global_position).normalized() * 300.0
	elif best != null and best_d < 900.0:
		fish.bot_target = best.global_position
	else:
		fish.bot_target = fish.global_position + Vector2(randf_range(-150, 150), randf_range(-50, 50))
	if gene_hud.offer_id != &"" and not OS.get_cmdline_user_args().has("--noaccept"):
		gene_hud.accept_offer(0)
	if danger != null and danger_d < 280.0:
		for i in fish.genes.size():
			fish.activate(i)
	_bot_log -= delta
	if _bot_log <= 0.0:
		_bot_log = 5.0
		print("BOT r=%.1f satiety=%.0f depth=%dm critters=%d genes=%s" % [fish.radius, fish.satiety, int(fish.position.y / PX_PER_METER), _critter_count(), fish.genes])
