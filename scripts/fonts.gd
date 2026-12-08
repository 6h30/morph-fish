class_name Fonts
extends RefCounted
## Baloo 2 cho tiêu đề, số, combo; Nunito (mặc định của theme) cho chữ đọc. Giấy phép OFL trong res://fonts.

const DISPLAY := preload("res://fonts/display.tres")


static func display(l: Label, outline := 0) -> void:
	l.add_theme_font_override("font", DISPLAY)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color(0.02, 0.1, 0.22, 0.95))
		l.add_theme_constant_override("outline_size", outline)
