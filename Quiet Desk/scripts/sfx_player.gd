extends Node
## Gentle Tactile Declutter & Minimalist Chime SFX Autoload.
## Plays a soothing wooden breath swoosh + harmonic relief note when clearing clutter,
## a soft warm placement tap when restoring an object, and a serene singing-bowl swell
## upon clearing all noisy clutter!

const SR := 22050
var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _note_step: int = 0


func _ready() -> void:
	for _i in range(6):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool.append(p)
	_build_sfx()


func play(sfx_id: String, pitch: float = 1.0, vol: float = 1.0) -> void:
	var g: float = RoomAudio.master_volume * vol
	if g <= 0.005:
		return
	var st: AudioStreamWAV = _streams.get(sfx_id, null)
	if st == null:
		return
	var p: AudioStreamPlayer = _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stream = st
	p.pitch_scale = pitch
	p.volume_db = linear_to_db(clampf(g * 0.42, 0.001, 1.0))
	p.play()


func play_declutter_relief(calm_01: float) -> void:
	# Ascending pentatonic relief tone that gets cleaner and warmer as the room quiets!
	var ratios := [1.0, 1.122, 1.260, 1.498, 1.682, 2.0]
	var r: float = float(ratios[_note_step % ratios.size()])
	_note_step += 1
	play("declutter_lift", 0.94 + calm_01 * 0.14, 0.65)
	play("relief_chime", r * (0.95 + calm_01 * 0.08), 0.72)


func _pack(buf: PackedFloat32Array) -> AudioStreamWAV:
	var n: int = buf.size()
	var b := PackedByteArray()
	b.resize(n * 2)
	for i in range(n):
		var v: int = clampi(int(buf[i] * 30000.0), -32767, 32767)
		b[i * 2] = v & 0xFF
		b[i * 2 + 1] = (v >> 8) & 0xFF
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SR
	w.stereo = false
	w.data = b
	return w


func _make_tone(freqs: Array, dur: float, att_s: float, dec_s: float) -> AudioStreamWAV:
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SR)
		var att: float = minf(1.0, t / att_s)
		att = att * att * (3.0 - 2.0 * att)
		var env: float = att * exp(-t / dec_s) * (1.0 - smoothstep(dur - 0.06, dur, t))
		var s: float = 0.0
		for k in range(freqs.size()):
			s += sin(TAU * float(freqs[k]) * t) / float(k + 1)
		buf[i] = s * env * 0.44
	return _pack(buf)


func _make_lift_swoosh() -> AudioStreamWAV:
	var dur: float = 0.34
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SR)
		var u: float = t / dur
		var env: float = sin(PI * u) * exp(-u * 1.4)
		lp = lp * 0.84 + randf_range(-1.0, 1.0) * 0.16
		var wood: float = sin(TAU * lerpf(240.0, 420.0, u) * t) * 0.24
		buf[i] = (lp * 0.42 + wood) * env * 0.65
	return _pack(buf)


func _build_sfx() -> void:
	_streams["declutter_lift"] = _make_lift_swoosh()
	_streams["relief_chime"] = _make_tone([349.23, 523.25], 1.15, 0.035, 0.36)
	_streams["restore_tap"] = _make_tone([261.63, 392.00], 0.55, 0.02, 0.16)
	_streams["sanctuary_bowl"] = _make_tone([174.61, 349.23, 523.25, 698.46], 3.8, 0.14, 1.45)
	_streams["ui_tap"] = _make_tone([440.0], 0.24, 0.015, 0.08)
