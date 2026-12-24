class_name SongState
extends RefCounted
## Full Song Document Model, Rhyme-Scheme Partner Resolver, Undo/Redo Stack & JSON Library Persistence.

const LIBRARY_PATH := "user://spark_lyrics_library.json"

const RHYME_SCHEMES := [
	{"id": "AABB", "label": "AABB", "desc": "Couplets (Line 1↔2, Line 3↔4)"},
	{"id": "ABAB", "label": "ABAB", "desc": "Alternating (Line 1↔3, Line 2↔4)"},
	{"id": "SLANT", "label": "Loose Slant", "desc": "Modern indie slant & assonance flow"},
	{"id": "FREE", "label": "Free Verse", "desc": "Open mood-guided lines without forced rhyme"},
]

const VIBE_PRESETS := [
	{
		"id": "late_night_rain",
		"label": "Late Night Rain",
		"title": "Headlights on the Glass",
		"tray": ["late night", "rain", "quiet", "letting go"],
		"scheme": "AABB",
		"starter_line": "Watching streetlights blur across the glass",
	},
	{
		"id": "open_highway",
		"label": "Open Highway",
		"title": "Exit Past Midnight",
		"tray": ["highway", "headlights", "freedom", "far"],
		"scheme": "ABAB",
		"starter_line": "Silver headlights wash the empty road",
	},
	{
		"id": "quiet_heartbreak",
		"label": "Still Letting Go",
		"title": "Folded by the Door",
		"tray": ["memory", "heartbreak", "quiet", "goodbye"],
		"scheme": "SLANT",
		"starter_line": "Left your jacket folded by the door",
	},
	{
		"id": "neon_midnight",
		"label": "Neon Midnight",
		"title": "Static & Velvet",
		"tray": ["city", "neon", "midnight", "spark"],
		"scheme": "AABB",
		"starter_line": "Neon puddles burning in the dark",
	},
	{
		"id": "salt_tide",
		"label": "Salt & Tide",
		"title": "Low Tide Horizon",
		"tray": ["ocean", "tide", "blue", "hope"],
		"scheme": "ABAB",
		"starter_line": "Cold salt wind is pulling at the tide",
	},
]

const SECTION_NAMES := ["Verse 1", "Pre-Chorus", "Chorus", "Verse 2", "Bridge", "Outro"]

var song_title: String = "Untitled Spark"
var mood_tray: Array[String] = ["late night", "rain", "quiet", "letting go"]
var rhyme_scheme: String = "AABB"
var active_section: String = "Verse 1"

# Each line dict:
# {
#   "chunks": Array[String] (size 3),
#   "locks": Array[bool] (size 3),
#   "text": String,
#   "anchor": String,
#   "frame": String,
#   "flavor": String,
#   "section": String,
# }
var lines: Array[Dictionary] = []

var _undo_stack: Array[String] = []
var _redo_stack: Array[String] = []


func snapshot_for_undo() -> void:
	_undo_stack.append(JSON.stringify(to_dict()))
	if _undo_stack.size() > 40:
		_undo_stack.remove_at(0)
	_redo_stack.clear()


func can_undo() -> bool:
	return not _undo_stack.is_empty()


func can_redo() -> bool:
	return not _redo_stack.is_empty()


func undo() -> bool:
	if _undo_stack.is_empty():
		return false
	_redo_stack.append(JSON.stringify(to_dict()))
	var prev_json: String = _undo_stack.pop_back()
	var parsed: Variant = JSON.parse_string(prev_json)
	if parsed is Dictionary:
		from_dict(parsed as Dictionary)
		return true
	return false


func redo() -> bool:
	if _redo_stack.is_empty():
		return false
	_undo_stack.append(JSON.stringify(to_dict()))
	var next_json: String = _redo_stack.pop_back()
	var parsed: Variant = JSON.parse_string(next_json)
	if parsed is Dictionary:
		from_dict(parsed as Dictionary)
		return true
	return false


func add_mood_word(raw: String) -> bool:
	var clean: String = raw.strip_edges().to_lower()
	if clean.is_empty() or mood_tray.size() >= 8:
		return false
	for existing in mood_tray:
		if existing.to_lower() == clean:
			return false
	snapshot_for_undo()
	mood_tray.append(clean)
	return true


func remove_mood_word(idx: int) -> void:
	if idx < 0 or idx >= mood_tray.size():
		return
	snapshot_for_undo()
	mood_tray.remove_at(idx)


func add_line(chunks: Array[String], locks: Array[bool], frame: String, flavor: String, phonetics: PhoneticsEngine) -> int:
	snapshot_for_undo()
	var clean_chunks: Array[String] = _normalize_chunks(chunks)
	var clean_locks: Array[bool] = _normalize_locks(locks)
	var full_text: String = LyricComposer._join_chunks(clean_chunks)
	var anchor: String = phonetics.extract_last_word(full_text)
	lines.append({
		"chunks": clean_chunks,
		"locks": clean_locks,
		"text": full_text,
		"anchor": anchor,
		"frame": frame,
		"flavor": flavor,
		"section": active_section,
	})
	return lines.size() - 1


func update_line(idx: int, chunks: Array[String], locks: Array[bool], frame: String, flavor: String, phonetics: PhoneticsEngine) -> void:
	if idx < 0 or idx >= lines.size():
		return
	snapshot_for_undo()
	var clean_chunks: Array[String] = _normalize_chunks(chunks)
	var clean_locks: Array[bool] = _normalize_locks(locks)
	var full_text: String = LyricComposer._join_chunks(clean_chunks)
	var anchor: String = phonetics.extract_last_word(full_text)
	lines[idx]["chunks"] = clean_chunks
	lines[idx]["locks"] = clean_locks
	lines[idx]["text"] = full_text
	lines[idx]["anchor"] = anchor
	lines[idx]["frame"] = frame
	lines[idx]["flavor"] = flavor


func delete_line(idx: int) -> void:
	if idx < 0 or idx >= lines.size():
		return
	snapshot_for_undo()
	lines.remove_at(idx)


func move_line(idx: int, delta_dir: int) -> int:
	var dst: int = idx + delta_dir
	if idx < 0 or idx >= lines.size() or dst < 0 or dst >= lines.size():
		return idx
	snapshot_for_undo()
	var tmp: Dictionary = lines[idx]
	lines[idx] = lines[dst]
	lines[dst] = tmp
	return dst


func get_all_line_texts() -> Array[String]:
	var out: Array[String] = []
	for l in lines:
		out.append(String(l["text"]))
	return out


func get_used_end_words() -> Array[String]:
	var out: Array[String] = []
	for l in lines:
		var a: String = String(l.get("anchor", ""))
		if not a.is_empty():
			out.append(a)
	return out


# =============================================================================
# RHYME SCHEME & PARTNER RESOLVER (AABB / ABAB / SLANT / FREE)
# =============================================================================
func get_rhyme_badge_for_line(line_idx: int) -> String:
	## Returns the stanza rhyme group letter ("A", "B", "·") for any line index within its section.
	if rhyme_scheme == "FREE":
		return "·"
	var sec_pos: int = _get_index_within_section(line_idx)
	var slot: int = sec_pos % 4
	match rhyme_scheme:
		"ABAB":
			return "A" if (slot == 0 or slot == 2) else "B"
		_:
			# AABB and SLANT default to couplet pairing (A A B B)
			return "A" if (slot == 0 or slot == 1) else "B"


func get_rhyme_partner_info(target_line_idx: int, phonetics: PhoneticsEngine) -> Dictionary:
	## Determines which earlier line the current slot (editing target_line_idx or appending at lines.size())
	## should rhyme with and match meter against!
	var sec_name: String = active_section
	if target_line_idx >= 0 and target_line_idx < lines.size():
		sec_name = String(lines[target_line_idx]["section"])

	# Collect indices of lines in this same section
	var sec_indices: Array[int] = []
	for i in range(lines.size()):
		if String(lines[i]["section"]) == sec_name:
			sec_indices.append(i)

	var pos_in_sec: int = sec_indices.size()
	if target_line_idx >= 0 and target_line_idx < lines.size():
		pos_in_sec = sec_indices.find(target_line_idx)
		if pos_in_sec < 0:
			pos_in_sec = sec_indices.size()

	var partner_idx: int = -1
	var badge: String = "·"
	var slot: int = pos_in_sec % 4
	var stanza_start: int = pos_in_sec - slot

	if rhyme_scheme == "FREE":
		badge = "·"
	elif rhyme_scheme == "ABAB":
		badge = "A" if (slot == 0 or slot == 2) else "B"
		if slot == 2 and stanza_start < sec_indices.size():
			partner_idx = sec_indices[stanza_start]
		elif slot == 3 and stanza_start + 1 < sec_indices.size():
			partner_idx = sec_indices[stanza_start + 1]
	else:
		# AABB and SLANT
		badge = "A" if (slot == 0 or slot == 1) else "B"
		if slot == 1 and stanza_start < sec_indices.size():
			partner_idx = sec_indices[stanza_start]
		elif slot == 3 and stanza_start + 2 < sec_indices.size():
			partner_idx = sec_indices[stanza_start + 2]

	# Meter reference: prefer the rhyme partner, else the immediately preceding line!
	var meter_ref_idx: int = partner_idx
	if meter_ref_idx < 0 and pos_in_sec > 0 and pos_in_sec - 1 < sec_indices.size():
		meter_ref_idx = sec_indices[pos_in_sec - 1]
	elif meter_ref_idx < 0 and not lines.is_empty():
		meter_ref_idx = lines.size() - 1

	var target_syl: int = 9
	var target_beats: int = 4
	var ref_dots: String = "· ● · ● · ● · ●"
	if meter_ref_idx >= 0 and meter_ref_idx < lines.size():
		var m_info: Dictionary = phonetics.analyze_line_meter(String(lines[meter_ref_idx]["text"]))
		target_syl = maxi(5, int(m_info["syllables"]))
		target_beats = maxi(2, int(m_info["beats"]))
		ref_dots = String(m_info["dots"])

	var partner_word: String = ""
	var partner_text: String = ""
	if partner_idx >= 0 and partner_idx < lines.size():
		partner_text = String(lines[partner_idx]["text"])
		partner_word = phonetics.extract_last_word(partner_text)

	return {
		"badge": badge,
		"partner_idx": partner_idx,
		"partner_word": partner_word,
		"partner_text": partner_text,
		"needs_rhyme": not partner_word.is_empty(),
		"target_syl": target_syl,
		"target_beats": target_beats,
		"ref_dots": ref_dots,
		"section": sec_name,
	}


func _get_index_within_section(line_idx: int) -> int:
	if line_idx < 0 or line_idx >= lines.size():
		return 0
	var sec: String = String(lines[line_idx]["section"])
	var count: int = 0
	for i in range(line_idx):
		if String(lines[i]["section"]) == sec:
			count += 1
	return count


# =============================================================================
# EXPORT, SERIALIZATION & MULTI-SONG LIBRARY
# =============================================================================
func export_plain_text() -> String:
	var out := PackedStringArray()
	out.append(song_title)
	if not mood_tray.is_empty():
		out.append("Spark: " + " · ".join(PackedStringArray(mood_tray)) + " (" + rhyme_scheme + ")")
	out.append("")
	var last_sec: String = ""
	for l in lines:
		var sec: String = String(l.get("section", "Verse 1"))
		if sec != last_sec:
			if not last_sec.is_empty():
				out.append("")
			out.append("[%s]" % sec)
			last_sec = sec
		out.append(String(l["text"]))
	return "\n".join(out)


func to_dict() -> Dictionary:
	return {
		"title": song_title,
		"mood_tray": mood_tray.duplicate(),
		"rhyme_scheme": rhyme_scheme,
		"active_section": active_section,
		"lines": lines.duplicate(true),
		"updated_unix": int(Time.get_unix_time_from_system()),
	}


func from_dict(d: Dictionary) -> void:
	song_title = String(d.get("title", "Untitled Spark"))
	mood_tray.clear()
	for m in d.get("mood_tray", []):
		mood_tray.append(String(m))
	rhyme_scheme = String(d.get("rhyme_scheme", "AABB"))
	active_section = String(d.get("active_section", "Verse 1"))
	lines.clear()
	for raw_l in d.get("lines", []):
		if raw_l is Dictionary:
			var ld: Dictionary = raw_l as Dictionary
			var ch: Array[String] = []
			for c in ld.get("chunks", ["", "", ""]):
				ch.append(String(c))
			var lk: Array[bool] = []
			for b in ld.get("locks", [false, false, false]):
				lk.append(bool(b))
			lines.append({
				"chunks": _normalize_chunks(ch),
				"locks": _normalize_locks(lk),
				"text": String(ld.get("text", "")),
				"anchor": String(ld.get("anchor", "")),
				"frame": String(ld.get("frame", "custom")),
				"flavor": String(ld.get("flavor", "literal")),
				"section": String(ld.get("section", "Verse 1")),
			})


static func load_library() -> Array[Dictionary]:
	var lib: Array[Dictionary] = []
	if not FileAccess.file_exists(LIBRARY_PATH):
		return lib
	var f: FileAccess = FileAccess.open(LIBRARY_PATH, FileAccess.READ)
	if f == null:
		return lib
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Array:
		for item in parsed:
			if item is Dictionary:
				lib.append(item as Dictionary)
	return lib


func save_to_library() -> int:
	var lib: Array[Dictionary] = load_library()
	var entry: Dictionary = to_dict()
	var replaced: bool = false
	for i in range(lib.size()):
		if String(lib[i].get("title", "")).to_lower() == song_title.to_lower():
			lib[i] = entry
			replaced = true
			break
	if not replaced:
		lib.push_front(entry)
	var f: FileAccess = FileAccess.open(LIBRARY_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(lib, "\t"))
		f.close()
	return lib.size()


static func delete_from_library(title_to_del: String) -> void:
	var lib: Array[Dictionary] = load_library()
	var kept: Array[Dictionary] = []
	for item in lib:
		if String(item.get("title", "")).to_lower() != title_to_del.to_lower():
			kept.append(item)
	var f: FileAccess = FileAccess.open(LIBRARY_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(kept, "\t"))
		f.close()


static func _normalize_chunks(arr: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for i in range(3):
		out.append(arr[i] if i < arr.size() else "")
	return out


static func _normalize_locks(arr: Array[bool]) -> Array[bool]:
	var out: Array[bool] = []
	for i in range(3):
		out.append(arr[i] if i < arr.size() else false)
	return out
