extends Node
## Zero-asset procedural PCM synthesizer for chunky retro boomer-shooter SFX AND
## driving dark industrial combat music (D-Phrygian synth bass + kick + industrial hats).

const SAMPLE_RATE: int = 22050

var enabled: bool = true
var sfx_volume: float = 0.85
var music_volume: float = 0.55

var _players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
var _streams: Dictionary = {}
var _next_player: int = 0


func _ready() -> void:
	for _i in range(10):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Master"
	add_child(_music_player)

	_build_sfx_bank()
	_music_player.stream = _synth_industrial_loop()

	var settings: Dictionary = SaveManager.get_settings()
	set_sfx_volume(float(settings.get("sfx_volume", 0.85)))
	set_music_volume(float(settings.get("music_volume", 0.55)))


func _build_sfx_bank() -> void:
	_streams["shotgun"] = _synth_shotgun()
	_streams["plasma"] = _synth_plasma()
	_streams["railgun"] = _synth_railgun()
	_streams["rocket"] = _synth_rocket()
	_streams["flak"] = _synth_flak()
	_streams["lightning"] = _synth_lightning()
	_streams["hit"] = _synth_tone(540.0, 290.0, 0.055, 0.35, false)
	_streams["kill"] = _synth_tone(780.0, 1320.0, 0.11, 0.45, false)
	_streams["dash"] = _synth_noise(0.15, 0.32, true)
	_streams["jumppad"] = _synth_tone(180.0, 740.0, 0.24, 0.45, false)
	_streams["hurt"] = _synth_tone(150.0, 58.0, 0.16, 0.5, true)
	_streams["pickup"] = _synth_tone(520.0, 960.0, 0.16, 0.32, false)
	_streams["explosion"] = _synth_noise(0.32, 0.65, false)
	_streams["miniboss"] = _synth_tone(110.0, 55.0, 0.45, 0.55, true)


func set_sfx_volume(linear: float) -> void:
	sfx_volume = clampf(linear, 0.0, 1.0)


func set_music_volume(linear: float) -> void:
	music_volume = clampf(linear, 0.0, 1.0)
	if _music_player:
		_music_player.volume_db = -80.0 if music_volume <= 0.01 else linear_to_db(music_volume * 0.45)


func set_music_playing(active: bool) -> void:
	if _music_player == null:
		return
	if active and music_volume > 0.01:
		if not _music_player.playing:
			_music_player.play()
	else:
		if _music_player.playing:
			_music_player.stop()


func play(sfx_name: String, pitch_jitter: float = 0.06, volume_db: float = -4.0) -> void:
	if not enabled or sfx_volume <= 0.01 or not _streams.has(sfx_name):
		return
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = _streams[sfx_name]
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.volume_db = volume_db + linear_to_db(sfx_volume)
	p.play()


func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(samples[i] * 32767.0), -32768, 32767)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _synth_industrial_loop() -> AudioStreamWAV:
	# 16-step dark industrial D-Phrygian combat loop @ ~145 BPM (~3.31 seconds seamless loop)
	var step_sec: float = 0.20689655
	var steps: int = 16
	var total_samples: int = int(round(step_sec * float(steps) * float(SAMPLE_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(total_samples)

	var riff: Array[float] = [
		73.42, 73.42, 77.78, 73.42, 87.31, 73.42, 65.41, 69.30,
		73.42, 73.42, 110.0, 98.00, 87.31, 77.78, 73.42, 65.41,
	]
	var bass_phase: float = 0.0
	var sub_phase: float = 0.0
	var lead_phase: float = 0.0
	var kick_phase: float = 0.0
	var lp_bass: float = 0.0
	var step_samples: int = maxi(1, total_samples / steps)

	for i in range(total_samples):
		var step_idx: int = mini(steps - 1, i / step_samples)
		var local_t: float = float(i % step_samples) / float(step_samples)
		var freq: float = riff[step_idx]

		# Distorted industrial saw bass
		bass_phase += freq / float(SAMPLE_RATE)
		sub_phase += (freq * 0.5) / float(SAMPLE_RATE)
		var saw: float = (2.0 * fmod(bass_phase, 1.0) - 1.0)
		var sub: float = sin(sub_phase * TAU)
		var cutoff: float = lerpf(0.38, 0.08, local_t)
		lp_bass = lerpf(lp_bass, tanh(saw * 2.2) * 0.65 + sub * 0.45, cutoff)
		var bass_env: float = pow(1.0 - local_t, 0.85)
		var sample: float = lp_bass * bass_env * 0.52

		# Punchy industrial 4-on-the-floor kick on steps 0, 4, 8, 12 (+ syncopated 14)
		if step_idx % 4 == 0 or step_idx == 14:
			if i % step_samples == 0:
				kick_phase = 0.0
			var k_env: float = pow(maxf(0.0, 1.0 - local_t * 2.4), 2.2)
			kick_phase += TAU * lerpf(135.0, 36.0, minf(1.0, local_t * 3.0)) / float(SAMPLE_RATE)
			sample += sin(kick_phase) * k_env * 0.48

		# Metallic industrial hi-hat / snare grit on offbeats
		if step_idx % 2 == 1:
			var h_env: float = pow(maxf(0.0, 1.0 - local_t * 4.5), 1.8)
			sample += randf_range(-1.0, 1.0) * h_env * 0.14
		if step_idx == 4 or step_idx == 12:
			var s_env: float = pow(maxf(0.0, 1.0 - local_t * 2.8), 1.6)
			sample += randf_range(-1.0, 1.0) * s_env * 0.22

		# Subtle aggressive upper synth stab on bars 2 & 4
		if step_idx == 10 or step_idx == 11 or step_idx == 13:
			lead_phase += (freq * 2.0) / float(SAMPLE_RATE)
			var sq: float = 1.0 if fmod(lead_phase, 1.0) < 0.5 else -1.0
			sample += sq * pow(1.0 - local_t, 1.6) * 0.12

		buf[i] = clampf(sample, -0.95, 0.95)
	return _make_wav(buf, true)


func _synth_shotgun() -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * 0.24)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var env: float = pow(1.0 - t, 1.9)
		var freq: float = lerpf(155.0, 34.0, pow(t, 0.5))
		phase += TAU * freq / float(SAMPLE_RATE)
		var raw_noise: float = randf_range(-1.0, 1.0)
		lp = lerpf(lp, raw_noise, lerpf(0.55, 0.08, t))
		buf[i] = clampf((sin(phase) * 0.58 + lp * 0.85) * env, -1.0, 1.0)
	return _make_wav(buf)


func _synth_plasma() -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * 0.095)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var env: float = (1.0 - t) * 0.45
		var freq: float = lerpf(820.0, 180.0, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var saw: float = 2.0 * (fmod(phase / TAU, 1.0)) - 1.0
		buf[i] = clampf(saw * env, -1.0, 1.0)
	return _make_wav(buf)


func _synth_railgun() -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * 0.34)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var p1: float = 0.0
	var p2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var env: float = pow(1.0 - t, 1.6)
		p1 += TAU * lerpf(1280.0, 240.0, t) / float(SAMPLE_RATE)
		p2 += TAU * lerpf(420.0, 90.0, t) / float(SAMPLE_RATE)
		var crack: float = randf_range(-1.0, 1.0) * maxf(0.0, 1.0 - t * 3.5)
		buf[i] = clampf((sin(p1) * 0.35 + signf(sin(p2)) * 0.25 + crack * 0.55) * env, -1.0, 1.0)
	return _make_wav(buf)


func _synth_flak() -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * 0.22)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var p1: float = 0.0
	var p2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var env: float = pow(1.0 - t, 1.6)
		p1 += TAU * lerpf(240.0, 62.0, t) / float(SAMPLE_RATE)
		p2 += TAU * lerpf(1850.0, 640.0, t) / float(SAMPLE_RATE)
		var clang: float = sin(p2) * 0.35 + randf_range(-1.0, 1.0) * 0.55
		buf[i] = clampf((sin(p1) * 0.50 + clang) * env, -1.0, 1.0)
	return _make_wav(buf)


func _synth_lightning() -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * 0.085)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var env: float = (1.0 - t * 0.6) * 0.38
		phase += TAU * (190.0 + sin(t * 48.0) * 90.0) / float(SAMPLE_RATE)
		var buzz: float = signf(sin(phase)) * 0.55 + randf_range(-1.0, 1.0) * 0.45
		buf[i] = clampf(buzz * env, -1.0, 1.0)
	return _make_wav(buf)


func _synth_tone(f0: float, f1: float, dur: float, amp: float, square: bool) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		phase += TAU * lerpf(f0, f1, t) / float(SAMPLE_RATE)
		var wave: float = signf(sin(phase)) if square else sin(phase)
		buf[i] = clampf(wave * (1.0 - t) * amp, -1.0, 1.0)
	return _make_wav(buf)


func _synth_noise(dur: float, amp: float, bright: bool) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var r: float = randf_range(-1.0, 1.0)
		lp = lerpf(lp, r, 0.5 if bright else 0.12)
		buf[i] = clampf(lp * pow(1.0 - t, 1.4) * amp, -1.0, 1.0)
	return _make_wav(buf)


func _synth_rocket() -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * 0.28)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var env: float = sin(minf(1.0, t * 5.0) * PI * 0.5) * pow(1.0 - t, 1.1)
		phase += TAU * lerpf(110.0, 52.0, t) / float(SAMPLE_RATE)
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.24)
		buf[i] = clampf((sin(phase) * 0.45 + lp * 0.75) * env, -1.0, 1.0)
	return _make_wav(buf)
