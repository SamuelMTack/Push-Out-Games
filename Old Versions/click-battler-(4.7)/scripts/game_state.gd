extends Node
## Global Autoload for Click Battler.
## Manages persistent settings (including Foreground Hero Opacity!), Difficulty presets,
## the 8-Villain Roster & live custom enemy image overrides, high scores, and run progression.

signal settings_changed
signal enemies_updated
signal stats_changed

const SAVE_PATH := "user://click_battler_save.json"
const PACK_PATH := "res://config/battler_pack.tres"

enum Difficulty {
	APPRENTICE = 0,
	DUELIST = 1,
	GRANDMASTER = 2,
}

enum FrameMode {
	CUTOUT = 0,
	ARENA_CARD = 1,
	EMBLEM = 2,
	FIT_FULL = 3,
}

const DIFFICULTY_NAMES: Array[String] = ["Apprentice", "Duelist", "Grandmaster"]

# Settings
var difficulty: int = Difficulty.DUELIST
var hero_opacity: float = 0.48          # Slight foreground opacity so Villain is clearly visible!
var sound_enabled: bool = true
var sfx_volume: float = 0.85
var screen_shake_enabled: bool = true
var hit_stop_enabled: bool = true
var show_timing_ms: bool = true
var pinned_villain_index: int = -1      # -1 = Random Villain each round, 0..7 = always fight that Villain

# Persistent Lifetime Stats
var best_score: int = 0
var best_wave: int = 0
var best_combo: int = 0
var total_kos: int = 0
var total_perfects: int = 0
var total_counters: int = 0

# Villain Roster & Custom Image Overrides
var _villains: Array[VillainData] = []
var _overrides: Dictionary = {}         # String(slot_idx) -> Dictionary
var _tex_cache: Dictionary = {}         # int(slot_idx) -> Texture2D
var _random_deck: Array[int] = []
var _last_villain_index: int = -1


func _ready() -> void:
	_load_villain_pack()
	load_save()


func _load_villain_pack() -> void:
	_villains.clear()
	if ResourceLoader.exists(PACK_PATH):
		var res: Resource = ResourceLoader.load(PACK_PATH)
		if res is BattlerPackConfig:
			var cfg := res as BattlerPackConfig
			for v in cfg.villains:
				if v != null:
					_villains.append(v)
	if _villains.is_empty():
		_build_fallback_roster()


func _build_fallback_roster() -> void:
	var specs: Array[Dictionary] = [
		{"id": "villain_01", "name": "Kurogane Ronin", "title": "Cyber-Oni Blademaster", "desc": "Balanced crimson plasma combos & crisp parry duels.", "c1": "#FF3B5C", "c2": "#FF913D", "t1": "#250A18", "t2": "#090B18", "hp": 240.0, "dmg": 14.0, "tempo": 1.00, "blk": 0.40, "flurry": 2, "boss": false},
		{"id": "villain_02", "name": "Vespera", "title": "The Hex Queen", "desc": "Arcane trickster weaving offset spells & quick riposte traps.", "c1": "#C35CFF", "c2": "#FF52D9", "t1": "#1E092C", "t2": "#090819", "hp": 250.0, "dmg": 15.0, "tempo": 1.06, "blk": 0.44, "flurry": 2, "boss": false},
		{"id": "villain_03", "name": "Ironjaw Crusher", "title": "Obsidian Forge Juggernaut", "desc": "Heavy armor & crushing hammer blows — parry to shatter his guard!", "c1": "#FF7D29", "c2": "#FFD142", "t1": "#291008", "t2": "#0C0A10", "hp": 310.0, "dmg": 20.0, "tempo": 0.94, "blk": 0.48, "flurry": 2, "boss": false},
		{"id": "villain_04", "name": "Volt Viper", "title": "Neon Shadow Assassin", "desc": "Lightning-fast Osu! dagger streams & rapid multi-hit flurries.", "c1": "#30E6FF", "c2": "#6D8CFF", "t1": "#061D2A", "t2": "#070A19", "hp": 230.0, "dmg": 14.0, "tempo": 1.15, "blk": 0.42, "flurry": 3, "boss": false},
		{"id": "villain_05", "name": "Lord Dreadbone", "title": "Soulflame Lich Warlord", "desc": "Relentless emerald scythe barrages that reward fearless counters.", "c1": "#3EF295", "c2": "#91FFC9", "t1": "#062018", "t2": "#070B16", "hp": 285.0, "dmg": 17.0, "tempo": 1.08, "blk": 0.46, "flurry": 3, "boss": false},
		{"id": "villain_06", "name": "Pyroclast Titan", "title": "Magma Sovereign", "desc": "BOSS — Eruptive magma gauntlets & devastating triple-block gauntlets.", "c1": "#FF5724", "c2": "#FFC738", "t1": "#300C06", "t2": "#0E070D", "hp": 350.0, "dmg": 21.0, "tempo": 1.05, "blk": 0.50, "flurry": 3, "boss": true},
		{"id": "villain_07", "name": "Frostbite Valkyrie", "title": "Glacier Wing Champion", "desc": "Razor-crisp crystalline halberd cadence with swift tempo bursts.", "c1": "#69CEFF", "c2": "#C9F0FF", "t1": "#0A192F", "t2": "#060A1B", "hp": 290.0, "dmg": 16.0, "tempo": 1.12, "blk": 0.45, "flurry": 3, "boss": false},
		{"id": "villain_08", "name": "Eclipse Overlord", "title": "Emperor of the Astral Void", "desc": "FINAL BOSS — Celestial greatsword storms & golden counter showdowns.", "c1": "#FFD14D", "c2": "#B87AFF", "t1": "#1E0E2C", "t2": "#080713", "hp": 385.0, "dmg": 22.0, "tempo": 1.16, "blk": 0.52, "flurry": 4, "boss": true},
	]
	for i in range(specs.size()):
		var s: Dictionary = specs[i]
		var vd := VillainData.new()
		vd.villain_id = String(s["id"])
		vd.villain_name = String(s["name"])
		vd.villain_title = String(s["title"])
		vd.archetype_desc = String(s["desc"])
		vd.default_image_path = "res://assets/enemies/villain_%02d.png" % (i + 1)
		vd.primary_color = Color(String(s["c1"]))
		vd.secondary_color = Color(String(s["c2"]))
		vd.arena_tint_top = Color(String(s["t1"]))
		vd.arena_tint_bottom = Color(String(s["t2"]))
		vd.base_hp = float(s["hp"])
		vd.attack_damage = float(s["dmg"])
		vd.tempo_mult = float(s["tempo"])
		vd.block_ratio = float(s["blk"])
		vd.max_flurry_hits = int(s["flurry"])
		vd.is_boss = bool(s["boss"])
		_villains.append(vd)


func get_villain_count() -> int:
	return _villains.size()


func get_villain_data(slot_index: int) -> VillainData:
	if _villains.is_empty():
		_build_fallback_roster()
	var idx: int = clampi(slot_index, 0, _villains.size() - 1)
	return _villains[idx]


func get_villain_override(slot_index: int) -> Dictionary:
	var key: String = str(slot_index)
	if _overrides.has(key) and _overrides[key] is Dictionary:
		return (_overrides[key] as Dictionary).duplicate(true)
	return {}


func is_villain_customized(slot_index: int) -> bool:
	var ov: Dictionary = get_villain_override(slot_index)
	if not String(ov.get("image_path", "")).is_empty():
		return true
	if not String(ov.get("custom_name", "")).strip_edges().is_empty():
		return true
	if not String(ov.get("custom_title", "")).strip_edges().is_empty():
		return true
	return false


func get_effective_villain_name(slot_index: int) -> String:
	var ov: Dictionary = get_villain_override(slot_index)
	var custom_n: String = String(ov.get("custom_name", "")).strip_edges()
	if not custom_n.is_empty():
		return custom_n
	return get_villain_data(slot_index).villain_name


func get_effective_villain_title(slot_index: int) -> String:
	var ov: Dictionary = get_villain_override(slot_index)
	var custom_t: String = String(ov.get("custom_title", "")).strip_edges()
	if not custom_t.is_empty():
		return custom_t
	return get_villain_data(slot_index).villain_title


func get_villain_frame_mode(slot_index: int) -> int:
	var ov: Dictionary = get_villain_override(slot_index)
	return clampi(int(ov.get("frame_mode", FrameMode.CUTOUT)), 0, 3)


func get_villain_scale(slot_index: int) -> float:
	var ov: Dictionary = get_villain_override(slot_index)
	return clampf(float(ov.get("scale", 1.0)), 0.55, 1.50)


func get_villain_y_offset(slot_index: int) -> float:
	var ov: Dictionary = get_villain_override(slot_index)
	return clampf(float(ov.get("y_offset", 0.0)), -120.0, 120.0)


func get_villain_flip_h(slot_index: int) -> bool:
	var ov: Dictionary = get_villain_override(slot_index)
	return bool(ov.get("flip_h", false))


func get_villain_remove_bg(slot_index: int) -> bool:
	var ov: Dictionary = get_villain_override(slot_index)
	return bool(ov.get("remove_bg", false))


func get_villain_bg_tolerance(slot_index: int) -> float:
	var ov: Dictionary = get_villain_override(slot_index)
	return clampf(float(ov.get("bg_tolerance", 0.22)), 0.05, 0.55)


func get_villain_texture(slot_index: int) -> Texture2D:
	var idx: int = clampi(slot_index, 0, maxi(0, _villains.size() - 1))
	if _tex_cache.has(idx) and _tex_cache[idx] != null:
		return _tex_cache[idx] as Texture2D

	var vd: VillainData = get_villain_data(idx)
	var ov: Dictionary = get_villain_override(idx)
	var custom_path: String = String(ov.get("image_path", ""))
	if not custom_path.is_empty() and not FileAccess.file_exists(custom_path):
		custom_path = ""
	var remove_bg: bool = bool(ov.get("remove_bg", false))
	var bg_tol: float = float(ov.get("bg_tolerance", 0.22))

	var tex: Texture2D = null
	if custom_path.is_empty() and not remove_bg and vd.villain_texture != null:
		tex = vd.villain_texture
	else:
		tex = ImageUploadUtil.build_villain_texture(
			custom_path,
			vd.default_image_path,
			vd.villain_texture,
			remove_bg,
			bg_tol,
			vd.primary_color,
			vd.secondary_color
		)
	if tex != null:
		_tex_cache[idx] = tex
	return tex


func set_villain_override(slot_index: int, patch: Dictionary) -> void:
	var idx: int = clampi(slot_index, 0, get_villain_count() - 1)
	var key: String = str(idx)
	var cur: Dictionary = get_villain_override(idx)
	for k in patch.keys():
		cur[k] = patch[k]
	_overrides[key] = cur
	_tex_cache.erase(idx)
	save_game()
	enemies_updated.emit()


func apply_image_to_all_villains(
	source_image_path: String,
	frame_mode: int,
	remove_bg: bool,
	bg_tolerance: float,
	scale_val: float,
	orig_label: String = ""
) -> bool:
	var src_img: Image = ImageUploadUtil.load_image_from_path(source_image_path)
	if src_img == null or src_img.is_empty():
		return false
	for i in range(get_villain_count()):
		var saved: String = ImageUploadUtil.save_uploaded_enemy_from_image(i, src_img)
		if saved.is_empty():
			continue
		var cur: Dictionary = get_villain_override(i)
		cur["image_path"] = saved
		cur["orig_name"] = orig_label
		cur["frame_mode"] = frame_mode
		cur["remove_bg"] = remove_bg
		cur["bg_tolerance"] = bg_tolerance
		cur["scale"] = scale_val
		_overrides[str(i)] = cur
		_tex_cache.erase(i)
	save_game()
	enemies_updated.emit()
	return true


func reset_villain_override(slot_index: int) -> void:
	var idx: int = clampi(slot_index, 0, get_villain_count() - 1)
	ImageUploadUtil.delete_custom_enemy_file(idx)
	_overrides.erase(str(idx))
	_tex_cache.erase(idx)
	save_game()
	enemies_updated.emit()


func reset_all_villain_overrides() -> void:
	for i in range(get_villain_count()):
		ImageUploadUtil.delete_custom_enemy_file(i)
	_overrides.clear()
	_tex_cache.clear()
	save_game()
	enemies_updated.emit()


func pick_next_villain_index(wave_num: int = 1) -> int:
	var count: int = get_villain_count()
	if count <= 0:
		return 0
	if pinned_villain_index >= 0 and pinned_villain_index < count:
		_last_villain_index = pinned_villain_index
		return pinned_villain_index

	# Every 4th wave guarantees a Boss if available!
	if wave_num >= 4 and wave_num % 4 == 0:
		var bosses: Array[int] = []
		for i in range(count):
			if _villains[i].is_boss and i != _last_villain_index:
				bosses.append(i)
		if not bosses.is_empty():
			var chosen_b: int = bosses[randi() % bosses.size()]
			_last_villain_index = chosen_b
			return chosen_b

	if _random_deck.is_empty():
		for i in range(count):
			_random_deck.append(i)
		_random_deck.shuffle()
		# Avoid back-to-back repeat across reshuffle
		if _random_deck.size() > 1 and _random_deck[0] == _last_villain_index:
			var tmp: int = _random_deck[0]
			_random_deck[0] = _random_deck[_random_deck.size() - 1]
			_random_deck[_random_deck.size() - 1] = tmp

	var picked: int = _random_deck.pop_front()
	_last_villain_index = picked
	return picked


func get_difficulty_profile() -> Dictionary:
	match difficulty:
		Difficulty.APPRENTICE:
			return {
				"name": "Apprentice",
				"approach_base": 1.32,
				"perfect_window": 0.120,
				"great_window": 0.230,
				"ok_window": 0.340,
				"spawn_gap_mult": 1.18,
				"enemy_dmg_mult": 0.72,
				"enemy_hp_mult": 0.85,
				"score_mult": 0.85,
			}
		Difficulty.GRANDMASTER:
			return {
				"name": "Grandmaster",
				"approach_base": 0.84,
				"perfect_window": 0.080,
				"great_window": 0.155,
				"ok_window": 0.235,
				"spawn_gap_mult": 0.82,
				"enemy_dmg_mult": 1.32,
				"enemy_hp_mult": 1.20,
				"score_mult": 1.45,
			}
		_:
			return {
				"name": "Duelist",
				"approach_base": 1.06,
				"perfect_window": 0.098,
				"great_window": 0.190,
				"ok_window": 0.285,
				"spawn_gap_mult": 1.00,
				"enemy_dmg_mult": 1.00,
				"enemy_hp_mult": 1.00,
				"score_mult": 1.00,
			}


func set_hero_opacity(val: float) -> void:
	hero_opacity = clampf(val, 0.15, 0.95)
	save_game()
	settings_changed.emit()


func set_difficulty(diff: int) -> void:
	difficulty = clampi(diff, 0, 2)
	save_game()
	settings_changed.emit()


func set_pinned_villain(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= get_villain_count():
		pinned_villain_index = -1
	else:
		pinned_villain_index = slot_idx
	save_game()
	settings_changed.emit()


func record_run_stats(score: int, wave: int, max_combo: int, kos_gained: int, perfects_gained: int, counters_gained: int) -> void:
	if score > best_score:
		best_score = score
	if wave > best_wave:
		best_wave = wave
	if max_combo > best_combo:
		best_combo = max_combo
	total_kos += maxi(0, kos_gained)
	total_perfects += maxi(0, perfects_gained)
	total_counters += maxi(0, counters_gained)
	save_game()
	stats_changed.emit()


func record_single_ko(score: int, wave: int, max_combo: int) -> void:
	total_kos += 1
	if score > best_score:
		best_score = score
	if wave > best_wave:
		best_wave = wave
	if max_combo > best_combo:
		best_combo = max_combo
	save_game()
	stats_changed.emit()


func save_game() -> void:
	var payload: Dictionary = {
		"version": 1,
		"settings": {
			"difficulty": difficulty,
			"hero_opacity": hero_opacity,
			"sound_enabled": sound_enabled,
			"sfx_volume": sfx_volume,
			"screen_shake_enabled": screen_shake_enabled,
			"hit_stop_enabled": hit_stop_enabled,
			"show_timing_ms": show_timing_ms,
			"pinned_villain_index": pinned_villain_index,
		},
		"stats": {
			"best_score": best_score,
			"best_wave": best_wave,
			"best_combo": best_combo,
			"total_kos": total_kos,
			"total_perfects": total_perfects,
			"total_counters": total_counters,
		},
		"overrides": _overrides,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()


func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var raw: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return
	var d := parsed as Dictionary
	if d.has("settings") and d["settings"] is Dictionary:
		var st := d["settings"] as Dictionary
		difficulty = clampi(int(st.get("difficulty", Difficulty.DUELIST)), 0, 2)
		hero_opacity = clampf(float(st.get("hero_opacity", 0.48)), 0.15, 0.95)
		sound_enabled = bool(st.get("sound_enabled", true))
		sfx_volume = clampf(float(st.get("sfx_volume", 0.85)), 0.0, 1.0)
		screen_shake_enabled = bool(st.get("screen_shake_enabled", true))
		hit_stop_enabled = bool(st.get("hit_stop_enabled", true))
		show_timing_ms = bool(st.get("show_timing_ms", true))
		pinned_villain_index = int(st.get("pinned_villain_index", -1))
	if d.has("stats") and d["stats"] is Dictionary:
		var ss := d["stats"] as Dictionary
		best_score = int(ss.get("best_score", 0))
		best_wave = int(ss.get("best_wave", 0))
		best_combo = int(ss.get("best_combo", 0))
		total_kos = int(ss.get("total_kos", 0))
		total_perfects = int(ss.get("total_perfects", 0))
		total_counters = int(ss.get("total_counters", 0))
	if d.has("overrides") and d["overrides"] is Dictionary:
		_overrides = (d["overrides"] as Dictionary).duplicate(true)
		_tex_cache.clear()
