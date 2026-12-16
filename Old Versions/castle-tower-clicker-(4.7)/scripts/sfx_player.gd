extends Node
## Procedural Web/Desktop-safe AudioStreamWAV synthesizer for Castle Tower Clicker.
## Zero external audio assets: synthesizes tactile chiseled stone clacks, mortar grit,
## crystalline Masterwork Crit chimes, ascending pentatonic course plucks, medieval
## carillon story fanfares, celestial realm-loop chords, brass frenzy horns, and
## altitude-reactive seamless wind ambience.

const MIX_RATE := 22050
const VOICE_COUNT := 14

var _voices: Array[AudioStreamPlayer] = []
var _voice_idx: int = 0
var _cooldowns_ms: Dictionary = {}

var _wind_player: AudioStreamPlayer
var _wind_target_vol: float = 0.0
var _wind_cur_vol: float = 0.0
var _wind_target_pitch: float = 1.0

var _snd_bricks: Array[AudioStreamWAV] = []
var _snd_auto_tick: AudioStreamWAV
var _snd_crit: AudioStreamWAV
var _snd_courses: Array[AudioStreamWAV] = []
var _snd_story: AudioStreamWAV
var _snd_realm_loop: AudioStreamWAV
var _snd_upgrade: AudioStreamWAV
var _snd_frenzy: AudioStreamWAV
var _snd_treasure: AudioStreamWAV
var _snd_ui: AudioStreamWAV


func _ready() -> void:
	for _i in range(VOICE_COUNT):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_voices.append(p)

	# 3 slightly different stone-block thuds + gritty mortar tap
	_snd_bricks.append(_build_stone_clack(165.0, 420.0, 0.085, 0.28))
	_snd_bricks.append(_build_stone_clack(182.0, 470.0, 0.080, 0.27))
	_snd_bricks.append(_build_stone_clack(152.0, 390.0, 0.090, 0.29))
	_snd_auto_tick = _build_stone_clack(210.0, 520.0, 0.055, 0.12)

	# Crystalline Masterwork Chisel Crit
	_snd_crit = _build_chisel_crit(0.26, 0.24)

	# Ascending pentatonic course completion chimes (C5, D5, E5, G5, A5)
	var penta: Array[float] = [523.25, 587.33, 659.25, 783.99, 880.00]
	for f in penta:
		_snd_courses.append(_build_harp_bell(f, 0.28, 0.18))

	# Warm medieval carillon story chord (C5 - E5 - G5 - C6)
	_snd_story = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.50]), 0.036, 0.56, 0.22)

	# Celestial Realm Loop Breakthrough fanfare
	_snd_realm_loop = _build_arpeggio(PackedFloat32Array([392.0, 523.25, 659.25, 783.99, 1046.50, 1318.51, 1567.98]), 0.052, 1.05, 0.25)

	# Anvil / royal gold upgrade clink
	_snd_upgrade = _build_arpeggio(PackedFloat32Array([659.25, 987.77, 1318.51]), 0.028, 0.26, 0.19)

	# Royal Fever brass horn chord
	_snd_frenzy = _build_brass_horn(0.62, 0.24)

	# Sky Treasure sparkling chime
	_snd_treasure = _build_arpeggio(PackedFloat32Array([880.0, 1174.66, 1396.91, 1760.0]), 0.032, 0.42, 0.20)

	# Crisp parchment / stone UI click
	_snd_ui = _build_tone_glide(580.0, 860.0, 0.032, 0.13)

	# Looping seamless altitude wind ambience
	_wind_player = AudioStreamPlayer.new()
	_wind_player.bus = &"Master"
	_wind_player.stream = _build_wind_loop(2.6)
	add_child(_wind_player)


func _process(delta: float) -> void:
	var muted: bool = (not GameState.sound_enabled) or (not GameState.wind_ambience_enabled) or GameState.sfx_volume <= 0.01
	var tv: float = 0.0 if muted else _wind_target_vol * GameState.sfx_volume
	_wind_cur_vol = lerpf(_wind_cur_vol, tv, clampf(delta * 4.5, 0.0, 1.0))

	if _wind_cur_vol <= 0.004:
		if _wind_player.playing:
			_wind_player.stop()
	else:
		_wind_player.volume_db = linear_to_db(clampf(_wind_cur_vol, 0.001, 1.0))
		_wind_player.pitch_scale = clampf(_wind_target_pitch, 0.65, 1.45)
		if not _wind_player.playing:
			_wind_player.play()


func set_altitude_ambience(active: bool, altitude_m: float) -> void:
	if not active:
		_wind_target_vol = 0.0
		return
	var cyc: float = TowerEras.get_cycle_altitude(altitude_m) / TowerEras.LOOP_ALTITUDE_M
	# Gently rises in clouds & peaks, becomes airy ethereal hum at orbit
	_wind_target_vol = lerpf(0.045, 0.115, sin(cyc * PI))
	_wind_target_pitch = lerpf(0.84, 1.24, cyc)


func play_brick_place(slot_in_course: int = 0) -> void:
	if not _can_play(&"brick", 28):
		return
	var clip: AudioStreamWAV = _snd_bricks[randi() % _snd_bricks.size()]
	var pitch: float = 0.94 + float(slot_in_course) * 0.025 + randf_range(-0.03, 0.03)
	_play_clip(clip, 0.92, pitch)


func play_auto_brick_soft() -> void:
	if not _can_play(&"auto_brick", 115):
		return
	_play_clip(_snd_auto_tick, 0.50, randf_range(0.92, 1.12))


func play_crit_chisel() -> void:
	if not _can_play(&"crit", 45):
		return
	_play_clip(_snd_crit, 0.95, randf_range(0.98, 1.07))


func play_course_complete(course_in_story: int) -> void:
	if not _can_play(&"course", 90):
		return
	var idx: int = posmod(course_in_story, _snd_courses.size())
	_play_clip(_snd_courses[idx], 0.88, 1.0)


func play_story_complete() -> void:
	if not _can_play(&"story", 180):
		return
	_play_clip(_snd_story, 0.96, 1.0)


func play_realm_loop_fanfare() -> void:
	if not _can_play(&"realm", 300):
		return
	_play_clip(_snd_realm_loop, 1.0, 1.0)


func play_upgrade_buy() -> void:
	if not _can_play(&"upgrade", 55):
		return
	_play_clip(_snd_upgrade, 0.90, randf_range(0.97, 1.04))


func play_frenzy_horn() -> void:
	if not _can_play(&"frenzy", 350):
		return
	_play_clip(_snd_frenzy, 1.0, 1.0)


func play_treasure_chime() -> void:
	if not _can_play(&"treasure", 90):
		return
	_play_clip(_snd_treasure, 0.95, randf_range(0.98, 1.05))


func play_ui_click() -> void:
	if not _can_play(&"ui", 35):
		return
	_play_clip(_snd_ui, 0.72, randf_range(0.97, 1.05))


func _can_play(tag: StringName, min_gap_ms: int) -> bool:
	if not GameState.sound_enabled or GameState.sfx_volume <= 0.01:
		return false
	var now_ms: int = Time.get_ticks_msec()
	var prev_ms: int = int(_cooldowns_ms.get(tag, 0))
	if now_ms - prev_ms < min_gap_ms:
		return false
	_cooldowns_ms[tag] = now_ms
	return true


func _play_clip(clip: AudioStreamWAV, gain: float, pitch: float) -> void:
	if clip == null:
		return
	var p: AudioStreamPlayer = _voices[_voice_idx]
	_voice_idx = (_voice_idx + 1) % _voices.size()
	p.stream = clip
	p.pitch_scale = pitch
	p.volume_db = linear_to_db(clampf(gain * GameState.sfx_volume, 0.001, 1.2))
	p.play()


# ==============================================================================
# PROCEDURAL PCM SYNTHESIZERS
# ==============================================================================

func _pack_pcm16(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var n: int = samples.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in range(n):
		var v: int = clampi(int(round(clampf(samples[i], -1.0, 1.0) * 32767.0)), -32768, 32767)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav


func _build_stone_clack(f_body: float, f_tap: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(f_body * 100.0)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		# Heavy stone body thump with fast downward pitch drop
		var body_env: float = exp(-t * 42.0)
		var f_cur: float = f_body * (1.0 + 0.85 * exp(-t * 95.0))
		var body: float = sin(TAU * f_cur * t) * body_env * 0.72
		# Crisp granite click resonance
		var tap_env: float = exp(-t * 115.0)
		var tap: float = (sin(TAU * f_tap * t) * 0.55 + sin(TAU * f_tap * 2.13 * t) * 0.35) * tap_env * 0.55
		# Gritty mortar sand burst
		var grit_raw: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, grit_raw, 0.38)
		var grit: float = (grit_raw - lp * 0.45) * exp(-t * 68.0) * 0.34
		out[i] = (body + tap + grit) * amp
	return _pack_pcm16(out)


func _build_chisel_crit(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var env: float = exp(-t * 12.5) * clampf(t / 0.004, 0.0, 1.0)
		var thump: float = sin(TAU * 195.0 * t) * exp(-t * 50.0) * 0.45
		var ring: float = (
			sin(TAU * 1318.5 * t) * 0.48
			+ sin(TAU * 1975.5 * t) * 0.34
			+ sin(TAU * 2637.0 * t) * 0.22
		) * env
		out[i] = (thump + ring) * amp
	return _pack_pcm16(out)


func _build_harp_bell(freq: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var atk: float = clampf(t / 0.006, 0.0, 1.0)
		var env: float = exp(-t * 9.5) * atk
		var s: float = (
			sin(TAU * freq * t) * 0.65
			+ sin(TAU * freq * 2.0 * t) * 0.25 * exp(-t * 6.0)
			+ sin(TAU * freq * 3.0 * t) * 0.10 * exp(-t * 12.0)
		)
		out[i] = s * env * amp
	return _pack_pcm16(out)


func _build_arpeggio(freqs: PackedFloat32Array, step_s: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	for idx in range(freqs.size()):
		var f: float = freqs[idx]
		var start_i: int = int(float(idx) * step_s * float(MIX_RATE))
		for i in range(start_i, n):
			var lt: float = float(i - start_i) / float(MIX_RATE)
			var atk: float = clampf(lt / 0.008, 0.0, 1.0)
			var env: float = exp(-lt * 6.2) * atk
			var wave: float = sin(TAU * f * lt) * 0.68 + sin(TAU * f * 2.0 * lt) * 0.24 + sin(TAU * f * 3.0 * lt) * 0.08
			out[i] += wave * env * (amp / maxf(1.0, sqrt(float(freqs.size()))))
	return _pack_pcm16(out)


func _build_brass_horn(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var chord: Array[float] = [261.63, 392.00, 523.25]
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var atk: float = clampf(t / 0.045, 0.0, 1.0)
		var rel: float = clampf((dur - t) / 0.18, 0.0, 1.0)
		var env: float = atk * rel
		var acc: float = 0.0
		for f in chord:
			var f_vib: float = f * (1.0 + 0.004 * sin(TAU * 5.2 * t))
			acc += (sin(TAU * f_vib * t) * 0.55 + sin(TAU * f_vib * 2.0 * t) * 0.30 + sin(TAU * f_vib * 3.0 * t) * 0.15)
		out[i] = (acc / float(chord.size())) * env * amp
	return _pack_pcm16(out)


func _build_tone_glide(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var p: float = float(i) / float(maxi(1, n - 1))
		var f: float = lerpf(f0, f1, p)
		phase += TAU * f / float(MIX_RATE)
		var env: float = sin(p * PI)
		out[i] = sin(phase) * env * amp
	return _pack_pcm16(out)


func _build_wind_loop(dur: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4277
	var lp1: float = 0.0
	var lp2: float = 0.0
	# Generate filtered pink-ish wind noise then crossfade ends for seamless loop
	var raw := PackedFloat32Array()
	raw.resize(n)
	for i in range(n):
		var w: float = rng.randf_range(-1.0, 1.0)
		lp1 = lerpf(lp1, w, 0.045)
		lp2 = lerpf(lp2, lp1, 0.08)
		var t: float = float(i) / float(MIX_RATE)
		var swell: float = 0.72 + 0.28 * sin(TAU * t / dur)
		raw[i] = (lp2 * 2.6 + sin(TAU * 220.0 * t) * 0.015) * swell
	var fade: int = int(0.28 * float(MIX_RATE))
	for i in range(n):
		var s: float = raw[i]
		if i < fade:
			var a: float = float(i) / float(fade)
			s = lerpf(raw[n - fade + i], raw[i], a)
		out[i] = clampf(s, -0.95, 0.95)
	return _pack_pcm16(out, true)
