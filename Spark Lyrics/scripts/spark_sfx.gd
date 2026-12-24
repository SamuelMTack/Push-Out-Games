extends Node
## Warm Felt-Piano & Acoustic Pulse Audio Autoload for Spark Lyrics.
## Synthesizes gentle tactile Rhodes/felt-piano micro-chimes for picking rhymes, locking chunks,
## spinning words, and committing lines — plus a live Beat-Dot Cadence Player so you can HEAR
## the unstressed/stressed bounce (· ● · ● · ●) of any line before locking it in!

const SR := 22050
var muted: bool = false
var master_volume: float = 0.78

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _step_idx: int = 0

# Live Cadence Beat-Dot Sequencer state
var _cadence_pattern: String = ""
var _cadence_pos: int = 0
var _cadence_timer: float = 0.0
var _cadence_step_sec: float = 0.23
var _cadence_active: bool = false

signal cadence_tick(syllable_idx: int, is_stressed: bool)
signal cadence_finished


func _ready() -> void:
	for _i in range(6):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool.append(p)
	_build_sounds()


func _process(delta: float) -> void:
	if not _cadence_active:
		return
	_cadence_timer -= delta
	if _cadence_timer <= 0.0:
		if _cadence_pos >= _cadence_pattern.length():
			_cadence_active = false
			cadence_finished.emit()
			return
		var stressed: bool = _cadence_pattern.substr(_cadence_pos, 1) == "1"
		play("beat_strong" if stressed else "beat_soft", 1.0 if stressed else 0.96, 0.85 if stressed else 0.52)
		cadence_tick.emit(_cadence_pos, stressed)
		_cadence_pos += 1
		_cadence_timer = _cadence_step_sec * (1.18 if stressed else 0.88)


func play_cadence(stress_pattern: String, bpm: float = 128.0) -> void:
	if stress_pattern.is_empty():
		return
	_cadence_pattern = stress_pattern
	_cadence_pos = 0
	_cadence_timer = 0.02
	_cadence_step_sec = clampf(30.0 / maxf(60.0, bpm), 0.16, 0.34)
	_cadence_active = true


func stop_cadence() -> void:
	if _cadence_active:
		_cadence_active = false
		cadence_finished.emit()


func play(sfx_id: String, pitch: float = 1.0, vol: float = 1.0) -> void:
	if muted or master_volume <= 0.01:
		return
	var st: AudioStreamWAV = _streams.get(sfx_id, null)
	if st == null:
		return
	var p: AudioStreamPlayer = _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stream = st
	p.pitch_scale = pitch
	p.volume_db = linear_to_db(clampf(master_volume * vol * 0.42, 0.001, 1.0))
	p.play()


func play_spark_pick() -> void:
	var pent := [1.0, 1.122, 1.260, 1.498, 1.682]
	var r: float = float(pent[_step_idx % pent.size()])
	_step_idx += 1
	play("felt_note", r, 0.72)


func play_commit_chord() -> void:
	play("commit_chord", 1.0, 0.82)


func _pack(buf: PackedFloat32Array) -> AudioStreamWAV:
	var n: int = buf.size()
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var v: int = clampi(int(buf[i] * 30000.0), -32767, 32767)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.data = data
	return wav


func _make_felt_piano(freqs: Array, dur: float, dec_s: float) -> AudioStreamWAV:
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SR)
		var att: float = minf(1.0, t / 0.014)
		var env: float = att * exp(-t / dec_s) * (1.0 - smoothstep(dur - 0.05, dur, t))
		var s: float = 0.0
		for k in range(freqs.size()):
			var f: float = float(freqs[k])
			# Warm fundamental + soft 2nd & 3rd felt harmonics
			s += (sin(TAU * f * t) * 0.72 + sin(TAU * f * 2.0 * t) * 0.22 * exp(-t * 4.5) + sin(TAU * f * 3.0 * t) * 0.06 * exp(-t * 8.0)) / float(freqs.size())
		buf[i] = s * env * 0.58
	return _pack(buf)


func _make_wood_tick(base_hz: float, dur: float) -> AudioStreamWAV:
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SR)
		var env: float = minf(1.0, t / 0.003) * exp(-t / (dur * 0.28))
		var s: float = sin(TAU * base_hz * t) * 0.70 + sin(TAU * base_hz * 2.42 * t) * 0.30 * exp(-t * 32.0)
		buf[i] = s * env * 0.55
	return _pack(buf)


func _build_sounds() -> void:
	_streams["felt_note"] = _make_felt_piano([293.66, 440.0], 0.85, 0.28)
	_streams["commit_chord"] = _make_felt_piano([261.63, 329.63, 392.00, 493.88], 1.45, 0.52)
	_streams["lock_click"] = _make_wood_tick(620.0, 0.09)
	_streams["spin_tick"] = _make_felt_piano([392.0], 0.32, 0.11)
	_streams["ui_tap"] = _make_wood_tick(440.0, 0.07)
	_streams["beat_strong"] = _make_wood_tick(520.0, 0.11)
	_streams["beat_soft"] = _make_wood_tick(330.0, 0.08)
