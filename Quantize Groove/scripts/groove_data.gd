extends Node

## Master music-production database, live multi-track pattern generator,
## 6 distinct instrument quantize evaluators, 5 Genre Modifiers, and save manager
## for "Quantize Groove".

signal data_changed
signal points_changed(new_points: int)

const SAVE_PATH := "user://quantize_groove_save.json"

# 6 Progressive Band Instruments — EACH breaks the rules of how you quantize!
const INSTRUMENTS := [
	{
		"id": "drums",
		"index": 0,
		"name": "Kick & Snare",
		"short": "DRUMS",
		"mechanic": "hard_snap",
		"rule_title": "HARD GRID SNAP (1/4 & 1/8)",
		"rule_hint": "Drag wobbly beats dead-center onto the glowing vertical bars — or tap SPACE as the playhead passes!",
		"cost": 0,
		"take_reward": 140,
		"loop_pp": 24,
		"color": Color(0.24, 0.92, 1.0),
		"lanes": ["KICK", "SNARE", "RIM"],
	},
	{
		"id": "hats",
		"index": 1,
		"name": "Hi-Hats & Shakers",
		"short": "HATS",
		"mechanic": "swing_16",
		"rule_title": "SWING TILT & 1/16 SUBDIVISION",
		"rule_hint": "Tilt the SWING slider into the Golden Zone to bend off-beat 1/16 lines late, then snap hats onto the tilted grid!",
		"cost": 180,
		"take_reward": 240,
		"loop_pp": 38,
		"color": Color(1.0, 0.82, 0.24),
		"lanes": ["SHAKER", "CL HAT", "OP HAT"],
	},
	{
		"id": "bass",
		"index": 2,
		"name": "Groove Bassline",
		"short": "BASS",
		"mechanic": "pocket_offset",
		"rule_title": "MICRO-POCKET OFFSET",
		"rule_hint": "DON'T snap onto the white drum bars! Nudge bass notes OFF-GRID into the glowing Micro-Pocket Zone (Laid-Back or Driving)!",
		"cost": 420,
		"take_reward": 360,
		"loop_pp": 55,
		"color": Color(1.0, 0.44, 0.24),
		"lanes": ["D2 SUB", "F2/G2", "A2/Bb2", "C3/D3"],
	},
	{
		"id": "epiano",
		"index": 3,
		"name": "Electric Piano",
		"short": "RHODES",
		"mechanic": "strum_cascade",
		"rule_title": "DIAGONAL STRUM-CASCADE",
		"rule_hint": "Flat vertical chords sound robotic! Drag notes onto the slanted Fan Lines — or SWIPE UP across a chord to strum-cascade it!",
		"cost": 780,
		"take_reward": 520,
		"loop_pp": 78,
		"color": Color(0.38, 1.0, 0.68),
		"lanes": ["ROOT", "3RD", "7TH", "9TH"],
	},
	{
		"id": "horns",
		"index": 4,
		"name": "Brass Horns & Synth",
		"short": "HORNS",
		"mechanic": "polyrhythm",
		"rule_title": "POLYRHYTHM & TRIPLET GRID",
		"rule_hint": "Snap horn stabs onto the glowing Magenta Triplet (3:4) or Euclidean Ring overlay — NOT the plain square grid!",
		"cost": 1300,
		"take_reward": 740,
		"loop_pp": 105,
		"color": Color(0.95, 0.30, 0.86),
		"lanes": ["LOW BRASS", "MID STAB", "HIGH HORN", "SYNTH TOP"],
	},
	{
		"id": "sax",
		"index": 5,
		"name": "Solo Sax / Violin",
		"short": "SOLO SAX",
		"mechanic": "humanize_brush",
		"rule_title": "DE-QUANTIZE / HUMANIZE BRUSH",
		"rule_hint": "MASTER TWIST: Notes start ROBOTICALLY locked! Hold Click & BRUSH softly to push melody notes into the wavy Soulful Breath curve!",
		"cost": 2100,
		"take_reward": 1050,
		"loop_pp": 150,
		"color": Color(1.0, 0.86, 0.40),
		"lanes": ["A4", "C5", "D5", "E5", "G5"],
	},
]

# 5 Unlockable Genre Grid Modifiers — Change BPM, Time Signature, Swing Target, Pocket, & Multipliers!
const GENRES := [
	{
		"id": "neosoul",
		"name": "Neo-Soul Studio",
		"tag": "4/4  |  96 BPM  |  x1.0 PP",
		"desc": "Warm J Dilla pocket. Loves 58-64% hat swing, laid-back bass offset, and silky Rhodes strums.",
		"cost": 0,
		"bpm": 96.0,
		"beats_per_bar": 4,
		"bars": 2,
		"pp_mult": 1.0,
		"swing_min": 0.58,
		"swing_max": 0.64,
		"pocket_dir": 1.0,     # +1 = laid-back behind beat, -1 = driving ahead
		"pocket_offset": 0.072,
		"strum_step": 0.058,
		"bg_top": Color(0.04, 0.04, 0.11),
		"bg_bot": Color(0.11, 0.05, 0.18),
		"accent_a": Color(0.22, 0.92, 1.0),
		"accent_b": Color(1.0, 0.42, 0.72),
	},
	{
		"id": "techno",
		"name": "Detroit Techno",
		"tag": "4/4  |  124 BPM  |  x1.45 PP",
		"desc": "Razor-sharp warehouse precision! Rewards straight 50-53% hats, driving ahead-of-beat bass, and tight strums.",
		"cost": 360,
		"bpm": 124.0,
		"beats_per_bar": 4,
		"bars": 2,
		"pp_mult": 1.45,
		"swing_min": 0.49,
		"swing_max": 0.53,
		"pocket_dir": -1.0,
		"pocket_offset": 0.048,
		"strum_step": 0.036,
		"bg_top": Color(0.02, 0.06, 0.13),
		"bg_bot": Color(0.03, 0.13, 0.22),
		"accent_a": Color(0.10, 0.98, 0.88),
		"accent_b": Color(0.25, 0.55, 1.0),
	},
	{
		"id": "lofi",
		"name": "Lo-Fi Boom-Bap",
		"tag": "4/4  |  84 BPM  |  x1.75 PP",
		"desc": "Dusty MPC swing! Rewards heavy drunk 64-70% swing, extra-deep laid-back bass pocket, and wide dreamy strums.",
		"cost": 680,
		"bpm": 84.0,
		"beats_per_bar": 4,
		"bars": 2,
		"pp_mult": 1.75,
		"swing_min": 0.64,
		"swing_max": 0.70,
		"pocket_dir": 1.0,
		"pocket_offset": 0.095,
		"strum_step": 0.082,
		"bg_top": Color(0.08, 0.04, 0.10),
		"bg_bot": Color(0.18, 0.08, 0.12),
		"accent_a": Color(1.0, 0.74, 0.28),
		"accent_b": Color(0.88, 0.34, 0.62),
	},
	{
		"id": "mathrock",
		"name": "Math Rock 5/4",
		"tag": "5/4  |  112 BPM  |  x2.25 PP",
		"desc": "Bends the entire timeline into asymmetric 5/4 time (10 beats)! Intricate odd-meter grooves & huge payouts.",
		"cost": 1200,
		"bpm": 112.0,
		"beats_per_bar": 5,
		"bars": 2,
		"pp_mult": 2.25,
		"swing_min": 0.54,
		"swing_max": 0.60,
		"pocket_dir": -1.0,
		"pocket_offset": 0.056,
		"strum_step": 0.052,
		"bg_top": Color(0.03, 0.08, 0.09),
		"bg_bot": Color(0.08, 0.16, 0.14),
		"accent_a": Color(0.32, 1.0, 0.64),
		"accent_b": Color(1.0, 0.84, 0.22),
	},
	{
		"id": "balkan78",
		"name": "Odd-Meter 7/8",
		"tag": "7/8  |  120 BPM  |  x2.85 PP",
		"desc": "Master timeline warp! Asymmetric 7-pulse bars (2+2+3 groove) for legendary Pocket Point dividends.",
		"cost": 1950,
		"bpm": 120.0,
		"beats_per_bar": 7,
		"bars": 2,
		"pp_mult": 2.85,
		"swing_min": 0.55,
		"swing_max": 0.62,
		"pocket_dir": 1.0,
		"pocket_offset": 0.064,
		"strum_step": 0.055,
		"bg_top": Color(0.09, 0.03, 0.12),
		"bg_bot": Color(0.20, 0.05, 0.16),
		"accent_a": Color(1.0, 0.36, 0.84),
		"accent_b": Color(1.0, 0.84, 0.24),
	},
]

# Persistent player progression
var pocket_points: int = 80
var total_pp_earned: int = 80
var takes_locked: int = 0
var unlocked_instruments: Array[String] = ["drums"]
var unlocked_genres: Array[String] = ["neosoul"]
var active_genre_id: String = "neosoul"

# Live tweakable quantize tools (per-session)
var swing_amount: float = 0.50       # 0.50..0.72 (player tilts this to hit genre golden swing!)
var pocket_mode: int = 1             # +1 = Laid-Back (behind beat), -1 = Driving (ahead of beat)
var strum_spread: float = 0.058      # Chord diagonal fan slant
var poly_mode: String = "triplets"   # "triplets" or "euclidean"


func _ready() -> void:
	load_game()


func get_genre(gid: String = "") -> Dictionary:
	var key := active_genre_id if gid == "" else gid
	for g in GENRES:
		if str(g["id"]) == key:
			return g
	return GENRES[0]


func get_instrument(iid: String) -> Dictionary:
	for inst in INSTRUMENTS:
		if str(inst["id"]) == iid:
			return inst
	return INSTRUMENTS[0]


func is_instrument_unlocked(iid: String) -> bool:
	return unlocked_instruments.has(iid)


func is_genre_unlocked(gid: String) -> bool:
	return unlocked_genres.has(gid)


func add_points(amount: int) -> void:
	if amount <= 0:
		return
	pocket_points += amount
	total_pp_earned += amount
	save_game()
	points_changed.emit(pocket_points)
	data_changed.emit()


func unlock_instrument(iid: String) -> Dictionary:
	var inst := get_instrument(iid)
	if is_instrument_unlocked(iid):
		return {"ok": true, "bought": false}
	var cost: int = int(inst.get("cost", 0))
	if pocket_points < cost:
		return {"ok": false, "reason": "Need %d more PP!" % (cost - pocket_points)}
	pocket_points -= cost
	unlocked_instruments.append(iid)
	save_game()
	points_changed.emit(pocket_points)
	data_changed.emit()
	return {"ok": true, "bought": true, "inst": inst}


func unlock_or_select_genre(gid: String) -> Dictionary:
	var g := get_genre(gid)
	if is_genre_unlocked(gid):
		active_genre_id = gid
		pocket_mode = int(signf(float(g.get("pocket_dir", 1.0))))
		strum_spread = float(g.get("strum_step", 0.058))
		save_game()
		data_changed.emit()
		return {"ok": true, "bought": false, "genre": g}
	var cost: int = int(g.get("cost", 0))
	if pocket_points < cost:
		return {"ok": false, "reason": "Need %d more PP!" % (cost - pocket_points)}
	pocket_points -= cost
	unlocked_genres.append(gid)
	active_genre_id = gid
	pocket_mode = int(signf(float(g.get("pocket_dir", 1.0))))
	strum_spread = float(g.get("strum_step", 0.058))
	save_game()
	points_changed.emit(pocket_points)
	data_changed.emit()
	return {"ok": true, "bought": true, "genre": g}


func total_loop_beats() -> float:
	var g := get_genre()
	return float(int(g["beats_per_bar"]) * int(g["bars"]))


func get_poly_beats() -> Array[float]:
	var g := get_genre()
	var bpb: int = int(g["beats_per_bar"])
	var bars: int = int(g["bars"])
	var out: Array[float] = []
	for bar in range(bars):
		var bar_start: float = float(bar * bpb)
		if poly_mode == "triplets":
			# 3-over-2 triplets across every 2 beats (or 3 pulses per half-bar in odd meters)
			var pulses: int = 6 if bpb == 4 else (6 if bpb == 5 else 9)
			var step: float = float(bpb) / float(pulses)
			for p in range(pulses):
				out.append(bar_start + float(p) * step)
		else:
			# Euclidean E(5, bpb*4) interlocking polyrhythm ring!
			var steps: int = bpb * 4
			var k: int = 5 if bpb <= 5 else 7
			for i in range(k):
				var step_idx: int = int(floor(float(i * steps) / float(k)))
				out.append(bar_start + float(step_idx) * 0.25)
	return out


## Builds a live track's musical notes for the current genre & time signature!
## messy = true creates sloppy off-beat notes (or rigidly robotic notes for Solo Sax!).
func generate_track_notes(inst_id: String, messy: bool = true) -> Array[Dictionary]:
	var g := get_genre()
	var bpb: int = int(g["beats_per_bar"])
	var bars: int = int(g["bars"])
	var total_b: float = float(bpb * bars)
	var notes: Array[Dictionary] = []
	var next_id: int = 1
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	match inst_id:
		"drums":
			for bar in range(bars):
				var bs: float = float(bar * bpb)
				if bpb == 4:
					_add_n(notes, next_id, 0, "kick", bs + 0.0, 1.0); next_id += 1
					_add_n(notes, next_id, 1, "snare", bs + 1.0, 0.95); next_id += 1
					_add_n(notes, next_id, 0, "kick", bs + 2.0, 0.95); next_id += 1
					_add_n(notes, next_id, 0, "kick", bs + 2.5, 0.85); next_id += 1
					_add_n(notes, next_id, 1, "snare", bs + 3.0, 0.98); next_id += 1
					if bar == 1:
						_add_n(notes, next_id, 2, "rim", bs + 3.5, 0.80); next_id += 1
				elif bpb == 5:
					# Iconic 5/4 Take-Five / Math Rock pocket (3 + 2 feel)
					_add_n(notes, next_id, 0, "kick", bs + 0.0, 1.0); next_id += 1
					_add_n(notes, next_id, 2, "rim", bs + 1.5, 0.82); next_id += 1
					_add_n(notes, next_id, 1, "snare", bs + 2.0, 0.95); next_id += 1
					_add_n(notes, next_id, 0, "kick", bs + 3.0, 0.95); next_id += 1
					_add_n(notes, next_id, 1, "snare", bs + 4.0, 0.96); next_id += 1
				else:
					# 7/8 Balkan Fusion (2 + 2 + 3 pulse!)
					_add_n(notes, next_id, 0, "kick", bs + 0.0, 1.0); next_id += 1
					_add_n(notes, next_id, 1, "snare", bs + 2.0, 0.94); next_id += 1
					_add_n(notes, next_id, 0, "kick", bs + 4.0, 0.95); next_id += 1
					_add_n(notes, next_id, 2, "rim", bs + 5.0, 0.82); next_id += 1
					_add_n(notes, next_id, 1, "snare", bs + 6.0, 0.95); next_id += 1

		"hats":
			for bar in range(bars):
				var bs: float = float(bar * bpb)
				var subdiv: int = bpb * 2
				for s in range(subdiv):
					var beat: float = bs + float(s) * 0.5
					var is_off: bool = (s % 2 == 1)
					var sample_k := "ohh" if (s == subdiv - 1) else ("shaker" if (s % 4 == 2) else "chh")
					var lane_i := 2 if sample_k == "ohh" else (0 if sample_k == "shaker" else 1)
					var n := _add_n(notes, next_id, lane_i, sample_k, beat, 0.72 if is_off else 0.88)
					n["is_offbeat"] = is_off
					next_id += 1
					# Add tasteful 16th ghost hat on select beats
					if bpb == 4 and (s == 1 or s == 5):
						var n16 := _add_n(notes, next_id, 1, "chh", beat + 0.25, 0.62)
						n16["is_offbeat"] = true
						next_id += 1

		"bass":
			var line_4 := [
				[0.0, 0, "bass_D2"], [1.5, 1, "bass_F2"], [2.0, 2, "bass_A2"], [3.5, 3, "bass_C3"],
				[4.0, 1, "bass_G2"], [5.5, 2, "bass_Bb2"], [6.0, 2, "bass_A2"], [7.5, 1, "bass_F2"],
			]
			var line_5 := [
				[0.0, 0, "bass_D2"], [1.5, 1, "bass_F2"], [3.0, 2, "bass_A2"], [4.0, 3, "bass_C3"],
				[5.0, 1, "bass_G2"], [6.5, 2, "bass_Bb2"], [8.0, 2, "bass_A2"], [9.0, 1, "bass_G2"],
			]
			var line_7 := [
				[0.0, 0, "bass_D2"], [2.0, 1, "bass_F2"], [4.0, 2, "bass_A2"], [6.0, 3, "bass_C3"],
				[7.0, 1, "bass_G2"], [9.0, 2, "bass_Bb2"], [11.0, 2, "bass_A2"], [13.0, 1, "bass_F2"],
			]
			var chosen: Array = line_4 if bpb == 4 else (line_5 if bpb == 5 else line_7)
			for row in chosen:
				_add_n(notes, next_id, int(row[1]), str(row[2]), float(row[0]), 0.94)
				next_id += 1

		"epiano":
			# 4 lush jazz Rhodes 4-note chords across the 2-bar loop!
			var chords := [
				{"beat": 0.0, "notes": ["ep_D3", "ep_F3", "ep_C4", "ep_E4"]},       # Dm9
				{"beat": float(bpb) * 0.5, "notes": ["ep_G3", "ep_B3", "ep_F4", "ep_A4"]}, # G13
				{"beat": float(bpb), "notes": ["ep_Bb3", "ep_D4", "ep_F4", "ep_A4"]},      # Bbmaj7
				{"beat": float(bpb) * 1.5, "notes": ["ep_A3", "ep_C4", "ep_E4", "ep_G4"]}, # Am7/A9
			]
			for c_idx in range(chords.size()):
				var ch: Dictionary = chords[c_idx]
				var cb: float = snappedf(float(ch["beat"]), 0.5)
				var voices: Array = ch["notes"]
				for rank in range(voices.size()):
					var n := _add_n(notes, next_id, rank, str(voices[rank]), cb, 0.78)
					n["chord_rank"] = rank
					n["chord_group"] = c_idx
					next_id += 1

		"horns":
			var poly_grid := get_poly_beats()
			var horn_seq := [
				[0, "horn_D4"], [1, "horn_F4"], [2, "horn_A4"], [3, "horn_C5"],
				[2, "horn_A4"], [1, "horn_G4"], [3, "horn_D5"], [2, "horn_C5"],
			]
			var pick_step: int = maxi(1, int(floor(float(poly_grid.size()) / 6.0)))
			var h_idx: int = 0
			for pi in range(0, poly_grid.size(), pick_step):
				if h_idx >= 7:
					break
				var pair: Array = horn_seq[h_idx % horn_seq.size()]
				_add_n(notes, next_id, int(pair[0]), str(pair[1]), poly_grid[pi], 0.85)
				next_id += 1
				h_idx += 1

		"sax":
			# Soulful Dorian solo melody over the 2-bar groove!
			var melody := [
				[0.5, 2, "sax_D5", 1.0],
				[1.5, 3, "sax_E5", -1.0],
				[2.5, 4, "sax_G5", 1.0],
				[3.5, 2, "sax_D5", 1.0],
				[float(bpb) + 0.5, 1, "sax_C5", -1.0],
				[float(bpb) + 1.5, 2, "sax_D5", 1.0],
				[float(bpb) + 2.5, 0, "sax_A4", 1.0],
				[float(bpb) + 3.5, 1, "sax_C5", -1.0],
			]
			for row in melody:
				var beat: float = float(row[0])
				if beat < total_b - 0.15:
					var n := _add_n(notes, next_id, int(row[1]), str(row[2]), beat, 0.90)
					n["humanize_dir"] = float(row[3])
					next_id += 1

	# Compute ideal target beats, then scatter (or robotically lock for Sax!) if messy == true
	recompute_targets(inst_id, notes)

	for n in notes:
		var tb: float = float(n["target_beat"])
		var gb: float = float(n["grid_beat"])
		if not messy:
			n["current_beat"] = tb
		elif inst_id == "sax":
			# MASTER TWIST: Solo Sax starts 100% ROBOTICALLY hard-quantized to the rigid grid!
			n["current_beat"] = gb
		elif inst_id == "epiano":
			# Electric Piano starts rigidly stacked flat (robotic block chords) + tiny jitter!
			n["current_beat"] = fposmod(gb + (0.0 if int(n["chord_rank"]) == 0 else rng.randf_range(-0.015, 0.015)), total_b)
		elif inst_id == "bass":
			# Bass starts either dead-stiff on the drum line or awkwardly sloppy!
			var offset: float = 0.0 if rng.randf() < 0.45 else (rng.randf_range(0.16, 0.24) * (-1.0 if rng.randf() < 0.5 else 1.0))
			n["current_beat"] = fposmod(gb + offset, total_b)
		else:
			# Drums, Hats, Horns start audibly messy early/late!
			var dir: float = -1.0 if rng.randf() < 0.5 else 1.0
			var jitter: float = rng.randf_range(0.11, 0.23) * dir
			n["current_beat"] = fposmod(tb + jitter, total_b)

	evaluate_track(inst_id, notes)
	return notes


func _add_n(arr: Array[Dictionary], nid: int, lane: int, sample: String, beat: float, vel: float) -> Dictionary:
	var n := {
		"id": nid,
		"lane": lane,
		"sample": sample,
		"grid_beat": beat,
		"target_beat": beat,
		"current_beat": beat,
		"is_offbeat": false,
		"chord_rank": 0,
		"chord_group": 0,
		"humanize_dir": 1.0,
		"velocity": vel,
		"quality": 0.0,
		"status": "messy",
		"flash": 0.0,
	}
	arr.append(n)
	return n


func recompute_targets(inst_id: String, notes: Array[Dictionary]) -> void:
	var g := get_genre()
	var total_b: float = total_loop_beats()
	var ideal_swing: float = (float(g["swing_min"]) + float(g["swing_max"])) * 0.5
	var pocket_off: float = float(g["pocket_offset"]) * float(pocket_mode)
	var strum_s: float = float(g["strum_step"])
	var poly_grid := get_poly_beats()

	for n in notes:
		var gb: float = float(n["grid_beat"])
		match inst_id:
			"drums":
				n["target_beat"] = fposmod(gb, total_b)
			"hats":
				if bool(n["is_offbeat"]):
					# Bent swing gridline position based on active swing_amount!
					var shift: float = (ideal_swing - 0.50) * 0.50
					n["target_beat"] = fposmod(gb + shift, total_b)
				else:
					n["target_beat"] = fposmod(gb, total_b)
			"bass":
				n["target_beat"] = fposmod(gb + pocket_off, total_b)
			"epiano":
				var rank: int = int(n["chord_rank"])
				n["target_beat"] = fposmod(gb + float(rank) * strum_s, total_b)
			"horns":
				# Nearest polyrhythm grid pulse
				var best_b: float = gb
				var best_d: float = 999.0
				for pb in poly_grid:
					var d := _beat_dist(gb, pb, total_b)
					if d < best_d:
						best_d = d
						best_b = pb
				n["target_beat"] = fposmod(best_b, total_b)
			"sax":
				# Expressive micro-rubato offset (0.075 beats off the rigid grid!)
				var hdir: float = float(n["humanize_dir"])
				n["target_beat"] = fposmod(gb + hdir * 0.078, total_b)


func get_active_hat_grid_beat(n: Dictionary) -> float:
	var gb: float = float(n["grid_beat"])
	if bool(n.get("is_offbeat", false)):
		return fposmod(gb + (swing_amount - 0.50) * 0.50, total_loop_beats())
	return fposmod(gb, total_loop_beats())


func evaluate_track(inst_id: String, notes: Array[Dictionary]) -> Dictionary:
	var g := get_genre()
	var total_b: float = total_loop_beats()
	var sum_q: float = 0.0
	var locked_count: int = 0
	var stiff_count: int = 0

	var swing_in_zone: bool = (swing_amount >= float(g["swing_min"]) - 0.005 and swing_amount <= float(g["swing_max"]) + 0.005)
	var genre_pocket_match: bool = (int(signf(float(g["pocket_dir"]))) == pocket_mode)

	for n in notes:
		var cb: float = float(n["current_beat"])
		var gb: float = float(n["grid_beat"])
		var tb: float = float(n["target_beat"])
		var dist_target: float = _beat_dist(cb, tb, total_b)
		var dist_grid: float = _beat_dist(cb, gb, total_b)

		var q: float = 0.0
		var st: String = "messy"

		match inst_id:
			"drums":
				if dist_target <= 0.032:
					q = 1.0
					st = "locked"
				elif dist_target <= 0.075:
					q = 0.65
					st = "good"
				else:
					q = clampf(1.0 - dist_target * 3.8, 0.05, 0.45)
					st = "messy"

			"hats":
				if bool(n["is_offbeat"]):
					var active_line: float = get_active_hat_grid_beat(n)
					var dist_active: float = _beat_dist(cb, active_line, total_b)
					if dist_target <= 0.030 and swing_in_zone:
						q = 1.0
						st = "locked"
					elif dist_active <= 0.032 and not swing_in_zone:
						# Snapped onto a straight/wrong swing grid -> STIFF!
						q = 0.55
						st = "stiff"
					elif dist_target <= 0.065:
						q = 0.72
						st = "good"
					else:
						q = clampf(1.0 - dist_target * 4.0, 0.08, 0.45)
						st = "messy"
				else:
					if dist_target <= 0.032:
						q = 1.0
						st = "locked"
					elif dist_target <= 0.075:
						q = 0.65
						st = "good"
					else:
						q = clampf(1.0 - dist_target * 4.0, 0.08, 0.45)
						st = "messy"

			"bass":
				if dist_grid <= 0.022:
					# Dead-on the rigid drum gridline -> TOO STIFF!
					q = 0.48
					st = "stiff"
				elif dist_target <= 0.032:
					q = 1.0 if genre_pocket_match else 0.85
					st = "locked"
				elif dist_target <= 0.065:
					q = 0.72
					st = "good"
				else:
					q = clampf(1.0 - dist_target * 3.6, 0.08, 0.45)
					st = "messy"

			"epiano":
				var rank: int = int(n["chord_rank"])
				if rank == 0:
					if dist_target <= 0.032:
						q = 1.0
						st = "locked"
					else:
						q = clampf(1.0 - dist_target * 4.0, 0.1, 0.65)
						st = "good" if q >= 0.55 else "messy"
				else:
					if dist_grid <= 0.022:
						# Stacked flat on root timestamp -> ROBOTIC BLOCK CHORD!
						q = 0.42
						st = "stiff"
					elif dist_target <= 0.036:
						q = 1.0
						st = "locked"
					elif dist_target <= 0.075:
						q = 0.72
						st = "good"
					else:
						q = clampf(1.0 - dist_target * 3.8, 0.08, 0.45)
						st = "messy"

			"horns":
				if dist_target <= 0.035:
					q = 1.0
					st = "locked"
				elif dist_target <= 0.080:
					q = 0.68
					st = "good"
				else:
					q = clampf(1.0 - dist_target * 3.5, 0.08, 0.45)
					st = "messy"

			"sax":
				# MASTER TWIST: Dead-on grid = ROBOTIC (35%)! Brushed into organic breath zone = SOULFUL (100%)!
				if dist_grid <= 0.026:
					q = 0.35
					st = "stiff"
				elif dist_target <= 0.044:
					q = 1.0
					st = "locked"
				elif dist_grid <= 0.135:
					q = 0.72
					st = "good"
				else:
					q = clampf(1.0 - dist_target * 3.2, 0.08, 0.42)
					st = "messy"

		n["quality"] = q
		n["status"] = st
		sum_q += q
		if st == "locked":
			locked_count += 1
		elif st == "stiff":
			stiff_count += 1

	var avg_q: float = sum_q / float(maxi(notes.size(), 1))
	return {
		"accuracy": avg_q,
		"locked": locked_count,
		"stiff": stiff_count,
		"total": notes.size(),
	}


func _beat_dist(a: float, b: float, total_b: float) -> float:
	var d: float = absf(fposmod(a, total_b) - fposmod(b, total_b))
	return minf(d, total_b - d)


func save_game() -> void:
	var payload := {
		"pocket_points": pocket_points,
		"total_pp_earned": total_pp_earned,
		"takes_locked": takes_locked,
		"unlocked_instruments": unlocked_instruments,
		"unlocked_genres": unlocked_genres,
		"active_genre_id": active_genre_id,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed
	pocket_points = int(d.get("pocket_points", pocket_points))
	total_pp_earned = int(d.get("total_pp_earned", total_pp_earned))
	takes_locked = int(d.get("takes_locked", takes_locked))
	active_genre_id = str(d.get("active_genre_id", active_genre_id))
	if d.get("unlocked_instruments") is Array:
		unlocked_instruments.clear()
		for x in d["unlocked_instruments"]:
			unlocked_instruments.append(str(x))
		if not unlocked_instruments.has("drums"):
			unlocked_instruments.insert(0, "drums")
	if d.get("unlocked_genres") is Array:
		unlocked_genres.clear()
		for x in d["unlocked_genres"]:
			unlocked_genres.append(str(x))
		if not unlocked_genres.has("neosoul"):
			unlocked_genres.insert(0, "neosoul")
