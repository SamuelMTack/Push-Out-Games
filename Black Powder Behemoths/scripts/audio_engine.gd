extends Node
## Procedural Black-Powder Boomer-Shooter & Gothic Dungeon Audio Autoload.
## Synthesizes thunderous echoing blunderbuss booms, heavy steel sword slashes, crisp golden
## parry rings, splintering shields, snapping iron chains, Dragon's Breath roaring pitch,
## cathedral boss bell gongs, and an eerie echoing crypt wind ambience.

const SR := 22050
var master_volume: float = 0.86
var muted: bool = false

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _amb_player: AudioStreamPlayer


func _ready() -> void:
	for _i in range(14):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool.append(p)
	_build_all_sfx()

	_amb_player = AudioStreamPlayer.new()
	_amb_player.bus = "Master"
	_amb_player.stream = _make_crypt_ambience()
	_amb_player.volume_db = -17.0
	add_child(_amb_player)
	_amb_player.play()


func play(sfx_id: String, pitch: float = 1.0, vol: float = 1.0) -> void:
	if muted or master_volume <= 0.01:
		return
	var st: AudioStreamWAV = _streams.get(sfx_id, null)
	if st == null:
		return
	var p: AudioStreamPlayer = _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stream = st
	p.pitch_scale = clampf(pitch, 0.55, 1.8)
	p.volume_db = linear_to_db(clampf(master_volume * vol * 0.62, 0.001, 1.0))
	p.play()


func set_muted(m: bool) -> void:
	muted = m
	if _amb_player != null:
		_amb_player.volume_db = -80.0 if m else -17.0


func _pack(buf: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var n: int = buf.size()
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var v: int = clampi(int(tanh(buf[i]) * 31000.0), -32767, 32767)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav


func _make_blunderbuss(sub_hz: float, dur: float, shimmer: bool = false, fire_roar: bool = false) -> AudioStreamWAV:
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	var lp2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SR)
		var wn: float = randf_range(-1.0, 1.0)
		lp = lp * 0.78 + wn * 0.22
		lp2 = lp2 * 0.92 + wn * 0.08
		# Heavy black-powder thump + punchy mid crack + long echoing crypt hall tail
		var pitch_drop: float = sub_hz * exp(-t * 9.5) + 34.0
		var sub: float = sin(TAU * pitch_drop * t) * exp(-t * 6.2) * 1.15
		var crack: float = wn * exp(-t * 28.0) * 0.95
		var hall_echo: float = lp * exp(-t * 2.8) * (0.58 + 0.14 * sin(t * 24.0))
		var s: float = sub + crack + hall_echo + lp2 * exp(-t * 1.9) * 0.35
		if shimmer:
			s += (sin(TAU * 1860.0 * t) + sin(TAU * 2790.0 * t) * 0.6) * exp(-t * 7.5) * 0.32
		if fire_roar:
			var f_env: float = minf(1.0, t / 0.03) * exp(-t * 2.2)
			s = s * 0.65 + (lp * 1.15 + wn * 0.35 * sin(t * 62.0)) * f_env
		buf[i] = s * 0.85
	return _pack(buf)


func _make_sword_swing() -> AudioStreamWAV:
	var dur: float = 0.24
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SR)
		var u: float = t / dur
		var env: float = sin(PI * u) * exp(-u * 1.2)
		lp = lp * 0.68 + randf_range(-1.0, 1.0) * 0.32
		var blade: float = sin(TAU * lerpf(540.0, 210.0, u) * t) * 0.25
		buf[i] = (lp * 0.85 + blade) * env * 0.78
	return _pack(buf)


func _make_metal_ring(freqs: Array, dur: float, dec: float, punch: float = 0.5) -> AudioStreamWAV:
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SR)
		var env: float = minf(1.0, t / 0.004) * exp(-t / dec)
		var s: float = randf_range(-1.0, 1.0) * exp(-t * 48.0) * punch
		for k in range(freqs.size()):
			s += sin(TAU * float(freqs[k]) * t) * (1.0 / float(k + 1)) * exp(-t * (1.5 + float(k) * 1.8))
		buf[i] = s * env * 0.72
	return _pack(buf)


func _make_crunch(dur: float, low_hz: float) -> AudioStreamWAV:
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SR)
		var wn: float = randf_range(-1.0, 1.0)
		lp = lp * 0.72 + wn * 0.28
		var burst: float = 0.6 + 0.4 * absf(sin(t * 44.0))
		var s: float = (wn * 0.55 + lp * 0.85 + sin(TAU * low_hz * exp(-t * 5.0) * t) * 0.7) * exp(-t * (4.2 / dur)) * burst
		buf[i] = s * 0.82
	return _pack(buf)


func _make_reload_click() -> AudioStreamWAV:
	var dur: float = 0.36
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SR)
		var s: float = 0.0
		# Double metallic click-clack (break open + snap shut!)
		if t < 0.14:
			s += (sin(TAU * 920.0 * t) * 0.5 + randf_range(-0.6, 0.6)) * exp(-t * 42.0)
		if t >= 0.18:
			var t2: float = t - 0.18
			s += (sin(TAU * 620.0 * t2) * 0.65 + sin(TAU * 1380.0 * t2) * 0.4 + randf_range(-0.5, 0.5)) * exp(-t2 * 36.0)
		buf[i] = s * 0.78
	return _pack(buf)


func _make_crypt_ambience() -> AudioStreamWAV:
	var dur: float = 6.0
	var n: int = int(dur * float(SR))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SR)
		var w: float = randf_range(-1.0, 1.0)
		lp = lp * 0.965 + w * 0.035
		# Seamless periodic drone & crypt draft
		var drone: float = sin(TAU * 55.0 * t) * 0.22 + sin(TAU * 82.41 * t) * 0.14 + sin(TAU * 110.0 * t) * 0.08
		var draft: float = lp * (1.2 + 0.5 * sin(TAU * t / dur))
		# Soft distant water drip at t = 2.4s & 5.1s
		var drip: float = 0.0
		for td in [2.4, 5.1]:
			if t >= td and t < td + 0.09:
				var dt: float = t - td
				drip += sin(TAU * (820.0 + dt * 2400.0) * dt) * exp(-dt * 42.0) * 0.22
		buf[i] = (drone + draft + drip) * 0.42
	return _pack(buf, true)


func _build_all_sfx() -> void:
	_streams["boom_buckshot"] = _make_blunderbuss(98.0, 0.92, false, false)
	_streams["boom_salt"] = _make_blunderbuss(118.0, 0.78, true, false)
	_streams["boom_dragon"] = _make_blunderbuss(84.0, 1.05, false, true)
	_streams["boom_slug"] = _make_blunderbuss(132.0, 0.95, false, false)
	_streams["sword_swing"] = _make_sword_swing()
	_streams["steel_clang"] = _make_metal_ring([780.0, 1480.0, 2320.0], 0.42, 0.14, 0.75)
	_streams["parry_ring"] = _make_metal_ring([660.0, 990.0, 1568.0, 2637.0], 0.88, 0.34, 0.55)
	_streams["shield_splinter"] = _make_crunch(0.42, 165.0)
	_streams["chain_snap"] = _make_metal_ring([1120.0, 1790.0, 2940.0], 0.55, 0.18, 0.9)
	_streams["chandelier_crash"] = _make_crunch(0.95, 76.0)
	_streams["stone_crumble"] = _make_crunch(0.85, 64.0)
	_streams["web_burn"] = _make_blunderbuss(72.0, 0.65, false, true)
	_streams["reload_click"] = _make_reload_click()
	_streams["alchemy_charge"] = _make_metal_ring([523.25, 783.99, 1046.5], 0.55, 0.22, 0.15)
	_streams["enemy_hit"] = _make_crunch(0.18, 190.0)
	_streams["enemy_die"] = _make_crunch(0.45, 110.0)
	_streams["player_hurt"] = _make_crunch(0.32, 95.0)
	_streams["pickup"] = _make_metal_ring([440.0, 659.25, 880.0], 0.36, 0.14, 0.08)
	_streams["boss_gong"] = _make_metal_ring([146.83, 293.66, 354.0, 587.33], 1.85, 0.78, 0.4)
