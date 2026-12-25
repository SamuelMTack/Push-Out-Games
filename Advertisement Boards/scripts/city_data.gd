extends Node
## Autoload singleton for "Mega Advertiser City Builder: Advertisement Boards".
## Stores all 4 Advertisement Board upgrade tiers, all 6 distinct City Campaign Levels,
## Infinity Mode configuration, point-based upgrade thresholds, and persistent JSON save data.

const SAVE_PATH := "user://ad_boards_save.json"

# 4 Visual & Mechanical Advertisement Board Tiers (upgraded as you hit Point Milestones!)
const BOARD_TIERS := [
	{
		"tier": 1,
		"name": "Street Ad Sign",
		"radius_tiles": 2.15,
		"mult": 1.0,
		"scan_cd": 2.4,
		"col": Color(1.0, 0.78, 0.36),
		"sprite": "res://assets/sprites/board_t1.png",
		"desc": "Starter wooden ad sign — scores nearby cars & pedestrians.",
	},
	{
		"tier": 2,
		"name": "LED Lightbox Board",
		"radius_tiles": 2.85,
		"mult": 1.85,
		"scan_cd": 2.1,
		"col": Color(0.36, 0.92, 1.0),
		"sprite": "res://assets/sprites/board_t2.png",
		"desc": "Bright cyan LED display — wider street reach & 1.85x points!",
	},
	{
		"tier": 3,
		"name": "Giant Neon Billboard",
		"radius_tiles": 3.60,
		"mult": 3.0,
		"scan_cd": 1.85,
		"col": Color(1.0, 0.42, 0.82),
		"sprite": "res://assets/sprites/board_t3.png",
		"desc": "Towering neon marquee — huge coverage, 3.0x points & buzz aura!",
	},
	{
		"tier": 4,
		"name": "MEGA HOLO-TOWER",
		"radius_tiles": 4.45,
		"mult": 4.8,
		"scan_cd": 1.6,
		"col": Color(1.0, 0.90, 0.32),
		"sprite": "res://assets/sprites/board_t4.png",
		"desc": "MAX TIER! City-block hologram beams — 4.8x points on EVERY passerby!",
	},
]

# 6 Distinct Randomly Generated & Randomly Growing City Levels!
const LEVELS := [
	{
		"id": 0,
		"name": "Sunny Suburbia",
		"subtitle": "Level 1 · Cozy Growing Crossroads",
		"target_points": 1600,
		"star2_points": 2400,
		"star3_points": 3400,
		"time_limit": 90.0,
		"start_boards": 4,
		"growth_interval": 4.8,
		"start_roads": 14,
		"has_river": false,
		"river_bridges": 0,
		"rush_interval": 36.0,
		"upgrade_base": 220,
		"upgrade_step": 340,
		"theme": "day",
		"ground_col": Color(0.24, 0.46, 0.28),
		"grass_alt": Color(0.21, 0.42, 0.25),
		"accent": Color(1.0, 0.78, 0.32),
		"desc": "A sunny starter town expanding block by block. Place 4 boards at busy junctions!",
	},
	{
		"id": 1,
		"name": "Riverside Crossing",
		"subtitle": "Level 2 · Twin Bridges Traffic Bottleneck",
		"target_points": 3200,
		"star2_points": 4600,
		"star3_points": 6200,
		"time_limit": 105.0,
		"start_boards": 5,
		"growth_interval": 4.2,
		"start_roads": 18,
		"has_river": true,
		"river_bridges": 2,
		"rush_interval": 34.0,
		"upgrade_base": 320,
		"upgrade_step": 460,
		"theme": "day",
		"ground_col": Color(0.20, 0.44, 0.32),
		"grass_alt": Color(0.18, 0.40, 0.29),
		"accent": Color(0.36, 0.88, 1.0),
		"desc": "A winding river channels commuters across 2 bridges — prime territory for upgraded billboards!",
	},
	{
		"id": 2,
		"name": "Midtown Plaza",
		"subtitle": "Level 3 · Booming Pedestrian & Subway District",
		"target_points": 5400,
		"star2_points": 7600,
		"star3_points": 10000,
		"time_limit": 115.0,
		"start_boards": 5,
		"growth_interval": 3.6,
		"start_roads": 22,
		"has_river": false,
		"river_bridges": 0,
		"rush_interval": 30.0,
		"upgrade_base": 420,
		"upgrade_step": 620,
		"theme": "dusk",
		"ground_col": Color(0.22, 0.30, 0.36),
		"grass_alt": Color(0.19, 0.27, 0.33),
		"accent": Color(1.0, 0.56, 0.36),
		"desc": "Sunset shopping plazas & subway hubs erupt rapidly — capture dense foot traffic and taxis!",
	},
	{
		"id": 3,
		"name": "Harbor Causeway",
		"subtitle": "Level 4 · Express Bus & Waterfront Boom",
		"target_points": 8200,
		"star2_points": 11400,
		"star3_points": 14800,
		"time_limit": 125.0,
		"start_boards": 6,
		"growth_interval": 3.2,
		"start_roads": 24,
		"has_river": true,
		"river_bridges": 3,
		"rush_interval": 28.0,
		"upgrade_base": 520,
		"upgrade_step": 780,
		"theme": "dusk",
		"ground_col": Color(0.16, 0.32, 0.38),
		"grass_alt": Color(0.14, 0.28, 0.34),
		"accent": Color(0.45, 0.96, 0.78),
		"desc": "Three river crossings feed packed Express Buses across a rapidly growing harbor skyline.",
	},
	{
		"id": 4,
		"name": "Rush-Hour Megalopolis",
		"subtitle": "Level 5 · Hyper-Growth Skyline & Double Rush",
		"target_points": 12000,
		"star2_points": 16500,
		"star3_points": 21500,
		"time_limit": 135.0,
		"start_boards": 6,
		"growth_interval": 2.7,
		"start_roads": 28,
		"has_river": false,
		"river_bridges": 0,
		"rush_interval": 24.0,
		"upgrade_base": 650,
		"upgrade_step": 960,
		"theme": "night",
		"ground_col": Color(0.12, 0.16, 0.24),
		"grass_alt": Color(0.10, 0.14, 0.21),
		"accent": Color(1.0, 0.42, 0.82),
		"desc": "Skyscrapers sprout every few seconds as fierce Rush Hour waves flood the neon avenues!",
	},
	{
		"id": 5,
		"name": "Cyber-Capital Apex",
		"subtitle": "Level 6 · Mega Advertiser Grand Championship",
		"target_points": 17500,
		"star2_points": 24000,
		"star3_points": 32000,
		"time_limit": 150.0,
		"start_boards": 7,
		"growth_interval": 2.3,
		"start_roads": 30,
		"has_river": true,
		"river_bridges": 3,
		"rush_interval": 22.0,
		"upgrade_base": 780,
		"upgrade_step": 1150,
		"theme": "night",
		"ground_col": Color(0.09, 0.12, 0.22),
		"grass_alt": Color(0.08, 0.10, 0.19),
		"accent": Color(1.0, 0.88, 0.34),
		"desc": "The ultimate nocturnal metropolis — evolve your limited boards into Mega Holo-Towers!",
	},
]

const INFINITY_CONFIG := {
	"id": -1,
	"name": "Infinity Mega-City",
	"subtitle": "∞ Endless Mode · Grow Forever & Unlock Bonus Boards!",
	"target_points": 0,
	"time_limit": 0.0,
	"start_boards": 4,
	"growth_interval": 3.4,
	"start_roads": 15,
	"has_river": true,
	"river_bridges": 2,
	"rush_interval": 32.0,
	"upgrade_base": 260,
	"upgrade_step": 440,
	"theme": "night",
	"ground_col": Color(0.11, 0.17, 0.25),
	"grass_alt": Color(0.09, 0.15, 0.22),
	"accent": Color(0.42, 0.94, 1.0),
	"desc": "No timer! Watch a tiny crossroads grow into a sprawling endless skyline. Every 2nd Point Milestone grants +1 extra Advertisement Board!",
}

# Persistent progress
var highest_unlocked_level: int = 0
var level_records: Dictionary = {}  # str(id) -> {"best_score": int, "stars": int}
var infinity_best_score: int = 0
var infinity_best_impressions: int = 0
var total_lifetime_points: int = 0


func _ready() -> void:
	load_progress()


func get_tier_info(tier: int) -> Dictionary:
	return BOARD_TIERS[clampi(tier - 1, 0, BOARD_TIERS.size() - 1)]


func is_level_unlocked(lvl_id: int) -> bool:
	return lvl_id <= highest_unlocked_level


func get_level_record(lvl_id: int) -> Dictionary:
	return level_records.get(str(lvl_id), {})


func record_level_victory(lvl_id: int, score: int) -> int:
	var lv: Dictionary = LEVELS[clampi(lvl_id, 0, LEVELS.size() - 1)]
	var stars: int = 1
	if score >= int(lv["star3_points"]):
		stars = 3
	elif score >= int(lv["star2_points"]):
		stars = 2
	var key: String = str(lvl_id)
	var rec: Dictionary = level_records.get(key, {"best_score": 0, "stars": 0})
	rec["best_score"] = maxi(int(rec.get("best_score", 0)), score)
	rec["stars"] = maxi(int(rec.get("stars", 0)), stars)
	level_records[key] = rec
	if lvl_id + 1 < LEVELS.size() and highest_unlocked_level < lvl_id + 1:
		highest_unlocked_level = lvl_id + 1
	total_lifetime_points += score
	save_progress()
	return stars


func record_infinity_run(score: int, impressions: int) -> void:
	if score > infinity_best_score:
		infinity_best_score = score
	if impressions > infinity_best_impressions:
		infinity_best_impressions = impressions
	total_lifetime_points += score
	save_progress()


func save_progress() -> void:
	var data := {
		"highest_unlocked_level": highest_unlocked_level,
		"level_records": level_records,
		"infinity_best_score": infinity_best_score,
		"infinity_best_impressions": infinity_best_impressions,
		"total_lifetime_points": total_lifetime_points,
	}
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


func load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		var d: Dictionary = parsed as Dictionary
		highest_unlocked_level = clampi(int(d.get("highest_unlocked_level", 0)), 0, LEVELS.size() - 1)
		if d.get("level_records") is Dictionary:
			level_records = d["level_records"]
		infinity_best_score = int(d.get("infinity_best_score", 0))
		infinity_best_impressions = int(d.get("infinity_best_impressions", 0))
		total_lifetime_points = int(d.get("total_lifetime_points", 0))
