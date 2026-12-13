class_name GameData
extends RefCounted
## Master catalog for Kings Chamber: Keys, Buff Cards, Lock Archetypes, Permanent Upgrades,
## rarity styling, weighted generation, and unlock-odds calculation.

enum Rarity {
	COMMON,
	UNCOMMON,
	RARE,
	EPIC,
	LEGENDARY,
}

const RARITY_NAMES := {
	Rarity.COMMON: "Common",
	Rarity.UNCOMMON: "Uncommon",
	Rarity.RARE: "Rare",
	Rarity.EPIC: "Epic",
	Rarity.LEGENDARY: "Royal",
}

const RARITY_COLORS := {
	Rarity.COMMON: Color("#B8B2A6"),
	Rarity.UNCOMMON: Color("#54C98C"),
	Rarity.RARE: Color("#5AA8F5"),
	Rarity.EPIC: Color("#C578F5"),
	Rarity.LEGENDARY: Color("#F5C249"),
}

const KEY_DEFS := [
	{
		"id": "rusty_iron",
		"name": "Rusty Iron Key",
		"rarity": Rarity.COMMON,
		"base_chance": 30,
		"durability": 1,
		"weight": 34.0,
		"bow_style": "round",
		"teeth": 2,
		"color_main": Color("#8B6D5C"),
		"color_accent": Color("#B89882"),
		"trait": "",
		"desc": "Weathered cellar iron. Low odds, ideal fodder for testing or forging.",
	},
	{
		"id": "brass_skeleton",
		"name": "Brass Skeleton",
		"rarity": Rarity.COMMON,
		"base_chance": 44,
		"durability": 1,
		"weight": 30.0,
		"bow_style": "clover",
		"teeth": 3,
		"color_main": Color("#C99A42"),
		"color_accent": Color("#F0D078"),
		"trait": "",
		"desc": "A dependable locksmith's staple with balanced odds.",
	},
	{
		"id": "twin_tooth",
		"name": "Twin-Tooth Guard",
		"rarity": Rarity.UNCOMMON,
		"base_chance": 40,
		"durability": 2,
		"weight": 18.0,
		"bow_style": "shield",
		"teeth": 4,
		"color_main": Color("#7E9AA8"),
		"color_accent": Color("#C2DCE8"),
		"trait": "sturdy",
		"desc": "2 Durability — survives 1 failed attempt without breaking.",
	},
	{
		"id": "silver_filigree",
		"name": "Silver Filigree",
		"rarity": Rarity.UNCOMMON,
		"base_chance": 58,
		"durability": 1,
		"weight": 18.0,
		"bow_style": "diamond",
		"teeth": 3,
		"color_main": Color("#BDC9D6"),
		"color_accent": Color("#F2F7FC"),
		"trait": "",
		"desc": "Fine court silver shaped to glide cleanly past worn tumblers.",
	},
	{
		"id": "jesters_trick",
		"name": "Jester's Trick Key",
		"rarity": Rarity.UNCOMMON,
		"base_chance": 24,
		"durability": 1,
		"weight": 12.0,
		"bow_style": "jester",
		"teeth": 2,
		"color_main": Color("#D94A78"),
		"color_accent": Color("#F7C844"),
		"trait": "jester",
		"desc": "Risky 24% odds, but unlocking yields +150% Tokens & +1 Bonus Card!",
	},
	{
		"id": "glass_phantom",
		"name": "Glass Phantom Key",
		"rarity": Rarity.RARE,
		"base_chance": 68,
		"durability": 1,
		"weight": 11.0,
		"bow_style": "crystal",
		"teeth": 3,
		"color_main": Color("#63D9E8"),
		"color_accent": Color("#D8FAFF"),
		"trait": "glass",
		"desc": "High 68% chance and +3 Tokens on unlock, but ignores Retain & always shatters.",
	},
	{
		"id": "blood_forged",
		"name": "Blood-Forged Key",
		"rarity": Rarity.RARE,
		"base_chance": 48,
		"durability": 1,
		"weight": 10.0,
		"bow_style": "thorn",
		"teeth": 4,
		"color_main": Color("#B8293D"),
		"color_accent": Color("#FF7A8A"),
		"trait": "blood",
		"desc": "Gains +15% chance for every key that snaps on the current doorway.",
	},
	{
		"id": "gilded_royal",
		"name": "Gilded Royal Key",
		"rarity": Rarity.RARE,
		"base_chance": 72,
		"durability": 1,
		"weight": 10.0,
		"bow_style": "crown",
		"teeth": 4,
		"color_main": Color("#EAB338"),
		"color_accent": Color("#FFF1B8"),
		"trait": "",
		"desc": "Forged for treasury stewards. High reliability and noble heft.",
	},
	{
		"id": "obsidian_master",
		"name": "Obsidian Master",
		"rarity": Rarity.EPIC,
		"base_chance": 84,
		"durability": 1,
		"weight": 5.5,
		"bow_style": "gothic",
		"teeth": 5,
		"color_main": Color("#5B3A8A"),
		"color_accent": Color("#D4A8FF"),
		"trait": "",
		"desc": "Carved from dark spire glass. Slices cleanly through hardened bolts.",
	},
	{
		"id": "kings_signet",
		"name": "King's Signet Key",
		"rarity": Rarity.LEGENDARY,
		"base_chance": 92,
		"durability": 2,
		"weight": 2.4,
		"bow_style": "signet",
		"teeth": 5,
		"color_main": Color("#F5C249"),
		"color_accent": Color("#FFF8D6"),
		"trait": "signet",
		"desc": "92% base, 2 Durability, and ignores all Lock Difficulty penalties!",
	},
]

const CARD_DEFS := [
	{
		"id": "gilded_polish",
		"name": "Gilded Polish",
		"rarity": Rarity.COMMON,
		"target": "key",
		"sigil": "spark",
		"accent": Color("#F5C249"),
		"weight": 24.0,
		"short": "+18% Chance",
		"desc": "Grant +18% unlock chance to a chosen key on your keyring.",
	},
	{
		"id": "iron_ward",
		"name": "Iron Ward",
		"rarity": Rarity.COMMON,
		"target": "key",
		"sigil": "shield",
		"accent": Color("#7EC2E6"),
		"weight": 20.0,
		"short": "+1 Shield",
		"desc": "Shield a chosen key so it survives 1 failed unlock without breaking.",
	},
	{
		"id": "skeleton_oil",
		"name": "Skeleton Oil",
		"rarity": Rarity.COMMON,
		"target": "global",
		"sigil": "drop",
		"accent": Color("#62D492"),
		"weight": 18.0,
		"short": "Clear Lock Penalty",
		"desc": "Negate this doorway's Lock Difficulty penalty and grant +8% to all keys on this door.",
	},
	{
		"id": "lucky_clover",
		"name": "Lucky Clover",
		"rarity": Rarity.UNCOMMON,
		"target": "key",
		"sigil": "dice",
		"accent": Color("#54D97D"),
		"weight": 15.0,
		"short": "Double Roll",
		"desc": "Target key rolls TWICE when tried and keeps the better outcome!",
	},
	{
		"id": "keychain_tether",
		"name": "Keychain Tether",
		"rarity": Rarity.UNCOMMON,
		"target": "key",
		"sigil": "chain",
		"accent": Color("#85A8FF"),
		"weight": 14.0,
		"short": "Retain on Unlock",
		"desc": "Grant RETAIN to a key: if it unlocks a door, it returns to your keyring!",
	},
	{
		"id": "diviners_monocle",
		"name": "Diviner's Lens",
		"rarity": Rarity.UNCOMMON,
		"target": "global",
		"sigil": "eye",
		"accent": Color("#C982FF"),
		"weight": 15.0,
		"short": "Reveal True Key",
		"desc": "Reveal this doorway's hidden Resonant Key (+25% chance & +50% Tokens!).",
	},
	{
		"id": "royal_minting",
		"name": "Royal Minting",
		"rarity": Rarity.UNCOMMON,
		"target": "key",
		"sigil": "coin",
		"accent": Color("#FFBE3D"),
		"weight": 14.0,
		"short": "+10% & 2x Tokens",
		"desc": "Empower a key with +10% chance and 2x Royal Tokens if it unlocks a door.",
	},
	{
		"id": "gamblers_gambit",
		"name": "Gambler's Gambit",
		"rarity": Rarity.UNCOMMON,
		"target": "key",
		"sigil": "flame",
		"accent": Color("#F0654A"),
		"weight": 13.0,
		"short": "+30% (Fragile)",
		"desc": "Grant a massive +30% chance to a key, but it becomes Fragile (ignores shields on fail).",
	},
	{
		"id": "forge_ambition",
		"name": "Anvil of Ambition",
		"rarity": Rarity.RARE,
		"target": "global",
		"sigil": "anvil",
		"accent": Color("#F28E44"),
		"weight": 10.0,
		"short": "Upgrade Weakest Key",
		"desc": "Reforge your lowest-chance key up one tier and imbue it with +10% chance.",
	},
	{
		"id": "echoing_ward",
		"name": "Echoing Split",
		"rarity": Rarity.RARE,
		"target": "key",
		"sigil": "split",
		"accent": Color("#5EE0D8"),
		"weight": 9.0,
		"short": "Split into 2 on Snap",
		"desc": "Imbue a key with ECHO: if it snaps on a fail, it splits into 2 Brass Skeleton keys!",
	},
	{
		"id": "crowns_decree",
		"name": "Crown's Decree",
		"rarity": Rarity.RARE,
		"target": "global",
		"sigil": "crown",
		"accent": Color("#F5C249"),
		"weight": 9.0,
		"short": "+15% All Keys",
		"desc": "Bless EVERY key currently on your keyring with a permanent +15% unlock chance.",
	},
	{
		"id": "masters_blueprint",
		"name": "Master's Blueprint",
		"rarity": Rarity.RARE,
		"target": "global",
		"sigil": "keys",
		"accent": Color("#63B8FF"),
		"weight": 9.0,
		"short": "Forge 2 Rare Keys",
		"desc": "Immediately forge 2 random Silver-or-better keys onto your keyring.",
	},
	{
		"id": "mirror_key",
		"name": "Mirror Mold",
		"rarity": Rarity.RARE,
		"target": "key",
		"sigil": "mirror",
		"accent": Color("#B69CFF"),
		"weight": 8.0,
		"short": "Clone Target Key",
		"desc": "Create an exact duplicate of a chosen key — copying all of its buffs!",
	},
	{
		"id": "sovereigns_mercy",
		"name": "Sovereign's Mercy",
		"rarity": Rarity.EPIC,
		"target": "key",
		"sigil": "star",
		"accent": Color("#FFE066"),
		"weight": 4.2,
		"short": "99% + Retain",
		"desc": "Bless a key with 99% chance (via +65% bonus) AND Retain on unlock!",
	},
]

const LOCK_ARCHETYPES := [
	{
		"id": "oak_standard",
		"name": "Oak Vault Door",
		"penalty": 0,
		"token_bonus": 0,
		"bolts": 1,
		"door_main": Color("#3C281E"),
		"door_trim": Color("#A98142"),
		"glow": Color("#E89D45"),
		"min_depth": 1,
		"desc": "Standard royal timber & brass bolt. Balanced lock resistance.",
	},
	{
		"id": "rusted_iron",
		"name": "Rusted Iron Gate",
		"penalty": 7,
		"token_bonus": 2,
		"bolts": 1,
		"door_main": Color("#2E3136"),
		"door_trim": Color("#8B5A3C"),
		"glow": Color("#D97A3E"),
		"min_depth": 2,
		"desc": "-7% Unlock Chance from seized rust, but yields +2 bonus Royal Tokens.",
	},
	{
		"id": "gilded_treasury",
		"name": "Gilded Treasury Door",
		"penalty": 10,
		"token_bonus": 4,
		"bolts": 1,
		"door_main": Color("#473419"),
		"door_trim": Color("#F0BE4A"),
		"glow": Color("#FFD15C"),
		"min_depth": 3,
		"desc": "-10% Unlock Chance, rewards +4 bonus Tokens & an extra key in Spoils!",
	},
	{
		"id": "velvet_ward",
		"name": "Crimson Seal Door",
		"penalty": 12,
		"token_bonus": 5,
		"bolts": 1,
		"door_main": Color("#3B1622"),
		"door_trim": Color("#D99648"),
		"glow": Color("#F05A72"),
		"min_depth": 4,
		"desc": "-12% Unlock Chance from wax wards, rewards +5 bonus Royal Tokens.",
	},
	{
		"id": "obsidian_sanctum",
		"name": "Obsidian Sanctum",
		"penalty": 15,
		"token_bonus": 7,
		"bolts": 1,
		"door_main": Color("#1E182B"),
		"door_trim": Color("#A87CF0"),
		"glow": Color("#B885FF"),
		"min_depth": 6,
		"desc": "-15% Unlock Chance on ancient obsidian tumblers. +7 bonus Royal Tokens.",
	},
	{
		"id": "whisper_mirror",
		"name": "Whispering Mirror Lock",
		"penalty": 5,
		"token_bonus": 4,
		"bolts": 1,
		"door_main": Color("#1A2D38"),
		"door_trim": Color("#7AD7EB"),
		"glow": Color("#63E2F5"),
		"min_depth": 3,
		"desc": "Resonant Key grants +35% instead of +25%! Rewards +4 bonus Tokens.",
	},
	{
		"id": "royal_boss",
		"name": "King's Twin-Bolt Vault",
		"penalty": 10,
		"token_bonus": 10,
		"bolts": 2,
		"door_main": Color("#2E1420"),
		"door_trim": Color("#F5C249"),
		"glow": Color("#FFBE3B"),
		"min_depth": 5,
		"desc": "BOSS DOORWAY: Unlock 2 heavy royal bolts! Huge Token hoard & Rare Spoils.",
	},
]

const PERMANENT_UPGRADES := [
	{
		"id": "gilded_luck",
		"name": "Gilded Luck",
		"max_level": 8,
		"base_cost": 5,
		"cost_step": 4,
		"accent": Color("#F5C249"),
		"icon": "★",
		"desc": "+3% unlock chance to ALL keys permanently.",
		"effect_fmt": "+%d%% Base Luck",
		"per_level": 3,
	},
	{
		"id": "expanded_keyring",
		"name": "Expanded Keyring",
		"max_level": 4,
		"base_cost": 8,
		"cost_step": 7,
		"accent": Color("#63B8FF"),
		"icon": "⚷",
		"desc": "Start every run with +1 random key & +1 max keyring slot.",
		"effect_fmt": "+%d Starting Keys",
		"per_level": 1,
	},
	{
		"id": "master_locksmith",
		"name": "Master Locksmith",
		"max_level": 5,
		"base_cost": 9,
		"cost_step": 6,
		"accent": Color("#C578F5"),
		"icon": "⚒",
		"desc": "Improves key rarity odds so rarer, stronger keys appear more often.",
		"effect_fmt": "Tier %d Rarity Luck",
		"per_level": 1,
	},
	{
		"id": "arcane_hand",
		"name": "Arcane Hand",
		"max_level": 3,
		"base_cost": 10,
		"cost_step": 8,
		"accent": Color("#54D98C"),
		"icon": "❖",
		"desc": "Start every run with +1 extra Buff Card & +1 max card hand slot.",
		"effect_fmt": "+%d Starting Cards",
		"per_level": 1,
	},
	{
		"id": "tempered_steel",
		"name": "Tempered Steel",
		"max_level": 5,
		"base_cost": 11,
		"cost_step": 7,
		"accent": Color("#8FC4DB"),
		"icon": "⛨",
		"desc": "+8% chance per level for a failed key to survive instead of snapping.",
		"effect_fmt": "%d%% Snap Resist",
		"per_level": 8,
	},
	{
		"id": "royal_tribute",
		"name": "Royal Tribute",
		"max_level": 6,
		"base_cost": 8,
		"cost_step": 6,
		"accent": Color("#FFB938"),
		"icon": "♛",
		"desc": "+20% more Royal Tokens earned from every doorway cleared.",
		"effect_fmt": "+%d%% Tokens",
		"per_level": 20,
	},
	{
		"id": "sovereign_intuition",
		"name": "Sovereign's Intuition",
		"max_level": 4,
		"base_cost": 13,
		"cost_step": 9,
		"accent": Color("#D98CFF"),
		"icon": "◉",
		"desc": "+18% chance on each doorway to automatically reveal the Resonant Key.",
		"effect_fmt": "%d%% Auto-Reveal",
		"per_level": 18,
	},
	{
		"id": "kings_retention",
		"name": "King's Retention",
		"max_level": 4,
		"base_cost": 15,
		"cost_step": 10,
		"accent": Color("#6FE3D5"),
		"icon": "∞",
		"desc": "+12% chance per level that a winning key returns to your keyring.",
		"effect_fmt": "%d%% Auto-Retain",
		"per_level": 12,
	},
	{
		"id": "vault_spoils",
		"name": "Spoils of the Vault",
		"max_level": 3,
		"base_cost": 14,
		"cost_step": 11,
		"accent": Color("#F28A55"),
		"icon": "✦",
		"desc": "Receive +1 extra random key in Chamber Spoils after every doorway.",
		"effect_fmt": "+%d Spoils Keys",
		"per_level": 1,
	},
	{
		"id": "second_chance",
		"name": "Second Chance Seal",
		"max_level": 2,
		"base_cost": 22,
		"cost_step": 24,
		"accent": Color("#FF6B84"),
		"icon": "♥",
		"desc": "When your final key snaps, the Crown forges a free Gilded Key (per run).",
		"effect_fmt": "%d Saves / Run",
		"per_level": 1,
	},
]

const UPGRADE_TIER_CHAIN := [
	"rusty_iron",
	"brass_skeleton",
	"silver_filigree",
	"gilded_royal",
	"obsidian_master",
	"kings_signet",
]

static var _next_uid: int = 1


static func get_key_def(key_id: String) -> Dictionary:
	for d in KEY_DEFS:
		if String(d["id"]) == key_id:
			return d
	return KEY_DEFS[0]


static func get_card_def(card_id: String) -> Dictionary:
	for d in CARD_DEFS:
		if String(d["id"]) == card_id:
			return d
	return CARD_DEFS[0]


static func get_upgrade_def(upg_id: String) -> Dictionary:
	for d in PERMANENT_UPGRADES:
		if String(d["id"]) == upg_id:
			return d
	return PERMANENT_UPGRADES[0]


static func get_upgrade_cost(upg_id: String, current_level: int) -> int:
	var def := get_upgrade_def(upg_id)
	return int(def["base_cost"]) + current_level * int(def["cost_step"])


static func create_key_instance(key_id: String) -> Dictionary:
	var def := get_key_def(key_id)
	var uid := _next_uid
	_next_uid += 1
	return {
		"uid": uid,
		"id": String(def["id"]),
		"name": String(def["name"]),
		"rarity": int(def["rarity"]),
		"base_chance": int(def["base_chance"]),
		"bonus_chance": 0,
		"durability": int(def["durability"]),
		"max_durability": int(def["durability"]),
		"shields": 0,
		"double_roll": false,
		"retain": false,
		"midas": false,
		"echo": false,
		"fragile": false,
		"trait": String(def["trait"]),
		"bow_style": String(def["bow_style"]),
		"teeth": int(def["teeth"]),
		"color_main": def["color_main"],
		"color_accent": def["color_accent"],
		"desc": String(def["desc"]),
	}


static func clone_key_instance(src: Dictionary) -> Dictionary:
	var copy := src.duplicate(true)
	copy["uid"] = _next_uid
	_next_uid += 1
	return copy


static func create_card_instance(card_id: String) -> Dictionary:
	var def := get_card_def(card_id)
	var uid := _next_uid
	_next_uid += 1
	var copy := def.duplicate(true)
	copy["uid"] = uid
	return copy


static func roll_random_key(locksmith_tier: int = 0, min_rarity: int = Rarity.COMMON, depth: int = 1) -> Dictionary:
	var pool: Array[Dictionary] = []
	var weights: Array[float] = []
	var total_w: float = 0.0
	var depth_rarity_boost: float = clampf(float(depth - 1) * 0.08, 0.0, 1.1)

	for d in KEY_DEFS:
		var r: int = int(d["rarity"])
		if r < min_rarity:
			continue
		var w: float = float(d["weight"])
		if r == Rarity.COMMON:
			w = maxf(6.0, w * (1.0 - float(locksmith_tier) * 0.11 - depth_rarity_boost * 0.18))
		elif r == Rarity.UNCOMMON:
			w *= (1.0 + float(locksmith_tier) * 0.10 + depth_rarity_boost * 0.10)
		elif r == Rarity.RARE:
			w *= (1.0 + float(locksmith_tier) * 0.22 + depth_rarity_boost * 0.25)
		elif r == Rarity.EPIC:
			w *= (1.0 + float(locksmith_tier) * 0.34 + depth_rarity_boost * 0.35)
		elif r == Rarity.LEGENDARY:
			w *= (1.0 + float(locksmith_tier) * 0.45 + depth_rarity_boost * 0.40)
		pool.append(d)
		weights.append(w)
		total_w += w

	if pool.is_empty():
		return create_key_instance("brass_skeleton")

	var pick: float = randf() * total_w
	var acc: float = 0.0
	for i in range(pool.size()):
		acc += weights[i]
		if pick <= acc:
			return create_key_instance(String(pool[i]["id"]))
	return create_key_instance(String(pool[-1]["id"]))


static func roll_random_card(exclude_ids: Array[String] = []) -> Dictionary:
	var pool: Array[Dictionary] = []
	var weights: Array[float] = []
	var total_w: float = 0.0

	for d in CARD_DEFS:
		var cid := String(d["id"])
		if exclude_ids.has(cid):
			continue
		pool.append(d)
		var w := float(d["weight"])
		weights.append(w)
		total_w += w

	if pool.is_empty():
		return create_card_instance(String(CARD_DEFS[randi() % CARD_DEFS.size()]["id"]))

	var pick := randf() * total_w
	var acc := 0.0
	for i in range(pool.size()):
		acc += weights[i]
		if pick <= acc:
			return create_card_instance(String(pool[i]["id"]))
	return create_card_instance(String(pool[-1]["id"]))


static func build_doorway(depth: int) -> Dictionary:
	var is_boss: bool = (depth > 0 and depth % 5 == 0)
	var arch: Dictionary
	if is_boss:
		arch = LOCK_ARCHETYPES[6].duplicate(true)
	else:
		var candidates: Array[Dictionary] = []
		for a in LOCK_ARCHETYPES:
			if String(a["id"]) == "royal_boss":
				continue
			if depth >= int(a["min_depth"]):
				candidates.append(a)
		if depth == 1:
			arch = LOCK_ARCHETYPES[0].duplicate(true)
		else:
			arch = candidates[randi() % candidates.size()].duplicate(true)

	# Gentle depth scaling penalty starting from Doorway 3 so later chambers demand cards & upgrades
	var depth_pen: int = 0
	if depth >= 3:
		depth_pen = mini(26, int((depth - 2) * 2))

	var total_pen: int = int(arch["penalty"]) + depth_pen
	var base_tokens: int = 2 + depth + int(depth / 3) + int(arch["token_bonus"])
	if is_boss:
		base_tokens += depth * 2

	return {
		"depth": depth,
		"is_boss": is_boss,
		"id": String(arch["id"]),
		"name": String(arch["name"]),
		"desc": String(arch["desc"]),
		"base_penalty": int(arch["penalty"]),
		"depth_penalty": depth_pen,
		"total_penalty": total_pen,
		"penalty_cleared": false,
		"oil_bonus": 0,
		"snaps_on_door": 0,
		"bolts_total": int(arch["bolts"]),
		"bolts_left": int(arch["bolts"]),
		"base_tokens": base_tokens,
		"resonant_uid": -1,
		"resonance_revealed": false,
		"door_main": arch["door_main"],
		"door_trim": arch["door_trim"],
		"glow": arch["glow"],
	}


static func get_next_upgrade_key_id(current_id: String) -> String:
	var idx := UPGRADE_TIER_CHAIN.find(current_id)
	if idx >= 0 and idx + 1 < UPGRADE_TIER_CHAIN.size():
		return UPGRADE_TIER_CHAIN[idx + 1]
	# Special keys upgrade cleanly into higher-rarity equivalents
	var def := get_key_def(current_id)
	var r := int(def["rarity"])
	if r <= Rarity.COMMON:
		return "silver_filigree"
	elif r == Rarity.UNCOMMON:
		return "gilded_royal"
	elif r == Rarity.RARE:
		return "obsidian_master"
	return "kings_signet"


static func calculate_key_odds(
	key: Dictionary,
	door: Dictionary,
	perm_luck_bonus: int,
	include_hidden_resonance: bool = false
) -> Dictionary:
	var items: Array[Dictionary] = []
	var total: int = int(key["base_chance"])
	items.append({"label": "Key Base", "delta": total})

	var card_bonus: int = int(key.get("bonus_chance", 0))
	if card_bonus != 0:
		total += card_bonus
		items.append({"label": "Card Buffs", "delta": card_bonus})

	if String(key.get("trait", "")) == "blood":
		var snaps: int = int(door.get("snaps_on_door", 0))
		if snaps > 0:
			var b_delta := snaps * 15
			total += b_delta
			items.append({"label": "Blood-Forged (%d)" % snaps, "delta": b_delta})

	if perm_luck_bonus > 0:
		total += perm_luck_bonus
		items.append({"label": "Gilded Luck", "delta": perm_luck_bonus})

	var oil_bonus: int = int(door.get("oil_bonus", 0))
	if oil_bonus > 0:
		total += oil_bonus
		items.append({"label": "Skeleton Oil", "delta": oil_bonus})

	var snaps_pity: int = int(door.get("snaps_on_door", 0)) * 4
	if snaps_pity > 0:
		total += snaps_pity
		items.append({"label": "Tumbler Insight", "delta": snaps_pity})

	var is_signet: bool = (String(key.get("trait", "")) == "signet")
	var penalty: int = 0 if (bool(door.get("penalty_cleared", false)) or is_signet) else int(door.get("total_penalty", 0))
	if penalty > 0:
		total -= penalty
		items.append({"label": "Lock Resistance", "delta": -penalty})
	elif is_signet and int(door.get("total_penalty", 0)) > 0:
		items.append({"label": "Signet Immunity", "delta": 0})

	var is_resonant: bool = (int(key.get("uid", -2)) == int(door.get("resonant_uid", -1)))
	var revealed: bool = bool(door.get("resonance_revealed", false))
	var res_bonus: int = 35 if String(door.get("id", "")) == "whisper_mirror" else 25
	if is_resonant and (revealed or include_hidden_resonance):
		total += res_bonus
		items.append({"label": "True Resonance!", "delta": res_bonus})

	var clamped: int = clampi(total, 5, 99)
	var effective_double: int = clamped
	if bool(key.get("double_roll", false)):
		var p := float(clamped) / 100.0
		var combined := 1.0 - (1.0 - p) * (1.0 - p)
		effective_double = clampi(int(round(combined * 100.0)), clamped, 99)

	return {
		"chance": clamped,
		"effective_with_double": effective_double,
		"is_resonant": is_resonant,
		"items": items,
	}
