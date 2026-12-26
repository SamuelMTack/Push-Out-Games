extends Node

## Multi-track real-time musical instrument synthesizer for "Quantize Groove".
## Pre-synthesizes warm studio-grade drums, hi-hats, funk bass, silky Rhodes electric piano,
## punchy brass horns, robotic vs soulful vibrato solo sax, metronome, and tactile snap SFX!

const SAMPLE_RATE := 22050

var muted: bool = false
var metronome_on: bool = true

var _voices: Array[AudioStreamPlayer] = []
var _voice_idx: int = 0
var _samples: Dictionary = {}


func _ready() -> void:
	for _i in range(28):
		var p := AudioStreamPlayer.new()
		p.volume_db = -5.0
		add_child(p)
		_voices.append(p)
	_build_instrument_bank()


func play_sample(key: String, velocity: float = 0.85, pitch_scale: float = 1.0, extra_db: float = 0.0) -> void:
	if muted or not _samples.has(key):
		return
	var p: AudioStreamPlayer = _voices[_voice_idx]
	_voice_idx = (_voice_idx + 1) % _voices.size()
	p.stream = _samples[key]
	p.pitch_scale = pitch_scale
	var vel_db: float = lerpf(-16.0, -2.5, clampf(velocity, 0.1, 1.0)) + extra_db
	p.volume_db = vel_db
	p.play()


func play_metronome(is_downbeat: bool) -> void:
	if muted or not metronome_on:
		return
	play_sample("metro_hi" if is_downbeat else "metro_lo", 0.55, 1.0, -5.0)


func play_ui(id: String, pitch: float = 1.0) -> void:
	if muted or not _samples.has(id):
		return
	play_sample(id, 0.85, pitch, -2.0)


func _make_wav(buf: PackedFloat32Array) -> AudioStreamWAV:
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
	return wav


func _build_instrument_bank() -> void:
	# 1. Drums
	_samples["kick"] = _synth_kick()
	_samples["snare"] = _synth_snare()
	_samples["rim"] = _synth_rim()

	# 2. Hi-Hats & Shaker
	_samples["chh"] = _synth_hat(0.085, false)
	_samples["ohh"] = _synth_hat(0.32, true)
	_samples["shaker"] = _synth_shaker()

	# 3. Warm Funk / Neo-Soul Bass (D Dorian)
	var bass_notes := {
		"bass_D2": 73.42, "bass_F2": 87.31, "bass_G2": 98.00,
		"bass_A2": 110.00, "bass_Bb2": 116.54, "bass_C3": 130.81, "bass_D3": 146.83,
	}
	for k in bass_notes.keys():
		_samples[k] = _synth_bass(float(bass_notes[k]))

	# 4. Silky Rhodes Electric Piano
	var ep_notes := {
		"ep_D3": 146.83, "ep_F3": 174.61, "ep_G3": 196.00, "ep_A3": 220.00,
		"ep_Bb3": 233.08, "ep_B3": 246.94, "ep_C4": 261.63, "ep_D4": 293.66,
		"ep_E4": 329.63, "ep_F4": 349.23, "ep_G4": 392.00, "ep_A4": 440.00,
	}
	for k in ep_notes.keys():
		_samples[k] = _synth_rhodes(float(ep_notes[k]))

	# 5. Polyrhythm Brass Horns / Lead Synth
	var horn_notes := {
		"horn_D4": 293.66, "horn_F4": 349.23, "horn_G4": 392.00,
		"horn_A4": 440.00, "horn_C5": 523.25, "horn_D5": 587.33,
	}
	for k in horn_notes.keys():
		_samples[k] = _synth_horn(float(horn_notes[k]))

	# 6. Solo Sax / Violin — BOTH Robotic (stiff) & Soulful (vibrato breath!) variants!
	var sax_notes := {
		"sax_A4": 440.00, "sax_C5": 523.25, "sax_D5": 587.33,
		"sax_E5": 659.25, "sax_G5": 783.99,
	}
	for k in sax_notes.keys():
		_samples[k] = _synth_sax(float(sax_notes[k]), true)
		_samples[k + "_stiff"] = _synth_sax(float(sax_notes[k]), false)

	# Metronome & UI Feedback SFX
	_samples["metro_hi"] = _synth_click(1320.0, 0.032)
	_samples["metro_lo"] = _synth_click(880.0, 0.028)
	_samples["snap_ok"] = _synth_chime([659.25, 987.77], 0.14)
	_samples["snap_perfect"] = _synth_chime([587.33, 880.0, 1174.66], 0.22)
	_samples["snap_stiff"] = _synth_click(310.0, 0.075)
	_samples["take_locked"] = _synth_chime([440.0, 587.33, 739.99, 880.0, 1174.66], 0.62)
	_samples["unlock"] = _synth_chime([523.25, 659.25, 783.99, 1046.5], 0.45)
	_samples["brush"] = _synth_shaker()


func _synth_kick() -> AudioStreamWAV:
	var n: int = int(0.32 * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var f: float = 44.0 + 125.0 * exp(-t * 36.0)
		phase += TAU * f / float(SAMPLE_RATE)
		var body: float = sin(phase) * exp(-t * 9.5)
		var punch: float = sin(TAU * 920.0 * t) * exp(-t * 110.0) * 0.28
		buf[i] = clampf(tanh((body + punch) * 1.45) * 0.92, -0.98, 0.98)
	return _make_wav(buf)


func _synth_snare() -> AudioStreamWAV:
	var n: int = int(0.24 * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var tone: float = sin(TAU * (195.0 + 60.0 * exp(-t * 45.0)) * t) * exp(-t * 18.0) * 0.58
		var white: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.55 + white * 0.45
		var snap: float = (white - lp * 0.6) * exp(-t * 14.0) * 0.72
		buf[i] = clampf((tone + snap) * 0.95, -0.98, 0.98)
	return _make_wav(buf)


func _synth_rim() -> AudioStreamWAV:
	var n: int = int(0.08 * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = exp(-t * 58.0)
		buf[i] = clampf((sin(TAU * 760.0 * t) * 0.6 + sin(TAU * 1640.0 * t) * 0.4) * env * 0.85, -0.95, 0.95)
	return _make_wav(buf)


func _synth_hat(dur: float, is_open: bool) -> AudioStreamWAV:
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 707 if is_open else 606
	var prev: float = 0.0
	var decay: float = 9.0 if is_open else 36.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var white: float = rng.randf_range(-1.0, 1.0)
		var hp: float = white - prev * 0.84
		prev = white
		var metal: float = sin(TAU * 4120.0 * t) * 0.15 + sin(TAU * 6310.0 * t) * 0.12
		buf[i] = clampf((hp * 0.65 + metal) * exp(-t * decay) * 0.75, -0.95, 0.95)
	return _make_wav(buf)


func _synth_shaker() -> AudioStreamWAV:
	var n: int = int(0.11 * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 515
	var prev: float = 0.0
	for i in range(n):
		var p: float = float(i) / float(n)
		var env: float = sin(PI * p) * exp(-p * 2.2)
		var white: float = rng.randf_range(-1.0, 1.0)
		var hp: float = white - prev * 0.72
		prev = white
		buf[i] = clampf(hp * env * 0.55, -0.95, 0.95)
	return _make_wav(buf)


func _synth_bass(freq: float) -> AudioStreamWAV:
	var dur: float = 0.52
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var atk: float = minf(1.0, t / 0.012)
		var env: float = atk * exp(-t * 4.4)
		var bright: float = exp(-t * 14.0)
		var v: float = (
			sin(TAU * freq * t) * 0.68
			+ sin(TAU * freq * 2.0 * t) * (0.24 + bright * 0.18)
			+ sin(TAU * freq * 3.0 * t) * (0.08 + bright * 0.12)
		)
		buf[i] = clampf(tanh(v * 1.25) * env * 0.88, -0.95, 0.95)
	return _make_wav(buf)


func _synth_rhodes(freq: float) -> AudioStreamWAV:
	# Silky electric piano: warm fundamental + glassy FM tine attack + gentle bell decay
	var dur: float = 1.15
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var atk: float = minf(1.0, t / 0.008)
		var env: float = atk * exp(-t * 2.6)
		var tine_env: float = exp(-t * 18.0)
		var fm: float = sin(TAU * freq * 7.0 * t) * tine_env * 0.45
		var body: float = sin(TAU * freq * t + fm) * 0.72 + sin(TAU * freq * 2.0 * t) * 0.18 * exp(-t * 4.5)
		var trem: float = 0.92 + 0.08 * sin(TAU * 4.8 * t)
		buf[i] = clampf(body * env * trem * 0.56, -0.95, 0.95)
	return _make_wav(buf)


func _synth_horn(freq: float) -> AudioStreamWAV:
	# Punchy neo-soul brass stab with warm resonant harmonic bloom
	var dur: float = 0.38
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var atk: float = minf(1.0, t / 0.024)
		var env: float = atk * exp(-t * 5.2)
		var bloom: float = smoothstep(0.0, 0.045, t) * exp(-t * 6.5)
		var v: float = 0.0
		for h in range(1, 7):
			var amp: float = (1.0 / float(h)) * (1.0 if h <= 2 else bloom)
			v += sin(TAU * freq * float(h) * t) * amp
		buf[i] = clampf(tanh(v * 0.9) * env * 0.66, -0.95, 0.95)
	return _make_wav(buf)


func _synth_sax(freq: float, soulful: bool) -> AudioStreamWAV:
	var dur: float = 0.68 if soulful else 0.36
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		if soulful:
			# Lush expressive attack, gentle pitch scoop, warm vibrato!
			var atk: float = smoothstep(0.0, 0.075, t)
			var rel: float = exp(-maxf(0.0, t - 0.16) * 3.2)
			var scoop: float = 1.0 - 0.025 * exp(-t * 22.0)
			var vib: float = 1.0 + sin(TAU * 5.6 * t) * 0.011 * smoothstep(0.08, 0.28, t)
			phase += TAU * (freq * scoop * vib) / float(SAMPLE_RATE)
			var reed: float = sin(phase) * 0.56 + sin(phase * 2.0) * 0.24 + sin(phase * 3.0) * 0.14 + sin(phase * 4.0) * 0.06
			buf[i] = clampf(reed * atk * rel * 0.65, -0.95, 0.95)
		else:
			# Robotic MIDI-stiff flat dry tone!
			var atk: float = minf(1.0, t / 0.004)
			var rel: float = 1.0 - smoothstep(0.28, 0.36, t)
			var sq: float = 0.45 if sin(TAU * freq * t) >= 0.0 else -0.45
			buf[i] = clampf((sq * 0.55 + sin(TAU * freq * t) * 0.45) * atk * rel * 0.46, -0.95, 0.95)
	return _make_wav(buf)


func _synth_click(freq: float, dur: float) -> AudioStreamWAV:
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		buf[i] = sin(TAU * freq * t) * exp(-t * 95.0) * 0.65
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
			var lt: float = t - float(idx) * step * 0.55
			if lt >= 0.0:
				var f: float = float(notes[idx])
				v += (sin(TAU * f * lt) * 0.65 + sin(TAU * f * 2.0 * lt) * 0.22) * exp(-lt * 10.0)
		buf[i] = clampf(v * 0.40, -0.95, 0.95)
	return _make_wav(buf)
