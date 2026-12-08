extends Node
## Âm thanh tự sinh bằng code (không cần file). Autoload tên "Sfx".
## Nếu sau này có file res://audio/<tên>.wav hoặc .ogg thì file được ưu tiên.

const RATE := 22050
var _cache := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _amb: AudioStreamPlayer
var muted := false


func _ready() -> void:
	muted = Save.muted
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_amb = AudioStreamPlayer.new()
	_amb.volume_db = -22.0
	add_child(_amb)


func play(id: String, vol_db := -6.0, pitch := 1.0) -> void:
	if muted:
		return
	var s := _stream(id)
	if s == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = s
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()


func start_ambient() -> void:
	if muted or _amb.playing:
		return
	_amb.stream = _stream("ambient")
	_amb.play()


func stop_ambient() -> void:
	_amb.stop()


func _stream(id: String) -> AudioStream:
	if _cache.has(id):
		return _cache[id]
	var s: AudioStream = null
	for ext in ["ogg", "wav"]:
		var path := "res://audio/%s.%s" % [id, ext]
		if ResourceLoader.exists(path):
			s = load(path)
			break
	if s == null:
		s = _synth(id)
	_cache[id] = s
	return s


# --- Tổng hợp -------------------------------------------------------------

func _wav(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w


## Một nốt có tần số trượt từ f0 đến f1, bao biên độ giảm dần.
func _tone(dur: float, f0: float, f1: float, shape := 0, noise := 0.0, attack := 0.005) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / n
		var f := lerpf(f0, f1, t)
		ph += TAU * f / RATE
		var v := sin(ph)
		if shape == 1:
			v = signf(v) * 0.5
		elif shape == 2:
			v = fmod(ph / TAU, 1.0) * 2.0 - 1.0
		v += (randf() * 2.0 - 1.0) * noise
		var env := (1.0 - t) * minf(1.0, float(i) / maxf(1.0, attack * RATE))
		out[i] = v * env * 0.6
	return out


func _cat(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var r := a.duplicate()
	r.append_array(b)
	return r


func _synth(id: String) -> AudioStream:
	match id:
		"eat":
			return _wav(_tone(0.12, 420.0, 760.0))
		"bite":
			return _wav(_tone(0.18, 300.0, 90.0, 1, 0.25))
		"die":
			return _wav(_tone(0.7, 380.0, 70.0, 2, 0.05))
		"gene":
			return _wav(_cat(_cat(_tone(0.1, 523.0, 523.0), _tone(0.1, 659.0, 659.0)), _tone(0.22, 784.0, 784.0)))
		"dash":
			return _wav(_tone(0.25, 200.0, 900.0, 0, 0.35))
		"shock":
			return _wav(_tone(0.4, 900.0, 120.0, 1, 0.3))
		"ink":
			return _wav(_tone(0.5, 150.0, 60.0, 0, 0.5, 0.05))
		"puff":
			return _wav(_tone(0.35, 140.0, 320.0, 0, 0.15, 0.03))
		"armor":
			return _wav(_tone(0.3, 1200.0, 500.0, 1, 0.1))
		"boss":
			return _wav(_cat(_tone(0.35, 110.0, 80.0, 2), _tone(0.5, 90.0, 55.0, 2)))
		"win":
			var m := PackedFloat32Array()
			for f in [523.0, 659.0, 784.0, 1046.0]:
				m = _cat(m, _tone(0.18, f, f))
			return _wav(m)
		"zone":
			return _wav(_tone(0.5, 330.0, 330.0, 0, 0.0, 0.08))
		"warn":
			return _wav(_cat(_tone(0.12, 600.0, 600.0, 1), _tone(0.12, 450.0, 450.0, 1)))
		"click":
			return _wav(_tone(0.06, 800.0, 600.0))
		"ambient":
			# Nền biển: ồn thấp lọc + vài bong bóng, lặp được.
			var n := RATE * 6
			var out := PackedFloat32Array()
			out.resize(n)
			var lp := 0.0
			for i in n:
				lp += ((randf() * 2.0 - 1.0) - lp) * 0.02
				var swell := 0.6 + 0.4 * sin(TAU * float(i) / n * 2.0)
				out[i] = lp * 1.6 * swell + sin(TAU * 55.0 * float(i) / RATE) * 0.05
			return _wav(out, true)
	return null
