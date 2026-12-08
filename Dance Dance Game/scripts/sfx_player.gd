extends Node
## Procedural desktop/web-safe arcade rhythm SFX engine using AudioStreamWAV.
## Synthesizes crisp hit claps/ticks, hold sparkles, combo bursts, countdown ticks,
## misses, UI clicks, and stage clear / fail fanfares with zero external audio files.

const MIX_RATE := 22050
const VOICE_COUNT := 16

var _players: Array[AudioStreamPlayer] = []
var _cursor: int = 0

var _snd_ui: AudioStreamWAV
var _snd_nav: AudioStreamWAV
var _snd_hit_marv: AudioStreamWAV
var _snd_hit_perf: AudioStreamWAV
var _snd_hit_great: AudioStreamWAV
var _snd_hit_good: AudioStreamWAV
var _snd_hold_ok: AudioStreamWAV
var _snd_miss: AudioStreamWAV
var _snd_fever: AudioStreamWAV
var _snd_count_tick: AudioStreamWAV
var _snd_count_go: AudioStreamWAV
var _snd_clear: AudioStreamWAV
var _snd_full_combo: AudioStreamWAV
var _snd_fail: AudioStreamWAV


func _ready() -> void:
	for i in range(VOICE_COUNT):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_players.append(p)

	_snd_ui = _build_glide(660.0, 990.0, 0.036, 0.16)
	_snd_nav = _build_glide(480.0, 620.0, 0.024, 0.11)
	_snd_hit_marv = _build_hit_snap(1680.0, 0.048, 0.24, 0.30)
	_snd_hit_perf = _build_hit_snap(1320.0, 0.044, 0.20, 0.24)
	_snd_hit_great = _build_hit_snap(980.0, 0.040, 0.16, 0.18)
	_snd_hit_good = _build_hit_snap(680.0, 0.038, 0.13, 0.12)
	_snd_hold_ok = _build_arpeggio(PackedFloat32Array([1046.5, 1567.98]), 0.022, 0.15, 0.20)
	_snd_miss = _build_glide(190.0, 92.0, 0.095, 0.18)
	_snd_fever = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 1318.51]), 0.032, 0.42, 0.22)
	_snd_count_tick = _build_hit_snap(920.0, 0.06, 0.22, 0.08)
	_snd_count_go = _build_arpeggio(PackedFloat32Array([783.99, 1046.5, 1567.98]), 0.025, 0.24, 0.24)
	_snd_clear = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 1318.51, 1567.98]), 0.055, 0.72, 0.25)
	_snd_full_combo = _build_arpeggio(PackedFloat32Array([587.33, 739.99, 880.0, 1174.66, 1479.98, 1760.0, 2349.32]), 0.052, 0.90, 0.26)
	_snd_fail = _build_arpeggio(PackedFloat32Array([329.63, 293.66, 246.94, 196.0]), 0.10, 0.62, 0.22)


func play_ui_click() -> void:
	_play(_snd_ui, -9.0, randf_range(0.97, 1.04))


func play_nav() -> void:
	_play(_snd_nav, -13.0, randf_range(0.96, 1.05))


func play_hit(grade: StringName) -> void:
	if not GameState.hit_sfx_enabled:
		return
	match grade:
		&"marvelous":
			_play(_snd_hit_marv, -10.5, randf_range(0.99, 1.02))
		&"perfect":
			_play(_snd_hit_perf, -11.5, randf_range(0.98, 1.03))
		&"great":
			_play(_snd_hit_great, -13.0, randf_range(0.97, 1.03))
		_:
			_play(_snd_hit_good, -14.5, randf_range(0.95, 1.04))


func play_hold_ok() -> void:
	if not GameState.hit_sfx_enabled:
		return
	_play(_snd_hold_ok, -11.0, 1.0)


func play_miss() -> void:
	_play(_snd_miss, -12.0, randf_range(0.94, 1.05))


func play_fever() -> void:
	_play(_snd_fever, -7.5, 1.0)


func play_count_tick(is_go: bool = false) -> void:
	if is_go:
		_play(_snd_count_go, -7.0, 1.0)
	else:
		_play(_snd_count_tick, -9.0, 1.0)


func play_stage_clear(full_combo: bool = false) -> void:
	if full_combo:
		_play(_snd_full_combo, -4.0, 1.0)
	else:
		_play(_snd_clear, -4.5, 1.0)


func play_stage_fail() -> void:
	_play(_snd_fail, -5.5, 1.0)


func _play(stream: AudioStreamWAV, base_db: float, pitch_scale: float) -> void:
	if stream == null or not GameState.sfx_enabled:
		return
	var vol_lin: float = clampf(GameState.sfx_volume, 0.0, 1.0)
	if vol_lin <= 0.005:
		return
	var p: AudioStreamPlayer = _players[_cursor]
	_cursor = (_cursor + 1) % _players.size()
	p.stop()
	p.stream = stream
	p.volume_db = base_db + linear_to_db(vol_lin)
	p.pitch_scale = clampf(pitch_scale, 0.5, 2.0)
	p.play()


func _pack_pcm16(samples: PackedFloat32Array) -> AudioStreamWAV:
	var n: int = samples.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in range(n):
		var s: float = clampf(samples[i], -1.0, 1.0)
		var v: int = int(round(s * 32767.0))
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	return wav


func _build_glide(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(f0, f1, pow(t, 0.65))
		ph += TAU * freq / float(MIX_RATE)
		var env: float = minf(1.0, t * 32.0) * pow(1.0 - t, 1.75)
		out[i] = sin(ph) * env * amp
	return _pack_pcm16(out)


func _build_hit_snap(tone_hz: float, dur: float, amp: float, noise_mix: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(tone_hz * 11.0)
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var sec: float = float(i) / float(MIX_RATE)
		var freq: float = tone_hz * (0.68 + 0.52 * exp(-sec * 95.0))
		ph += TAU * freq / float(MIX_RATE)
		var tone: float = sin(ph) * 0.72 + sin(ph * 2.0) * 0.28
		var nz: float = rng.randf_range(-1.0, 1.0) * exp(-sec * 160.0)
		var env: float = minf(1.0, t * 60.0) * exp(-sec * 72.0)
		out[i] = lerpf(tone, nz, noise_mix) * env * amp
	return _pack_pcm16(out)


func _build_arpeggio(freqs: PackedFloat32Array, step: float, total_dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(total_dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	for note_idx in range(freqs.size()):
		var start_s: float = float(note_idx) * step
		var start_i: int = int(start_s * MIX_RATE)
		var f: float = freqs[note_idx]
		var note_dur: float = maxf(0.10, total_dur - start_s)
		var note_n: int = mini(n - start_i, int(note_dur * MIX_RATE))
		for j in range(note_n):
			var lt: float = float(j) / float(maxi(1, note_n))
			var env: float = minf(1.0, lt * 36.0) * pow(1.0 - lt, 1.85)
			var ph: float = TAU * f * float(j) / float(MIX_RATE)
			var s: float = (sin(ph) * 0.72 + sin(ph * 2.0) * 0.20 + sin(ph * 3.0) * 0.08) * env
			out[start_i + j] += s * amp / sqrt(float(maxi(1, freqs.size())) * 0.65)
	return _pack_pcm16(out)
