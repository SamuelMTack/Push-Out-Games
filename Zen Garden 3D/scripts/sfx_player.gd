extends Node
## Procedural Spatial Foley & Real-Time Continuous Granular Sand Audio Engine
## for Karesansui 3D Zen Garden.

const SAMPLE_RATE := 22050
const POOL_SIZE := 10

var _pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _cache: Dictionary = {}

# Continuous live sand friction loop & water pouring stream loop
var _scrape_player: AudioStreamPlayer
var _scrape_level: float = 0.0
var _scrape_target: float = 0.0
var _scrape_pitch_target: float = 1.0

var _water_player: AudioStreamPlayer
var _water_level: float = 0.0
var _water_target: float = 0.0

var _fire_player: AudioStreamPlayer
var _fire_level: float = 0.0
var _fire_target: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_pool.append(p)
	_build_sounds()

	_scrape_player = AudioStreamPlayer.new()
	_scrape_player.bus = &"Master"
	_scrape_player.stream = _build_sand_scrape_loop()
	_scrape_player.volume_db = -80.0
	add_child(_scrape_player)

	_water_player = AudioStreamPlayer.new()
	_water_player.bus = &"Master"
	_water_player.stream = _build_water_pour_loop()
	_water_player.volume_db = -80.0
	add_child(_water_player)

	_fire_player = AudioStreamPlayer.new()
	_fire_player.bus = &"Master"
	_fire_player.stream = _build_fire_crackle_loop()
	_fire_player.volume_db = -80.0
	add_child(_fire_player)


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_scrape_level = lerpf(_scrape_level, _scrape_target, minf(1.0, delta * 14.0))
	_scrape_target = maxf(0.0, _scrape_target - delta * 6.5)

	var vol: float = _scrape_level * GameSettings.sfx_volume * 0.58
	if vol > 0.008:
		if not _scrape_player.playing:
			_scrape_player.play()
		_scrape_player.volume_db = linear_to_db(clampf(vol, 0.008, 1.0))
		_scrape_player.pitch_scale = lerpf(_scrape_player.pitch_scale, _scrape_pitch_target, minf(1.0, delta * 12.0))
	else:
		if _scrape_player.playing:
			_scrape_player.stop()

	_water_level = lerpf(_water_level, _water_target, minf(1.0, delta * 12.0))
	_water_target = maxf(0.0, _water_target - delta * 6.0)
	var wvol: float = _water_level * GameSettings.sfx_volume * 0.56
	if wvol > 0.008:
		if not _water_player.playing:
			_water_player.play()
		_water_player.volume_db = linear_to_db(clampf(wvol, 0.008, 1.0))
	else:
		if _water_player.playing:
			_water_player.stop()

	_fire_level = lerpf(_fire_level, _fire_target, minf(1.0, delta * 3.5))
	var fvol: float = _fire_level * GameSettings.sfx_volume * 0.42
	if fvol > 0.008:
		if not _fire_player.playing:
			_fire_player.play()
		_fire_player.volume_db = linear_to_db(clampf(fvol, 0.008, 1.0))
	else:
		if _fire_player.playing:
			_fire_player.stop()


func feed_sand_friction(intensity: float, pitch_scale: float = 1.0) -> void:
	_scrape_target = clampf(maxf(_scrape_target, intensity), 0.0, 1.0)
	_scrape_pitch_target = clampf(pitch_scale, 0.65, 1.55)


func feed_water_flow(intensity: float) -> void:
	_water_target = clampf(maxf(_water_target, intensity), 0.0, 1.0)


func set_ambient_fire_level(intensity: float) -> void:
	_fire_target = clampf(intensity, 0.0, 1.0)


func play(sfx_id: String, pitch_jitter: float = 0.0, volume_scale: float = 1.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if GameSettings.sfx_volume <= 0.005 or not _cache.has(sfx_id):
		return
	var p: AudioStreamPlayer = _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % POOL_SIZE
	p.stream = _cache[sfx_id]
	p.pitch_scale = 1.0 + (randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 0.0)
	p.volume_db = linear_to_db(clampf(GameSettings.sfx_volume * volume_scale, 0.001, 1.0))
	p.play()


func _build_sounds() -> void:
	_cache["ui_click"] = _synth_chime(0.16, [587.33, 880.0], 0.22)
	_cache["ui_hover"] = _synth_chime(0.07, [740.0], 0.12)
	_cache["stone_drop"] = _synth_stone_thud(0.28, 0.52)
	_cache["stone_pick"] = _synth_granular_burst(0.14, 0.34, 0.45)
	_cache["bamboo_klock"] = _synth_bamboo_klock(0.32, 0.45)
	_cache["water_drop"] = _synth_water_drop(0.24, 0.36)
	_cache["water_splash"] = _synth_water_splash(0.38, 0.48)
	_cache["fire_ignite"] = _synth_fire_ignite(0.36, 0.46)
	_cache["fire_sizzle"] = _synth_fire_sizzle(0.55, 0.48)
	_cache["shears_snip"] = _synth_shears_snip(0.14, 0.44)
	_cache["lantern_chime"] = _synth_chime(0.45, [523.25, 659.25, 1046.5], 0.24)
	_cache["singing_bowl"] = _synth_bowl(1.45, 293.66, 0.34)
	_cache["pour_tick"] = _synth_granular_burst(0.11, 0.26, 0.80)
	_cache["undo"] = _synth_chime(0.20, [440.0, 392.0], 0.22)
	_cache["save"] = _synth_chime(0.38, [440.0, 587.33, 880.0], 0.28)


func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var n: int = samples.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in range(n):
		var s: int = clampi(int(round(samples[i] * 32767.0)), -32767, 32767)
		bytes[i * 2] = s & 0xFF
		bytes[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav


func _build_sand_scrape_loop() -> AudioStreamWAV:
	# 1.6s seamless dry quartz gravel raking loop (band-passed crisp granular noise)
	var n: int = int(round(1.6 * SAMPLE_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp1: float = 0.0
	var lp2: float = 0.0
	for i in range(n):
		var w: float = randf_range(-1.0, 1.0)
		lp1 = lp1 * 0.55 + w * 0.45
		lp2 = lp2 * 0.88 + lp1 * 0.12
		# Bandpass: crisp dry gravel texture with subtle crystalline sparkle
		var grain: float = (lp1 - lp2) * 1.45 + w * 0.14
		var mod: float = 0.85 + 0.15 * sin(TAU * float(i) / float(n) * 3.0)
		buf[i] = clampf(grain * mod * 0.48, -0.95, 0.95)
	return _make_wav(buf, true)


func _synth_stone_thud(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(round(dur * SAMPLE_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var thump: float = sin(TAU * lerpf(135.0, 48.0, minf(1.0, t * 7.5)) * t) * exp(-t * 14.0)
		var crunch: float = randf_range(-1.0, 1.0)
		lp = lp * 0.65 + crunch * 0.35
		var sand_puff: float = (crunch - lp) * exp(-t * 18.0) * 0.55
		buf[i] = clampf((thump * 0.78 + sand_puff) * amp, -0.98, 0.98)
	return _make_wav(buf, false)


func _synth_bamboo_klock(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(round(dur * SAMPLE_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = minf(1.0, t / 0.004) * exp(-t * 19.0)
		var hollow: float = sin(TAU * 410.0 * t) * 0.65 + sin(TAU * 865.0 * t) * 0.35 + sin(TAU * 1310.0 * t) * 0.15
		buf[i] = clampf(hollow * env * amp, -0.98, 0.98)
	return _make_wav(buf, false)


func _build_water_pour_loop() -> AudioStreamWAV:
	# 1.8s smooth babbling water pour loop (soft bubbly low-mid stream + gentle glugs)
	var n: int = int(round(1.8 * SAMPLE_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp1: float = 0.0
	var lp2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var w: float = randf_range(-1.0, 1.0)
		lp1 = lp1 * 0.72 + w * 0.28
		lp2 = lp2 * 0.94 + lp1 * 0.06
		var stream: float = (lp1 - lp2) * 1.15
		var bubble: float = sin(TAU * (520.0 + 180.0 * sin(t * 14.0)) * t) * maxf(0.0, sin(t * 21.0)) * 0.14
		buf[i] = clampf((stream + bubble) * 0.46, -0.95, 0.95)
	return _make_wav(buf, true)


func _build_fire_crackle_loop() -> AudioStreamWAV:
	# 2.4s warm cozy hearth fire bed (soft low warmth + delicate wood-ember crackles)
	var n: int = int(round(2.4 * SAMPLE_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	var pop_env: float = 0.0
	for i in range(n):
		var w: float = randf_range(-1.0, 1.0)
		lp = lp * 0.94 + w * 0.06
		if randf() < 0.0014:
			pop_env = randf_range(0.45, 1.0)
		pop_env *= 0.968
		var crackle: float = (w - lp) * pop_env * 0.58
		buf[i] = clampf((lp * 0.55 + crackle) * 0.65, -0.95, 0.95)
	return _make_wav(buf, true)


func _synth_fire_ignite(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(round(dur * SAMPLE_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = minf(1.0, t / 0.04) * exp(-t * 6.5)
		var w: float = randf_range(-1.0, 1.0)
		lp = lp * 0.80 + w * 0.20
		var whoosh: float = lp * 0.9 + sin(TAU * 115.0 * t) * 0.25
		buf[i] = clampf(whoosh * env * amp, -0.95, 0.95)
	return _make_wav(buf, false)


func _synth_fire_sizzle(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(round(dur * SAMPLE_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = minf(1.0, t / 0.02) * exp(-t * 4.5)
		var w: float = randf_range(-1.0, 1.0)
		lp = lp * 0.55 + w * 0.45
		buf[i] = clampf((w - lp * 0.65) * env * amp, -0.95, 0.95)
	return _make_wav(buf, false)


func _synth_shears_snip(dur: float, amp: float) -> AudioStreamWAV:
	# Crisp metallic Japanese bonsai pruning shears (Hasami) double-blade snip!
	var n: int = int(round(dur * SAMPLE_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = minf(1.0, t / 0.002) * exp(-t * 36.0)
		var steel: float = sin(TAU * 2420.0 * t) * 0.42 + sin(TAU * 3890.0 * t) * 0.34 + sin(TAU * 5740.0 * t) * 0.24
		var click: float = randf_range(-1.0, 1.0) * exp(-t * 65.0) * 0.35
		buf[i] = clampf((steel + click) * env * amp, -0.95, 0.95)
	return _make_wav(buf, false)


func _synth_water_splash(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(round(dur * SAMPLE_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = minf(1.0, t / 0.012) * exp(-t * 8.2)
		var plunk: float = sin(TAU * lerpf(280.0, 640.0, minf(1.0, t * 6.0)) * t) * exp(-t * 12.0) * 0.45
		var w: float = randf_range(-1.0, 1.0)
		lp = lp * 0.68 + w * 0.32
		buf[i] = clampf((plunk + (w - lp * 0.5) * 0.65) * env * amp, -0.95, 0.95)
	return _make_wav(buf, false)


func _synth_water_drop(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(round(dur * SAMPLE_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = float(i) / float(n)
		var f: float = lerpf(420.0, 1180.0, pow(u, 0.65))
		ph += TAU * f / float(SAMPLE_RATE)
		var env: float = minf(1.0, t / 0.008) * exp(-t * 16.0)
		buf[i] = clampf(sin(ph) * env * amp, -0.95, 0.95)
	return _make_wav(buf, false)


func _synth_granular_burst(dur: float, amp: float, brightness: float) -> AudioStreamWAV:
	var n: int = int(round(dur * SAMPLE_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var u: float = float(i) / float(n)
		var env: float = sin(PI * u)
		var w: float = randf_range(-1.0, 1.0)
		lp = lp * (0.9 - brightness * 0.4) + w * (0.1 + brightness * 0.4)
		buf[i] = clampf((w - lp * 0.6) * env * amp, -0.95, 0.95)
	return _make_wav(buf, false)


func _synth_chime(dur: float, freqs: Array, amp: float) -> AudioStreamWAV:
	var n: int = int(round(dur * SAMPLE_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = float(i) / float(n)
		var env: float = minf(1.0, t / 0.006) * exp(-t * 6.5) * (1.0 - maxf(0.0, (u - 0.85) / 0.15))
		var s: float = 0.0
		for f_v in freqs:
			var f: float = float(f_v)
			s += sin(TAU * f * t) + 0.18 * sin(TAU * f * 2.0 * t)
		buf[i] = clampf((s / maxf(1.0, float(freqs.size()))) * env * amp, -0.95, 0.95)
	return _make_wav(buf, false)


func _synth_bowl(dur: float, freq: float, amp: float) -> AudioStreamWAV:
	var n: int = int(round(dur * SAMPLE_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = float(i) / float(n)
		var env: float = minf(1.0, t / 0.05) * exp(-t * 2.1) * (1.0 - maxf(0.0, (u - 0.85) / 0.15))
		var v: float = 0.62 * sin(TAU * freq * t) + 0.25 * sin(TAU * freq * 2.756 * t) + 0.13 * sin(TAU * freq * 5.404 * t)
		buf[i] = clampf(v * env * amp, -0.95, 0.95)
	return _make_wav(buf, false)
