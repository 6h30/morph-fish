extends Node
## Chụp ảnh App Store đúng cỡ 1290×2796 (không phụ thuộc cỡ màn hình máy tính):
## godot --path . tools/capture.tscn -- --scene=menu|main --out=store/ios/1.png --frames=60 [--page=N | --level=N --bot]


func _arg(name: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return a.get_slice("=", 1)
	return fallback


func _ready() -> void:
	var vp := SubViewport.new()
	# Mặc định iPhone 6.3". iPad: --size=2064x2752 --view=960x1280 (cùng chiều cao 1280, rộng hơn)
	var sz := _arg("size", "1290x2796").split("x")
	var vw := _arg("view", "720x1561").split("x")
	vp.size = Vector2i(sz[0].to_int(), sz[1].to_int())
	vp.size_2d_override = Vector2i(vw[0].to_int(), vw[1].to_int())
	vp.size_2d_override_stretch = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(vp)
	var scene := _arg("scene", "menu")
	if scene == "main":
		Save.play_level = _arg("level", "0").to_int()
	var node: Node = load("res://scenes/%s.tscn" % scene).instantiate()
	vp.add_child(node)
	for i in _arg("frames", "60").to_int():
		await get_tree().process_frame
		if scene == "main" and get_tree().paused:
			node.call("_set_pause", false)  # cửa sổ mất tiêu điểm thì game tự dừng
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)  # App Store không nhận ảnh có kênh trong suốt
	img.save_png(_arg("out", "res://store/ios/shot.png"))
	get_tree().quit()
