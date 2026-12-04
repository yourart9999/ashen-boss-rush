extends Node
## Procedural retro SFX manager. Automatically loads real .wav files from assets/audio/ if present,
## otherwise synthesizes clean placeholder sound effects in memory (zero external files required).

const SAMPLE_RATE: int = 22050

var _sfx_cache: Dictionary[StringName, AudioStream] = {}
var _players: Array[AudioStreamPlayer] = []
var _next_idx: int = 0


func _ready() -> void:
	for _i: int in range(6):
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)
	_build_sfx_bank()


func play_sfx(sfx_id: StringName, pitch_jitter: float = 0.06) -> void:
	if not _sfx_cache.has(sfx_id):
		return
	var p: AudioStreamPlayer = _players[_next_idx]
	_next_idx = (_next_idx + 1) % _players.size()
	p.stream = _sfx_cache[sfx_id]
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p.play()


const AUDIO_DIR: String = "res://assets/audio/"


func _build_sfx_bank() -> void:
	_register_sfx(&"slash", "sfx_slash.wav", _synth_sweep(420.0, 140.0, 0.11, true))
	_register_sfx(&"heavy", "sfx_heavy.wav", _synth_sweep(260.0, 75.0, 0.18, true))
	_register_sfx(&"skill", "sfx_skill.wav", _synth_sweep(520.0, 180.0, 0.22, false))
	_register_sfx(&"dodge", "sfx_dodge.wav", _synth_sweep(220.0, 95.0, 0.12, true))
	_register_sfx(&"block", "sfx_block.wav", _synth_clang(420.0, 610.0, 0.14))
	_register_sfx(&"guard_break", "sfx_guard_break.wav", _synth_sweep(210.0, 50.0, 0.28, true))
	_register_sfx(&"parry", "sfx_parry_clang.wav", _synth_clang(1280.0, 1790.0, 0.24))
	_register_sfx(&"riposte", "sfx_riposte.wav", _synth_clang(320.0, 640.0, 0.30))
	_register_sfx(&"bleed", "sfx_bleed.wav", _synth_sweep(680.0, 110.0, 0.24, true))
	_register_sfx(&"hurt", "sfx_hurt.wav", _synth_sweep(160.0, 55.0, 0.16, true))
	_register_sfx(&"heal", "sfx_heal.wav", _synth_sweep(440.0, 880.0, 0.24, false))
	_register_sfx(&"phase_roar", "sfx_boss_roar.wav", _synth_sweep(130.0, 48.0, 0.42, true))
	_register_sfx(&"victory", "sfx_victory.wav", _synth_clang(523.25, 783.99, 0.45))


func _register_sfx(id: StringName, filename: String, fallback: AudioStreamWAV) -> void:
	var custom_path: String = AUDIO_DIR + filename
	if ResourceLoader.exists(custom_path):
		var loaded := load(custom_path) as AudioStream
		if loaded != null:
			_sfx_cache[id] = loaded
			return
	_sfx_cache[id] = fallback


func _synth_sweep(start_hz: float, end_hz: float, duration: float, add_noise: bool) -> AudioStreamWAV:
	var count: int = maxi(int(float(SAMPLE_RATE) * duration), 1)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var hz: float = lerpf(start_hz, end_hz, t)
		phase += TAU * hz / float(SAMPLE_RATE)
		var env: float = (1.0 - t) * (1.0 - t)
		var sample: float = sin(phase) * 0.55
		if add_noise:
			sample += randf_range(-0.35, 0.35)
		var val: int = clampi(int(sample * env * 28000.0), -32767, 32767)
		data.encode_s16(i * 2, val)
	return _make_wav(data)


func _synth_clang(hz_a: float, hz_b: float, duration: float) -> AudioStreamWAV:
	var count: int = maxi(int(float(SAMPLE_RATE) * duration), 1)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var sec: float = float(i) / float(SAMPLE_RATE)
		var env: float = exp(-t * 6.0)
		var wave: float = sin(TAU * hz_a * sec) * 0.5 + sin(TAU * hz_b * sec) * 0.4 + sin(TAU * hz_a * 2.13 * sec) * 0.2
		var val: int = clampi(int(wave * env * 28000.0), -32767, 32767)
		data.encode_s16(i * 2, val)
	return _make_wav(data)


func _make_wav(pcm16: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm16
	return wav
