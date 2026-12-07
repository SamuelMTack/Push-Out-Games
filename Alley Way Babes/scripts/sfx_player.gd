extends Node
## Lightweight procedural sound effects player (zero external audio files needed).
## Respects `GameState.sound_enabled` automatically.

const MIX_RATE := 22050
const VOICE_COUNT := 8

var _players: Array[AudioStreamPlayer] = []
var _voice_cursor: int = 0

var _snd_pickup: AudioStreamWAV
var _snd_drop: AudioStreamWAV
var _snd_snap: AudioStreamWAV
var _snd_victory: AudioStreamWAV
var _snd_ui: AudioStreamWAV
var _snd_scatter: AudioStreamWAV


func _ready() -> void:
	for i in range(VOICE_COUNT):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_players.append(p)

	_snd_pickup = _build_tone_click(360.0, 520.0, 0.055, 0.22)
	_snd_drop = _build_tone_click(210.0, 125.0, 0.065, 0.20)
	_snd_snap = _build_snap_chime()
	_snd_victory = _build_victory_arpeggio()
	_snd_ui = _build_tone_click(560.0, 740.0, 0.04, 0.14)
	_snd_scatter = _build_scatter_whoosh()


func play_pickup() -> void:
	_play(_snd_pickup, -5.0, randf_range(0.96, 1.05))


func play_drop() -> void:
	_play(_snd_drop, -7.0, randf_range(0.94, 1.04))


func play_snap(combo: int = 0) -> void:
	var semitone_boost := clampi(combo, 0, 8)
	var pitch := pow(2.0, float(semitone_boost) * 0.5 / 12.0)
	_play(_snd_snap, -2.5, pitch)


func play_victory() -> void:
	_play(_snd_victory, -2.0, 1.0)


func play_ui_click() -> void:
	_play(_snd_ui, -7.0, randf_range(0.98, 1.03))


func play_scatter() -> void:
	_play(_snd_scatter, -6.0, 1.0)


func _play(stream: AudioStreamWAV, volume_db: float, pitch_scale: float) -> void:
	if stream == null or not GameState.sound_enabled:
		return
	var player := _players[_voice_cursor]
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
		var clamped := clampf(samples[i], -1.0, 1.0)
		data.encode_s16(i * 2, int(round(clamped * 32767.0)))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav


func _build_tone_click(freq_start: float, freq_end: float, duration: float, amp: float) -> AudioStreamWAV:
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var freq := lerpf(freq_start, freq_end, t)
		phase += TAU * freq / float(MIX_RATE)
		var env := pow(1.0 - t, 2.2) * minf(1.0, float(i) / 45.0)
		samples[i] = sin(phase) * env * amp
	return _make_wav(samples)


func _build_snap_chime() -> AudioStreamWAV:
	var duration := 0.24
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var sec := float(i) / float(MIX_RATE)
		var attack := minf(1.0, sec / 0.004)
		# Crisp tactile wooden click transient
		var click := sin(TAU * 420.0 * sec) * exp(-sec * 65.0) * 0.36
		# Warm dual-harmonic confirmation chime
		var tone_a := sin(TAU * 659.25 * sec) * exp(-sec * 15.0) * 0.28 # E5
		var tone_b := sin(TAU * 987.77 * sec) * exp(-sec * 19.0) * 0.18 # B5
		var tone_c := sin(TAU * 1318.5 * sec) * exp(-sec * 24.0) * 0.09 # E6
		samples[i] = (click + tone_a + tone_b + tone_c) * attack
	return _make_wav(samples)


func _build_victory_arpeggio() -> AudioStreamWAV:
	var notes: Array[float] = [523.25, 659.25, 783.99, 987.77, 1046.50, 1318.51]
	var step := 0.085
	var tail := 0.62
	var duration := step * float(notes.size()) + tail
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	samples.fill(0.0)
	for n_idx in range(notes.size()):
		var freq := notes[n_idx]
		var start_i := int(float(n_idx) * step * MIX_RATE)
		var note_len := int(0.58 * MIX_RATE)
		for j in range(note_len):
			var idx := start_i + j
			if idx >= count:
				break
			var sec := float(j) / float(MIX_RATE)
			var env := minf(1.0, sec / 0.008) * exp(-sec * 5.2)
			var val := (sin(TAU * freq * sec) * 0.72 + sin(TAU * freq * 2.0 * sec) * 0.22 + sin(TAU * freq * 3.0 * sec) * 0.06) * env * 0.22
			samples[idx] += val
	return _make_wav(samples)


func _build_scatter_whoosh() -> AudioStreamWAV:
	var duration := 0.16
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var lowpass := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var noise := rng.randf_range(-1.0, 1.0)
		lowpass = lerpf(lowpass, noise, 0.22)
		var env := sin(PI * t) * (1.0 - t * 0.4)
		samples[i] = lowpass * env * 0.24
	return _make_wav(samples)
