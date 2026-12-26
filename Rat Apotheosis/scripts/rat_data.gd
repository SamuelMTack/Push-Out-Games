extends Node

## Master Game Data, Swarm-to-Deck Generator, Level Bosses, Foods, and Relics
## for "Rat Apotheosis".

signal run_changed

# 6 Distinct Food Types that grow your swarm & shape your Roguelike Boss Deck!
const FOODS := [
	{
		"id": "cheddar",
		"name": "Cheddar Wedge",
		"rats_gain": 1,
		"variant": "normal",
		"weight": 42,
		"color": Color(1.0, 0.82, 0.20),
		"accent": Color(0.88, 0.58, 0.08),
		"desc": "+1 Rat Friend",
	},
	{
		"id": "pizza",
		"name": "Sewer Pizza Slice",
		"rats_gain": 2,
		"variant": "normal",
		"weight": 26,
		"color": Color(0.96, 0.66, 0.24),
		"accent": Color(0.88, 0.22, 0.18),
		"desc": "+2 Rat Friends",
	},
	{
		"id": "roquefort",
		"name": "Alchemical Moldy Brie",
		"rats_gain": 2,
		"variant": "plague",
		"weight": 12,
		"color": Color(0.45, 0.96, 0.56),
		"accent": Color(0.20, 0.65, 0.34),
		"desc": "+2 Plague Rats (Adds Venom Cards!)",
	},
	{
		"id": "chili",
		"name": "Dragon Chili Pepper",
		"rats_gain": 2,
		"variant": "fury",
		"weight": 11,
		"color": Color(1.0, 0.30, 0.18),
		"accent": Color(1.0, 0.72, 0.18),
		"desc": "+2 Fury Rats + Speed Frenzy (Adds Fury Cards!)",
	},
	{
		"id": "grapes",
		"name": "Mystic Wine Grapes",
		"rats_gain": 3,
		"variant": "oracle",
		"weight": 9,
		"color": Color(0.76, 0.38, 1.0),
		"accent": Color(0.38, 0.90, 1.0),
		"desc": "+3 Oracle Rats (Adds Draw & Energy Cards!)",
	},
	{
		"id": "golden_wheel",
		"name": "Royal Golden Cheese",
		"rats_gain": 4,
		"variant": "crown",
		"weight": 6,
		"color": Color(1.0, 0.92, 0.32),
		"accent": Color(1.0, 1.0, 0.85),
		"desc": "+4 Crown Rats (Adds Divine Shield/Heal Cards!)",
	},
]

# 4 Escalating Levels & Side-View Roguelike Bosses!
const LEVELS := [
	{
		"index": 0,
		"name": "Stage I: The Cellar Underworld",
		"boss_id": "moustrap",
		"boss_name": "BARON VON MOUSTRAP",
		"boss_title": "Clockwork Spring Tyrant",
		"boss_quote": "\"One little snap and your miserable vermin parade ends!\"",
		"min_swarm": 10,
		"boss_hp": 68,
		"trap_count": 4,
		"patrol_count": 1,
		"col_dark": Color(0.08, 0.06, 0.10),
		"col_mid": Color(0.16, 0.12, 0.18),
		"col_glow": Color(1.0, 0.72, 0.24),
		"boss_color": Color(0.78, 0.56, 0.30),
		"intents": [
			{"type": "attack", "val": 9, "label": "SPRING SLAM"},
			{"type": "block_atk", "val": 7, "block": 8, "label": "IRON BAIT"},
			{"type": "multi", "val": 4, "hits": 3, "label": "COIL BARRAGE"},
			{"type": "heavy", "val": 14, "label": "GUILLOTINE SNAP"},
		],
	},
	{
		"index": 1,
		"name": "Stage II: Royal Banquet Kitchen",
		"boss_id": "chef",
		"boss_name": "CHEF CLEAVER",
		"boss_title": "Grand Butcher of the Hearth",
		"boss_quote": "\"Rats in MY kitchen?! Tonight's special is Roasted Swarm Soup!\"",
		"min_swarm": 18,
		"boss_hp": 115,
		"trap_count": 5,
		"patrol_count": 2,
		"col_dark": Color(0.11, 0.05, 0.06),
		"col_mid": Color(0.22, 0.10, 0.10),
		"col_glow": Color(1.0, 0.48, 0.18),
		"boss_color": Color(0.95, 0.92, 0.88),
		"intents": [
			{"type": "attack", "val": 13, "label": "CLEAVER CHOP"},
			{"type": "multi", "val": 5, "hits": 3, "label": "BOILING BROTH"},
			{"type": "block_buff", "block": 14, "fury": 2, "label": "CAST-IRON WOK"},
			{"type": "heavy", "val": 19, "label": "FLAMBE CRUSH"},
		],
	},
	{
		"index": 2,
		"name": "Stage III: Cathedral Catacombs",
		"boss_id": "felinus",
		"boss_name": "ARCHBISHOP FELINUS IX",
		"boss_title": "Sacred Inquisitor of Claws",
		"boss_quote": "\"Heresy! No mere rodent pack shall profane the Sanctum!\"",
		"min_swarm": 28,
		"boss_hp": 168,
		"trap_count": 6,
		"patrol_count": 3,
		"col_dark": Color(0.06, 0.04, 0.13),
		"col_mid": Color(0.16, 0.08, 0.24),
		"col_glow": Color(0.74, 0.34, 1.0),
		"boss_color": Color(0.72, 0.44, 0.96),
		"intents": [
			{"type": "multi", "val": 6, "hits": 3, "label": "TRIPLE CLAW"},
			{"type": "block_atk", "val": 12, "block": 16, "label": "HOLY WARD"},
			{"type": "debuff_atk", "val": 14, "weak": 2, "label": "TERRIFYING HISS"},
			{"type": "heavy", "val": 24, "label": "POUNCE OF PURITY"},
		],
	},
	{
		"index": 3,
		"name": "Stage IV: The Celestial Pantry",
		"boss_id": "demiurge",
		"boss_name": "THE GRAND DEMIURGE",
		"boss_title": "Seraph of Immaculate Order",
		"boss_quote": "\"BEHOLD ETERNAL ORDER! YOUR CHAOS WILL BE UNMADE!\"",
		"min_swarm": 42,
		"boss_hp": 245,
		"trap_count": 7,
		"patrol_count": 4,
		"col_dark": Color(0.09, 0.07, 0.04),
		"col_mid": Color(0.22, 0.16, 0.08),
		"col_glow": Color(1.0, 0.90, 0.34),
		"boss_color": Color(1.0, 0.88, 0.36),
		"intents": [
			{"type": "multi", "val": 7, "hits": 4, "label": "SERAPH FEATHERS"},
			{"type": "block_buff", "block": 22, "fury": 3, "label": "HALO FORTRESS"},
			{"type": "debuff_atk", "val": 18, "weak": 2, "label": "DECREE OF SILENCE"},
			{"type": "heavy", "val": 32, "label": "CELESTIAL JUDGMENT"},
		],
	},
]

# Full Card Catalog — Cards unlocked & scaled dynamically by SWARM SIZE and FOOD DIET!
const CARD_DB := {
	# --- TIER 1 (STARTER SWARM: 1+) ---
	"nibble": {
		"id": "nibble", "name": "Gnawing Bite", "type": "attack", "cost": 1, "tier": 1,
		"dmg": 6, "swarm_scale": 0.12, "color": Color(0.92, 0.36, 0.30),
		"desc": "Deal {DMG} damage. Reliable swarm nibble.",
	},
	"huddle": {
		"id": "huddle", "name": "Huddle Pile", "type": "skill", "cost": 1, "tier": 1,
		"block": 6, "swarm_scale": 0.14, "color": Color(0.32, 0.72, 0.98),
		"desc": "Gain {BLK} Block as rats pack tightly together.",
	},
	"tail_whip": {
		"id": "tail_whip", "name": "Tail Lash", "type": "attack", "cost": 1, "tier": 1,
		"dmg": 5, "vuln": 2, "swarm_scale": 0.08, "color": Color(0.98, 0.56, 0.24),
		"desc": "Deal {DMG} damage and apply 2 Vulnerable (+50% dmg taken).",
	},
	"squeak_rally": {
		"id": "squeak_rally", "name": "Squeak Rally", "type": "skill", "cost": 0, "tier": 1,
		"draw": 1, "energy": 1, "color": Color(0.45, 0.96, 0.78),
		"desc": "Gain +1 Energy and Draw 1 card.",
	},

	# --- TIER 2 (PACK: 14+ RATS) ---
	"swarm_surge": {
		"id": "swarm_surge", "name": "Swarm Surge", "type": "attack", "cost": 2, "tier": 2,
		"dmg": 6, "swarm_scale": 0.55, "color": Color(1.0, 0.34, 0.24),
		"desc": "Wave of teeth! Deal {DMG} damage (scales strongly with Swarm Size!).",
	},
	"rat_wall": {
		"id": "rat_wall", "name": "Living Rat Wall", "type": "skill", "cost": 2, "tier": 2,
		"block": 8, "swarm_scale": 0.45, "color": Color(0.28, 0.80, 1.0),
		"desc": "Gain {BLK} Block (scales with Swarm Size!).",
	},
	"pack_frenzy": {
		"id": "pack_frenzy", "name": "Pack Frenzy", "type": "attack", "cost": 1, "tier": 2,
		"dmg": 3, "hits": 3, "swarm_scale": 0.06, "color": Color(1.0, 0.48, 0.18),
		"desc": "Deal {DMG} damage 3 times. Loves Fury!",
	},

	# --- TIER 3 (RAT KING PHALANX: 24+ RATS) ---
	"rat_king_knot": {
		"id": "rat_king_knot", "name": "Rat King Knot", "type": "power", "cost": 2, "tier": 3,
		"block": 10, "thorns": 4, "swarm_scale": 0.25, "color": Color(0.76, 0.44, 1.0),
		"desc": "Gain {BLK} Block and +4 Thorns (Boss takes 4 dmg whenever it hits you!).",
	},
	"tidal_squeak": {
		"id": "tidal_squeak", "name": "Tidal Squeak", "type": "attack", "cost": 1, "tier": 3,
		"dmg": 9, "draw": 2, "swarm_scale": 0.24, "color": Color(0.36, 0.94, 1.0),
		"desc": "Deal {DMG} damage and Draw 2 cards.",
	},
	"ravenous_stampede": {
		"id": "ravenous_stampede", "name": "Ravenous Stampede", "type": "attack", "cost": 2, "tier": 3,
		"dmg": 4, "hits": 4, "swarm_scale": 0.12, "color": Color(1.0, 0.28, 0.36),
		"desc": "Unleash the horde! Deal {DMG} damage 4 times!",
	},

	# --- TIER 4 (APOTHEOSIS LEGION: 38+ RATS) ---
	"ascendant_whisker": {
		"id": "ascendant_whisker", "name": "Ascendant Whisker", "type": "power", "cost": 1, "tier": 4,
		"fury": 4, "draw": 2, "color": Color(1.0, 0.84, 0.24),
		"desc": "Gain +4 Fury (all attacks deal +4 dmg) and Draw 2 cards!",
	},
	"rat_apotheosis": {
		"id": "rat_apotheosis", "name": "RAT APOTHEOSIS", "type": "attack", "cost": 2, "tier": 4,
		"dmg": 12, "block": 12, "heal": 8, "swarm_scale": 0.90, "color": Color(1.0, 0.92, 0.30),
		"desc": "GOLDEN ASCENSION! Deal {DMG} damage (huge Swarm scaling!), gain {BLK} Block & Heal 8 HP!",
	},

	# --- FOOD-DIET SPECIALTY CARDS (INJECTED BY SPECIALTY RATS YOU RECRUITED!) ---
	"blighted_cheese": {
		"id": "blighted_cheese", "name": "Blighted Roquefort", "type": "skill", "cost": 1, "tier": 0,
		"poison": 7, "dmg": 4, "swarm_scale": 0.08, "color": Color(0.38, 0.96, 0.50),
		"desc": "Plague Rat Card: Deal {DMG} dmg & inflict 7 Venom (deals dmg every turn!).",
	},
	"chili_stampede": {
		"id": "chili_stampede", "name": "Dragon Chili Fury", "type": "attack", "cost": 1, "tier": 0,
		"dmg": 5, "hits": 2, "fury": 2, "swarm_scale": 0.10, "color": Color(1.0, 0.36, 0.14),
		"desc": "Fury Rat Card: Deal {DMG} dmg twice & gain +2 permanent Fury!",
	},
	"oracle_squeak": {
		"id": "oracle_squeak", "name": "Oracle Wine Vision", "type": "skill", "cost": 0, "tier": 0,
		"draw": 2, "energy": 1, "block": 4, "swarm_scale": 0.10, "color": Color(0.80, 0.42, 1.0),
		"desc": "Oracle Rat Card: 0-Cost! Gain +1 Energy, {BLK} Block & Draw 2 cards!",
	},
	"gilded_carapace": {
		"id": "gilded_carapace", "name": "Gilded Cheese Halo", "type": "skill", "cost": 1, "tier": 0,
		"block": 11, "heal": 7, "swarm_scale": 0.30, "color": Color(1.0, 0.90, 0.32),
		"desc": "Crown Rat Card: Gain {BLK} Block and Heal 7 Swarm HP!",
	},
}

# 6 Permanent Roguelike Relics drafted after defeating each Boss!
const RELICS := [
	{
		"id": "crown_cheddar",
		"name": "Crown of Eternal Cheddar",
		"desc": "+1 Max Energy every turn in Boss Card Battles!",
		"color": Color(1.0, 0.88, 0.26),
	},
	{
		"id": "pied_flute",
		"name": "Pied Piper's Flute",
		"desc": "Every food eaten during foraging recruits +1 EXTRA Rat Friend!",
		"color": Color(0.42, 0.96, 0.86),
	},
	{
		"id": "blessed_whiskers",
		"name": "Blessed Whiskers",
		"desc": "Start every Boss Battle with +12 Block and +3 Fury!",
		"color": Color(1.0, 0.56, 0.24),
	},
	{
		"id": "golden_tail",
		"name": "Golden Tail Knot",
		"desc": "Draw +1 extra card at the start of every Boss Battle turn!",
		"color": Color(0.84, 0.46, 1.0),
	},
	{
		"id": "feast_belly",
		"name": "Bottomless Rat Belly",
		"desc": "+25% Swarm Movement Speed & +22 Max Swarm HP in Boss Battles!",
		"color": Color(0.38, 1.0, 0.56),
	},
	{
		"id": "venom_fangs",
		"name": "Plague-Lord Fangs",
		"desc": "Start every Boss Battle inflicting 6 Venom on the Boss + gain +3 Thorns!",
		"color": Color(0.45, 0.98, 0.42),
	},
]

# Active Run State
var current_level: int = 0
var swarm_size: int = 1
var diet_counts: Dictionary = {
	"plague": 0,
	"fury": 0,
	"oracle": 0,
	"crown": 0,
}
var owned_relics: Array[String] = []
var total_foods_eaten: int = 0
var bosses_defeated: int = 0
var best_swarm: int = 1


func start_new_run() -> void:
	current_level = 0
	swarm_size = 1
	diet_counts = {"plague": 0, "fury": 0, "oracle": 0, "crown": 0}
	owned_relics.clear()
	total_foods_eaten = 0
	bosses_defeated = 0
	run_changed.emit()


func advance_to_next_level() -> void:
	current_level += 1
	# Keep half your glorious veteran swarm as your vanguard into the next arena (min 4 rats!)
	swarm_size = maxi(4, int(round(float(swarm_size) * 0.55)))
	run_changed.emit()


func get_level(idx: int = -1) -> Dictionary:
	var i: int = current_level if idx < 0 else idx
	return LEVELS[clampi(i, 0, LEVELS.size() - 1)]


func has_relic(rid: String) -> bool:
	return owned_relics.has(rid)


func add_relic(rid: String) -> void:
	if not owned_relics.has(rid):
		owned_relics.append(rid)
		run_changed.emit()


func get_relic(rid: String) -> Dictionary:
	for r in RELICS:
		if str(r["id"]) == rid:
			return r
	return RELICS[0]


func get_draft_relics(count: int = 3) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for r in RELICS:
		if not has_relic(str(r["id"])):
			pool.append(r)
	pool.shuffle()
	var out: Array[Dictionary] = []
	for i in range(mini(count, pool.size())):
		out.append(pool[i])
	return out


func record_food_eaten(food: Dictionary) -> int:
	var gain: int = int(food.get("rats_gain", 1))
	if has_relic("pied_flute"):
		gain += 1
	swarm_size += gain
	total_foods_eaten += 1
	if swarm_size > best_swarm:
		best_swarm = swarm_size
	var variant: String = str(food.get("variant", "normal"))
	if diet_counts.has(variant):
		diet_counts[variant] = int(diet_counts[variant]) + 1
	run_changed.emit()
	return gain


func lose_rats(amount: int) -> void:
	swarm_size = maxi(1, swarm_size - amount)
	run_changed.emit()


func get_swarm_tier(sz: int = -1) -> Dictionary:
	var n: int = swarm_size if sz < 0 else sz
	if n >= 38:
		return {"tier": 4, "title": "TIER IV: APOTHEOSIS LEGION", "color": Color(1.0, 0.90, 0.28)}
	elif n >= 24:
		return {"tier": 3, "title": "TIER III: RAT KING PHALANX", "color": Color(0.84, 0.46, 1.0)}
	elif n >= 14:
		return {"tier": 2, "title": "TIER II: SKITTERING PACK", "color": Color(0.36, 0.94, 1.0)}
	return {"tier": 1, "title": "TIER I: CELLAR BAND", "color": Color(0.95, 0.72, 0.36)}


## Your Swarm Size DIRECTLY determines your Max HP in the Boss Card Battle!
func compute_boss_max_hp(sz: int = -1) -> int:
	var n: int = swarm_size if sz < 0 else sz
	var hp: int = 16 + n * 3
	if has_relic("feast_belly"):
		hp += 22
	return hp


func compute_base_energy(sz: int = -1) -> int:
	var n: int = swarm_size if sz < 0 else sz
	var e: int = 3
	if n >= 32:
		e += 1 # Huge swarm grants +1 bonus Energy!
	if has_relic("crown_cheddar"):
		e += 1
	return e


## Builds your complete Roguelike Card Deck dynamically from your Swarm Size + Foods Consumed!
func build_swarm_deck(sz: int = -1) -> Array[Dictionary]:
	var n: int = swarm_size if sz < 0 else sz
	var tier_info := get_swarm_tier(n)
	var tier: int = int(tier_info["tier"])
	var deck: Array[Dictionary] = []

	# Core foundation (scaled cleanly so deck stays lean & punchy!)
	var nibble_cnt: int = 3 if tier <= 2 else 2
	var huddle_cnt: int = 3 if tier <= 2 else 2
	for _i in range(nibble_cnt):
		deck.append(CARD_DB["nibble"].duplicate(true))
	for _i in range(huddle_cnt):
		deck.append(CARD_DB["huddle"].duplicate(true))
	deck.append(CARD_DB["tail_whip"].duplicate(true))
	deck.append(CARD_DB["squeak_rally"].duplicate(true))

	# Tier 2 Pack Cards (14+ Rats)
	if tier >= 2:
		deck.append(CARD_DB["swarm_surge"].duplicate(true))
		deck.append(CARD_DB["rat_wall"].duplicate(true))
		deck.append(CARD_DB["pack_frenzy"].duplicate(true))

	# Tier 3 Rat King Phalanx Cards (24+ Rats)
	if tier >= 3:
		deck.append(CARD_DB["rat_king_knot"].duplicate(true))
		deck.append(CARD_DB["tidal_squeak"].duplicate(true))
		deck.append(CARD_DB["ravenous_stampede"].duplicate(true))

	# Tier 4 APOTHEOSIS LEGION Cards (38+ Rats!)
	if tier >= 4:
		deck.append(CARD_DB["ascendant_whisker"].duplicate(true))
		deck.append(CARD_DB["rat_apotheosis"].duplicate(true))
		if n >= 52:
			deck.append(CARD_DB["rat_apotheosis"].duplicate(true))

	# Food-Diet Specialty Cards (up to 2 copies each based on specialty foods eaten!)
	var spec_map := {
		"plague": "blighted_cheese",
		"fury": "chili_stampede",
		"oracle": "oracle_squeak",
		"crown": "gilded_carapace",
	}
	for variant in spec_map.keys():
		var eaten: int = int(diet_counts.get(variant, 0))
		var copies: int = mini(2, int(ceil(float(eaten) / 2.0))) if eaten > 0 else 0
		for _c in range(copies):
			deck.append(CARD_DB[spec_map[variant]].duplicate(true))

	return deck


func eval_card_dmg(card: Dictionary, fury: int = 0, swarm_n: int = -1) -> int:
	var n: int = swarm_size if swarm_n < 0 else swarm_n
	var base: float = float(card.get("dmg", 0))
	if base <= 0.0:
		return 0
	var scaled: float = base + float(n) * float(card.get("swarm_scale", 0.0)) + float(fury)
	return maxi(1, int(round(scaled)))


func eval_card_block(card: Dictionary, swarm_n: int = -1) -> int:
	var n: int = swarm_size if swarm_n < 0 else swarm_n
	var base: float = float(card.get("block", 0))
	if base <= 0.0:
		return 0
	var scaled: float = base + float(n) * float(card.get("swarm_scale", 0.0))
	return maxi(1, int(round(scaled)))


func format_card_desc(card: Dictionary, fury: int = 0, swarm_n: int = -1) -> String:
	var txt: String = str(card.get("desc", ""))
	txt = txt.replace("{DMG}", str(eval_card_dmg(card, fury, swarm_n)))
	txt = txt.replace("{BLK}", str(eval_card_block(card, swarm_n)))
	return txt
