extends Node

## Master game database, rig stat synthesizer, contest definitions, and save manager
## for "Vape Simulator - Dopeius MaxNicius".

signal data_changed
signal points_changed(new_points: int)

const SAVE_PATH := "user://dopeius_maxnicius_save.json"

const CATEGORIES := [
	{"id": "mod", "label": "BOX MOD"},
	{"id": "tank", "label": "ATOMIZER"},
	{"id": "coil", "label": "COIL BUILD"},
	{"id": "tip", "label": "DRIP TIP"},
	{"id": "juice", "label": "E-JUICE"},
	{"id": "finish", "label": "FINISH / RGB"},
]

# Each part defines visual ID + gameplay stat contributions
const CATALOG := {
	"mod": [
		{
			"id": "pod_starter",
			"name": "Starter Pod Stick",
			"desc": "Pocket-sized aluminum starter stick. Humble beginnings for an Emperor.",
			"cost": 0,
			"max_watt": 80.0,
			"cloud": 12.0,
			"precision": 16.0,
			"cooling": 14.0,
			"drip": 10.0,
			"shape": "stick",
			"base_color": Color(0.55, 0.58, 0.66),
			"accent_color": Color(0.25, 0.88, 1.0),
		},
		{
			"id": "vapor_brick",
			"name": "Vaporwave Brick 150W",
			"desc": "Chunky retro synth-grid dual-battery box mod with cyan OLED screen.",
			"cost": 180,
			"max_watt": 150.0,
			"cloud": 26.0,
			"precision": 20.0,
			"cooling": 20.0,
			"drip": 28.0,
			"shape": "brick",
			"base_color": Color(0.24, 0.12, 0.36),
			"accent_color": Color(1.0, 0.25, 0.72),
		},
		{
			"id": "carbon_stealth",
			"name": "Carbon Stealth 220W",
			"desc": "Aerodynamic woven carbon chassis with dual pulsing telemetry bars.",
			"cost": 420,
			"max_watt": 220.0,
			"cloud": 42.0,
			"precision": 34.0,
			"cooling": 36.0,
			"drip": 44.0,
			"shape": "stealth",
			"base_color": Color(0.14, 0.16, 0.21),
			"accent_color": Color(0.15, 0.96, 0.72),
		},
		{
			"id": "imperial_marble",
			"name": "Imperial Marble Column",
			"desc": "Hand-carved Roman Carrara marble column inlaid with 24K gold laurels.",
			"cost": 850,
			"max_watt": 320.0,
			"cloud": 62.0,
			"precision": 48.0,
			"cooling": 50.0,
			"drip": 74.0,
			"shape": "column",
			"base_color": Color(0.92, 0.90, 0.86),
			"accent_color": Color(1.0, 0.82, 0.24),
		},
		{
			"id": "dopeius_reactor",
			"name": "Dopeius Reactor 500W",
			"desc": "Illegal championship fusion-core mod with twin cryo fins & crown crest.",
			"cost": 1600,
			"max_watt": 500.0,
			"cloud": 90.0,
			"precision": 65.0,
			"cooling": 72.0,
			"drip": 100.0,
			"shape": "reactor",
			"base_color": Color(0.22, 0.08, 0.34),
			"accent_color": Color(1.0, 0.86, 0.25),
		},
	],
	"tank": [
		{
			"id": "clearo_basic",
			"name": "Basic Clearo Tank",
			"desc": "Standard glass tank with modest airflow slots.",
			"cost": 0,
			"cloud": 12.0,
			"precision": 14.0,
			"cooling": 12.0,
			"drip": 10.0,
			"style": "clearo",
		},
		{
			"id": "subohm_cyclone",
			"name": "Sub-Ohm Cyclone Tank",
			"desc": "Wide bottom airflow turbine spins dense clouds effortlessly.",
			"cost": 150,
			"cloud": 28.0,
			"precision": 22.0,
			"cooling": 24.0,
			"drip": 24.0,
			"style": "cyclone",
		},
		{
			"id": "dual_rda",
			"name": "Dual-Post Dripper RDA",
			"desc": "Competition dripper deck with exposed glowing coil viewport.",
			"cost": 380,
			"cloud": 48.0,
			"precision": 34.0,
			"cooling": 35.0,
			"drip": 45.0,
			"style": "rda",
		},
		{
			"id": "quad_cannon",
			"name": "Quad-Stack Fog Cannon",
			"desc": "Four-chimney industrial cloud chamber built for stadium-sized O's.",
			"cost": 780,
			"cloud": 72.0,
			"precision": 44.0,
			"cooling": 56.0,
			"drip": 68.0,
			"style": "cannon",
		},
		{
			"id": "poseidon_nebula",
			"name": "Poseidon's Nebulizer",
			"desc": "Crystal vortex chamber that condenses vapor into glowing cosmic rings.",
			"cost": 1450,
			"cloud": 96.0,
			"precision": 66.0,
			"cooling": 74.0,
			"drip": 96.0,
			"style": "nebulizer",
		},
	],
	"coil": [
		{
			"id": "kanthal_single",
			"name": "Single Kanthal 0.8 Ohm",
			"desc": "Reliable beginner wire. Gentle ramp-up, modest cloud output.",
			"cost": 0,
			"cloud": 10.0,
			"precision": 15.0,
			"cooling": 15.0,
			"ramp": 0.85,
			"sweet_bonus": 0.0,
			"drip": 8.0,
		},
		{
			"id": "dual_clapton",
			"name": "Dual Clapton 0.35 Ohm",
			"desc": "Twisted guitar-string wraps crackle loud and thicken every ring.",
			"cost": 160,
			"cloud": 28.0,
			"precision": 24.0,
			"cooling": 26.0,
			"ramp": 1.05,
			"sweet_bonus": 0.04,
			"drip": 22.0,
		},
		{
			"id": "alien_mesh",
			"name": "Alien Fused Mesh 0.18 Ohm",
			"desc": "Instantaneous ramp-up with extra-wide golden Sweet Spot window.",
			"cost": 400,
			"cloud": 48.0,
			"precision": 38.0,
			"cooling": 40.0,
			"ramp": 1.25,
			"sweet_bonus": 0.09,
			"drip": 40.0,
		},
		{
			"id": "quad_titanium",
			"name": "Quad Titanium Braid 0.12",
			"desc": "Temp-controlled braid resists dry hits even at outrageous wattage.",
			"cost": 820,
			"cloud": 70.0,
			"precision": 54.0,
			"cooling": 64.0,
			"ramp": 1.42,
			"sweet_bonus": 0.14,
			"drip": 66.0,
		},
		{
			"id": "aurelian_super",
			"name": "Aurelian Superconductor",
			"desc": "Zero-resistance imperial coil. Effortless massive draws, huge sweet spot.",
			"cost": 1550,
			"cloud": 95.0,
			"precision": 70.0,
			"cooling": 84.0,
			"ramp": 1.65,
			"sweet_bonus": 0.19,
			"drip": 94.0,
		},
	],
	"tip": [
		{
			"id": "delrin_std",
			"name": "Standard Delrin Tip",
			"desc": "Heat-resistant matte mouthpiece. Gets the job done.",
			"cost": 0,
			"cloud": 8.0,
			"precision": 16.0,
			"window_bonus": 0.0,
			"drip": 8.0,
			"style": "std",
		},
		{
			"id": "acrylic_swirl",
			"name": "Wide-Bore Resin Swirl",
			"desc": "Marbleized neon resin wide bore stretches your trick exhale window.",
			"cost": 120,
			"cloud": 20.0,
			"precision": 28.0,
			"window_bonus": 0.35,
			"drip": 26.0,
			"style": "wide",
		},
		{
			"id": "brass_trumpet",
			"name": "Knurled Brass Trumpet",
			"desc": "Flared bell rim shapes razor-sharp O-Rings and rapid ring chains.",
			"cost": 320,
			"cloud": 36.0,
			"precision": 46.0,
			"window_bonus": 0.65,
			"drip": 44.0,
			"style": "trumpet",
		},
		{
			"id": "vortex_cone",
			"name": "Twin-Vent Vortex Cone",
			"desc": "Helical inner rifling boosts Jellyfish, Tornado, and Bull Ring stability.",
			"cost": 700,
			"cloud": 56.0,
			"precision": 68.0,
			"window_bonus": 1.0,
			"drip": 70.0,
			"style": "vortex",
		},
		{
			"id": "emperor_chalice",
			"name": "Emperor's Golden Chalice",
			"desc": "Solid gold fluted crown mouthpiece worthy of Dopeius MaxNicius.",
			"cost": 1300,
			"cloud": 78.0,
			"precision": 92.0,
			"window_bonus": 1.45,
			"drip": 96.0,
			"style": "chalice",
		},
	],
	"juice": [
		{
			"id": "mint_mist",
			"name": "Glacier Mint Mist",
			"desc": "Crisp arctic spearmint clouds with icy cyan shimmer.",
			"cost": 0,
			"cloud": 12.0,
			"drip": 14.0,
			"hype_mult": 1.0,
			"color": Color(0.76, 0.96, 1.0),
			"accent": Color(0.28, 0.90, 1.0),
			"rainbow": false,
		},
		{
			"id": "mango_sunset",
			"name": "Mango Sunset Blast",
			"desc": "Sweet tropical golden vapor that pops under arena spotlights.",
			"cost": 100,
			"cloud": 22.0,
			"drip": 28.0,
			"hype_mult": 1.12,
			"color": Color(1.0, 0.80, 0.45),
			"accent": Color(1.0, 0.48, 0.20),
			"rainbow": false,
		},
		{
			"id": "blue_razz",
			"name": "Blue Razz Hypernova",
			"desc": "Electric cobalt fog prized by Vape Nation arcade regulars.",
			"cost": 260,
			"cloud": 36.0,
			"drip": 44.0,
			"hype_mult": 1.24,
			"color": Color(0.45, 0.78, 1.0),
			"accent": Color(0.18, 0.55, 1.0),
			"rainbow": false,
		},
		{
			"id": "grape_ambrosia",
			"name": "Imperial Grape Ambrosia",
			"desc": "Royal violet clouds fit for a Roman cloud senator.",
			"cost": 540,
			"cloud": 52.0,
			"drip": 64.0,
			"hype_mult": 1.38,
			"color": Color(0.84, 0.56, 1.0),
			"accent": Color(0.68, 0.22, 1.0),
			"rainbow": false,
		},
		{
			"id": "dragonfruit_fizz",
			"name": "Dragonfruit Neon Fizz",
			"desc": "Radiant hot-pink & rose vapor sparkling with micro-shimmer.",
			"cost": 900,
			"cloud": 72.0,
			"drip": 82.0,
			"hype_mult": 1.54,
			"color": Color(1.0, 0.52, 0.82),
			"accent": Color(1.0, 0.16, 0.62),
			"rainbow": false,
		},
		{
			"id": "maxnicius_prism",
			"name": "Ambrosia of MaxNicius",
			"desc": "Legendary prismatic rainbow clouds! Judges lose their minds on sight.",
			"cost": 1500,
			"cloud": 96.0,
			"drip": 100.0,
			"hype_mult": 1.80,
			"color": Color(1.0, 0.92, 0.55),
			"accent": Color(0.30, 1.0, 0.90),
			"rainbow": true,
		},
	],
	"finish": [
		{
			"id": "obsidian_matte",
			"name": "Matte Obsidian",
			"desc": "Stealth flat coat with zero LED flash.",
			"cost": 0,
			"drip": 10.0,
			"glow_color": Color(0.25, 0.80, 1.0, 0.25),
			"trim_color": Color(0.65, 0.70, 0.78),
			"pulse": false,
			"rainbow": false,
		},
		{
			"id": "synth_cyan",
			"name": "Synthwave Cyan Pulse",
			"desc": "Breathing neon cyan underglow strips along the mod seams.",
			"cost": 140,
			"drip": 30.0,
			"glow_color": Color(0.12, 0.95, 1.0, 0.85),
			"trim_color": Color(0.35, 0.98, 1.0),
			"pulse": true,
			"rainbow": false,
		},
		{
			"id": "hot_pink_rgb",
			"name": "Miami Magenta Glow",
			"desc": "Blazing hot-pink nightclub LEDs that pop on the Jumbotron.",
			"cost": 340,
			"drip": 52.0,
			"glow_color": Color(1.0, 0.18, 0.72, 0.92),
			"trim_color": Color(1.0, 0.55, 0.88),
			"pulse": true,
			"rainbow": false,
		},
		{
			"id": "roman_gold",
			"name": "24K Roman Gold Trim",
			"desc": "Gilded imperial filigree and sunlit golden aura.",
			"cost": 720,
			"drip": 78.0,
			"glow_color": Color(1.0, 0.84, 0.22, 0.95),
			"trim_color": Color(1.0, 0.86, 0.30),
			"pulse": true,
			"rainbow": false,
		},
		{
			"id": "holo_prism",
			"name": "Holographic Prism Aura",
			"desc": "Chroma-shifting diamond finish + full RGB ring halo!",
			"cost": 1350,
			"drip": 100.0,
			"glow_color": Color(0.55, 1.0, 0.88, 1.0),
			"trim_color": Color(1.0, 0.92, 0.45),
			"pulse": true,
			"rainbow": true,
		},
	],
}

# 8 Performable Vape Tricks
const TRICKS := [
	{
		"id": "o_ring",
		"key": "1",
		"alt_key": "Q",
		"name": "O-Ring",
		"short": "O-RING",
		"base_points": 190,
		"vapor_cost": 0.24,
		"hype": 9.0,
		"desc": "Launch a crisp glowing vapor ring. Tap repeatedly during one exhale for Rapid O Chains!",
		"color": Color(0.30, 0.94, 1.0),
		"requires_hype": false,
	},
	{
		"id": "ghost",
		"key": "2",
		"alt_key": "W",
		"name": "Ghost Inhale",
		"short": "GHOST",
		"base_points": 310,
		"vapor_cost": 0.38,
		"hype": 14.0,
		"desc": "Puff a floating vapor orb, then press SPACE or click when the golden ring snaps to suck it back!",
		"color": Color(0.85, 0.92, 1.0),
		"requires_hype": false,
	},
	{
		"id": "jellyfish",
		"key": "3",
		"alt_key": "E",
		"name": "Jellyfish",
		"short": "JELLYFISH",
		"base_points": 440,
		"vapor_cost": 0.56,
		"hype": 20.0,
		"desc": "Shoot a thick O-Ring and push a glowing center streamer through it to morph a giant Vape Jellyfish!",
		"color": Color(0.88, 0.44, 1.0),
		"requires_hype": false,
	},
	{
		"id": "dragon",
		"key": "4",
		"alt_key": "R",
		"name": "Dragon Exhale",
		"short": "DRAGON",
		"base_points": 360,
		"vapor_cost": 0.52,
		"hype": 17.0,
		"desc": "Blast 4 roaring vapor jets from nose & mouth corners with arena-shaking bass!",
		"color": Color(1.0, 0.52, 0.22),
		"requires_hype": false,
	},
	{
		"id": "bane",
		"key": "5",
		"alt_key": "A",
		"name": "Bane Waterfall",
		"short": "BANE MASK",
		"base_points": 340,
		"vapor_cost": 0.46,
		"hype": 15.0,
		"desc": "Draw rising sheets of thick vapor upward from jaw to nostrils like an Imperial mask.",
		"color": Color(0.36, 1.0, 0.68),
		"requires_hype": false,
	},
	{
		"id": "tornado",
		"key": "6",
		"alt_key": "S",
		"name": "Tornado Whip",
		"short": "TORNADO",
		"base_points": 460,
		"vapor_cost": 0.58,
		"hype": 22.0,
		"desc": "Lay down a stage cloud pool — swipe mouse or wiggle A/D to whip a soaring Vape Twister!",
		"color": Color(1.0, 0.86, 0.30),
		"requires_hype": false,
	},
	{
		"id": "bulls_ring",
		"key": "7",
		"alt_key": "D",
		"name": "Bull's Ring",
		"short": "BULL RING",
		"base_points": 390,
		"vapor_cost": 0.44,
		"hype": 18.0,
		"desc": "Pop a crisp upper ring and snort the top arch to rock a glowing golden nose-ring.",
		"color": Color(1.0, 0.34, 0.68),
		"requires_hype": false,
	},
	{
		"id": "imperial_nova",
		"key": "8",
		"alt_key": "F",
		"name": "MAXNICIUS NOVA",
		"short": "MAX NOVA!",
		"base_points": 1250,
		"vapor_cost": 0.0,
		"hype": 0.0,
		"desc": "ULTIMATE (100% HYPE): Unleash the Imperial Crown Triple-Ring Prism Shockwave for 10/10 scores!",
		"color": Color(1.0, 0.88, 0.25),
		"requires_hype": true,
	},
]

# 5 Vape Nation Contests
const CONTESTS := [
	{
		"id": "parking_lot",
		"tier": 1,
		"name": "Strip Mall Parking Lot Jam",
		"venue": "Behind Vapors-R-Us Plaza",
		"rival_name": "Kyle \"Sub-Ohm\" Vance",
		"rival_quote": "Nice starter stick, bro. Watch me fog out this whole Honda Civic.",
		"target_score": 2600,
		"gold_score": 4200,
		"duration": 60.0,
		"win_reward": 280,
		"first_clear_bonus": 140,
		"favorite_trick": "o_ring",
		"sky_top": Color(0.05, 0.04, 0.14),
		"sky_mid": Color(0.14, 0.07, 0.26),
		"horizon": Color(0.24, 0.78, 1.0),
		"grid": Color(0.18, 0.90, 1.0),
	},
	{
		"id": "neon_arcade",
		"tier": 2,
		"name": "Neon Arcade Throwdown",
		"venue": "Synthwave Basement Lounge",
		"rival_name": "DJ Misty Haze",
		"rival_quote": "My bass drops thicker clouds than your little mint stick, Emperor!",
		"target_score": 5600,
		"gold_score": 8200,
		"duration": 65.0,
		"win_reward": 540,
		"first_clear_bonus": 260,
		"favorite_trick": "ghost",
		"sky_top": Color(0.08, 0.02, 0.16),
		"sky_mid": Color(0.26, 0.05, 0.32),
		"horizon": Color(1.0, 0.20, 0.72),
		"grid": Color(0.95, 0.30, 0.85),
	},
	{
		"id": "rooftop_classic",
		"tier": 3,
		"name": "Rooftop Vaporwave Classic",
		"venue": "Skyline Tower Helipad",
		"rival_name": "Baron Von Fog",
		"rival_quote": "Only artisanal quad-coil masters survive the high-altitude crosswinds!",
		"target_score": 9600,
		"gold_score": 13500,
		"duration": 65.0,
		"win_reward": 920,
		"first_clear_bonus": 420,
		"favorite_trick": "jellyfish",
		"sky_top": Color(0.04, 0.05, 0.18),
		"sky_mid": Color(0.24, 0.08, 0.24),
		"horizon": Color(1.0, 0.52, 0.24),
		"grid": Color(0.20, 0.95, 0.85),
	},
	{
		"id": "colosseum_clouds",
		"tier": 4,
		"name": "Colosseum of Clouds Semi",
		"venue": "Grand Vapor Amphitheater",
		"rival_name": "Countess Nebula",
		"rival_quote": "Thirty thousand fans came to watch your Roman empire evaporate!",
		"target_score": 15200,
		"gold_score": 21000,
		"duration": 70.0,
		"win_reward": 1480,
		"first_clear_bonus": 650,
		"favorite_trick": "tornado",
		"sky_top": Color(0.08, 0.02, 0.18),
		"sky_mid": Color(0.32, 0.06, 0.36),
		"horizon": Color(0.85, 0.32, 1.0),
		"grid": Color(1.0, 0.78, 0.24),
	},
	{
		"id": "vape_nation_finals",
		"tier": 5,
		"name": "VAPE NATION CHAMPIONSHIP",
		"venue": "The Imperial Cloud Dome",
		"rival_name": "Lord Nimbus Prime",
		"rival_quote": "I AM THE WEATHER! Show me if Dopeius MaxNicius truly deserves the Crown!",
		"target_score": 23500,
		"gold_score": 32000,
		"duration": 75.0,
		"win_reward": 2600,
		"first_clear_bonus": 1500,
		"favorite_trick": "imperial_nova",
		"sky_top": Color(0.07, 0.02, 0.14),
		"sky_mid": Color(0.30, 0.08, 0.22),
		"horizon": Color(1.0, 0.82, 0.22),
		"grid": Color(0.28, 0.98, 1.0),
	},
]

# Persistent player state
var cloud_points: int = 120
var total_points_earned: int = 120
var total_tricks_landed: int = 0
var best_combo: int = 0

var owned_parts: Dictionary = {
	"mod": ["pod_starter"],
	"tank": ["clearo_basic"],
	"coil": ["kanthal_single"],
	"tip": ["delrin_std"],
	"juice": ["mint_mist"],
	"finish": ["obsidian_matte"],
}

var equipped: Dictionary = {
	"mod": "pod_starter",
	"tank": "clearo_basic",
	"coil": "kanthal_single",
	"tip": "delrin_std",
	"juice": "mint_mist",
	"finish": "obsidian_matte",
}

# Tuning sliders
var wattage: float = 55.0
var airflow: float = 0.55 # 0.0 = tight precision, 1.0 = wide open massive clouds

# Contest progression
var cleared_contests: Array[String] = []
var gold_contests: Array[String] = []
var best_scores: Dictionary = {} # contest_id -> int
var selected_contest_index: int = 0


func _ready() -> void:
	load_game()
	clamp_tuning()


func get_part(category: String, part_id: String) -> Dictionary:
	var items: Array = CATALOG.get(category, [])
	for item in items:
		if str(item.get("id", "")) == part_id:
			return item
	if items.size() > 0:
		return items[0]
	return {}


func get_equipped_part(category: String) -> Dictionary:
	var pid: String = str(equipped.get(category, ""))
	return get_part(category, pid)


func is_owned(category: String, part_id: String) -> bool:
	var arr: Array = owned_parts.get(category, [])
	return arr.has(part_id)


func buy_or_equip(category: String, part_id: String) -> Dictionary:
	var part: Dictionary = get_part(category, part_id)
	if part.is_empty():
		return {"ok": false, "reason": "Part not found."}
	if is_owned(category, part_id):
		equipped[category] = part_id
		clamp_tuning()
		save_game()
		data_changed.emit()
		return {"ok": true, "bought": false, "part": part}
	var cost: int = int(part.get("cost", 0))
	if cloud_points < cost:
		return {"ok": false, "reason": "Need %d more CP!" % (cost - cloud_points)}
	cloud_points -= cost
	var arr: Array = owned_parts.get(category, [])
	arr.append(part_id)
	owned_parts[category] = arr
	equipped[category] = part_id
	clamp_tuning()
	save_game()
	points_changed.emit(cloud_points)
	data_changed.emit()
	return {"ok": true, "bought": true, "part": part}


func add_points(amount: int) -> void:
	if amount <= 0:
		return
	cloud_points += amount
	total_points_earned += amount
	save_game()
	points_changed.emit(cloud_points)
	data_changed.emit()


func clamp_tuning() -> void:
	var mod_part: Dictionary = get_equipped_part("mod")
	var max_w: float = float(mod_part.get("max_watt", 80.0))
	wattage = clampf(wattage, 25.0, max_w)
	airflow = clampf(airflow, 0.0, 1.0)


func set_tuning(new_wattage: float, new_airflow: float) -> void:
	wattage = new_wattage
	airflow = new_airflow
	clamp_tuning()
	save_game()
	data_changed.emit()


func get_rig_stats() -> Dictionary:
	var mod_p: Dictionary = get_equipped_part("mod")
	var tank_p: Dictionary = get_equipped_part("tank")
	var coil_p: Dictionary = get_equipped_part("coil")
	var tip_p: Dictionary = get_equipped_part("tip")
	var juice_p: Dictionary = get_equipped_part("juice")
	var finish_p: Dictionary = get_equipped_part("finish")

	var max_watt: float = float(mod_p.get("max_watt", 80.0))
	var watt_ratio: float = clampf(wattage / maxf(max_watt, 1.0), 0.15, 1.0)
	var watt_power_factor: float = 0.72 + (wattage / 500.0) * 1.45 + watt_ratio * 0.25

	# Airflow: 0 = extra precision, 1 = extra cloud density
	var airflow_cloud_bonus: float = lerpf(0.84, 1.24, airflow)
	var airflow_prec_bonus: float = lerpf(1.22, 0.86, airflow)

	var raw_cloud: float = (
		float(mod_p.get("cloud", 10.0)) * 0.30
		+ float(tank_p.get("cloud", 10.0)) * 0.32
		+ float(coil_p.get("cloud", 10.0)) * 0.22
		+ float(tip_p.get("cloud", 10.0)) * 0.08
		+ float(juice_p.get("cloud", 10.0)) * 0.08
	)
	var cloud_power: float = clampf(raw_cloud * airflow_cloud_bonus * (0.75 + watt_ratio * 0.38), 10.0, 100.0)

	var raw_prec: float = (
		float(mod_p.get("precision", 12.0)) * 0.20
		+ float(tank_p.get("precision", 12.0)) * 0.22
		+ float(coil_p.get("precision", 12.0)) * 0.24
		+ float(tip_p.get("precision", 12.0)) * 0.34
	)
	var precision: float = clampf(raw_prec * airflow_prec_bonus, 10.0, 100.0)

	var raw_cool: float = (
		float(mod_p.get("cooling", 12.0)) * 0.32
		+ float(tank_p.get("cooling", 12.0)) * 0.32
		+ float(coil_p.get("cooling", 12.0)) * 0.36
	)
	var heat_resist: float = clampf(raw_cool * lerpf(0.85, 1.15, airflow), 10.0, 100.0)

	var raw_drip: float = (
		float(mod_p.get("drip", 10.0)) * 0.24
		+ float(tank_p.get("drip", 10.0)) * 0.16
		+ float(coil_p.get("drip", 10.0)) * 0.10
		+ float(tip_p.get("drip", 10.0)) * 0.14
		+ float(juice_p.get("drip", 10.0)) * 0.16
		+ float(finish_p.get("drip", 10.0)) * 0.20
	)
	var drip_style: float = clampf(raw_drip, 10.0, 100.0)

	# Gameplay curves derived from stats
	var ramp_speed: float = float(coil_p.get("ramp", 0.9)) * (0.68 + watt_ratio * 0.72)
	var heat_rate: float = (0.34 + watt_ratio * 0.56) * lerpf(1.25, 0.54, heat_resist / 100.0)
	var cool_rate: float = 0.24 + (heat_resist / 100.0) * 0.42

	var sweet_bonus: float = float(coil_p.get("sweet_bonus", 0.0)) + (precision / 100.0) * 0.08
	var sweet_min: float = clampf(0.58 - sweet_bonus * 0.55, 0.38, 0.60)
	var sweet_max: float = clampf(0.85 + sweet_bonus * 0.45, 0.84, 0.94)

	var exhale_window: float = 2.7 + float(tip_p.get("window_bonus", 0.0)) + (cloud_power / 100.0) * 0.75
	var score_mult: float = (0.95 + (cloud_power / 100.0) * 1.45 + (drip_style / 100.0) * 0.85) * lerpf(0.92, 1.18, watt_power_factor * 0.45)
	var hype_mult: float = float(juice_p.get("hype_mult", 1.0)) * (1.0 + drip_style * 0.003)

	return {
		"max_watt": max_watt,
		"wattage": wattage,
		"airflow": airflow,
		"cloud_power": cloud_power,
		"precision": precision,
		"heat_resist": heat_resist,
		"drip_style": drip_style,
		"ramp_speed": ramp_speed,
		"heat_rate": heat_rate,
		"cool_rate": cool_rate,
		"sweet_min": sweet_min,
		"sweet_max": sweet_max,
		"exhale_window": exhale_window,
		"score_mult": score_mult,
		"hype_mult": hype_mult,
		"juice_color": juice_p.get("color", Color(0.8, 0.95, 1.0)),
		"juice_accent": juice_p.get("accent", Color(0.3, 0.9, 1.0)),
		"is_rainbow": bool(juice_p.get("rainbow", false)),
		"mod_shape": str(mod_p.get("shape", "stick")),
		"mod_base": mod_p.get("base_color", Color(0.5, 0.55, 0.65)),
		"mod_accent": mod_p.get("accent_color", Color(0.25, 0.9, 1.0)),
		"tank_style": str(tank_p.get("style", "clearo")),
		"tip_style": str(tip_p.get("style", "std")),
		"finish_glow": finish_p.get("glow_color", Color(0.25, 0.8, 1.0, 0.3)),
		"finish_trim": finish_p.get("trim_color", Color(0.7, 0.75, 0.82)),
		"finish_pulse": bool(finish_p.get("pulse", false)),
		"finish_rainbow": bool(finish_p.get("rainbow", false)),
	}


func get_trick(trick_id: String) -> Dictionary:
	for t in TRICKS:
		if str(t.get("id", "")) == trick_id:
			return t
	return TRICKS[0]


func is_contest_unlocked(index: int) -> bool:
	if index <= 0:
		return true
	if index >= CONTESTS.size():
		return false
	var prev_id: String = str(CONTESTS[index - 1].get("id", ""))
	return cleared_contests.has(prev_id)


func is_champion() -> bool:
	return cleared_contests.has("vape_nation_finals")


func record_contest_result(contest_id: String, final_score: int, won: bool, gold: bool, max_combo: int, tricks_count: int) -> Dictionary:
	total_tricks_landed += tricks_count
	if max_combo > best_combo:
		best_combo = max_combo

	var prev_best: int = int(best_scores.get(contest_id, 0))
	var new_record: bool = final_score > prev_best
	if new_record:
		best_scores[contest_id] = final_score

	var contest: Dictionary = {}
	for c in CONTESTS:
		if str(c.get("id", "")) == contest_id:
			contest = c
			break

	var earned_cp: int = 0
	var first_clear: bool = false
	if won:
		earned_cp = int(contest.get("win_reward", 200))
		if not cleared_contests.has(contest_id):
			cleared_contests.append(contest_id)
			earned_cp += int(contest.get("first_clear_bonus", 100))
			first_clear = true
		if gold:
			if not gold_contests.has(contest_id):
				gold_contests.append(contest_id)
			earned_cp += int(round(float(contest.get("win_reward", 200)) * 0.35))
	else:
		# Consolation CP proportional to score so the player can always upgrade!
		var target: float = maxf(float(contest.get("target_score", 2500)), 1.0)
		var pct: float = clampf(float(final_score) / target, 0.15, 0.85)
		earned_cp = maxi(45, int(round(float(contest.get("win_reward", 200)) * 0.42 * pct)))

	cloud_points += earned_cp
	total_points_earned += earned_cp
	save_game()
	points_changed.emit(cloud_points)
	data_changed.emit()
	return {
		"earned_cp": earned_cp,
		"first_clear": first_clear,
		"new_record": new_record,
	}


func get_rainbow_color(phase: float, saturation: float = 0.78, value: float = 1.0) -> Color:
	return Color.from_hsv(fposmod(phase, 1.0), saturation, value, 1.0)


func save_game() -> void:
	var payload := {
		"cloud_points": cloud_points,
		"total_points_earned": total_points_earned,
		"total_tricks_landed": total_tricks_landed,
		"best_combo": best_combo,
		"owned_parts": owned_parts,
		"equipped": equipped,
		"wattage": wattage,
		"airflow": airflow,
		"cleared_contests": cleared_contests,
		"gold_contests": gold_contests,
		"best_scores": best_scores,
		"selected_contest_index": selected_contest_index,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var text := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed
	cloud_points = int(d.get("cloud_points", cloud_points))
	total_points_earned = int(d.get("total_points_earned", total_points_earned))
	total_tricks_landed = int(d.get("total_tricks_landed", total_tricks_landed))
	best_combo = int(d.get("best_combo", best_combo))
	wattage = float(d.get("wattage", wattage))
	airflow = float(d.get("airflow", airflow))
	selected_contest_index = int(d.get("selected_contest_index", 0))

	if d.get("owned_parts") is Dictionary:
		var op: Dictionary = d["owned_parts"]
		for cat in owned_parts.keys():
			if op.has(cat) and op[cat] is Array:
				owned_parts[cat] = op[cat]
	if d.get("equipped") is Dictionary:
		var eq: Dictionary = d["equipped"]
		for cat in equipped.keys():
			if eq.has(cat):
				equipped[cat] = str(eq[cat])
	if d.get("cleared_contests") is Array:
		cleared_contests.clear()
		for cid in d["cleared_contests"]:
			cleared_contests.append(str(cid))
	if d.get("gold_contests") is Array:
		gold_contests.clear()
		for cid in d["gold_contests"]:
			gold_contests.append(str(cid))
	if d.get("best_scores") is Dictionary:
		best_scores = d["best_scores"]
