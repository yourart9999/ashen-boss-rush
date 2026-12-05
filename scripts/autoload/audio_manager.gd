extends Node
## Procedural Dark Medieval Audio Manager: dynamic BGM (Hub / Boss Phase 1 / Boss Phase 2) + full combat SFX.
## Automatically loads real .wav / .ogg files from assets/audio/ if present; otherwise synthesizes clean loops in memory.

const SAMPLE_RATE: int = 22050
const AUDIO_DIR: String = "res://assets/audio/"

var _sfx_cache: Dictionary[StringName, AudioStream] = {}
var _bgm_cache: Dictionary[StringName, AudioStream] = {}
var _players: Array[AudioStreamPlayer] = []
var _bgm_player: AudioStreamPlayer
var _next_idx: int = 0
var _current_bgm: StringName = &""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for _i: int in range(8):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)

	_bgm_player = AudioStreamPlayer.new()
	add_child(_bgm_player)

	_build_sfx_bank()
	_build_bgm_bank()
	SettingsManager.settings_changed.connect(_apply_volumes)
	_apply_volumes()


func _apply_volumes() -> void:
	var sfx_vol: float = SettingsManager.sfx_volume
	var sfx_db: float = -80.0 if sfx_vol <= 0.01 else linear_to_db(sfx_vol) - 4.0
	for p: AudioStreamPlayer in _players:
		p.volume_db = sfx_db

	var bgm_vol: float = SettingsManager.bgm_volume
	_bgm_player.volume_db = -80.0 if bgm_vol <= 0.01 else linear_to_db(bgm_vol) - 10.0


func play_sfx(sfx_id: StringName, pitch_jitter: float = 0.06) -> void:
	if SettingsManager.sfx_volume <= 0.01 or not _sfx_cache.has(sfx_id):
		return
	var p: AudioStreamPlayer = _players[_next_idx]
	_next_idx = (_next_idx + 1) % _players.size()
	p.stream = _sfx_cache[sfx_id]
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p.play()


func play_bgm(track_id: StringName) -> void:
	if not _bgm_cache.has(track_id):
		return
	if _current_bgm == track_id and _bgm_player.playing:
		return
	_current_bgm = track_id
	_bgm_player.stream = _bgm_cache[track_id]
	_bgm_player.pitch_scale = 1.08 if track_id == &"boss_p2" else 1.0
	_apply_volumes()
	_bgm_player.play()


func _build_sfx_bank() -> void:
	_register_sfx(&"slash", "sfx_slash.wav", _synth_sweep(420.0, 140.0, 0.11, true))
	_register_sfx(&"heavy", "sfx_heavy.wav", _synth_sweep(260.0, 75.0, 0.18, true))
	_register_sfx(&"skill", "sfx_skill.wav", _synth_sweep(520.0, 180.0, 0.22, false))
	_register_sfx(&"dodge", "sfx_dodge.wav", _synth_sweep(220.0, 95.0, 0.12, true))
	_register_sfx(&"perfect_dodge", "sfx_perfect_dodge.wav", _synth_clang(820.0, 1240.0, 0.20))
	_register_sfx(&"block", "sfx_block.wav", _synth_clang(420.0, 610.0, 0.14))
	_register_sfx(&"guard_counter", "sfx_guard_counter.wav", _synth_clang(640.0, 960.0, 0.26))
	_register_sfx(&"guard_break", "sfx_guard_break.wav", _synth_sweep(210.0, 50.0, 0.28, true))
	_register_sfx(&"parry", "sfx_parry_clang.wav", _synth_clang(1280.0, 1790.0, 0.24))
	_register_sfx(&"riposte", "sfx_riposte.wav", _synth_clang(320.0, 640.0, 0.30))
	_register_sfx(&"bleed", "sfx_bleed.wav", _synth_sweep(680.0, 110.0, 0.24, true))
	_register_sfx(&"swap", "sfx_swap.wav", _synth_clang(760.0, 520.0, 0.09))
	_register_sfx(&"knife", "sfx_knife.wav", _synth_sweep(980.0, 420.0, 0.08, false))
	_register_sfx(&"resin", "sfx_resin.wav", _synth_sweep(340.0, 760.0, 0.22, true))
	_register_sfx(&"physick", "sfx_physick.wav", _synth_clang(480.0, 720.0, 0.28))
	_register_sfx(&"hurt", "sfx_hurt.wav", _synth_sweep(160.0, 55.0, 0.16, true))
	_register_sfx(&"heal", "sfx_heal.wav", _synth_sweep(440.0, 880.0, 0.24, false))
	_register_sfx(&"phase_roar", "sfx_boss_roar.wav", _synth_sweep(130.0, 48.0, 0.42, true))
	_register_sfx(&"victory", "sfx_victory.wav", _synth_clang(523.25, 783.99, 0.45))
	_register_sfx(&"achievement", "sfx_achievement.wav", _synth_clang(587.33, 880.0, 0.38))
	_register_sfx(&"bonfire", "sfx_bonfire.wav", _synth_sweep(260.0, 620.0, 0.48, true))
	_register_sfx(&"chest", "sfx_chest.wav", _synth_clang(392.0, 587.33, 0.32))
	_register_sfx(&"gate_open", "sfx_gate_open.wav", _synth_sweep(150.0, 62.0, 0.45, true))
	_register_sfx(&"dialogue", "sfx_dialogue.wav", _synth_clang(520.0, 660.0, 0.05))
	_register_sfx(&"fog_enter", "sfx_fog_enter.wav", _synth_sweep(180.0, 340.0, 0.50, true))
	_register_sfx(&"bloodstain", "sfx_bloodstain.wav", _synth_clang(440.0, 880.0, 0.36))
	_register_sfx(&"illusory_wall", "sfx_illusory_wall.wav", _synth_sweep(640.0, 180.0, 0.35, true))


func _build_bgm_bank() -> void:
	# Dark medieval D-minor / Phrygian cathedral drones & haunting plucked leads
	var hub_notes: Array[float] = [146.83, 174.61, 220.00, 174.61, 130.81, 164.81, 220.00, 164.81]
	var bastion_notes: Array[float] = [146.83, 130.81, 164.81, 146.83, 110.00, 130.81, 174.61, 130.81]
	var mire_notes: Array[float] = [130.81, 155.56, 196.00, 155.56, 116.54, 146.83, 174.61, 130.81]
	var caldera_notes: Array[float] = [146.83, 155.56, 185.00, 155.56, 146.83, 116.54, 110.00, 130.81]
	var catacombs_notes: Array[float] = [110.00, 116.54, 146.83, 116.54, 98.00, 110.00, 130.81, 98.00]
	var cathedral_notes: Array[float] = [146.83, 220.00, 207.65, 174.61, 164.81, 220.00, 233.08, 174.61]
	var boss1_notes: Array[float] = [146.83, 146.83, 174.61, 155.56, 146.83, 130.81, 110.00, 130.81]
	var boss2_notes: Array[float] = [146.83, 220.00, 233.08, 174.61, 146.83, 207.65, 196.00, 130.81]
	_register_bgm(&"hub", "bgm_hub.ogg", _synth_medieval_loop(hub_notes, 73.42, 0.68, false))
	_register_bgm(&"sanctuary", "bgm_sanctuary.ogg", _synth_medieval_loop(hub_notes, 73.42, 0.72, false))
	_register_bgm(&"bastion", "bgm_bastion.ogg", _synth_medieval_loop(bastion_notes, 65.41, 0.56, false))
	_register_bgm(&"mire", "bgm_mire.ogg", _synth_medieval_loop(mire_notes, 61.74, 0.62, false))
	_register_bgm(&"caldera", "bgm_caldera.ogg", _synth_medieval_loop(caldera_notes, 73.42, 0.48, true))
	_register_bgm(&"catacombs", "bgm_catacombs.ogg", _synth_medieval_loop(catacombs_notes, 55.00, 0.70, false))
	_register_bgm(&"cathedral", "bgm_cathedral.ogg", _synth_medieval_loop(cathedral_notes, 73.42, 0.50, true))
	_register_bgm(&"boss_p1", "bgm_boss.ogg", _synth_medieval_loop(boss1_notes, 73.42, 0.34, true))
	_register_bgm(&"boss_p2", "bgm_boss_p2.ogg", _synth_medieval_loop(boss2_notes, 73.42, 0.26, true))


func _register_sfx(id: StringName, filename: String, fallback: AudioStreamWAV) -> void:
	var custom_path: String = AUDIO_DIR + filename
	if ResourceLoader.exists(custom_path):
		var loaded := load(custom_path) as AudioStream
		if loaded != null:
			_sfx_cache[id] = loaded
			return
	_sfx_cache[id] = fallback


func _register_bgm(id: StringName, filename: String, fallback: AudioStreamWAV) -> void:
	var custom_path: String = AUDIO_DIR + filename
	if ResourceLoader.exists(custom_path):
		var loaded := load(custom_path) as AudioStream
		if loaded != null:
			_bgm_cache[id] = loaded
			return
	_bgm_cache[id] = fallback


func _synth_medieval_loop(notes: Array[float], drone_hz: float, step_sec: float, with_drums: bool) -> AudioStreamWAV:
	var total_sec: float = float(notes.size()) * step_sec
	var count: int = maxi(int(float(SAMPLE_RATE) * total_sec), 1)
	var step_samples: int = maxi(int(float(SAMPLE_RATE) * step_sec), 1)
	var data := PackedByteArray()
	data.resize(count * 2)

	for i: int in range(count):
		var sec: float = float(i) / float(SAMPLE_RATE)
		var step_idx: int = mini(int(floorf(float(i) / float(step_samples))), notes.size() - 1)
		var local_t: float = float(i % step_samples) / float(step_samples)
		var note_hz: float = notes[step_idx]

		# Low cathedral drone (fundamental + fifth)
		var drone: float = sin(TAU * drone_hz * sec) * 0.28 + sin(TAU * drone_hz * 1.5 * sec) * 0.14
		# Haunting plucked lute/bell lead
		var lead_env: float = exp(-local_t * 3.8)
		var lead: float = (sin(TAU * note_hz * sec) * 0.32 + sin(TAU * note_hz * 2.0 * sec) * 0.12) * lead_env
		# Deep war-drum pulse on downbeats for boss tracks
		var drum: float = 0.0
		if with_drums and (step_idx % 2 == 0) and local_t < 0.30:
			var drum_env: float = exp(-local_t * 14.0)
			var drum_hz: float = lerpf(110.0, 46.0, local_t / 0.30)
			drum = sin(TAU * drum_hz * sec) * 0.34 * drum_env

		var sample: float = clampf(drone + lead + drum, -0.95, 0.95)
		data.encode_s16(i * 2, int(sample * 24000.0))

	var wav := _make_wav(data)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	return wav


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
