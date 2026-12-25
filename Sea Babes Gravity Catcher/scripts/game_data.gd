extends Node
## Autoload singleton storing all 6 Ocean Levels, all 8 Collectible Sea Babe Gallery CGs,
## unlock conditions, best ranks/speeds, and persistent save/load to user://sea_babes_save.json.

const SAVE_PATH := "user://sea_babes_save.json"

# 6 progressively deeper, faster, richer Isekai Ocean Stages!
const LEVELS := [
	{
		"id": 0,
		"name": "Sunlit Coral Shallows",
		"subtitle": "Stage 1 · Tropical Reef Drop",
		"depth_m": 650.0,
		"target_speed": 430.0,
		"s_rank_speed": 640.0,
		"babe_gallery_id": "babe_01",
		"top_col": Color(0.08, 0.54, 0.78),
		"mid_col": Color(0.04, 0.34, 0.58),
		"bot_col": Color(0.03, 0.22, 0.44),
		"accent_col": Color(1.0, 0.58, 0.32),
		"hazard_density": 0.85,
		"hazards": ["puffer", "coral"],
		"babe_speed": 155.0,
		"babe_radius": 68.0,
	},
	{
		"id": 1,
		"name": "Emerald Kelp Lagoon",
		"subtitle": "Stage 2 · Swaying Sea-Sprite Currents",
		"depth_m": 850.0,
		"target_speed": 480.0,
		"s_rank_speed": 700.0,
		"babe_gallery_id": "babe_02",
		"top_col": Color(0.06, 0.56, 0.62),
		"mid_col": Color(0.03, 0.36, 0.42),
		"bot_col": Color(0.02, 0.20, 0.28),
		"accent_col": Color(0.32, 0.96, 0.68),
		"hazard_density": 1.0,
		"hazards": ["puffer", "jelly", "coral"],
		"babe_speed": 190.0,
		"babe_radius": 64.0,
	},
	{
		"id": 2,
		"name": "Pearl Grotto Reef",
		"subtitle": "Stage 3 · Shimmering Treasure Trench",
		"depth_m": 1050.0,
		"target_speed": 530.0,
		"s_rank_speed": 760.0,
		"babe_gallery_id": "babe_03",
		"top_col": Color(0.10, 0.48, 0.76),
		"mid_col": Color(0.08, 0.28, 0.56),
		"bot_col": Color(0.06, 0.16, 0.38),
		"accent_col": Color(1.0, 0.84, 0.44),
		"hazard_density": 1.12,
		"hazards": ["puffer", "jelly", "mine", "coral"],
		"babe_speed": 225.0,
		"babe_radius": 62.0,
	},
	{
		"id": 3,
		"name": "Jellyfish Twilight Trench",
		"subtitle": "Stage 4 · Neon Bioluminescent Abyss",
		"depth_m": 1250.0,
		"target_speed": 580.0,
		"s_rank_speed": 820.0,
		"babe_gallery_id": "babe_04",
		"top_col": Color(0.10, 0.24, 0.54),
		"mid_col": Color(0.12, 0.12, 0.38),
		"bot_col": Color(0.08, 0.05, 0.24),
		"accent_col": Color(0.84, 0.48, 1.0),
		"hazard_density": 1.24,
		"hazards": ["jelly", "mine", "shark", "puffer"],
		"babe_speed": 255.0,
		"babe_radius": 60.0,
	},
	{
		"id": 4,
		"name": "Sunken Sakura Shrine",
		"subtitle": "Stage 5 · Celestial Koi Sanctuary",
		"depth_m": 1450.0,
		"target_speed": 630.0,
		"s_rank_speed": 880.0,
		"babe_gallery_id": "babe_05",
		"top_col": Color(0.16, 0.26, 0.52),
		"mid_col": Color(0.18, 0.12, 0.34),
		"bot_col": Color(0.12, 0.05, 0.20),
		"accent_col": Color(1.0, 0.42, 0.62),
		"hazard_density": 1.34,
		"hazards": ["jelly", "mine", "shark", "coral"],
		"babe_speed": 285.0,
		"babe_radius": 58.0,
	},
	{
		"id": 5,
		"name": "Abyssal Starlight Palace",
		"subtitle": "Stage 6 · Royal Shark Empress Depth",
		"depth_m": 1700.0,
		"target_speed": 680.0,
		"s_rank_speed": 940.0,
		"babe_gallery_id": "babe_06",
		"top_col": Color(0.06, 0.18, 0.46),
		"mid_col": Color(0.04, 0.10, 0.30),
		"bot_col": Color(0.02, 0.04, 0.18),
		"accent_col": Color(0.45, 0.86, 1.0),
		"hazard_density": 1.46,
		"hazards": ["puffer", "jelly", "mine", "shark", "coral"],
		"babe_speed": 315.0,
		"babe_radius": 56.0,
	},
]

# 8 Collectible Anime Sea Babe Gallery Images (6 Stage Sea Babes + 2 Special Bonus CGs!)
const GALLERY_ITEMS := [
	{
		"id": "babe_01",
		"name": "Marina",
		"title": "The Coral Koi Maiden",
		"rarity": "SR",
		"rarity_col": Color(1.0, 0.64, 0.28),
		"species": "Golden Coral Koi Mermaid",
		"depth_label": "650m · Sunlit Coral Shallows",
		"quote": "\"Whoa—you dove straight through the reef just to catch me?! Not bad, Isekai Fisher!\"",
		"hint": "Catch Marina at the bottom of Stage 1: Sunlit Coral Shallows.",
		"image": "res://assets/gallery/babe_01.png",
		"bonus": false,
	},
	{
		"id": "babe_02",
		"name": "Sirenelle",
		"title": "The Jade Sea-Sprite",
		"rarity": "SR",
		"rarity_col": Color(0.32, 0.96, 0.68),
		"species": "Emerald Kelp Siren",
		"depth_label": "850m · Emerald Kelp Lagoon",
		"quote": "\"Most fishers get tangled in my kelp forest... yet your net slipped right into my heart~\"",
		"hint": "Catch Sirenelle at the bottom of Stage 2: Emerald Kelp Lagoon.",
		"image": "res://assets/gallery/babe_02.png",
		"bonus": false,
	},
	{
		"id": "babe_03",
		"name": "Aurelia",
		"title": "The Golden Pearl Princess",
		"rarity": "SSR",
		"rarity_col": Color(1.0, 0.86, 0.36),
		"species": "Iridescent Pearl-Clam Maiden",
		"depth_label": "1050m · Pearl Grotto Reef",
		"quote": "\"A hero who rides the gravity slipstream at full speed? You've earned the rarest pearl in the sea!\"",
		"hint": "Catch Aurelia at the bottom of Stage 3: Pearl Grotto Reef.",
		"image": "res://assets/gallery/babe_03.png",
		"bonus": false,
	},
	{
		"id": "babe_04",
		"name": "Lumia",
		"title": "The Bioluminescent Jelly-Belle",
		"rarity": "SSR",
		"rarity_col": Color(0.84, 0.48, 1.0),
		"species": "Twilight Moon-Jelly Spirit",
		"depth_label": "1250m · Jellyfish Twilight Trench",
		"quote": "\"Eep! Your glowing net is even brighter than my lanterns... stay and watch the deep glow with me?\"",
		"hint": "Catch Lumia at the bottom of Stage 4: Jellyfish Twilight Trench.",
		"image": "res://assets/gallery/babe_04.png",
		"bonus": false,
	},
	{
		"id": "babe_05",
		"name": "Kiyomi",
		"title": "The Crimson Dragon-Koi Princess",
		"rarity": "UR",
		"rarity_col": Color(1.0, 0.36, 0.56),
		"species": "Celestial Dragon-Koi Royalty",
		"depth_label": "1450m · Sunken Sakura Shrine",
		"quote": "\"To pierce the sunken shrine with such blistering velocity—truly worthy of an Isekai legend!\"",
		"hint": "Catch Kiyomi at the bottom of Stage 5: Sunken Sakura Shrine.",
		"image": "res://assets/gallery/babe_05.png",
		"bonus": false,
	},
	{
		"id": "babe_06",
		"name": "Nereida",
		"title": "The Starlight Shark Empress",
		"rarity": "UR",
		"rarity_col": Color(0.42, 0.88, 1.0),
		"species": "Abyssal Sapphire Shark Empress",
		"depth_label": "1700m · Abyssal Starlight Palace",
		"quote": "\"Hmph... you actually outran my palace currents and caught an Empress? Don't let go now!\"",
		"hint": "Catch Nereida at the bottom of Stage 6: Abyssal Starlight Palace.",
		"image": "res://assets/gallery/babe_06.png",
		"bonus": false,
	},
	{
		"id": "babe_07",
		"name": "Sunset Beach Victory!",
		"title": "Marina & Sirenelle · Bonus CG",
		"rarity": "BONUS UR",
		"rarity_col": Color(1.0, 0.72, 0.34),
		"species": "Special Isekai Beach Episode CG",
		"depth_label": "0m · Golden Sunset Lagoon",
		"quote": "\"Cheers to the fastest Gravity Fisher in the seven fantasy seas! Next round's on us!\"",
		"hint": "BONUS UNLOCK: Earn an S-Rank catch on any 2 Ocean Stages!",
		"image": "res://assets/gallery/babe_07.png",
		"bonus": true,
	},
	{
		"id": "babe_08",
		"name": "Moonlit Lagoon Celebration",
		"title": "Lumia, Kiyomi & Nereida · Finale CG",
		"rarity": "SECRET UR",
		"rarity_col": Color(0.76, 0.68, 1.0),
		"species": "Complete Collection Grand Finale CG",
		"depth_label": "∞ · Enchanted Moonlit Hot-Spring Grotto",
		"quote": "\"All six Ocean Maidens answered your gravity net—welcome to the Moonlit Shrine, Master Fisher!\"",
		"hint": "SECRET UNLOCK: Catch all 6 Sea Babes across Stages 1–6!",
		"image": "res://assets/gallery/babe_08.png",
		"bonus": true,
	},
]

# Persistent Player Progress
var unlocked_gallery: Dictionary = {}   # id -> true
var level_records: Dictionary = {}      # str(level_id) -> {"best_speed": float, "best_score": int, "best_rank": String}
var highest_unlocked_level: int = 0
var total_catches: int = 0
var total_pearls: int = 0


func _ready() -> void:
	load_progress()


func get_gallery_item(gid: String) -> Dictionary:
	for item in GALLERY_ITEMS:
		if String(item["id"]) == gid:
			return item
	return GALLERY_ITEMS[0]


func is_gallery_unlocked(gid: String) -> bool:
	return bool(unlocked_gallery.get(gid, false))


func unlocked_gallery_count() -> int:
	var c: int = 0
	for item in GALLERY_ITEMS:
		if is_gallery_unlocked(String(item["id"])):
			c += 1
	return c


func is_level_unlocked(lvl_id: int) -> bool:
	return lvl_id <= highest_unlocked_level


func get_level_record(lvl_id: int) -> Dictionary:
	return level_records.get(str(lvl_id), {})


func count_s_ranks() -> int:
	var c: int = 0
	for i in range(LEVELS.size()):
		var rec: Dictionary = get_level_record(i)
		if String(rec.get("best_rank", "")) == "S":
			c += 1
	return c


func count_story_babes_caught() -> int:
	var c: int = 0
	for i in range(6):
		var gid: String = String(LEVELS[i]["babe_gallery_id"])
		if is_gallery_unlocked(gid):
			c += 1
	return c


func _rank_value(r: String) -> int:
	match r:
		"S": return 4
		"A": return 3
		"B": return 2
		"C": return 1
		_: return 0


func record_catch(lvl_id: int, impact_speed: float, score: int, pearls: int, rank: String) -> Array[String]:
	## Records a successful Sea Babe catch, unlocks next stage & checks both Main + Bonus Gallery unlocks.
	## Returns an Array[String] of newly unlocked gallery IDs!
	var newly_unlocked: Array[String] = []
	var lvl: Dictionary = LEVELS[clampi(lvl_id, 0, LEVELS.size() - 1)]
	var gid: String = String(lvl["babe_gallery_id"])

	total_catches += 1
	total_pearls += pearls

	if not is_gallery_unlocked(gid):
		unlocked_gallery[gid] = true
		newly_unlocked.append(gid)

	# Unlock next ocean stage
	if lvl_id + 1 < LEVELS.size() and highest_unlocked_level < lvl_id + 1:
		highest_unlocked_level = lvl_id + 1

	# Update stage record
	var key: String = str(lvl_id)
	var rec: Dictionary = level_records.get(key, {"best_speed": 0.0, "best_score": 0, "best_rank": ""})
	if impact_speed > float(rec.get("best_speed", 0.0)):
		rec["best_speed"] = impact_speed
	if score > int(rec.get("best_score", 0)):
		rec["best_score"] = score
	if _rank_value(rank) > _rank_value(String(rec.get("best_rank", ""))):
		rec["best_rank"] = rank
	level_records[key] = rec

	# Check Bonus CG #1: S-Rank on any 2 levels!
	if not is_gallery_unlocked("babe_07") and count_s_ranks() >= 2:
		unlocked_gallery["babe_07"] = true
		newly_unlocked.append("babe_07")

	# Check Secret Finale CG #2: Catch all 6 Sea Babes!
	if not is_gallery_unlocked("babe_08") and count_story_babes_caught() >= 6:
		unlocked_gallery["babe_08"] = true
		newly_unlocked.append("babe_08")

	save_progress()
	return newly_unlocked


func save_progress() -> void:
	var data := {
		"unlocked_gallery": unlocked_gallery,
		"level_records": level_records,
		"highest_unlocked_level": highest_unlocked_level,
		"total_catches": total_catches,
		"total_pearls": total_pearls,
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
		if d.get("unlocked_gallery") is Dictionary:
			unlocked_gallery = d["unlocked_gallery"]
		if d.get("level_records") is Dictionary:
			level_records = d["level_records"]
		highest_unlocked_level = clampi(int(d.get("highest_unlocked_level", 0)), 0, LEVELS.size() - 1)
		total_catches = int(d.get("total_catches", 0))
		total_pearls = int(d.get("total_pearls", 0))


func reset_progress() -> void:
	unlocked_gallery.clear()
	level_records.clear()
	highest_unlocked_level = 0
	total_catches = 0
	total_pearls = 0
	save_progress()
