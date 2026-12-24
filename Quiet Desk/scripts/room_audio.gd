extends Node
## Live 18-Channel Individual Room Object Soundscape Engine Autoload.
## Each object in the home office owns its own dedicated looping AudioStreamPlayer
## with smooth fade-out when removed, smooth fade-in when restored, and per-object
## volume mixing so the player can sculpt their own minimalist soundscape.

signal room_state_changed

const SAVE_PATH := "user://quiet_desk_save.json"

var master_volume: float = 0.85
var present: Dictionary = {}       # oid -> bool
var obj_volumes: Dictionary = {}   # oid -> float (0.0..1.0)
var _players: Dictionary = {}      # oid -> AudioStreamPlayer
var _cur_lin: Dictionary = {}      # oid -> float
var _startup_fade: float = 0.0


func _ready() -> void:
	for o in RoomData.OBJECTS:
		var oid: String = String(o["id"])
		present[oid] = bool(o["start_present"])
		obj_volumes[oid] = float(o["default_vol"])
		_cur_lin[oid] = 0.0

		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		p.volume_db = -80.0
		add_child(p)
		var apath: String = String(o["audio"])
		if ResourceLoader.exists(apath):
			var st: AudioStream = load(apath)
			if st is AudioStreamWAV:
				var wav: AudioStreamWAV = (st as AudioStreamWAV).duplicate() as AudioStreamWAV
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				wav.loop_begin = 0
				wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))
				p.stream = wav
			else:
				p.stream = st
			p.play()
		_players[oid] = p


func is_present(oid: String) -> bool:
	return bool(present.get(oid, false))


func set_present(oid: String, is_on: bool) -> void:
	if is_present(oid) == is_on:
		return
	present[oid] = is_on
	room_state_changed.emit()


func toggle_object(oid: String) -> bool:
	var nxt: bool = not is_present(oid)
	set_present(oid, nxt)
	return nxt


func set_object_volume(oid: String, vol: float) -> void:
	obj_volumes[oid] = clampf(vol, 0.0, 1.0)
	room_state_changed.emit()


func get_object_volume(oid: String) -> float:
	return clampf(float(obj_volumes.get(oid, 0.5)), 0.0, 1.0)


func set_master_volume(vol: float) -> void:
	master_volume = clampf(vol, 0.0, 1.0)
	room_state_changed.emit()


func get_calmness() -> float:
	# 0.0 = all 12 harsh noisy clutter items present; 1.0 = zero harsh clutter remains!
	var active_w: float = 0.0
	for o in RoomData.OBJECTS:
		if String(o["category"]) == "clutter" and is_present(String(o["id"])):
			active_w += float(o["noise_weight"])
	return clampf(1.0 - (active_w / RoomData.get_total_clutter_weight()), 0.0, 1.0)


func get_active_clutter_count() -> int:
	var c: int = 0
	for o in RoomData.OBJECTS:
		if String(o["category"]) == "clutter" and is_present(String(o["id"])):
			c += 1
	return c


func get_active_calm_count() -> int:
	var c: int = 0
	for o in RoomData.OBJECTS:
		if String(o["category"]) == "calm" and is_present(String(o["id"])):
			c += 1
	return c


func get_total_active_count() -> int:
	return get_active_clutter_count() + get_active_calm_count()


func apply_preset(preset_id: String) -> void:
	for o in RoomData.OBJECTS:
		var oid: String = String(o["id"])
		present[oid] = false
		obj_volumes[oid] = float(o["default_vol"])

	match preset_id:
		"chaotic":
			for o2 in RoomData.OBJECTS:
				var oid2: String = String(o2["id"])
				present[oid2] = bool(o2["start_present"])
		"rain_tea":
			present["window_rain"] = true
			present["kettle_steam"] = true
			present["candle"] = true
			obj_volumes["window_rain"] = 0.72
			obj_volumes["kettle_steam"] = 0.48
			obj_volumes["candle"] = 0.46
		"vinyl_study":
			present["vinyl_player"] = true
			present["window_rain"] = true
			present["candle"] = true
			obj_volumes["vinyl_player"] = 0.68
			obj_volumes["window_rain"] = 0.42
			obj_volumes["candle"] = 0.44
		"zen_water":
			present["desk_fountain"] = true
			present["window_chime"] = true
			present["kettle_steam"] = true
			obj_volumes["desk_fountain"] = 0.65
			obj_volumes["window_chime"] = 0.55
			obj_volumes["kettle_steam"] = 0.40
		"pure_silence":
			pass  # Every single object cleared — pure sunlit minimalist silence!
	room_state_changed.emit()


func save_soundscape() -> void:
	var data := {
		"master_volume": master_volume,
		"present": present,
		"obj_volumes": obj_volumes,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


func load_soundscape() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return false
	var d: Dictionary = parsed as Dictionary
	master_volume = clampf(float(d.get("master_volume", master_volume)), 0.0, 1.0)
	var pr: Variant = d.get("present", null)
	if pr is Dictionary:
		for k in (pr as Dictionary).keys():
			if present.has(String(k)):
				present[String(k)] = bool((pr as Dictionary)[k])
	var ov: Variant = d.get("obj_volumes", null)
	if ov is Dictionary:
		for k2 in (ov as Dictionary).keys():
			if obj_volumes.has(String(k2)):
				obj_volumes[String(k2)] = clampf(float((ov as Dictionary)[k2]), 0.0, 1.0)
	room_state_changed.emit()
	return true


func _process(delta: float) -> void:
	_startup_fade = minf(1.0, _startup_fade + delta * 0.55)

	# Keep total chaotic mix balanced without clipping when many clutter sounds overlap
	var active_n: int = maxi(1, get_total_active_count())
	var crowd_norm: float = clampf(1.0 / sqrt(float(active_n) * 0.42), 0.34, 1.0)

	for o in RoomData.OBJECTS:
		var oid: String = String(o["id"])
		var p: AudioStreamPlayer = _players.get(oid, null)
		if p == null or p.stream == null:
			continue
		var on: bool = is_present(oid)
		# Note: if the Open Street Window is still open, dampen closed-glass rain slightly
		var rain_duck: float = 0.35 if (oid == "window_rain" and is_present("city_traffic")) else 1.0
		var target_lin: float = (get_object_volume(oid) * master_volume * crowd_norm * rain_duck * _startup_fade) if on else 0.0
		var cur: float = float(_cur_lin.get(oid, 0.0))
		var rate: float = 4.6 if on else 3.2  # Gentle meditative fade-out when decluttering!
		cur = lerpf(cur, target_lin, minf(1.0, delta * rate))
		_cur_lin[oid] = cur
		if cur <= 0.0008:
			p.volume_db = -80.0
		else:
			p.volume_db = linear_to_db(cur)
		if not p.playing and cur > 0.002:
			p.play()
