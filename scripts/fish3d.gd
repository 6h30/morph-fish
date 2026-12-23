class_name Fish3D
extends Node2D
## Cá chính dạng khối 3D: phồng hình vẽ 2D thành hai mảnh vỏ, uốn đuôi bằng shader, quay đầu là xoay thật.
## Vẽ vào một SubViewport rồi dán lên màn 2D. Phụ kiện Giáng Sinh là khối 3D gắn trên thân.

const PX := 560  # cỡ khung vẽ 3D
const VIEW := 1.45  # bề ngang khung (đơn vị: chiều dài cá = 1), chừa chỗ cho mũ và sừng
const GRID := 128
const THICK := 0.2  # nửa bề dày chỗ mập nhất
const YAW := 0.3  # quay chếch về phía người xem để thấy khối

const BODY_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float phase = 0.0;
uniform float amp = 0.2;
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
void vertex() {
	float t = clamp(0.5 - VERTEX.x, 0.0, 1.0);
	float w = sin(phase + t * 3.4);
	VERTEX.z += amp * (0.03 + 0.55 * t * t) * w;
	VERTEX.y += amp * 0.12 * t * t * sin(phase + t * 3.4 + 1.2);
}
void fragment() {
	vec4 c = texture(tex, UV);
	if (c.a < 0.1) {
		discard;
	}
	vec3 h = rgb2hsv(c.rgb);
	h.x = fract(h.x + hue);
	h.y = clamp(h.y * sat, 0.0, 1.0);
	h.z = clamp(h.z * val, 0.0, 1.0);
	vec3 n = normalize(NORMAL);
	float light = smoothstep(0.1, 0.95, dot(n, normalize(vec3(-0.35, 0.75, 0.6))));
	float gloss = pow(max(dot(n, normalize(vec3(-0.2, 0.55, 0.8))), 0.0), 24.0);
	ALBEDO = hsv2rgb(h) * mix(0.66, 1.08, light) + vec3(gloss * 0.16);
}
"""

const FLAT_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 color : source_color;
void fragment() {
	vec3 n = normalize(NORMAL);
	if (n.z < 0.0) {
		n = -n;
	}
	float light = smoothstep(0.0, 0.95, dot(n, normalize(vec3(-0.35, 0.75, 0.6))));
	ALBEDO = color * mix(0.6, 1.08, light);
}
"""

static var _mesh: ArrayMesh
static var _body_shader: Shader
static var _flat_shader: Shader

var _vp: SubViewport
var _pivot: Node3D
var _mat: ShaderMaterial
var _acc: Node3D
var _sprite: Sprite2D


func _ready() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(PX, PX)
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = VIEW
	cam.position = Vector3(0, 0, 3)
	_vp.add_child(cam)

	_pivot = Node3D.new()
	_vp.add_child(_pivot)

	if _body_shader == null:
		_body_shader = Shader.new()
		_body_shader.code = BODY_SHADER
		_flat_shader = Shader.new()
		_flat_shader.code = FLAT_SHADER
	var tex := FishArt.get_tex("fish_player_3d")  # viền đã làm sạch (out/mk_3dtex.py)
	_mat = ShaderMaterial.new()
	_mat.shader = _body_shader
	_mat.set_shader_parameter("tex", tex)
	var body := MeshInstance3D.new()
	body.mesh = _build_mesh(tex)
	body.material_override = _mat
	_pivot.add_child(body)

	_sprite = Sprite2D.new()
	_sprite.texture = _vp.get_texture()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_sprite)

	set_skin(Save.skin)
	set_accessory(Event.worn())


func set_skin(id: String) -> void:
	var s: Array = Event.SKINS.get(id, Event.SKINS[""])
	_mat.set_shader_parameter("hue", s[2])
	_mat.set_shader_parameter("sat", s[3])
	_mat.set_shader_parameter("val", s[4])


## width: chiều dài cá trên màn (px); facing: -1..1; phase, amp: nhịp và độ vẫy đuôi.
func place(width: float, facing: float, phase: float, amp: float) -> void:
	var k := smoothstep(0.0, 1.0, (facing + 1.0) * 0.5)
	_pivot.rotation = Vector3(0.0, lerpf(-(PI - YAW), -YAW, k) + sin(phase) * amp * 0.18, 0.0)
	_mat.set_shader_parameter("phase", phase)
	_mat.set_shader_parameter("amp", amp)
	_sprite.scale = Vector2.ONE * (width * VIEW / PX)


# --- Thân ------------------------------------------------------------------

static func _build_mesh(tex: Texture2D) -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	var iw := img.get_width()
	var ih := img.get_height()
	var gw := GRID
	var gh := int(round(GRID * float(ih) / iw))
	var tall := float(ih) / iw
	var cols := gw + 1
	# Khoảng cách tới mép hình (tính theo ô) để bo tròn viền.
	var dist := PackedFloat32Array()
	dist.resize(cols * (gh + 1))
	for y in gh + 1:
		for x in cols:
			var a := img.get_pixel(mini(x * iw / gw, iw - 1), mini(y * ih / gh, ih - 1)).a
			dist[y * cols + x] = 999.0 if a > 0.5 and x > 0 and y > 0 and x < gw and y < gh else 0.0
	for y in range(1, gh):
		for x in range(1, gw):
			var i := y * cols + x
			dist[i] = minf(dist[i], minf(dist[i - 1], dist[i - cols]) + 1.0)
	for y in range(gh - 1, 0, -1):
		for x in range(gw - 1, 0, -1):
			var i := y * cols + x
			dist[i] = minf(dist[i], minf(dist[i + 1], dist[i + cols]) + 1.0)

	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var depth := PackedFloat32Array()
	depth.resize(dist.size())
	for y in gh + 1:
		for x in cols:
			var u := float(x) / gw
			var v := float(y) / gh
			# Thân phồng theo hình bầu dục; vây và đuôi nằm ngoài thì mỏng dẹt.
			var b := clampf(1.0 - pow((u - 0.61) / 0.41, 2.0) - pow((v - 0.52) / 0.37, 2.0), 0.0, 1.0)
			var edge := clampf(dist[y * cols + x] / 10.0, 0.0, 1.0)
			edge = sqrt(1.0 - (1.0 - edge) * (1.0 - edge))
			depth[y * cols + x] = maxf(THICK * sqrt(b), 0.022) * edge
	# Làm mịn bề dày để mặt cá không gợn theo ô lưới.
	for pass_i in 3:
		var soft := depth.duplicate()
		for y in range(1, gh):
			for x in range(1, gw):
				var i := y * cols + x
				if depth[i] > 0.0:
					soft[i] = (depth[i] * 4.0 + depth[i - 1] + depth[i + 1] + depth[i - cols] + depth[i + cols]) / 8.0
		depth = soft
	# Đỉnh ngay ngoài mép được kéo vào đúng đường viền hình: hai nửa thân khép kín tại đó, viền trơn không răng cưa.
	var at := PackedVector2Array()
	at.resize(dist.size())
	for y in gh + 1:
		for x in cols:
			var here := Vector2(float(x) / gw, float(y) / gh)
			at[y * cols + x] = here
			if dist[y * cols + x] > 0.0:
				continue
			var sum := Vector2.ZERO
			var n := 0
			for oy in range(maxi(y - 1, 0), mini(y + 2, gh + 1)):
				for ox in range(maxi(x - 1, 0), mini(x + 2, cols)):
					if dist[oy * cols + ox] > 0.0:
						sum += Vector2(float(ox) / gw, float(oy) / gh)
						n += 1
			if n == 0:
				continue
			var lo := here  # ngoài hình
			var hi := sum / n  # trong hình
			for step in 6:
				var mid := (lo + hi) * 0.5
				if img.get_pixel(mini(int(mid.x * iw), iw - 1), mini(int(mid.y * ih), ih - 1)).a > 0.4:
					hi = mid
				else:
					lo = mid
			at[y * cols + x] = lo
	for side in [1.0, -1.0]:
		for y in gh + 1:
			for x in cols:
				var i := y * cols + x
				var dx: float = (depth[y * cols + mini(x + 1, gw)] - depth[y * cols + maxi(x - 1, 0)]) / (2.0 / gw)
				var dy: float = (depth[mini(y + 1, gh) * cols + x] - depth[maxi(y - 1, 0) * cols + x]) / (2.0 * tall / gh)
				verts.append(Vector3(at[i].x - 0.5, (0.5 - at[i].y) * tall, depth[i] * side))
				# Sát mép, pháp tuyến hướng ra ngoài ngay trong mặt phẳng ghép: hai nửa sáng như nhau, không lộ đường nối.
				var rim := Vector3(
					dist[y * cols + maxi(x - 3, 0)] - dist[y * cols + mini(x + 3, gw)],
					dist[mini(y + 3, gh) * cols + x] - dist[maxi(y - 3, 0) * cols + x],
					side * 0.05).normalized()
				var inner := Vector3(-dx, dy, side).normalized()
				normals.append(rim.lerp(inner, smoothstep(0.0, 7.0, dist[i])).normalized())
				uvs.append(at[i])
	var idx := PackedInt32Array()
	for s in 2:
		var base: int = s * cols * (gh + 1)
		for y in gh:
			for x in gw:
				var a := y * cols + x
				if dist[a] + dist[a + 1] + dist[a + cols] + dist[a + cols + 1] <= 0.0:
					continue
				var p := base + a
				if s == 0:
					idx.append_array(PackedInt32Array([p, p + 1, p + cols + 1, p, p + cols + 1, p + cols]))
				else:  # nửa sau quay ngược lại
					idx.append_array(PackedInt32Array([p, p + cols + 1, p + 1, p, p + cols, p + cols + 1]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return _mesh


# --- Phụ kiện --------------------------------------------------------------

func set_accessory(id: String) -> void:
	if _acc != null:
		_acc.queue_free()
		_acc = null
	if id == "":
		return
	_acc = Node3D.new()
	_pivot.add_child(_acc)
	var red := Color(0.88, 0.1, 0.13)
	var white := Color(0.97, 0.97, 0.95)
	var green := Color(0.1, 0.55, 0.3)
	var brown := Color(0.5, 0.29, 0.13)
	match id:
		"hat":
			var hat := Node3D.new()
			hat.position = Vector3(0.14, 0.285, 0.0)
			hat.rotation = Vector3(0.0, 0.0, 0.3)
			_acc.add_child(hat)
			_part(hat, _cone(0.14, 0.012, 0.27), red, Vector3(0.0, 0.135, 0.0))
			_part(hat, _ring(0.1, 0.165), white, Vector3(0.0, 0.015, 0.0))
			_part(hat, _ball(0.052), white, Vector3(0.0, 0.285, 0.0))
		"scarf":
			var wrap := _part(_acc, _ring(0.82, 1.12), red, Vector3(0.1, -0.01, 0.0))
			wrap.rotation = Vector3(0.0, 0.0, PI / 2.0 - 0.12)
			wrap.scale = Vector3(0.31, 0.32, 0.215)
			for z in [1.0, -1.0]:
				var end := _part(_acc, _box(Vector3(0.085, 0.2, 0.035)), red, Vector3(0.045, -0.31, 0.12 * z))
				end.rotation = Vector3(0.0, 0.0, -0.35)
				var tip := _part(_acc, _box(Vector3(0.09, 0.045, 0.04)), white, Vector3(0.008, -0.405, 0.12 * z))
				tip.rotation = end.rotation
		"antler":
			for z in [1.0, -1.0]:
				var horn := Node3D.new()
				horn.position = Vector3(0.17, 0.27, 0.075 * z)
				horn.rotation = Vector3(0.32 * z, 0.0, 0.08)
				_acc.add_child(horn)
				_part(horn, _cone(0.026, 0.018, 0.24), brown, Vector3(0.0, 0.12, 0.0))
				for b: Array in [[0.07, 0.11, -0.8], [-0.065, 0.165, 0.8]]:
					var twig := _part(horn, _cone(0.018, 0.01, 0.13), brown, Vector3(b[0] * 0.6, b[1] + 0.03, 0.0))
					twig.rotation.z = b[2]
			_part(_acc, _ball(0.028), green, Vector3(0.2, 0.3, 0.09))
		"nose":
			_part(_acc, _ball(0.068), red, Vector3(0.49, -0.035, 0.0))


func _part(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = _flat_shader
	m.set_shader_parameter("color", color)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _cone(bottom: float, top: float, height: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = bottom
	c.top_radius = top
	c.height = height
	return c


static func _ball(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s


static func _ring(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	return t


static func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b
