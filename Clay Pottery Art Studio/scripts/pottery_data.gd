extends Node
## Autoload singleton for "Clay Pottery Art Studio".
## Stores all 8 Artisan Orders (with target 3D silhouettes), 4 Clay types,
## 8 Glaze colors, 6 Ceramic Band Patterns, Studio Coins, unlock shop,
## and persistent Studio Shelf saves (user://pottery_studio_save.json).

const SAVE_PATH := "user://pottery_studio_save.json"
const PROFILE_RINGS := 36

# 4 Clay Materials (wet color -> fired bisque color!)
const CLAYS := [
	{
		"id": "terracotta",
		"name": "Warm Terracotta",
		"wet_col": Color(0.68, 0.34, 0.21),
		"fired_col": Color(0.82, 0.46, 0.30),
		"rough_wet": 0.44,
		"rough_fired": 0.68,
		"cost": 0,
		"desc": "Classic earthy Tuscan red clay — warm, forgiving & timeless.",
	},
	{
		"id": "porcelain",
		"name": "Ivory Porcelain",
		"wet_col": Color(0.76, 0.75, 0.72),
		"fired_col": Color(0.95, 0.93, 0.89),
		"rough_wet": 0.36,
		"rough_fired": 0.26,
		"cost": 140,
		"desc": "Silky translucent white clay that makes cobalt & gold glazes pop!",
	},
	{
		"id": "stoneware",
		"name": "Speckled Stoneware",
		"wet_col": Color(0.56, 0.50, 0.44),
		"fired_col": Color(0.74, 0.67, 0.59),
		"rough_wet": 0.50,
		"rough_fired": 0.58,
		"cost": 220,
		"desc": "Artisan toasted-oat stoneware favored by modern tea-ceremony potters.",
	},
	{
		"id": "obsidian",
		"name": "Obsidian Basalt",
		"wet_col": Color(0.24, 0.23, 0.26),
		"fired_col": Color(0.18, 0.18, 0.22),
		"rough_wet": 0.38,
		"rough_fired": 0.24,
		"cost": 360,
		"desc": "Rare volcanic dark clay — dramatic satin sheen for luxury commissions!",
	},
]

# 8 Rich Ceramic Glaze Colors
const GLAZES := [
	{"id": "natural", "name": "Clear Bisque", "col": Color(0.86, 0.68, 0.52), "cost": 0, "metallic": 0.0},
	{"id": "cobalt", "name": "Delft Cobalt", "col": Color(0.16, 0.34, 0.74), "cost": 0, "metallic": 0.05},
	{"id": "celadon", "name": "Celadon Jade", "col": Color(0.42, 0.74, 0.62), "cost": 0, "metallic": 0.05},
	{"id": "crimson", "name": "Crimson Lacquer", "col": Color(0.76, 0.16, 0.18), "cost": 0, "metallic": 0.08},
	{"id": "ochre", "name": "Sunburst Ochre", "col": Color(0.92, 0.66, 0.18), "cost": 80, "metallic": 0.12},
	{"id": "lavender", "name": "Lavender Mist", "col": Color(0.64, 0.50, 0.82), "cost": 120, "metallic": 0.08},
	{"id": "ink", "name": "Midnight Ink", "col": Color(0.13, 0.16, 0.24), "cost": 150, "metallic": 0.15},
	{"id": "gold", "name": "Royal Gold Lustre", "col": Color(0.96, 0.78, 0.24), "cost": 260, "metallic": 0.68},
]

# 6 Decorative 360° Ceramic Band Patterns
const PATTERNS := [
	{"id": "solid", "name": "Solid Glaze", "cost": 0},
	{"id": "stripes", "name": "Double Rim Stripe", "cost": 0},
	{"id": "dots", "name": "Pearl Polka Dots", "cost": 0},
	{"id": "waves", "name": "Ocean Waves", "cost": 90},
	{"id": "diamonds", "name": "Diamond Lattice", "cost": 140},
	{"id": "greek", "name": "Grecian Key", "cost": 200},
]

# 8 Handcrafted Artisan Orders (Classic iPod Pottery Commissions!)
const ORDERS := [
	{
		"id": 0,
		"name": "Cozy Tea Bowl",
		"client": "Master Kenji's Tea House",
		"note": "\"A wide, welcoming matcha bowl with a snug foot and gently curved walls.\"",
		"shape": "tea_bowl",
		"target_height": 0.88,
		"reward": 120,
	},
	{
		"id": 1,
		"name": "Classic Terracotta Vase",
		"client": "Elena's Flower Stall",
		"note": "\"A balanced everyday flower vase — rounded belly, graceful waist, and softly flared rim!\"",
		"shape": "classic_vase",
		"target_height": 1.62,
		"reward": 160,
	},
	{
		"id": 2,
		"name": "Round Belly Jug",
		"client": "Tavern Keeper Bram",
		"note": "\"Nice plump rounded belly to hold plenty of cider, tapering cleanly to a tight pouring neck.\"",
		"shape": "belly_jug",
		"target_height": 1.48,
		"reward": 195,
	},
	{
		"id": 3,
		"name": "Slender Ikebana Bud Vase",
		"client": "Florist Hana",
		"note": "\"Tall, delicate, and slender — a teardrop base rising into a narrow pencil neck for a single blossom.\"",
		"shape": "bud_vase",
		"target_height": 1.98,
		"reward": 230,
	},
	{
		"id": 4,
		"name": "Sunlit Garden Planter",
		"client": "Botanist Clara",
		"note": "\"Broad sturdy base widening outward to a bold collared rim for my prized ferns.\"",
		"shape": "planter",
		"target_height": 1.12,
		"reward": 250,
	},
	{
		"id": 5,
		"name": "Ceremonial Goblet Chalice",
		"client": "Grand Courtyard Gallery",
		"note": "\"A sculpted pedestal foot, super-thin hourglass stem, and a deep blooming chalice cup!\"",
		"shape": "goblet",
		"target_height": 1.72,
		"reward": 300,
	},
	{
		"id": 6,
		"name": "Grecian Amphora",
		"client": "Museum Curator Theo",
		"note": "\"An iconic tall museum amphora: narrow tapered foot, sweeping high shoulders, slim neck, and crowned lip.\"",
		"shape": "amphora",
		"target_height": 2.08,
		"reward": 360,
	},
	{
		"id": 7,
		"name": "Imperial Lotus Urn",
		"client": "Palace Conservatory",
		"note": "\"Our grand centerpiece — sculpted twin-swell lotus profile rising to a dramatic flared blossom mouth!\"",
		"shape": "lotus_urn",
		"target_height": 2.15,
		"reward": 460,
	},
]

# Persistent Player State
var coins: int = 80
var unlocked_clays: Dictionary = {"terracotta": true}
var unlocked_glazes: Dictionary = {"natural": true, "cobalt": true, "celadon": true, "crimson": true}
var unlocked_patterns: Dictionary = {"solid": true, "stripes": true, "dots": true}
var order_stars: Dictionary = {}   # str(order_id) -> int (1..3)
var order_best_pct: Dictionary = {} # str(order_id) -> int (0..100)
var shelf_pots: Array = []          # Saved custom 3D pottery dicts!


func _ready() -> void:
	load_progress()


static func sample_target_profile(shape_id: String) -> PackedFloat32Array:
	## Generates the exact 36-ring smooth target radius profile for any pottery commission!
	var arr := PackedFloat32Array()
	arr.resize(PROFILE_RINGS)
	for i in range(PROFILE_RINGS):
		var u: float = float(i) / float(PROFILE_RINGS - 1)
		var r: float = 0.45
		match shape_id:
			"tea_bowl":
				r = 0.36 + 0.48 * pow(sin(u * PI * 0.56), 0.72) + 0.04 * u
			"classic_vase":
				r = 0.34 + 0.34 * sin(u * PI * 0.92) - 0.16 * exp(-pow((u - 0.78) / 0.14, 2.0)) + 0.15 * maxf(0.0, (u - 0.82) / 0.18)
			"belly_jug":
				r = 0.38 + 0.46 * sin(u * PI * 0.82) - 0.30 * exp(-pow((u - 0.85) / 0.15, 2.0)) + 0.07 * maxf(0.0, (u - 0.90) / 0.10)
			"bud_vase":
				r = 0.28 + 0.34 * exp(-pow((u - 0.24) / 0.22, 2.0)) - 0.10 * smoothstep(0.45, 0.85, u) + 0.06 * maxf(0.0, (u - 0.88) / 0.12)
			"planter":
				r = 0.46 + 0.26 * u + 0.08 * exp(-pow((u - 0.90) / 0.08, 2.0))
			"goblet":
				var foot: float = 0.44 * exp(-pow(u / 0.12, 2.0))
				var cup: float = 0.54 * smoothstep(0.42, 0.72, u) * (0.85 + 0.20 * sin((u - 0.42) * PI * 1.4))
				r = maxf(0.14, 0.14 + foot + cup)
			"amphora":
				r = 0.24 + 0.50 * exp(-pow((u - 0.56) / 0.28, 2.0)) - 0.18 * exp(-pow((u - 0.84) / 0.11, 2.0)) + 0.16 * maxf(0.0, (u - 0.86) / 0.14)
			"lotus_urn":
				r = 0.34 + 0.36 * exp(-pow((u - 0.28) / 0.18, 2.0)) + 0.28 * exp(-pow((u - 0.66) / 0.16, 2.0)) - 0.14 * exp(-pow((u - 0.84) / 0.09, 2.0)) + 0.24 * maxf(0.0, (u - 0.85) / 0.15)
			_:
				r = 0.48 + 0.12 * sin(u * PI)
		arr[i] = clampf(r, 0.13, 0.95)
	return arr


static func make_raw_blob_profile() -> PackedFloat32Array:
	## Organic starting wet clay lump ready to be sculpted on the spinning wheel!
	var arr := PackedFloat32Array()
	arr.resize(PROFILE_RINGS)
	for i in range(PROFILE_RINGS):
		var u: float = float(i) / float(PROFILE_RINGS - 1)
		var base_r: float = 0.56 + 0.12 * sin(u * PI) - 0.14 * pow(u, 2.2)
		var lump: float = 0.024 * sin(u * 15.0 + 0.6) + 0.014 * cos(u * 23.0)
		arr[i] = clampf(base_r + lump, 0.16, 0.85)
	return arr


func get_clay(clay_id: String) -> Dictionary:
	for c in CLAYS:
		if String(c["id"]) == clay_id:
			return c
	return CLAYS[0]


func get_glaze(glaze_id: String) -> Dictionary:
	for g in GLAZES:
		if String(g["id"]) == glaze_id:
			return g
	return GLAZES[0]


func is_clay_unlocked(cid: String) -> bool:
	return bool(unlocked_clays.get(cid, false))


func is_glaze_unlocked(gid: String) -> bool:
	return bool(unlocked_glazes.get(gid, false))


func is_pattern_unlocked(pid: String) -> bool:
	return bool(unlocked_patterns.get(pid, false))


func buy_clay(cid: String) -> bool:
	var c: Dictionary = get_clay(cid)
	var cost: int = int(c["cost"])
	if is_clay_unlocked(cid) or coins < cost:
		return false
	coins -= cost
	unlocked_clays[cid] = true
	save_progress()
	return true


func buy_glaze(gid: String) -> bool:
	var g: Dictionary = get_glaze(gid)
	var cost: int = int(g["cost"])
	if is_glaze_unlocked(gid) or coins < cost:
		return false
	coins -= cost
	unlocked_glazes[gid] = true
	save_progress()
	return true


func buy_pattern(pid: String) -> bool:
	var cost: int = 0
	for p in PATTERNS:
		if String(p["id"]) == pid:
			cost = int(p["cost"])
			break
	if is_pattern_unlocked(pid) or coins < cost:
		return false
	coins -= cost
	unlocked_patterns[pid] = true
	save_progress()
	return true


func record_completed_pot(pot_entry: Dictionary, earned_coins: int, order_id: int, match_pct: int, stars: int) -> void:
	coins += earned_coins
	if order_id >= 0:
		var k: String = str(order_id)
		order_stars[k] = maxi(int(order_stars.get(k, 0)), stars)
		order_best_pct[k] = maxi(int(order_best_pct.get(k, 0)), match_pct)
	# Keep up to 16 custom masterpieces on the Studio Shelf (newest first!)
	shelf_pots.push_front(pot_entry)
	while shelf_pots.size() > 16:
		shelf_pots.pop_back()
	save_progress()


func save_progress() -> void:
	var data := {
		"coins": coins,
		"unlocked_clays": unlocked_clays,
		"unlocked_glazes": unlocked_glazes,
		"unlocked_patterns": unlocked_patterns,
		"order_stars": order_stars,
		"order_best_pct": order_best_pct,
		"shelf_pots": shelf_pots,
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
		coins = int(d.get("coins", 80))
		if d.get("unlocked_clays") is Dictionary: unlocked_clays = d["unlocked_clays"]
		if d.get("unlocked_glazes") is Dictionary: unlocked_glazes = d["unlocked_glazes"]
		if d.get("unlocked_patterns") is Dictionary: unlocked_patterns = d["unlocked_patterns"]
		if d.get("order_stars") is Dictionary: order_stars = d["order_stars"]
		if d.get("order_best_pct") is Dictionary: order_best_pct = d["order_best_pct"]
		if d.get("shelf_pots") is Array: shelf_pots = d["shelf_pots"]
