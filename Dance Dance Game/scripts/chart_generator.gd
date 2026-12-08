class_name ChartGenerator
extends RefCounted
## Deterministic, musical, beat-synced DDR 4-lane arrow chart generator
## (0 = LEFT, 1 = DOWN, 2 = UP, 3 = RIGHT) + optional manual text chart parser.
##
## Every note dictionary contains:
##   id: int
##   lane: int              (0=L, 1=D, 2=U, 3=R)
##   beat: float            (musical beat index from song start)
##   time: float            (target hit time in seconds, including music_offset)
##   hold_beats: float      (0.0 for tap note, >0.0 for freeze/hold note)
##   hold_dur: float        (hold duration in seconds)
##   end_time: float        (time + hold_dur)
##   snap: int              (4=quarter, 8=eighth, 12=triplet, 16=sixteenth)
##   is_jump: bool          (true when paired with another simultaneous arrow)
##   jump_group: int        (-1 or shared group id for horizontal chord bar)
##   state: int             (0=pending, 1=holding, 2=hit, 3=missed)
##   hold_progress: float   (0.0..1.0)
##   hold_grace: float      (brief release tolerance timer)
##   hold_tick_accum: float (continuous sparkle/score tick timer)
##   hold_finished: bool

const NOTE_PENDING := 0
const NOTE_HOLDING := 1
const NOTE_HIT := 2
const NOTE_MISSED := 3

const SEC_COUNTIN := "COUNT-IN"
const SEC_INTRO := "INTRO"
const SEC_VERSE := "VERSE"
const SEC_BUILD := "BUILD-UP"
const SEC_CHORUS := "DROP"
const SEC_BRIDGE := "BRIDGE"
const SEC_CLIMAX := "CLIMAX"
const SEC_OUTRO := "OUTRO"

# Difficulty modifier modes applied on top of a level's native complexity
const DIFF_CHILL := 0
const DIFF_STANDARD := 1
const DIFF_TURBO := 2

# Classic ergonomic DDR 4-lane step phrases (no awkward unplayable jacks unless intentional)
const PHRASE_QUARTER := [
	[0, 1, 2, 3],
	[3, 2, 1, 0],
	[0, 2, 1, 3],
	[3, 1, 2, 0],
	[0, 3, 1, 2],
	[1, 0, 2, 3],
	[2, 3, 1, 0],
	[0, 1, 3, 2],
]

const PHRASE_STREAM_8 := [
	[0, 1, 2, 3, 2, 1, 0, 2],
	[3, 2, 1, 0, 1, 2, 3, 1],
	[0, 2, 3, 1, 0, 1, 3, 2],
	[1, 3, 2, 0, 2, 3, 1, 0],
	[0, 1, 0, 2, 3, 2, 3, 1],
	[3, 1, 2, 0, 1, 3, 2, 1],
]

const JUMP_PAIRS := [
	[0, 3], # Left + Right (classic iconic jump)
	[1, 2], # Down + Up
	[0, 2], # Left + Up
	[1, 3], # Down + Right
	[0, 1], # Left + Down
	[2, 3], # Up + Right
]


static func build_chart(
	data: DanceLevelData,
	bpm_override: float,
	offset_sec: float,
	song_length_sec: float,
	diff_mode: int = DIFF_STANDARD
) -> Dictionary:
	var bpm: float = clampf(bpm_override if bpm_override > 0.0 else data.bpm, 60.0, 240.0)
	var spb: float = 60.0 / bpm
	var lead_beats: int = maxi(0, data.lead_in_beats)
	var safe_len: float = maxf(12.0, song_length_sec)
	var total_bars: int = maxi(4, int(floor((safe_len - maxf(0.0, offset_sec)) / (spb * 4.0))))

	var sections: Array[Dictionary] = _build_section_map(data.section_bars, lead_beats, total_bars, spb, offset_sec)
	var notes: Array[Dictionary] = []

	var custom_txt: String = data.custom_chart_text.strip_edges()
	if not custom_txt.is_empty():
		notes = _parse_custom_chart(custom_txt, spb, offset_sec)

	if notes.is_empty():
		notes = _generate_procedural_chart(data, bpm, spb, offset_sec, lead_beats, safe_len, sections, diff_mode)

	_finalize_notes(notes)

	return {
		"bpm": bpm,
		"spb": spb,
		"offset": offset_sec,
		"lead_beats": lead_beats,
		"duration": safe_len,
		"notes": notes,
		"sections": sections,
	}


static func get_section_at_time(sections: Array[Dictionary], t: float) -> Dictionary:
	if sections.is_empty():
		return {"name": SEC_VERSE, "energy": 0.65, "start": 0.0, "end": 999.0}
	for s in sections:
		if t >= float(s["start"]) and t < float(s["end"]):
			return s
	return sections[sections.size() - 1]


static func _build_section_map(
	section_spec: String,
	lead_beats: int,
	total_bars: int,
	spb: float,
	offset_sec: float
) -> Array[Dictionary]:
	var bar_sec: float = spb * 4.0
	var out: Array[Dictionary] = []
	var cur_bar: float = 0.0

	if lead_beats > 0:
		var lead_bars: float = float(lead_beats) / 4.0
		out.append({
			"name": SEC_COUNTIN,
			"energy": 0.25,
			"bar_start": 0.0,
			"bar_end": lead_bars,
			"start": offset_sec,
			"end": offset_sec + lead_bars * bar_sec,
		})
		cur_bar = lead_bars

	var raw_parts: PackedStringArray = section_spec.split(",", false)
	var counts: Array[int] = [2, 6, 2, 6, 2, 0, 6]
	for i in range(mini(raw_parts.size(), counts.size())):
		var parsed: int = int(raw_parts[i].strip_edges())
		if parsed >= 0:
			counts[i] = parsed

	var spec_defs := [
		[SEC_INTRO, 0.45, counts[0]],
		[SEC_VERSE, 0.68, counts[1]],
		[SEC_BUILD, 0.80, counts[2]],
		[SEC_CHORUS, 0.96, counts[3]],
		[SEC_BRIDGE, 0.50, counts[4]],
		[SEC_BUILD, 0.84, counts[5]],
		[SEC_CLIMAX, 1.00, counts[6]],
	]

	var active_bars_avail: float = maxf(4.0, float(total_bars) - cur_bar - 2.0)
	var spec_sum: int = 0
	for d in spec_defs:
		spec_sum += int(d[2])

	# If song duration roughly matches the built-in spec (within 3 bars), use exact bar counts!
	if spec_sum > 0 and absf(float(spec_sum) - active_bars_avail) <= 3.0:
		for d in spec_defs:
			var b_cnt: int = int(d[2])
			if b_cnt <= 0:
				continue
			var next_b: float = minf(float(total_bars) - 1.5, cur_bar + float(b_cnt))
			if next_b <= cur_bar:
				break
			out.append({
				"name": String(d[0]),
				"energy": float(d[1]),
				"bar_start": cur_bar,
				"bar_end": next_b,
				"start": offset_sec + cur_bar * bar_sec,
				"end": offset_sec + next_b * bar_sec,
			})
			cur_bar = next_b
	else:
		# Custom external music of arbitrary length: cycle Verse -> Build -> Drop -> Bridge dynamically!
		var pattern := [
			[SEC_INTRO, 0.45, 4],
			[SEC_VERSE, 0.68, 8],
			[SEC_BUILD, 0.82, 4],
			[SEC_CHORUS, 0.96, 8],
			[SEC_BRIDGE, 0.52, 4],
		]
		var p_idx: int = 0
		var end_cap: float = maxf(cur_bar + 4.0, float(total_bars) - 2.0)
		while cur_bar < end_cap - 0.1:
			var entry: Array = pattern[p_idx]
			var is_final_stretch: bool = (end_cap - cur_bar) <= 8.0 and p_idx >= 2
			var sec_name: String = SEC_CLIMAX if is_final_stretch else String(entry[0])
			var energy: float = 1.0 if is_final_stretch else float(entry[1])
			var span: float = minf(float(entry[2]), end_cap - cur_bar)
			out.append({
				"name": sec_name,
				"energy": energy,
				"bar_start": cur_bar,
				"bar_end": cur_bar + span,
				"start": offset_sec + cur_bar * bar_sec,
				"end": offset_sec + (cur_bar + span) * bar_sec,
			})
			cur_bar += span
			p_idx += 1
			if p_idx >= pattern.size():
				p_idx = 1

	# Final Outro resolve
	out.append({
		"name": SEC_OUTRO,
		"energy": 0.30,
		"bar_start": cur_bar,
		"bar_end": float(total_bars) + 2.0,
		"start": offset_sec + cur_bar * bar_sec,
		"end": offset_sec + (float(total_bars) + 2.0) * bar_sec,
	})
	return out


static func _generate_procedural_chart(
	data: DanceLevelData,
	_bpm: float,
	spb: float,
	offset_sec: float,
	lead_beats: int,
	song_length_sec: float,
	sections: Array[Dictionary],
	diff_mode: int
) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(data.chart_seed) + diff_mode * 7919

	var comp: int = data.chart_complexity
	var use_jumps: bool = data.allow_jumps
	var use_holds: bool = data.allow_holds
	var use_eighths: bool = data.allow_eighths
	var use_sixteenths: bool = data.allow_sixteenths

	if diff_mode == DIFF_CHILL:
		comp = maxi(1, comp - 3)
		use_sixteenths = false
		if comp <= 2:
			use_jumps = false
			use_eighths = false
	elif diff_mode == DIFF_TURBO:
		comp = mini(11, comp + 2)
		use_jumps = true
		use_eighths = true
		if comp >= 7:
			use_sixteenths = true

	var notes: Array[Dictionary] = []
	var lane_busy_until: Array[float] = [-10.0, -10.0, -10.0, -10.0]
	var last_lane: int = -1
	var max_note_time: float = maxf(offset_sec + float(lead_beats) * spb + 2.0, song_length_sec - maxf(1.25, spb * 2.5))

	for sec in sections:
		var sec_name: String = String(sec["name"])
		if sec_name == SEC_COUNTIN:
			continue
		if sec_name == SEC_OUTRO:
			# Satisfying triumphant finale chord/hold on exact outro downbeat!
			var obeat: float = float(sec["bar_start"]) * 4.0
			var otime: float = offset_sec + obeat * spb
			if otime <= max_note_time + spb * 1.2:
				var hold_b: float = 2.0 if (use_holds and otime + 2.0 * spb < song_length_sec - 0.35) else 0.0
				if use_jumps or comp >= 3:
					_try_add(notes, lane_busy_until, 0, obeat, hold_b, spb, offset_sec)
					_try_add(notes, lane_busy_until, 3, obeat, hold_b, spb, offset_sec)
				else:
					_try_add(notes, lane_busy_until, 2, obeat, hold_b, spb, offset_sec)
			continue

		var b_start: int = int(round(float(sec["bar_start"])))
		var b_end: int = int(round(float(sec["bar_end"])))
		var phrase_q: Array = PHRASE_QUARTER[rng.randi() % PHRASE_QUARTER.size()]
		var phrase_8: Array = PHRASE_STREAM_8[rng.randi() % PHRASE_STREAM_8.size()]

		for bar in range(b_start, b_end):
			var rel_bar: int = bar - b_start
			var bar_beat: float = float(bar) * 4.0
			if offset_sec + bar_beat * spb > max_note_time:
				break
			if rel_bar % 2 == 0:
				phrase_q = PHRASE_QUARTER[rng.randi() % PHRASE_QUARTER.size()]
				phrase_8 = PHRASE_STREAM_8[rng.randi() % PHRASE_STREAM_8.size()]

			match sec_name:
				SEC_INTRO:
					# Clean inviting groove to lock the player onto the beat
					var step: int = 2 if comp <= 2 else 1
					for q in range(0, 4, step):
						var bt: float = bar_beat + float(q)
						var ln: int = int(phrase_q[q])
						if ln == last_lane:
							ln = (ln + 1 + (rng.randi() % 2)) % 4
						var hb: float = 0.0
						if use_holds and q == 0 and rel_bar == 0 and comp <= 4:
							hb = 1.5
						if _try_add(notes, lane_busy_until, ln, bt, hb, spb, offset_sec):
							last_lane = ln
					if comp >= 6 and use_eighths and rel_bar % 2 == 1:
						var ln_e: int = _pick_alt_lane(last_lane, rng)
						if _try_add(notes, lane_busy_until, ln_e, bar_beat + 3.5, 0.0, spb, offset_sec):
							last_lane = ln_e

				SEC_VERSE:
					for q in range(4):
						var bt: float = bar_beat + float(q)
						# Easy lv1 breathes occasionally on beat 3
						if comp == 1 and rel_bar % 2 == 1 and q == 2:
							continue
						# Occasional downbeat jump on mid/high complexity
						if use_jumps and q == 0 and rel_bar % 2 == 0 and comp >= 4 and rng.randf() < (0.14 + float(comp) * 0.03):
							var jp: Array = JUMP_PAIRS[rng.randi() % JUMP_PAIRS.size()]
							_try_add(notes, lane_busy_until, int(jp[0]), bt, 0.0, spb, offset_sec)
							_try_add(notes, lane_busy_until, int(jp[1]), bt, 0.0, spb, offset_sec)
							last_lane = int(jp[1])
						else:
							var ln: int = int(phrase_q[q])
							if ln == last_lane and rng.randf() < 0.78:
								ln = _pick_alt_lane(last_lane, rng)
							var hb: float = 0.0
							if use_holds and q == 0 and rel_bar % 4 == 3 and comp <= 7:
								hb = 1.5 if comp <= 3 else 1.0
							if _try_add(notes, lane_busy_until, ln, bt, hb, spb, offset_sec):
								last_lane = ln
						# Syncopated 8th off-beat bounce
						if use_eighths and (q == 1 or q == 3 or comp >= 6):
							var p8: float = clampf(0.14 + float(comp - 2) * 0.085, 0.0, 0.74)
							if q == 0 and rel_bar % 4 == 3:
								p8 *= 0.2
							if rng.randf() < p8:
								var ln8: int = _pick_alt_lane(last_lane, rng)
								if _try_add(notes, lane_busy_until, ln8, bt + 0.5, 0.0, spb, offset_sec):
									last_lane = ln8

				SEC_BUILD:
					# Escalating tension toward the Chorus Drop!
					var is_final_build_bar: bool = (bar == b_end - 1)
					if is_final_build_bar:
						if use_eighths and comp >= 4:
							var end_slot: int = 7 if comp >= 6 else 6
							for e in range(end_slot):
								var ln: int = int(phrase_8[e % 8])
								if ln == last_lane:
									ln = _pick_alt_lane(last_lane, rng)
								if _try_add(notes, lane_busy_until, ln, bar_beat + float(e) * 0.5, 0.0, spb, offset_sec):
									last_lane = ln
							# Crisp 16th-note drum-roll burst on beat 3.0..3.75 for Expert/Master!
							if use_sixteenths and comp >= 7:
								var burst_lanes := [0, 1, 2, 3] if rng.randf() < 0.5 else [3, 2, 1, 0]
								for s in range(3):
									_try_add(notes, lane_busy_until, burst_lanes[s], bar_beat + 3.0 + float(s) * 0.25, 0.0, spb, offset_sec)
						else:
							for q in range(3):
								var ln: int = int(phrase_q[q])
								if _try_add(notes, lane_busy_until, ln, bar_beat + float(q), 0.0, spb, offset_sec):
									last_lane = ln
					else:
						for q in range(4):
							var bt: float = bar_beat + float(q)
							var ln: int = int(phrase_q[q])
							if ln == last_lane:
								ln = _pick_alt_lane(last_lane, rng)
							if _try_add(notes, lane_busy_until, ln, bt, 0.0, spb, offset_sec):
								last_lane = ln
							if use_eighths and (rel_bar >= 1 or comp >= 6) and (q == 1 or q == 3):
								var ln2: int = _pick_alt_lane(last_lane, rng)
								if _try_add(notes, lane_busy_until, ln2, bt + 0.5, 0.0, spb, offset_sec):
									last_lane = ln2

				SEC_CHORUS:
					# Iconic high-energy dance hook!
					for q in range(4):
						var bt: float = bar_beat + float(q)
						var do_jump: bool = use_jumps and (
							(q == 0 and rel_bar % 2 == 0)
							or (q == 2 and comp >= 6 and rel_bar % 2 == 1 and rng.randf() < 0.55)
						)
						if do_jump:
							var jp: Array = JUMP_PAIRS[(bar + q) % (2 if comp <= 4 else JUMP_PAIRS.size())]
							_try_add(notes, lane_busy_until, int(jp[0]), bt, 0.0, spb, offset_sec)
							_try_add(notes, lane_busy_until, int(jp[1]), bt, 0.0, spb, offset_sec)
							last_lane = int(jp[1])
						else:
							var ln: int = int(phrase_8[(q * 2) % 8])
							if ln == last_lane:
								ln = _pick_alt_lane(last_lane, rng)
							var hb: float = 0.0
							if use_holds and q == 0 and rel_bar % 4 == 2 and comp <= 6:
								hb = 1.0
							if _try_add(notes, lane_busy_until, ln, bt, hb, spb, offset_sec):
								last_lane = ln
						# Chorus 8th stream
						if use_eighths:
							var stream_bar: bool = (comp >= 7) or (comp >= 5 and rel_bar % 2 == 1)
							var p8: float = 0.88 if stream_bar else clampf(0.28 + float(comp - 2) * 0.14, 0.25, 0.80)
							if not do_jump or comp >= 6:
								if rng.randf() < p8:
									var ln8: int = int(phrase_8[(q * 2 + 1) % 8])
									if ln8 == last_lane:
										ln8 = _pick_alt_lane(last_lane, rng)
									if _try_add(notes, lane_busy_until, ln8, bt + 0.5, 0.0, spb, offset_sec):
										last_lane = ln8
						# Exciting 16th-note gallops on Expert/Master
						if use_sixteenths and comp >= 8 and q == 3 and rel_bar % 2 == 1:
							var g1: int = _pick_alt_lane(last_lane, rng)
							if _try_add(notes, lane_busy_until, g1, bt + 0.75, 0.0, spb, offset_sec):
								last_lane = g1

				SEC_BRIDGE:
					# Dreamy melodic freeze/hold arrows with graceful crossovers!
					if use_holds:
						var l0: int = 0 if rel_bar % 2 == 0 else 3
						var l2: int = 2 if rel_bar % 2 == 0 else 1
						_try_add(notes, lane_busy_until, l0, bar_beat, 1.5, spb, offset_sec)
						if comp >= 5:
							_try_add(notes, lane_busy_until, _pick_alt_lane(l0, rng), bar_beat + 1.0, 0.0, spb, offset_sec)
						_try_add(notes, lane_busy_until, l2, bar_beat + 2.0, 1.5, spb, offset_sec)
						if comp >= 7:
							_try_add(notes, lane_busy_until, _pick_alt_lane(l2, rng), bar_beat + 3.0, 0.0, spb, offset_sec)
						last_lane = l2
					else:
						for q in [0, 2]:
							var ln: int = int(phrase_q[q])
							if _try_add(notes, lane_busy_until, ln, bar_beat + float(q), 0.0, spb, offset_sec):
								last_lane = ln

				SEC_CLIMAX:
					# Peak finale chorus — maximum flow, thrilling runs & jumps!
					for q in range(4):
						var bt: float = bar_beat + float(q)
						var do_jump: bool = use_jumps and (
							(q == 0)
							or (q == 2 and comp >= 5 and rng.randf() < (0.30 + float(comp) * 0.045))
						)
						if do_jump:
							var jp: Array = JUMP_PAIRS[(bar * 2 + q) % (3 if comp <= 4 else JUMP_PAIRS.size())]
							_try_add(notes, lane_busy_until, int(jp[0]), bt, 0.0, spb, offset_sec)
							_try_add(notes, lane_busy_until, int(jp[1]), bt, 0.0, spb, offset_sec)
							last_lane = int(jp[1])
						else:
							var ln: int = int(phrase_8[(q * 2) % 8])
							if ln == last_lane:
								ln = _pick_alt_lane(last_lane, rng)
							if _try_add(notes, lane_busy_until, ln, bt, 0.0, spb, offset_sec):
								last_lane = ln

						if use_eighths:
							var p8: float = 0.94 if comp >= 6 else clampf(0.45 + float(comp - 2) * 0.16, 0.35, 0.92)
							if (not do_jump or comp >= 5) and rng.randf() < p8:
								var ln8: int = int(phrase_8[(q * 2 + 1) % 8])
								if ln8 == last_lane:
									ln8 = _pick_alt_lane(last_lane, rng)
								if _try_add(notes, lane_busy_until, ln8, bt + 0.5, 0.0, spb, offset_sec):
									last_lane = ln8

						# Iconic DDR 3-note 16th-note runs on Expert/Master finales!
						if use_sixteenths and comp >= 7 and not do_jump:
							var burst_chance: float = 0.16 if comp == 7 else (0.28 if comp == 8 else (0.42 if comp == 9 else 0.56))
							if (q == 1 or q == 3) and rng.randf() < burst_chance:
								var g1: int = _pick_alt_lane(last_lane, rng)
								if _try_add(notes, lane_busy_until, g1, bt + 0.25, 0.0, spb, offset_sec):
									last_lane = g1
								if comp >= 9:
									var g2: int = _pick_alt_lane(last_lane, rng)
									if _try_add(notes, lane_busy_until, g2, bt + 0.75, 0.0, spb, offset_sec):
										last_lane = g2

	# Filter any stray note beyond song end safety margin
	var trimmed: Array[Dictionary] = []
	for n in notes:
		if float(n["time"]) <= song_length_sec - 0.65:
			if float(n["end_time"]) > song_length_sec - 0.25:
				var new_dur: float = maxf(0.0, (song_length_sec - 0.35) - float(n["time"]))
				if new_dur < spb * 0.6:
					n["hold_dur"] = 0.0
					n["hold_beats"] = 0.0
					n["end_time"] = float(n["time"])
				else:
					n["hold_dur"] = new_dur
					n["hold_beats"] = new_dur / spb
					n["end_time"] = float(n["time"]) + new_dur
			trimmed.append(n)
	return trimmed


static func _try_add(
	notes: Array[Dictionary],
	lane_busy_until: Array[float],
	lane: int,
	beat: float,
	hold_beats: float,
	spb: float,
	offset_sec: float
) -> bool:
	if lane < 0 or lane > 3:
		return false
	# Ensure comfortable breathing gap after a hold ends on the same lane
	if beat < lane_busy_until[lane] - 0.001:
		return false
	var t: float = offset_sec + beat * spb
	var h_dur: float = maxf(0.0, hold_beats) * spb
	notes.append({
		"id": notes.size(),
		"lane": lane,
		"beat": beat,
		"time": t,
		"hold_beats": maxf(0.0, hold_beats),
		"hold_dur": h_dur,
		"end_time": t + h_dur,
		"snap": _compute_snap(beat),
		"is_jump": false,
		"jump_group": -1,
		"state": NOTE_PENDING,
		"hold_progress": 0.0,
		"hold_grace": 0.0,
		"hold_tick_accum": 0.0,
		"hold_finished": false,
	})
	var min_gap: float = (hold_beats + 0.5) if hold_beats > 0.0 else 0.22
	lane_busy_until[lane] = beat + min_gap
	return true


static func _pick_alt_lane(avoid: int, rng: RandomNumberGenerator) -> int:
	var pick: int = rng.randi() % 4
	if pick == avoid:
		pick = (pick + 1 + (rng.randi() % 3)) % 4
	return pick


static func _compute_snap(beat: float) -> int:
	var frac: float = beat - floor(beat)
	if frac < 0.04 or frac > 0.96:
		return 4
	if absf(frac - 0.5) < 0.04:
		return 8
	if absf(frac - 0.25) < 0.04 or absf(frac - 0.75) < 0.04:
		return 16
	if absf(frac - 0.3333) < 0.04 or absf(frac - 0.6667) < 0.04:
		return 12
	return 16


static func _parse_custom_chart(text: String, spb: float, offset_sec: float) -> Array[Dictionary]:
	var notes: Array[Dictionary] = []
	var lane_busy: Array[float] = [-10.0, -10.0, -10.0, -10.0]
	var lines: PackedStringArray = text.split("\n", false)
	for raw in lines:
		var line: String = raw.strip_edges()
		if line.is_empty() or line.begins_with("#") or line.begins_with("//"):
			continue
		var parts: PackedStringArray = line.split(":", false)
		if parts.size() < 2:
			continue
		var beat_str: String = parts[0].strip_edges()
		if not beat_str.is_valid_float():
			continue
		var beat: float = float(beat_str)
		var spec: String = parts[1].strip_edges().to_upper()
		var hold_beats: float = 0.0
		if spec.contains("="):
			var hp: PackedStringArray = spec.split("=", false)
			spec = hp[0].strip_edges()
			if hp.size() >= 2 and hp[1].strip_edges().is_valid_float():
				hold_beats = maxf(0.0, float(hp[1].strip_edges()))
		for i in range(spec.length()):
			var ch: String = spec.substr(i, 1)
			var lane: int = -1
			match ch:
				"L", "0":
					lane = 0
				"D", "1":
					lane = 1
				"U", "2":
					lane = 2
				"R", "3":
					lane = 3
			if lane >= 0:
				_try_add(notes, lane_busy, lane, beat, hold_beats, spb, offset_sec)
	return notes


static func _finalize_notes(notes: Array[Dictionary]) -> void:
	notes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var dt: float = float(a["time"]) - float(b["time"])
		if absf(dt) > 0.002:
			return dt < 0.0
		return int(a["lane"]) < int(b["lane"])
	)
	var group_id: int = 0
	var i: int = 0
	while i < notes.size():
		notes[i]["id"] = i
		var j: int = i + 1
		while j < notes.size() and absf(float(notes[j]["time"]) - float(notes[i]["time"])) <= 0.008:
			j += 1
		if j - i >= 2:
			for k in range(i, j):
				notes[k]["is_jump"] = true
				notes[k]["jump_group"] = group_id
			group_id += 1
		i = j
	for idx in range(notes.size()):
		notes[idx]["id"] = idx
