extends Node
## Global Settings, Display (4K Fullscreen), Audio & Persistence for Karesansui 3D Zen Garden.

signal settings_changed

const SETTINGS_PATH := "user://zen_garden_3d_settings.json"
const GARDEN_SAVE_PATH := "user://zen_garden_3d_layout.json"

var master_volume: float = 0.88
var music_volume: float = 0.68
var sfx_volume: float = 0.85
var music_enabled: bool = true
var music_mode: String = "auto"
var desired_music_track: String = "koto"
var fullscreen_enabled: bool = false
var invert_orbit: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply_display()
	apply_master_volume()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var ke: InputEventKey = event as InputEventKey
		if ke.keycode == KEY_F11 or (ke.keycode == KEY_ENTER and ke.alt_pressed):
			set_fullscreen(not fullscreen_enabled)
			get_viewport().set_input_as_handled()


func set_fullscreen(enabled: bool) -> void:
	fullscreen_enabled = enabled
	apply_display()
	save_settings()
	settings_changed.emit()


func apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var target: int = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen_enabled else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != target:
		DisplayServer.window_set_mode(target)


func apply_master_volume() -> void:
	var bus_idx: int = AudioServer.get_bus_index(&"Master")
	if bus_idx >= 0:
		AudioServer.set_bus_volume_db(bus_idx, -80.0 if master_volume <= 0.005 else linear_to_db(master_volume))


func notify_settings_changed() -> void:
	apply_master_volume()
	save_settings()
	settings_changed.emit()


func set_music_track(track_id: String) -> void:
	if desired_music_track == track_id:
		return
	desired_music_track = track_id
	settings_changed.emit()


func save_settings() -> void:
	var data := {
		"master_volume": master_volume,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"music_enabled": music_enabled,
		"music_mode": music_mode,
		"fullscreen_enabled": fullscreen_enabled,
		"invert_orbit": invert_orbit,
	}
	var f: FileAccess = FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f: FileAccess = FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed as Dictionary
	master_volume = clampf(float(d.get("master_volume", master_volume)), 0.0, 1.0)
	music_volume = clampf(float(d.get("music_volume", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(d.get("sfx_volume", sfx_volume)), 0.0, 1.0)
	music_enabled = bool(d.get("music_enabled", music_enabled))
	music_mode = String(d.get("music_mode", music_mode))
	fullscreen_enabled = bool(d.get("fullscreen_enabled", fullscreen_enabled))
	invert_orbit = bool(d.get("invert_orbit", invert_orbit))
