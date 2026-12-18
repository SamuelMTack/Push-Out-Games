class_name GameData
extends RefCounted
## Original RPG data catalog for D-Ark Knight Chronicles 3:
## Original Lv 1-100 XP progression curve, Proficiency Ranks (I-X), 11 knightly skills,
## original resource/equipment tiers, 6 dark-fantasy realms (18 foes), and Citadel Market upgrades.

const MAX_LEVEL := 100
const MAX_PROFICIENCY_RANK := 10
const PROFICIENCY_ROMAN: Array[String] = ["0", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]

const SKILL_ORDER: Array[String] = [
	"forestry",
	"quarrying",
	"angling",
	"provisioning",
	"forging",
	"brewcraft",
	"artificing",
	"enchanting",
]

const COMBAT_SKILLS: Array[String] = [
	"precision",
	"might",
	"fortitude",
	"vitality",
]

const EQUIP_SLOTS: Array[String] = [
	"blade",
	"bastion",
	"helm",
	"cuirass",
	"signet",
	"medallion",
	"glyph",
]

const SKILLS: Dictionary = {
	"forestry": {
		"name": "Forestry",
		"category": "gathering",
		"color": Color("#54D484"),
		"short": "FOR",
		"verb": "Felling",
		"desc": "Fell ancient timber across dark groves for Artificing, Brewcraft, and Coin.",
	},
	"quarrying": {
		"name": "Quarrying",
		"category": "gathering",
		"color": Color("#8CA6C7"),
		"short": "QRY",
		"verb": "Excavating",
		"desc": "Excavate rare veins of Copper, Cobalt, Orichalcum, Astralium, Solaris, and Crystals.",
	},
	"angling": {
		"name": "Angling",
		"category": "gathering",
		"color": Color("#48CBE8"),
		"short": "ANG",
		"verb": "Casting",
		"desc": "Haul river catches and deep-sea leviathans to cook into Battle Rations.",
	},
	"provisioning": {
		"name": "Provisioning",
		"category": "artisan",
		"color": Color("#F59842"),
		"short": "PRV",
		"verb": "Roasting",
		"desc": "Prepare hearty Battle Rations to keep your D-Ark Knight fighting through bosses.",
	},
	"forging": {
		"name": "Forging",
		"category": "artisan",
		"color": Color("#E06D4A"),
		"short": "FRG",
		"verb": "Tempering",
		"desc": "Smelt metal ingots and temper Blades, Bastions, Helms, and Cuirasses.",
	},
	"brewcraft": {
		"name": "Brewcraft",
		"category": "artisan",
		"color": Color("#BA6EFF"),
		"short": "BRW",
		"verb": "Distilling",
		"desc": "Distill potent Tonics, Battle Draughts, and D-Ark Overdrive Elixirs.",
	},
	"artificing": {
		"name": "Artificing",
		"category": "artisan",
		"color": Color("#F2CB4E"),
		"short": "ART",
		"verb": "Inscribing",
		"desc": "Inscribe excavated crystals into Signet Rings and Medallions for permanent power.",
	},
	"enchanting": {
		"name": "Enchanting",
		"category": "artisan",
		"color": Color("#5EE8FA"),
		"short": "ENC",
		"verb": "Channeling",
		"desc": "Imbue arcane essence into [D] Keycap Glyphs that amplify Keystrikes, Crits, and Overdrive.",
	},
	"precision": {
		"name": "Precision",
		"category": "combat",
		"color": Color("#F2685C"),
		"short": "PRC",
		"verb": "Battling",
		"desc": "Raises Hit Accuracy and unlocks higher-tier Forged Blades.",
	},
	"might": {
		"name": "Might",
		"category": "combat",
		"color": Color("#EB4646"),
		"short": "MGT",
		"verb": "Battling",
		"desc": "Raises Weapon Max Damage and Active Click / [D] Keystrike Damage.",
	},
	"fortitude": {
		"name": "Fortitude",
		"category": "combat",
		"color": Color("#5CA6F5"),
		"short": "FTD",
		"verb": "Battling",
		"desc": "Raises Evasion, Armor Mitigation %, and unlocks heavier Helms, Bastions & Cuirasses.",
	},
	"vitality": {
		"name": "Vitality",
		"category": "combat",
		"color": Color("#54E08A"),
		"short": "VIT",
		"verb": "Battling",
		"desc": "Determines your Knight's Maximum Health (100 base + 15 HP per level).",
	},
}

# ==============================================================================
# ORIGINAL ITEMS CATALOG
# ==============================================================================
const ITEMS: Dictionary = {
	# --- Timber ---
	"pine_timber": {"name": "Pine Timber", "cat": "resource", "value": 4, "color": Color("#A97E52")},
	"birch_timber": {"name": "Birch Timber", "cat": "resource", "value": 10, "color": Color("#C9B38C")},
	"cedar_timber": {"name": "Cedar Timber", "cat": "resource", "value": 24, "color": Color("#B86E4B")},
	"ironwood_timber": {"name": "Ironwood Timber", "cat": "resource", "value": 48, "color": Color("#756E66")},
	"amberbark_timber": {"name": "Amberbark Timber", "cat": "resource", "value": 92, "color": Color("#E0933D")},
	"shadowbark_timber": {"name": "Shadowbark Timber", "cat": "resource", "value": 175, "color": Color("#6F5796")},
	"starwood_timber": {"name": "Starwood Timber", "cat": "resource", "value": 360, "color": Color("#63E0D4")},

	# --- Raw Ores ---
	"copper_chunk": {"name": "Copper Ore", "cat": "resource", "value": 6, "color": Color("#D47E46")},
	"wrought_iron_ore": {"name": "Wrought Iron Ore", "cat": "resource", "value": 16, "color": Color("#8E949E")},
	"ember_coal": {"name": "Ember Coal", "cat": "resource", "value": 28, "color": Color("#464D59")},
	"cobalt_ore": {"name": "Cobalt Ore", "cat": "resource", "value": 64, "color": Color("#5988E6")},
	"orichalcum_ore": {"name": "Orichalcum Ore", "cat": "resource", "value": 140, "color": Color("#4DB579")},
	"astralium_ore": {"name": "Astralium Ore", "cat": "resource", "value": 295, "color": Color("#52DEF2")},
	"solaris_ore": {"name": "Solaris Ore", "cat": "resource", "value": 610, "color": Color("#F5A63B")},

	# --- Smelted Ingots ---
	"bronze_ingot": {"name": "Bronze Ingot", "cat": "resource", "value": 16, "color": Color("#CC8445")},
	"iron_ingot": {"name": "Wrought Iron Ingot", "cat": "resource", "value": 40, "color": Color("#AEB6C2")},
	"steel_ingot": {"name": "Tempered Steel Ingot", "cat": "resource", "value": 88, "color": Color("#D5DFEB")},
	"cobalt_ingot": {"name": "Cobalt Ingot", "cat": "resource", "value": 185, "color": Color("#6B9AF7")},
	"orichalcum_ingot": {"name": "Orichalcum Ingot", "cat": "resource", "value": 400, "color": Color("#5ED18B")},
	"astralium_ingot": {"name": "Astralium Ingot", "cat": "resource", "value": 820, "color": Color("#66E8FA")},
	"solaris_ingot": {"name": "Solaris Ingot", "cat": "resource", "value": 1720, "color": Color("#FFB84D")},

	# --- Crystals & Spoils ---
	"sunstone_crystal": {"name": "Sunstone Crystal", "cat": "resource", "value": 90, "color": Color("#F7C143")},
	"tideglass_crystal": {"name": "Tideglass Crystal", "cat": "resource", "value": 200, "color": Color("#4290F7")},
	"bloodstone_crystal": {"name": "Bloodstone Crystal", "cat": "resource", "value": 440, "color": Color("#F2465B")},
	"verdantite_crystal": {"name": "Verdantite Crystal", "cat": "resource", "value": 820, "color": Color("#3CE080")},
	"starprism_crystal": {"name": "Starprism Crystal", "cat": "resource", "value": 1580, "color": Color("#D9F8FF")},
	"shadow_essence": {"name": "Shadow Essence", "cat": "loot", "value": 34, "color": Color("#AD73FF")},
	"umbral_shard": {"name": "Umbral Shard", "cat": "loot", "value": 500, "color": Color("#DE52F7")},
	"wyrm_scale": {"name": "Solaris Wyrm Scale", "cat": "loot", "value": 340, "color": Color("#F56442")},

	# --- Raw Catches ---
	"raw_minnow": {"name": "River Minnow", "cat": "resource", "value": 5, "color": Color("#F2A0A0")},
	"raw_perch": {"name": "Silver Perch", "cat": "resource", "value": 12, "color": Color("#82ACD1")},
	"raw_carp": {"name": "Golden Carp", "cat": "resource", "value": 26, "color": Color("#E0BD63")},
	"raw_pike": {"name": "Frost Pike", "cat": "resource", "value": 54, "color": Color("#7BCAD9")},
	"raw_crab": {"name": "Crimson Crab", "cat": "resource", "value": 110, "color": Color("#DB5C3E")},
	"raw_eel": {"name": "Abyssal Eel", "cat": "resource", "value": 230, "color": Color("#7B8FBA")},
	"raw_leviathan": {"name": "Leviathan Fin", "cat": "resource", "value": 460, "color": Color("#7388F0")},

	# --- Battle Rations (Healing Food) ---
	"ration_minnow": {"name": "Skewered Minnows", "cat": "food", "value": 11, "heal": 35, "color": Color("#FF9E6B")},
	"ration_perch": {"name": "Herbed Perch", "cat": "food", "value": 25, "heal": 65, "color": Color("#E3AD74")},
	"ration_carp": {"name": "Glazed Carp", "cat": "food", "value": 54, "heal": 110, "color": Color("#F5C37F")},
	"ration_pike": {"name": "Smoked Frost Pike", "cat": "food", "value": 108, "heal": 175, "color": Color("#7FD6E8")},
	"ration_crab": {"name": "Spiced Crimson Crab", "cat": "food", "value": 220, "heal": 270, "color": Color("#FF5A40")},
	"ration_eel": {"name": "Charred Abyssal Eel", "cat": "food", "value": 440, "heal": 420, "color": Color("#B294E6")},
	"ration_leviathan": {"name": "Knight's Leviathan Feast", "cat": "food", "value": 890, "heal": 680, "color": Color("#FFD86B")},

	# --- Brewcraft Tonics ---
	"tonic_quicksilver": {
		"name": "Quicksilver Tonic", "cat": "potion", "value": 125, "color": Color("#5EE8F7"),
		"charges": 25, "effect": "skill_speed", "potency": 0.22,
		"desc": "+22% Gathering & Artisan Speed for 25 cycles.",
	},
	"tonic_berserker": {
		"name": "Berserker Draught", "cat": "potion", "value": 250, "color": Color("#FF6161"),
		"charges": 30, "effect": "combat_dmg", "potency": 0.25,
		"desc": "+25% Weapon & [D] Keystrike Damage for 30 strikes.",
	},
	"tonic_ironhide": {
		"name": "Ironhide Draught", "cat": "potion", "value": 380, "color": Color("#78ACF7"),
		"charges": 30, "effect": "damage_reduction", "potency": 0.12,
		"desc": "+12% Damage Mitigation in Combat for 30 hits taken.",
	},
	"tonic_gilded": {
		"name": "Gilded Brew", "cat": "potion", "value": 540, "color": Color("#FFD652"),
		"charges": 30, "effect": "gold_boost", "potency": 0.40,
		"desc": "+40% Coin & Spoils value for 30 harvests/kills.",
	},
	"tonic_dsurge": {
		"name": "D-Surge Vial", "cat": "potion", "value": 720, "color": Color("#C46BFF"),
		"charges": 40, "effect": "click_power", "potency": 0.55,
		"desc": "+55% Click & [D] Keystrike Power for 40 presses.",
	},
	"tonic_ark_overdrive": {
		"name": "Ark-Overdrive Elixir", "cat": "potion", "value": 1320, "color": Color("#FF8AED"),
		"charges": 35, "effect": "overdrive_rate", "potency": 0.75,
		"desc": "+75% D-Ark Overdrive Charge Rate & +20% Crit for 35 strikes.",
	},

	# --- Blades (Weapon Slot) ---
	"bronze_blade": {
		"name": "Bronze Shortsword", "cat": "equipment", "slot": "blade", "value": 58, "color": Color("#CC8445"),
		"req_precision": 1, "atk": 12, "str": 10, "speed": 2.25, "click_bonus": 4,
	},
	"iron_blade": {
		"name": "Wrought Broadsword", "cat": "equipment", "slot": "blade", "value": 148, "color": Color("#AEB6C2"),
		"req_precision": 10, "atk": 25, "str": 23, "speed": 2.15, "click_bonus": 10,
	},
	"steel_blade": {
		"name": "Tempered Claymore", "cat": "equipment", "slot": "blade", "value": 360, "color": Color("#D5DFEB"),
		"req_precision": 22, "atk": 44, "str": 40, "speed": 2.05, "click_bonus": 18,
	},
	"cobalt_blade": {
		"name": "Cobalt Greatsword", "cat": "equipment", "slot": "blade", "value": 790, "color": Color("#6B9AF7"),
		"req_precision": 36, "atk": 70, "str": 66, "speed": 1.95, "click_bonus": 30,
	},
	"orichalcum_blade": {
		"name": "Orichalcum Warblade", "cat": "equipment", "slot": "blade", "value": 1740, "color": Color("#5ED18B"),
		"req_precision": 50, "atk": 108, "str": 102, "speed": 1.85, "click_bonus": 48,
	},
	"astralium_blade": {
		"name": "Astralium Edge", "cat": "equipment", "slot": "blade", "value": 3800, "color": Color("#66E8FA"),
		"req_precision": 66, "atk": 162, "str": 154, "speed": 1.72, "click_bonus": 76,
	},
	"solaris_blade": {
		"name": "Solaris Dawnblade", "cat": "equipment", "slot": "blade", "value": 8900, "color": Color("#FFB84D"),
		"req_precision": 82, "atk": 240, "str": 232, "speed": 1.60, "click_bonus": 122,
	},
	"fang_cleaver": {
		"name": "Direhound Fang Cleaver", "cat": "equipment", "slot": "blade", "value": 440, "color": Color("#82DB5C"),
		"req_precision": 8, "atk": 32, "str": 36, "speed": 1.90, "click_bonus": 16,
	},
	"obsidian_halberd": {
		"name": "Obsidian Knight Halberd", "cat": "equipment", "slot": "blade", "value": 5100, "color": Color("#A366FF"),
		"req_precision": 56, "atk": 152, "str": 172, "speed": 1.80, "click_bonus": 94,
	},
	"sunfire_reaver": {
		"name": "Sunfire Wyrm Reaver", "cat": "equipment", "slot": "blade", "value": 15500, "color": Color("#FF783B"),
		"req_precision": 80, "atk": 278, "str": 288, "speed": 1.52, "click_bonus": 172,
	},

	# --- Bastions (Shield Slot) ---
	"bronze_bastion": {
		"name": "Bronze Buckler", "cat": "equipment", "slot": "bastion", "value": 52, "color": Color("#CC8445"),
		"req_fortitude": 1, "def": 10, "dr": 0.02, "hp_bonus": 15,
	},
	"iron_bastion": {
		"name": "Wrought Heater Shield", "cat": "equipment", "slot": "bastion", "value": 140, "color": Color("#AEB6C2"),
		"req_fortitude": 10, "def": 23, "dr": 0.04, "hp_bonus": 35,
	},
	"steel_bastion": {
		"name": "Tempered Tower Shield", "cat": "equipment", "slot": "bastion", "value": 340, "color": Color("#D5DFEB"),
		"req_fortitude": 22, "def": 40, "dr": 0.06, "hp_bonus": 70,
	},
	"cobalt_bastion": {
		"name": "Cobalt Aegis", "cat": "equipment", "slot": "bastion", "value": 750, "color": Color("#6B9AF7"),
		"req_fortitude": 36, "def": 64, "dr": 0.09, "hp_bonus": 115,
	},
	"orichalcum_bastion": {
		"name": "Orichalcum Bulwark", "cat": "equipment", "slot": "bastion", "value": 1650, "color": Color("#5ED18B"),
		"req_fortitude": 50, "def": 98, "dr": 0.12, "hp_bonus": 180,
	},
	"astralium_bastion": {
		"name": "Astralium Ward", "cat": "equipment", "slot": "bastion", "value": 3600, "color": Color("#66E8FA"),
		"req_fortitude": 66, "def": 146, "dr": 0.16, "hp_bonus": 265,
	},
	"solaris_bastion": {
		"name": "Solaris Bastion", "cat": "equipment", "slot": "bastion", "value": 8600, "color": Color("#FFB84D"),
		"req_fortitude": 82, "def": 220, "dr": 0.21, "hp_bonus": 400,
	},
	"basalt_wall": {
		"name": "Basalt Construct Wall", "cat": "equipment", "slot": "bastion", "value": 1220, "color": Color("#A6937E"),
		"req_fortitude": 24, "def": 60, "dr": 0.10, "hp_bonus": 150,
	},

	# --- Helms ---
	"bronze_helm": {
		"name": "Bronze Barbute", "cat": "equipment", "slot": "helm", "value": 48, "color": Color("#CC8445"),
		"req_fortitude": 1, "def": 8, "dr": 0.01, "hp_bonus": 12,
	},
	"iron_helm": {
		"name": "Wrought Greathelm", "cat": "equipment", "slot": "helm", "value": 130, "color": Color("#AEB6C2"),
		"req_fortitude": 10, "def": 19, "dr": 0.03, "hp_bonus": 28,
	},
	"steel_helm": {
		"name": "Tempered Knight Helm", "cat": "equipment", "slot": "helm", "value": 315, "color": Color("#D5DFEB"),
		"req_fortitude": 22, "def": 34, "dr": 0.04, "hp_bonus": 55,
	},
	"cobalt_helm": {
		"name": "Cobalt Visor", "cat": "equipment", "slot": "helm", "value": 710, "color": Color("#6B9AF7"),
		"req_fortitude": 36, "def": 55, "dr": 0.06, "hp_bonus": 95,
	},
	"orichalcum_helm": {
		"name": "Orichalcum Crest Helm", "cat": "equipment", "slot": "helm", "value": 1560, "color": Color("#5ED18B"),
		"req_fortitude": 50, "def": 86, "dr": 0.08, "hp_bonus": 150,
	},
	"astralium_helm": {
		"name": "Astralium Warhelm", "cat": "equipment", "slot": "helm", "value": 3400, "color": Color("#66E8FA"),
		"req_fortitude": 66, "def": 128, "dr": 0.11, "hp_bonus": 225,
	},
	"solaris_helm": {
		"name": "Solaris Greathelm", "cat": "equipment", "slot": "helm", "value": 8000, "color": Color("#FFB84D"),
		"req_fortitude": 82, "def": 190, "dr": 0.14, "hp_bonus": 340,
	},
	"crown_of_dark_key": {
		"name": "Crown of the D-Ark Key", "cat": "equipment", "slot": "helm", "value": 28000, "color": Color("#FFD84D"),
		"req_fortitude": 76, "def": 225, "dr": 0.18, "hp_bonus": 480, "str": 70, "click_bonus": 240,
	},

	# --- Cuirasses (Body Armor Slot) ---
	"bronze_cuirass": {
		"name": "Bronze Cuirass", "cat": "equipment", "slot": "cuirass", "value": 78, "color": Color("#CC8445"),
		"req_fortitude": 1, "def": 14, "dr": 0.03, "hp_bonus": 25,
	},
	"iron_cuirass": {
		"name": "Wrought Iron Hauberk", "cat": "equipment", "slot": "cuirass", "value": 205, "color": Color("#AEB6C2"),
		"req_fortitude": 10, "def": 31, "dr": 0.05, "hp_bonus": 58,
	},
	"steel_cuirass": {
		"name": "Tempered Steel Cuirass", "cat": "equipment", "slot": "cuirass", "value": 480, "color": Color("#D5DFEB"),
		"req_fortitude": 22, "def": 54, "dr": 0.07, "hp_bonus": 100,
	},
	"cobalt_cuirass": {
		"name": "Cobalt Battleplate", "cat": "equipment", "slot": "cuirass", "value": 1090, "color": Color("#6B9AF7"),
		"req_fortitude": 36, "def": 90, "dr": 0.10, "hp_bonus": 170,
	},
	"orichalcum_cuirass": {
		"name": "Orichalcum Mail", "cat": "equipment", "slot": "cuirass", "value": 2360, "color": Color("#5ED18B"),
		"req_fortitude": 50, "def": 136, "dr": 0.13, "hp_bonus": 255,
	},
	"astralium_cuirass": {
		"name": "Astralium Harness", "cat": "equipment", "slot": "cuirass", "value": 5100, "color": Color("#66E8FA"),
		"req_fortitude": 66, "def": 198, "dr": 0.17, "hp_bonus": 370,
	},
	"solaris_cuirass": {
		"name": "Solaris Sovereign Plate", "cat": "equipment", "slot": "cuirass", "value": 11800, "color": Color("#FFB84D"),
		"req_fortitude": 82, "def": 288, "dr": 0.22, "hp_bonus": 550,
	},

	# --- Signet Rings & Medallions ---
	"sunstone_signet": {
		"name": "Sunstone Signet of Fortune", "cat": "equipment", "slot": "signet", "value": 295, "color": Color("#F7C143"),
		"atk": 9, "click_bonus": 11, "gold_mult": 0.15,
	},
	"tideglass_signet": {
		"name": "Tideglass Signet of Craft", "cat": "equipment", "slot": "signet", "value": 680, "color": Color("#4290F7"),
		"atk": 18, "def": 16, "skill_speed": 0.12, "click_bonus": 20,
	},
	"bloodstone_signet": {
		"name": "Bloodstone Signet of Might", "cat": "equipment", "slot": "signet", "value": 1540, "color": Color("#F2465B"),
		"atk": 34, "str": 38, "click_bonus": 42,
	},
	"blight_fang_signet": {
		"name": "Blight-Weaver Signet", "cat": "equipment", "slot": "signet", "value": 2350, "color": Color("#63E868"),
		"atk": 46, "str": 52, "click_bonus": 56,
	},
	"verdantite_medallion": {
		"name": "Verdantite Heart Medallion", "cat": "equipment", "slot": "medallion", "value": 2750, "color": Color("#3CE080"),
		"def": 45, "dr": 0.06, "hp_bonus": 195, "click_bonus": 35,
	},
	"starprism_medallion": {
		"name": "Starprism Vanguard Medallion", "cat": "equipment", "slot": "medallion", "value": 6100, "color": Color("#D9F8FF"),
		"atk": 72, "str": 76, "def": 62, "dr": 0.08, "hp_bonus": 280, "click_bonus": 84,
	},
	"solaris_ark_relic": {
		"name": "Solaris Ark Medallion", "cat": "equipment", "slot": "medallion", "value": 15600, "color": Color("#FF96EA"),
		"atk": 118, "str": 128, "def": 100, "dr": 0.12, "hp_bonus": 450, "skill_speed": 0.15, "click_bonus": 156,
	},

	# --- Enchanting [D] Keycap Glyphs (7th Equipment Slot: glyph) ---
	"glyph_spark": {
		"name": "Spark [D] Glyph", "cat": "equipment", "slot": "glyph", "value": 240, "color": Color("#5EE8FA"),
		"click_bonus": 14, "overdrive_mult": 0.12, "desc": "+12% D-Ark Overdrive charge speed",
	},
	"glyph_tempest": {
		"name": "Tempest [D] Glyph", "cat": "equipment", "slot": "glyph", "value": 640, "color": Color("#6B9AF7"),
		"atk": 18, "str": 20, "click_bonus": 28, "crit_bonus": 0.08, "desc": "+8% Keystrike Crit chance",
	},
	"glyph_gilded": {
		"name": "Gilded Fortune Glyph", "cat": "equipment", "slot": "glyph", "value": 1480, "color": Color("#FFD55E"),
		"click_bonus": 42, "gold_mult": 0.25, "overdrive_mult": 0.16, "desc": "+25% Coin & +16% Overdrive rate",
	},
	"glyph_vampiric": {
		"name": "Sanguine Siphon Glyph", "cat": "equipment", "slot": "glyph", "value": 3100, "color": Color("#F5506F"),
		"str": 44, "hp_bonus": 160, "click_bonus": 68, "od_heal": 0.06, "desc": "Overdrive heals +6% Max HP!",
	},
	"glyph_astral": {
		"name": "Astral Rhythm Glyph", "cat": "equipment", "slot": "glyph", "value": 6400, "color": Color("#66E8FA"),
		"atk": 65, "def": 55, "skill_speed": 0.18, "click_bonus": 108, "overdrive_mult": 0.22,
	},
	"glyph_solaris": {
		"name": "Solaris Overlord Glyph", "cat": "equipment", "slot": "glyph", "value": 13800, "color": Color("#FFB84D"),
		"atk": 95, "str": 115, "click_bonus": 175, "crit_bonus": 0.14, "overdrive_mult": 0.30,
	},
	"glyph_eternal_matrix": {
		"name": "Eternal D-Ark Matrix", "cat": "equipment", "slot": "glyph", "value": 32000, "color": Color("#DE6BFF"),
		"atk": 145, "str": 165, "def": 135, "dr": 0.10, "hp_bonus": 380, "skill_speed": 0.18,
		"click_bonus": 280, "crit_bonus": 0.18, "overdrive_mult": 0.40, "od_heal": 0.08,
	},

	# --- Exclusive Dungeon Relics ---
	"lich_frostblade": {
		"name": "Ashen Lich's Frostblade", "cat": "equipment", "slot": "blade", "value": 1950, "color": Color("#75E2FF"),
		"req_precision": 25, "atk": 68, "str": 76, "speed": 1.85, "click_bonus": 42,
	},
	"molten_bastion": {
		"name": "Molten Warden's Bastion", "cat": "equipment", "slot": "bastion", "value": 4600, "color": Color("#FF7D3B"),
		"req_fortitude": 45, "def": 122, "dr": 0.15, "hp_bonus": 260, "click_bonus": 36,
	},
	"malakor_signet": {
		"name": "Malakor's Crimson Signet", "cat": "equipment", "slot": "signet", "value": 8200, "color": Color("#F5385A"),
		"atk": 78, "str": 88, "hp_bonus": 210, "click_bonus": 96, "od_heal": 0.05,
	},
	"eclipse_cuirass": {
		"name": "Eclipse Archon Cuirass", "cat": "equipment", "slot": "cuirass", "value": 24000, "color": Color("#C26BFF"),
		"req_fortitude": 78, "def": 315, "dr": 0.25, "hp_bonus": 660, "str": 55, "click_bonus": 140,
	},

	# --- Openable Dungeon Treasure Chests ---
	"chest_ashen": {
		"name": "Ashen Vault Chest", "cat": "chest", "value": 450, "color": Color("#9EC8D9"),
		"desc": "Open in Vault for Coin, Crystals, Tonics & rare Lich's Frostblade!",
		"chest_tier": 1,
	},
	"chest_foundry": {
		"name": "Foundry Reliquary", "cat": "chest", "value": 1200, "color": Color("#FF9A4D"),
		"desc": "Open in Vault for Ingots, Crystals & rare Molten Bastion!",
		"chest_tier": 2,
	},
	"chest_crimson": {
		"name": "Crimson Nightmare Coffer", "cat": "chest", "value": 2900, "color": Color("#F54B6E"),
		"desc": "Open in Vault for High-Tier Rations, Shards & Malakor's Signet!",
		"chest_tier": 3,
	},
	"chest_eclipse": {
		"name": "Eclipse Sovereign Chest", "cat": "chest", "value": 7200, "color": Color("#D473FF"),
		"desc": "Open in Vault for Solaris Loot, Overdrive Elixirs & Eclipse Cuirass!",
		"chest_tier": 4,
	},
}

# ==============================================================================
# SKILL ACTIONS & RECIPES
# ==============================================================================
const SKILL_ACTIONS: Dictionary = {
	"forestry": [
		{"id": "for_pine", "name": "Pine Grove", "level": 1, "xp": 16, "time": 2.3, "output": "pine_timber", "qty": 1, "accent": Color("#54C46B")},
		{"id": "for_birch", "name": "Silver Birch", "level": 10, "xp": 38, "time": 2.9, "output": "birch_timber", "qty": 1, "accent": Color("#C2B58F")},
		{"id": "for_cedar", "name": "Red Cedar", "level": 22, "xp": 78, "time": 3.5, "output": "cedar_timber", "qty": 1, "accent": Color("#C4744F")},
		{"id": "for_ironwood", "name": "Ironwood Stand", "level": 36, "xp": 142, "time": 4.1, "output": "ironwood_timber", "qty": 1, "accent": Color("#8A847D")},
		{"id": "for_amberbark", "name": "Amberbark Tree", "level": 50, "xp": 240, "time": 4.8, "output": "amberbark_timber", "qty": 1, "accent": Color("#E69840")},
		{"id": "for_shadowbark", "name": "Shadowbark Giant", "level": 66, "xp": 410, "time": 5.6, "output": "shadowbark_timber", "qty": 1, "accent": Color("#8266AD")},
		{"id": "for_starwood", "name": "Starwood Elder", "level": 82, "xp": 740, "time": 6.6, "output": "starwood_timber", "qty": 1, "accent": Color("#63E6D8")},
	],
	"quarrying": [
		{"id": "qry_copper", "name": "Copper Seam", "level": 1, "xp": 18, "time": 2.4, "output": "copper_chunk", "qty": 1, "accent": Color("#D47E46")},
		{"id": "qry_iron", "name": "Wrought Iron Vein", "level": 12, "xp": 44, "time": 3.0, "output": "wrought_iron_ore", "qty": 1, "accent": Color("#9DA5B0")},
		{"id": "qry_coal", "name": "Ember Coal Bed", "level": 24, "xp": 82, "time": 3.5, "output": "ember_coal", "qty": 1, "accent": Color("#5C6675")},
		{"id": "qry_cobalt", "name": "Cobalt Deposit", "level": 38, "xp": 158, "time": 4.3, "output": "cobalt_ore", "qty": 1, "accent": Color("#6692F5")},
		{"id": "qry_orichalcum", "name": "Orichalcum Lode", "level": 52, "xp": 275, "time": 5.1, "output": "orichalcum_ore", "qty": 1, "accent": Color("#54C282")},
		{"id": "qry_astralium", "name": "Astralium Spire", "level": 68, "xp": 485, "time": 6.0, "output": "astralium_ore", "qty": 1, "accent": Color("#59E2F5")},
		{"id": "qry_solaris", "name": "Solaris Core", "level": 84, "xp": 860, "time": 7.2, "output": "solaris_ore", "qty": 1, "accent": Color("#FFAD42")},
	],
	"angling": [
		{"id": "ang_minnow", "name": "Minnow Shallows", "level": 1, "xp": 15, "time": 2.1, "output": "raw_minnow", "qty": 1, "accent": Color("#F2A0A0")},
		{"id": "ang_perch", "name": "Perch Brook", "level": 10, "xp": 36, "time": 2.7, "output": "raw_perch", "qty": 1, "accent": Color("#82ACD1")},
		{"id": "ang_carp", "name": "Golden Carp Pool", "level": 20, "xp": 72, "time": 3.3, "output": "raw_carp", "qty": 1, "accent": Color("#E0BD63")},
		{"id": "ang_pike", "name": "Frost Pike Rapids", "level": 34, "xp": 132, "time": 3.9, "output": "raw_pike", "qty": 1, "accent": Color("#7BCAD9")},
		{"id": "ang_crab", "name": "Crimson Crab Reef", "level": 48, "xp": 228, "time": 4.6, "output": "raw_crab", "qty": 1, "accent": Color("#E35F40")},
		{"id": "ang_eel", "name": "Abyssal Eel Trench", "level": 64, "xp": 395, "time": 5.5, "output": "raw_eel", "qty": 1, "accent": Color("#8098C7")},
		{"id": "ang_leviathan", "name": "Leviathan Deep", "level": 80, "xp": 700, "time": 6.5, "output": "raw_leviathan", "qty": 1, "accent": Color("#7C91FA")},
	],
	"provisioning": [
		{"id": "prv_minnow", "name": "Skewered Minnows (+35 HP)", "level": 1, "xp": 24, "time": 2.0, "inputs": {"raw_minnow": 1}, "output": "ration_minnow", "qty": 1, "accent": Color("#FF9E6B")},
		{"id": "prv_perch", "name": "Herbed Perch (+65 HP)", "level": 10, "xp": 50, "time": 2.4, "inputs": {"raw_perch": 1}, "output": "ration_perch", "qty": 1, "accent": Color("#E3AD74")},
		{"id": "prv_carp", "name": "Glazed Carp (+110 HP)", "level": 20, "xp": 96, "time": 2.9, "inputs": {"raw_carp": 1}, "output": "ration_carp", "qty": 1, "accent": Color("#F5C37F")},
		{"id": "prv_pike", "name": "Smoked Frost Pike (+175 HP)", "level": 34, "xp": 168, "time": 3.4, "inputs": {"raw_pike": 1}, "output": "ration_pike", "qty": 1, "accent": Color("#7FD6E8")},
		{"id": "prv_crab", "name": "Spiced Crimson Crab (+270 HP)", "level": 48, "xp": 285, "time": 3.9, "inputs": {"raw_crab": 1}, "output": "ration_crab", "qty": 1, "accent": Color("#FF5A40")},
		{"id": "prv_eel", "name": "Charred Abyssal Eel (+420 HP)", "level": 64, "xp": 475, "time": 4.5, "inputs": {"raw_eel": 1}, "output": "ration_eel", "qty": 1, "accent": Color("#B294E6")},
		{"id": "prv_leviathan", "name": "Leviathan Feast (+680 HP)", "level": 80, "xp": 820, "time": 5.3, "inputs": {"raw_leviathan": 1}, "output": "ration_leviathan", "qty": 1, "accent": Color("#FFD86B")},
	],
	"forging": [
		# Smelting Ingots
		{"id": "frg_bronze_ingot", "name": "Smelt Bronze Ingot", "level": 1, "xp": 22, "time": 1.9, "inputs": {"copper_chunk": 2}, "output": "bronze_ingot", "qty": 1, "accent": Color("#CC8445")},
		{"id": "frg_iron_ingot", "name": "Smelt Wrought Iron", "level": 12, "xp": 48, "time": 2.3, "inputs": {"wrought_iron_ore": 2}, "output": "iron_ingot", "qty": 1, "accent": Color("#AEB6C2")},
		{"id": "frg_steel_ingot", "name": "Smelt Tempered Steel", "level": 24, "xp": 94, "time": 2.7, "inputs": {"wrought_iron_ore": 1, "ember_coal": 2}, "output": "steel_ingot", "qty": 1, "accent": Color("#D5DFEB")},
		{"id": "frg_cobalt_ingot", "name": "Smelt Cobalt Ingot", "level": 38, "xp": 182, "time": 3.2, "inputs": {"cobalt_ore": 1, "ember_coal": 2}, "output": "cobalt_ingot", "qty": 1, "accent": Color("#6B9AF7")},
		{"id": "frg_orichalcum_ingot", "name": "Smelt Orichalcum", "level": 52, "xp": 325, "time": 3.7, "inputs": {"orichalcum_ore": 1, "ember_coal": 3}, "output": "orichalcum_ingot", "qty": 1, "accent": Color("#5ED18B")},
		{"id": "frg_astralium_ingot", "name": "Smelt Astralium", "level": 68, "xp": 565, "time": 4.3, "inputs": {"astralium_ore": 1, "ember_coal": 4}, "output": "astralium_ingot", "qty": 1, "accent": Color("#66E8FA")},
		{"id": "frg_solaris_ingot", "name": "Smelt Solaris Ingot", "level": 84, "xp": 990, "time": 5.0, "inputs": {"solaris_ore": 1, "ember_coal": 5}, "output": "solaris_ingot", "qty": 1, "accent": Color("#FFB84D")},

		# Bronze Gear
		{"id": "frg_bronze_blade", "name": "Forge Bronze Shortsword", "level": 2, "xp": 46, "time": 2.5, "inputs": {"bronze_ingot": 2}, "output": "bronze_blade", "qty": 1, "accent": Color("#CC8445")},
		{"id": "frg_bronze_helm", "name": "Forge Bronze Barbute", "level": 3, "xp": 44, "time": 2.5, "inputs": {"bronze_ingot": 2}, "output": "bronze_helm", "qty": 1, "accent": Color("#CC8445")},
		{"id": "frg_bronze_bastion", "name": "Forge Bronze Buckler", "level": 5, "xp": 58, "time": 2.7, "inputs": {"bronze_ingot": 3}, "output": "bronze_bastion", "qty": 1, "accent": Color("#CC8445")},
		{"id": "frg_bronze_cuirass", "name": "Forge Bronze Cuirass", "level": 7, "xp": 78, "time": 3.0, "inputs": {"bronze_ingot": 4}, "output": "bronze_cuirass", "qty": 1, "accent": Color("#CC8445")},

		# Wrought Iron Gear
		{"id": "frg_iron_blade", "name": "Forge Wrought Broadsword", "level": 14, "xp": 98, "time": 2.8, "inputs": {"iron_ingot": 2}, "output": "iron_blade", "qty": 1, "accent": Color("#AEB6C2")},
		{"id": "frg_iron_helm", "name": "Forge Wrought Greathelm", "level": 15, "xp": 92, "time": 2.8, "inputs": {"iron_ingot": 2}, "output": "iron_helm", "qty": 1, "accent": Color("#AEB6C2")},
		{"id": "frg_iron_bastion", "name": "Forge Wrought Shield", "level": 17, "xp": 124, "time": 3.0, "inputs": {"iron_ingot": 3}, "output": "iron_bastion", "qty": 1, "accent": Color("#AEB6C2")},
		{"id": "frg_iron_cuirass", "name": "Forge Wrought Hauberk", "level": 19, "xp": 165, "time": 3.3, "inputs": {"iron_ingot": 4}, "output": "iron_cuirass", "qty": 1, "accent": Color("#AEB6C2")},

		# Tempered Steel Gear
		{"id": "frg_steel_blade", "name": "Forge Tempered Claymore", "level": 26, "xp": 192, "time": 3.1, "inputs": {"steel_ingot": 2}, "output": "steel_blade", "qty": 1, "accent": Color("#D5DFEB")},
		{"id": "frg_steel_helm", "name": "Forge Tempered Helm", "level": 27, "xp": 182, "time": 3.1, "inputs": {"steel_ingot": 2}, "output": "steel_helm", "qty": 1, "accent": Color("#D5DFEB")},
		{"id": "frg_steel_bastion", "name": "Forge Tower Shield", "level": 29, "xp": 238, "time": 3.3, "inputs": {"steel_ingot": 3}, "output": "steel_bastion", "qty": 1, "accent": Color("#D5DFEB")},
		{"id": "frg_steel_cuirass", "name": "Forge Steel Cuirass", "level": 31, "xp": 310, "time": 3.6, "inputs": {"steel_ingot": 4}, "output": "steel_cuirass", "qty": 1, "accent": Color("#D5DFEB")},

		# Cobalt Gear
		{"id": "frg_cobalt_blade", "name": "Forge Cobalt Greatsword", "level": 40, "xp": 375, "time": 3.5, "inputs": {"cobalt_ingot": 2}, "output": "cobalt_blade", "qty": 1, "accent": Color("#6B9AF7")},
		{"id": "frg_cobalt_helm", "name": "Forge Cobalt Visor", "level": 41, "xp": 355, "time": 3.5, "inputs": {"cobalt_ingot": 2}, "output": "cobalt_helm", "qty": 1, "accent": Color("#6B9AF7")},
		{"id": "frg_cobalt_bastion", "name": "Forge Cobalt Aegis", "level": 43, "xp": 445, "time": 3.7, "inputs": {"cobalt_ingot": 3}, "output": "cobalt_bastion", "qty": 1, "accent": Color("#6B9AF7")},
		{"id": "frg_cobalt_cuirass", "name": "Forge Cobalt Battleplate", "level": 45, "xp": 560, "time": 4.0, "inputs": {"cobalt_ingot": 4}, "output": "cobalt_cuirass", "qty": 1, "accent": Color("#6B9AF7")},

		# Orichalcum Gear
		{"id": "frg_orichalcum_blade", "name": "Forge Orichalcum Blade", "level": 54, "xp": 675, "time": 3.9, "inputs": {"orichalcum_ingot": 2}, "output": "orichalcum_blade", "qty": 1, "accent": Color("#5ED18B")},
		{"id": "frg_orichalcum_helm", "name": "Forge Orichalcum Helm", "level": 55, "xp": 645, "time": 3.9, "inputs": {"orichalcum_ingot": 2}, "output": "orichalcum_helm", "qty": 1, "accent": Color("#5ED18B")},
		{"id": "frg_orichalcum_bastion", "name": "Forge Orichalcum Bulwark", "level": 57, "xp": 810, "time": 4.1, "inputs": {"orichalcum_ingot": 3}, "output": "orichalcum_bastion", "qty": 1, "accent": Color("#5ED18B")},
		{"id": "frg_orichalcum_cuirass", "name": "Forge Orichalcum Mail", "level": 59, "xp": 1020, "time": 4.4, "inputs": {"orichalcum_ingot": 4}, "output": "orichalcum_cuirass", "qty": 1, "accent": Color("#5ED18B")},

		# Astralium Gear
		{"id": "frg_astralium_blade", "name": "Forge Astralium Edge", "level": 70, "xp": 1200, "time": 4.4, "inputs": {"astralium_ingot": 2}, "output": "astralium_blade", "qty": 1, "accent": Color("#66E8FA")},
		{"id": "frg_astralium_helm", "name": "Forge Astralium Warhelm", "level": 71, "xp": 1150, "time": 4.4, "inputs": {"astralium_ingot": 2}, "output": "astralium_helm", "qty": 1, "accent": Color("#66E8FA")},
		{"id": "frg_astralium_bastion", "name": "Forge Astralium Ward", "level": 73, "xp": 1440, "time": 4.7, "inputs": {"astralium_ingot": 3}, "output": "astralium_bastion", "qty": 1, "accent": Color("#66E8FA")},
		{"id": "frg_astralium_cuirass", "name": "Forge Astralium Harness", "level": 75, "xp": 1820, "time": 5.1, "inputs": {"astralium_ingot": 4}, "output": "astralium_cuirass", "qty": 1, "accent": Color("#66E8FA")},

		# Solaris Gear
		{"id": "frg_solaris_blade", "name": "Forge Solaris Dawnblade", "level": 86, "xp": 2250, "time": 5.1, "inputs": {"solaris_ingot": 3}, "output": "solaris_blade", "qty": 1, "accent": Color("#FFB84D")},
		{"id": "frg_solaris_helm", "name": "Forge Solaris Greathelm", "level": 87, "xp": 2100, "time": 5.1, "inputs": {"solaris_ingot": 3}, "output": "solaris_helm", "qty": 1, "accent": Color("#FFB84D")},
		{"id": "frg_solaris_bastion", "name": "Forge Solaris Bastion", "level": 89, "xp": 2680, "time": 5.4, "inputs": {"solaris_ingot": 4, "wyrm_scale": 1}, "output": "solaris_bastion", "qty": 1, "accent": Color("#FFB84D")},
		{"id": "frg_solaris_cuirass", "name": "Forge Sovereign Plate", "level": 92, "xp": 3400, "time": 5.9, "inputs": {"solaris_ingot": 5, "wyrm_scale": 2}, "output": "solaris_cuirass", "qty": 1, "accent": Color("#FFB84D")},
	],
	"brewcraft": [
		{"id": "brw_quicksilver", "name": "Quicksilver Tonic (+22% Speed)", "level": 1, "xp": 40, "time": 2.5, "inputs": {"pine_timber": 2, "raw_minnow": 1}, "output": "tonic_quicksilver", "qty": 1, "accent": Color("#5EE8F7")},
		{"id": "brw_berserker", "name": "Berserker Draught (+25% Dmg)", "level": 15, "xp": 92, "time": 3.0, "inputs": {"birch_timber": 2, "shadow_essence": 1}, "output": "tonic_berserker", "qty": 1, "accent": Color("#FF6161")},
		{"id": "brw_ironhide", "name": "Ironhide Draught (+12% Mit)", "level": 30, "xp": 172, "time": 3.5, "inputs": {"wrought_iron_ore": 2, "shadow_essence": 2}, "output": "tonic_ironhide", "qty": 1, "accent": Color("#78ACF7")},
		{"id": "brw_gilded", "name": "Gilded Brew (+40% Coin)", "level": 46, "xp": 305, "time": 4.1, "inputs": {"sunstone_crystal": 1, "cedar_timber": 3}, "output": "tonic_gilded", "qty": 1, "accent": Color("#FFD652")},
		{"id": "brw_dsurge", "name": "D-Surge Vial (+55% [D] Key)", "level": 62, "xp": 510, "time": 4.7, "inputs": {"bloodstone_crystal": 1, "shadow_essence": 3}, "output": "tonic_dsurge", "qty": 1, "accent": Color("#C46BFF")},
		{"id": "brw_overdrive", "name": "Ark-Overdrive Elixir (+75%)", "level": 78, "xp": 910, "time": 5.5, "inputs": {"starprism_crystal": 1, "starwood_timber": 2, "umbral_shard": 1}, "output": "tonic_ark_overdrive", "qty": 1, "accent": Color("#FF8AED")},
	],
	"artificing": [
		{"id": "art_sunstone", "name": "Sunstone Signet of Fortune", "level": 1, "xp": 58, "time": 2.7, "inputs": {"bronze_ingot": 2, "sunstone_crystal": 1}, "output": "sunstone_signet", "qty": 1, "accent": Color("#F7C143")},
		{"id": "art_tideglass", "name": "Tideglass Signet of Craft", "level": 18, "xp": 142, "time": 3.3, "inputs": {"iron_ingot": 2, "tideglass_crystal": 1}, "output": "tideglass_signet", "qty": 1, "accent": Color("#4290F7")},
		{"id": "art_bloodstone", "name": "Bloodstone Signet of Might", "level": 36, "xp": 295, "time": 3.9, "inputs": {"cobalt_ingot": 2, "bloodstone_crystal": 1}, "output": "bloodstone_signet", "qty": 1, "accent": Color("#F2465B")},
		{"id": "art_verdantite", "name": "Verdantite Heart Medallion", "level": 54, "xp": 540, "time": 4.5, "inputs": {"orichalcum_ingot": 2, "verdantite_crystal": 1, "amberbark_timber": 2}, "output": "verdantite_medallion", "qty": 1, "accent": Color("#3CE080")},
		{"id": "art_starprism", "name": "Starprism Vanguard Medallion", "level": 72, "xp": 1040, "time": 5.3, "inputs": {"astralium_ingot": 3, "starprism_crystal": 1, "shadowbark_timber": 2}, "output": "starprism_medallion", "qty": 1, "accent": Color("#D9F8FF")},
		{"id": "art_solaris_ark", "name": "Solaris Ark Medallion", "level": 88, "xp": 2350, "time": 6.2, "inputs": {"solaris_ingot": 3, "starprism_crystal": 2, "starwood_timber": 3, "wyrm_scale": 2}, "output": "solaris_ark_relic", "qty": 1, "accent": Color("#FF96EA")},
	],
	"enchanting": [
		{"id": "enc_spark", "name": "Spark [D] Glyph", "level": 1, "xp": 48, "time": 2.6, "inputs": {"pine_timber": 2, "shadow_essence": 1}, "output": "glyph_spark", "qty": 1, "accent": Color("#5EE8FA")},
		{"id": "enc_tempest", "name": "Tempest [D] Glyph", "level": 16, "xp": 115, "time": 3.2, "inputs": {"birch_timber": 2, "tideglass_crystal": 1, "shadow_essence": 2}, "output": "glyph_tempest", "qty": 1, "accent": Color("#6B9AF7")},
		{"id": "enc_gilded", "name": "Gilded Fortune Glyph", "level": 32, "xp": 245, "time": 3.8, "inputs": {"cedar_timber": 3, "sunstone_crystal": 2, "shadow_essence": 3}, "output": "glyph_gilded", "qty": 1, "accent": Color("#FFD55E")},
		{"id": "enc_vampiric", "name": "Sanguine Siphon Glyph", "level": 48, "xp": 470, "time": 4.5, "inputs": {"bloodstone_crystal": 1, "ironwood_timber": 3, "shadow_essence": 4}, "output": "glyph_vampiric", "qty": 1, "accent": Color("#F5506F")},
		{"id": "enc_astral", "name": "Astral Rhythm Glyph", "level": 64, "xp": 890, "time": 5.2, "inputs": {"astralium_ingot": 2, "verdantite_crystal": 1, "umbral_shard": 1}, "output": "glyph_astral", "qty": 1, "accent": Color("#66E8FA")},
		{"id": "enc_solaris", "name": "Solaris Overlord Glyph", "level": 78, "xp": 1650, "time": 5.8, "inputs": {"solaris_ingot": 2, "starprism_crystal": 1, "umbral_shard": 2}, "output": "glyph_solaris", "qty": 1, "accent": Color("#FFB84D")},
		{"id": "enc_eternal", "name": "Eternal D-Ark Matrix", "level": 92, "xp": 3400, "time": 6.8, "inputs": {"solaris_ingot": 3, "starprism_crystal": 2, "starwood_timber": 3, "umbral_shard": 4}, "output": "glyph_eternal_matrix", "qty": 1, "accent": Color("#DE6BFF")},
	],
}

# ==============================================================================
# 6 ORIGINAL DARK-FANTASY REALMS & 18 FOES
# ==============================================================================
const COMBAT_ZONES: Array[Dictionary] = [
	{
		"id": "outskirts",
		"name": "Ashen Outskirts",
		"tier": "Threat 1–12",
		"bg_top": Color("#1A2422"),
		"bg_bot": Color("#0D1214"),
		"monsters": [
			{
				"id": "bog_ooze", "name": "Ashen Bog Ooze", "cb": 3, "hp": 55, "max_hit": 7, "interval": 2.6,
				"acc": 18, "eva": 10, "xp": 40, "gold_min": 14, "gold_max": 28,
				"shape": "slime", "col": Color("#54D97C"), "accent": Color("#BEFFA3"),
				"drops": [
					{"item": "raw_minnow", "chance": 0.45, "min": 1, "max": 2},
					{"item": "copper_chunk", "chance": 0.30, "min": 1, "max": 2},
					{"item": "shadow_essence", "chance": 0.25, "min": 1, "max": 1},
				],
			},
			{
				"id": "bone_raider", "name": "Bone-Tooth Raider", "cb": 7, "hp": 96, "max_hit": 12, "interval": 2.4,
				"acc": 30, "eva": 20, "xp": 76, "gold_min": 30, "gold_max": 60,
				"shape": "goblin", "col": Color("#82C756"), "accent": Color("#E6984C"),
				"drops": [
					{"item": "bronze_ingot", "chance": 0.35, "min": 1, "max": 2},
					{"item": "ration_minnow", "chance": 0.40, "min": 1, "max": 3},
					{"item": "shadow_essence", "chance": 0.35, "min": 1, "max": 2},
					{"item": "fang_cleaver", "chance": 0.08, "min": 1, "max": 1},
				],
			},
			{
				"id": "ashen_direhound", "name": "Ashen Direhound", "cb": 12, "hp": 148, "max_hit": 18, "interval": 2.1,
				"acc": 46, "eva": 32, "xp": 128, "gold_min": 52, "gold_max": 98,
				"shape": "beast", "col": Color("#8E98A8"), "accent": Color("#FFD66B"),
				"drops": [
					{"item": "ration_perch", "chance": 0.45, "min": 1, "max": 3},
					{"item": "birch_timber", "chance": 0.40, "min": 2, "max": 4},
					{"item": "sunstone_crystal", "chance": 0.14, "min": 1, "max": 1},
					{"item": "shadow_essence", "chance": 0.45, "min": 1, "max": 2},
				],
			},
		],
	},
	{
		"id": "quarry",
		"name": "Sunken Quarry",
		"tier": "Threat 12–28",
		"bg_top": Color("#1C2130"),
		"bg_bot": Color("#0E111B"),
		"monsters": [
			{
				"id": "dusk_wing", "name": "Dusk-Wing Stalker", "cb": 16, "hp": 198, "max_hit": 23, "interval": 1.9,
				"acc": 62, "eva": 48, "xp": 195, "gold_min": 84, "gold_max": 150,
				"shape": "bat", "col": Color("#7D62AD"), "accent": Color("#F5506F"),
				"drops": [
					{"item": "wrought_iron_ore", "chance": 0.50, "min": 2, "max": 4},
					{"item": "ember_coal", "chance": 0.35, "min": 1, "max": 3},
					{"item": "shadow_essence", "chance": 0.50, "min": 1, "max": 3},
				],
			},
			{
				"id": "hollow_excavator", "name": "Hollow Excavator", "cb": 22, "hp": 275, "max_hit": 31, "interval": 2.3,
				"acc": 84, "eva": 64, "xp": 285, "gold_min": 130, "gold_max": 230,
				"shape": "skeleton", "col": Color("#DFE5F0"), "accent": Color("#61E6F7"),
				"drops": [
					{"item": "iron_ingot", "chance": 0.42, "min": 1, "max": 3},
					{"item": "ration_carp", "chance": 0.40, "min": 1, "max": 3},
					{"item": "tideglass_crystal", "chance": 0.16, "min": 1, "max": 1},
					{"item": "shadow_essence", "chance": 0.55, "min": 2, "max": 3},
				],
			},
			{
				"id": "basalt_construct", "name": "Basalt Construct", "cb": 28, "hp": 395, "max_hit": 42, "interval": 2.7,
				"acc": 108, "eva": 86, "xp": 430, "gold_min": 220, "gold_max": 375,
				"shape": "golem", "col": Color("#99A2AD"), "accent": Color("#F79E44"),
				"drops": [
					{"item": "steel_ingot", "chance": 0.45, "min": 1, "max": 3},
					{"item": "ember_coal", "chance": 0.50, "min": 3, "max": 6},
					{"item": "basalt_wall", "chance": 0.09, "min": 1, "max": 1},
					{"item": "tonic_ironhide", "chance": 0.18, "min": 1, "max": 1},
				],
			},
		],
	},
	{
		"id": "mire",
		"name": "Mire of Thorns",
		"tier": "Threat 28–45",
		"bg_top": Color("#172922"),
		"bg_bot": Color("#0B1412"),
		"monsters": [
			{
				"id": "blight_weaver", "name": "Blight Weaver", "cb": 34, "hp": 495, "max_hit": 52, "interval": 2.0,
				"acc": 138, "eva": 108, "xp": 590, "gold_min": 305, "gold_max": 500,
				"shape": "spider", "col": Color("#8E46BD"), "accent": Color("#59F270"),
				"drops": [
					{"item": "ration_pike", "chance": 0.45, "min": 1, "max": 3},
					{"item": "shadow_essence", "chance": 0.65, "min": 2, "max": 5},
					{"item": "blight_fang_signet", "chance": 0.08, "min": 1, "max": 1},
				],
			},
			{
				"id": "fen_brute", "name": "Thornback Fen Brute", "cb": 40, "hp": 650, "max_hit": 66, "interval": 2.6,
				"acc": 168, "eva": 128, "xp": 800, "gold_min": 430, "gold_max": 710,
				"shape": "golem", "col": Color("#4D8F60"), "accent": Color("#DEBC4D"),
				"drops": [
					{"item": "cobalt_ore", "chance": 0.45, "min": 2, "max": 5},
					{"item": "bloodstone_crystal", "chance": 0.16, "min": 1, "max": 1},
					{"item": "ration_crab", "chance": 0.35, "min": 1, "max": 2},
				],
			},
			{
				"id": "thorn_hexer", "name": "Thornwood Hexer", "cb": 46, "hp": 790, "max_hit": 78, "interval": 2.2,
				"acc": 208, "eva": 158, "xp": 1080, "gold_min": 590, "gold_max": 960,
				"shape": "mage", "col": Color("#9F59EB"), "accent": Color("#61F7C9"),
				"drops": [
					{"item": "tonic_berserker", "chance": 0.25, "min": 1, "max": 2},
					{"item": "tonic_gilded", "chance": 0.20, "min": 1, "max": 1},
					{"item": "cobalt_ingot", "chance": 0.40, "min": 2, "max": 4},
					{"item": "verdantite_crystal", "chance": 0.14, "min": 1, "max": 1},
				],
			},
		],
	},
	{
		"id": "bastion",
		"name": "Obsidian Bastion",
		"tier": "Threat 45–65",
		"bg_top": Color("#261932"),
		"bg_bot": Color("#110A1A"),
		"monsters": [
			{
				"id": "dread_lancer", "name": "Dread Obsidian Lancer", "cb": 54, "hp": 990, "max_hit": 96, "interval": 2.2,
				"acc": 258, "eva": 198, "xp": 1490, "gold_min": 860, "gold_max": 1410,
				"shape": "knight", "col": Color("#5A6078"), "accent": Color("#ED4568"),
				"drops": [
					{"item": "orichalcum_ingot", "chance": 0.42, "min": 1, "max": 3},
					{"item": "ration_crab", "chance": 0.45, "min": 2, "max": 4},
					{"item": "obsidian_halberd", "chance": 0.08, "min": 1, "max": 1},
				],
			},
			{
				"id": "spire_gargoyle", "name": "Spire Gargoyle", "cb": 60, "hp": 1240, "max_hit": 116, "interval": 2.4,
				"acc": 305, "eva": 244, "xp": 1950, "gold_min": 1150, "gold_max": 1880,
				"shape": "bat", "col": Color("#797F91"), "accent": Color("#BA6EFF"),
				"drops": [
					{"item": "astralium_ore", "chance": 0.40, "min": 1, "max": 3},
					{"item": "verdantite_crystal", "chance": 0.22, "min": 1, "max": 2},
					{"item": "tonic_dsurge", "chance": 0.18, "min": 1, "max": 1},
				],
			},
			{
				"id": "crimson_warlock", "name": "Crimson Arch-Warlock", "cb": 66, "hp": 1490, "max_hit": 140, "interval": 2.0,
				"acc": 360, "eva": 276, "xp": 2520, "gold_min": 1580, "gold_max": 2560,
				"shape": "mage", "col": Color("#DE384F"), "accent": Color("#FFD652"),
				"drops": [
					{"item": "astralium_ingot", "chance": 0.40, "min": 1, "max": 3},
					{"item": "ration_eel", "chance": 0.45, "min": 2, "max": 4},
					{"item": "starprism_crystal", "chance": 0.16, "min": 1, "max": 1},
					{"item": "umbral_shard", "chance": 0.20, "min": 1, "max": 1},
				],
			},
		],
	},
	{
		"id": "cinderpeak",
		"name": "Cinderpeak Ridge",
		"tier": "Threat 65–85",
		"bg_top": Color("#331817"),
		"bg_bot": Color("#170A0B"),
		"monsters": [
			{
				"id": "ember_drake", "name": "Ember Scale Drake", "cb": 74, "hp": 1880, "max_hit": 170, "interval": 2.1,
				"acc": 428, "eva": 336, "xp": 3480, "gold_min": 2200, "gold_max": 3560,
				"shape": "dragon", "col": Color("#E65E3E"), "accent": Color("#FFDC57"),
				"drops": [
					{"item": "wyrm_scale", "chance": 0.48, "min": 1, "max": 2},
					{"item": "solaris_ore", "chance": 0.35, "min": 1, "max": 3},
					{"item": "ration_eel", "chance": 0.50, "min": 2, "max": 5},
				],
			},
			{
				"id": "ash_wyvern", "name": "Cinderpeak Wyvern", "cb": 80, "hp": 2400, "max_hit": 208, "interval": 2.0,
				"acc": 498, "eva": 392, "xp": 4680, "gold_min": 3050, "gold_max": 4820,
				"shape": "dragon", "col": Color("#C7384B"), "accent": Color("#FF9E3B"),
				"drops": [
					{"item": "solaris_ingot", "chance": 0.38, "min": 1, "max": 2},
					{"item": "wyrm_scale", "chance": 0.60, "min": 1, "max": 3},
					{"item": "starprism_crystal", "chance": 0.25, "min": 1, "max": 2},
				],
			},
			{
				"id": "solaris_wyrm", "name": "Ancient Solaris Wyrm", "cb": 86, "hp": 3180, "max_hit": 258, "interval": 2.2,
				"acc": 580, "eva": 448, "xp": 6500, "gold_min": 4400, "gold_max": 7100,
				"shape": "dragon", "col": Color("#F53140"), "accent": Color("#FFE873"),
				"drops": [
					{"item": "solaris_ingot", "chance": 0.55, "min": 2, "max": 4},
					{"item": "wyrm_scale", "chance": 0.75, "min": 2, "max": 4},
					{"item": "ration_leviathan", "chance": 0.50, "min": 2, "max": 4},
					{"item": "sunfire_reaver", "chance": 0.10, "min": 1, "max": 1},
				],
			},
		],
	},
	{
		"id": "dark_sanctum",
		"name": "The D-Ark Sanctum (Bosses)",
		"tier": "Threat 85–100+",
		"bg_top": Color("#1E1133"),
		"bg_bot": Color("#090513"),
		"monsters": [
			{
				"id": "umbral_warden", "name": "Umbral Vault Warden", "cb": 92, "hp": 4300, "max_hit": 315, "interval": 2.0,
				"acc": 670, "eva": 530, "xp": 9200, "gold_min": 6800, "gold_max": 10600,
				"shape": "knight", "col": Color("#6636BD"), "accent": Color("#61E6F7"),
				"drops": [
					{"item": "umbral_shard", "chance": 0.70, "min": 2, "max": 4},
					{"item": "tonic_ark_overdrive", "chance": 0.30, "min": 1, "max": 2},
					{"item": "ration_leviathan", "chance": 0.55, "min": 3, "max": 5},
				],
			},
			{
				"id": "sovereign_shade", "name": "The Sovereign Shade", "cb": 97, "hp": 5950, "max_hit": 382, "interval": 1.9,
				"acc": 775, "eva": 620, "xp": 14200, "gold_min": 11000, "gold_max": 17200,
				"shape": "mage", "col": Color("#BA61FA"), "accent": Color("#FFE25E"),
				"drops": [
					{"item": "umbral_shard", "chance": 0.85, "min": 3, "max": 6},
					{"item": "starprism_crystal", "chance": 0.65, "min": 2, "max": 4},
					{"item": "solaris_ark_relic", "chance": 0.10, "min": 1, "max": 1},
				],
			},
			{
				"id": "eternal_dark_sovereign", "name": "The Eternal D-Ark Sovereign", "cb": 105, "hp": 8800, "max_hit": 470, "interval": 1.8,
				"acc": 900, "eva": 740, "xp": 23500, "gold_min": 19000, "gold_max": 29500,
				"shape": "boss", "col": Color("#FFD44C"), "accent": Color("#DE52F7"),
				"drops": [
					{"item": "umbral_shard", "chance": 1.0, "min": 5, "max": 10},
					{"item": "tonic_ark_overdrive", "chance": 0.55, "min": 2, "max": 4},
					{"item": "crown_of_dark_key", "chance": 0.16, "min": 1, "max": 1},
				],
			},
		],
	},
]

# ==============================================================================
# CITADEL MARKET UPGRADES
# ==============================================================================
const SHOP_UPGRADES: Array[Dictionary] = [
	# Keystrike & Infamous [D] Key Upgrades
	{
		"id": "heavy_finger", "cat": "clicker", "name": "D-Ark Gauntlet Strike",
		"max_level": 15, "base_cost": 120, "cost_mult": 1.65, "accent": Color("#C46BFF"),
		"desc": "Each Click or [D] press adds +6% more Skill Surge & +20% Combat Keystrike Damage.",
	},
	{
		"id": "d_overclock", "cat": "clicker", "name": "D-Chain Overclock",
		"max_level": 8, "base_cost": 350, "cost_mult": 1.9, "accent": Color("#61E6F7"),
		"desc": "Raises max D-CHAIN streak bonus (+15% XP & Damage cap per rank) and slows decay.",
	},
	{
		"id": "phantom_d_tapper", "cat": "clicker", "name": "Spectral [D] Squire",
		"max_level": 10, "base_cost": 650, "cost_mult": 2.0, "accent": Color("#FFD652"),
		"desc": "Automatically fires +0.6 spectral [D] keystrikes every second while playing!",
	},
	{
		"id": "d_overdrive_core", "cat": "clicker", "name": "Ark-Overdrive Core",
		"max_level": 6, "base_cost": 900, "cost_mult": 2.2, "accent": Color("#FF78C7"),
		"desc": "Charges D-Ark Overdrive +20% faster & boosts Overdrive Crit burst by +0.5x.",
	},

	# Guild Tools Upgrades
	{
		"id": "axe_upgrade", "cat": "skills", "name": "Knight's Hatchet",
		"max_level": 5, "base_cost": 220, "cost_mult": 2.5, "accent": Color("#54D484"),
		"desc": "-10% Forestry interval & +8% Double Timber yield per tier.",
	},
	{
		"id": "pickaxe_upgrade", "cat": "skills", "name": "Quarry Maul",
		"max_level": 5, "base_cost": 250, "cost_mult": 2.5, "accent": Color("#8CA6C7"),
		"desc": "-10% Quarrying interval & +5% Crystal excavation chance per tier.",
	},
	{
		"id": "rod_upgrade", "cat": "skills", "name": "Tidecaller Rod",
		"max_level": 5, "base_cost": 220, "cost_mult": 2.5, "accent": Color("#48CBE8"),
		"desc": "-10% Angling interval & +8% Double Catch chance per tier.",
	},
	{
		"id": "hearth_upgrade", "cat": "skills", "name": "Citadel Hearth",
		"max_level": 4, "base_cost": 400, "cost_mult": 2.4, "accent": Color("#F59842"),
		"desc": "-10% Provisioning time & +10% Double Ration yield per tier.",
	},
	{
		"id": "anvil_upgrade", "cat": "skills", "name": "D-Ark Forge Anvil",
		"max_level": 4, "base_cost": 550, "cost_mult": 2.5, "accent": Color("#E06D4A"),
		"desc": "-10% Forging & Artificing time & +10% Material Preservation per tier.",
	},
	{
		"id": "twin_felling", "cat": "skills", "name": "Twin-Swing Forestry",
		"max_level": 1, "base_cost": 2500, "cost_mult": 1.0, "accent": Color("#68EB9E"),
		"desc": "Grants +50% Timber yield & Forestry XP on every felled grove.",
	},

	# Knight Combat & Survival Upgrades
	{
		"id": "auto_ration", "cat": "combat", "name": "Auto-Ration Sentinel",
		"max_level": 3, "base_cost": 500, "cost_mult": 3.2, "accent": Color("#54E08A"),
		"desc": "Automatically consumes equipped Battle Rations (I: 35% HP, II: 50% HP, III: 65% HP +15% heal).",
	},
	{
		"id": "vanguard_crest", "cat": "combat", "name": "Vanguard Banner",
		"max_level": 8, "base_cost": 420, "cost_mult": 1.85, "accent": Color("#F2685C"),
		"desc": "+12% Combat XP and +12% Coin dropped by monsters per rank.",
	},
	{
		"id": "spoils_magnet", "cat": "combat", "name": "Relic Spoils Magnet",
		"max_level": 5, "base_cost": 800, "cost_mult": 2.2, "accent": Color("#FFD652"),
		"desc": "+18% Rare Boss Drop chance & +10% Amber Sap / Coffer discovery luck per rank.",
	},
]

static var _xp_table: PackedFloat64Array = PackedFloat64Array()


static func _ensure_xp_table() -> void:
	if _xp_table.size() >= MAX_LEVEL + 1:
		return
	_xp_table.resize(MAX_LEVEL + 1)
	_xp_table[0] = 0.0
	_xp_table[1] = 0.0
	var total: float = 0.0
	# Original smooth polynomial-exponential curve from Level 1 to Level 100
	for lvl in range(1, MAX_LEVEL):
		var step_xp: float = round(65.0 * pow(float(lvl), 1.85) + 35.0 * float(lvl))
		total += step_xp
		_xp_table[lvl + 1] = total


static func xp_for_level(level: int) -> float:
	_ensure_xp_table()
	return _xp_table[clampi(level, 1, MAX_LEVEL)]


static func level_for_xp(xp: float) -> int:
	_ensure_xp_table()
	if xp <= 0.0:
		return 1
	var lo: int = 1
	var hi: int = MAX_LEVEL
	while lo < hi:
		var mid: int = (lo + hi + 1) >> 1
		if xp >= _xp_table[mid]:
			lo = mid
		else:
			hi = mid - 1
	return lo


static func xp_progress_in_level(xp: float) -> Dictionary:
	var lvl: int = level_for_xp(xp)
	if lvl >= MAX_LEVEL:
		return {"level": MAX_LEVEL, "current": 1.0, "needed": 1.0, "ratio": 1.0}
	var start_xp: float = xp_for_level(lvl)
	var next_xp: float = xp_for_level(lvl + 1)
	var span: float = maxf(1.0, next_xp - start_xp)
	var cur: float = maxf(0.0, xp - start_xp)
	return {
		"level": lvl,
		"current": cur,
		"needed": span,
		"ratio": clampf(cur / span, 0.0, 1.0),
	}


static func proficiency_rank_for_xp(prof_xp: float) -> int:
	# Proficiency Ranks I (0 XP) through X (10 ranks, escalating quadratic thresholds)
	var rank: int = 1
	for r in range(2, MAX_PROFICIENCY_RANK + 1):
		var req: float = float(r - 1) * float(r - 1) * 420.0
		if prof_xp >= req:
			rank = r
		else:
			break
	return rank


static func proficiency_label(rank: int) -> String:
	return PROFICIENCY_ROMAN[clampi(rank, 1, MAX_PROFICIENCY_RANK)]


static func get_item(item_id: String) -> Dictionary:
	return ITEMS.get(item_id, {})


static func get_skill(skill_id: String) -> Dictionary:
	return SKILLS.get(skill_id, {})


static func get_action(skill_id: String, action_id: String) -> Dictionary:
	var arr: Array = SKILL_ACTIONS.get(skill_id, [])
	for a in arr:
		if String(a["id"]) == action_id:
			return a
	return {}


static func get_monster(zone_id: String, monster_id: String) -> Dictionary:
	for z in COMBAT_ZONES:
		if String(z["id"]) == zone_id:
			for m in z["monsters"]:
				if String(m["id"]) == monster_id:
					return m
	return {}


static func get_zone(zone_id: String) -> Dictionary:
	for z in COMBAT_ZONES:
		if String(z["id"]) == zone_id:
			return z
	return {}


static func get_upgrade_def(upg_id: String) -> Dictionary:
	for u in SHOP_UPGRADES:
		if String(u["id"]) == upg_id:
			return u
	return {}


static func get_upgrade_cost(upg_id: String, current_level: int) -> int:
	var def: Dictionary = get_upgrade_def(upg_id)
	if def.is_empty():
		return 999999999
	return int(round(float(def["base_cost"]) * pow(float(def["cost_mult"]), float(current_level))))


# ==============================================================================
# 4 MULTI-WAVE GAUNTLET DUNGEONS & CHEST LOOT TABLES
# ==============================================================================
const DUNGEONS: Array[Dictionary] = [
	{
		"id": "catacombs_ash",
		"name": "Catacombs of Ash",
		"tier": "Threat 24",
		"bg_top": Color("#17232B"),
		"bg_bot": Color("#090E14"),
		"chest_item": "chest_ashen",
		"accent": Color("#75E2FF"),
		"waves": [
			{"zone": "outskirts", "monster": "bone_raider"},
			{"zone": "outskirts", "monster": "ashen_direhound"},
			{"zone": "quarry", "monster": "dusk_wing"},
			{"zone": "quarry", "monster": "hollow_excavator"},
		],
		"boss": {
			"id": "boss_ashen_lich", "name": "Ashen Lich Lord", "cb": 30, "hp": 520, "max_hit": 46, "interval": 2.2,
			"acc": 122, "eva": 96, "xp": 780, "gold_min": 420, "gold_max": 680,
			"shape": "mage", "col": Color("#63D9F5"), "accent": Color("#FFD652"),
			"drops": [
				{"item": "chest_ashen", "chance": 1.0, "min": 1, "max": 1},
				{"item": "shadow_essence", "chance": 1.0, "min": 4, "max": 8},
			],
		},
	},
	{
		"id": "sunken_foundry",
		"name": "The Sunken Foundry",
		"tier": "Threat 48",
		"bg_top": Color("#2E1914"),
		"bg_bot": Color("#120908"),
		"chest_item": "chest_foundry",
		"accent": Color("#FF9A4D"),
		"waves": [
			{"zone": "quarry", "monster": "basalt_construct"},
			{"zone": "mire", "monster": "blight_weaver"},
			{"zone": "mire", "monster": "fen_brute"},
			{"zone": "mire", "monster": "thorn_hexer"},
			{"zone": "bastion", "monster": "dread_lancer"},
		],
		"boss": {
			"id": "boss_molten_warden", "name": "Molten Forge Warden", "cb": 54, "hp": 1480, "max_hit": 108, "interval": 2.3,
			"acc": 270, "eva": 215, "xp": 2400, "gold_min": 1400, "gold_max": 2200,
			"shape": "golem", "col": Color("#F0653B"), "accent": Color("#FFE066"),
			"drops": [
				{"item": "chest_foundry", "chance": 1.0, "min": 1, "max": 1},
				{"item": "orichalcum_ingot", "chance": 1.0, "min": 3, "max": 6},
			],
		},
	},
	{
		"id": "spire_nightmares",
		"name": "Spire of Nightmares",
		"tier": "Threat 72",
		"bg_top": Color("#29132B"),
		"bg_bot": Color("#0E0612"),
		"chest_item": "chest_crimson",
		"accent": Color("#F54B6E"),
		"waves": [
			{"zone": "bastion", "monster": "dread_lancer"},
			{"zone": "bastion", "monster": "spire_gargoyle"},
			{"zone": "bastion", "monster": "crimson_warlock"},
			{"zone": "cinderpeak", "monster": "ember_drake"},
			{"zone": "cinderpeak", "monster": "ash_wyvern"},
		],
		"boss": {
			"id": "boss_malakor", "name": "Arch-Vampire Malakor", "cb": 78, "hp": 3200, "max_hit": 215, "interval": 1.9,
			"acc": 510, "eva": 405, "xp": 6600, "gold_min": 4200, "gold_max": 6600,
			"shape": "knight", "col": Color("#E02E52"), "accent": Color("#C97EFF"),
			"drops": [
				{"item": "chest_crimson", "chance": 1.0, "min": 1, "max": 1},
				{"item": "umbral_shard", "chance": 1.0, "min": 3, "max": 5},
			],
		},
	},
	{
		"id": "eclipse_throne",
		"name": "Throne of the D-Ark Eclipse",
		"tier": "Threat 96+",
		"bg_top": Color("#1D0E36"),
		"bg_bot": Color("#07040F"),
		"chest_item": "chest_eclipse",
		"accent": Color("#DE6BFF"),
		"waves": [
			{"zone": "cinderpeak", "monster": "solaris_wyrm"},
			{"zone": "dark_sanctum", "monster": "umbral_warden"},
			{"zone": "dark_sanctum", "monster": "sovereign_shade"},
			{"zone": "dark_sanctum", "monster": "umbral_warden"},
			{"zone": "dark_sanctum", "monster": "sovereign_shade"},
		],
		"boss": {
			"id": "boss_eclipse_archon", "name": "Eclipse Archon", "cb": 104, "hp": 9600, "max_hit": 440, "interval": 1.75,
			"acc": 890, "eva": 720, "xp": 28000, "gold_min": 22000, "gold_max": 34000,
			"shape": "boss", "col": Color("#C96BFF"), "accent": Color("#5EE8FA"),
			"drops": [
				{"item": "chest_eclipse", "chance": 1.0, "min": 1, "max": 2},
				{"item": "umbral_shard", "chance": 1.0, "min": 6, "max": 12},
			],
		},
	},
]

const CHEST_LOOT_TABLES: Dictionary = {
	"chest_ashen": {
		"coin_min": 320, "coin_max": 640,
		"rolls": [
			{"item": "iron_ingot", "weight": 30, "min": 3, "max": 6},
			{"item": "tideglass_crystal", "weight": 22, "min": 1, "max": 2},
			{"item": "ration_carp", "weight": 26, "min": 4, "max": 8},
			{"item": "tonic_berserker", "weight": 14, "min": 1, "max": 2},
			{"item": "lich_frostblade", "weight": 12, "min": 1, "max": 1},
		],
	},
	"chest_foundry": {
		"coin_min": 950, "coin_max": 1850,
		"rolls": [
			{"item": "cobalt_ingot", "weight": 28, "min": 3, "max": 6},
			{"item": "bloodstone_crystal", "weight": 22, "min": 1, "max": 2},
			{"item": "ration_crab", "weight": 24, "min": 4, "max": 8},
			{"item": "tonic_ironhide", "weight": 16, "min": 1, "max": 2},
			{"item": "molten_bastion", "weight": 12, "min": 1, "max": 1},
		],
	},
	"chest_crimson": {
		"coin_min": 2600, "coin_max": 4800,
		"rolls": [
			{"item": "astralium_ingot", "weight": 26, "min": 2, "max": 5},
			{"item": "verdantite_crystal", "weight": 22, "min": 1, "max": 3},
			{"item": "ration_eel", "weight": 24, "min": 4, "max": 8},
			{"item": "tonic_dsurge", "weight": 16, "min": 1, "max": 2},
			{"item": "malakor_signet", "weight": 12, "min": 1, "max": 1},
		],
	},
	"chest_eclipse": {
		"coin_min": 7500, "coin_max": 14000,
		"rolls": [
			{"item": "solaris_ingot", "weight": 26, "min": 2, "max": 5},
			{"item": "starprism_crystal", "weight": 22, "min": 2, "max": 4},
			{"item": "ration_leviathan", "weight": 22, "min": 5, "max": 9},
			{"item": "tonic_ark_overdrive", "weight": 18, "min": 2, "max": 3},
			{"item": "eclipse_cuirass", "weight": 12, "min": 1, "max": 1},
		],
	},
}

# ==============================================================================
# 10 COLLECTIBLE COMPANIONS (PASSIVE BONUSES + LIVE STAGE PET!)
# ==============================================================================
const COMPANIONS: Array[Dictionary] = [
	{"id": "pet_mossling", "name": "Mossling Sprite", "source": "forestry", "col": Color("#54D484"), "bonus_desc": "+12% Forestry Speed & Yield"},
	{"id": "pet_pebble", "name": "Pebble Construct", "source": "quarrying", "col": Color("#8CA6C7"), "bonus_desc": "+15% Crystal Excavation Chance"},
	{"id": "pet_otter", "name": "Tidebound Otter", "source": "angling", "col": Color("#48CBE8"), "bonus_desc": "+15% Double Catch Chance"},
	{"id": "pet_emberfox", "name": "Ember Hearth Fox", "source": "provisioning", "col": Color("#F59842"), "bonus_desc": "+15% Battle Ration Healing"},
	{"id": "pet_sparkimp", "name": "Anvil Spark Imp", "source": "forging", "col": Color("#E06D4A"), "bonus_desc": "+12% Forging & Artificing Preservation"},
	{"id": "pet_owl", "name": "Alembic Owl", "source": "brewcraft", "col": Color("#BA6EFF"), "bonus_desc": "+25% Tonic Charges when quaffed"},
	{"id": "pet_beetle", "name": "Starprism Beetle", "source": "artificing", "col": Color("#F2CB4E"), "bonus_desc": "+15% Artificing & Enchanting XP"},
	{"id": "pet_hound", "name": "Shadow Direpup", "source": "combat", "col": Color("#F2685C"), "bonus_desc": "+12% Knight Weapon Max Hit"},
	{"id": "pet_mimic", "name": "Gilded Vault Mimic", "source": "dungeon", "col": Color("#FFD55E"), "bonus_desc": "+25% Coin from all Foes & Chests"},
	{"id": "pet_miniknight", "name": "Mini D-Ark Squire", "source": "clicker", "col": Color("#5EE8FA"), "bonus_desc": "+25% [D] Keystrike Dmg & Overdrive Rate"},
]

# ==============================================================================
# 20 CHRONICLE ACHIEVEMENTS (+2% GLOBAL XP PER UNLOCK + CLAIMABLE REWARDS)
# ==============================================================================
const ACHIEVEMENTS: Array[Dictionary] = [
	{"id": "ach_first_d", "name": "The First Keystrike", "desc": "Press [D] or Click 25 times.", "stat": "total_clicks", "target": 25, "reward_coin": 150},
	{"id": "ach_d_enthusiast", "name": "Infamous 'D' Devotee", "desc": "Press the [D] Key 250 times.", "stat": "total_d_presses", "target": 250, "reward_coin": 600},
	{"id": "ach_d_legend", "name": "Grandmaster of the [D] Key", "desc": "Press the [D] Key 2,500 times.", "stat": "total_d_presses", "target": 2500, "reward_coin": 4500},
	{"id": "ach_chain_25", "name": "Combo Momentum", "desc": "Reach a 25× D-CHAIN streak.", "stat": "best_d_chain", "target": 25, "reward_coin": 350},
	{"id": "ach_chain_100", "name": "Unstoppable Cadence", "desc": "Reach a 100× D-CHAIN streak.", "stat": "best_d_chain", "target": 100, "reward_coin": 2500},
	{"id": "ach_od_5", "name": "Spark of the Ark", "desc": "Unleash 5 D-Ark Overdrives.", "stat": "overdrives_triggered", "target": 5, "reward_coin": 400},
	{"id": "ach_od_50", "name": "Tempest Unbound", "desc": "Unleash 50 D-Ark Overdrives.", "stat": "overdrives_triggered", "target": 50, "reward_coin": 3800},
	{"id": "ach_act_50", "name": "Diligent Artisan", "desc": "Complete 50 gathering or crafting cycles.", "stat": "actions_completed", "target": 50, "reward_coin": 300},
	{"id": "ach_act_500", "name": "Citadel Provider", "desc": "Complete 500 gathering or crafting cycles.", "stat": "actions_completed", "target": 500, "reward_coin": 2400},
	{"id": "ach_slay_10", "name": "First Blood", "desc": "Vanquish 10 realm monsters.", "stat": "monsters_slain", "target": 10, "reward_coin": 280},
	{"id": "ach_slay_100", "name": "Vanguard Slayer", "desc": "Vanquish 100 realm monsters.", "stat": "monsters_slain", "target": 100, "reward_coin": 2200},
	{"id": "ach_slay_1000", "name": "Scourge of Shadows", "desc": "Vanquish 1,000 realm monsters.", "stat": "monsters_slain", "target": 1000, "reward_coin": 15000},
	{"id": "ach_dungeon_1", "name": "Catacomb Conqueror", "desc": "Clear your first Multi-Wave Dungeon.", "stat": "dungeons_cleared", "target": 1, "reward_coin": 1200},
	{"id": "ach_dungeon_10", "name": "Gauntlet Champion", "desc": "Clear 10 Multi-Wave Dungeons.", "stat": "dungeons_cleared", "target": 10, "reward_coin": 9500},
	{"id": "ach_chests_5", "name": "Relic Hunter", "desc": "Open 5 Dungeon Treasure Chests.", "stat": "chests_opened", "target": 5, "reward_coin": 2800},
	{"id": "ach_tot_50", "name": "Rising Squire", "desc": "Reach Total Skill Level 50.", "stat": "total_level", "target": 50, "reward_coin": 600},
	{"id": "ach_tot_200", "name": "Seasoned D-Ark Knight", "desc": "Reach Total Skill Level 200.", "stat": "total_level", "target": 200, "reward_coin": 4200},
	{"id": "ach_tot_500", "name": "Paragon of the Citadel", "desc": "Reach Total Skill Level 500.", "stat": "total_level", "target": 500, "reward_coin": 20000},
	{"id": "ach_coin_10k", "name": "Merchant's Hoard", "desc": "Earn 10,000 lifetime Coin.", "stat": "total_gold_earned", "target": 10000, "reward_coin": 1500},
	{"id": "ach_pet_3", "name": "Menagerie Keeper", "desc": "Befriend 3 different Companions.", "stat": "companions_count", "target": 3, "reward_coin": 3500},
]

# ==============================================================================
# D-ARK ASCENSION PERMANENT PRESTIGE BLESSINGS (ASTRAL CROWNS)
# ==============================================================================
const ASCENSION_BLESSINGS: Array[Dictionary] = [
	{"id": "asc_xp", "name": "Eternal Wisdom", "max_level": 10, "base_cost": 1, "cost_step": 1, "accent": Color("#5EE8FA"), "desc": "+25% XP across all 12 Disciplines permanently."},
	{"id": "asc_coin", "name": "Sovereign Treasury", "max_level": 10, "base_cost": 1, "cost_step": 1, "accent": Color("#FFD55E"), "desc": "+30% Coin from Foes, Chests, and Sales permanently."},
	{"id": "asc_dkey", "name": "Mythic [D] Resonance", "max_level": 10, "base_cost": 2, "cost_step": 1, "accent": Color("#DE6BFF"), "desc": "+35% [D] Keystrike Damage, Skill Surge & Overdrive burst."},
	{"id": "asc_speed", "name": "Chronos Forge", "max_level": 6, "base_cost": 2, "cost_step": 2, "accent": Color("#54D484"), "desc": "-8% Gathering & Artisan cycle duration permanently."},
	{"id": "asc_vital", "name": "Immortal Vanguard", "max_level": 8, "base_cost": 2, "cost_step": 1, "accent": Color("#F2685C"), "desc": "+20% Max Health & +12% Knight Weapon Damage permanently."},
	{"id": "asc_starter", "name": "Royal Inheritance", "max_level": 3, "base_cost": 3, "cost_step": 3, "accent": Color("#FFB84D"), "desc": "Begin Ascended runs with Starter Armor, Rations & +1,500 Coin per rank."},
]


static func get_dungeon(dungeon_id: String) -> Dictionary:
	for d in DUNGEONS:
		if String(d["id"]) == dungeon_id:
			return d
	return {}


static func get_companion(pet_id: String) -> Dictionary:
	for c in COMPANIONS:
		if String(c["id"]) == pet_id:
			return c
	return {}


static func get_blessing(bid: String) -> Dictionary:
	for b in ASCENSION_BLESSINGS:
		if String(b["id"]) == bid:
			return b
	return {}


static func get_blessing_cost(bid: String, cur_rank: int) -> int:
	var def: Dictionary = get_blessing(bid)
	if def.is_empty():
		return 999
	return int(def["base_cost"]) + cur_rank * int(def["cost_step"])


static func format_number(n: float) -> String:
	var abs_n: float = absf(n)
	if abs_n >= 1_000_000_000.0:
		return "%.2fB" % (n / 1_000_000_000.0)
	if abs_n >= 1_000_000.0:
		return "%.2fM" % (n / 1_000_000.0)
	if abs_n >= 10_000.0:
		return "%.1fK" % (n / 1_000.0)
	return str(int(round(n)))
