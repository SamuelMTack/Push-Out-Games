class_name SleepState
extends RefCounted
## Core Idle Progression, Stillness Relaxation Aura, Guided Breath Harmony,
## REM Deep-Sleep Prestige, and Real Overnight Offline Sleep Calculator.

const SAVE_PATH := "user://slumber_meadow_save.json"

var dream_dew: float = 15.0             # Enough to adopt your first Woolly Meadow Sheep right away!
var total_dew_run: float = 15.0
var total_dew_all_time: float = 15.0
var lucid_pearls: int = 0               # Permanent REM prestige currency (+25% each!)
var rem_depth: int = 0                  # Number of times drifted deeper into REM
var sheep_counted: int = 0
var breaths_completed: int = 0

var companion_counts: Dictionary = {}   # id -> int
var purchased_comforts: Dictionary = {} # id -> bool

# True Sleep-Inducing Idle Mechanics:
# 1) Stillness Aura: builds up smoothly while hands are resting off the mouse!
var stillness_sec: float = 0.0
var stillness_mult: float = 1.0
# 2) Breath Harmony: gentle temporary glow from breathing/exhaling in rhythm
var breath_buff_timer: float = 0.0

var last_save_unix: float = 0.0


func _init() -> void:
	for c in SleepData.COMPANIONS:
		companion_counts[String(c["id"])] = 0
	# Start with 1 Woolly Sheep already strolling so the meadow feels alive immediately!
	companion_counts["meadow_sheep"] = 1


func get_companion_count(cid: String) -> int:
	return int(companion_counts.get(cid, 0))


func get_companion_cost(cid: String) -> float:
	for c in SleepData.COMPANIONS:
		if String(c["id"]) == cid:
			var owned: int = get_companion_count(cid)
			return float(c["base_cost"]) * pow(float(c["growth"]), float(owned))
	return 999999.0


func has_comfort(uid: String) -> bool:
	return bool(purchased_comforts.get(uid, false))


func get_global_mult() -> float:
	var m: float = 1.0 + float(lucid_pearls) * 0.25
	for u in SleepData.COMFORTS:
		if has_comfort(String(u["id"])) and String(u["type"]) == "global":
			m *= float(u["val"])
	return m


func get_sheep_leap_mult() -> float:
	var m: float = 1.0
	for u in SleepData.COMFORTS:
		if has_comfort(String(u["id"])) and String(u["type"]) == "sheep_mult":
			m *= float(u["val"])
	return m


func get_stillness_cap() -> float:
	var cap: float = 3.0
	for u in SleepData.COMFORTS:
		if has_comfort(String(u["id"])) and String(u["type"]) == "stillness_cap":
			cap += float(u["val"])
	return cap


func get_breath_bonus_mult() -> float:
	if breath_buff_timer <= 0.0:
		return 1.0
	var b: float = 1.45
	for u in SleepData.COMFORTS:
		if has_comfort(String(u["id"])) and String(u["type"]) == "breath_mult":
			b *= float(u["val"])
	return b


func get_offline_mult() -> float:
	var m: float = 1.0
	for u in SleepData.COMFORTS:
		if has_comfort(String(u["id"])) and String(u["type"]) == "offline_mult":
			m *= float(u["val"])
	return m


func get_base_dps() -> float:
	var total: float = 0.0
	for c in SleepData.COMPANIONS:
		var cid: String = String(c["id"])
		var cnt: int = get_companion_count(cid)
		if cnt > 0:
			var val: float = float(cnt) * float(c["base_dps"])
			if cid == "meadow_sheep":
				val *= get_sheep_leap_mult()
			total += val
	return total


func get_effective_dps() -> float:
	return get_base_dps() * get_global_mult() * stillness_mult * get_breath_bonus_mult()


func get_sheep_leap_reward() -> float:
	var base: float = 1.2 + get_base_dps() * 0.32
	return base * get_global_mult() * get_sheep_leap_mult() * (0.7 + 0.3 * stillness_mult)


func get_gentle_click_reward() -> float:
	return (1.0 + get_base_dps() * 0.14) * get_global_mult() * get_breath_bonus_mult()


func add_dew(amount: float) -> void:
	if amount <= 0.0:
		return
	dream_dew += amount
	total_dew_run += amount
	total_dew_all_time += amount


func on_mouse_activity(is_click: bool) -> void:
	# Forgiving decay (never harsh): gentle movements nudge stillness slightly,
	# while simply resting your hands lets Stillness climb to full serenity!
	if is_click:
		stillness_sec = maxf(0.0, stillness_sec - 14.0)
	else:
		stillness_sec = maxf(0.0, stillness_sec - 2.2)


func trigger_breath_harmony() -> void:
	breaths_completed += 1
	breath_buff_timer = 26.0
	# Completing a slow breath also deepens stillness!
	stillness_sec = minf(150.0, stillness_sec + 18.0)


func step(delta: float) -> void:
	# Stillness climbs smoothly over 2 minutes of calm hands-free watching
	stillness_sec = minf(150.0, stillness_sec + delta)
	var cap: float = get_stillness_cap()
	var frac: float = clampf(stillness_sec / 120.0, 0.0, 1.0)
	var ease_f: float = frac * frac * (3.0 - 2.0 * frac)
	stillness_mult = lerpf(1.0, cap, ease_f)

	if breath_buff_timer > 0.0:
		breath_buff_timer = maxf(0.0, breath_buff_timer - delta)

	add_dew(get_effective_dps() * delta)


func buy_companion(cid: String) -> bool:
	var cost: float = get_companion_cost(cid)
	if dream_dew + 0.001 < cost:
		return false
	dream_dew = maxf(0.0, dream_dew - cost)
	companion_counts[cid] = get_companion_count(cid) + 1
	return true


func buy_comfort(uid: String) -> bool:
	if has_comfort(uid):
		return false
	for u in SleepData.COMFORTS:
		if String(u["id"]) == uid:
			var cost: float = float(u["cost"])
			if dream_dew + 0.001 < cost:
				return false
			dream_dew = maxf(0.0, dream_dew - cost)
			purchased_comforts[uid] = true
			return true
	return false


func get_pending_pearls() -> int:
	if total_dew_run < 25000.0:
		return 0
	return int(floor(pow(total_dew_run / 25000.0, 0.45)))


func get_rem_stage_title() -> String:
	var idx: int = clampi(rem_depth, 0, SleepData.REM_STAGES.size() - 1)
	return String(SleepData.REM_STAGES[idx])


func perform_rem_drift() -> int:
	var gained: int = get_pending_pearls()
	if gained <= 0:
		return 0
	lucid_pearls += gained
	rem_depth += 1
	dream_dew = 20.0 + float(lucid_pearls) * 15.0
	total_dew_run = dream_dew
	for c in SleepData.COMPANIONS:
		companion_counts[String(c["id"])] = 0
	companion_counts["meadow_sheep"] = 1
	purchased_comforts.clear()
	stillness_sec = 45.0  # Wake gently into deep REM already partly serene
	save_game()
	return gained


func save_game() -> void:
	last_save_unix = Time.get_unix_time_from_system()
	var data := {
		"dream_dew": dream_dew,
		"total_dew_run": total_dew_run,
		"total_dew_all_time": total_dew_all_time,
		"lucid_pearls": lucid_pearls,
		"rem_depth": rem_depth,
		"sheep_counted": sheep_counted,
		"breaths_completed": breaths_completed,
		"companion_counts": companion_counts,
		"purchased_comforts": purchased_comforts,
		"last_save_unix": last_save_unix,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


func load_game() -> Dictionary:
	# Returns offline sleep earnings dictionary if elapsed >= 45s
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return {}
	var d: Dictionary = parsed as Dictionary
	dream_dew = maxf(0.0, float(d.get("dream_dew", dream_dew)))
	total_dew_run = maxf(dream_dew, float(d.get("total_dew_run", total_dew_run)))
	total_dew_all_time = maxf(total_dew_run, float(d.get("total_dew_all_time", total_dew_all_time)))
	lucid_pearls = maxi(0, int(d.get("lucid_pearls", 0)))
	rem_depth = maxi(0, int(d.get("rem_depth", 0)))
	sheep_counted = maxi(0, int(d.get("sheep_counted", 0)))
	breaths_completed = maxi(0, int(d.get("breaths_completed", 0)))

	var cc: Variant = d.get("companion_counts", null)
	if cc is Dictionary:
		for k in (cc as Dictionary).keys():
			companion_counts[String(k)] = maxi(0, int((cc as Dictionary)[k]))
	var pc: Variant = d.get("purchased_comforts", null)
	if pc is Dictionary:
		purchased_comforts.clear()
		for k in (pc as Dictionary).keys():
			if bool((pc as Dictionary)[k]):
				purchased_comforts[String(k)] = true

	var prev_unix: float = float(d.get("last_save_unix", 0.0))
	var now_unix: float = Time.get_unix_time_from_system()
	if prev_unix > 1000.0 and now_unix > prev_unix + 45.0:
		var elapsed: float = minf(now_unix - prev_unix, 86400.0)  # Up to 24h overnight sleep!
		# Offline sleeping counts at full Stillness serenity (you were literally sleeping!)
		var offline_dps: float = get_base_dps() * get_global_mult() * lerpf(1.0, get_stillness_cap(), 0.75) * get_offline_mult()
		var earned: float = offline_dps * elapsed
		var sheep_bonus: int = maxi(1, int(elapsed * (0.22 + float(get_companion_count("meadow_sheep")) * 0.08)))
		if earned > 0.5:
			add_dew(earned)
			sheep_counted += sheep_bonus
			return {
				"elapsed": elapsed,
				"earned": earned,
				"sheep_bonus": sheep_bonus,
			}
	return {}
