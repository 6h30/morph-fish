class_name GeneHud
extends Node2D
## Giao diện gen nằm trong CanvasLayer: 3 ô gen ở góc dưới phải (chạm ô để dùng gen chủ động),
## cùng khung đề nghị nhận gen mới ở trên. Tự xử lý chạm để dùng được nhiều ngón cùng lúc.

const SLOT_R := 54.0
const OFFER_TIME := 8.0

var fish: Fish
var offer_id: StringName = &""
var offer_t := 0.0
var picking := false  # đang chọn ô gen để thay
var toast := ""
var toast_t := 0.0
var safe := Vector2.ZERO  # lề an toàn (trên, dưới)


func _vp() -> Vector2:
	return get_viewport_rect().size


func slot_center(i: int) -> Vector2:
	var vp := _vp()
	return Vector2(vp.x - 84.0, vp.y - safe.y - 130.0 - i * 134.0)


func offer_rect() -> Rect2:
	var vp := _vp()
	return Rect2(vp.x * 0.5 - 270.0, 252.0 + safe.x, 540.0, 175.0)


func pause_rect() -> Rect2:
	return Rect2(_vp().x - 112.0, 10.0 + safe.x, 104.0, 104.0)


func is_over_ui(p: Vector2) -> bool:
	if pause_rect().grow(10.0).has_point(p):
		return true
	for i in fish.max_genes:
		if p.distance_to(slot_center(i)) < SLOT_R + 14.0:
			return true
	return offer_id != &"" and offer_rect().grow(8.0).has_point(p)


## Hiện đề nghị nhận gen (bỏ qua nếu đã có gen này hoặc đang có đề nghị khác).
func offer(id: StringName) -> void:
	if offer_id != &"" or fish.has_gene(id):
		return
	offer_id = id
	offer_t = OFFER_TIME
	picking = false


signal taken  # vừa nhận hoặc thay một gen


## Nhận gen đang đề nghị. Nếu đã đủ ô thì phải chọn ô để thay (slot >= 0).
func accept_offer(slot: int = -1) -> void:
	if offer_id == &"":
		return
	if fish.genes.size() < fish.max_genes:
		fish.add_gene(offer_id)
		Sfx.play("gene")
	elif slot >= 0:
		fish.replace_gene(slot, offer_id)
	else:
		picking = true
		return
	taken.emit()
	_show_toast(tr("Nhận gen: %s") % tr(GeneDB.get_gene(offer_id).display_name))
	offer_id = &""
	picking = false


func _show_toast(t: String) -> void:
	toast = t
	toast_t = 2.5


func _input(event: InputEvent) -> void:
	var p := Vector2.ZERO
	if event is InputEventScreenTouch and event.pressed:
		p = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		p = event.position
	else:
		return
	_tap(p)


func _tap(p: Vector2) -> void:
	if offer_id != &"":
		if picking:
			for i in fish.genes.size():
				if p.distance_to(slot_center(i)) < SLOT_R + 14.0:
					accept_offer(i)
					get_viewport().set_input_as_handled()
					return
			if not offer_rect().grow(8.0).has_point(p):
				picking = false
		if offer_rect().grow(8.0).has_point(p):
			accept_offer()
			get_viewport().set_input_as_handled()
			return
	for i in fish.genes.size():
		if p.distance_to(slot_center(i)) < SLOT_R + 14.0:
			fish.activate(i)
			get_viewport().set_input_as_handled()
			return


func _process(delta: float) -> void:
	if offer_id != &"":
		offer_t -= delta
		if offer_t <= 0.0:
			offer_id = &""
			picking = false
	toast_t = maxf(0.0, toast_t - delta)
	queue_redraw()


func _text(s: String, pos: Vector2, size: int, col: Color, width: float = -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var font: Font = Fonts.DISPLAY
	draw_string_outline(font, pos, s, align, width, size, 6, Color(0, 0, 0, 0.6))
	draw_string(font, pos, s, align, width, size, col)


func _draw() -> void:
	if fish == null:
		return
	for i in fish.max_genes:
		if fish.genes.is_empty():
			break  # chưa có gen nào thì chưa hiện ô, tránh trông như nút hỏng
		var c := slot_center(i)
		draw_circle(c, SLOT_R, Color(0, 0, 0, 0.35))
		var empty_tex := FishArt.get_tex("ui_slot_empty")
		if i >= fish.genes.size():
			if empty_tex != null:
				draw_texture_rect(empty_tex, Rect2(c - Vector2.ONE * SLOT_R, Vector2.ONE * SLOT_R * 2.0), false, Color(1, 1, 1, 0.6))
			else:
				draw_arc(c, SLOT_R - 3.0, 0.0, TAU, 32, Color(1, 1, 1, 0.25), 3.0)
			continue
		var id := fish.genes[i]
		var g := GeneDB.get_gene(id)
		var icon := FishArt.get_tex("gene_%s" % id)
		if icon != null:
			var tint := Color.WHITE if g.active else Color(0.6, 0.6, 0.6)
			draw_texture_rect(icon, Rect2(c - Vector2.ONE * SLOT_R, Vector2.ONE * SLOT_R * 2.0), false, tint)
		else:
			draw_circle(c, SLOT_R - 4.0, g.color.darkened(0.15) if g.active else g.color.darkened(0.45))
		var frac := fish.cooldown_fraction(id)
		if frac > 0.0:
			draw_arc(c, (SLOT_R - 4.0) * 0.5, -PI * 0.5, -PI * 0.5 + TAU * frac, 32, Color(0, 0, 0, 0.6), SLOT_R - 4.0)
		var ready := frac <= 0.0
		var ring := Color(1, 1, 1, 0.95) if (g.active and ready) else Color(1, 1, 1, 0.3)
		if picking:
			ring = Color(1.0, 0.9, 0.2, 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.012))
		draw_arc(c, SLOT_R - 2.0, 0.0, TAU, 32, ring, 4.0 if (ready or picking) else 2.0)
		if icon == null:
			_text(g.label, c + Vector2(-SLOT_R, 9.0), 26, Color.WHITE, SLOT_R * 2.0, HORIZONTAL_ALIGNMENT_CENTER)

	if offer_id != &"":
		var g := GeneDB.get_gene(offer_id)
		var r := offer_rect()
		draw_rect(r, Color(0, 0, 0, 0.6))
		draw_rect(Rect2(r.position, Vector2(r.size.x * offer_t / OFFER_TIME, 8.0)), g.color)
		draw_rect(r, g.color, false, 3.0)
		var oi := FishArt.get_tex("gene_%s" % offer_id)
		if oi != null:
			draw_texture_rect(oi, Rect2(r.position + Vector2(r.size.x - 96.0, 8.0), Vector2(88, 88)), false)
		var head := tr("Gen mới: %s") % tr(g.display_name)
		var tail := tr("Chạm ô gen muốn thay") if picking else (tr("Chạm để nhận") if fish.genes.size() < fish.max_genes else tr("Chạm để chọn ô thay"))
		_text(head, r.position + Vector2(18, 46), 34, Color.WHITE)
		_text(tr(g.desc), r.position + Vector2(18, 86), 26, Color(1, 1, 1, 0.9), r.size.x - 36.0)
		_text(tail, r.position + Vector2(18, 160), 24, Color(1.0, 0.92, 0.4))

	if toast_t > 0.0:
		var vp := _vp()
		_text(toast, Vector2(0, 460.0 + safe.x), 34, Color(1, 1, 0.6, minf(1.0, toast_t)), vp.x, HORIZONTAL_ALIGNMENT_CENTER)
