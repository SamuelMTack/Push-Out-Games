extends Node

const SAMPLE_RATE := 22050
const POOL_SIZE := 8

var _players: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0

var _wav_fill: AudioStreamWAV
var _wav_erase: AudioStreamWAV
var _wav_pick: AudioStreamWAV
var _wav_click: AudioStreamWAV
var _wav_save: AudioStreamWAV
var _wav_complete: AudioStreamWAV


func _ready() -> void:
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_build_sounds()


func _build_sounds() -> void:
	_wav_fill = _make_water_marimba(0.19, 392.0, 587.33)
	_wav_erase = _make_brush_whoosh(0.14)
	_wav_pick = _make_wood_click(0.075, 680.0)
	_wav_click = _make_wood_click(0.055, 520.0)
	_wav_save = _make_chime_pair(0.42, 659.25, 987.77)
	_wav_complete = _make_harp_chord(0.95)


func _play(stream: AudioStreamWAV, pitch: float = 1.0, db_offset: float = 0.0) -> void:
	if not GameState.sfx_enabled or GameState.sfx_volume <= 0.01 or stream == null:
		return
	var p := _players[_pool_idx]
	_pool_idx = (_pool_idx + 1) % POOL_SIZE
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = linear_to_db(GameState.sfx_volume) + db_offset
	p.play()


func play_fill(progress_ratio: float = 0.5) -> void:
	# Gentle pentatonic-ish lift as the scene nears completion
	var pitch := 0.90 + clampf(progress_ratio, 0.0, 1.0) * 0.28 + randf_range(-0.025, 0.025)
	_play(_wav_fill, pitch, -3.5)


func play_erase() -> void:
	_play(_wav_erase, randf_range(0.94, 1.08), -5.0)


func play_pick() -> void:
	_play(_wav_pick, randf_range(0.96, 1.06), -5.0)


func play_click() -> void:
	_play(_wav_click, randf_range(0.97, 1.03), -7.5)


func play_save() -> void:
	_play(_wav_save, 1.0, -3.0)


func play_complete() -> void:
	_play(_wav_complete, 1.0, -2.0)


func _samples_to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav


func _make_water_marimba(dur: float, f0: float, f1: float) -> AudioStreamWAV:
	var n := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var u := t / dur
		var freq := lerpf(f0, f1, 1.0 - exp(-u * 7.5))
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := sin(minf(u * 14.0, 1.0) * PI * 0.5) * exp(-u * 6.0)
		var body := sin(phase) * 0.72 + sin(phase * 2.0) * 0.18 + sin(phase * 3.0) * 0.06
		buf[i] = body * env * 0.72
	return _samples_to_wav(buf)


func _make_brush_whoosh(dur: float) -> AudioStreamWAV:
	var n := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var prev := 0.0
	for i in range(n):
		var u := float(i) / float(n)
		var white := randf_range(-1.0, 1.0)
		prev = prev * 0.78 + white * 0.22
		var env := sin(u * PI) * (1.0 - u * 0.4)
		buf[i] = prev * env * 0.52
	return _samples_to_wav(buf)


func _make_wood_click(dur: float, freq: float) -> AudioStreamWAV:
	var n := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var u := t / dur
		var env := exp(-u * 11.0)
		buf[i] = (sin(TAU * freq * t) * 0.65 + sin(TAU * freq * 2.4 * t) * 0.25) * env * 0.6
	return _samples_to_wav(buf)


func _make_chime_pair(dur: float, f_a: float, f_b: float) -> AudioStreamWAV:
	var n := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var s := 0.0
		var env_a := exp(-t * 8.0) * minf(t * 70.0, 1.0)
		s += (sin(TAU * f_a * t) * 0.6 + sin(TAU * f_a * 2.0 * t) * 0.2) * env_a
		if t > 0.095:
			var tb := t - 0.095
			var env_b := exp(-tb * 6.2) * minf(tb * 70.0, 1.0)
			s += (sin(TAU * f_b * tb) * 0.65 + sin(TAU * f_b * 2.0 * tb) * 0.2) * env_b
		buf[i] = s * 0.55
	return _samples_to_wav(buf)


func _make_harp_chord(dur: float) -> AudioStreamWAV:
	var notes := [523.25, 659.25, 783.99, 1046.50, 1318.51] # C5 E5 G5 C6 E6
	var n := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var s := 0.0
		for k in range(notes.size()):
			var onset := float(k) * 0.075
			if t >= onset:
				var tn := t - onset
				var env := minf(tn * 85.0, 1.0) * exp(-tn * 3.8)
				var f: float = notes[k]
				s += (sin(TAU * f * tn) * 0.72 + sin(TAU * f * 2.0 * tn) * 0.22 + sin(TAU * f * 3.0 * tn) * 0.06) * env
		buf[i] = clampf(s * 0.30, -1.0, 1.0)
	return _samples_to_wav(buf)
