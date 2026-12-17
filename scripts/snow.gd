class_name Snow
extends CPUParticles2D
## Tuyết rơi phủ màn hình trong mùa Giáng Sinh.


func _init(width := 720.0, height := 1280.0) -> void:
	position = Vector2(width * 0.5, -20.0)
	amount = 60
	lifetime = height / 90.0
	preprocess = lifetime
	emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	emission_rect_extents = Vector2(width * 0.6, 10.0)
	direction = Vector2(0.15, 1.0)
	spread = 10.0
	gravity = Vector2.ZERO
	initial_velocity_min = 70.0
	initial_velocity_max = 130.0
	var dot := GradientTexture2D.new()  # chấm tròn mềm
	dot.width = 16
	dot.height = 16
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	dot.gradient = g
	texture = dot
	scale_amount_min = 0.35
	scale_amount_max = 0.85
	color = Color(1, 1, 1, 0.8)
