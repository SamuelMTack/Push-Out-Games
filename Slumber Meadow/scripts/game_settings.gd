extends Node
## Persistent Sleep & Sensory Comfort Settings Autoload for Slumber Meadow.

signal settings_changed

const SETTINGS_PATH := "user://slumber_settings.json"

var master_volume: float = 0.85
var sfx_volume: float = 0.55

# 5-Channel Sleep Soundscape Mixer defaults (cozy rain + soft felt lullaby out of the box!)
var channel_volumes: Dictionary = {
	"rain": 0.62,
	"ocean": 0.28,
	"hearth": 0.22,
	"lullaby": 0.54,
	"delta": 0.14,
}

# Sensory comfort & circadian sleep helpers
var warmth_filter: float = 0.25       # 0.0..1.0 warm candlelight low-blue-light amber tint
var screen_dim: float = 0.0           # 0.0..0.78 manual dim level
var breathing_mode: int = 0           # 0 = 4-7-8 Deep Sleep, 1 = 4-4-6 Box Calm, 2 = Off / Free Drift
var sky_palette_id: String = "indigo"
var show_breath_text: bool = true
var soft_particles: bool = true


func _ready() -> void:
	load_settings()


func set_channel_volume(channel_id: String, val: float) -> void:
	channel_volumes[channel_id] = clampf(val, 0.0, 1.0)
	settings_changed.emit()
	save_settings()


func get_channel_volume(channel_id: String) -> float:
	return clampf(float(channel_volumes.get(channel_id, 0.0)), 0.0, 1.0)


func set_master_volume(val: float) -> void:
	master_volume = clampf(val, 0.0, 1.0)
	settings_changed.emit()
	save_settings()


func set_sfx_volume(val: float) -> void:
	sfx_volume = clampf(val, 0.0, 1.0)
	settings_changed.emit()
	save_settings()


func set_warmth_filter(val: float) -> void:
	warmth_filter = clampf(val, 0.0, 1.0)
	settings_changed.emit()
	save_settings()


func set_screen_dim(val: float) -> void:
	screen_dim = clampf(val, 0.0, 0.78)
	settings_changed.emit()
	save_settings()


func set_breathing_mode(mode: int) -> void:
	breathing_mode = clampi(mode, 0, 2)
	settings_changed.emit()
	save_settings()


func set_sky_palette(pid: String) -> void:
	sky_palette_id = pid
	settings_changed.emit()
	save_settings()


func save_settings() -> void:
	var data := {
		"master_volume": master_volume,
		"sfx_volume": sfx_volume,
		"channel_volumes": channel_volumes,
		"warmth_filter": warmth_filter,
		"screen_dim": screen_dim,
		"breathing_mode": breathing_mode,
		"sky_palette_id": sky_palette_id,
		"show_breath_text": show_breath_text,
		"soft_particles": soft_particles,
	}
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed as Dictionary
	master_volume = clampf(float(d.get("master_volume", master_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(d.get("sfx_volume", sfx_volume)), 0.0, 1.0)
	warmth_filter = clampf(float(d.get("warmth_filter", warmth_filter)), 0.0, 1.0)
	screen_dim = clampf(float(d.get("screen_dim", screen_dim)), 0.0, 0.78)
	breathing_mode = clampi(int(d.get("breathing_mode", breathing_mode)), 0, 2)
	sky_palette_id = String(d.get("sky_palette_id", sky_palette_id))
	show_breath_text = bool(d.get("show_breath_text", show_breath_text))
	soft_particles = bool(d.get("soft_particles", soft_particles))
	var ch_d: Variant = d.get("channel_volumes", null)
	if ch_d is Dictionary:
		for k in (ch_d as Dictionary).keys():
			channel_volumes[String(k)] = clampf(float((ch_d as Dictionary)[k]), 0.0, 1.0)
