extends Node
## Autoload singleton for "Fairy Collector: Gallery in Bottles".
## Stores all 3 Enchanted Glades (Realms), all 5 Unique Collectible Bottled Fairies,
## flight personalities, Apothecary Bottle Shelf progress, and persistent JSON save/load.

const SAVE_PATH := "user://fairy_collector_save.json"

# 3 Enchanted Realms (featuring 5 unique collectible Bottled Fairies!)
const REALMS := [
	{
		"id": 0,
		"name": "Sunlit Blossom Meadow",
		"subtitle": "Realm I · Warm Cherry-Petal & Golden Nectar Breeze",
		"sky_top": Color(0.18, 0.24, 0.46),
		"sky_bot": Color(0.56, 0.34, 0.48),
		"meadow_col": Color(0.16, 0.30, 0.24),
		"accent": Color(1.0, 0.68, 0.82),
		"fairy_ids": ["fairy_01", "fairy_02"],
		"thorn_count": 2,
		"desc": "Glide your open glass bottle through floating cherry petals to scoop up Petalina & Honeybell!",
	},
	{
		"id": 1,
		"name": "Emerald Moonlit Hollow",
		"subtitle": "Realm II · Misty Ferns & Glowing Moonflowers",
		"sky_top": Color(0.06, 0.16, 0.26),
		"sky_bot": Color(0.10, 0.36, 0.36),
		"meadow_col": Color(0.07, 0.22, 0.18),
		"accent": Color(0.42, 0.96, 0.78),
		"fairy_ids": ["fairy_03", "fairy_04"],
		"thorn_count": 3,
		"desc": "Swift emerald dragonfly wings and glowing moonflower spirits weave past drifting Bramble Wisps!",
	},
	{
		"id": 2,
		"name": "Starlight Queen's Sanctuary",
		"subtitle": "Realm III · Aurora Waterfall & Sovereign Fairy Court",
		"sky_top": Color(0.04, 0.05, 0.18),
		"sky_bot": Color(0.20, 0.14, 0.42),
		"meadow_col": Color(0.07, 0.09, 0.24),
		"accent": Color(1.0, 0.88, 0.42),
		"fairy_ids": ["fairy_05", "fairy_04", "fairy_02"],
		"thorn_count": 4,
		"desc": "Beneath the shimmering aurora waterfall glides Aurelia, the Sovereign Fairy Queen, escorted by her court!",
	},
]

# 5 Unique Collectible Bottled Fairies for the Apothecary Gallery Shelf!
const FAIRIES := [
	{
		"id": "fairy_01",
		"name": "Petalina",
		"title": "Cherry-Blossom Fairy",
		"rarity": "SR",
		"col": Color(1.0, 0.62, 0.80),
		"wing_col": Color(1.0, 0.82, 0.92),
		"realm_idx": 0,
		"realm_name": "Sunlit Blossom Meadow",
		"pattern": "loop",
		"speed": 175.0,
		"points": 250,
		"magic": "Sakura Petal Breeze",
		"quote": "\"Kyaa~! You actually scooped me right out of mid-air! This bottle smells like warm cherry blossoms~\"",
		"hint": "Fluttering in Realm I: Sunlit Blossom Meadow",
		"image": "res://assets/gallery/fairy_01.png",
	},
	{
		"id": "fairy_02",
		"name": "Honeybell",
		"title": "Golden Sun-Nectar Fairy",
		"rarity": "SR",
		"col": Color(1.0, 0.80, 0.28),
		"wing_col": Color(1.0, 0.94, 0.62),
		"realm_idx": 0,
		"realm_name": "Sunlit Blossom Meadow",
		"pattern": "figure8",
		"speed": 200.0,
		"points": 320,
		"magic": "Sunbeam Honey Dew",
		"quote": "\"Heehee! Only a super-smooth collector could catch my figure-eight swoop — save me some nectar!\"",
		"hint": "Fluttering in Realm I: Sunlit Blossom Meadow",
		"image": "res://assets/gallery/fairy_02.png",
	},
	{
		"id": "fairy_03",
		"name": "Sylphie",
		"title": "Emerald Dewdrop Fairy",
		"rarity": "SSR",
		"col": Color(0.36, 0.96, 0.66),
		"wing_col": Color(0.76, 1.0, 0.88),
		"realm_idx": 1,
		"realm_name": "Emerald Moonlit Hollow",
		"pattern": "glide",
		"speed": 235.0,
		"points": 420,
		"magic": "Whispering Leaf Current",
		"quote": "\"Oh my—a cozy terrarium bottle with fresh clover? Maybe I don't mind staying on your shelf after all!\"",
		"hint": "Fluttering in Realm II: Emerald Moonlit Hollow",
		"image": "res://assets/gallery/fairy_03.png",
	},
	{
		"id": "fairy_04",
		"name": "Lumina",
		"title": "Moonflower Glow Fairy",
		"rarity": "SSR",
		"col": Color(0.46, 0.92, 1.0),
		"wing_col": Color(0.84, 0.98, 1.0),
		"realm_idx": 1,
		"realm_name": "Emerald Moonlit Hollow",
		"pattern": "spiral",
		"speed": 255.0,
		"points": 520,
		"magic": "Lunar Lantern Shimmer",
		"quote": "\"My wings shine even brighter through your crystal glass... let me light up your midnight shelf~\"",
		"hint": "Fluttering in Realm II: Emerald Moonlit Hollow",
		"image": "res://assets/gallery/fairy_04.png",
	},
	{
		"id": "fairy_05",
		"name": "Aurelia",
		"title": "Sovereign Fairy Queen",
		"rarity": "SECRET UR",
		"col": Color(1.0, 0.86, 0.42),
		"wing_col": Color(1.0, 0.96, 0.86),
		"realm_idx": 2,
		"realm_name": "Starlight Queen's Sanctuary",
		"pattern": "queen",
		"speed": 295.0,
		"points": 1000,
		"magic": "Prismatic Aurora Crown",
		"quote": "\"Splendidly caught, Master Collector! To hold the Fairy Queen in crystal glass is the rarest honor in the realm!\"",
		"hint": "Royal Sovereign in Realm III: Starlight Queen's Sanctuary",
		"image": "res://assets/gallery/fairy_05.png",
	},
]

# Persistent Collection Data
var caught_counts: Dictionary = {}  # fairy_id -> int
var total_score: int = 0
var best_combo: int = 0


func _ready() -> void:
	load_progress()


func get_fairy(fid: String) -> Dictionary:
	for f in FAIRIES:
		if String(f["id"]) == fid:
			return f
	return FAIRIES[0]


func is_caught(fid: String) -> bool:
	return int(caught_counts.get(fid, 0)) > 0


func get_catch_count(fid: String) -> int:
	return int(caught_counts.get(fid, 0))


func caught_unique_count() -> int:
	var c: int = 0
	for f in FAIRIES:
		if is_caught(String(f["id"])):
			c += 1
	return c


func is_realm_unlocked(realm_idx: int) -> bool:
	if realm_idx <= 0:
		return true
	var prev_r: Dictionary = REALMS[realm_idx - 1]
	var fids: Array = prev_r["fairy_ids"]
	for fid in fids:
		if is_caught(String(fid)):
			return true
	return false


func record_fairy_catch(fid: String, pts: int, combo: int) -> bool:
	var was_new: bool = not is_caught(fid)
	caught_counts[fid] = get_catch_count(fid) + 1
	total_score += pts
	best_combo = maxi(best_combo, combo)
	save_progress()
	return was_new


func save_progress() -> void:
	var data := {
		"caught_counts": caught_counts,
		"total_score": total_score,
		"best_combo": best_combo,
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
		if d.get("caught_counts") is Dictionary:
			caught_counts = d["caught_counts"]
		total_score = int(d.get("total_score", 0))
		best_combo = int(d.get("best_combo", 0))
