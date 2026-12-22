extends Node
## Procedural retro-fantasy SFX generator for Maze Mode (zero external audio files, Web-safe).
## Plays through Master bus so the global Sound ON/OFF toggle mutes it automatically.

const SAMPLE_RATE := 22050
const POOL_SIZE := 8

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	name = "MazeSfx"
	_rng.seed = 202612
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "MazeSfxPlayer_%d" % i
		p.bus = "Master"
		add_child(p)
		_pool.append(p)
	_build_all_streams()


func play(sfx_name: String, vol_db: float = -6.0, pitch_jitter: float = 0.05) -> void:
	if not _streams.has(sfx_name) or _pool.is_empty():
		return
	var p: AudioStreamPlayer = _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stream = _streams[sfx_name]
	p.volume_db = vol_db
	if pitch_jitter > 0.001:
		p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	else:
		p.pitch_scale = 1.0
	p.play()


func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var n: int = samples.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in range(n):
		var v: int = int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	return wav


func _build_all_streams() -> void:
	_streams["step"] = _gen_step()
	_streams["bump"] = _gen_bump()
	_streams["statue_hint"] = _gen_statue_hint()
	_streams["statue_awake"] = _gen_statue_awake()
	_streams["minimap"] = _gen_minimap()
	_streams["victory"] = _gen_victory()


func _gen_step() -> AudioStreamWAV:
	## Soft grassy footstep + subtle leaf rustle
	var dur: float = 0.065
	var n: int = int(SAMPLE_RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var lp: float = 0.0
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var env: float = sin(t * PI) * pow(1.0 - t, 1.2)
		var noise: float = _rng.randf_range(-1.0, 1.0)
		lp += (noise - lp) * 0.20
		phase += TAU * lerpf(165.0, 95.0, t) / float(SAMPLE_RATE)
		s[i] = (lp * 0.42 + sin(phase) * 0.22) * env * 0.55
	return _make_wav(s)


func _gen_bump() -> AudioStreamWAV:
	## Soft muffled woody hedge thud
	var dur: float = 0.11
	var n: int = int(SAMPLE_RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase: float = 0.0
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var env: float = pow(1.0 - t, 2.2)
		var noise: float = _rng.randf_range(-1.0, 1.0)
		lp += (noise - lp) * 0.12
		phase += TAU * lerpf(135.0, 62.0, t) / float(SAMPLE_RATE)
		s[i] = (sin(phase) * 0.65 + lp * 0.35) * env * 0.62
	return _make_wav(s)


func _gen_statue_hint() -> AudioStreamWAV:
	## Gentle twin sparkling chime when stepping beside an unsearched statue
	var dur: float = 0.28
	var n: int = int(SAMPLE_RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var p1: float = 0.0
	var p2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var f1: float = 880.0 if t < 0.42 else 1318.5
		p1 += TAU * f1 / float(SAMPLE_RATE)
		p2 += TAU * (f1 * 2.0) / float(SAMPLE_RATE)
		var local_t: float = (t / 0.42) if t < 0.42 else ((t - 0.42) / 0.58)
		var env: float = minf(1.0, local_t * 14.0) * pow(1.0 - local_t, 1.8)
		s[i] = (sin(p1) * 0.62 + sin(p2) * 0.18) * env * 0.42
	return _make_wav(s)


func _gen_statue_awake() -> AudioStreamWAV:
	## Mystical ascending Classic RPG harp arpeggio (C5-E5-G5-B5-D6-G6)
	var notes: Array[float] = [523.25, 659.25, 783.99, 987.77, 1174.66, 1567.98]
	var dur: float = 0.78
	var n: int = int(SAMPLE_RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	for k in range(notes.size()):
		var start_sec: float = float(k) * 0.075
		var start_i: int = int(start_sec * float(SAMPLE_RATE))
		var freq: float = notes[k]
		var phase: float = 0.0
		for i in range(start_i, n):
			var dt: float = float(i - start_i) / float(SAMPLE_RATE)
			var env: float = minf(1.0, dt * 45.0) * exp(-dt * 4.2)
			phase += TAU * freq / float(SAMPLE_RATE)
			var tone: float = sin(phase) * 0.65 + sin(phase * 2.0) * 0.24 + sin(phase * 3.0) * 0.09
			s[i] += tone * env * 0.26
	for i in range(n):
		s[i] = clampf(s[i], -0.95, 0.95)
	return _make_wav(s)


func _gen_minimap() -> AudioStreamWAV:
	## Crisp scroll / parchment flip click
	var dur: float = 0.09
	var n: int = int(SAMPLE_RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var lp: float = 0.0
	var hp_prev: float = 0.0
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var env: float = sin(t * PI) * (1.0 - t * 0.5)
		var noise: float = _rng.randf_range(-1.0, 1.0)
		lp += (noise - lp) * 0.42
		var bp: float = lp - hp_prev
		hp_prev = lp * 0.72
		phase += TAU * lerpf(540.0, 760.0, t) / float(SAMPLE_RATE)
		s[i] = (bp * 0.65 + sin(phase) * 0.22) * env * 0.55
	return _make_wav(s)


func _gen_victory() -> AudioStreamWAV:
	## Classic 16-bit RPG victory fanfare (C5 - E5 - G5 - C6 sustained golden chord)
	var dur: float = 1.25
	var n: int = int(SAMPLE_RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var hits: Array = [
		{"t": 0.00, "f": 523.25, "d": 0.22, "g": 0.34},
		{"t": 0.14, "f": 659.25, "d": 0.22, "g": 0.34},
		{"t": 0.28, "f": 783.99, "d": 0.26, "g": 0.36},
		{"t": 0.44, "f": 1046.50, "d": 0.78, "g": 0.36},
		{"t": 0.44, "f": 783.99, "d": 0.78, "g": 0.22},
		{"t": 0.44, "f": 659.25, "d": 0.78, "g": 0.20},
		{"t": 0.44, "f": 523.25, "d": 0.78, "g": 0.18},
	]
	for h in hits:
		var t0: float = float(h["t"])
		var freq: float = float(h["f"])
		var len_s: float = float(h["d"])
		var gain: float = float(h["g"])
		var i0: int = int(t0 * float(SAMPLE_RATE))
		var i1: int = mini(n, int((t0 + len_s) * float(SAMPLE_RATE)))
		var phase: float = 0.0
		for i in range(i0, i1):
			var u: float = float(i - i0) / maxf(1.0, float(i1 - i0))
			var env: float = minf(1.0, u * 16.0) * pow(1.0 - u, 1.35)
			phase += TAU * freq / float(SAMPLE_RATE)
			var wave: float = sin(phase) * 0.62 + sin(phase * 2.0) * 0.26 + sin(phase * 3.0) * 0.10
			s[i] += wave * env * gain
	for i in range(n):
		s[i] = clampf(s[i], -0.95, 0.95)
	return _make_wav(s)
