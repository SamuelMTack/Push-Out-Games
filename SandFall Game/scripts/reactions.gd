class_name Reactions
extends RefCounted
## Registry of the 20 discoverable Alchemy Physics Reactions, 8 Instant Presets,
## and 6 playable Mini Physics Challenges.

static var _initialized: bool = false
static var list: Array[Dictionary] = []
static var by_id: Dictionary = {}
static var presets: Array[Dictionary] = []
static var challenges: Array[Dictionary] = []


static func ensure_init() -> void:
	if _initialized:
		return
	_initialized = true

	list = [
		{
			"id": "steam_boil",
			"title": "Steam Burst",
			"formula": "Water + Fire",
			"result": "Rising Steam",
			"points": 50,
			"color": Color("#BAE6FD"),
			"desc": "Boiling heat vaporizes Water into billowing buoyant Steam.",
		},
		{
			"id": "rain_cycle",
			"title": "Water Cycle",
			"formula": "Steam + Cool Air",
			"result": "Rain Droplets",
			"points": 80,
			"color": Color("#38BDF8"),
			"desc": "Hot Steam rises to the ceiling and condenses back into falling rain.",
		},
		{
			"id": "obsidian_quench",
			"title": "Volcanic Quench",
			"formula": "Lava + Water",
			"result": "Obsidian + Steam",
			"points": 75,
			"color": Color("#A855F7"),
			"desc": "Rapidly cooling molten Lava forges indestructible dark Obsidian.",
		},
		{
			"id": "molten_glass",
			"title": "Glassblowing",
			"formula": "Sand + Lava",
			"result": "Acid-Proof Glass",
			"points": 90,
			"color": Color("#67E8F9"),
			"desc": "Extreme magma heat fuses quartz Sand grains into solid Glass.",
		},
		{
			"id": "fulgurite",
			"title": "Fulgurite Bolt",
			"formula": "Sand + Lightning",
			"result": "Lightning Glass",
			"points": 120,
			"color": Color("#7DD3FC"),
			"desc": "High-voltage lightning fuses Sand directly into crystalline Glass.",
		},
		{
			"id": "oil_buoyancy",
			"title": "Oil Slick Layer",
			"formula": "Oil + Water",
			"result": "Density Stratification",
			"points": 50,
			"color": Color("#D97706"),
			"desc": "Lighter crude Oil rises and floats cleanly atop denser Water.",
		},
		{
			"id": "oil_inferno",
			"title": "Surface Inferno",
			"formula": "Oil + Fire",
			"result": "Blazing Slick",
			"points": 70,
			"color": Color("#FB923C"),
			"desc": "Ignited Oil spreads roaring flames right across water surfaces.",
		},
		{
			"id": "sprout_seed",
			"title": "First Sprout",
			"formula": "Seed + Soil/Water",
			"result": "Living Plant",
			"points": 60,
			"color": Color("#4ADE80"),
			"desc": "Hydrated Seeds germinate into branching stems and leaves.",
		},
		{
			"id": "blossom_bloom",
			"title": "Spring Blossom",
			"formula": "Plant + Water",
			"result": "Glowing Flowers",
			"points": 95,
			"color": Color("#F472B6"),
			"desc": "Well-watered Plants organically bloom vibrant glowing blossoms.",
		},
		{
			"id": "wildfire",
			"title": "Wildfire Cascade",
			"formula": "Plant + Fire",
			"result": "Embers + Ash",
			"points": 65,
			"color": Color("#FF6B35"),
			"desc": "Dry foliage erupts into sweeping flames leaving warm Ash behind.",
		},
		{
			"id": "ash_compost",
			"title": "Ash Fertilizer",
			"formula": "Ash + Water",
			"result": "Fertile Soil",
			"points": 85,
			"color": Color("#A16207"),
			"desc": "Mixing soot Ash with Water recycles burnt matter into rich Soil.",
		},
		{
			"id": "salt_deice",
			"title": "Winter De-Icer",
			"formula": "Salt + Ice",
			"result": "Brine Water",
			"points": 75,
			"color": Color("#E2E8F0"),
			"desc": "Crystalline Salt depresses freezing point and melts solid Ice.",
		},
		{
			"id": "cryo_freeze",
			"title": "Flash Freeze",
			"formula": "Cryo + Water",
			"result": "Solid Ice",
			"points": 70,
			"color": Color("#22D3EE"),
			"desc": "Sub-zero liquid nitrogen locks flowing Water into gleaming Ice.",
		},
		{
			"id": "cryo_snow",
			"title": "Instant Blizzard",
			"formula": "Cryo + Steam",
			"result": "Falling Snow",
			"points": 110,
			"color": Color("#E0F2FE"),
			"desc": "Super-chilled vapor flash-crystallizes warm Steam into Snow!",
		},
		{
			"id": "acid_dissolve",
			"title": "Acid Corrosion",
			"formula": "Acid + Solid",
			"result": "Dissolved + Fumes",
			"points": 65,
			"color": Color("#84CC16"),
			"desc": "Corrosive Acid eats right through Stone, Wood, and Metal.",
		},
		{
			"id": "gas_flash",
			"title": "Methane Flash",
			"formula": "Gas + Spark/Fire",
			"result": "Rolling Blast",
			"points": 100,
			"color": Color("#BEF264"),
			"desc": "A single spark sweeps explosive combustion across trapped Gas.",
		},
		{
			"id": "gunpowder_pop",
			"title": "Black Powder Pop",
			"formula": "Gunpowder + Fire",
			"result": "Chain Detonation",
			"points": 80,
			"color": Color("#FACC15"),
			"desc": "Ignited Gunpowder flings burning sparks and nearby sand skyward.",
		},
		{
			"id": "wire_conduction",
			"title": "Live Circuit",
			"formula": "Lightning + Metal",
			"result": "Conducted Current",
			"points": 95,
			"color": Color("#38BDF8"),
			"desc": "Steel Metal carries high-voltage current to trigger distant Pyro!",
		},
		{
			"id": "tnt_detonate",
			"title": "Seismic Blast",
			"formula": "TNT/Nitro + Ignition",
			"result": "Shockwave + Debris",
			"points": 110,
			"color": Color("#EF4444"),
			"desc": "Massive kinetic detonation launching ballistic pixel debris.",
		},
		{
			"id": "firework_burst",
			"title": "Starburst Finale",
			"formula": "Firework / Mortar",
			"result": "Sky Illumination",
			"points": 85,
			"color": Color("#FF5CA8"),
			"desc": "Rockets climb on golden tails and erupt in glowing sky patterns!",
		},
	]

	by_id.clear()
	for r in list:
		by_id[r["id"]] = r

	presets = [
		{
			"id": "terrarium",
			"name": "Alchemist Terrarium",
			"tag": "NATURE",
			"color": Color("#4ADE80"),
			"desc": "Lush stone valley with waterfall emitter, fertile soil hills, seeds, blooming flora & rain.",
		},
		{
			"id": "fireworks_castle",
			"name": "Fireworks Citadel",
			"tag": "PYRO",
			"color": Color("#FF5CA8"),
			"desc": "Wired fuse castle loaded with Mortar batteries, Gunpowder & TNT — drop one spark!",
		},
		{
			"id": "volcano",
			"name": "Volcano Island",
			"tag": "THERMAL",
			"color": Color("#FF6B35"),
			"desc": "Active magma caldera pouring Lava into a deep ocean, steaming rain & an oil cove.",
		},
		{
			"id": "oil_rig",
			"name": "Oil Rig Inferno",
			"tag": "REACTION",
			"color": Color("#F59E0B"),
			"desc": "Wooden derrick over stratified Water + floating Oil slick + trapped Gas dome + Fuse.",
		},
		{
			"id": "acid_lab",
			"name": "Acid Laboratory",
			"tag": "CHEMISTRY",
			"color": Color("#84CC16"),
			"desc": "Acid-proof Glass flasks suspended over Stone, Metal, Ice & Nitro reaction vats.",
		},
		{
			"id": "hourglass",
			"name": "Prism Hourglass",
			"tag": "PHYSICS",
			"color": Color("#F4C95D"),
			"desc": "Crystal funnels cycling golden Sand, Salt, Snow & Cryo into Void drains.",
		},
		{
			"id": "circuit_cannon",
			"name": "Tesla Circuit",
			"tag": "ELECTRIC",
			"color": Color("#38BDF8"),
			"desc": "Branching Metal wire arrays wired to Fuses, Mortars & TNT. Zap the left terminal!",
		},
		{
			"id": "blank",
			"name": "Blank Obsidian",
			"tag": "CLEAN",
			"color": Color("#94A3B8"),
			"desc": "Wide-open dark chamber ready for any invention.",
		},
	]

	challenges = [
		{
			"id": "oasis_bloom",
			"title": "Bloom the Oasis",
			"preset": "blank",
			"icon_color": Color("#4ADE80"),
			"reward": 250,
			"target": 260,
			"metric": "flora",
			"summary": "Build a fertile garden and grow 260 living Plant & Blossom pixels.",
			"tip": "Layer Soil, drop Seeds on top, then shower gently with Water!",
		},
		{
			"id": "glassblower",
			"title": "Glassblower's Forge",
			"preset": "blank",
			"icon_color": Color("#67E8F9"),
			"reward": 300,
			"target": 75,
			"metric": "glass_forged",
			"summary": "Forge 75 Glass pixels through real thermal reactions (not painting Glass).",
			"tip": "Pour Sand into a Stone basin and strike it with Lava or Lightning!",
		},
		{
			"id": "pyro_finale",
			"title": "Grand Finale Show",
			"preset": "fireworks_castle",
			"icon_color": Color("#FF5CA8"),
			"reward": 300,
			"target": 12,
			"metric": "fireworks_burst",
			"summary": "Detonate 12 dazzling Firework bursts in the night sky!",
			"tip": "Light the citadel's red Fuse at the base OR launch extra Fireworks!",
		},
		{
			"id": "oil_cleanup",
			"title": "Oil Slick Cleanup",
			"preset": "oil_rig",
			"icon_color": Color("#FB923C"),
			"reward": 320,
			"target": 1,
			"metric": "oil_cleared",
			"summary": "Burn off the floating Oil slick (< 40 oil left) while saving 900+ Water.",
			"tip": "Drop Fire or a Lightning spark onto the Fuse or top of the Oil!",
		},
		{
			"id": "obsidian_smith",
			"title": "Obsidian Forgemaster",
			"preset": "volcano",
			"icon_color": Color("#A855F7"),
			"reward": 350,
			"target": 120,
			"metric": "obsidian_forged",
			"summary": "Quench molten Lava to forge 120 new volcanic Obsidian pixels.",
			"tip": "Rain Water or Cryo directly onto the erupting caldera slopes!",
		},
		{
			"id": "rainmaker",
			"title": "Sky Rainmaker",
			"preset": "blank",
			"icon_color": Color("#38BDF8"),
			"reward": 400,
			"target": 60,
			"metric": "rain_condensed",
			"summary": "Boil Water into Steam and condense 60 rain droplets from the sky!",
			"tip": "Heat a Water pool with Lava or Fire so Steam cools near the ceiling.",
		},
	]


static func get_reaction(id: String) -> Dictionary:
	ensure_init()
	if by_id.has(id):
		return by_id[id]
	return {}


static func get_preset(id: String) -> Dictionary:
	ensure_init()
	for p in presets:
		if p["id"] == id:
			return p
	return presets[0]


static func get_challenge(id: String) -> Dictionary:
	ensure_init()
	for c in challenges:
		if c["id"] == id:
			return c
	return {}
