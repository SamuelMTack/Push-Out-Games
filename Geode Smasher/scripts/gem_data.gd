class_name GemData
extends RefCounted
## Master catalog & click-location + randomness gem generation engine for Geode Smasher.
## Defines 18 shiny minerals across 6 rarity tiers, 12 faceted gem shapes, 5 lusters,
## 6 geological geode tiers, 6 visual hammer tiers, and 6 lapidary upgrades.

const RARITY_ORDER := ["common", "uncommon", "rare", "epic", "legendary", "mythic"]

const RARITIES := {
	"common": {
		"id": "common",
		"name": "COMMON",
		"color": Color("#B8CCE0"),
		"border": Color("#7F99B5"),
		"mult": 1.0,
		"rank": 0,
	},
	"uncommon": {
		"id": "uncommon",
		"name": "UNCOMMON",
		"color": Color("#59E8A3"),
		"border": Color("#32B878"),
		"mult": 1.75,
		"rank": 1,
	},
	"rare": {
		"id": "rare",
		"name": "RARE",
		"color": Color("#54BEFF"),
		"border": Color("#2E8BE6"),
		"mult": 3.4,
		"rank": 2,
	},
	"epic": {
		"id": "epic",
		"name": "EPIC",
		"color": Color("#CE73FF"),
		"border": Color("#9F4CE6"),
		"mult": 7.0,
		"rank": 3,
	},
	"legendary": {
		"id": "legendary",
		"name": "LEGENDARY",
		"color": Color("#FFD654"),
		"border": Color("#E09F24"),
		"mult": 15.0,
		"rank": 4,
	},
	"mythic": {
		"id": "mythic",
		"name": "MYTHIC",
		"color": Color("#FF75EA"),
		"border": Color("#FF4FD8"),
		"mult": 36.0,
		"rank": 5,
	},
}

const LUSTERS := [
	{"id": "raw", "name": "Crystalline", "mult": 1.0, "color": Color("#D0DCE8"), "sparkle": 0.75},
	{"id": "polished", "name": "Luminous", "mult": 1.30, "color": Color("#7CE7FF"), "sparkle": 1.0},
	{"id": "flawless", "name": "Flawless", "mult": 1.75, "color": Color("#7DFFAF"), "sparkle": 1.25},
	{"id": "radiant", "name": "Radiant", "mult": 2.40, "color": Color("#FFE066"), "sparkle": 1.55},
	{"id": "prismatic", "name": "Prismatic", "mult": 3.60, "color": Color("#FF82F2"), "sparkle": 2.0},
]

const ZONES := {
	"core": {
		"id": "core",
		"name": "Core Bullseye",
		"short": "CORE",
		"color": Color("#FFD55E"),
		"hint": "Favors Brilliant Round, Heart, Celestial Star & Cushion cuts",
	},
	"crown": {
		"id": "crown",
		"name": "Crown Arch",
		"short": "CROWN",
		"color": Color("#C97EFF"),
		"hint": "Favors Hex Spire, Teardrop, Druzy Cluster & Celestial Star",
	},
	"flank_l": {
		"id": "flank_l",
		"name": "West Flank",
		"short": "WEST FLANK",
		"color": Color("#5EE8FA"),
		"hint": "Favors Marquise, Crescent Moon, Teardrop & Druzy Cluster",
	},
	"flank_r": {
		"id": "flank_r",
		"name": "East Flank",
		"short": "EAST FLANK",
		"color": Color("#56E38D"),
		"hint": "Favors Kite Spear, Marquise & Druzy Cluster",
	},
	"base": {
		"id": "base",
		"name": "Lower Base",
		"short": "BASE",
		"color": Color("#FF9B54"),
		"hint": "Favors Emerald Step-Cut, Trillion & Antique Cushion",
	},
	"rim": {
		"id": "rim",
		"name": "Crust Seam",
		"short": "OUTER RIM",
		"color": Color("#9FB8D4"),
		"hint": "Favors Crescent Moon, Trillion & Kite Spear shards",
	},
	"vein": {
		"id": "vein",
		"name": "Resonance Vein",
		"short": "VEIN CRIT",
		"color": Color("#FF75EA"),
		"hint": "Supercharges Rarity, Luster, Celestial Star & Heart odds!",
	},
}

const SHAPES := [
	{
		"id": "diamond",
		"name": "Brilliant Round",
		"mult": 1.25,
		"zones": ["core"],
		"hint": "Strike the Core Bullseye (center of the geode)",
		"rare_bias": 0.15,
	},
	{
		"id": "heart",
		"name": "Royal Heart",
		"mult": 1.48,
		"zones": ["core", "vein"],
		"hint": "Strike dead-center Core or a glowing Resonance Vein",
		"rare_bias": 0.35,
	},
	{
		"id": "starburst",
		"name": "Celestial Star",
		"mult": 1.85,
		"zones": ["vein", "core", "crown"],
		"hint": "Land Resonance Vein crits or shatter from the Core / Crown",
		"rare_bias": 0.60,
	},
	{
		"id": "prism",
		"name": "Hex Crystal Spire",
		"mult": 1.12,
		"zones": ["crown"],
		"hint": "Strike the upper Crown Arch of the geode",
		"rare_bias": 0.0,
	},
	{
		"id": "teardrop",
		"name": "Imperial Teardrop",
		"mult": 1.22,
		"zones": ["crown", "flank_l"],
		"hint": "Strike the upper Crown Arch or West Flank",
		"rare_bias": 0.10,
	},
	{
		"id": "cluster",
		"name": "Druzy Cluster",
		"mult": 1.38,
		"zones": ["crown", "flank_l", "flank_r"],
		"hint": "Fracture across the Crown and Side Flanks",
		"rare_bias": 0.20,
	},
	{
		"id": "marquise",
		"name": "Marquise Navette",
		"mult": 1.24,
		"zones": ["flank_l", "flank_r"],
		"hint": "Strike the left or right Flank seams",
		"rare_bias": 0.12,
	},
	{
		"id": "kite",
		"name": "Kite Spear",
		"mult": 1.18,
		"zones": ["flank_r", "rim"],
		"hint": "Cleave the East Flank or Outer Crust Seam",
		"rare_bias": 0.08,
	},
	{
		"id": "crescent",
		"name": "Lunar Crescent",
		"mult": 1.44,
		"zones": ["rim", "flank_l"],
		"hint": "Carve along the Outer Crust Rim or West Flank",
		"rare_bias": 0.32,
	},
	{
		"id": "emerald_cut",
		"name": "Emerald Step-Cut",
		"mult": 1.28,
		"zones": ["base"],
		"hint": "Strike the sturdy Lower Base of the geode",
		"rare_bias": 0.15,
	},
	{
		"id": "trillion",
		"name": "Trillion Cut",
		"mult": 1.16,
		"zones": ["base", "rim"],
		"hint": "Cleave the Lower Base or Outer Crust Rim",
		"rare_bias": 0.05,
	},
	{
		"id": "cushion",
		"name": "Antique Cushion",
		"mult": 1.20,
		"zones": ["core", "base"],
		"hint": "Strike between the Core Heart and Lower Base",
		"rare_bias": 0.10,
	},
]

const MINERALS := [
	# COMMON (3)
	{
		"id": "quartz",
		"name": "Ice Quartz",
		"rarity": "common",
		"base_value": 16,
		"primary": Color("#D6F0FF"),
		"secondary": Color("#7EA8CC"),
		"highlight": Color("#FFFFFF"),
		"glow": Color("#9EE4FF"),
		"special": "none",
		"zones": ["crown", "rim"],
		"lore": "Pure mountain silica cooled into razor-bright crystal planes.",
	},
	{
		"id": "rose_quartz",
		"name": "Rose Quartz",
		"rarity": "common",
		"base_value": 19,
		"primary": Color("#FFA1C5"),
		"secondary": Color("#B84C7A"),
		"highlight": Color("#FFE6F0"),
		"glow": Color("#FF82B8"),
		"special": "none",
		"zones": ["core", "flank_l"],
		"lore": "Blush-pink crystalline quartz prized for its silky inner sheen.",
	},
	{
		"id": "citrine",
		"name": "Honey Citrine",
		"rarity": "common",
		"base_value": 22,
		"primary": Color("#FFC447"),
		"secondary": Color("#B36410"),
		"highlight": Color("#FFF3BA"),
		"glow": Color("#FFB933"),
		"special": "none",
		"zones": ["base", "flank_r"],
		"lore": "Sun-warmed amber crystal capturing golden refraction beams.",
	},
	# UNCOMMON (3)
	{
		"id": "amethyst",
		"name": "Royal Amethyst",
		"rarity": "uncommon",
		"base_value": 34,
		"primary": Color("#B35CFF"),
		"secondary": Color("#551B94"),
		"highlight": Color("#EED4FF"),
		"glow": Color("#C26BFF"),
		"special": "none",
		"zones": ["crown", "core"],
		"lore": "Deep cathedral-violet quartz forged in volcanic bubble chambers.",
	},
	{
		"id": "aquamarine",
		"name": "Glacial Aquamarine",
		"rarity": "uncommon",
		"base_value": 38,
		"primary": Color("#4CF2EE"),
		"secondary": Color("#137D91"),
		"highlight": Color("#D9FFFF"),
		"glow": Color("#42F5F5"),
		"special": "none",
		"zones": ["flank_l", "crown"],
		"lore": "Sea-glass beryl gleaming with arctic lagoon clarity.",
	},
	{
		"id": "pyrite",
		"name": "Solar Pyrite",
		"rarity": "uncommon",
		"base_value": 40,
		"primary": Color("#F0CB5B"),
		"secondary": Color("#7A5A17"),
		"highlight": Color("#FFF9D6"),
		"glow": Color("#FFD966"),
		"special": "metallic",
		"zones": ["base", "rim", "flank_r"],
		"lore": "Mirror-bright metallic sulfide with razor-sharp geometric luster.",
	},
	# RARE (4)
	{
		"id": "emerald",
		"name": "Verdant Emerald",
		"rarity": "rare",
		"base_value": 64,
		"primary": Color("#2BE880"),
		"secondary": Color("#0B6E3C"),
		"highlight": Color("#C7FFE0"),
		"glow": Color("#38F58E"),
		"special": "none",
		"zones": ["base", "flank_r"],
		"lore": "Lush forest-fire beryl glowing with velvet spring brilliance.",
	},
	{
		"id": "sapphire",
		"name": "Velvet Sapphire",
		"rarity": "rare",
		"base_value": 70,
		"primary": Color("#3E8BFF"),
		"secondary": Color("#112D8A"),
		"highlight": Color("#CFE6FF"),
		"glow": Color("#4D9DFF"),
		"special": "none",
		"zones": ["crown", "core"],
		"lore": "Midnight-sky corundum flashing crisp sapphire-blue fire.",
	},
	{
		"id": "ruby",
		"name": "Crimson Ruby",
		"rarity": "rare",
		"base_value": 76,
		"primary": Color("#FF385C"),
		"secondary": Color("#850C24"),
		"highlight": Color("#FFD1DA"),
		"glow": Color("#FF4769"),
		"special": "none",
		"zones": ["core"],
		"lore": "Pigeon-blood corundum burning like a trapped forge ember.",
	},
	{
		"id": "moonstone",
		"name": "Lunar Moonstone",
		"rarity": "rare",
		"base_value": 72,
		"primary": Color("#D9ECFF"),
		"secondary": Color("#637DA8"),
		"highlight": Color("#FFFFFF"),
		"glow": Color("#8AD6FF"),
		"special": "opalescent",
		"zones": ["rim", "flank_l"],
		"lore": "Pearlescent feldspar drifting with ghostly cyan-blue moonlight.",
	},
	# EPIC (3)
	{
		"id": "fire_opal",
		"name": "Solar Fire Opal",
		"rarity": "epic",
		"base_value": 135,
		"primary": Color("#FF7326"),
		"secondary": Color("#991B0C"),
		"highlight": Color("#FFF0A6"),
		"glow": Color("#FF8833"),
		"special": "iridescent",
		"zones": ["flank_r", "vein", "rim"],
		"lore": "Liquid-flame silica alive with dancing spectral flashes.",
	},
	{
		"id": "tanzanite",
		"name": "Starlight Tanzanite",
		"rarity": "epic",
		"base_value": 148,
		"primary": Color("#6E6BFF"),
		"secondary": Color("#301480"),
		"highlight": Color("#E0DBFF"),
		"glow": Color("#8B7BFF"),
		"special": "color_shift",
		"zones": ["crown", "vein"],
		"lore": "Trichroic indigo crystal that ripples between sapphire and violet.",
	},
	{
		"id": "tourmaline",
		"name": "Watermelon Tourmaline",
		"rarity": "epic",
		"base_value": 156,
		"primary": Color("#FF4F9A"),
		"secondary": Color("#1CC972"),
		"highlight": Color("#FFE0F0"),
		"glow": Color("#FF6EB2"),
		"special": "bicolor",
		"zones": ["flank_l", "base", "vein"],
		"lore": "Natural bi-color marvel blending vibrant magenta heart and emerald rind.",
	},
	# LEGENDARY (3)
	{
		"id": "star_diamond",
		"name": "Celestial Diamond",
		"rarity": "legendary",
		"base_value": 290,
		"primary": Color("#EBF8FF"),
		"secondary": Color("#7CC4F5"),
		"highlight": Color("#FFFFFF"),
		"glow": Color("#B8EEFF"),
		"special": "diamond_fire",
		"zones": ["core", "vein"],
		"lore": "Hyper-refractive adamantine crystal splitting light into pure rainbows.",
	},
	{
		"id": "alexandrite",
		"name": "Chameleon Alexandrite",
		"rarity": "legendary",
		"base_value": 320,
		"primary": Color("#1FF0B8"),
		"secondary": Color("#C229B8"),
		"highlight": Color("#E3FFF7"),
		"glow": Color("#40FFD4"),
		"special": "color_shift",
		"zones": ["vein", "crown", "flank_l"],
		"lore": "Emerald by cavern lamp, royal magenta as the light tilts.",
	},
	{
		"id": "sunstone",
		"name": "Imperial Sunstone",
		"rarity": "legendary",
		"base_value": 305,
		"primary": Color("#FFB833"),
		"secondary": Color("#B82914"),
		"highlight": Color("#FFF8C4"),
		"glow": Color("#FFD147"),
		"special": "iridescent",
		"zones": ["core", "base", "vein"],
		"lore": "Aventurescent golden stone glittering with suspended copper stars.",
	},
	# MYTHIC (2)
	{
		"id": "astral_prismite",
		"name": "Astral Prismite",
		"rarity": "mythic",
		"base_value": 720,
		"primary": Color("#FF75EA"),
		"secondary": Color("#4AE8FF"),
		"highlight": Color("#FFFFFF"),
		"glow": Color("#FF94F6"),
		"special": "prismatic",
		"zones": ["vein", "core"],
		"lore": "Living rainbow lattice singing with harmonic prismatic starlight.",
	},
	{
		"id": "void_nova",
		"name": "Void Nova",
		"rarity": "mythic",
		"base_value": 800,
		"primary": Color("#2A164F"),
		"secondary": Color("#0B0717"),
		"highlight": Color("#5EE8FF"),
		"glow": Color("#4CF2FF"),
		"special": "void_plasma",
		"zones": ["vein", "core", "rim"],
		"lore": "Dark starlight obsidian pierced by blazing cyan-gold nebula fire.",
	},
]

const GEODES := [
	{
		"id": "river_cobble",
		"name": "River Cobble Geode",
		"subtitle": "Hollow volcanic basalt",
		"unlock_cost": 0,
		"hp": 6,
		"shell_col": Color("#6B6763"),
		"shell_dark": Color("#3F3C39"),
		"shell_rim": Color("#9A938A"),
		"band_col": Color("#8A7E72"),
		"cavity_col": Color("#262030"),
		"vein_count": 2,
		"value_mult": 1.0,
		"carat_range": Vector2(1.2, 4.8),
		"rarity_weights": {"common": 54.0, "uncommon": 28.0, "rare": 12.5, "epic": 4.2, "legendary": 1.1, "mythic": 0.2},
	},
	{
		"id": "sandstone_agate",
		"name": "Sandstone Agate Nodule",
		"subtitle": "Banded desert ochre stone",
		"unlock_cost": 350,
		"hp": 11,
		"shell_col": Color("#A36E49"),
		"shell_dark": Color("#5E3A23"),
		"shell_rim": Color("#D49B6A"),
		"band_col": Color("#C98B5B"),
		"cavity_col": Color("#2E1D1B"),
		"vein_count": 2,
		"value_mult": 1.65,
		"carat_range": Vector2(2.4, 8.2),
		"rarity_weights": {"common": 32.0, "uncommon": 36.0, "rare": 21.0, "epic": 8.0, "legendary": 2.4, "mythic": 0.6},
	},
	{
		"id": "obsidian_bomb",
		"name": "Obsidian Magma Geode",
		"subtitle": "Glossy volcanic glass shell",
		"unlock_cost": 1600,
		"hp": 18,
		"shell_col": Color("#2F2B3B"),
		"shell_dark": Color("#16131F"),
		"shell_rim": Color("#6B5F85"),
		"band_col": Color("#D65529"),
		"cavity_col": Color("#261224"),
		"vein_count": 3,
		"value_mult": 2.8,
		"carat_range": Vector2(4.0, 14.0),
		"rarity_weights": {"common": 16.0, "uncommon": 28.0, "rare": 32.0, "epic": 16.5, "legendary": 5.8, "mythic": 1.7},
	},
	{
		"id": "cobalt_cluster",
		"name": "Cobalt Crystal Geode",
		"subtitle": "Deep cavern metallic ore",
		"unlock_cost": 6500,
		"hp": 28,
		"shell_col": Color("#385170"),
		"shell_dark": Color("#1B293D"),
		"shell_rim": Color("#709CD1"),
		"band_col": Color("#4AD4F5"),
		"cavity_col": Color("#12233B"),
		"vein_count": 3,
		"value_mult": 4.8,
		"carat_range": Vector2(6.5, 22.0),
		"rarity_weights": {"common": 7.0, "uncommon": 18.0, "rare": 34.0, "epic": 26.0, "legendary": 11.0, "mythic": 4.0},
	},
	{
		"id": "dragonstone",
		"name": "Dragonstone Relic Geode",
		"subtitle": "Ember-veined ancient boulder",
		"unlock_cost": 24000,
		"hp": 42,
		"shell_col": Color("#5C2733"),
		"shell_dark": Color("#2E1017"),
		"shell_rim": Color("#B85862"),
		"band_col": Color("#F0B843"),
		"cavity_col": Color("#2E0E1F"),
		"vein_count": 4,
		"value_mult": 8.2,
		"carat_range": Vector2(10.0, 34.0),
		"rarity_weights": {"common": 2.0, "uncommon": 9.0, "rare": 26.0, "epic": 34.0, "legendary": 20.0, "mythic": 9.0},
	},
	{
		"id": "celestial_meteor",
		"name": "Celestial Meteor Geode",
		"subtitle": "Stardust-forged space iron",
		"unlock_cost": 85000,
		"hp": 62,
		"shell_col": Color("#3A3461"),
		"shell_dark": Color("#191433"),
		"shell_rim": Color("#9A8CFF"),
		"band_col": Color("#FF75EA"),
		"cavity_col": Color("#150E33"),
		"vein_count": 4,
		"value_mult": 14.5,
		"carat_range": Vector2(15.0, 52.0),
		"rarity_weights": {"common": 0.0, "uncommon": 3.0, "rare": 16.0, "epic": 33.0, "legendary": 30.0, "mythic": 18.0},
	},
]

const HAMMERS := [
	{"tier": 0, "name": "Iron Rock Hammer", "head": Color("#8B95A3"), "trim": Color("#C9D4E0"), "handle": Color("#7D5130"), "glow": Color("#A0B8D4"), "min_force": 0},
	{"tier": 1, "name": "Tempered Lapidary Pick", "head": Color("#5A91B8"), "trim": Color("#A8DCFF"), "handle": Color("#5E3A24"), "glow": Color("#63C9FF"), "min_force": 2},
	{"tier": 2, "name": "Gilded Brass Mallet", "head": Color("#D9A13B"), "trim": Color("#FFF0A6"), "handle": Color("#4A2B1D"), "glow": Color("#FFD65E"), "min_force": 5},
	{"tier": 3, "name": "Amethyst Resonance Sledge", "head": Color("#8C48D9"), "trim": Color("#E2B8FF"), "handle": Color("#2E213D"), "glow": Color("#C770FF"), "min_force": 9},
	{"tier": 4, "name": "Cobalt Plasma Cleaver", "head": Color("#2BC9E8"), "trim": Color("#D1FFFF"), "handle": Color("#1B2838"), "glow": Color("#4CF2FF"), "min_force": 14},
	{"tier": 5, "name": "Astral Prismatic Maul", "head": Color("#FF6BE5"), "trim": Color("#FFF5B8"), "handle": Color("#211438"), "glow": Color("#FF85F0"), "min_force": 20},
]

const UPGRADES := [
	{
		"id": "strike_force",
		"name": "Strike Force",
		"hotkey": "1",
		"desc": "+1 fracture power per click & evolves your hammer tier",
		"base_cost": 45,
		"growth": 1.48,
		"max_level": 30,
		"accent": Color("#FF9B54"),
	},
	{
		"id": "vein_resonance",
		"name": "Vein Resonance",
		"hotkey": "2",
		"desc": "Brighter Glimmer Veins, wider crit sweet-spot & +vein bonus",
		"base_cost": 65,
		"growth": 1.54,
		"max_level": 18,
		"accent": Color("#FF75EA"),
	},
	{
		"id": "lucky_fracture",
		"name": "Lucky Fracture",
		"hotkey": "3",
		"desc": "Boosts Rare→Mythic mineral & Radiant/Prismatic luster odds",
		"base_cost": 95,
		"growth": 1.58,
		"max_level": 20,
		"accent": Color("#54BEFF"),
	},
	{
		"id": "multi_pocket",
		"name": "Multi-Pocket Cleave",
		"hotkey": "4",
		"desc": "Uncover 1–3 extra satellite gems in clicked geode pockets",
		"base_cost": 140,
		"growth": 1.72,
		"max_level": 12,
		"accent": Color("#C97EFF"),
	},
	{
		"id": "appraisal",
		"name": "Master Appraisal",
		"hotkey": "5",
		"desc": "+22% Carat Coin payout for every gem you shatter free",
		"base_cost": 80,
		"growth": 1.50,
		"max_level": 25,
		"accent": Color("#FFD654"),
	},
	{
		"id": "seismic_surge",
		"name": "Seismic Surge",
		"hotkey": "6",
		"desc": "Faster [Space] Harmonic Slam charge & stronger crystal shatter",
		"base_cost": 110,
		"growth": 1.56,
		"max_level": 15,
		"accent": Color("#56E38D"),
	},
]

static var _mineral_map: Dictionary = {}
static var _shape_map: Dictionary = {}
static var _geode_map: Dictionary = {}
static var _luster_map: Dictionary = {}
static var _upgrade_map: Dictionary = {}


static func _ensure_maps() -> void:
	if _mineral_map.is_empty():
		for m in MINERALS:
			_mineral_map[m["id"]] = m
		for s in SHAPES:
			_shape_map[s["id"]] = s
		for g in GEODES:
			_geode_map[g["id"]] = g
		for l in LUSTERS:
			_luster_map[l["id"]] = l
		for u in UPGRADES:
			_upgrade_map[u["id"]] = u


static func get_mineral(id: String) -> Dictionary:
	_ensure_maps()
	return _mineral_map.get(id, MINERALS[0])


static func get_shape(id: String) -> Dictionary:
	_ensure_maps()
	return _shape_map.get(id, SHAPES[0])


static func get_geode(id: String) -> Dictionary:
	_ensure_maps()
	return _geode_map.get(id, GEODES[0])


static func get_luster(id: String) -> Dictionary:
	_ensure_maps()
	return _luster_map.get(id, LUSTERS[0])


static func get_rarity(id: String) -> Dictionary:
	return RARITIES.get(id, RARITIES["common"])


static func get_zone(id: String) -> Dictionary:
	return ZONES.get(id, ZONES["core"])


static func get_upgrade(id: String) -> Dictionary:
	_ensure_maps()
	return _upgrade_map.get(id, UPGRADES[0])


static func get_hammer_for_force(force_level: int) -> Dictionary:
	var best: Dictionary = HAMMERS[0]
	for h in HAMMERS:
		if force_level >= int(h["min_force"]):
			best = h
	return best


static func get_upgrade_cost(upgrade_id: String, current_level: int) -> int:
	var u := get_upgrade(upgrade_id)
	return int(round(float(u["base_cost"]) * pow(float(u["growth"]), float(current_level))))


static func classify_click_zone(norm_pos: Vector2) -> String:
	var dist: float = norm_pos.length()
	if dist < 0.34:
		return "core"
	if dist > 0.76:
		return "rim"
	var ang: float = rad_to_deg(atan2(norm_pos.y, norm_pos.x))
	if ang >= -135.0 and ang < -45.0:
		return "crown"
	if ang >= 45.0 and ang < 135.0:
		return "base"
	if ang >= -45.0 and ang < 45.0:
		return "flank_r"
	return "flank_l"


static func _weighted_pick(items: Array, weights: Array[float]) -> Variant:
	var total: float = 0.0
	for w in weights:
		total += maxf(0.0, w)
	if total <= 0.0001:
		return items[0]
	var r: float = randf() * total
	var acc: float = 0.0
	for i in range(items.size()):
		acc += maxf(0.0, weights[i])
		if r <= acc:
			return items[i]
	return items[items.size() - 1]


static func roll_gem(
	geode_id: String,
	final_zone: String,
	dominant_zone: String,
	vein_hits: int,
	combo: int,
	luck_level: int,
	appraisal_level: int,
	is_satellite: bool = false,
	is_surge: bool = false
) -> Dictionary:
	## Rolls a shiny gem whose shape, mineral, luster, and carat weight depend on BOTH
	## genuine randomness AND where the player clicked on the geode!
	_ensure_maps()
	var geode := get_geode(geode_id)

	# 1. Roll Rarity Tier
	var base_weights: Dictionary = geode["rarity_weights"]
	var luck_power: float = float(luck_level) * 0.14 + float(vein_hits) * 0.22 + minf(0.9, float(combo) * 0.035)
	if final_zone == "vein":
		luck_power += 0.45
	elif final_zone == "core":
		luck_power += 0.18
	if is_surge:
		luck_power += 0.55
	if is_satellite:
		luck_power *= 0.65

	var r_weights: Array[float] = []
	for i in range(RARITY_ORDER.size()):
		var rid: String = RARITY_ORDER[i]
		var w: float = float(base_weights.get(rid, 1.0))
		if i == 0:
			w = maxf(0.0, w * pow(0.89, luck_power))
		elif i == 1:
			w *= pow(0.96, maxf(0.0, luck_power - 0.8))
		else:
			w *= pow(1.24 + float(i) * 0.05, luck_power)
		r_weights.append(w)

	var rolled_rarity: String = String(_weighted_pick(RARITY_ORDER, r_weights))

	# 2. Pick Mineral within rolled rarity (strongly biased by click zones + randomness)
	var candidates: Array = []
	for m in MINERALS:
		if String(m["rarity"]) == rolled_rarity:
			candidates.append(m)
	if candidates.is_empty():
		candidates = [MINERALS[0]]

	var m_weights: Array[float] = []
	for m in candidates:
		var w: float = 1.0 + randf() * 0.35
		var pzones: Array = m["zones"]
		if pzones.has(final_zone):
			w += 3.4
		if pzones.has(dominant_zone):
			w += 1.6
		if vein_hits > 0 and pzones.has("vein"):
			w += 2.2
		m_weights.append(w)
	var mineral: Dictionary = _weighted_pick(candidates, m_weights)

	# 3. Pick Faceted Shape (click zone has huge visible influence, randomness keeps surprises!)
	var s_weights: Array[float] = []
	var rarity_rank: int = int(get_rarity(rolled_rarity)["rank"])
	for s in SHAPES:
		var w: float = 0.85 + randf() * 0.30
		var szones: Array = s["zones"]
		if szones.has(final_zone):
			w += 4.6
		if szones.has(dominant_zone):
			w += 2.1
		if vein_hits > 0 and szones.has("vein"):
			w += 2.8 + float(vein_hits) * 0.7
		# Rare/exotic shapes become slightly easier to land at higher rarity/luck
		var rb: float = float(s["rare_bias"])
		if rb > 0.0:
			w *= (0.72 + rb * (0.35 + float(rarity_rank) * 0.25 + float(luck_level) * 0.05))
		s_weights.append(w)
	var shape: Dictionary = _weighted_pick(SHAPES, s_weights)

	# 4. Roll Luster / Finish
	var luster_boost: float = float(luck_level) * 0.11 + float(vein_hits) * 0.28 + minf(0.7, float(combo) * 0.03)
	if is_surge:
		luster_boost += 0.65
	var l_weights: Array[float] = [
		maxf(5.0, 52.0 * pow(0.84, luster_boost)),
		28.0,
		13.0 * pow(1.18, luster_boost),
		5.2 * pow(1.30, luster_boost),
		1.8 * pow(1.42, luster_boost),
	]
	var luster: Dictionary = _weighted_pick(LUSTERS, l_weights)

	# 5. Roll Carat Weight & Final Value
	var cr: Vector2 = geode["carat_range"]
	var t_carat: float = clampf((randf() + randf()) * 0.5, 0.0, 1.0)
	if randf() < 0.09 + float(vein_hits) * 0.04:
		t_carat = lerpf(t_carat, 1.38, 0.55)  # Jumbo high-roll!
	var carat: float = snappedf(lerpf(cr.x, cr.y, t_carat) * (0.58 if is_satellite else 1.0), 0.1)
	if final_zone == "core" or final_zone == "vein":
		carat = snappedf(carat * 1.15, 0.1)

	var rarity_info := get_rarity(rolled_rarity)
	var appraisal_mult: float = 1.0 + float(appraisal_level) * 0.22
	var combo_mult: float = 1.0 + minf(1.0, float(combo) * 0.04)
	var vein_mult: float = 1.0 + float(vein_hits) * 0.18
	var carat_mult: float = 0.72 + pow(maxf(0.5, carat), 0.42) * 0.42
	var sat_mult: float = 0.65 if is_satellite else 1.0

	var raw_val: float = (
		float(mineral["base_value"])
		* float(rarity_info["mult"])
		* float(shape["mult"])
		* float(luster["mult"])
		* float(geode["value_mult"])
		* carat_mult
		* appraisal_mult
		* combo_mult
		* vein_mult
		* sat_mult
	)
	var value: int = maxi(5, int(round(raw_val)))

	return {
		"uid": "%d_%d" % [Time.get_ticks_msec(), randi() % 999999],
		"mineral_id": String(mineral["id"]),
		"shape_id": String(shape["id"]),
		"rarity": rolled_rarity,
		"luster_id": String(luster["id"]),
		"carat": carat,
		"value": value,
		"zone_id": final_zone,
		"geode_id": geode_id,
		"vein_hits": vein_hits,
		"is_satellite": is_satellite,
		"seed": randi(),
		"hue_shift": randf_range(-0.025, 0.025),
		"favorite": false,
	}


static func format_number(val: float) -> String:
	var n: float = absf(val)
	var sign_str: String = "-" if val < 0.0 else ""
	if n >= 1_000_000_000.0:
		return "%s%.2fB" % [sign_str, n / 1_000_000_000.0]
	if n >= 1_000_000.0:
		return "%s%.2fM" % [sign_str, n / 1_000_000.0]
	if n >= 10_000.0:
		return "%s%.1fK" % [sign_str, n / 1_000.0]
	return "%s%s" % [sign_str, _comma_int(int(round(n)))]


static func _comma_int(v: int) -> String:
	var s: String = str(v)
	var out: String = ""
	var cnt: int = 0
	for i in range(s.length() - 1, -1, -1):
		if cnt > 0 and cnt % 3 == 0:
			out = "," + out
		out = s[i] + out
		cnt += 1
	return out
