extends Node
## Global persistent GameState autoload for Toilet Aim Game.
## Manages Piss Points, Skin Tokens, Custom Uploaded Toilet Opacity Skins, Built-in Preset Skins,
## Upgrades, Gameplay Settings, Career Stats, and Toilet Art / Shader helpers.

signal economy_changed
signal skin_changed
signal upgrades_changed
signal settings_changed

const SAVE_PATH := "user://toilet_aim_save.cfg"

const TOKEN_COST_SINGLE := 1000
const TOKEN_COST_PACK5 := 4000
const TOKEN_PACK5_AMOUNT := 5

const DIFFICULTY_NAMES := ["Chill Flow", "Classic Arcade", "Wild Pressure"]
const BLEND_MODE_NAMES := ["Opacity Glaze", "Ceramic Dye", "Vivid Overlay", "Hydro-Dip Full"]
const FIT_MODE_NAMES := ["Cover Shape", "Tile Repeat", "Stretch Fit"]

const PRESET_DEFS := [
	{
		"id": "classic_porcelain",
		"name": "Classic Porcelain",
		"tagline": "Crisp white bathroom ceramic",
		"cost_tokens": 0,
		"default_opacity": 0.0,
		"default_relief": 0.85,
		"default_blend": 0,
		"default_fit": 0,
	},
	{
		"id": "golden_throne",
		"name": "24K Golden Throne",
		"tagline": "Royal brushed gold porcelain glaze",
		"cost_tokens": 1,
		"default_opacity": 0.84,
		"default_relief": 0.82,
		"default_blend": 0,
		"default_fit": 0,
	},
	{
		"id": "galaxy_nebula",
		"name": "Cosmic Nebula",
		"tagline": "Deep space clouds & stardust ceramic",
		"cost_tokens": 1,
		"default_opacity": 0.82,
		"default_relief": 0.78,
		"default_blend": 0,
		"default_fit": 0,
	},
	{
		"id": "retro_checker",
		"name": "Diner Checkerboard",
		"tagline": "1950s mint-and-cream glazed tiles",
		"cost_tokens": 1,
		"default_opacity": 0.80,
		"default_relief": 0.80,
		"default_blend": 0,
		"default_fit": 1,
	},
	{
		"id": "magma_core",
		"name": "Volcanic Magma",
		"tagline": "Cracked obsidian with glowing lava veins",
		"cost_tokens": 1,
		"default_opacity": 0.86,
		"default_relief": 0.74,
		"default_blend": 3,
		"default_fit": 0,
	},
	{
		"id": "cyber_grid",
		"name": "Synthwave Grid",
		"tagline": "Retrowave neon laser sunset wrap",
		"cost_tokens": 1,
		"default_opacity": 0.84,
		"default_relief": 0.75,
		"default_blend": 0,
		"default_fit": 0,
	},
	{
		"id": "royal_marble",
		"name": "Emerald Marble",
		"tagline": "Jade Italian stone with gold veins",
		"cost_tokens": 1,
		"default_opacity": 0.82,
		"default_relief": 0.84,
		"default_blend": 0,
		"default_fit": 0,
	},
]

const UPGRADE_DEFS := [
	{
		"id": "steady_grip",
		"name": "Steady Grip",
		"desc": "Reduces random directional pull strength by 7% per level.",
		"max_level": 5,
		"base_cost": 450,
		"cost_mult": 1.65,
	},
	{
		"id": "hydration_tank",
		"name": "Hydration Tank",
		"desc": "Extends bladder capacity & round duration by +16% per level.",
		"max_level": 5,
		"base_cost": 500,
		"cost_mult": 1.68,
	},
	{
		"id": "golden_multiplier",
		"name": "Golden Stream",
		"desc": "Boosts all proximity & bullseye points earned by +25% per level.",
		"max_level": 5,
		"base_cost": 600,
		"cost_mult": 1.75,
	},
	{
		"id": "focus_breath",
		"name": "Zen Focus Hold",
		"desc": "Strengthens & speeds recharge of Right-Click / Space Steady Focus.",
		"max_level": 5,
		"base_cost": 400,
		"cost_mult": 1.60,
	},
]

# Economy
var points: int = 0
var total_points_earned: int = 0
var skin_tokens: int = 0
var total_tokens_bought: int = 0
var total_skins_uploaded: int = 0

# Skins
var active_skin_id: String = "classic_porcelain"
var unlocked_presets: Dictionary = {"classic_porcelain": true}
var skin_settings: Dictionary = {} # skin_id -> Dictionary(opacity, relief, blend_mode, fit_mode, uv_scale, uv_offset_x, uv_offset_y, cover_inner_bowl)
var custom_skins: Array[Dictionary] = [] # [{id, name, path, source_label, created_at}]

# Upgrades
var upgrade_levels: Dictionary = {
	"steady_grip": 0,
	"hydration_tank": 0,
	"golden_multiplier": 0,
	"focus_breath": 0,
}

# Settings & Mode
var difficulty: int = 1 # 0=Chill, 1=Classic, 2=Wild Pressure
var endless_mode: bool = false
var sound_enabled: bool = true
var sfx_volume: float = 0.85
var mouse_sensitivity: float = 1.0
var show_pull_arrow: bool = true
var show_target_rings: bool = true

# Career Stats
var best_round_score: int = 0
var best_accuracy: float = 0.0
var best_combo: float = 1.0
var rounds_completed: int = 0
var total_flushes: int = 0
var perfect_clean_rounds: int = 0

# Cached textures
var base_porcelain_tex: ImageTexture
var surface_mask_tex: ImageTexture
var _skin_tex_cache: Dictionary = {}
var _toilet_skin_shader: Shader
var _toilet_water_shader: Shader


func _ready() -> void:
	var built: Dictionary = ToiletArtBuilder.build_toilet_textures()
	base_porcelain_tex = built["base_tex"] as ImageTexture
	surface_mask_tex = built["mask_tex"] as ImageTexture
	_toilet_skin_shader = ResourceLoader.load("res://shaders/toilet_skin.gdshader") as Shader
	_toilet_water_shader = ResourceLoader.load("res://shaders/toilet_water.gdshader") as Shader
	_ensure_default_skin_settings()
	load_game()


func get_toilet_skin_shader() -> Shader:
	if _toilet_skin_shader == null:
		_toilet_skin_shader = ResourceLoader.load("res://shaders/toilet_skin.gdshader") as Shader
	return _toilet_skin_shader


func get_toilet_water_shader() -> Shader:
	if _toilet_water_shader == null:
		_toilet_water_shader = ResourceLoader.load("res://shaders/toilet_water.gdshader") as Shader
	return _toilet_water_shader


func _ensure_default_skin_settings() -> void:
	for pdef in PRESET_DEFS:
		var sid: String = String(pdef["id"])
		if not skin_settings.has(sid):
			skin_settings[sid] = {
				"opacity": float(pdef["default_opacity"]),
				"relief": float(pdef["default_relief"]),
				"blend_mode": int(pdef["default_blend"]),
				"fit_mode": int(pdef["default_fit"]),
				"uv_scale": 1.0,
				"uv_offset_x": 0.0,
				"uv_offset_y": 0.0,
				"cover_inner_bowl": true,
			}


# --- Economy API ---

func add_points(amount: int) -> void:
	if amount <= 0:
		return
	points += amount
	total_points_earned += amount
	economy_changed.emit()


func can_buy_token(count: int = 1) -> bool:
	var cost: int = TOKEN_COST_PACK5 if count == TOKEN_PACK5_AMOUNT else TOKEN_COST_SINGLE * count
	return points >= cost


func buy_tokens(count: int = 1) -> bool:
	var cost: int = TOKEN_COST_PACK5 if count == TOKEN_PACK5_AMOUNT else TOKEN_COST_SINGLE * count
	if points < cost:
		return false
	points -= cost
	skin_tokens += count
	total_tokens_bought += count
	save_game()
	economy_changed.emit()
	return true


# --- Skins & Upload API ---

func is_preset_unlocked(skin_id: String) -> bool:
	return bool(unlocked_presets.get(skin_id, false))


func unlock_preset_skin(skin_id: String) -> bool:
	if is_preset_unlocked(skin_id):
		equip_skin(skin_id)
		return true
	var pdef: Dictionary = get_preset_def(skin_id)
	if pdef.is_empty():
		return false
	var cost: int = int(pdef.get("cost_tokens", 1))
	if skin_tokens < cost:
		return false
	skin_tokens -= cost
	unlocked_presets[skin_id] = true
	active_skin_id = skin_id
	save_game()
	economy_changed.emit()
	skin_changed.emit()
	return true


func get_preset_def(skin_id: String) -> Dictionary:
	for pdef in PRESET_DEFS:
		if String(pdef["id"]) == skin_id:
			return pdef
	return {}


func get_custom_skin(skin_id: String) -> Dictionary:
	for entry in custom_skins:
		if String(entry.get("id", "")) == skin_id:
			return entry
	return {}


func is_custom_skin(skin_id: String) -> bool:
	return not get_custom_skin(skin_id).is_empty()


func get_skin_display_name(skin_id: String) -> String:
	var pdef: Dictionary = get_preset_def(skin_id)
	if not pdef.is_empty():
		return String(pdef.get("name", "Classic Porcelain"))
	var cdef: Dictionary = get_custom_skin(skin_id)
	if not cdef.is_empty():
		return String(cdef.get("name", "Custom Skin"))
	return "Classic Porcelain"


func register_uploaded_custom_skin(saved_path: String, source_label: String, custom_name: String = "") -> String:
	## Spends 1 Skin Token and registers a newly uploaded persistent Toilet Opacity Skin.
	## Returns the new skin_id on success, or "" if insufficient tokens / invalid image.
	if skin_tokens < 1 or saved_path.is_empty():
		return ""
	var tex: ImageTexture = ImageUploadUtil.load_texture_from_path(saved_path)
	if tex == null:
		return ""

	skin_tokens -= 1
	total_skins_uploaded += 1

	var sid: String = "custom_%d_%d" % [Time.get_unix_time_from_system(), total_skins_uploaded]
	var clean_name: String = custom_name.strip_edges()
	if clean_name.is_empty():
		clean_name = source_label.get_basename().strip_edges()
	if clean_name.is_empty():
		clean_name = "Custom Skin #%d" % total_skins_uploaded
	if clean_name.length() > 26:
		clean_name = clean_name.substr(0, 26)

	var entry: Dictionary = {
		"id": sid,
		"name": clean_name,
		"path": saved_path,
		"source_label": source_label,
		"created_at": int(Time.get_unix_time_from_system()),
	}
	custom_skins.push_front(entry)
	skin_settings[sid] = {
		"opacity": 0.78,
		"relief": 0.78,
		"blend_mode": 0,
		"fit_mode": 0,
		"uv_scale": 1.0,
		"uv_offset_x": 0.0,
		"uv_offset_y": 0.0,
		"cover_inner_bowl": true,
	}
	_skin_tex_cache[sid] = tex
	active_skin_id = sid
	save_game()
	economy_changed.emit()
	skin_changed.emit()
	return sid


func rename_custom_skin(skin_id: String, new_name: String) -> void:
	var trimmed: String = new_name.strip_edges()
	if trimmed.is_empty():
		return
	for i in range(custom_skins.size()):
		if String(custom_skins[i].get("id", "")) == skin_id:
			custom_skins[i]["name"] = trimmed.substr(0, 26)
			save_game()
			skin_changed.emit()
			return


func delete_custom_skin(skin_id: String) -> void:
	for i in range(custom_skins.size()):
		if String(custom_skins[i].get("id", "")) == skin_id:
			var p: String = String(custom_skins[i].get("path", ""))
			ImageUploadUtil.delete_custom_skin_file(p)
			custom_skins.remove_at(i)
			skin_settings.erase(skin_id)
			_skin_tex_cache.erase(skin_id)
			if active_skin_id == skin_id:
				active_skin_id = "classic_porcelain"
			save_game()
			skin_changed.emit()
			return


func equip_skin(skin_id: String) -> void:
	if skin_id == active_skin_id:
		return
	if is_preset_unlocked(skin_id) or is_custom_skin(skin_id):
		active_skin_id = skin_id
		save_game()
		skin_changed.emit()


func get_skin_settings(skin_id: String) -> Dictionary:
	_ensure_default_skin_settings()
	if not skin_settings.has(skin_id):
		skin_settings[skin_id] = {
			"opacity": 0.78,
			"relief": 0.78,
			"blend_mode": 0,
			"fit_mode": 0,
			"uv_scale": 1.0,
			"uv_offset_x": 0.0,
			"uv_offset_y": 0.0,
			"cover_inner_bowl": true,
		}
	return skin_settings[skin_id] as Dictionary


func update_skin_settings(skin_id: String, updates: Dictionary, persist: bool = true) -> void:
	var st: Dictionary = get_skin_settings(skin_id)
	for k in updates.keys():
		st[k] = updates[k]
	skin_settings[skin_id] = st
	if persist:
		save_game()
	skin_changed.emit()


func get_skin_texture(skin_id: String) -> Texture2D:
	if skin_id == "classic_porcelain" or skin_id.is_empty():
		return null
	if _skin_tex_cache.has(skin_id):
		return _skin_tex_cache[skin_id] as Texture2D

	var pdef: Dictionary = get_preset_def(skin_id)
	if not pdef.is_empty():
		var ptex: ImageTexture = ToiletArtBuilder.build_preset_skin_texture(skin_id)
		_skin_tex_cache[skin_id] = ptex
		return ptex

	var cdef: Dictionary = get_custom_skin(skin_id)
	if not cdef.is_empty():
		var path: String = String(cdef.get("path", ""))
		var ctex: ImageTexture = ImageUploadUtil.load_texture_from_path(path)
		if ctex != null:
			_skin_tex_cache[skin_id] = ctex
		return ctex
	return null


func apply_skin_to_material(mat: ShaderMaterial, skin_id: String = "") -> void:
	if mat == null:
		return
	var sid: String = active_skin_id if skin_id.is_empty() else skin_id
	mat.set_shader_parameter("mask_tex", surface_mask_tex)

	var tex: Texture2D = get_skin_texture(sid)
	var st: Dictionary = get_skin_settings(sid)

	if tex == null or sid == "classic_porcelain":
		mat.set_shader_parameter("skin_tex", base_porcelain_tex)
		mat.set_shader_parameter("skin_enabled", 0.0)
		mat.set_shader_parameter("skin_opacity", 0.0)
		return

	# Compute aspect-preserving Cover scale between uploaded skin image and Toilet aspect (440/520)
	var toilet_aspect: float = float(ToiletArtBuilder.TEX_W) / float(ToiletArtBuilder.TEX_H)
	var img_w: float = maxf(1.0, float(tex.get_width()))
	var img_h: float = maxf(1.0, float(tex.get_height()))
	var skin_aspect: float = img_w / img_h
	var aspect_scale := Vector2.ONE
	if skin_aspect > toilet_aspect:
		# Wide image: fit height, crop left/right cleanly
		aspect_scale = Vector2(toilet_aspect / skin_aspect, 1.0)
	else:
		# Tall image: fit width, crop top/bottom cleanly
		aspect_scale = Vector2(1.0, skin_aspect / toilet_aspect)

	mat.set_shader_parameter("skin_tex", tex)
	mat.set_shader_parameter("skin_enabled", 1.0)
	mat.set_shader_parameter("skin_opacity", clampf(float(st.get("opacity", 0.78)), 0.0, 1.0))
	mat.set_shader_parameter("relief_strength", clampf(float(st.get("relief", 0.78)), 0.0, 1.0))
	mat.set_shader_parameter("blend_mode", int(st.get("blend_mode", 0)))
	mat.set_shader_parameter("fit_mode", int(st.get("fit_mode", 0)))
	mat.set_shader_parameter("uv_scale", clampf(float(st.get("uv_scale", 1.0)), 0.35, 3.5))
	mat.set_shader_parameter("uv_offset", Vector2(float(st.get("uv_offset_x", 0.0)), float(st.get("uv_offset_y", 0.0))))
	mat.set_shader_parameter("skin_aspect_scale", aspect_scale)
	mat.set_shader_parameter("cover_inner_bowl", 1.0 if bool(st.get("cover_inner_bowl", true)) else 0.0)


# --- Upgrades API ---

func get_upgrade_level(upg_id: String) -> int:
	return int(upgrade_levels.get(upg_id, 0))


func get_upgrade_def(upg_id: String) -> Dictionary:
	for u in UPGRADE_DEFS:
		if String(u["id"]) == upg_id:
			return u
	return {}


func get_upgrade_cost(upg_id: String) -> int:
	var udef: Dictionary = get_upgrade_def(upg_id)
	if udef.is_empty():
		return 999999
	var lv: int = get_upgrade_level(upg_id)
	if lv >= int(udef["max_level"]):
		return -1
	var raw: float = float(udef["base_cost"]) * pow(float(udef["cost_mult"]), float(lv))
	return int(round(raw / 25.0) * 25.0)


func buy_upgrade(upg_id: String) -> bool:
	var cost: int = get_upgrade_cost(upg_id)
	if cost < 0 or points < cost:
		return false
	points -= cost
	upgrade_levels[upg_id] = get_upgrade_level(upg_id) + 1
	save_game()
	economy_changed.emit()
	upgrades_changed.emit()
	return true


func get_pull_dampen_factor() -> float:
	# Each level of steady_grip reduces pull force by 7%
	return maxf(0.55, 1.0 - float(get_upgrade_level("steady_grip")) * 0.07)


func get_bladder_duration_sec() -> float:
	# Base 26 seconds + 16% per hydration_tank level
	return 26.0 * (1.0 + float(get_upgrade_level("hydration_tank")) * 0.16)


func get_points_multiplier() -> float:
	return 1.0 + float(get_upgrade_level("golden_multiplier")) * 0.25


func get_focus_power() -> float:
	# Base 45% pull reduction while holding Focus, up to 75% at max level
	return 0.45 + float(get_upgrade_level("focus_breath")) * 0.06


func get_focus_recharge_rate() -> float:
	return 0.24 + float(get_upgrade_level("focus_breath")) * 0.06


# --- Stats & Persistence ---

func record_round_result(round_score: int, accuracy_pct: float, peak_combo: float, is_clean_floor: bool) -> void:
	rounds_completed += 1
	total_flushes += 1
	if round_score > best_round_score:
		best_round_score = round_score
	if accuracy_pct > best_accuracy:
		best_accuracy = accuracy_pct
	if peak_combo > best_combo:
		best_combo = peak_combo
	if is_clean_floor:
		perfect_clean_rounds += 1
	save_game()


func notify_settings_changed() -> void:
	save_game()
	settings_changed.emit()


func reset_all_progress() -> void:
	# Delete uploaded custom skin files
	for entry in custom_skins:
		ImageUploadUtil.delete_custom_skin_file(String(entry.get("path", "")))
	points = 0
	total_points_earned = 0
	skin_tokens = 0
	total_tokens_bought = 0
	total_skins_uploaded = 0
	active_skin_id = "classic_porcelain"
	unlocked_presets = {"classic_porcelain": true}
	skin_settings.clear()
	custom_skins.clear()
	_skin_tex_cache.clear()
	_ensure_default_skin_settings()
	upgrade_levels = {
		"steady_grip": 0,
		"hydration_tank": 0,
		"golden_multiplier": 0,
		"focus_breath": 0,
	}
	best_round_score = 0
	best_accuracy = 0.0
	best_combo = 1.0
	rounds_completed = 0
	total_flushes = 0
	perfect_clean_rounds = 0
	save_game()
	economy_changed.emit()
	skin_changed.emit()
	upgrades_changed.emit()


func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("economy", "points", points)
	cfg.set_value("economy", "total_points_earned", total_points_earned)
	cfg.set_value("economy", "skin_tokens", skin_tokens)
	cfg.set_value("economy", "total_tokens_bought", total_tokens_bought)
	cfg.set_value("economy", "total_skins_uploaded", total_skins_uploaded)

	cfg.set_value("skins", "active_skin_id", active_skin_id)
	cfg.set_value("skins", "unlocked_presets", unlocked_presets)
	cfg.set_value("skins", "skin_settings", skin_settings)
	cfg.set_value("skins", "custom_skins", custom_skins)

	cfg.set_value("upgrades", "levels", upgrade_levels)

	cfg.set_value("settings", "difficulty", difficulty)
	cfg.set_value("settings", "endless_mode", endless_mode)
	cfg.set_value("settings", "sound_enabled", sound_enabled)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.set_value("settings", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("settings", "show_pull_arrow", show_pull_arrow)
	cfg.set_value("settings", "show_target_rings", show_target_rings)

	cfg.set_value("stats", "best_round_score", best_round_score)
	cfg.set_value("stats", "best_accuracy", best_accuracy)
	cfg.set_value("stats", "best_combo", best_combo)
	cfg.set_value("stats", "rounds_completed", rounds_completed)
	cfg.set_value("stats", "total_flushes", total_flushes)
	cfg.set_value("stats", "perfect_clean_rounds", perfect_clean_rounds)

	cfg.save(SAVE_PATH)


func load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return

	points = int(cfg.get_value("economy", "points", 0))
	total_points_earned = int(cfg.get_value("economy", "total_points_earned", 0))
	skin_tokens = int(cfg.get_value("economy", "skin_tokens", 0))
	total_tokens_bought = int(cfg.get_value("economy", "total_tokens_bought", 0))
	total_skins_uploaded = int(cfg.get_value("economy", "total_skins_uploaded", 0))

	active_skin_id = String(cfg.get_value("skins", "active_skin_id", "classic_porcelain"))
	var up_val: Variant = cfg.get_value("skins", "unlocked_presets", {"classic_porcelain": true})
	if up_val is Dictionary:
		unlocked_presets = (up_val as Dictionary).duplicate(true)
	unlocked_presets["classic_porcelain"] = true

	var ss_val: Variant = cfg.get_value("skins", "skin_settings", {})
	if ss_val is Dictionary:
		skin_settings = (ss_val as Dictionary).duplicate(true)
	_ensure_default_skin_settings()

	custom_skins.clear()
	var cs_val: Variant = cfg.get_value("skins", "custom_skins", [])
	if cs_val is Array:
		for item in (cs_val as Array):
			if item is Dictionary:
				var d: Dictionary = (item as Dictionary).duplicate(true)
				var p: String = String(d.get("path", ""))
				if not p.is_empty() and FileAccess.file_exists(p):
					custom_skins.append(d)

	# Verify active_skin_id still exists
	if not is_preset_unlocked(active_skin_id) and not is_custom_skin(active_skin_id):
		active_skin_id = "classic_porcelain"

	var lv_val: Variant = cfg.get_value("upgrades", "levels", {})
	if lv_val is Dictionary:
		var lvd: Dictionary = lv_val as Dictionary
		for k in upgrade_levels.keys():
			upgrade_levels[k] = int(lvd.get(k, 0))

	difficulty = clampi(int(cfg.get_value("settings", "difficulty", 1)), 0, 2)
	endless_mode = bool(cfg.get_value("settings", "endless_mode", false))
	sound_enabled = bool(cfg.get_value("settings", "sound_enabled", true))
	sfx_volume = clampf(float(cfg.get_value("settings", "sfx_volume", 0.85)), 0.0, 1.0)
	mouse_sensitivity = clampf(float(cfg.get_value("settings", "mouse_sensitivity", 1.0)), 0.5, 2.0)
	show_pull_arrow = bool(cfg.get_value("settings", "show_pull_arrow", true))
	show_target_rings = bool(cfg.get_value("settings", "show_target_rings", true))

	best_round_score = int(cfg.get_value("stats", "best_round_score", 0))
	best_accuracy = float(cfg.get_value("stats", "best_accuracy", 0.0))
	best_combo = float(cfg.get_value("stats", "best_combo", 1.0))
	rounds_completed = int(cfg.get_value("stats", "rounds_completed", 0))
	total_flushes = int(cfg.get_value("stats", "total_flushes", 0))
	perfect_clean_rounds = int(cfg.get_value("stats", "perfect_clean_rounds", 0))
