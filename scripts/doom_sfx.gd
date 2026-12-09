extends Node
## Procedural retro-fantasy SFX generator for Doom mode (zero external audio files, Web-safe).

const SAMPLE_RATE := 22050
const POOL_SIZE := 8

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	name = "DoomSfx"
	_rng.seed = 42071
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		p.bus = "Master"
		add_child(p)
		_pool.append(p)
	_build_all_streams()


func play(sfx_name: String, vol_db: float = -5.0, pitch_jitter: float = 0.06) -> void:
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
	var n := samples.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in range(n):
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	return wav


func _build_all_streams() -> void:
	_streams["sword_swing"] = _gen_sword_swing()
	_streams["fire_breath"] = _gen_fire_breath()
	_streams["magic_shot"] = _gen_magic_shot()
	_streams["enemy_shot"] = _gen_enemy_shot()
	_streams["hit_enemy"] = _gen_hit_enemy()
	_streams["kill_enemy"] = _gen_kill_enemy()
	_streams["player_hurt"] = _gen_player_hurt()
	_streams["pickup"] = _gen_pickup()
	_streams["footstep"] = _gen_footstep()
	_streams["dragon_shift"] = _gen_dragon_shift()
	_streams["victory"] = _gen_victory()
	_streams["defeat"] = _gen_defeat()


func _gen_sword_swing() -> AudioStreamWAV:
	var dur := 0.20
	var n := int(SAMPLE_RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var lp := 0.0
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var env := sin(t * PI) * (1.0 - t * 0.4)
		var noise := _rng.randf_range(-1.0, 1.0)
		var cutoff := lerpf(0.32, 0.06, t)
		lp += (noise - lp) * cutoff
		var freq := lerpf(620.0, 220.0, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		s[i] = (lp * 0.72 + sin(phase) * 0.25) * env * 0.75
	return _make_wav(s)


func _gen_fire_breath() -> AudioStreamWAV:
	var dur := 0.34
	var n := int(SAMPLE_RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var lp := 0.0
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var env := minf(1.0, t * 7.0) * pow(1.0 - t, 1.4)
		var noise := _rng.randf_range(-1.0, 1.0)
		lp += (noise - lp) * 0.14
		var crackle := 1.0 if _rng.randf() > 0.94 else 0.35
		phase += TAU * lerpf(135.0, 68.0, t) / float(SAMPLE_RATE)
		s[i] = (lp * 1.15 * crackle + sin(phase) * 0.28) * env * 0.85
	return _make_wav(s)


func _gen_magic_shot() -> AudioStreamWAV:
	var dur := 0.16
	var n := int(SAMPLE_RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var env := (1.0 - t) * (1.0 - t)
		var freq := lerpf(920.0, 290.0, pow(t, 0.7))
		phase += TAU * freq / float(SAMPLE_RATE)
		s[i] = (sin(phase) * 0.65 + sin(phase * 2.0) * 0.22) * env * 0.6
	return _make_wav(s)


func _gen_enemy_shot() -> AudioStreamWAV:
	var dur := 0.14
	var n := int(SAMPLE_RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var env := (1.0 - t) * (1.0 - t)
		var freq := lerpf(420.0, 180.0, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var sq := 1.0 if sin(phase) >= 0.0 else -1.0
		s[i] = (sin(phase) * 0.55 + sq * 0.2) * env * 0.45
	return _make_wav(s)


func _gen_hit_enemy() -> AudioStreamWAV:
	var dur := 0.15
	var n := int(SAMPLE_RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var p1 := 0.0
	var p2 := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var env := pow(1.0 - t, 1.8)
		p1 += TAU * lerpf(240.0, 80.0, t) / float(SAMPLE_RATE)
		p2 += TAU * 880.0 / float(SAMPLE_RATE)
		var snap := _rng.randf_range(-0.35, 0.35) * maxf(0.0, 1.0 - t * 4.5)
		s[i] = (sin(p1) * 0.6 + sin(p2) * 0.25 * maxf(0.0, 1.0 - t * 2.5) + snap) * env * 0.8
	return _make_wav(s)


func _gen_kill_enemy() -> AudioStreamWAV:
	var dur := 0.32
	var n := int(SAMPLE_RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var p1 := 0.0
	var p2 := 0.0
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var env := pow(1.0 - t, 1.3)
		p1 += TAU * lerpf(320.0, 72.0, t) / float(SAMPLE_RATE)
		p2 += TAU * lerpf(520.0, 780.0, minf(1.0, t * 2.0)) / float(SAMPLE_RATE)
		lp += (_rng.randf_range(-1.0, 1.0) - lp) * 0.18
		s[i] = (sin(p1) * 0.55 + sin(p2) * 0.25 + lp * 0.45) * env * 0.8
	return _make_wav(s)


func _gen_player_hurt() -> AudioStreamWAV:
	var dur := 0.22
	var n := int(SAMPLE_RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var env := pow(1.0 - t, 1.6)
		phase += TAU * lerpf(165.0, 58.0, t) / float(SAMPLE_RATE)
		lp += (_rng.randf_range(-1.0, 1.0) - lp) * 0.12
		s[i] = (sin(phase) * 0.72 + lp * 0.45) * env * 0.85
	return _make_wav(s)


func _gen_pickup() -> AudioStreamWAV:
	var notes := [523.25, 659.25, 783.99, 1046.5]
	var dur := 0.34
	var n := int(SAMPLE_RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var idx := mini(notes.size() - 1, int(t * float(notes.size())))
		var local_t := fmod(t * float(notes.size()), 1.0)
		var env := minf(1.0, local_t * 10.0) * pow(1.0 - t * 0.75, 1.2)
		phase += TAU * float(notes[idx]) / float(SAMPLE_RATE)
		s[i] = (sin(phase) * 0.65 + sin(phase * 2.0) * 0.2) * env * 0.65
	return _make_wav(s)


func _gen_footstep() -> AudioStreamWAV:
	var dur := 0.075
	var n := int(SAMPLE_RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var env := sin(t * PI) * (1.0 - t)
		lp += (_rng.randf_range(-1.0, 1.0) - lp) * 0.09
		s[i] = lp * env * 0.48
	return _make_wav(s)


func _gen_dragon_shift() -> AudioStreamWAV:
	var dur := 0.55
	var n := int(SAMPLE_RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var p1 := 0.0
	var p2 := 0.0
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var env := minf(1.0, t * 5.0) * pow(1.0 - t, 1.1)
		p1 += TAU * lerpf(110.0, 220.0, t) / float(SAMPLE_RATE)
		p2 += TAU * lerpf(165.0, 330.0, t) / float(SAMPLE_RATE)
		lp += (_rng.randf_range(-1.0, 1.0) - lp) * 0.14
		s[i] = (sin(p1) * 0.5 + sin(p2) * 0.35 + lp * 0.35) * env * 0.85
	return _make_wav(s)


func _gen_victory() -> AudioStreamWAV:
	var notes := [523.25, 659.25, 783.99, 1046.5]
	var dur := 0.68
	var n := int(SAMPLE_RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var p1 := 0.0
	var p2 := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var idx := mini(notes.size() - 1, int(t * float(notes.size())))
		var f := float(notes[idx])
		var env := minf(1.0, t * 14.0) * pow(1.0 - t * 0.55, 1.1)
		p1 += TAU * f / float(SAMPLE_RATE)
		p2 += TAU * (f * 1.5) / float(SAMPLE_RATE)
		s[i] = (sin(p1) * 0.6 + sin(p2) * 0.25) * env * 0.65
	return _make_wav(s)


func _gen_defeat() -> AudioStreamWAV:
	var notes := [392.0, 349.23, 293.66, 220.0]
	var dur := 0.65
	var n := int(SAMPLE_RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var p1 := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var idx := mini(notes.size() - 1, int(t * float(notes.size())))
		var env := minf(1.0, t * 10.0) * pow(1.0 - t * 0.7, 1.2)
		p1 += TAU * float(notes[idx]) / float(SAMPLE_RATE)
		s[i] = (sin(p1) * 0.65 + sin(p1 * 0.5) * 0.25) * env * 0.65
	return _make_wav(s)
