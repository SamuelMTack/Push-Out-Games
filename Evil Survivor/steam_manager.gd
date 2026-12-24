extends Node
## Steamworks & Achievements Manager for Evil Survivor.
## Safely integrates with GodotSteam when bundled (Steamworks SDK init, run_callbacks,
## Overlay auto-pause, Rich Presence, and Steam Achievements) while working cleanly
## out-of-the-box in standard Godot 4.8 builds with local achievement tracking & toast banners.

## Replace 480 (Spacewar test AppID) with your assigned Steamworks App ID before shipping.
const STEAM_APP_ID: int = 480

const ACHIEVEMENTS := [
	{"id": "ACH_FIRST_BLOOD", "name": "First Blood", "desc": "Defeat your first enemy in Evil Survivor."},
	{"id": "ACH_SLAY_100", "name": "Horde Breaker", "desc": "Defeat 100 total enemies across your runs."},
	{"id": "ACH_SLAY_1000", "name": "Reaper of Shadows", "desc": "Defeat 1,000 total enemies across your runs."},
	{"id": "ACH_SLAY_5000", "name": "Scourge of the Night", "desc": "Defeat 5,000 total enemies across your runs."},
	{"id": "ACH_BOSS_SLAYER", "name": "Bane of Champions", "desc": "Defeat a Stage Boss and claim its spoils."},
	{"id": "ACH_STAGE_1", "name": "Clearing Survivor", "desc": "Complete Stage 1: Cursed Clearing."},
	{"id": "ACH_STAGE_5", "name": "Catacomb Conqueror", "desc": "Complete Stage 5: Bone Catacombs."},
	{"id": "ACH_STAGE_10", "name": "Lord of the Throne", "desc": "Complete Stage 10: Throne of Night."},
	{"id": "ACH_EVOLVE_1", "name": "Ascended Arsenal", "desc": "Evolve any weapon into its ultimate form."},
	{"id": "ACH_FULL_ARSENAL", "name": "Armory Master", "desc": "Wield 4 or more weapons at once in a single run."},
	{"id": "ACH_LEVEL_20", "name": "Paragon Rising", "desc": "Reach Hero Level 20 in a single run."},
	{"id": "ACH_SURVIVOR_10M", "name": "Halfway Through Hell", "desc": "Survive for 10 minutes in a single stage."},
	{"id": "ACH_HOARDER_1000", "name": "Gilded Hoard", "desc": "Earn 1,000 lifetime Gold Coins."},
	{"id": "ACH_MAX_UPGRADE", "name": "Permanent Power", "desc": "Max out any upgrade in the Power-Up Shop."},
	{"id": "ACH_ALL_HEROES", "name": "Triad of Survivors", "desc": "Enter battle with all 3 playable Heroes."},
]

signal achievement_unlocked(ach_id: String, ach_data: Dictionary)
signal steam_overlay_toggled(active: bool)

var steam_initialized: bool = false
var steam_username: String = ""
var _steam_api: Object = null
var _overlay_paused_game: bool = false

# Persistent Achievement Toast UI
var _toast_layer: CanvasLayer = null
var _toast_panel: PanelContainer = null
var _toast_title: Label = null
var _toast_desc: Label = null
var _toast_queue: Array[Dictionary] = []
var _toast_showing: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_init_steamworks()
	if DisplayServer.get_name() != "headless":
		_build_toast_overlay()


func _init_steamworks() -> void:
	if not Engine.has_singleton("Steam"):
		return
	_steam_api = Engine.get_singleton("Steam")
	if _steam_api == null:
		return

	# Set AppID for local dev builds when steam_appid.txt is absent
	if OS.is_debug_build() and not OS.has_environment("SteamAppId"):
		OS.set_environment("SteamAppId", str(STEAM_APP_ID))
		OS.set_environment("SteamGameId", str(STEAM_APP_ID))

	var init_ok: bool = false
	if _steam_api.has_method("steamInitEx"):
		var resp: Variant = _steam_api.call("steamInitEx", false)
		if typeof(resp) == TYPE_DICTIONARY:
			init_ok = int(resp.get("status", 1)) == 0
	elif _steam_api.has_method("steamInit"):
		var resp2: Variant = _steam_api.call("steamInit", false)
		if typeof(resp2) == TYPE_DICTIONARY:
			init_ok = int(resp2.get("status", 1)) == 0
		elif typeof(resp2) == TYPE_BOOL:
			init_ok = bool(resp2)

	steam_initialized = init_ok
	if not steam_initialized:
		return

	if _steam_api.has_method("getPersonaName"):
		steam_username = String(_steam_api.call("getPersonaName"))
	if _steam_api.has_signal("overlay_toggled"):
		_steam_api.connect("overlay_toggled", _on_steam_overlay_toggled)
	set_rich_presence("In Main Menu")


func _process(_delta: float) -> void:
	if steam_initialized and _steam_api != null and _steam_api.has_method("run_callbacks"):
		_steam_api.call("run_callbacks")


func _on_steam_overlay_toggled(active: bool, _user_initiated: bool = true, _app_id: int = 0) -> void:
	steam_overlay_toggled.emit(active)
	# Automatically pause active combat when the Steam Overlay opens
	if active:
		var tree := get_tree()
		if tree != null and not tree.paused:
			var cur := tree.current_scene
			if cur != null and cur.has_method("register_enemy_defeat"):
				tree.paused = true
				_overlay_paused_game = true
	else:
		if _overlay_paused_game:
			_overlay_paused_game = false
			var tree := get_tree()
			if tree != null:
				tree.paused = false


func set_rich_presence(status_text: String) -> void:
	if not steam_initialized or _steam_api == null:
		return
	if _steam_api.has_method("setRichPresence"):
		_steam_api.call("setRichPresence", "steam_display", "#Status")
		_steam_api.call("setRichPresence", "status", status_text)


func get_achievement_def(ach_id: String) -> Dictionary:
	for a in ACHIEVEMENTS:
		if String(a["id"]) == ach_id:
			return a
	return {}


func is_unlocked(ach_id: String) -> bool:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and "unlocked_achievements" in gm:
		return bool(gm.unlocked_achievements.get(ach_id, false))
	return false


func get_unlocked_count() -> int:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and "unlocked_achievements" in gm:
		var cnt: int = 0
		for a in ACHIEVEMENTS:
			if bool(gm.unlocked_achievements.get(String(a["id"]), false)):
				cnt += 1
		return cnt
	return 0


func unlock_achievement(ach_id: String) -> bool:
	var def := get_achievement_def(ach_id)
	if def.is_empty():
		return false
	if is_unlocked(ach_id):
		return false

	var gm := get_node_or_null("/root/GameManager")
	if gm != null and "unlocked_achievements" in gm:
		gm.unlocked_achievements[ach_id] = true
		gm.save_game()

	# Sync to Steamworks if active
	if steam_initialized and _steam_api != null:
		if _steam_api.has_method("setAchievement"):
			_steam_api.call("setAchievement", ach_id)
		if _steam_api.has_method("storeStats"):
			_steam_api.call("storeStats")

	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.play_sfx("level_up", 0.02, 0.85)

	achievement_unlocked.emit(ach_id, def)
	_queue_toast(def)
	return true


func sync_all_to_steam() -> void:
	if not steam_initialized or _steam_api == null:
		return
	var gm := get_node_or_null("/root/GameManager")
	if gm == null or not ("unlocked_achievements" in gm):
		return
	var changed: bool = false
	for a in ACHIEVEMENTS:
		var aid: String = String(a["id"])
		if bool(gm.unlocked_achievements.get(aid, false)):
			if _steam_api.has_method("setAchievement"):
				_steam_api.call("setAchievement", aid)
				changed = true
	if changed and _steam_api.has_method("storeStats"):
		_steam_api.call("storeStats")


func _build_toast_overlay() -> void:
	_toast_layer = CanvasLayer.new()
	_toast_layer.name = "AchievementToastLayer"
	_toast_layer.layer = 120
	_toast_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_toast_layer)

	_toast_panel = PanelContainer.new()
	_toast_panel.anchor_left = 1.0
	_toast_panel.anchor_right = 1.0
	_toast_panel.anchor_top = 1.0
	_toast_panel.anchor_bottom = 1.0
	_toast_panel.offset_left = -388.0
	_toast_panel.offset_right = -18.0
	_toast_panel.offset_top = -98.0
	_toast_panel.offset_bottom = -18.0
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.visible = false

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.04, 0.14, 0.96)
	sb.border_color = Color(1.0, 0.84, 0.32, 1.0)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	sb.shadow_size = 12
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	_toast_panel.add_theme_stylebox_override("panel", sb)
	_toast_layer.add_child(_toast_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	_toast_panel.add_child(v)

	var hdr := Label.new()
	hdr.text = "★ ACHIEVEMENT UNLOCKED ★"
	hdr.add_theme_font_size_override("font_size", 11)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35, 1.0))
	v.add_child(hdr)

	_toast_title = Label.new()
	_toast_title.text = ""
	_toast_title.add_theme_font_size_override("font_size", 16)
	_toast_title.add_theme_color_override("font_color", Color(0.98, 0.96, 0.92, 1.0))
	v.add_child(_toast_title)

	_toast_desc = Label.new()
	_toast_desc.text = ""
	_toast_desc.add_theme_font_size_override("font_size", 12)
	_toast_desc.add_theme_color_override("font_color", Color(0.80, 0.76, 0.86, 1.0))
	_toast_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_toast_desc)


func _queue_toast(def: Dictionary) -> void:
	if _toast_panel == null:
		return
	_toast_queue.append(def)
	if not _toast_showing:
		_show_next_toast()


func _show_next_toast() -> void:
	if _toast_queue.is_empty() or _toast_panel == null:
		_toast_showing = false
		return
	_toast_showing = true
	var def: Dictionary = _toast_queue.pop_front()
	_toast_title.text = String(def.get("name", "Achievement"))
	_toast_desc.text = String(def.get("desc", ""))
	_toast_panel.modulate.a = 0.0
	_toast_panel.visible = true

	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_toast_panel, "modulate:a", 1.0, 0.25)
	tw.tween_interval(3.0)
	tw.tween_property(_toast_panel, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func() -> void:
		_toast_panel.visible = false
		_show_next_toast()
	)
