extends Node
## Autoload GameState singleton for Geode Smasher.
## Tracks Carat Coins, Geode Tier unlocks & selection, Upgrades, Seismic Surge charge,
## Mineral & Shape Discovery Codex, Showcase Gem Vault (with interactive inspection & favorites),
## JSON auto-save, audio preferences, and 4K UHD display/window scaling.

const SAVE_PATH := "user://geode_smasher_save.json"
const BASE_VIEWPORT_SIZE := Vector2i(1280, 720)
const MIN_WINDOW_SIZE := Vector2i(960, 540)
const MAX_SUPPORTED_RESOLUTION := Vector2i(3840, 2160)
const MIN_UI_SCALE := 0.75
const MAX_UI_SCALE := 1.15
const MAX_VAULT_GEMS := 72
const MAX_RECENT_GEMS := 12

enum DisplayMode {
	WINDOWED = 0,
	BORDERLESS_FULLSCREEN = 1,
	EXCLUSIVE_FULLSCREEN = 2,
}

const RESOLUTION_PRESETS := [
	{"label": "1280 × 720  (HD 720p)", "size": Vector2i(1280, 720)},
	{"label": "1600 × 900  (HD+ 900p)", "size": Vector2i(1600, 900)},
	{"label": "1920 × 1080  (Full HD 1080p)", "size": Vector2i(1920, 1080)},
	{"label": "2560 × 1440  (QHD 1440p)", "size": Vector2i(2560, 1440)},
	{"label": "3440 × 1440  (UWQHD 21:9)", "size": Vector2i(3440, 1440)},
	{"label": "3840 × 2160  (4K UHD)", "size": Vector2i(3840, 2160)},
]

signal state_changed()
signal vault_changed()
signal display_changed()
signal settings_changed()
signal geode_selection_changed()

# Core Economy & Progression
var coins: int = 0
var total_coins_earned: int = 0
var geodes_smashed: int = 0
var gems_found: int = 0
var vein_crits_total: int = 0
var best_combo: int = 0
var highest_gem_value: int = 0
var highest_carat: float = 0.0

var unlocked_geodes: Dictionary = {"river_cobble": true}
var selected_geode_id: String = "river_cobble"
var auto_mix_geodes: bool = false

var upgrades: Dictionary = {}
var surge_charge: float = 0.0  # 0.0 .. 1.0

# Discovery Codex & Vault
var discovered_minerals: Dictionary = {}  # mineral_id -> count
var discovered_shapes: Dictionary = {}    # shape_id -> count
var vault_gems: Array[Dictionary] = []
var recent_gems: Array[Dictionary] = []

# Runtime & Settings
var has_existing_save: bool = false
var display_mode: int = DisplayMode.WINDOWED
var resolution_size: Vector2i = BASE_VIEWPORT_SIZE
var ui_scale: float = 1.0
var sfx_volume: float = 0.85
var screen_shake_enabled: bool = true
var show_zone_hints: bool = true
var _has_saved_display_settings: bool = false


func _ready() -> void:
	_init_defaults()
	load_game()
	apply_display_settings(_has_saved_display_settings)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
			toggle_fullscreen()
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()


func _init_defaults() -> void:
	coins = 0
	total_coins_earned = 0
	geodes_smashed = 0
	gems_found = 0
	vein_crits_total = 0
	best_combo = 0
	highest_gem_value = 0
	highest_carat = 0.0
	unlocked_geodes = {"river_cobble": true}
	selected_geode_id = "river_cobble"
	auto_mix_geodes = false
	upgrades = {}
	for u in GemData.UPGRADES:
		upgrades[String(u["id"])] = 0
	surge_charge = 0.0
	discovered_minerals = {}
	discovered_shapes = {}
	vault_gems = []
	recent_gems = []


func reset_progress() -> void:
	_init_defaults()
	has_existing_save = false
	save_game()
	state_changed.emit()
	vault_changed.emit()
	geode_selection_changed.emit()


# ==============================================================================
# PROGRESSION HELPERS
# ==============================================================================

func get_upgrade_level(upgrade_id: String) -> int:
	return int(upgrades.get(upgrade_id, 0))


func get_strike_damage() -> float:
	return 1.0 + float(get_upgrade_level("strike_force")) * 0.95


func get_vein_radius_norm() -> float:
	return 0.14 + float(get_upgrade_level("vein_resonance")) * 0.011


func get_vein_visibility() -> float:
	return clampf(0.32 + float(get_upgrade_level("vein_resonance")) * 0.055, 0.32, 1.0)


func get_surge_gain_per_hit(is_vein: bool) -> float:
	var base: float = 0.065 + float(get_upgrade_level("seismic_surge")) * 0.012
	return base * (1.75 if is_vein else 1.0)


func add_surge_charge(amount: float) -> void:
	var prev := surge_charge
	surge_charge = clampf(surge_charge + amount, 0.0, 1.0)
	if absf(surge_charge - prev) > 0.001:
		state_changed.emit()


func consume_surge_charge() -> bool:
	if surge_charge < 0.999:
		return false
	surge_charge = 0.0
	state_changed.emit()
	return true


func get_hammer_info() -> Dictionary:
	return GemData.get_hammer_for_force(get_upgrade_level("strike_force"))


func is_geode_unlocked(geode_id: String) -> bool:
	return bool(unlocked_geodes.get(geode_id, false))


func can_unlock_geode(geode_id: String) -> bool:
	if is_geode_unlocked(geode_id):
		return false
	var g := GemData.get_geode(geode_id)
	return coins >= int(g["unlock_cost"])


func unlock_or_select_geode(geode_id: String) -> bool:
	if is_geode_unlocked(geode_id):
		auto_mix_geodes = false
		selected_geode_id = geode_id
		save_game()
		geode_selection_changed.emit()
		state_changed.emit()
		return true
	var g := GemData.get_geode(geode_id)
	var cost: int = int(g["unlock_cost"])
	if coins < cost:
		return false
	coins -= cost
	unlocked_geodes[geode_id] = true
	auto_mix_geodes = false
	selected_geode_id = geode_id
	save_game()
	geode_selection_changed.emit()
	state_changed.emit()
	return true


func set_auto_mix(enabled: bool) -> void:
	auto_mix_geodes = enabled
	save_game()
	geode_selection_changed.emit()
	state_changed.emit()


func pick_next_geode_id() -> String:
	if not auto_mix_geodes:
		return selected_geode_id
	var unlocked_ids: Array[String] = []
	var weights: Array[float] = []
	for i in range(GemData.GEODES.size()):
		var gid: String = String(GemData.GEODES[i]["id"])
		if is_geode_unlocked(gid):
			unlocked_ids.append(gid)
			# Slightly favor higher unlocked tiers so auto-mix stays exciting
			weights.append(1.0 + float(i) * 0.65)
	if unlocked_ids.is_empty():
		return "river_cobble"
	var total: float = 0.0
	for w in weights:
		total += w
	var r: float = randf() * total
	var acc: float = 0.0
	for i in range(unlocked_ids.size()):
		acc += weights[i]
		if r <= acc:
			return unlocked_ids[i]
	return unlocked_ids[unlocked_ids.size() - 1]


func can_buy_upgrade(upgrade_id: String) -> bool:
	var u := GemData.get_upgrade(upgrade_id)
	var lv: int = get_upgrade_level(upgrade_id)
	if lv >= int(u["max_level"]):
		return false
	return coins >= GemData.get_upgrade_cost(upgrade_id, lv)


func buy_upgrade(upgrade_id: String, count: int = 1) -> int:
	var u := GemData.get_upgrade(upgrade_id)
	var max_lv: int = int(u["max_level"])
	var bought: int = 0
	for _i in range(count):
		var lv: int = get_upgrade_level(upgrade_id)
		if lv >= max_lv:
			break
		var cost: int = GemData.get_upgrade_cost(upgrade_id, lv)
		if coins < cost:
			break
		coins -= cost
		upgrades[upgrade_id] = lv + 1
		bought += 1
	if bought > 0:
		save_game()
		state_changed.emit()
	return bought


func get_satellite_count(distinct_zones_hit: int, is_surge: bool) -> int:
	var lv: int = get_upgrade_level("multi_pocket")
	var base_chance: float = 0.14 + float(lv) * 0.13 + maxf(0.0, float(distinct_zones_hit - 1)) * 0.14
	if is_surge:
		base_chance += 0.65
	var count: int = 0
	if randf() < base_chance:
		count += 1
	if lv >= 2 and randf() < maxf(0.0, base_chance - 0.55):
		count += 1
	if lv >= 5 and randf() < maxf(0.0, base_chance - 1.05):
		count += 1
	return clampi(count, 0, 3)


func record_geode_discovery(gems: Array[Dictionary], vein_hits: int, combo: int) -> Dictionary:
	geodes_smashed += 1
	vein_crits_total += vein_hits
	best_combo = maxi(best_combo, combo)

	var total_payout: int = 0
	var new_minerals: Array[String] = []
	var new_shapes: Array[String] = []

	for gem in gems:
		gems_found += 1
		var val: int = int(gem.get("value", 0))
		var car: float = float(gem.get("carat", 0.0))
		total_payout += val
		highest_gem_value = maxi(highest_gem_value, val)
		highest_carat = maxf(highest_carat, car)

		var mid: String = String(gem.get("mineral_id", ""))
		var sid: String = String(gem.get("shape_id", ""))
		if not discovered_minerals.has(mid):
			new_minerals.append(mid)
		discovered_minerals[mid] = int(discovered_minerals.get(mid, 0)) + 1

		if not discovered_shapes.has(sid):
			new_shapes.append(sid)
		discovered_shapes[sid] = int(discovered_shapes.get(sid, 0)) + 1

		recent_gems.push_front(gem.duplicate(true))
		if recent_gems.size() > MAX_RECENT_GEMS:
			recent_gems.resize(MAX_RECENT_GEMS)

		_insert_into_vault(gem.duplicate(true))

	coins += total_payout
	total_coins_earned += total_payout
	has_existing_save = true
	save_game()
	state_changed.emit()
	vault_changed.emit()

	return {
		"total_payout": total_payout,
		"new_minerals": new_minerals,
		"new_shapes": new_shapes,
	}


func _insert_into_vault(gem: Dictionary) -> void:
	vault_gems.append(gem)
	_sort_and_trim_vault()


func _sort_and_trim_vault() -> void:
	vault_gems.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var fa: bool = bool(a.get("favorite", false))
		var fb: bool = bool(b.get("favorite", false))
		if fa != fb:
			return fa
		var ra: int = int(GemData.get_rarity(String(a.get("rarity", "common")))["rank"])
		var rb: int = int(GemData.get_rarity(String(b.get("rarity", "common")))["rank"])
		if ra != rb:
			return ra > rb
		return int(a.get("value", 0)) > int(b.get("value", 0))
	)
	if vault_gems.size() > MAX_VAULT_GEMS:
		# Keep all favorites plus top-ranked specimens
		vault_gems.resize(MAX_VAULT_GEMS)


func toggle_vault_favorite(uid: String) -> bool:
	for g in vault_gems:
		if String(g.get("uid", "")) == uid:
			g["favorite"] = not bool(g.get("favorite", false))
			_sort_and_trim_vault()
			save_game()
			vault_changed.emit()
			return bool(g["favorite"])
	return false


func get_codex_progress() -> Dictionary:
	return {
		"minerals_found": discovered_minerals.size(),
		"minerals_total": GemData.MINERALS.size(),
		"shapes_found": discovered_shapes.size(),
		"shapes_total": GemData.SHAPES.size(),
	}


# ==============================================================================
# SAVE / LOAD (JSON)
# ==============================================================================

func save_game() -> void:
	var payload := {
		"version": 1,
		"coins": coins,
		"total_coins_earned": total_coins_earned,
		"geodes_smashed": geodes_smashed,
		"gems_found": gems_found,
		"vein_crits_total": vein_crits_total,
		"best_combo": best_combo,
		"highest_gem_value": highest_gem_value,
		"highest_carat": highest_carat,
		"unlocked_geodes": unlocked_geodes,
		"selected_geode_id": selected_geode_id,
		"auto_mix_geodes": auto_mix_geodes,
		"upgrades": upgrades,
		"surge_charge": surge_charge,
		"discovered_minerals": discovered_minerals,
		"discovered_shapes": discovered_shapes,
		"vault_gems": vault_gems,
		"recent_gems": recent_gems,
		"display_mode": display_mode,
		"res_w": resolution_size.x,
		"res_h": resolution_size.y,
		"ui_scale": ui_scale,
		"sfx_volume": sfx_volume,
		"screen_shake_enabled": screen_shake_enabled,
		"show_zone_hints": show_zone_hints,
		"has_saved_display_settings": _has_saved_display_settings,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		has_existing_save = false
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var text := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed

	coins = int(d.get("coins", 0))
	total_coins_earned = int(d.get("total_coins_earned", 0))
	geodes_smashed = int(d.get("geodes_smashed", 0))
	gems_found = int(d.get("gems_found", 0))
	vein_crits_total = int(d.get("vein_crits_total", 0))
	best_combo = int(d.get("best_combo", 0))
	highest_gem_value = int(d.get("highest_gem_value", 0))
	highest_carat = float(d.get("highest_carat", 0.0))

	var ug: Variant = d.get("unlocked_geodes", {})
	if typeof(ug) == TYPE_DICTIONARY:
		unlocked_geodes = ug.duplicate()
		unlocked_geodes["river_cobble"] = true

	selected_geode_id = String(d.get("selected_geode_id", "river_cobble"))
	if not is_geode_unlocked(selected_geode_id):
		selected_geode_id = "river_cobble"
	auto_mix_geodes = bool(d.get("auto_mix_geodes", false))

	var upg: Variant = d.get("upgrades", {})
	if typeof(upg) == TYPE_DICTIONARY:
		for k in upg.keys():
			upgrades[String(k)] = int(upg[k])

	surge_charge = clampf(float(d.get("surge_charge", 0.0)), 0.0, 1.0)

	var dm: Variant = d.get("discovered_minerals", {})
	if typeof(dm) == TYPE_DICTIONARY:
		discovered_minerals = dm.duplicate()
	var ds: Variant = d.get("discovered_shapes", {})
	if typeof(ds) == TYPE_DICTIONARY:
		discovered_shapes = ds.duplicate()

	vault_gems = []
	var vg: Variant = d.get("vault_gems", [])
	if typeof(vg) == TYPE_ARRAY:
		for item in vg:
			if typeof(item) == TYPE_DICTIONARY:
				vault_gems.append(item)

	recent_gems = []
	var rg: Variant = d.get("recent_gems", [])
	if typeof(rg) == TYPE_ARRAY:
		for item in rg:
			if typeof(item) == TYPE_DICTIONARY:
				recent_gems.append(item)

	display_mode = clampi(int(d.get("display_mode", DisplayMode.WINDOWED)), DisplayMode.WINDOWED, DisplayMode.EXCLUSIVE_FULLSCREEN)
	resolution_size = Vector2i(
		clampi(int(d.get("res_w", BASE_VIEWPORT_SIZE.x)), MIN_WINDOW_SIZE.x, MAX_SUPPORTED_RESOLUTION.x),
		clampi(int(d.get("res_h", BASE_VIEWPORT_SIZE.y)), MIN_WINDOW_SIZE.y, MAX_SUPPORTED_RESOLUTION.y)
	)
	ui_scale = snappedf(clampf(float(d.get("ui_scale", 1.0)), MIN_UI_SCALE, MAX_UI_SCALE), 0.05)
	sfx_volume = clampf(float(d.get("sfx_volume", 0.85)), 0.0, 1.0)
	screen_shake_enabled = bool(d.get("screen_shake_enabled", true))
	show_zone_hints = bool(d.get("show_zone_hints", true))
	_has_saved_display_settings = bool(d.get("has_saved_display_settings", false))
	has_existing_save = geodes_smashed > 0 or total_coins_earned > 0


# ==============================================================================
# DISPLAY & 4K RESOLUTION SCALING (720P TO 4K UHD 3840x2160+)
# ==============================================================================

func set_display_mode(mode: int) -> void:
	display_mode = clampi(mode, DisplayMode.WINDOWED, DisplayMode.EXCLUSIVE_FULLSCREEN)
	_has_saved_display_settings = true
	apply_display_settings(true)
	save_game()
	settings_changed.emit()


func set_resolution(target_size: Vector2i) -> void:
	resolution_size = Vector2i(
		clampi(target_size.x, MIN_WINDOW_SIZE.x, MAX_SUPPORTED_RESOLUTION.x),
		clampi(target_size.y, MIN_WINDOW_SIZE.y, MAX_SUPPORTED_RESOLUTION.y)
	)
	_has_saved_display_settings = true
	apply_display_settings(true)
	save_game()
	settings_changed.emit()


func set_ui_scale(scale_val: float) -> void:
	ui_scale = snappedf(clampf(scale_val, MIN_UI_SCALE, MAX_UI_SCALE), 0.05)
	_has_saved_display_settings = true
	apply_display_settings(false)
	save_game()
	settings_changed.emit()


func notify_settings_changed() -> void:
	save_game()
	settings_changed.emit()


func toggle_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cur_mode := DisplayServer.window_get_mode()
	var is_fs := (
		cur_mode == DisplayServer.WINDOW_MODE_FULLSCREEN
		or cur_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	)
	if is_fs:
		set_display_mode(DisplayMode.WINDOWED)
	else:
		set_display_mode(DisplayMode.BORDERLESS_FULLSCREEN)


func get_resolution_preset_index() -> int:
	for i in range(RESOLUTION_PRESETS.size()):
		if RESOLUTION_PRESETS[i]["size"] == resolution_size:
			return i
	return -1


func apply_display_settings(apply_window_geometry: bool = true) -> void:
	var win := get_window()
	if win == null:
		return

	win.content_scale_size = BASE_VIEWPORT_SIZE
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	win.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	win.content_scale_factor = clampf(ui_scale, MIN_UI_SCALE, MAX_UI_SCALE)

	var is_headless := DisplayServer.get_name() == "headless"
	var is_web := OS.has_feature("web")
	if not is_headless and not is_web:
		win.min_size = MIN_WINDOW_SIZE
		win.max_size = Vector2i.ZERO

	if apply_window_geometry and not is_headless:
		if is_web:
			if display_mode == DisplayMode.WINDOWED:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			else:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		else:
			match display_mode:
				DisplayMode.BORDERLESS_FULLSCREEN:
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
				DisplayMode.EXCLUSIVE_FULLSCREEN:
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
				_:
					var leaving_fs := DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED
					if leaving_fs:
						DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
					_apply_windowed_geometry()
					if leaving_fs:
						call_deferred("_apply_windowed_geometry")

	display_changed.emit()


func _apply_windowed_geometry() -> void:
	if OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return
	if display_mode != DisplayMode.WINDOWED:
		return
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return

	var screen_idx := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(screen_idx)
	var target := Vector2i(
		clampi(resolution_size.x, MIN_WINDOW_SIZE.x, MAX_SUPPORTED_RESOLUTION.x),
		clampi(resolution_size.y, MIN_WINDOW_SIZE.y, MAX_SUPPORTED_RESOLUTION.y)
	)
	if usable.size.x > 0 and usable.size.y > 0:
		target.x = mini(target.x, usable.size.x)
		target.y = mini(target.y, usable.size.y)

	DisplayServer.window_set_size(target)
	if usable.size.x > 0 and usable.size.y > 0:
		var pos := usable.position + (usable.size - target) / 2
		pos.x = maxi(usable.position.x, pos.x)
		pos.y = maxi(usable.position.y, pos.y)
		DisplayServer.window_set_position(pos)
	display_changed.emit()


func get_active_render_resolution() -> Vector2i:
	var win := get_window()
	if win != null and win.size.x > 0 and win.size.y > 0:
		return win.size
	return DisplayServer.window_get_size()


func get_synced_display_mode() -> int:
	if DisplayServer.get_name() == "headless":
		return display_mode
	var cur_mode := DisplayServer.window_get_mode()
	if cur_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		return DisplayMode.EXCLUSIVE_FULLSCREEN
	if cur_mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		return DisplayMode.BORDERLESS_FULLSCREEN
	return DisplayMode.WINDOWED
