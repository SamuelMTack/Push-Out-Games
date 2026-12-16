extends Node
## Persistent progression, Royal Token wallet, Permanent Vault Buffs, lifetime stats, and settings.

const SAVE_PATH := "user://kings_chamber_save.json"
const BASE_VIEWPORT_SIZE := Vector2i(1280, 720)
const MIN_WINDOW_SIZE := Vector2i(960, 540)
const MAX_SUPPORTED_RESOLUTION := Vector2i(3840, 2160)
const MIN_UI_SCALE := 0.75
const MAX_UI_SCALE := 1.15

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

signal tokens_changed(new_amount: int)
signal upgrades_changed()
signal settings_changed()
signal display_changed()

var tokens: int = 0
var total_tokens_earned: int = 0
var best_doorway: int = 0
var total_runs: int = 0
var total_unlocks: int = 0
var total_snaps: int = 0
var total_resonances: int = 0

var upgrades: Dictionary = {}

# Settings
var sound_enabled: bool = true
var sfx_volume: float = 0.85
var reduce_shake: bool = false
var fast_rolls: bool = false

# Display & 4K Scaling Settings
var display_mode: int = DisplayMode.WINDOWED
var resolution_size: Vector2i = BASE_VIEWPORT_SIZE
var ui_scale: float = 1.0
var _has_saved_display_settings: bool = false


func _ready() -> void:
	_init_default_upgrades()
	load_save()
	call_deferred("apply_display_settings", _has_saved_display_settings)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var is_f11: bool = event.keycode == KEY_F11
		var is_alt_enter: bool = (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER) and event.alt_pressed
		if is_f11 or is_alt_enter:
			toggle_fullscreen()
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()


func _init_default_upgrades() -> void:
	for d in GameData.PERMANENT_UPGRADES:
		var uid := String(d["id"])
		if not upgrades.has(uid):
			upgrades[uid] = 0


func get_upgrade_level(upg_id: String) -> int:
	return int(upgrades.get(upg_id, 0))


func can_buy_upgrade(upg_id: String) -> bool:
	var def := GameData.get_upgrade_def(upg_id)
	var lv := get_upgrade_level(upg_id)
	if lv >= int(def["max_level"]):
		return false
	return tokens >= GameData.get_upgrade_cost(upg_id, lv)


func buy_upgrade(upg_id: String) -> bool:
	if not can_buy_upgrade(upg_id):
		return false
	var lv := get_upgrade_level(upg_id)
	var cost := GameData.get_upgrade_cost(upg_id, lv)
	tokens -= cost
	upgrades[upg_id] = lv + 1
	save_game()
	tokens_changed.emit(tokens)
	upgrades_changed.emit()
	return true


func add_tokens(amount: int) -> void:
	if amount <= 0:
		return
	tokens += amount
	total_tokens_earned += amount
	save_game()
	tokens_changed.emit(tokens)


func record_run_result(doorway_reached: int, locks_opened: int, keys_snapped: int, resonances: int) -> void:
	total_runs += 1
	total_unlocks += locks_opened
	total_snaps += keys_snapped
	total_resonances += resonances
	if doorway_reached > best_doorway:
		best_doorway = doorway_reached
	save_game()


# --- Permanent Buff Convenience Getters ---

func get_luck_bonus() -> int:
	return get_upgrade_level("gilded_luck") * 3


func get_starting_keys() -> int:
	return 4 + get_upgrade_level("expanded_keyring")


func get_max_keyring() -> int:
	return 6 + get_upgrade_level("expanded_keyring")


func get_locksmith_tier() -> int:
	return get_upgrade_level("master_locksmith")


func get_starting_cards() -> int:
	return 2 + get_upgrade_level("arcane_hand")


func get_max_hand() -> int:
	return 5 + get_upgrade_level("arcane_hand")


func get_steel_save_chance() -> int:
	return get_upgrade_level("tempered_steel") * 8


func get_token_multiplier() -> float:
	return 1.0 + float(get_upgrade_level("royal_tribute")) * 0.20


func get_auto_reveal_chance() -> int:
	return get_upgrade_level("sovereign_intuition") * 18


func get_retain_chance() -> int:
	return get_upgrade_level("kings_retention") * 12


func get_extra_draft_keys() -> int:
	return get_upgrade_level("vault_spoils")


func get_second_chance_charges() -> int:
	return get_upgrade_level("second_chance")


func get_total_upgrade_ranks() -> int:
	var sum := 0
	for k in upgrades.keys():
		sum += int(upgrades[k])
	return sum


# --- Persistence ---

func save_game() -> void:
	var payload := {
		"version": 1,
		"tokens": tokens,
		"total_tokens_earned": total_tokens_earned,
		"best_doorway": best_doorway,
		"total_runs": total_runs,
		"total_unlocks": total_unlocks,
		"total_snaps": total_snaps,
		"total_resonances": total_resonances,
		"upgrades": upgrades,
		"settings": {
			"sound_enabled": sound_enabled,
			"sfx_volume": sfx_volume,
			"reduce_shake": reduce_shake,
			"fast_rolls": fast_rolls,
			"display_mode": display_mode,
			"resolution_width": resolution_size.x,
			"resolution_height": resolution_size.y,
			"ui_scale": ui_scale,
		},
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
	var txt := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	tokens = int(data.get("tokens", 0))
	total_tokens_earned = int(data.get("total_tokens_earned", 0))
	best_doorway = int(data.get("best_doorway", 0))
	total_runs = int(data.get("total_runs", 0))
	total_unlocks = int(data.get("total_unlocks", 0))
	total_snaps = int(data.get("total_snaps", 0))
	total_resonances = int(data.get("total_resonances", 0))

	if data.has("upgrades") and typeof(data["upgrades"]) == TYPE_DICTIONARY:
		for k in data["upgrades"].keys():
			upgrades[String(k)] = int(data["upgrades"][k])
	_init_default_upgrades()

	if data.has("settings") and typeof(data["settings"]) == TYPE_DICTIONARY:
		var s: Dictionary = data["settings"]
		sound_enabled = bool(s.get("sound_enabled", true))
		sfx_volume = clampf(float(s.get("sfx_volume", 0.85)), 0.0, 1.0)
		reduce_shake = bool(s.get("reduce_shake", false))
		fast_rolls = bool(s.get("fast_rolls", false))
		if s.has("display_mode") or s.has("resolution_width") or s.has("ui_scale"):
			_has_saved_display_settings = true
			display_mode = clampi(int(s.get("display_mode", DisplayMode.WINDOWED)), DisplayMode.WINDOWED, DisplayMode.EXCLUSIVE_FULLSCREEN)
			var rw: int = clampi(int(s.get("resolution_width", BASE_VIEWPORT_SIZE.x)), MIN_WINDOW_SIZE.x, MAX_SUPPORTED_RESOLUTION.x)
			var rh: int = clampi(int(s.get("resolution_height", BASE_VIEWPORT_SIZE.y)), MIN_WINDOW_SIZE.y, MAX_SUPPORTED_RESOLUTION.y)
			resolution_size = Vector2i(rw, rh)
			ui_scale = clampf(float(s.get("ui_scale", 1.0)), MIN_UI_SCALE, MAX_UI_SCALE)


func reset_progress() -> void:
	tokens = 0
	total_tokens_earned = 0
	best_doorway = 0
	total_runs = 0
	total_unlocks = 0
	total_snaps = 0
	total_resonances = 0
	upgrades.clear()
	_init_default_upgrades()
	save_game()
	tokens_changed.emit(tokens)
	upgrades_changed.emit()


func notify_settings_changed() -> void:
	save_game()
	settings_changed.emit()


# --- Display & 4K Resolution Scaling ---

func set_display_mode(mode: int) -> void:
	display_mode = clampi(mode, DisplayMode.WINDOWED, DisplayMode.EXCLUSIVE_FULLSCREEN)
	_has_saved_display_settings = true
	apply_display_settings(true)
	notify_settings_changed()


func set_resolution(target_size: Vector2i) -> void:
	resolution_size = Vector2i(
		clampi(target_size.x, MIN_WINDOW_SIZE.x, MAX_SUPPORTED_RESOLUTION.x),
		clampi(target_size.y, MIN_WINDOW_SIZE.y, MAX_SUPPORTED_RESOLUTION.y)
	)
	_has_saved_display_settings = true
	apply_display_settings(true)
	notify_settings_changed()


func set_ui_scale(scale_val: float) -> void:
	ui_scale = snappedf(clampf(scale_val, MIN_UI_SCALE, MAX_UI_SCALE), 0.05)
	_has_saved_display_settings = true
	apply_display_settings(false)
	notify_settings_changed()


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

	# Always configure canvas_items + expand + fractional scaling for crisp output up to 4K+
	win.content_scale_size = BASE_VIEWPORT_SIZE
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	win.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	win.content_scale_factor = clampf(ui_scale, MIN_UI_SCALE, MAX_UI_SCALE)

	var is_headless := DisplayServer.get_name() == "headless"
	var is_web := OS.has_feature("web")
	if not is_headless and not is_web:
		win.min_size = MIN_WINDOW_SIZE
		win.max_size = Vector2i.ZERO # Unbounded so window can scale freely to 4K (3840x2160) & beyond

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


func get_logical_viewport_size() -> Vector2:
	var win := get_window()
	if win != null:
		return win.get_visible_rect().size
	return Vector2(BASE_VIEWPORT_SIZE)


func get_effective_scale() -> float:
	var phys := get_active_render_resolution()
	var logical := get_logical_viewport_size()
	if logical.x <= 1.0 or logical.y <= 1.0:
		return 1.0
	return minf(float(phys.x) / logical.x, float(phys.y) / logical.y)


func get_current_screen_resolution() -> Vector2i:
	if OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return get_active_render_resolution()
	var screen_idx := DisplayServer.window_get_current_screen()
	return DisplayServer.screen_get_size(screen_idx)


func get_synced_display_mode() -> int:
	if DisplayServer.get_name() == "headless":
		return display_mode
	var cur_mode := DisplayServer.window_get_mode()
	if cur_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		return DisplayMode.EXCLUSIVE_FULLSCREEN
	if cur_mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		return DisplayMode.BORDERLESS_FULLSCREEN
	return DisplayMode.WINDOWED
