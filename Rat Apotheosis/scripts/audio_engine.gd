extends Node

## Self-contained procedural gothic soundtrack & SFX synthesizer for "Rat Apotheosis":
## - Scurrying gothic pizzicato foraging BGM vs Dramatic organ-choir Boss Card Battle BGM
## - Cute rat squeaks, crunchy food chomps, snap-trap CLACK, card whoosh, attacks, shields, Apotheosis!

const SAMPLE_RATE := 22050

var muted: bool = false
var boss_music_mode: bool = false

var _bgm_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0

var _bgm_forage: AudioStreamWAV
var _bgm_boss: AudioStreamWAV
var _sfx: Dictionary = {}


func _ready() -> void:
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.volume_db = -12.0
	add_child(_bgm_player)

	for _i in range(12):
		var p := AudioStreamPlayer.new()
		p.volume_db = -4.0
		add_child(p)
		_sfx_pool.append(p)

	_build_all()
	_bgm_player.stream = _bgm_forage
	_bgm_player.play()


func set_muted(m: bool) -> void:
	muted = m
	if muted:
		_bgm_player.stop()
	else:
		_bgm_player.stream = _bgm_boss if boss_music_mode else _bgm_forage
		_bgm_player.play()


func set_music_mode(is_boss: bool) -> void:
	if boss_music_mode == is_boss and _bgm_player.playing:
		return
	boss_music_mode = is_boss
	if muted:
		return
	_bgm_player.stream = _bgm_boss if is_boss else _bgm_forage
	_bgm_player.volume_db = -10.5 if is_boss else -13.0
	_bgm_player.play()


func play(id: String, pitch: float = 1.0, vol_db: float = -4.0) -> void:
	if muted or not _sfx.has(id):
		return
	var p: AudioStreamPlayer = _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	p.stream = _sfx[id]
	p.pitch_scale = pitch
	p.volume_db = vol_db
	p.play()


func _make_wav(buf: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in range(buf.size()):
		var v: int = int(clampf(buf[i], -1.0, 1.0) * 32767.0)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = buf.size()
	return wav


func _build_all() -> void:
	_bgm_forage = _synth_bgm(false)
	_bgm_boss = _synth_bgm(true)
	_sfx["squeak"] = _synth_squeak()
	_sfx["chomp"] = _synth_chomp()
	_sfx["rare_eat"] = _synth_chime([587.33, 880.0, 1174.66, 1479.98], 0.36)
	_sfx["trap_snap"] = _synth_trap_snap()
	_sfx["boss_gong"] = _synth_gong()
	_sfx["card_play"] = _synth_card_whoosh()
	_sfx["hit"] = _synth_hit()
	_sfx["shield"] = _synth_shield()
	_sfx["poison"] = _synth_poison()
	_sfx["apotheosis"] = _synth_apotheosis()
	_sfx["boss_hit"] = _synth_boss_slam()
	_sfx["win"] = _synth_chime([440.0, 554.37, 659.25, 880.0, 1108.73], 0.72)
	_sfx["lose"] = _synth_lose()
	_sfx["click"] = _synth_click()


func _synth_bgm(is_boss: bool) -> AudioStreamWAV:
	var bpm: float = 132.0 if is_boss else 116.0
	var beat_sec: float = 60.0 / bpm
	var beats: int = 16
	var n: int = int(beat_sec * float(beats) * float(SAMPLE_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)

	# Gothic D harmonic minor progression: Dm -> Bb -> Gm -> A7
	var roots := [146.83, 116.54, 98.00, 110.00]
	var arp := [
		[293.66, 349.23, 440.00, 587.33],
		[233.08, 293.66, 349.23, 466.16],
		[196.00, 233.08, 293.66, 392.00],
		[220.00, 277.18, 329.63, 440.00],
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 6666 if is_boss else 1234

	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var bf: float = t / beat_sec
		var bi: int = int(floor(bf))
		var bfrac: float = bf - float(bi)
		var bar: int = (bi / 4) % 4
		var notes: Array = arp[bar]

		var val: float = 0.0
		if is_boss:
			# Driving gothic pipe-organ + war drums!
			var root_f: float = float(roots[bar]) * 0.5
			var organ: float = 0.0
			for nf in notes:
				var f: float = float(nf)
				organ += sin(TAU * f * t) * 0.14 + sin(TAU * f * 2.0 * t) * 0.06
			var bass: float = (sin(TAU * root_f * t) * 0.65 + sin(TAU * root_f * 2.0 * t) * 0.35) * exp(-fmod(bf * 2.0, 1.0) * 4.5) * 0.38
			var kick: float = sin(TAU * (46.0 + 110.0 * exp(-bfrac * 26.0)) * bfrac * beat_sec) * exp(-bfrac * 15.0) * 0.42
			var snare: float = rng.randf_range(-1.0, 1.0) * exp(-bfrac * 22.0) * (0.18 if bi % 2 == 1 and bfrac < 0.2 else 0.0)
			val = organ * 0.42 + bass + kick + snare
		else:
			# Scurrying whimsical gothic pizzicato harpsichord & walking cello!
			var sixteenth_i: int = int(floor(bf * 4.0))
			var sf: float = fmod(bf * 4.0, 1.0)
			var melody_f: float = float(notes[sixteenth_i % 4]) * (2.0 if sixteenth_i % 8 == 6 else 1.0)
			var pizz: float = (sin(TAU * melody_f * t) * 0.6 + sin(TAU * melody_f * 2.0 * t) * 0.25) * exp(-sf * 13.0) * 0.26
			var cello_f: float = float(roots[bar]) * (1.5 if bi % 2 == 1 else 1.0)
			var cello: float = sin(TAU * cello_f * t) * exp(-bfrac * 5.0) * 0.30
			var tap: float = rng.randf_range(-1.0, 1.0) * exp(-bfrac * 38.0) * (0.09 if bi % 2 == 1 else 0.04)
			val = pizz + cello + tap

		buf[i] = clampf(val * 0.72, -0.95, 0.95)
	return _make_wav(buf, true)


func _synth_squeak() -> AudioStreamWAV:
	var dur := 0.11
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var p: float = float(i) / float(n)
		var f: float = lerpf(1650.0, 2950.0, sin(PI * p))
		phase += TAU * f / float(SAMPLE_RATE)
		var env: float = sin(PI * p) * exp(-p * 2.2)
		buf[i] = sin(phase) * env * 0.42
	return _make_wav(buf)


func _synth_chomp() -> AudioStreamWAV:
	var dur := 0.14
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	for i in range(n):
		var p: float = float(i) / float(n)
		var env: float = exp(-pow((p - 0.22) * 9.0, 2.0)) + 0.75 * exp(-pow((p - 0.65) * 10.0, 2.0))
		var crunch: float = rng.randf_range(-1.0, 1.0) * 0.55 + sin(TAU * lerpf(420.0, 160.0, p) * float(i) / float(SAMPLE_RATE)) * 0.45
		buf[i] = clampf(crunch * env * 0.65, -0.95, 0.95)
	return _make_wav(buf)


func _synth_trap_snap() -> AudioStreamWAV:
	var dur := 0.22
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 911
	for i in range(n):
		var p: float = float(i) / float(n)
		var t: float = float(i) / float(SAMPLE_RATE)
		var clack: float = rng.randf_range(-1.0, 1.0) * exp(-p * 22.0) * 0.85
		var spring: float = sin(TAU * lerpf(820.0, 240.0, p) * t) * exp(-p * 11.0) * 0.55
		buf[i] = clampf(clack + spring, -0.95, 0.95)
	return _make_wav(buf)


func _synth_gong() -> AudioStreamWAV:
	var dur := 1.1
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = exp(-t * 2.4)
		var v: float = sin(TAU * 110.0 * t) * 0.5 + sin(TAU * 164.8 * t) * 0.28 + sin(TAU * 238.0 * t) * 0.22 + sin(TAU * 387.0 * t) * 0.14 * exp(-t * 5.0)
		buf[i] = clampf(v * env * 0.78, -0.95, 0.95)
	return _make_wav(buf)


func _synth_card_whoosh() -> AudioStreamWAV:
	var dur := 0.13
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var lp: float = 0.0
	for i in range(n):
		var p: float = float(i) / float(n)
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.72 + w * 0.28
		buf[i] = (w - lp * 0.5) * sin(PI * p) * 0.52
	return _make_wav(buf)


func _synth_hit() -> AudioStreamWAV:
	var dur := 0.20
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	for i in range(n):
		var p: float = float(i) / float(n)
		var t: float = float(i) / float(SAMPLE_RATE)
		var punch: float = sin(TAU * lerpf(280.0, 62.0, p) * t) * exp(-p * 11.0) * 0.75
		var bite: float = rng.randf_range(-1.0, 1.0) * exp(-p * 16.0) * 0.45
		buf[i] = clampf(punch + bite, -0.95, 0.95)
	return _make_wav(buf)


func _synth_boss_slam() -> AudioStreamWAV:
	var dur := 0.34
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	for i in range(n):
		var p: float = float(i) / float(n)
		var t: float = float(i) / float(SAMPLE_RATE)
		var boom: float = sin(TAU * lerpf(150.0, 36.0, p) * t) * exp(-p * 6.5) * 0.85
		var crunch: float = rng.randf_range(-1.0, 1.0) * exp(-p * 12.0) * 0.50
		buf[i] = clampf(boom + crunch, -0.95, 0.95)
	return _make_wav(buf)


func _synth_shield() -> AudioStreamWAV:
	var dur := 0.26
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = exp(-t * 11.0)
		var v: float = sin(TAU * 520.0 * t) * 0.45 + sin(TAU * 785.0 * t) * 0.35 + sin(TAU * 1340.0 * t) * 0.20
		buf[i] = clampf(v * env * 0.75, -0.95, 0.95)
	return _make_wav(buf)


func _synth_poison() -> AudioStreamWAV:
	var dur := 0.32
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 505
	var prev: float = 0.0
	for i in range(n):
		var p: float = float(i) / float(n)
		var w: float = rng.randf_range(-1.0, 1.0)
		var hp: float = w - prev * 0.80
		prev = w
		var bub: float = sin(TAU * (320.0 + sin(p * 26.0) * 140.0) * float(i) / float(SAMPLE_RATE)) * 0.28
		buf[i] = clampf((hp * 0.55 + bub) * sin(PI * p) * 0.65, -0.95, 0.95)
	return _make_wav(buf)


func _synth_apotheosis() -> AudioStreamWAV:
	var dur := 1.05
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var chord := [293.66, 369.99, 440.0, 587.33, 739.99, 880.0, 1174.66]
	for i in range(n):
		var p: float = float(i) / float(n)
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = smoothstep(0.0, 0.08, p) * exp(-p * 1.8)
		var v: float = 0.0
		for f in chord:
			v += sin(TAU * float(f) * t) * 0.14
		var bass: float = sin(TAU * 73.42 * t) * exp(-p * 2.5) * 0.45
		buf[i] = clampf((v + bass) * env, -0.95, 0.95)
	return _make_wav(buf)


func _synth_chime(notes: Array, dur: float) -> AudioStreamWAV:
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var step: float = dur / float(maxi(notes.size(), 1))
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var v: float = 0.0
		for idx in range(notes.size()):
			var lt: float = t - float(idx) * step * 0.6
			if lt >= 0.0:
				var f: float = float(notes[idx])
				v += (sin(TAU * f * lt) * 0.65 + sin(TAU * f * 2.0 * lt) * 0.25) * exp(-lt * 8.5)
		buf[i] = clampf(v * 0.42, -0.95, 0.95)
	return _make_wav(buf)


func _synth_lose() -> AudioStreamWAV:
	var dur := 0.72
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var notes := [293.66, 277.18, 261.63, 220.0]
	for i in range(n):
		var p: float = float(i) / float(n)
		var t: float = float(i) / float(SAMPLE_RATE)
		var idx: int = mini(int(p * float(notes.size())), notes.size() - 1)
		var f: float = float(notes[idx])
		buf[i] = clampf(sin(TAU * f * t) * exp(-fmod(p * 4.0, 1.0) * 2.5) * 0.52, -0.95, 0.95)
	return _make_wav(buf)


func _synth_click() -> AudioStreamWAV:
	var dur := 0.05
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var p: float = float(i) / float(n)
		buf[i] = sin(TAU * lerpf(920.0, 460.0, p) * float(i) / float(SAMPLE_RATE)) * exp(-p * 20.0) * 0.4
	return _make_wav(buf)
