extends Control
## Màn hình chính: xem điểm tiến hóa, mua nâng cấp vĩnh viễn, bắt đầu ván mới.

var _box: VBoxContainer
var _page := 0
var _swimmers: Node2D
var _dim: ColorRect

const LEVEL_ART := ["fish_tep", "fish_noc", "fish_thu", "boss_longden", "boss_muc", "boss_map"]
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

	_add_swimmers()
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
	_refresh()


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
	else:
		_build_levels()


func _build_levels() -> void:
	_box.add_child(_label("Chọn màn", 52, Color(1.0, 0.75, 0.3)))
	for i in LevelDB.LEVELS.size():
		_box.add_child(_level_card(i))
	_box.add_child(_level_card(-1))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_box.add_child(gap)
	_box.add_child(_button("← Quay lại", true, func(): _go(0), 90, 34, true))


## Thẻ màn: ảnh con cá đại diện, tên + mục tiêu, sao hoặc ổ khóa.
func _level_card(i: int) -> Button:
	var open := Save.level_unlocked(i)
	var b := _button("", open, func(): _start(i), 124, 26)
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
	logo_box.custom_minimum_size = Vector2(0, 340)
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
