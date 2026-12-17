extends Node
## Zero-asset procedural PCM synthesizer for chunky retro boomer-shooter SFX.
## Swap individual methods for AudioStreamWAV/OGG banks as studio audio matures.

const SAMPLE_RATE: int = 22050

var enabled: bool = true
var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _next_player: int = 0


func _ready() -> void:
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_build_sfx_bank()


func _build_sfx_bank() -> void:
	_streams["shotgun"] = _synth_shotgun()
	_streams["plasma"] = _synth_plasma()
	_streams["railgun"] = _synth_railgun()
	_streams["hit"] = _synth_tone(540.0, 290.0, 0.055, 0.35, false)
	_streams["kill"] = _synth_tone(780.0, 1320.0, 0.11, 0.45, false)
	_streams["dash"] = _synth_noise(0.15, 0.32, true)
	_streams["jumppad"] = _synth_tone(180.0, 740.0, 0.24, 0.45, false)
	_streams["hurt"] = _synth_tone(150.0, 58.0, 0.16, 0.5, true)
	_streams["pickup"] = _synth_tone(520.0, 960.0, 0.16, 0.32, false)
	_streams["explosion"] = _synth_noise(0.32, 0.65, false)
	_streams["rocket"] = _synth_rocket()


func play(sfx_name: String, pitch_jitter: float = 0.06, volume_db: float = -4.0) -> void:
	if not enabled or not _streams.has(sfx_name):
		return
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = _streams[sfx_name]
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.volume_db = volume_db
	p.play()


func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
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
	return wav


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
