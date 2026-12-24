class_name SynonymSpinner
extends RefCounted
## Level 3 — Rhythmic Word Spinner (Fine-Tuning) for Spark Lyrics.
## Click any single word in a line to flip through syllable-matched synonyms, evocative imagery
## swaps, or rhyme-preserving slant swaps without breaking the meter or rhyme scheme!

# Curated semantic/imagery word clusters (each cluster's words are natural songwriting swaps)
const CLUSTERS := [
	# Sight & light verbs
	["watching", "staring", "tracing", "counting", "chasing", "catching", "finding", "keeping"],
	["watch", "stare", "trace", "count", "chase", "catch", "see", "spot"],
	["blur", "bleed", "fade", "melt", "smear", "drift", "glow", "swim", "bend"],
	["glow", "gleam", "shine", "burn", "blink", "hum", "pulse", "flare"],
	["glowing", "gleaming", "shining", "burning", "blinking", "fading", "flickering", "breathing"],
	["flicker", "shimmer", "tremble", "glimmer", "stutter", "linger", "waver"],
	# Motion verbs
	["drift", "float", "roll", "glide", "slip", "slide", "pass", "creep", "wash", "sweep"],
	["drifting", "floating", "rolling", "gliding", "slipping", "sliding", "passing", "fading"],
	["fall", "drop", "pour", "spill", "sink", "crash", "break", "turn"],
	["falling", "dropping", "pouring", "spilling", "sinking", "breaking", "turning"],
	["run", "race", "rush", "fly", "drive", "roam", "walk", "climb"],
	["running", "racing", "rushing", "driving", "walking", "wandering", "chasing"],
	["leave", "drop", "lose", "shed", "quit", "break", "fold", "close"],
	["leaving", "losing", "fading", "quitting", "folding", "closing", "letting"],
	["stay", "wait", "rest", "pause", "stay", "hang", "stand", "lean"],
	["staying", "waiting", "resting", "hanging", "standing", "leaning", "lingering"],
	["hold", "keep", "grip", "save", "guard", "clutch", "wear", "carry"],
	["holding", "keeping", "saving", "wearing", "carrying", "hiding", "cradling"],
	# Sound & quiet verbs
	["humming", "buzzing", "ringing", "singing", "breathing", "whispering", "beating", "drumming"],
	["hum", "buzz", "ring", "sing", "breathe", "sigh", "echo", "whisper"],
	["whisper", "murmur", "mutter", "echo", "linger", "shiver", "quiver"],
	["hear", "feel", "know", "sense", "catch", "find", "keep", "miss"],
	["say", "tell", "ask", "call", "speak", "swear", "guess", "claim"],
	["said", "told", "spoke", "swore", "asked", "called", "kept", "left"],
	["remember", "forget", "imagine", "pretend", "believe", "surrender", "discover"],
	["burn", "char", "spark", "glow", "ache", "sting", "melt", "thaw"],
	["drown", "sink", "fade", "break", "crack", "bend", "fold", "vanish"],
	["sleep", "dream", "rest", "wake", "breathe", "heal", "bloom", "rise"],
	# Street, city & road nouns
	["streetlights", "headlights", "taillights", "neon", "lamplight", "skyline", "headlamps", "billboards"],
	["headlights", "streetlights", "taillights", "highbeams", "shadows", "raindrops", "traffic", "windows"],
	["glass", "pane", "screen", "chrome", "steel", "frost", "ice", "mirror"],
	["window", "windshield", "doorway", "hallway", "corner", "sidewalk", "rooftop", "balcony"],
	["street", "road", "lane", "block", "track", "bridge", "curb", "mile"],
	["streets", "roads", "lanes", "blocks", "tracks", "bridges", "miles", "lights"],
	["highway", "freeway", "avenue", "alleyway", "sidewalk", "overpass", "boulevard", "parkway"],
	["city", "skyline", "downtown", "harbor", "station", "suburb", "midnight", "weather"],
	["car", "train", "cab", "bus", "wheel", "seat", "dash", "door"],
	["cars", "trains", "cabs", "lights", "wheels", "ghosts", "clouds", "days"],
	["radio", "stereo", "melody", "memory", "photograph", "avenue", "telephone"],
	# Weather, night & nature nouns
	["rain", "mist", "snow", "frost", "wind", "storm", "haze", "fog", "sleet", "drizzle"],
	["raindrops", "shadows", "puddles", "headlights", "whispers", "echoes", "embers", "daydreams"],
	["night", "dark", "dusk", "dawn", "moon", "sky", "haze", "air", "cold"],
	["midnight", "twilight", "daybreak", "sundown", "starlight", "moonlight", "daylight"],
	["shadow", "echo", "whisper", "phantom", "memory", "ripple", "shimmer", "mirror"],
	["shadows", "echoes", "whispers", "phantoms", "ripples", "embers", "corners", "moments"],
	["silence", "stillness", "quiet", "static", "distance", "darkness", "hollow", "morning"],
	["ocean", "river", "harbor", "current", "water", "horizon", "winter", "summer"],
	["tide", "wave", "sea", "shore", "coast", "stream", "pool", "flood"],
	["fire", "flame", "spark", "smoke", "ash", "heat", "light", "gold"],
	["dust", "rust", "ash", "smoke", "salt", "sand", "stone", "frost"],
	["sky", "moon", "star", "sun", "cloud", "wind", "air", "earth"],
	["skies", "stars", "clouds", "winds", "waves", "tides", "dreams", "eyes"],
	# Room, personal & emotional nouns
	["room", "house", "hall", "floor", "bed", "wall", "door", "chair", "porch"],
	["heart", "chest", "mind", "head", "soul", "voice", "breath", "hand", "skin"],
	["hands", "eyes", "bones", "words", "names", "scars", "lines", "tracks"],
	["ghost", "spark", "trace", "mark", "stain", "scar", "thread", "bruise", "ache"],
	["ghosts", "sparks", "traces", "marks", "stains", "scars", "threads", "dreams"],
	["time", "night", "year", "life", "hour", "past", "end", "start"],
	["name", "voice", "face", "smile", "laugh", "touch", "kiss", "word"],
	["song", "tune", "hymn", "beat", "note", "line", "chord", "sound", "noise"],
	["letter", "polaroid", "sweater", "jacket", "coffee", "pocket", "pillow", "blanket"],
	["coffee", "whiskey", "static", "velvet", "copper", "paper", "silver", "amber"],
	["coat", "sleeve", "shirt", "shoe", "key", "ring", "clock", "phone", "page", "frame"],
	# Adjectives & moods
	["quiet", "silent", "hollow", "gentle", "distant", "velvet", "silver", "heavy", "empty", "faded"],
	["soft", "low", "slow", "dim", "pale", "still", "cold", "warm", "thin", "bare", "clear"],
	["dark", "black", "grey", "blue", "red", "white", "gold", "bright", "deep", "wide"],
	["cold", "cool", "chill", "bleak", "raw", "sharp", "wet", "damp", "grey", "bare"],
	["warm", "gold", "bright", "sweet", "soft", "kind", "safe", "close", "clean", "clear"],
	["broken", "frozen", "open", "faded", "hollow", "borrowed", "crooked", "tangled", "lonely"],
	["lost", "gone", "done", "left", "torn", "worn", "numb", "loose", "free", "wild"],
	["late", "long", "fast", "far", "high", "deep", "old", "new", "true", "real", "strange"],
	["heavy", "empty", "steady", "dizzy", "blurry", "misty", "dusty", "rusty", "paper"],
	["silver", "golden", "amber", "velvet", "copper", "paper", "neon", "glassy", "liquid"],
	# Adverbs & connectors
	["slowly", "softly", "quietly", "barely", "gently", "faintly", "nearly", "almost"],
	["across", "through", "over", "along", "behind", "beneath", "around", "against", "inside", "outside"],
	["while", "as", "when", "where", "until", "before", "though", "since"],
	["maybe", "almost", "barely", "never", "always", "hardly", "nearly", "only", "still"],
	["down", "out", "back", "on", "by", "through", "away", "past", "near", "here", "there"],
]

var _phonetics: PhoneticsEngine
var _word_to_cluster_indices: Dictionary = {}


func _init(phonetics: PhoneticsEngine) -> void:
	_phonetics = phonetics
	for ci in range(CLUSTERS.size()):
		var cl: Array = CLUSTERS[ci]
		for w in cl:
			var lw: String = String(w).to_lower()
			if not _word_to_cluster_indices.has(lw):
				_word_to_cluster_indices[lw] = []
			(_word_to_cluster_indices[lw] as Array).append(ci)


func get_word_swaps(
	raw_word: String,
	is_end_word: bool,
	rhyme_partner_word: String,
	tray_items: Array[String],
	rhyme_scheme: String = "AABB",
	nudge: String = "",
	limit: int = 10
) -> Array[Dictionary]:
	## Returns rhythmic synonym / imagery swaps (or rhyme-preserving swaps for end-words),
	## prioritized by syllable & stress match so flipping words keeps the line's bounce!
	var results: Array[Dictionary] = []
	var cw: String = _phonetics.clean_word(raw_word)
	if cw.is_empty():
		return results

	var orig_info: Dictionary = _phonetics.analyze_word(cw)
	var orig_syl: int = int(orig_info["syl"])
	var orig_pos: String = String(orig_info["pos"])
	var mood_w: Dictionary = _phonetics.infer_mood_weights(tray_items, nudge)
	var seen: Dictionary = {cw: true}

	# Case 1: End-word on a rhyming line -> preserve rhyme with partner line!
	if is_end_word and not _phonetics.clean_word(rhyme_partner_word).is_empty():
		var skip_words: Array[String] = [cw]
		var rhymes: Array[Dictionary] = _phonetics.get_rhyme_anchors(
			rhyme_partner_word, tray_items, rhyme_scheme, skip_words, nudge, limit + 4, 0
		)
		for r in rhymes:
			var rw: String = String(r["word"])
			if seen.has(rw):
				continue
			seen[rw] = true
			var r_syl: int = int(r["syl"])
			var syl_diff: int = absi(r_syl - orig_syl)
			results.append({
				"word": _match_casing(raw_word, rw),
				"clean": rw,
				"syl": r_syl,
				"dots": String(r["dots"]),
				"tag": String(r["kind"]),
				"score": float(r["score"]) - float(syl_diff) * 0.85,
				"meter_fit": syl_diff == 0,
			})
		results.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))
		if results.size() > limit:
			results.resize(limit)
		return results

	# Case 2: Interior word (or unrhymed end-word) -> curated rhythmic synonyms + imagery swaps!
	if _word_to_cluster_indices.has(cw):
		for ci in _word_to_cluster_indices[cw]:
			var cl: Array = CLUSTERS[int(ci)]
			for cand in cl:
				var sw: String = String(cand).to_lower()
				if seen.has(sw):
					continue
				seen[sw] = true
				var info: Dictionary = _phonetics.analyze_word(sw)
				var syl_diff: int = absi(int(info["syl"]) - orig_syl)
				var sc: float = 3.0 - float(syl_diff) * 1.15
				if String(info["st"]) == String(orig_info["st"]):
					sc += 0.75
				for m in info.get("moods", []):
					sc += float(mood_w.get(m, 0.0)) * 0.25
				if nudge == "vivid" or nudge == "weirder":
					if bool(info.get("vivid", false)):
						sc += 0.55
				if nudge == "shorter" and int(info["syl"]) < orig_syl:
					sc += 0.65
				results.append({
					"word": _match_casing(raw_word, sw),
					"clean": sw,
					"syl": int(info["syl"]),
					"dots": PhoneticsEngine.stress_to_dots(String(info["st"])),
					"tag": "same beat" if syl_diff == 0 else ("%d syl" % int(info["syl"])),
					"score": sc,
					"meter_fit": syl_diff == 0,
				})

	# Backfill with mood-aligned same-POS + same-syllable words from lexicon (and slant rhymes!)
	if results.size() < limit:
		for lw in _phonetics.lexicon.keys():
			if seen.has(lw):
				continue
			var l_info: Dictionary = _phonetics.lexicon[lw]
			var same_pos: bool = String(l_info["pos"]) == orig_pos
			var syl_diff: int = absi(int(l_info["syl"]) - orig_syl)
			var r_chk: Dictionary = _phonetics.evaluate_rhyme_pair(cw, lw)
			var is_slant: bool = float(r_chk["score"]) >= 0.72
			if not same_pos and not is_slant:
				continue
			if syl_diff > 1:
				continue
			var m_sc: float = 0.0
			for m in l_info["moods"]:
				m_sc += float(mood_w.get(m, 0.0))
			if m_sc < 0.8 and not is_slant:
				continue
			seen[lw] = true
			var sc2: float = 1.1 + minf(m_sc, 3.0) * 0.35 - float(syl_diff) * 0.75 + (0.65 if is_slant else 0.0)
			results.append({
				"word": _match_casing(raw_word, lw),
				"clean": lw,
				"syl": int(l_info["syl"]),
				"dots": PhoneticsEngine.stress_to_dots(String(l_info["st"])),
				"tag": "slant" if is_slant else ("same beat" if syl_diff == 0 else "mood"),
				"score": sc2,
				"meter_fit": syl_diff == 0,
			})

	results.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))
	if results.size() > limit:
		results.resize(limit)
	return results


static func _match_casing(orig_raw: String, replacement: String) -> String:
	if orig_raw.is_empty() or replacement.is_empty():
		return replacement
	# Preserve leading/trailing punctuation and initial capitalization
	var lead := ""
	var trail := ""
	var i: int = 0
	while i < orig_raw.length():
		var c: String = orig_raw.substr(i, 1)
		if (c >= "a" and c <= "z") or (c >= "A" and c <= "Z"):
			break
		lead += c
		i += 1
	var j: int = orig_raw.length() - 1
	while j >= i:
		var c2: String = orig_raw.substr(j, 1)
		if (c2 >= "a" and c2 <= "z") or (c2 >= "A" and c2 <= "Z") or c2 == "'":
			break
		trail = c2 + trail
		j -= 1
	var core_orig: String = orig_raw.substr(i, maxi(0, j - i + 1))
	var out: String = replacement
	if not core_orig.is_empty():
		var first: String = core_orig.substr(0, 1)
		if first >= "A" and first <= "Z":
			out = out.substr(0, 1).to_upper() + out.substr(1)
	return lead + out + trail
