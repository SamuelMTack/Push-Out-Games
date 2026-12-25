extends Node
## Autoload singleton for "Leaf Scrapbook".
## Stores all 4 Seasonal Wind Groves, all 12 Botanical Leaf Specimens (Latin names,
## poetic journal notes, rarities, washi tape styles), preservation grades, and
## persistent Album saves to user://leaf_scrapbook_save.json.

const SAVE_PATH := "user://leaf_scrapbook_save.json"

# 4 Seasonal Wind Groves (each corresponds to 1 Double-Page Spread in your Scrapbook Album!)
const GROVES := [
	{
		"id": 0,
		"name": "Sunlit Maple Meadow",
		"season": "Early Autumn · Spread I",
		"sky_top": Color(0.28, 0.50, 0.72),
		"sky_bot": Color(0.95, 0.76, 0.52),
		"hill_col": Color(0.56, 0.34, 0.18),
		"grass_col": Color(0.38, 0.28, 0.14),
		"accent": Color(0.96, 0.56, 0.24),
		"leaf_ids": ["leaf_01", "leaf_02", "leaf_03"],
		"wind_base": 150.0,
		"journal": "\"Crisp October sun warms the ridge while crimson maples and amber oaks spin down in joyful spirals.\"",
	},
	{
		"id": 1,
		"name": "Whispering Willow Creek",
		"season": "Golden Breeze · Spread II",
		"sky_top": Color(0.24, 0.54, 0.62),
		"sky_bot": Color(0.94, 0.88, 0.60),
		"hill_col": Color(0.28, 0.46, 0.30),
		"grass_col": Color(0.20, 0.36, 0.22),
		"accent": Color(0.98, 0.82, 0.28),
		"leaf_ids": ["leaf_04", "leaf_05", "leaf_06"],
		"wind_base": 180.0,
		"journal": "\"Along the creek bank, golden ginkgo fans float like tiny paper lanterns beside lucky meadow clover.\"",
	},
	{
		"id": 2,
		"name": "Cherry Blossom Hillside",
		"season": "Spring Zephyr · Spread III",
		"sky_top": Color(0.40, 0.60, 0.86),
		"sky_bot": Color(0.98, 0.82, 0.88),
		"hill_col": Color(0.34, 0.54, 0.36),
		"grass_col": Color(0.24, 0.44, 0.28),
		"accent": Color(0.98, 0.58, 0.74),
		"leaf_ids": ["leaf_07", "leaf_08", "leaf_09"],
		"wind_base": 205.0,
		"journal": "\"Warm April gusts lift blush sakura leaves, woodland ferns, and fragrant silver eucalyptus across the hillside.\"",
	},
	{
		"id": 3,
		"name": "Twilight Moonwood",
		"season": "Starlit Zephyr · Spread IV",
		"sky_top": Color(0.08, 0.10, 0.26),
		"sky_bot": Color(0.30, 0.18, 0.42),
		"hill_col": Color(0.12, 0.16, 0.26),
		"grass_col": Color(0.08, 0.12, 0.20),
		"accent": Color(0.98, 0.86, 0.42),
		"leaf_ids": ["leaf_10", "leaf_11", "leaf_12"],
		"wind_base": 230.0,
		"journal": "\"Only beneath a silver twilight wind do crimson Japanese maples and mythical Starlight Sycamores drift free.\"",
	},
]

# 12 Handcrafted Botanical Pressed-Leaf Specimens!
const LEAVES := [
	{
		"id": "leaf_01",
		"name": "Scarlet Sugar Maple",
		"latin": "Acer saccharum",
		"rarity": "Common",
		"rarity_col": Color(0.86, 0.32, 0.24),
		"tape_col": Color(0.88, 0.64, 0.46, 0.82),
		"grove_idx": 0,
		"weight": 55,
		"points": 100,
		"note": "Five bold crimson points warm with golden veins — the unmistakable herald of autumn winds.",
		"image": "res://assets/leaves/leaf_01.png",
	},
	{
		"id": "leaf_02",
		"name": "Amber White Oak",
		"latin": "Quercus alba",
		"rarity": "Uncommon",
		"rarity_col": Color(0.82, 0.50, 0.20),
		"tape_col": Color(0.56, 0.72, 0.58, 0.82),
		"grove_idx": 0,
		"weight": 32,
		"points": 160,
		"note": "Deeply scalloped honey-brown lobes that rustle softly long after the other trees sleep.",
		"image": "res://assets/leaves/leaf_02.png",
	},
	{
		"id": "leaf_03",
		"name": "Sun-Gilded Birch",
		"latin": "Betula pendula",
		"rarity": "Rare",
		"rarity_col": Color(0.94, 0.72, 0.18),
		"tape_col": Color(0.96, 0.82, 0.44, 0.86),
		"grove_idx": 0,
		"weight": 15,
		"points": 280,
		"note": "A shimmering gold-speckled teardrop that flutters high on sunlit updrafts like spun foil.",
		"image": "res://assets/leaves/leaf_03.png",
	},
	{
		"id": "leaf_04",
		"name": "Golden Ginkgo Fan",
		"latin": "Ginkgo biloba",
		"rarity": "Common",
		"rarity_col": Color(0.92, 0.74, 0.16),
		"tape_col": Color(0.62, 0.76, 0.86, 0.82),
		"grove_idx": 1,
		"weight": 54,
		"points": 120,
		"note": "Ancient pleated fan of radiant saffron yellow — its fine radiating veins press flat like silk.",
		"image": "res://assets/leaves/leaf_04.png",
	},
	{
		"id": "leaf_05",
		"name": "Silver Weeping Willow",
		"latin": "Salix babylonica",
		"rarity": "Uncommon",
		"rarity_col": Color(0.36, 0.68, 0.52),
		"tape_col": Color(0.82, 0.76, 0.62, 0.82),
		"grove_idx": 1,
		"weight": 32,
		"points": 180,
		"note": "A slender, arching ribbon of pale sage that glides swiftly along the creek's breeze.",
		"image": "res://assets/leaves/leaf_05.png",
	},
	{
		"id": "leaf_06",
		"name": "Four-Leaf Meadow Clover",
		"latin": "Trifolium repens",
		"rarity": "Rare",
		"rarity_col": Color(0.24, 0.72, 0.38),
		"tape_col": Color(0.94, 0.82, 0.46, 0.86),
		"grove_idx": 1,
		"weight": 14,
		"points": 320,
		"note": "Four symmetrical emerald hearts — pressed between parchment pages for lifelong good fortune.",
		"image": "res://assets/leaves/leaf_06.png",
	},
	{
		"id": "leaf_07",
		"name": "Sakura Blossom Leaf",
		"latin": "Prunus serrulata",
		"rarity": "Common",
		"rarity_col": Color(0.92, 0.44, 0.64),
		"tape_col": Color(0.94, 0.72, 0.80, 0.82),
		"grove_idx": 2,
		"weight": 54,
		"points": 140,
		"note": "Blush-tinted cherry leaf dusted with spring fragrance, drifting gently on pink petal winds.",
		"image": "res://assets/leaves/leaf_07.png",
	},
	{
		"id": "leaf_08",
		"name": "Emerald Woodland Fern",
		"latin": "Dryopteris filix-mas",
		"rarity": "Uncommon",
		"rarity_col": Color(0.22, 0.62, 0.34),
		"tape_col": Color(0.84, 0.70, 0.52, 0.82),
		"grove_idx": 2,
		"weight": 32,
		"points": 210,
		"note": "Feathered miniature forest frond whose intricate lacy leaflets make an exquisite album centerpiece.",
		"image": "res://assets/leaves/leaf_08.png",
	},
	{
		"id": "leaf_09",
		"name": "Silver Eucalyptus Coin",
		"latin": "Eucalyptus cinerea",
		"rarity": "Rare",
		"rarity_col": Color(0.32, 0.68, 0.70),
		"tape_col": Color(0.62, 0.84, 0.84, 0.86),
		"grove_idx": 2,
		"weight": 14,
		"points": 360,
		"note": "A perfectly round silvery-teal coin leaf that perfumes the entire scrapbook page with cool mint.",
		"image": "res://assets/leaves/leaf_09.png",
	},
	{
		"id": "leaf_10",
		"name": "Crimson Japanese Maple",
		"latin": "Acer palmatum",
		"rarity": "Common",
		"rarity_col": Color(0.78, 0.22, 0.40),
		"tape_col": Color(0.90, 0.66, 0.72, 0.82),
		"grove_idx": 3,
		"weight": 54,
		"points": 180,
		"note": "Seven gossamer burgundy-rose fingers dancing effortlessly across the twilight breeze.",
		"image": "res://assets/leaves/leaf_10.png",
	},
	{
		"id": "leaf_11",
		"name": "Frost-Tipped Holly",
		"latin": "Ilex aquifolium",
		"rarity": "Uncommon",
		"rarity_col": Color(0.24, 0.58, 0.44),
		"tape_col": Color(0.76, 0.34, 0.36, 0.82),
		"grove_idx": 3,
		"weight": 33,
		"points": 260,
		"note": "Glossy winter evergreen rimmed with silver frost and bright scarlet berries.",
		"image": "res://assets/leaves/leaf_11.png",
	},
	{
		"id": "leaf_12",
		"name": "Celestial Starlight Sycamore",
		"latin": "Platanus luminosa",
		"rarity": "Legendary",
		"rarity_col": Color(0.96, 0.78, 0.26),
		"tape_col": Color(0.98, 0.84, 0.38, 0.90),
		"grove_idx": 3,
		"weight": 13,
		"points": 550,
		"note": "A fabled midnight-indigo and spun-gold leaf said to fall only once a century from the Moonwood crown.",
		"image": "res://assets/leaves/leaf_12.png",
	},
]

# Persistent Scrapbook Album State
var pressed_counts: Dictionary = {}  # leaf_id -> int
var best_grades: Dictionary = {}     # leaf_id -> String ("Fresh", "Crisp", "Pristine")
var total_points: int = 0
var best_chain: int = 0


func _ready() -> void:
	load_progress()


func get_leaf(lid: String) -> Dictionary:
	for lf in LEAVES:
		if String(lf["id"]) == lid:
			return lf
	return LEAVES[0]


func is_pressed(lid: String) -> bool:
	return int(pressed_counts.get(lid, 0)) > 0


func get_count(lid: String) -> int:
	return int(pressed_counts.get(lid, 0))


func get_grade(lid: String) -> String:
	return String(best_grades.get(lid, "Fresh"))


func pressed_unique_count() -> int:
	var c: int = 0
	for lf in LEAVES:
		if is_pressed(String(lf["id"])):
			c += 1
	return c


func grove_pressed_count(grove_idx: int) -> int:
	var g: Dictionary = GROVES[clampi(grove_idx, 0, GROVES.size() - 1)]
	var c: int = 0
	for lid in g["leaf_ids"]:
		if is_pressed(String(lid)):
			c += 1
	return c


func is_grove_unlocked(grove_idx: int) -> bool:
	if grove_idx <= 0:
		return true
	# Unlock next seasonal grove once you've pressed at least 2 leaves from the previous grove!
	return grove_pressed_count(grove_idx - 1) >= 2


func _grade_rank(g: String) -> int:
	match g:
		"Pristine": return 3
		"Crisp": return 2
		_: return 1


func record_leaf_press(lid: String, grade: String, pts: int, chain: int) -> bool:
	var was_new: bool = not is_pressed(lid)
	pressed_counts[lid] = get_count(lid) + 1
	var prev_g: String = String(best_grades.get(lid, ""))
	if _grade_rank(grade) > _grade_rank(prev_g):
		best_grades[lid] = grade
	total_points += pts
	best_chain = maxi(best_chain, chain)
	save_progress()
	return was_new


func save_progress() -> void:
	var data := {
		"pressed_counts": pressed_counts,
		"best_grades": best_grades,
		"total_points": total_points,
		"best_chain": best_chain,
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
		if d.get("pressed_counts") is Dictionary: pressed_counts = d["pressed_counts"]
		if d.get("best_grades") is Dictionary: best_grades = d["best_grades"]
		total_points = int(d.get("total_points", 0))
		best_chain = int(d.get("best_chain", 0))
