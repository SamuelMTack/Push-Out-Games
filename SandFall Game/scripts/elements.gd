class_name Elements
extends RefCounted
## Central registry of all SandFall particle types, physical properties,
## color palettes, emissive glow values, categories, and quick-reference hints.

enum Id {
	EMPTY = 0,
	# Powders
	SAND = 1,
	SOIL = 2,
	SALT = 3,
	SNOW = 4,
	ASH = 5,
	GUNPOWDER = 6,
	SEED = 7,
	# Liquids
	WATER = 8,
	OIL = 9,
	LAVA = 10,
	ACID = 11,
	CRYO = 12,
	NITRO = 13,
	# Solids
	STONE = 14,
	WOOD = 15,
	METAL = 16,
	GLASS = 17,
	ICE = 18,
	OBSIDIAN = 19,
	PLANT = 20,
	BLOSSOM = 21,
	CLONER = 22,
	VOID = 23,
	# Pyrotechnics & Cord
	FUSE = 24,
	TNT = 25,
	MORTAR = 26,
	# Gases & Emergent Energy
	FIRE = 27,
	EMBER = 28,
	SMOKE = 29,
	STEAM = 30,
	GAS = 31,
	SPARK = 32,
	# Action / Launchable Elements (spawn grid/ballistic entities on paint)
	FIREWORK = 33,
	LIGHTNING = 34,
	METEOR = 35,
	COUNT = 36,
}

enum MatterState {
	EMPTY = 0,
	POWDER = 1,
	LIQUID = 2,
	SOLID = 3,
	GAS = 4,
	ENERGY = 5,
	ACTION = 6,
}

enum Category {
	ALL = 0,
	POWDER = 1,
	LIQUID = 2,
	SOLID = 3,
	NATURE = 4,
	PYRO = 5,
}

const CATEGORY_LABELS: Array[String] = [
	"ALL",
	"POWDER",
	"LIQUID",
	"SOLID",
	"GAS & LIFE",
	"PYRO",
]

const CATEGORY_COLORS: Array[Color] = [
	Color("#E6EEFF"),
	Color("#F4C95D"),
	Color("#38BDF8"),
	Color("#A3B1C6"),
	Color("#4ADE80"),
	Color("#FF6B4A"),
]

# Ambient temperature encoded in byte 0..255 (~ -180C at 0, 22C at 96, 1200C at 255)
const AMBIENT_TEMP := 96

# Ordered list of selectable palette elements (32 items)
const PALETTE_ORDER: Array[int] = [
	# Powders (6)
	Id.SAND,
	Id.SOIL,
	Id.SALT,
	Id.SNOW,
	Id.ASH,
	Id.GUNPOWDER,
	# Liquids (6)
	Id.WATER,
	Id.OIL,
	Id.LAVA,
	Id.ACID,
	Id.CRYO,
	Id.NITRO,
	# Solids (8)
	Id.STONE,
	Id.WOOD,
	Id.METAL,
	Id.GLASS,
	Id.ICE,
	Id.OBSIDIAN,
	Id.CLONER,
	Id.VOID,
	# Gas & Life (6)
	Id.SEED,
	Id.PLANT,
	Id.FIRE,
	Id.STEAM,
	Id.SMOKE,
	Id.GAS,
	# Pyro & FX (6)
	Id.FIREWORK,
	Id.MORTAR,
	Id.FUSE,
	Id.TNT,
	Id.LIGHTNING,
	Id.METEOR,
]

# Prebuilt flat metadata tables (initialized lazily once)
static var _ready: bool = false
static var names: PackedStringArray = PackedStringArray()
static var short_names: PackedStringArray = PackedStringArray()
static var descriptions: PackedStringArray = PackedStringArray()
static var hints: PackedStringArray = PackedStringArray()
static var states: PackedByteArray = PackedByteArray()
static var categories: PackedByteArray = PackedByteArray()
static var densities: PackedByteArray = PackedByteArray()
static var dispersions: PackedByteArray = PackedByteArray()
static var flammabilities: PackedByteArray = PackedByteArray() # 0 = immune, 1..255 ignition tendency
static var acid_resist: PackedByteArray = PackedByteArray()    # 0 = melts fast, 255 = acid-proof
static var blast_resist: PackedByteArray = PackedByteArray()   # 0 = fragile, 255 = indestructible
static var base_temps: PackedByteArray = PackedByteArray()
static var conductive: PackedByteArray = PackedByteArray()
static var swatches: Array[Color] = []
static var glows: Array[Color] = []
static var hotkeys: PackedStringArray = PackedStringArray()


static func ensure_init() -> void:
	if _ready:
		return
	_ready = true

	var n: int = Id.COUNT
	names.resize(n)
	short_names.resize(n)
	descriptions.resize(n)
	hints.resize(n)
	states.resize(n)
	categories.resize(n)
	densities.resize(n)
	dispersions.resize(n)
	flammabilities.resize(n)
	acid_resist.resize(n)
	blast_resist.resize(n)
	base_temps.resize(n)
	conductive.resize(n)
	hotkeys.resize(n)
	swatches.resize(n)
	glows.resize(n)

	for i in range(n):
		names[i] = "Air"
		short_names[i] = "Air"
		descriptions[i] = "Empty chamber space."
		hints[i] = ""
		states[i] = MatterState.EMPTY
		categories[i] = Category.ALL
		densities[i] = 0
		dispersions[i] = 0
		flammabilities[i] = 0
		acid_resist[i] = 255
		blast_resist[i] = 0
		base_temps[i] = AMBIENT_TEMP
		conductive[i] = 0
		hotkeys[i] = ""
		swatches[i] = Color(0, 0, 0, 0)
		glows[i] = Color(0, 0, 0, 0)

	# Powders
	_reg(Id.SAND, "Sand", "Sand", MatterState.POWDER, Category.POWDER,
		160, 1, 0, 120, 18, AMBIENT_TEMP, false,
		Color("#EBC367"), Color(0, 0, 0, 0), "1",
		"Warm granular quartz sand with natural strata variation.",
		"Melts into Glass from Lava or Lightning.")

	_reg(Id.SOIL, "Soil", "Soil", MatterState.POWDER, Category.POWDER,
		154, 1, 0, 80, 14, AMBIENT_TEMP, false,
		Color("#7B5434"), Color(0, 0, 0, 0), "",
		"Rich organic earth that absorbs Water and turns dark when damp.",
		"Damp Soil rapidly sprouts Seeds and feeds Plants.")

	_reg(Id.SALT, "Salt", "Salt", MatterState.POWDER, Category.POWDER,
		150, 1, 0, 140, 16, AMBIENT_TEMP, false,
		Color("#EFF4FA"), Color(0, 0, 0, 0), "",
		"Crisp crystalline mineral grains.",
		"Melts Ice on contact and dissolves into sparkling brine.")

	_reg(Id.SNOW, "Snow", "Snow", MatterState.POWDER, Category.POWDER,
		86, 1, 0, 30, 8, 52, false,
		Color("#DDF1FF"), Color(0.15, 0.28, 0.42, 0.08), "",
		"Light drifting winter snowflakes carried easily by wind.",
		"Melts into Water near warmth; chills Lava.")

	_reg(Id.ASH, "Ash", "Ash", MatterState.POWDER, Category.POWDER,
		72, 1, 0, 40, 6, AMBIENT_TEMP + 4, false,
		Color("#6B6F78"), Color(0, 0, 0, 0), "",
		"Feather-light soot left behind by burning Wood, Plants & Fuse.",
		"Mix with Water to create fertile Soil!")

	_reg(Id.GUNPOWDER, "Gunpowder", "Powder", MatterState.POWDER, Category.POWDER,
		146, 1, 240, 60, 4, AMBIENT_TEMP, false,
		Color("#3B3F46"), Color(0, 0, 0, 0), "8",
		"Coarse charcoal explosive powder.",
		"Violently chain-detonates from Fire, Sparks, Lava or Lightning.")

	# Liquids
	_reg(Id.WATER, "Water", "Water", MatterState.LIQUID, Category.LIQUID,
		100, 7, 0, 220, 10, AMBIENT_TEMP - 4, true,
		Color("#2A9DF4"), Color(0.04, 0.16, 0.30, 0.10), "2",
		"Fluid shimmering water that conducts electricity.",
		"Puts out Fire -> Steam. Cools Lava -> Obsidian. Waters Plants.")

	_reg(Id.OIL, "Oil", "Oil", MatterState.LIQUID, Category.LIQUID,
		78, 5, 225, 200, 12, AMBIENT_TEMP, false,
		Color("#4B3321"), Color(0, 0, 0, 0), "3",
		"Viscous iridescent crude oil that floats on top of Water.",
		"Ignites into rolling surface infernos above water pools!")

	_reg(Id.LAVA, "Lava", "Lava", MatterState.LIQUID, Category.LIQUID,
		205, 2, 0, 245, 20, 248, false,
		Color("#FF521B"), Color(1.0, 0.34, 0.06, 0.96), "5",
		"Thick glowing molten magma radiating intense heat.",
		"Melts Sand -> Glass. Water cools Lava -> Obsidian + Steam.")

	_reg(Id.ACID, "Acid", "Acid", MatterState.LIQUID, Category.LIQUID,
		110, 5, 0, 255, 14, AMBIENT_TEMP + 8, true,
		Color("#5EFB32"), Color(0.28, 1.0, 0.14, 0.65), "6",
		"Corrosive bubbling acid that eats Stone, Wood, Metal & more.",
		"Store safely inside Glass or Obsidian vessels!")

	_reg(Id.CRYO, "Liquid Cryo", "Cryo", MatterState.LIQUID, Category.LIQUID,
		88, 6, 0, 230, 12, 6, false,
		Color("#4FF3FF"), Color(0.18, 0.88, 1.0, 0.58), "",
		"Sub-zero liquid nitrogen that boils gently on warm surfaces.",
		"Flash-freezes Water -> Ice and turns Steam into falling Snow.")

	_reg(Id.NITRO, "Nitro", "Nitro", MatterState.LIQUID, Category.LIQUID,
		94, 4, 255, 190, 2, AMBIENT_TEMP, false,
		Color("#FF3B5C"), Color(1.0, 0.22, 0.36, 0.62), "",
		"Ultra-volatile glowing nitroglycerin fluid.",
		"Detonates massively on Fire, Sparks, Lightning, or shockwaves!")

	# Solids
	_reg(Id.STONE, "Stone", "Stone", MatterState.SOLID, Category.SOLID,
		255, 0, 0, 155, 140, AMBIENT_TEMP, false,
		Color("#727986"), Color(0, 0, 0, 0), "7",
		"Solid speckled bedrock for basins, caves, and ledges.",
		"Fireproof. Slowly dissolved by Acid or cracked by TNT.")

	_reg(Id.WOOD, "Wood", "Wood", MatterState.SOLID, Category.SOLID,
		255, 0, 85, 95, 72, AMBIENT_TEMP, false,
		Color("#8E5D34"), Color(0, 0, 0, 0), "",
		"Grained timber ideal for bridges, houses, and derricks.",
		"Catches Fire and smolders into glowing Embers and Ash.")

	_reg(Id.METAL, "Metal", "Metal", MatterState.SOLID, Category.SOLID,
		255, 0, 0, 190, 215, AMBIENT_TEMP, true,
		Color("#9EB0C4"), Color(0, 0, 0, 0), "",
		"Blast-resistant conductive steel alloy.",
		"Zap with Lightning to wire distant Fuses, TNT & Mortars!")

	_reg(Id.GLASS, "Glass", "Glass", MatterState.SOLID, Category.SOLID,
		255, 0, 0, 255, 48, AMBIENT_TEMP, false,
		Color("#A6E3F5"), Color(0.18, 0.45, 0.56, 0.14), "",
		"Crystal-clear silica glass formed by superheating Sand.",
		"100% Acid-proof! Shatters back into Sand from explosions.")

	_reg(Id.ICE, "Ice", "Ice", MatterState.SOLID, Category.SOLID,
		255, 0, 0, 90, 56, 40, false,
		Color("#9EE2FF"), Color(0.14, 0.42, 0.62, 0.18), "",
		"Gleaming solid ice crystal.",
		"Melts into Water near heat, Fire, Steam, or Salt.")

	_reg(Id.OBSIDIAN, "Obsidian", "Obsidian", MatterState.SOLID, Category.SOLID,
		255, 0, 0, 255, 240, AMBIENT_TEMP, false,
		Color("#2A1E3D"), Color(0.18, 0.08, 0.34, 0.18), "",
		"Volcanic glass forged where Lava meets Water or Cryo.",
		"Acid-proof and highly blast-resistant.")

	_reg(Id.CLONER, "Cloner", "Cloner", MatterState.SOLID, Category.SOLID,
		255, 0, 0, 255, 255, AMBIENT_TEMP, false,
		Color("#D946EF"), Color(0.82, 0.24, 0.94, 0.55), "",
		"Alchemical emitter that remembers & duplicates the first element it touches.",
		"Great for endless waterfalls, volcanoes, and sand hourglasses!")

	_reg(Id.VOID, "Void", "Void", MatterState.SOLID, Category.SOLID,
		255, 0, 0, 255, 255, AMBIENT_TEMP, false,
		Color("#1A132F"), Color(0.32, 0.14, 0.72, 0.45), "",
		"Swirling antimatter drain that consumes all adjacent particles.",
		"Pair with Cloner for perpetual contraptions.")

	# Gas & Life
	_reg(Id.SEED, "Seed", "Seed", MatterState.POWDER, Category.NATURE,
		132, 1, 130, 55, 10, AMBIENT_TEMP, false,
		Color("#B5D95B"), Color(0, 0, 0, 0), "",
		"Falling botanical seed pod.",
		"Drop on Soil or Sand & add Water to sprout branching Plants!")

	_reg(Id.PLANT, "Plant", "Plant", MatterState.SOLID, Category.NATURE,
		255, 0, 165, 50, 26, AMBIENT_TEMP, false,
		Color("#34C759"), Color(0.06, 0.28, 0.10, 0.12), "9",
		"Living foliage that drinks Water to grow stems & colorful blossoms.",
		"Burns wildly in chain-reaction wildfires when ignited!")

	_reg(Id.BLOSSOM, "Blossom", "Blossom", MatterState.SOLID, Category.NATURE,
		255, 0, 195, 35, 14, AMBIENT_TEMP, false,
		Color("#FF77B7"), Color(0.82, 0.28, 0.56, 0.32), "",
		"Delicate glowing petals bloomed naturally atop hydrated Plants.",
		"Grows spontaneously when Plants thrive on Water.")

	_reg(Id.FIRE, "Fire", "Fire", MatterState.GAS, Category.NATURE,
		18, 2, 0, 255, 0, 240, false,
		Color("#FF8A1E"), Color(1.0, 0.48, 0.08, 1.0), "4",
		"Roaring buoyant flames that rise, flicker, and ignite flammables.",
		"Water extinguishes Fire into rising Steam.")

	_reg(Id.EMBER, "Ember", "Ember", MatterState.SOLID, Category.NATURE,
		255, 0, 0, 110, 20, 224, false,
		Color("#FF5818"), Color(1.0, 0.28, 0.04, 0.88), "",
		"Smoldering hot charcoal burning down into Ash.",
		"Continues radiating heat and spawning flames.")

	_reg(Id.STEAM, "Steam", "Steam", MatterState.GAS, Category.NATURE,
		14, 3, 0, 255, 0, 164, false,
		Color("#C9DCE8"), Color(0.24, 0.34, 0.42, 0.12), "",
		"Hot translucent water vapor that rises into the upper chamber.",
		"Condenses back into falling rain droplets when cooled!")

	_reg(Id.SMOKE, "Smoke", "Smoke", MatterState.GAS, Category.NATURE,
		16, 3, 0, 255, 0, 118, false,
		Color("#505560"), Color(0, 0, 0, 0), "",
		"Billowing gray soot clouds pushed effortlessly by wind.",
		"Drifts upward and slowly dissipates.")

	_reg(Id.GAS, "Methane Gas", "Gas", MatterState.GAS, Category.NATURE,
		20, 4, 252, 255, 0, AMBIENT_TEMP, false,
		Color("#B5CF4A"), Color(0.32, 0.44, 0.08, 0.20), "",
		"Subtle flammable vapor that rises and fills pockets.",
		"One single spark triggers a rolling flash explosion!")

	# Pyrotechnics & FX
	_reg(Id.FUSE, "Fuse", "Fuse", MatterState.SOLID, Category.PYRO,
		255, 0, 210, 65, 22, AMBIENT_TEMP, false,
		Color("#D64545"), Color(0.26, 0.06, 0.04, 0.14), "",
		"Braided pyrotechnic delay cord.",
		"Wire between TNT, Gunpowder & Mortars for timed shows!")

	_reg(Id.TNT, "TNT", "TNT", MatterState.SOLID, Category.PYRO,
		255, 0, 200, 100, 10, AMBIENT_TEMP, false,
		Color("#E53935"), Color(0.65, 0.08, 0.06, 0.24), "",
		"Heavy high-explosive hazard charge.",
		"Ignite via Fire, Fuse, Lava, or Electric Metal for a huge blast!")

	_reg(Id.MORTAR, "Mortar Shell", "Mortar", MatterState.SOLID, Category.PYRO,
		255, 0, 220, 120, 16, AMBIENT_TEMP, false,
		Color("#FFBE0B"), Color(0.62, 0.44, 0.06, 0.30), "",
		"Dormant firework launcher tube waiting for ignition.",
		"Touch with Fuse, Fire, or electrified Metal to fire a rocket!")

	_reg(Id.SPARK, "Spark", "Spark", MatterState.ENERGY, Category.PYRO,
		60, 1, 0, 255, 0, 220, false,
		Color("#FFE066"), Color(1.0, 0.85, 0.28, 1.0), "",
		"Glowing incandescent pyrotechnic ember.",
		"Ignites Oil, Gas, Gunpowder, Fuse & Plants on impact.")

	_reg(Id.FIREWORK, "Firework", "Firework", MatterState.ACTION, Category.PYRO,
		0, 0, 0, 255, 0, 230, false,
		Color("#FF5CA8"), Color(1.0, 0.36, 0.68, 1.0), "0",
		"Instant-launch rocket with 6 dazzling starburst patterns!",
		"Click or drag to launch Peony, Ring, Willow, Crossette & Spiral bursts.")

	_reg(Id.LIGHTNING, "Lightning", "Bolt", MatterState.ACTION, Category.PYRO,
		0, 0, 0, 255, 0, 255, true,
		Color("#68E8FF"), Color(0.38, 0.88, 1.0, 1.0), "",
		"Crackling high-voltage bolt from cursor downward.",
		"Electrifies Metal & Water; fuses Sand into Fulgurite Glass!")

	_reg(Id.METEOR, "Meteor", "Meteor", MatterState.ACTION, Category.PYRO,
		0, 0, 0, 255, 0, 255, false,
		Color("#FF922B"), Color(1.0, 0.56, 0.14, 1.0), "",
		"Hurls a blazing molten asteroid into the chamber!",
		"Leaves a flaming crater of Lava, sparks & flying debris.")


static func _reg(
	id: int,
	display_name: String,
	short_name: String,
	state: int,
	cat: int,
	density: int,
	dispersion: int,
	flam: int,
	a_res: int,
	b_res: int,
	temp: int,
	is_cond: bool,
	swatch: Color,
	glow: Color,
	hotkey: String,
	desc: String,
	hint: String
) -> void:
	names[id] = display_name
	short_names[id] = short_name
	descriptions[id] = desc
	hints[id] = hint
	states[id] = state
	categories[id] = cat
	densities[id] = density
	dispersions[id] = dispersion
	flammabilities[id] = flam
	acid_resist[id] = a_res
	blast_resist[id] = b_res
	base_temps[id] = temp
	conductive[id] = 1 if is_cond else 0
	swatches[id] = swatch
	glows[id] = glow
	hotkeys[id] = hotkey


static func get_state_label(id: int) -> String:
	ensure_init()
	if id < 0 or id >= Id.COUNT:
		return "Unknown"
	match states[id]:
		MatterState.EMPTY:
			return "Air"
		MatterState.POWDER:
			return "Powder"
		MatterState.LIQUID:
			return "Liquid"
		MatterState.SOLID:
			return "Solid"
		MatterState.GAS:
			return "Gas"
		MatterState.ENERGY:
			return "Energy"
		MatterState.ACTION:
			return "Launcher"
	return "Matter"


static func temp_byte_to_celsius(t: int) -> int:
	# Maps 0 -> -196C (liquid N2), 96 -> 22C (ambient), 255 -> 1250C (lava/plasma)
	if t <= AMBIENT_TEMP:
		var frac: float = float(t) / float(AMBIENT_TEMP)
		return int(round(lerpf(-196.0, 22.0, frac)))
	var hfrac: float = float(t - AMBIENT_TEMP) / float(255 - AMBIENT_TEMP)
	return int(round(lerpf(22.0, 1250.0, hfrac * hfrac * 0.72 + hfrac * 0.28)))


static func get_elements_in_category(cat: int) -> Array[int]:
	ensure_init()
	var out: Array[int] = []
	for eid in PALETTE_ORDER:
		if cat == Category.ALL or categories[eid] == cat:
			out.append(eid)
	return out
