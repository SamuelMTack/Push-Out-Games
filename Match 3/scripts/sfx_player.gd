extends Node
## Procedural Web/Desktop-safe sound effects engine using AudioStreamWAV.
## Zero external audio files required; automatically respects `GameState.sound_enabled`.

const MIX_RATE := 22050
const VOICE_COUNT := 12

var _players: Array[AudioStreamPlayer] = []
var _voice_cursor: int = 0

var _snd_ui: AudioStreamWAV
var _snd_slide_tick: AudioStreamWAV
var _snd_swap: AudioStreamWAV
var _snd_invalid: AudioStreamWAV
var _snd_match: AudioStreamWAV
var _snd_match_fav: AudioStreamWAV
var _snd_special_spawn: AudioStreamWAV
var _snd_special_blast: AudioStreamWAV
var _snd_extra_move: AudioStreamWAV
var _snd_stage_1: AudioStreamWAV
var _snd_stage_2: AudioStreamWAV
var _snd_stage_3: AudioStreamWAV
var _snd_shuffle: AudioStreamWAV
var _snd_victory: AudioStreamWAV
var _snd_fail: AudioStreamWAV


func _ready() -> void:
	for i in range(VOICE_COUNT):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_players.append(p)

	_snd_ui = _build_glide(580.0, 780.0, 0.042, 0.16)
	_snd_slide_tick = _build_glide(420.0, 520.0, 0.026, 0.11)
	_snd_swap = _build_glide(310.0, 490.0, 0.075, 0.18)
	_snd_invalid = _build_glide(230.0, 145.0, 0.11, 0.20)
	_snd_match = _build_bell_chord(PackedFloat32Array([523.25, 659.25, 783.99]), 0.24, 0.24)
	_snd_match_fav = _build_bell_chord(PackedFloat32Array([587.33, 739.99, 880.0, 1174.66]), 0.28, 0.26)
	_snd_special_spawn = _build_arpeggio(PackedFloat32Array([783.99, 1046.50, 1318.51, 1567.98]), 0.04, 0.30, 0.18)
	_snd_special_blast = _build_crystal_blast()
	_snd_extra_move = _build_arpeggio(PackedFloat32Array([659.25, 987.77, 1318.51]), 0.055, 0.32, 0.18)
	_snd_stage_1 = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.50]), 0.068, 0.52, 0.22)
	_snd_stage_2 = _build_arpeggio(PackedFloat32Array([587.33, 739.99, 880.0, 1174.66, 1479.98]), 0.062, 0.56, 0.23)
	_snd_stage_3 = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 987.77, 1046.50, 1318.51, 1567.98]), 0.06, 0.72, 0.23)
	_snd_shuffle = _build_whoosh(0.18, 0.22)
	_snd_victory = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.50, 1174.66, 1318.51, 1567.98]), 0.08, 0.78, 0.24)
	_snd_fail = _build_arpeggio(PackedFloat32Array([440.0, 392.0, 349.23, 293.66]), 0.11, 0.48, 0.18)


func play_ui_click() -> void:
	_play(_snd_ui, -7.0, randf_range(0.98, 1.04))


func play_slide_tick(offset_steps: int = 0) -> void:
	var semi: float = float(absi(offset_steps) % 7) * 0.45
	_play(_snd_slide_tick, -10.5, pow(2.0, semi / 12.0))


func play_swap() -> void:
	_play(_snd_swap, -6.5, randf_range(0.96, 1.05))


func play_invalid() -> void:
	_play(_snd_invalid, -5.5, 1.0)


func play_match(combo_step: int = 1, is_favorite: bool = false) -> void:
	var boost: int = clampi(combo_step - 1, 0, 10)
	var pitch: float = pow(2.0, float(boost) * 1.15 / 12.0)
	_play(_snd_match_fav if is_favorite else _snd_match, -3.2, pitch)


func play_special_spawn() -> void:
	_play(_snd_special_spawn, -3.5, 1.0)


func play_special_blast() -> void:
	_play(_snd_special_blast, -2.5, randf_range(0.96, 1.04))


func play_extra_move() -> void:
	_play(_snd_extra_move, -4.0, 1.0)


func play_stage_unlock(stage_idx: int) -> void:
	match stage_idx:
		0:
			_play(_snd_stage_1, -1.5, 1.0)
		1:
			_play(_snd_stage_2, -1.2, 1.0)
		_:
			_play(_snd_stage_3, -1.0, 1.0)


func play_shuffle() -> void:
	_play(_snd_shuffle, -6.0, 1.0)


func play_victory() -> void:
	_play(_snd_victory, -1.5, 1.0)


func play_out_of_moves() -> void:
	_play(_snd_fail, -4.0, 1.0)


func _play(stream: AudioStreamWAV, volume_db: float, pitch_scale: float) -> void:
	if stream == null or not GameState.sound_enabled:
		return
	var player: AudioStreamPlayer = _players[_voice_cursor]
	_voice_cursor = (_voice_cursor + 1) % _players.size()
	player.stop()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	player.play()


func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var clamped: float = clampf(samples[i], -1.0, 1.0)
		data.encode_s16(i * 2, int(round(clamped * 32767.0)))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav


func _build_glide(freq_start: float, freq_end: float, duration: float, amp: float) -> AudioStreamWAV:
	var count: int = int(duration * float(MIX_RATE))
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(maxi(1, count))
		var freq: float = lerpf(freq_start, freq_end, t)
		phase += TAU * freq / float(MIX_RATE)
		var env: float = pow(1.0 - t, 2.0) * minf(1.0, float(i) / 36.0)
		samples[i] = sin(phase) * env * amp
	return _make_wav(samples)


func _build_bell_chord(freqs: PackedFloat32Array, duration: float, amp: float) -> AudioStreamWAV:
	var count: int = int(duration * float(MIX_RATE))
	var samples := PackedFloat32Array()
	samples.resize(count)
	var weight: float = amp / float(maxi(1, freqs.size()))
	for i in range(count):
		var sec: float = float(i) / float(MIX_RATE)
		var attack: float = minf(1.0, sec / 0.005)
		var val: float = sin(TAU * 380.0 * sec) * exp(-sec * 60.0) * 0.16
		for n_idx in range(freqs.size()):
			var f: float = freqs[n_idx]
			var decay: float = 11.5 + float(n_idx) * 2.5
			var harmonic: float = sin(TAU * f * sec) * 0.74 + sin(TAU * f * 2.0 * sec) * 0.26
			val += harmonic * exp(-sec * decay) * weight
		samples[i] = val * attack
	return _make_wav(samples)


func _build_arpeggio(notes: PackedFloat32Array, step: float, tail: float, amp: float) -> AudioStreamWAV:
	var duration: float = step * float(notes.size()) + tail
	var count: int = int(duration * float(MIX_RATE))
	var samples := PackedFloat32Array()
	samples.resize(count)
	samples.fill(0.0)
	for n_idx in range(notes.size()):
		var freq: float = notes[n_idx]
		var start_i: int = int(float(n_idx) * step * float(MIX_RATE))
		var note_len: int = int(tail * float(MIX_RATE))
		for j in range(note_len):
			var idx: int = start_i + j
			if idx >= count:
				break
			var sec: float = float(j) / float(MIX_RATE)
			var env: float = minf(1.0, sec / 0.007) * exp(-sec * 5.0)
			var val: float = (
				sin(TAU * freq * sec) * 0.70
				+ sin(TAU * freq * 2.0 * sec) * 0.22
				+ sin(TAU * freq * 3.0 * sec) * 0.08
			) * env * amp
			samples[idx] += val
	return _make_wav(samples)


func _build_crystal_blast() -> AudioStreamWAV:
	var duration: float = 0.34
	var count: int = int(duration * float(MIX_RATE))
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001
	var lp: float = 0.0
	for i in range(count):
		var sec: float = float(i) / float(MIX_RATE)
		var env: float = minf(1.0, sec / 0.004) * exp(-sec * 9.0)
		var sub: float = sin(TAU * lerpf(210.0, 68.0, minf(1.0, sec * 4.0)) * sec) * exp(-sec * 13.0) * 0.34
		var sparkle: float = (sin(TAU * 1046.5 * sec) + sin(TAU * 1567.98 * sec) * 0.6) * exp(-sec * 10.5) * 0.15
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.28)
		var burst: float = lp * exp(-sec * 18.0) * 0.24
		samples[i] = (sub + sparkle + burst) * env
	return _make_wav(samples)


func _build_whoosh(duration: float, amp: float) -> AudioStreamWAV:
	var count: int = int(duration * float(MIX_RATE))
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var lp: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(maxi(1, count))
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.24)
		var env: float = sin(PI * t) * (1.0 - t * 0.35)
		samples[i] = lp * env * amp
	return _make_wav(samples)
