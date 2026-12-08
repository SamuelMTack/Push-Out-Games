extends Node
## Procedural desktop/web-safe FPS SFX & dynamic dark-synth pulse loop engine.
## Uses pure AudioStreamWAV synthesis (zero external audio asset dependencies).

const MIX_RATE := 22050
const VOICE_COUNT := 20

var _players: Array[AudioStreamPlayer] = []
var _cursor: int = 0
var _music_player: AudioStreamPlayer
var _music_level_key: String = ""

var _snd_ui: AudioStreamWAV
var _snd_nav: AudioStreamWAV
var _snd_pistol: AudioStreamWAV
var _snd_shotgun: AudioStreamWAV
var _snd_smg: AudioStreamWAV
var _snd_plasma: AudioStreamWAV
var _snd_rail: AudioStreamWAV
var _snd_minigun: AudioStreamWAV
var _snd_rocket: AudioStreamWAV
var _snd_reload: AudioStreamWAV
var _snd_empty: AudioStreamWAV
var _snd_swap: AudioStreamWAV
var _snd_hit: AudioStreamWAV
var _snd_crit: AudioStreamWAV
var _snd_kill: AudioStreamWAV
var _snd_enemy_shot: AudioStreamWAV
var _snd_hurt: AudioStreamWAV
var _snd_shield_block: AudioStreamWAV
var _snd_explosion: AudioStreamWAV
var _snd_pickup: AudioStreamWAV
var _snd_powerup: AudioStreamWAV
var _snd_gun_unlock: AudioStreamWAV
var _snd_step: AudioStreamWAV
var _snd_jump: AudioStreamWAV
var _snd_dash: AudioStreamWAV
var _snd_portal_open: AudioStreamWAV
var _snd_boss_warn: AudioStreamWAV
var _snd_clear: AudioStreamWAV
var _snd_victory: AudioStreamWAV
var _snd_fail: AudioStreamWAV


func _ready() -> void:
	for i in range(VOICE_COUNT):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_players.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.bus = &"Master"
	add_child(_music_player)

	_snd_ui = _build_glide(640.0, 980.0, 0.036, 0.16)
	_snd_nav = _build_glide(460.0, 620.0, 0.024, 0.11)

	_snd_pistol = _build_gunshot(520.0, 110.0, 0.12, 0.36, 0.55, 11)
	_snd_shotgun = _build_gunshot(240.0, 42.0, 0.30, 0.56, 0.82, 22)
	_snd_smg = _build_gunshot(680.0, 150.0, 0.072, 0.28, 0.62, 33)
	_snd_plasma = _build_laser(1180.0, 260.0, 0.16, 0.34, 44)
	_snd_rail = _build_railgun(0.38, 0.52, 55)
	_snd_minigun = _build_gunshot(440.0, 115.0, 0.068, 0.29, 0.70, 66)
	_snd_rocket = _build_whoosh(180.0, 62.0, 0.34, 0.45, 77)

	_snd_reload = _build_arpeggio(PackedFloat32Array([320.0, 480.0, 760.0]), 0.045, 0.20, 0.20)
	_snd_empty = _build_gunshot(950.0, 600.0, 0.03, 0.16, 0.35, 88)
	_snd_swap = _build_glide(260.0, 460.0, 0.055, 0.15)

	_snd_hit = _build_gunshot(1150.0, 480.0, 0.048, 0.25, 0.22, 91)
	_snd_crit = _build_arpeggio(PackedFloat32Array([1320.0, 1980.0]), 0.018, 0.10, 0.28)
	_snd_kill = _build_kill_pop(0.17, 0.34, 99)
	_snd_enemy_shot = _build_laser(560.0, 175.0, 0.11, 0.18, 105)
	_snd_hurt = _build_gunshot(195.0, 58.0, 0.19, 0.42, 0.48, 111)
	_snd_shield_block = _build_arpeggio(PackedFloat32Array([880.0, 1320.0, 1760.0]), 0.018, 0.14, 0.22)
	_snd_explosion = _build_explosion(0.56, 0.62, 123)

	_snd_pickup = _build_arpeggio(PackedFloat32Array([587.33, 880.0]), 0.03, 0.16, 0.22)
	_snd_powerup = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 1318.5]), 0.036, 0.42, 0.28)
	_snd_gun_unlock = _build_arpeggio(PackedFloat32Array([440.0, 554.37, 659.25, 880.0, 1108.73]), 0.045, 0.48, 0.30)

	_snd_step = _build_gunshot(140.0, 55.0, 0.045, 0.09, 0.65, 141)
	_snd_jump = _build_glide(160.0, 340.0, 0.09, 0.14)
	_snd_dash = _build_whoosh(520.0, 170.0, 0.16, 0.26, 151)

	_snd_portal_open = _build_arpeggio(PackedFloat32Array([392.0, 523.25, 659.25, 783.99, 1046.5, 1567.98]), 0.052, 0.68, 0.28)
	_snd_boss_warn = _build_arpeggio(PackedFloat32Array([146.83, 138.59, 130.81, 110.0]), 0.11, 0.72, 0.34)
	_snd_clear = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 1318.51, 1567.98]), 0.055, 0.76, 0.28)
	_snd_victory = _build_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 1318.51, 1567.98, 2093.0]), 0.06, 0.96, 0.32)
	_snd_fail = _build_arpeggio(PackedFloat32Array([293.66, 261.63, 220.0, 164.81]), 0.12, 0.70, 0.28)


func _process(_delta: float) -> void:
	_update_music_volume()


func start_level_music(bpm: float, root_hz: float, level_num: int) -> void:
	var key: String = "%d_%.0f_%.1f" % [level_num, bpm, root_hz]
	if key != _music_level_key or _music_player.stream == null:
		_music_level_key = key
		_music_player.stream = _build_synth_loop(bpm, root_hz, level_num)
	_update_music_volume()
	if GameState.music_enabled and GameState.music_volume > 0.01:
		if not _music_player.playing:
			_music_player.play()
	else:
		_music_player.stop()


func stop_music() -> void:
	if _music_player != null:
		_music_player.stop()


func _update_music_volume() -> void:
	if _music_player == null:
		return
	if not GameState.music_enabled or GameState.music_volume <= 0.01:
		if _music_player.playing:
			_music_player.stop()
		return
	_music_player.volume_db = -17.0 + linear_to_db(clampf(GameState.music_volume, 0.0, 1.0))
	if _music_player.stream != null and not _music_player.playing and not _music_level_key.is_empty():
		_music_player.play()


func play_ui_click() -> void:
	_play(_snd_ui, -10.0, randf_range(0.97, 1.04))


func play_nav() -> void:
	_play(_snd_nav, -14.0, randf_range(0.96, 1.05))


func play_weapon_fire(weapon_id: String, quad: bool = false) -> void:
	var pitch_shift: float = 0.84 if quad else 1.0
	var boost: float = 1.8 if quad else 0.0
	match weapon_id:
		"pistol":
			_play(_snd_pistol, -6.5 + boost, randf_range(0.95, 1.06) * pitch_shift)
		"shotgun":
			_play(_snd_shotgun, -3.5 + boost, randf_range(0.94, 1.04) * pitch_shift)
		"smg":
			_play(_snd_smg, -9.0 + boost, randf_range(0.95, 1.08) * pitch_shift)
		"plasma":
			_play(_snd_plasma, -6.5 + boost, randf_range(0.94, 1.07) * pitch_shift)
		"rail":
			_play(_snd_rail, -2.5 + boost, randf_range(0.97, 1.03) * pitch_shift)
		"minigun":
			_play(_snd_minigun, -8.5 + boost, randf_range(0.92, 1.10) * pitch_shift)
		"rocket":
			_play(_snd_rocket, -3.0 + boost, randf_range(0.95, 1.04) * pitch_shift)
		_:
			_play(_snd_pistol, -6.5, 1.0)


func play_reload() -> void:
	_play(_snd_reload, -8.0, randf_range(0.96, 1.04))


func play_empty() -> void:
	_play(_snd_empty, -9.0, 1.0)


func play_swap() -> void:
	_play(_snd_swap, -11.0, randf_range(0.95, 1.05))


func play_hit(is_crit: bool = false) -> void:
	if is_crit:
		_play(_snd_crit, -6.5, randf_range(0.98, 1.06))
	else:
		_play(_snd_hit, -9.5, randf_range(0.94, 1.08))


func play_kill(streak: int = 1) -> void:
	var p: float = clampf(0.95 + float(mini(streak, 10)) * 0.035, 0.95, 1.38)
	_play(_snd_kill, -5.5, p)


func play_enemy_shot(dist: float) -> void:
	if dist > 26.0:
		return
	var att: float = -12.5 - dist * 0.42
	_play(_snd_enemy_shot, att, randf_range(0.88, 1.12))


func play_hurt() -> void:
	_play(_snd_hurt, -4.5, randf_range(0.92, 1.06))


func play_shield_block() -> void:
	_play(_snd_shield_block, -7.5, randf_range(0.95, 1.08))


func play_explosion(dist: float = 0.0) -> void:
	var att: float = -2.5 - clampf(dist * 0.28, 0.0, 16.0)
	_play(_snd_explosion, att, randf_range(0.90, 1.08))


func play_pickup() -> void:
	_play(_snd_pickup, -7.0, randf_range(0.97, 1.05))


func play_powerup() -> void:
	_play(_snd_powerup, -5.0, 1.0)


func play_gun_unlock() -> void:
	_play(_snd_gun_unlock, -4.5, 1.0)


func play_step() -> void:
	_play(_snd_step, -18.5, randf_range(0.88, 1.14))


func play_jump() -> void:
	_play(_snd_jump, -13.0, randf_range(0.96, 1.05))


func play_dash() -> void:
	_play(_snd_dash, -8.5, randf_range(0.95, 1.08))


func play_portal_open() -> void:
	_play(_snd_portal_open, -4.0, 1.0)


func play_boss_warn() -> void:
	_play(_snd_boss_warn, -4.0, 1.0)


func play_level_clear(is_final: bool = false) -> void:
	if is_final:
		_play(_snd_victory, -3.5, 1.0)
	else:
		_play(_snd_clear, -4.0, 1.0)


func play_fail() -> void:
	_play(_snd_fail, -4.5, 1.0)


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


func _pack_pcm16(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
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
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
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
		var env: float = minf(1.0, t * 30.0) * pow(1.0 - t, 1.75)
		out[i] = sin(ph) * env * amp
	return _pack_pcm16(out)


func _build_gunshot(f0: float, f1: float, dur: float, amp: float, noise_mix: float, seed_val: int) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var ph: float = 0.0
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(f0, f1, pow(t, 0.35))
		ph += TAU * freq / float(MIX_RATE)
		var body: float = sin(ph) * pow(1.0 - t, 2.2)
		var raw_n: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, raw_n, lerpf(0.75, 0.14, t))
		var crack: float = lp * pow(1.0 - t, 1.65)
		var attack: float = minf(1.0, float(i) / 18.0)
		out[i] = tanh((body * (1.0 - noise_mix) + crack * noise_mix) * 1.9) * attack * amp
	return _pack_pcm16(out)


func _build_laser(f0: float, f1: float, dur: float, amp: float, seed_val: int) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(f0, f1, pow(t, 0.45))
		ph += TAU * freq / float(MIX_RATE)
		var wave: float = sin(ph) * 0.65 + sin(ph * 2.0) * 0.25 + (1.0 if sin(ph * 0.5) > 0.0 else -1.0) * 0.10
		var env: float = minf(1.0, t * 40.0) * pow(1.0 - t, 1.45)
		var hiss: float = rng.randf_range(-0.18, 0.18) * pow(1.0 - t, 3.0)
		out[i] = (wave + hiss) * env * amp
	return _pack_pcm16(out)


func _build_railgun(dur: float, amp: float, seed_val: int) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var ph1: float = 0.0
	var ph2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		ph1 += TAU * lerpf(1600.0, 95.0, pow(t, 0.30)) / float(MIX_RATE)
		ph2 += TAU * lerpf(240.0, 52.0, pow(t, 0.55)) / float(MIX_RATE)
		var zing: float = sin(ph1) * 0.45 + sin(ph2) * 0.45
		var crack: float = rng.randf_range(-1.0, 1.0) * pow(1.0 - t, 2.8) * 0.7
		var env: float = minf(1.0, float(i) / 14.0) * pow(1.0 - t, 1.35)
		out[i] = tanh((zing + crack) * 1.8) * env * amp
	return _pack_pcm16(out)


func _build_whoosh(f0: float, f1: float, dur: float, amp: float, seed_val: int) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var lp: float = 0.0
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		ph += TAU * lerpf(f0, f1, t) / float(MIX_RATE)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), lerpf(0.28, 0.08, t))
		var env: float = minf(1.0, t * 14.0) * pow(1.0 - t, 1.4)
		out[i] = (lp * 0.72 + sin(ph) * 0.42) * env * amp
	return _pack_pcm16(out)


func _build_explosion(dur: float, amp: float, seed_val: int) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var lp: float = 0.0
	var lp2: float = 0.0
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		ph += TAU * lerpf(115.0, 28.0, pow(t, 0.42)) / float(MIX_RATE)
		var rn: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, rn, lerpf(0.32, 0.04, t))
		lp2 = lerpf(lp2, lp, 0.25)
		var env: float = minf(1.0, float(i) / 22.0) * pow(1.0 - t, 1.35)
		out[i] = tanh((lp2 * 1.45 + sin(ph) * 0.95) * 1.7) * env * amp
	return _pack_pcm16(out)


func _build_kill_pop(dur: float, amp: float, seed_val: int) -> AudioStreamWAV:
	var n: int = maxi(1, int(dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(320.0, 960.0, pow(t, 0.5))
		ph += TAU * freq / float(MIX_RATE)
		var pop: float = sin(ph) * pow(1.0 - t, 1.5)
		var crunch: float = rng.randf_range(-0.5, 0.5) * pow(1.0 - t, 4.0)
		out[i] = (pop * 0.72 + crunch * 0.45) * minf(1.0, t * 40.0) * amp
	return _pack_pcm16(out)


func _build_arpeggio(notes: PackedFloat32Array, step_sec: float, total_dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(total_dur * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	for ni in range(notes.size()):
		var start_i: int = int(float(ni) * step_sec * MIX_RATE)
		var freq: float = notes[ni]
		var note_len: int = n - start_i
		if note_len <= 0:
			continue
		for k in range(note_len):
			var lt: float = float(k) / float(maxi(1, note_len))
			var sec: float = float(k) / float(MIX_RATE)
			var env: float = minf(1.0, sec * 90.0) * pow(1.0 - lt, 1.85)
			out[start_i + k] += (sin(TAU * freq * sec) * 0.78 + sin(TAU * freq * 2.0 * sec) * 0.22) * env * amp / sqrt(float(notes.size()))
	return _pack_pcm16(out)


func _build_synth_loop(bpm: float, root_hz: float, level_num: int) -> AudioStreamWAV:
	## 4-bar 16th-note driving dark-synth arcade pulse loop (loop-seamless!).
	var beat_sec: float = 60.0 / clampf(bpm, 90.0, 175.0)
	var step_sec: float = beat_sec * 0.25
	var steps: int = 32 # 2 bars tight loop (fast build ~15ms, tiny RAM)
	var total_sec: float = step_sec * float(steps)
	var n: int = maxi(1, int(round(total_sec * MIX_RATE)))
	var out := PackedFloat32Array()
	out.resize(n)

	var rng := RandomNumberGenerator.new()
	rng.seed = 700 + level_num * 37
	# Minor pentatonic/phrygian semitone riffs per biome
	var patterns: Array = [
		[0, 0, 12, 0, 7, 0, 10, 7, 0, 0, 12, 0, 5, 0, 3, 5],
		[0, 0, 7, 0, 3, 0, 7, 10, 0, 0, 12, 7, 10, 0, 5, 3],
		[0, 12, 0, 7, 0, 10, 12, 0, 1, 13, 1, 7, 0, 8, 7, 3],
		[0, 0, 3, 7, 0, 0, 10, 7, 5, 5, 8, 12, 7, 0, 3, 0],
	]
	var pat: Array = patterns[(level_num - 1) % patterns.size()]
	var step_samples: float = float(n) / float(steps)

	var bass_ph: float = 0.0
	var lead_ph: float = 0.0
	for i in range(n):
		var st_f: float = float(i) / step_samples
		var st: int = int(st_f) % steps
		var lt: float = st_f - floorf(st_f)
		var bar_shift: int = 0 if st < 16 else (5 if (st < 24) else 7)
		var semi: int = int(pat[st % 16]) + (bar_shift if (st % 4 == 0 and st >= 16) else 0)
		var freq: float = root_hz * pow(2.0, float(semi) / 12.0)

		# Driving saw-sub bass
		bass_ph += TAU * freq / float(MIX_RATE)
		var saw: float = (fmod(bass_ph / TAU, 1.0) * 2.0 - 1.0)
		var sub: float = sin(bass_ph)
		var b_env: float = minf(1.0, lt * 18.0) * pow(1.0 - lt, 1.45)
		var bass: float = (sub * 0.62 + saw * 0.24) * b_env * 0.34

		# Punchy kick on every beat (0, 4, 8, 12...)
		var kick: float = 0.0
		if st % 4 == 0:
			var kf: float = lerpf(128.0, 38.0, pow(lt, 0.35))
			kick = sin(TAU * kf * lt * step_sec) * pow(1.0 - lt, 2.6) * 0.42

		# Crisp closed hi-hat on off-beats
		var hat: float = 0.0
		if st % 2 == 1:
			hat = rng.randf_range(-1.0, 1.0) * pow(1.0 - lt, 4.5) * 0.11

		# Subtle high arpeggio shimmer on accent 8ths
		var lead: float = 0.0
		if st % 2 == 0 and (st + level_num) % 6 != 0:
			var lf: float = root_hz * 4.0 * pow(2.0, float(semi % 12) / 12.0)
			lead_ph += TAU * lf / float(MIX_RATE)
			lead = sin(lead_ph) * minf(1.0, lt * 22.0) * pow(1.0 - lt, 2.2) * 0.09

		out[i] = clampf(bass + kick + hat + lead, -0.95, 0.95)
	return _pack_pcm16(out, true)
