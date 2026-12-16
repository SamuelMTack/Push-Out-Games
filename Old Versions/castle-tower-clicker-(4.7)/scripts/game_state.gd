extends Node
## Autoload GameState for Castle Tower Clicker (Skyward Citadel).
## Manages brick-by-brick masonry progression, endless 6,000m Sky Loop cycles,
## 12 upgrades/builders, Royal Crowns & Decrees, 20 Chronicles milestones,
## Sky Treasure buffs, Mason's Frenzy overdrive, offline progress, and persistent autosave.

signal state_changed
signal bricks_placed(count: int, gold_earned: float, is_crit: bool, from_click: bool, click_screen_pos: Vector2, course_finished: bool, story_finished: bool)
signal era_changed(new_era_index: int, era_data: Dictionary)
signal realm_loop_reached(new_loop: int, crowns_awarded: int)
signal chronicle_unlocked(chronicle: Dictionary)
signal frenzy_activated(duration_sec: float)
signal sky_treasure_claimed(label: String, gold_amount: float)
signal settings_changed
signal style_changed
signal tower_crowned(record: Dictionary, crowns_gained: int)

const SAVE_PATH := "user://castle_tower_clicker_save.cfg"
const AUTOSAVE_INTERVAL := 15.0

const CLICK_UPGRADES: Array[Dictionary] = [
	{
		"id": "trowel",
		"name": "Master Trowel",
		"icon": "T",
		"desc": "+1 Brick per click & +18% Click Gold",
		"base_cost": 15.0,
		"growth": 1.42,
		"accent": Color("#FFD447"),
	},
	{
		"id": "mortar",
		"name": "Golden Mortar",
		"icon": "M",
		"desc": "+3% Masterwork Crit chance & +0.5× Crit Gold",
		"base_cost": 45.0,
		"growth": 1.52,
		"accent": Color("#FF9D38"),
	},
	{
		"id": "scaffolding",
		"name": "Royal Cornices",
		"icon": "C",
		"desc": "+35% Course & Castle Story completion bonus",
		"base_cost": 90.0,
		"growth": 1.48,
		"accent": Color("#5EDBFF"),
	},
	{
		"id": "fervor",
		"name": "Forge Fervor",
		"icon": "F",
		"desc": "Faster Frenzy charge, +0.35× Fever Gold & longer duration",
		"base_cost": 160.0,
		"growth": 1.55,
		"accent": Color("#FF5E7E"),
	},
]

const BUILDERS: Array[Dictionary] = [
	{
		"id": "mason",
		"name": "Apprentice Masons",
		"desc": "Cloaked stoneworkers hammering bricks along the scaffolding",
		"base_bps": 0.8,
		"base_cost": 25.0,
		"growth": 1.17,
		"accent": Color("#8BD46E"),
	},
	{
		"id": "crane",
		"name": "Treadwheel Cranes",
		"desc": "Timber derricks hoisting heavy stone pallets to the rim",
		"base_bps": 3.4,
		"base_cost": 140.0,
		"growth": 1.18,
		"accent": Color("#E0A95A"),
	},
	{
		"id": "hoist",
		"name": "Steam Mortar Hoists",
		"desc": "Brass steam-driven lifts racing stone up the tower rails",
		"base_bps": 12.0,
		"base_cost": 680.0,
		"growth": 1.18,
		"accent": Color("#5FD4FF"),
	},
	{
		"id": "golem",
		"name": "Stone Golems",
		"desc": "Runic granite titans stacking whole courses effortlessly",
		"base_bps": 38.0,
		"base_cost": 3200.0,
		"growth": 1.19,
		"accent": Color("#C29E78"),
	},
	{
		"id": "griffin",
		"name": "Sky-Griffin Carriers",
		"desc": "Winged griffins swooping from the clouds with gilded ashlar",
		"base_bps": 125.0,
		"base_cost": 16500.0,
		"growth": 1.19,
		"accent": Color("#FFD65C"),
	},
	{
		"id": "arcane",
		"name": "Arcane Architects",
		"desc": "Orbiting rune circles conjuring luminous stone arcs",
		"base_bps": 420.0,
		"base_cost": 88000.0,
		"growth": 1.20,
		"accent": Color("#5EFFDF"),
	},
	{
		"id": "dragon",
		"name": "Celestial Dragons",
		"desc": "Starlit dragons circling the spire breathing starstone",
		"base_bps": 1500.0,
		"base_cost": 520000.0,
		"growth": 1.21,
		"accent": Color("#D37AFF"),
	},
	{
		"id": "loom",
		"name": "Aether Singularity Loom",
		"desc": "Cosmic astrolabe weaving skyward stories from pure stardust",
		"base_bps": 5800.0,
		"base_cost": 3400000.0,
		"growth": 1.22,
		"accent": Color("#FF82D6"),
	},
]

const ROYAL_DECREES: Array[Dictionary] = [
	{
		"id": "decree_gold",
		"name": "Royal Treasury Charter",
		"desc": "+50% All Gold earned across every realm",
		"base_cost": 1,
		"step_cost": 1,
		"accent": Color("#FFD447"),
	},
	{
		"id": "decree_speed",
		"name": "Guild Master Haste",
		"desc": "+35% Auto-Builder speed for all masonry crews",
		"base_cost": 2,
		"step_cost": 2,
		"accent": Color("#5EDBFF"),
	},
	{
		"id": "decree_click",
		"name": "Sovereign Hammer",
		"desc": "+100% Bricks per Click & Click Gold",
		"base_cost": 2,
		"step_cost": 2,
		"accent": Color("#FF9D38"),
	},
	{
		"id": "decree_keystone",
		"name": "Keystone Fortune",
		"desc": "+40% Sky Treasure payouts & more frequent Golden Keystones",
		"base_cost": 3,
		"step_cost": 2,
		"accent": Color("#6BF2A8"),
	},
	{
		"id": "decree_start",
		"name": "Foundation Endowment",
		"desc": "Crowned spires start with +5 Masons, +2 Cranes & starter Gold per rank",
		"base_cost": 3,
		"step_cost": 3,
		"accent": Color("#D37AFF"),
	},
]

const CHRONICLES: Array[Dictionary] = [
	{"id": "first_brick", "name": "Cornerstone Laid", "desc": "Lay your very first stone brick", "type": "lifetime_bricks", "target": 1},
	{"id": "first_story", "name": "First Castle Story", "desc": "Complete 1 full story (35 bricks)", "type": "stories", "target": 1},
	{"id": "ten_stories", "name": "Watchtower Rising", "desc": "Build a tower 10 stories tall", "type": "stories", "target": 10},
	{"id": "alt_100", "name": "Above the Canopy", "desc": "Reach 100 m — Dressed Limestone Era", "type": "altitude", "target": 100},
	{"id": "alt_250", "name": "Golden Cloudline", "desc": "Reach 250 m — Sandstone Bastion", "type": "altitude", "target": 250},
	{"id": "alt_450", "name": "Misty High Peaks", "desc": "Reach 450 m — Slate Keep", "type": "altitude", "target": 450},
	{"id": "alt_700", "name": "Cumulus Citadel", "desc": "Reach 700 m — White Marble Spire", "type": "altitude", "target": 700},
	{"id": "alt_1050", "name": "Storm Breaker", "desc": "Reach 1,050 m — Obsidian & Brass", "type": "altitude", "target": 1050},
	{"id": "alt_1500", "name": "Stratosphere Frost", "desc": "Reach 1,500 m — Glacial Alabaster", "type": "altitude", "target": 1500},
	{"id": "alt_2050", "name": "Sunforged Sovereign", "desc": "Reach 2,050 m — Sunforged Gold", "type": "altitude", "target": 2050},
	{"id": "alt_2750", "name": "Aurora Architect", "desc": "Reach 2,750 m — Starlight Aetherium", "type": "altitude", "target": 2750},
	{"id": "alt_3600", "name": "Orbital Mason", "desc": "Reach 3,600 m — Celestial Moonstone", "type": "altitude", "target": 3600},
	{"id": "alt_4650", "name": "Nebula Weaver", "desc": "Reach 4,650 m — Nebula Prismstone", "type": "altitude", "target": 4650},
	{"id": "loop_2", "name": "Pierce the Sky Veil", "desc": "Cross 6,000 m into Endless Realm Loop II", "type": "loop", "target": 2},
	{"id": "loop_3", "name": "Infinite Horizon", "desc": "Ascend to Endless Realm Loop III (12,000 m)", "type": "loop", "target": 3},
	{"id": "clicks_250", "name": "Relentless Trowel", "desc": "Manually lay bricks 250 times", "type": "clicks", "target": 250},
	{"id": "crits_50", "name": "Masterwork Artisan", "desc": "Land 50 Masterwork Critical Placements", "type": "crits", "target": 50},
	{"id": "frenzy_3", "name": "Royal Fever", "desc": "Ignite Mason's Frenzy 3 times", "type": "frenzies", "target": 3},
	{"id": "dragon_keep", "name": "Dragon's Keep", "desc": "Recruit your first Celestial Dragon", "type": "builder_dragon", "target": 1},
	{"id": "crowned_1", "name": "Monument Immortal", "desc": "Crown a finished spire in the Hall of Spires", "type": "coronations", "target": 1},
]

# --- Core Tower State ---
var gold: float = 0.0
var lifetime_gold: float = 0.0
var total_bricks: int = 0
var completed_courses: int = 0
var bricks_in_current_course: int = 0

var lifetime_bricks: int = 0
var total_clicks: int = 0
var total_crits: int = 0
var total_frenzies: int = 0
var treasures_claimed: int = 0
var highest_altitude_m: float = 0.0
var highest_realm_loop: int = 1
var current_realm_loop: int = 1
var current_era_index: int = 0

# --- Royal Crowns & Prestige ---
var royal_crowns: int = 0
var total_crowns_earned: int = 0
var coronations_count: int = 0
var hall_of_spires: Array[Dictionary] = []

# --- Upgrade & Builder Levels ---
var upgrade_levels: Dictionary = {}
var builder_levels: Dictionary = {}
var decree_levels: Dictionary = {}
var unlocked_chronicles: Dictionary = {}

# --- Active Gameplay Timers & Buffs ---
var frenzy_charge: float = 0.0
var frenzy_active_timer: float = 0.0
var frenzy_duration_max: float = 12.0
var time_since_click: float = 10.0

var buff_speed_timer: float = 0.0
var buff_gold_timer: float = 0.0
var buff_crit_timer: float = 0.0

var keystone_countdown: int = 6
var next_brick_is_keystone: bool = false

# --- Style & Architectural Customizations ---
var active_heraldry_id: String = "crimson_lion"
var active_window_style_id: String = "adaptive"
var locked_era_index: int = -1 # -1 = Auto-Evolve with Altitude

# --- Settings ---
var sound_enabled: bool = true
var sfx_volume: float = 0.85
var wind_ambience_enabled: bool = true
var screen_shake_enabled: bool = true
var high_detail_particles: bool = true
var auto_trigger_frenzy: bool = false
var buy_multiplier_mode: int = 0 # 0=x1, 1=x10, 2=x25, 3=MAX

# --- Runtime Accumulators ---
var _auto_brick_accum: float = 0.0
var _autosave_timer: float = 0.0
var _ui_emit_accum: float = 0.0
var _simulation_active: bool = false
var pending_offline_report: Dictionary = {}


func _ready() -> void:
	_init_default_dicts()
	load_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		save_game()


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.20)
	if not _simulation_active:
		return

	time_since_click += dt

	# Frenzy timer / gentle idle charge decay
	if frenzy_active_timer > 0.0:
		frenzy_active_timer = maxf(0.0, frenzy_active_timer - dt)
		frenzy_charge = (frenzy_active_timer / maxf(1.0, frenzy_duration_max)) * 100.0
	elif time_since_click > 3.2 and frenzy_charge > 0.0 and frenzy_charge < 100.0:
		frenzy_charge = maxf(0.0, frenzy_charge - dt * 2.8)

	if buff_speed_timer > 0.0:
		buff_speed_timer = maxf(0.0, buff_speed_timer - dt)
	if buff_gold_timer > 0.0:
		buff_gold_timer = maxf(0.0, buff_gold_timer - dt)
	if buff_crit_timer > 0.0:
		buff_crit_timer = maxf(0.0, buff_crit_timer - dt)

	# Auto-builders brick stream
	var bps: float = get_auto_bricks_per_sec()
	if bps > 0.0:
		_auto_brick_accum += bps * dt
		if _auto_brick_accum >= 1.0:
			var whole: int = int(floor(_auto_brick_accum))
			_auto_brick_accum -= float(whole)
			_lay_bricks_internal(whole, false, Vector2.ZERO, false)

	_autosave_timer += dt
	if _autosave_timer >= AUTOSAVE_INTERVAL:
		_autosave_timer = 0.0
		save_game()

	_ui_emit_accum += dt
	if _ui_emit_accum >= 0.10:
		_ui_emit_accum = 0.0
		state_changed.emit()


func set_simulation_active(active: bool) -> void:
	_simulation_active = active
	if not active:
		save_game()


func _init_default_dicts() -> void:
	for u in CLICK_UPGRADES:
		upgrade_levels[String(u["id"])] = 0
	for b in BUILDERS:
		builder_levels[String(b["id"])] = 0
	for d in ROYAL_DECREES:
		decree_levels[String(d["id"])] = 0


# ==============================================================================
# DERIVED METRICS & ALTITUDE FORMULAS
# ==============================================================================

func get_altitude_m() -> float:
	var course_m: float = float(completed_courses) * TowerEras.METERS_PER_COURSE
	var partial_m: float = (float(bricks_in_current_course) / float(TowerEras.BRICKS_PER_COURSE)) * TowerEras.METERS_PER_COURSE
	return course_m + partial_m


func get_completed_stories() -> int:
	return completed_courses / TowerEras.COURSES_PER_STORY


func get_era_for_row(row_index: int) -> Dictionary:
	if locked_era_index >= 0 and locked_era_index < TowerEras.ERAS.size():
		return TowerEras.ERAS[locked_era_index]
	var row_alt: float = float(maxi(0, row_index)) * TowerEras.METERS_PER_COURSE
	return TowerEras.get_era_for_altitude(row_alt)


func get_current_era() -> Dictionary:
	return TowerEras.get_era_for_altitude(get_altitude_m())


func get_chronicle_gold_mult() -> float:
	return 1.0 + float(unlocked_chronicles.size()) * 0.06


func get_realm_gold_mult() -> float:
	return pow(2.5, float(maxi(0, current_realm_loop - 1)))


func get_global_gold_mult() -> float:
	var crown_decree: float = 1.0 + float(get_decree_level("decree_gold")) * 0.50
	var passive_crowns: float = 1.0 + float(royal_crowns) * 0.15
	var era_mult: float = float(get_current_era()["gold_mult"])
	var fever_mult: float = get_frenzy_gold_mult() if is_frenzy_active() else 1.0
	var treasure_mult: float = 2.5 if buff_gold_timer > 0.0 else 1.0
	return era_mult * get_realm_gold_mult() * crown_decree * passive_crowns * get_chronicle_gold_mult() * fever_mult * treasure_mult


func get_frenzy_gold_mult() -> float:
	return 3.0 + float(get_upgrade_level("fervor")) * 0.35


func get_frenzy_duration() -> float:
	return 12.0 + float(get_upgrade_level("fervor") / 3) * 1.5


func is_frenzy_active() -> bool:
	return frenzy_active_timer > 0.0


func is_frenzy_ready() -> bool:
	return frenzy_active_timer <= 0.0 and frenzy_charge >= 99.9


func get_bricks_per_click() -> int:
	var lv: int = get_upgrade_level("trowel")
	var base_b: int = 1 + lv
	if lv >= 10:
		base_b += (lv - 9) * 2
	if lv >= 25:
		base_b += (lv - 24) * 5
	if lv >= 50:
		base_b += (lv - 49) * 14
	var decree_mult: float = 1.0 + float(get_decree_level("decree_click")) * 1.0
	return maxi(1, int(round(float(base_b) * decree_mult)))


func get_click_gold_mult() -> float:
	var trowel_bonus: float = 1.0 + float(get_upgrade_level("trowel")) * 0.18
	var decree_bonus: float = 1.0 + float(get_decree_level("decree_click")) * 1.0
	return trowel_bonus * decree_bonus


func get_crit_chance() -> float:
	if buff_crit_timer > 0.0:
		return 1.0
	var base_c: float = 0.06 + float(get_upgrade_level("mortar")) * 0.03
	if is_frenzy_active():
		base_c += 0.25
	return clampf(base_c, 0.0, 0.90)


func get_crit_multiplier() -> float:
	return 3.0 + float(get_upgrade_level("mortar")) * 0.50


func get_completion_bonus_mult() -> float:
	return 1.0 + float(get_upgrade_level("scaffolding")) * 0.35


func get_builder_synergy_mult(lv: int) -> float:
	var mult: float = 1.0
	if lv >= 10:
		mult *= 2.0
	if lv >= 25:
		mult *= 2.0
	if lv >= 50:
		mult *= 2.5
	if lv >= 100:
		mult *= 3.0
	return mult


func get_builder_bps(builder_id: String) -> float:
	var lv: int = get_builder_level(builder_id)
	if lv <= 0:
		return 0.0
	var def: Dictionary = _find_builder(builder_id)
	if def.is_empty():
		return 0.0
	var raw: float = float(def["base_bps"]) * float(lv) * get_builder_synergy_mult(lv)
	return raw * get_builder_speed_mult()


func get_builder_speed_mult() -> float:
	var decree: float = 1.0 + float(get_decree_level("decree_speed")) * 0.35
	var fever: float = 2.0 if is_frenzy_active() else 1.0
	var treasure: float = 2.0 if buff_speed_timer > 0.0 else 1.0
	return decree * fever * treasure


func get_auto_bricks_per_sec() -> float:
	var total: float = 0.0
	for b in BUILDERS:
		total += get_builder_bps(String(b["id"]))
	return total


func get_gold_per_brick_base() -> float:
	return 2.0 * get_global_gold_mult()


func get_estimated_gold_per_sec() -> float:
	var bps: float = get_auto_bricks_per_sec()
	if bps <= 0.0:
		return 0.0
	var per_brick: float = get_gold_per_brick_base()
	var course_avg: float = (per_brick * 4.5 * get_completion_bonus_mult()) / float(TowerEras.BRICKS_PER_COURSE)
	var story_avg: float = (per_brick * 18.0 * get_completion_bonus_mult()) / float(TowerEras.BRICKS_PER_COURSE * TowerEras.COURSES_PER_STORY)
	return bps * (per_brick + course_avg + story_avg)


# ==============================================================================
# CLICKING, BUILDING & FRENZY ACTIONS
# ==============================================================================

func perform_manual_click(screen_pos: Vector2, hit_sweet_spot: bool = false) -> void:
	time_since_click = 0.0
	total_clicks += 1

	var force_crit: bool = hit_sweet_spot or next_brick_is_keystone or (buff_crit_timer > 0.0)
	var is_crit: bool = force_crit or (randf() < get_crit_chance())
	var bricks_to_add: int = get_bricks_per_click()
	if is_crit:
		total_crits += 1
		if hit_sweet_spot or next_brick_is_keystone:
			bricks_to_add = maxi(bricks_to_add + 1, int(ceil(float(bricks_to_add) * 1.35)))

	# Charge Mason's Frenzy
	if frenzy_active_timer <= 0.0:
		var fervor_mult: float = 1.0 + float(get_upgrade_level("fervor")) * 0.18
		var gain: float = (5.2 if is_crit else 3.4) * fervor_mult
		frenzy_charge = minf(100.0, frenzy_charge + gain)
		if auto_trigger_frenzy and frenzy_charge >= 100.0:
			activate_frenzy()

	_lay_bricks_internal(bricks_to_add, is_crit, screen_pos, true)


func activate_frenzy() -> bool:
	if not is_frenzy_ready():
		return false
	frenzy_duration_max = get_frenzy_duration()
	frenzy_active_timer = frenzy_duration_max
	frenzy_charge = 100.0
	total_frenzies += 1
	SfxPlayer.play_frenzy_horn()
	frenzy_activated.emit(frenzy_duration_max)
	_check_chronicles()
	state_changed.emit()
	return true


func claim_sky_treasure(kind: String) -> Dictionary:
	treasures_claimed += 1
	var decree_bonus: float = 1.0 + float(get_decree_level("decree_keystone")) * 0.40
	var base_payout: float = maxf(65.0 * get_global_gold_mult(), get_estimated_gold_per_sec() * 28.0 + float(get_bricks_per_click()) * get_gold_per_brick_base() * 22.0)
	var reward_gold: float = base_payout * decree_bonus
	var label: String = ""

	match kind:
		"balloon":
			reward_gold *= 1.35
			buff_gold_timer = maxf(buff_gold_timer, 20.0)
			label = "ROYAL TAX BALLOON! +%s G • 2.5× GOLD (20s)" % NumberFormatter.compact(reward_gold)
		"comet":
			reward_gold *= 1.15
			buff_crit_timer = maxf(buff_crit_timer, 15.0)
			label = "STARLIGHT COMET! +%s G • 100% CRITS (15s)" % NumberFormatter.compact(reward_gold)
		"airship":
			reward_gold *= 1.50
			buff_speed_timer = maxf(buff_speed_timer, 22.0)
			label = "SKY MERCHANT AIRSHIP! +%s G • 2× BUILD SPEED (22s)" % NumberFormatter.compact(reward_gold)
		_:
			buff_speed_timer = maxf(buff_speed_timer, 15.0)
			label = "ROYAL TREASURE! +%s G • 2× BUILD SPEED (15s)" % NumberFormatter.compact(reward_gold)

	gold += reward_gold
	lifetime_gold += reward_gold
	SfxPlayer.play_treasure_chime()
	sky_treasure_claimed.emit(label, reward_gold)
	state_changed.emit()
	return {"label": label, "gold": reward_gold}


func _lay_bricks_internal(count: int, is_crit: bool, screen_pos: Vector2, from_click: bool) -> void:
	if count <= 0:
		return

	var prev_courses: int = completed_courses
	var prev_stories: int = get_completed_stories()
	var prev_era: int = current_era_index
	var prev_loop: int = current_realm_loop

	total_bricks += count
	lifetime_bricks += count

	var combined_in_course: int = bricks_in_current_course + count
	var courses_gained: int = combined_in_course / TowerEras.BRICKS_PER_COURSE
	bricks_in_current_course = combined_in_course % TowerEras.BRICKS_PER_COURSE
	completed_courses += courses_gained

	var new_stories: int = get_completed_stories()
	var stories_gained: int = new_stories - prev_stories

	# Keystone rhythm tracker
	if next_brick_is_keystone:
		next_brick_is_keystone = false
		var freq: int = maxi(4, 11 - get_decree_level("decree_keystone"))
		keystone_countdown = freq
	else:
		keystone_countdown -= mini(count, 3)
		if keystone_countdown <= 0:
			next_brick_is_keystone = true

	# Gold calculation
	var per_brick: float = get_gold_per_brick_base()
	if from_click:
		per_brick *= get_click_gold_mult()
	var earned: float = per_brick * float(count)
	if is_crit:
		earned *= get_crit_multiplier()
	if courses_gained > 0:
		earned += float(courses_gained) * get_gold_per_brick_base() * 4.5 * get_completion_bonus_mult()
	if stories_gained > 0:
		earned += float(stories_gained) * get_gold_per_brick_base() * 18.0 * get_completion_bonus_mult()

	gold += earned
	lifetime_gold += earned

	var alt: float = get_altitude_m()
	if alt > highest_altitude_m:
		highest_altitude_m = alt

	var new_loop: int = TowerEras.get_loop_number(alt)
	if new_loop > prev_loop:
		current_realm_loop = new_loop
		if new_loop > highest_realm_loop:
			highest_realm_loop = new_loop
		var loop_crowns: int = 2 + new_loop
		royal_crowns += loop_crowns
		total_crowns_earned += loop_crowns
		SfxPlayer.play_realm_loop_fanfare()
		realm_loop_reached.emit(new_loop, loop_crowns)

	var new_era: int = TowerEras.get_era_index_for_altitude(alt)
	if new_era != prev_era:
		current_era_index = new_era
		era_changed.emit(new_era, TowerEras.ERAS[new_era])

	# Audio feedback
	if stories_gained > 0:
		SfxPlayer.play_story_complete()
	elif courses_gained > 0:
		var course_in_story: int = completed_courses % TowerEras.COURSES_PER_STORY
		SfxPlayer.play_course_complete(course_in_story)
	elif from_click:
		if is_crit:
			SfxPlayer.play_crit_chisel()
		else:
			SfxPlayer.play_brick_place(bricks_in_current_course)
	else:
		# Subtle softer tick for automated bricks (rate-limited inside SfxPlayer)
		SfxPlayer.play_auto_brick_soft()

	bricks_placed.emit(count, earned, is_crit, from_click, screen_pos, courses_gained > 0, stories_gained > 0)
	_check_chronicles()
	if from_click or courses_gained > 0 or prev_courses != completed_courses:
		state_changed.emit()


# ==============================================================================
# UPGRADE, BUILDER & ROYAL DECREE PURCHASING
# ==============================================================================

func get_upgrade_level(id: String) -> int:
	return int(upgrade_levels.get(id, 0))


func get_builder_level(id: String) -> int:
	return int(builder_levels.get(id, 0))


func get_decree_level(id: String) -> int:
	return int(decree_levels.get(id, 0))


func get_buy_count_target() -> int:
	match buy_multiplier_mode:
		0: return 1
		1: return 10
		2: return 25
		_: return -1 # MAX


func compute_bulk_purchase(base_cost: float, growth: float, current_lv: int) -> Dictionary:
	var target: int = get_buy_count_target()
	if target == 1:
		var c1: float = floor(base_cost * pow(growth, float(current_lv)))
		return {"qty": 1, "cost": c1, "can_afford": gold + 0.001 >= c1}

	if target > 1:
		var total: float = 0.0
		for i in range(target):
			total += floor(base_cost * pow(growth, float(current_lv + i)))
		return {"qty": target, "cost": total, "can_afford": gold + 0.001 >= total}

	# MAX mode: compute largest affordable batch (at least show qty=1 cost if unaffordable)
	var first_c: float = floor(base_cost * pow(growth, float(current_lv)))
	if gold + 0.001 < first_c:
		return {"qty": 1, "cost": first_c, "can_afford": false}
	var sum_c: float = 0.0
	var qty: int = 0
	while qty < 200:
		var nxt: float = floor(base_cost * pow(growth, float(current_lv + qty)))
		if sum_c + nxt > gold + 0.001:
			break
		sum_c += nxt
		qty += 1
	return {"qty": maxi(1, qty), "cost": sum_c, "can_afford": true}


func get_click_upgrade_quote(id: String) -> Dictionary:
	var def: Dictionary = _find_click_upgrade(id)
	if def.is_empty():
		return {"qty": 1, "cost": 0.0, "can_afford": false}
	return compute_bulk_purchase(float(def["base_cost"]), float(def["growth"]), get_upgrade_level(id))


func buy_click_upgrade(id: String) -> bool:
	var q: Dictionary = get_click_upgrade_quote(id)
	if not bool(q["can_afford"]):
		return false
	gold = maxf(0.0, gold - float(q["cost"]))
	upgrade_levels[id] = get_upgrade_level(id) + int(q["qty"])
	SfxPlayer.play_upgrade_buy()
	save_game()
	state_changed.emit()
	return true


func get_builder_quote(id: String) -> Dictionary:
	var def: Dictionary = _find_builder(id)
	if def.is_empty():
		return {"qty": 1, "cost": 0.0, "can_afford": false}
	return compute_bulk_purchase(float(def["base_cost"]), float(def["growth"]), get_builder_level(id))


func buy_builder(id: String) -> bool:
	var q: Dictionary = get_builder_quote(id)
	if not bool(q["can_afford"]):
		return false
	gold = maxf(0.0, gold - float(q["cost"]))
	builder_levels[id] = get_builder_level(id) + int(q["qty"])
	SfxPlayer.play_upgrade_buy()
	_check_chronicles()
	save_game()
	state_changed.emit()
	return true


func get_decree_cost(id: String) -> int:
	var def: Dictionary = _find_decree(id)
	if def.is_empty():
		return 999
	return int(def["base_cost"]) + get_decree_level(id) * int(def["step_cost"])


func buy_decree(id: String) -> bool:
	var cost: int = get_decree_cost(id)
	if royal_crowns < cost:
		return false
	royal_crowns -= cost
	decree_levels[id] = get_decree_level(id) + 1
	SfxPlayer.play_realm_loop_fanfare()
	save_game()
	state_changed.emit()
	return true


# ==============================================================================
# SPIRE CORONATION (OPTIONAL PRESTIGE -> HALL OF SPIRES)
# ==============================================================================

func can_crown_spire() -> bool:
	return get_altitude_m() >= 500.0


func get_pending_coronation_crowns() -> int:
	var alt: float = get_altitude_m()
	if alt < 500.0:
		return 0
	var base_c: int = int(floor(pow(alt / 240.0, 0.72)))
	var loop_bonus: int = maxi(0, current_realm_loop - 1) * 4
	return maxi(1, base_c + loop_bonus)


func perform_spire_coronation() -> Dictionary:
	if not can_crown_spire():
		return {}
	var gained: int = get_pending_coronation_crowns()
	var alt: float = get_altitude_m()
	var era: Dictionary = get_current_era()
	coronations_count += 1
	var record := {
		"title": "Citadel Spire %s" % NumberFormatter.to_roman(coronations_count),
		"altitude_m": alt,
		"bricks": total_bricks,
		"realm_loop": current_realm_loop,
		"era_name": String(era["name"]),
		"heraldry_id": active_heraldry_id,
	}
	hall_of_spires.push_front(record)
	if hall_of_spires.size() > 24:
		hall_of_spires.resize(24)

	royal_crowns += gained
	total_crowns_earned += gained

	# Reset current tower while preserving Crowns, Decrees, Chronicles, Styles & Hall of Spires
	gold = 0.0
	total_bricks = 0
	completed_courses = 0
	bricks_in_current_course = 0
	current_realm_loop = 1
	current_era_index = 0
	frenzy_charge = 0.0
	frenzy_active_timer = 0.0
	buff_speed_timer = 0.0
	buff_gold_timer = 0.0
	buff_crit_timer = 0.0
	_auto_brick_accum = 0.0

	for u in CLICK_UPGRADES:
		upgrade_levels[String(u["id"])] = 0
	for b in BUILDERS:
		builder_levels[String(b["id"])] = 0

	# Apply Foundation Endowment decree bonus
	var endow: int = get_decree_level("decree_start")
	if endow > 0:
		builder_levels["mason"] = endow * 5
		builder_levels["crane"] = endow * 2
		gold = float(endow) * 450.0

	SfxPlayer.play_realm_loop_fanfare()
	_check_chronicles()
	save_game()
	tower_crowned.emit(record, gained)
	state_changed.emit()
	return {"record": record, "crowns": gained}


# ==============================================================================
# CHRONICLES & STYLES
# ==============================================================================

func _check_chronicles() -> void:
	var stories: int = get_completed_stories()
	var alt: float = maxf(highest_altitude_m, get_altitude_m())
	for c in CHRONICLES:
		var cid: String = String(c["id"])
		if unlocked_chronicles.has(cid):
			continue
		var t: String = String(c["type"])
		var target: float = float(c["target"])
		var reached: bool = false
		match t:
			"lifetime_bricks": reached = float(lifetime_bricks) >= target
			"stories": reached = float(stories) >= target
			"altitude": reached = alt >= target
			"loop": reached = float(highest_realm_loop) >= target
			"clicks": reached = float(total_clicks) >= target
			"crits": reached = float(total_crits) >= target
			"frenzies": reached = float(total_frenzies) >= target
			"builder_dragon": reached = float(get_builder_level("dragon")) >= target
			"coronations": reached = float(coronations_count) >= target
		if reached:
			unlocked_chronicles[cid] = true
			SfxPlayer.play_treasure_chime()
			chronicle_unlocked.emit(c)


func is_heraldry_unlocked(h: Dictionary) -> bool:
	return maxf(highest_altitude_m, get_altitude_m()) >= float(h["unlock_m"])


func is_window_style_unlocked(w: Dictionary) -> bool:
	return maxf(highest_altitude_m, get_altitude_m()) >= float(w["unlock_m"])


func is_era_unlocked(era_idx: int) -> bool:
	if era_idx <= 0:
		return true
	if highest_realm_loop >= 2:
		return true
	return maxf(highest_altitude_m, get_altitude_m()) >= float(TowerEras.ERAS[era_idx]["start_m"])


func set_heraldry(id: String) -> void:
	active_heraldry_id = id
	save_game()
	style_changed.emit()


func set_window_style(id: String) -> void:
	active_window_style_id = id
	save_game()
	style_changed.emit()


func set_locked_era(era_idx: int) -> void:
	locked_era_index = era_idx
	save_game()
	style_changed.emit()


func notify_settings_changed() -> void:
	save_game()
	settings_changed.emit()


# ==============================================================================
# PERSISTENCE & OFFLINE PROGRESS
# ==============================================================================

func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("core", "gold", gold)
	cfg.set_value("core", "lifetime_gold", lifetime_gold)
	cfg.set_value("core", "total_bricks", total_bricks)
	cfg.set_value("core", "completed_courses", completed_courses)
	cfg.set_value("core", "bricks_in_current_course", bricks_in_current_course)
	cfg.set_value("core", "lifetime_bricks", lifetime_bricks)
	cfg.set_value("core", "total_clicks", total_clicks)
	cfg.set_value("core", "total_crits", total_crits)
	cfg.set_value("core", "total_frenzies", total_frenzies)
	cfg.set_value("core", "treasures_claimed", treasures_claimed)
	cfg.set_value("core", "highest_altitude_m", highest_altitude_m)
	cfg.set_value("core", "highest_realm_loop", highest_realm_loop)
	cfg.set_value("core", "royal_crowns", royal_crowns)
	cfg.set_value("core", "total_crowns_earned", total_crowns_earned)
	cfg.set_value("core", "coronations_count", coronations_count)
	cfg.set_value("core", "last_unix_time", int(Time.get_unix_time_from_system()))

	cfg.set_value("levels", "upgrades", upgrade_levels)
	cfg.set_value("levels", "builders", builder_levels)
	cfg.set_value("levels", "decrees", decree_levels)
	cfg.set_value("levels", "chronicles", unlocked_chronicles)
	cfg.set_value("spires", "hall", hall_of_spires)

	cfg.set_value("style", "heraldry", active_heraldry_id)
	cfg.set_value("style", "window", active_window_style_id)
	cfg.set_value("style", "locked_era", locked_era_index)

	cfg.set_value("settings", "sound_enabled", sound_enabled)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.set_value("settings", "wind_ambience_enabled", wind_ambience_enabled)
	cfg.set_value("settings", "screen_shake_enabled", screen_shake_enabled)
	cfg.set_value("settings", "high_detail_particles", high_detail_particles)
	cfg.set_value("settings", "auto_trigger_frenzy", auto_trigger_frenzy)
	cfg.set_value("settings", "buy_multiplier_mode", buy_multiplier_mode)

	cfg.save(SAVE_PATH)


func load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return

	gold = float(cfg.get_value("core", "gold", 0.0))
	lifetime_gold = float(cfg.get_value("core", "lifetime_gold", 0.0))
	total_bricks = int(cfg.get_value("core", "total_bricks", 0))
	completed_courses = int(cfg.get_value("core", "completed_courses", 0))
	bricks_in_current_course = int(cfg.get_value("core", "bricks_in_current_course", 0))
	lifetime_bricks = int(cfg.get_value("core", "lifetime_bricks", total_bricks))
	total_clicks = int(cfg.get_value("core", "total_clicks", 0))
	total_crits = int(cfg.get_value("core", "total_crits", 0))
	total_frenzies = int(cfg.get_value("core", "total_frenzies", 0))
	treasures_claimed = int(cfg.get_value("core", "treasures_claimed", 0))
	highest_altitude_m = float(cfg.get_value("core", "highest_altitude_m", get_altitude_m()))
	highest_realm_loop = maxi(1, int(cfg.get_value("core", "highest_realm_loop", 1)))
	royal_crowns = int(cfg.get_value("core", "royal_crowns", 0))
	total_crowns_earned = int(cfg.get_value("core", "total_crowns_earned", royal_crowns))
	coronations_count = int(cfg.get_value("core", "coronations_count", 0))

	var u_loaded: Variant = cfg.get_value("levels", "upgrades", {})
	if u_loaded is Dictionary:
		for k in u_loaded.keys():
			upgrade_levels[String(k)] = int(u_loaded[k])
	var b_loaded: Variant = cfg.get_value("levels", "builders", {})
	if b_loaded is Dictionary:
		for k in b_loaded.keys():
			builder_levels[String(k)] = int(b_loaded[k])
	var d_loaded: Variant = cfg.get_value("levels", "decrees", {})
	if d_loaded is Dictionary:
		for k in d_loaded.keys():
			decree_levels[String(k)] = int(d_loaded[k])
	var c_loaded: Variant = cfg.get_value("levels", "chronicles", {})
	if c_loaded is Dictionary:
		unlocked_chronicles = c_loaded.duplicate()

	var hall_loaded: Variant = cfg.get_value("spires", "hall", [])
	hall_of_spires.clear()
	if hall_loaded is Array:
		for item in hall_loaded:
			if item is Dictionary:
				hall_of_spires.append(item)

	active_heraldry_id = String(cfg.get_value("style", "heraldry", "crimson_lion"))
	active_window_style_id = String(cfg.get_value("style", "window", "adaptive"))
	locked_era_index = int(cfg.get_value("style", "locked_era", -1))

	sound_enabled = bool(cfg.get_value("settings", "sound_enabled", true))
	sfx_volume = float(cfg.get_value("settings", "sfx_volume", 0.85))
	wind_ambience_enabled = bool(cfg.get_value("settings", "wind_ambience_enabled", true))
	screen_shake_enabled = bool(cfg.get_value("settings", "screen_shake_enabled", true))
	high_detail_particles = bool(cfg.get_value("settings", "high_detail_particles", true))
	auto_trigger_frenzy = bool(cfg.get_value("settings", "auto_trigger_frenzy", false))
	buy_multiplier_mode = clampi(int(cfg.get_value("settings", "buy_multiplier_mode", 0)), 0, 3)

	current_realm_loop = TowerEras.get_loop_number(get_altitude_m())
	current_era_index = TowerEras.get_era_index_for_altitude(get_altitude_m())

	# Compute Offline Masonry Progress (up to 8 hours at 50% efficiency)
	var last_t: int = int(cfg.get_value("core", "last_unix_time", 0))
	var now_t: int = int(Time.get_unix_time_from_system())
	if last_t > 0 and now_t > last_t + 30:
		var elapsed: float = minf(float(now_t - last_t), 28800.0)
		var bps: float = get_auto_bricks_per_sec()
		if bps > 0.0:
			var offline_bricks: int = int(floor(bps * elapsed * 0.50))
			if offline_bricks > 0:
				var offline_gold: float = float(offline_bricks) * get_gold_per_brick_base() * 1.45
				total_bricks += offline_bricks
				lifetime_bricks += offline_bricks
				var comb: int = bricks_in_current_course + offline_bricks
				completed_courses += comb / TowerEras.BRICKS_PER_COURSE
				bricks_in_current_course = comb % TowerEras.BRICKS_PER_COURSE
				gold += offline_gold
				lifetime_gold += offline_gold
				var alt: float = get_altitude_m()
				highest_altitude_m = maxf(highest_altitude_m, alt)
				current_realm_loop = TowerEras.get_loop_number(alt)
				highest_realm_loop = maxi(highest_realm_loop, current_realm_loop)
				current_era_index = TowerEras.get_era_index_for_altitude(alt)
				pending_offline_report = {
					"seconds": int(elapsed),
					"bricks": offline_bricks,
					"gold": offline_gold,
				}


func reset_all_progress() -> void:
	gold = 0.0
	lifetime_gold = 0.0
	total_bricks = 0
	completed_courses = 0
	bricks_in_current_course = 0
	lifetime_bricks = 0
	total_clicks = 0
	total_crits = 0
	total_frenzies = 0
	treasures_claimed = 0
	highest_altitude_m = 0.0
	highest_realm_loop = 1
	current_realm_loop = 1
	current_era_index = 0
	royal_crowns = 0
	total_crowns_earned = 0
	coronations_count = 0
	hall_of_spires.clear()
	unlocked_chronicles.clear()
	frenzy_charge = 0.0
	frenzy_active_timer = 0.0
	buff_speed_timer = 0.0
	buff_gold_timer = 0.0
	buff_crit_timer = 0.0
	_auto_brick_accum = 0.0
	active_heraldry_id = "crimson_lion"
	active_window_style_id = "adaptive"
	locked_era_index = -1
	pending_offline_report.clear()
	_init_default_dicts()
	save_game()
	style_changed.emit()
	state_changed.emit()


func _find_click_upgrade(id: String) -> Dictionary:
	for u in CLICK_UPGRADES:
		if String(u["id"]) == id:
			return u
	return {}


func _find_builder(id: String) -> Dictionary:
	for b in BUILDERS:
		if String(b["id"]) == id:
			return b
	return {}


func _find_decree(id: String) -> Dictionary:
	for d in ROYAL_DECREES:
		if String(d["id"]) == id:
			return d
	return {}
