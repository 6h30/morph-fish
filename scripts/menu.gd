extends Control
## Màn hình chính: xem điểm tiến hóa, mua nâng cấp vĩnh viễn, bắt đầu ván mới.

var _box: VBoxContainer
var _page := 0
var _swimmers: Node2D
var _dim: ColorRect

const LEVEL_ART := ["fish_tep", "fish_noc", "fish_thu", "boss_longden", "boss_muc", "boss_map",
	"fish_dien", "fish_bong", "fish_bong", "fish_vuoc", "fish_tep", "fish_muc"]
const REVIEW_URL := "https://apps.apple.com/app/id6844440855?action=write-review"

var _tab := 0  # chọn màn: 0 = màn 1-6, 1 = màn 7-12
const INK := Color(0.02, 0.07, 0.16)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():  # debug: --page=<0 chính, 1 tiến hóa, 2 chọn màn>
		if a.begins_with("--page="):
			_page = a.substr(7).to_int()
	theme = Theme.new()
	theme.default_font_size = 30

	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.16, 0.28)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	if ResourceLoader.exists("res://art/bg_ocean.png"):
		var pic := TextureRect.new()
		pic.texture = load("res://art/bg_ocean.png")
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		add_child(pic)
		var shade := ColorRect.new()
		shade.color = Color(0.0, 0.05, 0.15, 0.35)
		shade.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(shade)

	Event.refresh()
	_add_swimmers()
	if Event.xmas():
		add_child(Snow.new(get_viewport_rect().size.x, get_viewport_rect().size.y))
	_dim = ColorRect.new()  # trang phụ tối hơn và không có cá bơi để chữ dễ đọc
	_dim.color = Color(0.0, 0.05, 0.14, 0.55)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	# iPad: khung rộng hơn 720 thì giữ nội dung ở giữa, rộng như trên iPhone
	var side := 28 + int(maxf(0.0, get_viewport_rect().size.x - 720.0) * 0.5)
	margin.add_theme_constant_override("margin_left", side)
	margin.add_theme_constant_override("margin_right", side)
	var safe := SafeArea.insets(get_viewport_rect().size)
	margin.add_theme_constant_override("margin_top", 24 + int(safe.x))
	margin.add_theme_constant_override("margin_bottom", 24 + int(safe.y))
	add_child(margin)

	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 14)
	margin.add_child(_box)
	Daily.refresh()
	if Save.next_level() >= 6:
		_tab = 1
	_refresh()
	# Người mới chơi ván đầu trước đã, từ lần sau mới mời nhận quà.
	if (Save.runs > 0 and _page == 0 and Daily.gift_ready()) or OS.get_cmdline_user_args().has("--gift"):
		_show_gift()


func _label(text: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	if size >= 30:
		Fonts.display(l)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _style(col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(22)
	sb.border_color = INK
	sb.set_border_width_all(5)
	sb.border_width_bottom = 10  # viền đáy dày tạo cảm giác nút nổi
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	return sb


func _button(text: String, enabled: bool, on_press: Callable, height := 84, size := 28, accent := false) -> Button:
	var b := Button.new()
	var base := Color(1.0, 0.62, 0.15) if accent else Color(0.14, 0.42, 0.6)
	var skin := FishArt.get_tex("ui_btn_play") if accent else null
	if skin != null:
		for st in ["normal", "hover", "pressed"]:
			var tb := StyleBoxTexture.new()
			tb.texture = skin
			tb.modulate_color = Color.WHITE if st == "normal" else (Color(1.1, 1.1, 1.1) if st == "hover" else Color(0.8, 0.8, 0.8))
			b.add_theme_stylebox_override(st, tb)
		b.add_theme_color_override("font_color", Color(0.05, 0.2, 0.3))
		b.add_theme_color_override("font_hover_color", Color(0.05, 0.2, 0.3))
		b.add_theme_color_override("font_pressed_color", Color(0.05, 0.2, 0.3))
	else:
		b.add_theme_stylebox_override("normal", _style(base))
		b.add_theme_stylebox_override("hover", _style(base.lightened(0.12)))
		b.add_theme_stylebox_override("pressed", _style(base.darkened(0.15)))
	b.add_theme_stylebox_override("disabled", _style(Color(0.09, 0.2, 0.32)))
	if skin == null:
		b.add_theme_color_override("font_color", Color.WHITE)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.6))
	b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.75))
	b.text = text
	b.disabled = not enabled
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_font_size_override("font_size", size)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.pressed.connect(on_press)
	return b


func _refresh() -> void:
	for c in _box.get_children():
		c.queue_free()
	_swimmers.visible = _page == 0
	_dim.visible = _page != 0
	if _page == 0:
		_build_home()
	elif _page == 1:
		_build_evolve()
	elif _page == 3:
		_build_missions()
	elif _page == 4:
		_build_book()
	elif _page == 5:
		_build_skins()
	elif _page == 6:
		_build_xmas()
	elif _page == 7:
		_build_weekly()
	else:
		_build_levels()


func _build_levels() -> void:
	_box.add_child(_label("Chọn màn", 52, Color(1.0, 0.75, 0.3)))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 12)
	_box.add_child(tabs)
	for t in 2:
		var b := _button(tr("Màn %d–%d") % [t * 6 + 1, t * 6 + 6], true, func():
			_tab = t
			_go(2), 74, 30)
		if t == _tab:
			b.add_theme_stylebox_override("normal", _style(Color(0.85, 0.5, 0.08)))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(b)
	for i in range(_tab * 6, _tab * 6 + 6):
		_box.add_child(_level_card(i))
	_box.add_child(_level_card(-1))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_box.add_child(gap)
	_box.add_child(_button("← Quay lại", true, func(): _go(0), 90, 34, true))


## Thẻ màn: ảnh con cá đại diện, tên + mục tiêu, sao hoặc ổ khóa.
func _level_card(i: int) -> Button:
	var open := Save.level_unlocked(i)
	var b := _button("", open, func(): _start(i), 112, 26)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if open and i == Save.next_level():  # màn đang tới lượt: viền cam
		for st in ["normal", "hover"]:
			var sb := _style(Color(0.16, 0.48, 0.68))
			sb.border_color = Color(1.0, 0.66, 0.2)
			b.add_theme_stylebox_override(st, sb)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 18.0
	row.offset_right = -16.0
	row.offset_bottom = -6.0
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)

	var pic := TextureRect.new()
	pic.texture = FishArt.get_tex("fish_player" if i < 0 else LEVEL_ART[i])
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(112, 0)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not open:
		pic.modulate = Color(0.12, 0.18, 0.28)  # chỉ thấy bóng
	row.add_child(pic)

	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", -4)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	var title := _label(tr("Lặn vô tận") if i < 0 else "%d. %s" % [i + 1, tr(LevelDB.LEVELS[i].name)], 34, Color.WHITE if open else Color(0.7, 0.78, 0.86))
	var goal := "Xuống đáy, hạ vua biển" if i < 0 else LevelDB.goal_text(i)
	if not open:
		goal = tr("Qua màn 2 để mở") if i < 0 else tr("Qua màn %d để mở") % i
	var sub := _label(goal, 25, Color(1.0, 0.9, 0.45) if open else Color(0.6, 0.7, 0.8))
	for l: Label in [title, sub]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		texts.add_child(l)

	var mark: Control = null
	if not open:
		mark = LockIcon.new()
	elif i >= 0:
		mark = StarRow.new(int(Save.stars[i]), 17.0)
	if mark != null:
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(mark)
	return b


func _can_buy_something() -> bool:
	if Save.lvl_size < Save.MAX_SIZE_LVL and Save.ep >= Save.size_cost():
		return true
	if Save.lvl_hunger < Save.MAX_HUNGER_LVL and Save.ep >= Save.hunger_cost():
		return true
	return false


func _build_home() -> void:
	var logo_box := Control.new()
	logo_box.custom_minimum_size = Vector2(0, 270 if Event.xmas() else 320)
	_box.add_child(logo_box)
	if ResourceLoader.exists("res://art/logo.png"):
		var logo := TextureRect.new()
		logo.texture = load("res://art/logo.png")
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.set_anchors_preset(Control.PRESET_FULL_RECT)
		logo_box.add_child(logo)
		logo_box.resized.connect(func(): logo.pivot_offset = logo.size * 0.5)
		var tw := logo.create_tween().set_loops()
		tw.tween_property(logo, "scale", Vector2.ONE * 1.04, 1.6).set_trans(Tween.TRANS_SINE)
		tw.tween_property(logo, "scale", Vector2.ONE, 1.6).set_trans(Tween.TRANS_SINE)
		var tr := logo.create_tween().set_loops()
		tr.tween_property(logo, "rotation", 0.025, 2.2).set_trans(Tween.TRANS_SINE)
		tr.tween_property(logo, "rotation", -0.025, 2.2).set_trans(Tween.TRANS_SINE)
	else:
		logo_box.add_child(_label("Morph Fish", 72, Color(1.0, 0.75, 0.3)))

	_add_lang_button(logo_box)
	if OS.get_name() == "iOS" or OS.get_cmdline_user_args().has("--rate"):
		_add_rate_button(logo_box)

	var ep := _label(tr("Điểm tiến hóa: %d") % Save.ep, 38, Color(1.0, 0.92, 0.4))
	ep.add_theme_color_override("font_outline_color", Color(0.0, 0.1, 0.2, 0.9))
	ep.add_theme_constant_override("outline_size", 8)
	_box.add_child(ep)

	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_box.add_child(gap)

	var nl := Save.next_level()
	var play := _button(tr("BƠI!  Màn %d") % (nl + 1), true, func(): _start(nl), 160, 60, true)
	_box.add_child(play)
	play.resized.connect(func(): play.pivot_offset = play.size * 0.5)
	var pt := play.create_tween().set_loops()
	pt.tween_property(play, "scale", Vector2.ONE * 1.05, 0.7).set_trans(Tween.TRANS_SINE)
	pt.tween_property(play, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)

	var evo_text := tr("TIẾN HÓA") + ("  +" if _can_buy_something() else "")
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 12)
	_box.add_child(row2)
	var maps := _button("CÁC MÀN", true, func(): _go(2), 96, 32)
	maps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(maps)
	var evo := _button(evo_text, true, func(): _go(1), 96, 32)
	evo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(evo)
	var row3 := HBoxContainer.new()
	row3.add_theme_constant_override("separation", 12)
	_box.add_child(row3)
	var mis := _button(tr("NHIỆM VỤ %d/3") % Daily.done_count(), true, func(): _go(3), 96, 32)
	mis.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row3.add_child(mis)
	var book := _button("SỔ CÁ", true, func(): _go(4), 96, 32)
	book.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row3.add_child(book)
	var row4 := HBoxContainer.new()
	row4.add_theme_constant_override("separation", 12)
	_box.add_child(row4)
	var week_text := tr("THỬ THÁCH TUẦN") + ("  ✓" if Save.week_done == LevelDB.week() else "")
	for item: Array in [[week_text, func(): _go(7)], [tr("MÀU CÁ"), func(): _go(5)]]:
		var b := _button(item[0], true, item[1], 80, 26)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row4.add_child(b)
	if Event.xmas() or not Save.accs.is_empty():
		var x := _button(tr("PHỤ KIỆN GIÁNG SINH: %d hộp quà") % Save.xmas_gifts, true, func(): _go(6), 80, 30)
		x.add_theme_stylebox_override("normal", _style(Color(0.75, 0.13, 0.17)))
		x.add_theme_stylebox_override("hover", _style(Color(0.85, 0.18, 0.22)))
		_box.add_child(x)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 14)
	_box.add_child(spacer)


## Nút đổi ngôn ngữ ở góc phải trên; chữ trên nút là ngôn ngữ sẽ chuyển sang.
func _add_lang_button(parent: Control) -> void:
	var b := _button("VI" if Lang.is_english() else "EN", true, func():
		Lang.toggle()
		_go(0), 70, 28)
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	b.offset_left = -88.0
	b.offset_right = 0.0
	b.offset_bottom = 70.0
	parent.add_child(b)


func _build_evolve() -> void:
	_box.add_child(_label("Tiến hóa", 56, Color(1.0, 0.75, 0.3)))
	_box.add_child(_label(tr("Điểm tiến hóa: %d") % Save.ep, 40, Color(1.0, 0.92, 0.4)))

	# Ba nâng cấp vĩnh viễn trên một hàng.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_box.add_child(row)
	var size_max := Save.lvl_size >= Save.MAX_SIZE_LVL
	row.add_child(_upgrade("Cá to hơn", "%d/%d" % [Save.lvl_size, Save.MAX_SIZE_LVL], Save.size_cost(), size_max, func(): _buy(Save.buy_size), "fish_player"))
	var hun_max := Save.lvl_hunger >= Save.MAX_HUNGER_LVL
	row.add_child(_upgrade("Đói chậm", "%d/%d" % [Save.lvl_hunger, Save.MAX_HUNGER_LVL], Save.hunger_cost(), hun_max, func(): _buy(Save.buy_hunger), "gene_stomach"))
	var slot_max := Save.lvl_slot >= Save.MAX_SLOT_LVL
	row.add_child(_upgrade("Ô gen 4", "%d/%d" % [Save.lvl_slot, Save.MAX_SLOT_LVL], Save.SLOT_COST, slot_max, func(): _buy(Save.buy_slot), "ui_slot_frame"))

	_box.add_child(_label("Gen xuất phát", 30, Color(0.85, 0.95, 1.0)))
	_box.add_child(_label("Ăn cá mang gen trong màn để mở khóa", 24, Color(0.75, 0.85, 0.95)))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_box.add_child(grid)
	for id: StringName in GeneDB.BY_ID:
		grid.add_child(_gene_button(id))

	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_box.add_child(gap)
	_box.add_child(_button("← Quay lại", true, func(): _go(0), 100, 36, true))


func _go(page: int) -> void:
	Sfx.play("click")
	_page = page
	_refresh()


## Cá và bong bóng trôi phía sau giao diện cho màn hình có sức sống.
func _add_swimmers() -> void:
	var layer := Node2D.new()
	_swimmers = layer
	add_child(layer)
	# [hình, bán kính, tốc độ, độ sâu y, hướng, độ mờ]
	var cast := [
		["fish_map", 170.0, 22.0, 930.0, -1.0, 0.35],
		["fish_thu", 62.0, 55.0, 1090.0, 1.0, 0.55],
		["fish_tep", 20.0, 70.0, 560.0, -1.0, 0.9],
		["fish_tep", 18.0, 62.0, 620.0, -1.0, 0.9],
		["fish_tep", 22.0, 66.0, 585.0, -1.0, 0.9],
		["fish_bong", 40.0, 48.0, 800.0, 1.0, 0.8],
		["fish_vuoc", 52.0, 40.0, 1180.0, -1.0, 0.7],
		["fish_player", 62.0, 70.0, 700.0, 1.0, 1.0],
	]
	for c in cast:
		layer.add_child(MenuFish.new().setup(c[0], c[1], c[2], c[3], c[4], c[5]))
	var tex := FishArt.get_tex("fx_bubble1")
	if tex != null:
		var p := CPUParticles2D.new()
		p.texture = tex
		p.position = Vector2(360, get_viewport_rect().size.y + 20.0)
		p.amount = 22
		p.lifetime = 9.0
		p.preprocess = 9.0
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(360, 10)
		p.direction = Vector2(0, -1)
		p.spread = 8.0
		p.gravity = Vector2.ZERO
		p.initial_velocity_min = 60.0
		p.initial_velocity_max = 130.0
		p.scale_amount_min = 0.15
		p.scale_amount_max = 0.45
		p.color = Color(1, 1, 1, 0.5)
		layer.add_child(p)


func _upgrade(title: String, lvl: String, cost: int, maxed: bool, on_press: Callable, icon_file: String) -> Button:
	var txt := "%s\n%s\n%s" % [tr(title), lvl, tr("TỐI ĐA") if maxed else tr("%d điểm") % cost]
	var b := _button(txt, not maxed and Save.ep >= cost, on_press, 220, 24)
	b.icon = FishArt.get_tex(icon_file)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


func _gene_button(id: StringName) -> Button:
	var key := String(id)
	var tex := FishArt.get_tex("gene_%s" % key)
	var b: Button
	if not Save.discovered.has(key):
		b = _button("?", false, func(): pass, 170, 48)
	elif Save.owned_start.has(key):
		var chosen := Save.start_gene == key
		b = _button("ĐÃ CHỌN" if chosen else "", true, func(): _toggle_gene(key), 170, 22)
		if chosen:
			b.add_theme_stylebox_override("normal", _style(Color(1.0, 0.62, 0.15)))
	else:
		b = _button("%d" % Save.GENE_COST, Save.ep >= Save.GENE_COST, func(): _buy_gene(key), 170, 26)
	if tex != null and Save.discovered.has(key):
		b.icon = tex
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


func _species_for_gene(id: StringName) -> String:
	for s in SpeciesDB.ALL:
		if s.gene == id:
			return s.display_name
	return "?"


func _buy(fn: Callable) -> void:
	fn.call()
	_refresh()


func _buy_gene(key: String) -> void:
	Save.buy_start_gene(key)
	_refresh()


func _toggle_gene(key: String) -> void:
	Save.toggle_start_gene(key)
	_refresh()


func _start(level := 0) -> void:
	Save.play_level = level
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _back_to_home() -> void:
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_box.add_child(gap)
	_box.add_child(_button("← Quay lại", true, func(): _go(0), 90, 34, true))


func _panel(col: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := _style(col)
	sb.content_margin_top = 14
	sb.content_margin_bottom = 18
	p.add_theme_stylebox_override("panel", sb)
	return p


func _build_missions() -> void:
	_box.add_child(_label("Nhiệm vụ hôm nay", 48, Color(1.0, 0.75, 0.3)))
	_box.add_child(_label(tr("Mỗi nhiệm vụ +%d điểm. Mai có bộ mới.") % Daily.REWARD, 26, Color(0.8, 0.9, 1.0)))
	for m: Dictionary in Save.missions:
		var need := Daily.need(m)
		var done := int(m.prog) >= need
		var card := _panel(Color(0.12, 0.45, 0.35) if done else Color(0.12, 0.34, 0.52))
		_box.add_child(card)
		var v := VBoxContainer.new()
		card.add_child(v)
		v.add_child(_label(tr(Daily.POOL[m.id][1]) % need, 34))
		var bar := ProgressBar.new()
		bar.max_value = need
		bar.value = int(m.prog)
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 22)
		var back := StyleBoxFlat.new()
		back.bg_color = Color(0.0, 0.05, 0.12, 0.7)
		back.set_corner_radius_all(10)
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(1.0, 0.7, 0.2)
		fill.set_corner_radius_all(10)
		bar.add_theme_stylebox_override("background", back)
		bar.add_theme_stylebox_override("fill", fill)
		v.add_child(bar)
		v.add_child(_label(tr("Đã xong") if done else "%d / %d" % [int(m.prog), need], 26, Color(1.0, 0.92, 0.4)))
	_back_to_home()


func _build_book() -> void:
	var all: Array[Species] = []
	all.append_array(SpeciesDB.ALL)
	all.append_array(SpeciesDB.BOSSES)
	var found := 0
	for s in all:
		if Save.book.has(s.display_name):
			found += 1
	_box.add_child(_label("Sổ cá", 48, Color(1.0, 0.75, 0.3)))
	_box.add_child(_label(tr("Đã gặp %d / %d loài. Loài mới +%d điểm.") % [found, all.size(), Daily.NEW_SPECIES], 26, Color(0.8, 0.9, 1.0)))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_box.add_child(grid)
	for s in all:
		grid.add_child(_book_card(s))
	_back_to_home()


func _book_card(s: Species) -> PanelContainer:
	var seen := Save.book.has(s.display_name)
	var card := _panel(Color(0.12, 0.34, 0.52) if seen else Color(0.09, 0.2, 0.32))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	card.add_child(v)
	var pic := TextureRect.new()
	pic.texture = FishArt.texture_for(s.display_name)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(0, 92)
	if not seen:
		pic.modulate = Color(0.03, 0.07, 0.14)  # chỉ thấy bóng
	v.add_child(pic)
	v.add_child(_label(s.display_name if seen else "???", 24))
	var info := ""
	if seen:
		info = tr("Đã ăn %d") % int(Save.book[s.display_name])
		if s.gene != &"":
			info += "\n" + tr(GeneDB.get_gene(s.gene).display_name)
	else:
		info = tr("Sâu từ %d m") % int(s.min_depth_m)
	v.add_child(_label(info, 21, Color(1.0, 0.9, 0.45) if seen else Color(0.6, 0.7, 0.8)))
	return card


## Bảng quà điểm danh phủ lên màn chính.
func _show_gift() -> void:
	var layer := ColorRect.new()
	layer.color = Color(0.0, 0.03, 0.1, 0.8)
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var card := _panel(Color(0.1, 0.3, 0.48))
	card.custom_minimum_size = Vector2(640, 0)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)
	v.add_child(_label("Quà hôm nay", 52, Color(1.0, 0.75, 0.3)))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)
	for i in Daily.GIFTS.size():
		var col := Color(0.09, 0.2, 0.32)
		if i < Save.gift_step:
			col = Color(0.12, 0.45, 0.35)
		elif i == Save.gift_step:
			col = Color(0.85, 0.5, 0.08)
		var day := _panel(col)
		day.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		day.add_child(_label(tr("Ngày %d") % (i + 1) + "\n+%d" % Daily.GIFTS[i], 26))
		grid.add_child(day)
	v.add_child(_label("Lỡ một ngày cũng không mất bậc.", 24, Color(0.8, 0.9, 1.0)))
	v.add_child(_button(tr("Nhận +%d điểm") % Daily.gift_amount(), true, func():
		Daily.claim_gift()
		Sfx.play("gene")
		layer.queue_free()
		_refresh(), 130, 40, true))


func _build_weekly() -> void:
	var L := LevelDB.get_level(LevelDB.WEEKLY)
	var week := LevelDB.week()
	_box.add_child(_label("Thử thách tuần", 48, Color(1.0, 0.75, 0.3)))
	_box.add_child(_label(L.name, 40))
	_box.add_child(_label(LevelDB.goal_text(LevelDB.WEEKLY), 30, Color(1.0, 0.92, 0.4)))
	var best := Save.week_best if Save.week_seen == week else 0
	_box.add_child(_label(tr("Kỷ lục tuần này: ăn %d con") % best, 28, Color(0.8, 0.9, 1.0)))
	var done := Save.week_done == week
	_box.add_child(_label(tr("Đã nhận thưởng tuần này") if done else tr("Thưởng %d điểm (mỗi tuần một lần)") % LevelDB.WEEKLY_REWARD, 28, Color(0.8, 0.9, 1.0)))
	_box.add_child(_button("BẮT ĐẦU", true, func(): _start(LevelDB.WEEKLY), 130, 48, true))
	_back_to_home()


func _build_skins() -> void:
	_box.add_child(_label("Màu cá", 48, Color(1.0, 0.75, 0.3)))
	_box.add_child(_label(tr("Điểm tiến hóa: %d") % Save.ep, 34, Color(1.0, 0.92, 0.4)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_box.add_child(grid)
	for id: String in Event.SKINS:
		var price: int = Event.SKINS[id][1]
		var owned := id == "" or Save.skins.has(id)
		var note := tr("ĐANG DÙNG") if Save.skin == id else (tr("Đã có") if owned else (tr("Quà Giáng Sinh") if price < 0 else tr("%d điểm") % price))
		var b := _button("", owned or (price >= 0 and Save.ep >= price), func():
			Save.buy_skin(id)
			_refresh(), 190, 26)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if Save.skin == id:
			b.add_theme_stylebox_override("normal", _style(Color(0.85, 0.5, 0.08)))
		var pic := TextureRect.new()
		pic.texture = FishArt.get_tex("fish_player")
		pic.material = Event.material(id)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.offset_top = 8.0
		pic.offset_bottom = -78.0
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pic)
		var l := _label(tr(Event.SKINS[id][0]) + "\n" + note, 24)
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		l.offset_bottom = -14.0
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
		grid.add_child(b)
	_back_to_home()


func _build_xmas() -> void:
	Event.unlock_accs()
	_box.add_child(_label("Giáng Sinh", 52, Color(1.0, 0.45, 0.4)))

	# Cá 3D xem trước, tự quay đầu qua lại.
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(0, 260)
	_box.add_child(stage)
	var model := Fish3D.new()
	stage.add_child(model)
	var t := [0.0]
	var tw := model.create_tween().set_loops()
	tw.tween_method(func(v: float):
		model.position = Vector2(stage.size.x * 0.5, 140.0)
		model.place(260.0, clampf(sin(v * 0.9) * 2.5, -1.0, 1.0), v * 4.0, 0.12), 0.0, TAU / 0.9 * 2.0, TAU / 0.9 * 2.0)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_box.add_child(grid)
	var worn := Event.worn()
	for id: String in Event.ACCS:
		var open := Event.unlocked(id)
		var note := tr("ĐANG ĐEO") if worn == id else ("" if open else tr("Cần %d hộp quà") % Event.ACCS[id][1])
		var b := _button(tr(Event.ACCS[id][0]) + ("\n" + note if note != "" else ""), open, func():
			Save.acc = id
			Save.save_data()
			for c in _swimmers.get_children():
				if c is MenuFish and c.model != null:
					c.model.set_accessory(id)
			_refresh(), 96, 26)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if worn == id:
			b.add_theme_stylebox_override("normal", _style(Color(0.85, 0.5, 0.08)))
		grid.add_child(b)

	if Event.xmas():
		_box.add_child(_label(tr("Đã nhặt: %d hộp") % Save.xmas_gifts, 34, Color(1.0, 0.92, 0.4)))
		_box.add_child(_label("Bơi vào hộp quà trôi trong mọi màn để nhặt. Sự kiện kéo dài đến hết ngày 5/1.", 22, Color(0.85, 0.93, 1.0)))
		var lines: PackedStringArray = []
		for i in Event.MILESTONES.size():
			var m: Array = Event.MILESTONES[i]
			var line := tr("%d hộp: +%d điểm") % [m[0], m[1]]
			if i == Event.MILESTONES.size() - 1:
				line += " " + tr("và màu cá Đỏ Giáng Sinh")
			if Save.xmas_gifts >= m[0]:
				line += "  ✓"
			lines.append(line)
		_box.add_child(_label("\n".join(lines), 24))
	_back_to_home()


## Đánh giá trên App Store: chỉ là một nút người chơi tự bấm (Apple cấm hộp mời đánh giá tự chế).
func _add_rate_button(parent: Control) -> void:
	var b := _button("★", true, func(): OS.shell_open(REVIEW_URL), 70, 36)
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.set_anchors_preset(Control.PRESET_TOP_LEFT)
	b.offset_right = 88.0
	b.offset_bottom = 70.0
	parent.add_child(b)
