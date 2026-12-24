class_name RpgData
extends RefCounted
## Master RPG Chess class definitions, XP curve, abilities, hero rosters, and match modes
## for Crownfall RPG Chess.

const SIDE_WHITE := 0  # Ivory Order (moves up: y goes 7 -> 0)
const SIDE_BLACK := 1  # Obsidian Court (moves down: y goes 0 -> 7)

const TYPE_PAWN := "pawn"
const TYPE_KNIGHT := "knight"
const TYPE_BISHOP := "bishop"
const TYPE_ROOK := "rook"
const TYPE_QUEEN := "queen"
const TYPE_KING := "king"

const MAX_LEVEL := 5
const XP_THRESHOLDS: Array[int] = [0, 0, 40, 90, 160, 250]
const LEVEL_TITLES: Array[String] = ["", "Initiate", "Veteran", "Champion", "Warlord", "Paragon"]

const CAPTURE_XP: Dictionary = {
	TYPE_PAWN: 35,
	TYPE_KNIGHT: 60,
	TYPE_BISHOP: 60,
	TYPE_ROOK: 85,
	TYPE_QUEEN: 120,
	TYPE_KING: 200,
}

const CLASSES: Dictionary = {
	TYPE_PAWN: {
		"name": "Vanguard Pawn",
		"short": "Pawn",
		"value": 100,
		"color": Color("#63E098"),
		"ability_name": "Vanguard Bash",
		"base_cd": 3,
		"lv3_cd": 2,
		"passive_name": "Relentless March",
		"passive_desc": "+35% XP from captures & promotions. At Lv 3+, may step 1 tile sideways into an empty square to flank.",
		"ability_desc": "Smash an enemy directly in front (1 tile forward — where Pawns normally cannot capture) to capture or break Shield.",
		"lv3_desc": "Lv 3 Upgrade: Also grants this Pawn a 1-Hit Iron Shield after bashing (CD 2t).",
	},
	TYPE_KNIGHT: {
		"name": "Tempest Knight",
		"short": "Knight",
		"value": 320,
		"color": Color("#5EE8FA"),
		"ability_name": "Thunder Trample",
		"base_cd": 3,
		"lv3_cd": 2,
		"passive_name": "Shockwave Steed",
		"passive_desc": "Earns +15 Bonus XP per stunned foe. At Lv 3+, normal captures grant +15 extra XP.",
		"ability_desc": "Leap to any Knight L-square (empty or enemy) and STUN all orthogonally adjacent enemy pieces (non-King) for 1 turn.",
		"lv3_desc": "Lv 3 Upgrade: Also shatters enemy Shields on adjacent landing tiles (CD 2t).",
	},
	TYPE_BISHOP: {
		"name": "Arcanist Bishop",
		"short": "Bishop",
		"value": 335,
		"color": Color("#FFD65E"),
		"ability_name": "Divine Mend & Smite",
		"base_cd": 3,
		"lv3_cd": 2,
		"passive_name": "Sacred Insight",
		"passive_desc": "Gains +20 XP when shielding allies and +15 XP when smiting or stunning enemies from afar.",
		"ability_desc": "Cast along a clear diagonal (range 3): Shield an Ally (1-Hit Ward), OR Smite an Enemy (non-King) — destroys foes of Level <= Bishop, else Stuns them!",
		"lv3_desc": "Lv 3 Upgrade: Cast range expands to 5 tiles & reduces cooldown to 2 turns.",
	},
	TYPE_ROOK: {
		"name": "Ironclad Rook",
		"short": "Rook",
		"value": 510,
		"color": Color("#FF9B4D"),
		"ability_name": "Catapult Siege",
		"base_cd": 4,
		"lv3_cd": 3,
		"passive_name": "Living Bastion",
		"passive_desc": "Gains a 1-Hit Iron Shield upon reaching Lv 2 and refreshes it on every subsequent Level Up.",
		"ability_desc": "Fire along a rank/file (range 4, arcing over up to 1 blocker): destroys enemy Pawn/Knight/Bishop or shatters Shield & Stuns higher foes for 2 turns.",
		"lv3_desc": "Lv 3 Upgrade: Unlimited line range, PLUS target any aligned Ally (non-King) to Fortress Swap & Shield them!",
	},
	TYPE_QUEEN: {
		"name": "Sovereign Queen",
		"short": "Queen",
		"value": 920,
		"color": Color("#DE73FF"),
		"ability_name": "Astral Blink",
		"base_cd": 4,
		"lv3_cd": 3,
		"passive_name": "Imperial Aura",
		"passive_desc": "Allies within 1 tile of the Queen earn +25% bonus XP on all actions and captures.",
		"ability_desc": "Teleport to any empty square within 2 tiles (ignoring blockers) and release a Violet Nova that breaks Shields & Stuns adjacent non-King foes!",
		"lv3_desc": "Lv 3 Upgrade: Teleport range expands to 3 tiles (CD 3t).",
	},
	TYPE_KING: {
		"name": "Crowned Monarch",
		"short": "King",
		"value": 20000,
		"color": Color("#FFE066"),
		"ability_name": "Royal Rally",
		"base_cd": 4,
		"lv3_cd": 3,
		"passive_name": "Crown's Inspiration",
		"passive_desc": "Whenever the King levels up, ALL living allied pieces receive +20 bonus XP.",
		"ability_desc": "Sound the Golden Warhorn (targets King): resets Ability Cooldowns, cleanses Stun, and grants +15 XP to all allies within 2 tiles (and +15 XP to King).",
		"lv3_desc": "Lv 3 Upgrade: Royal Rally reaches the ENTIRE battlefield (CD 3t).",
	},
}

const WHITE_PAWN_NAMES: Array[String] = [
	"Aldric", "Bram", "Cedric", "Dorian", "Ewan", "Faelan", "Garrick", "Hal"
]
const BLACK_PAWN_NAMES: Array[String] = [
	"Ash", "Bane", "Corvus", "Dread", "Erebus", "Fang", "Grim", "Hex"
]

const MATCH_MODES: Array[Dictionary] = [
	{
		"id": "skirmish_apprentice",
		"name": "Skirmish — Apprentice AI",
		"desc": "Classic RPG Chess starting at Level 1 against a forgiving tactical AI. Great for learning piece abilities.",
		"vs_ai": true,
		"ai_depth": 1,
		"ai_ability_chance": 0.45,
		"white_start_lv": 1,
		"black_start_lv": 1,
		"xp_mult": 1.0,
		"boss_shields": false,
		"accent": Color("#63E098"),
	},
	{
		"id": "skirmish_tactician",
		"name": "Skirmish — Tactician AI",
		"desc": "Balanced RPG Chess against a sharp AI that protects leveled champions and casts class abilities.",
		"vs_ai": true,
		"ai_depth": 2,
		"ai_ability_chance": 0.78,
		"white_start_lv": 1,
		"black_start_lv": 1,
		"xp_mult": 1.0,
		"boss_shields": false,
		"accent": Color("#5EE8FA"),
	},
	{
		"id": "skirmish_grandmaster",
		"name": "Skirmish — Grandmaster AI",
		"desc": "Full-strength RPG Chess AI with deep tactical lookahead, shield combos, and relentless hero hunting.",
		"vs_ai": true,
		"ai_depth": 3,
		"ai_ability_chance": 0.95,
		"white_start_lv": 1,
		"black_start_lv": 1,
		"xp_mult": 1.15,
		"boss_shields": false,
		"accent": Color("#FFD65E"),
	},
	{
		"id": "blitz_champions",
		"name": "Champion Blitz (Start Lv.3)",
		"desc": "Every hero on both sides begins at Level 3 with upgraded Tier-2 abilities unlocked on Turn 1!",
		"vs_ai": true,
		"ai_depth": 2,
		"ai_ability_chance": 0.85,
		"white_start_lv": 3,
		"black_start_lv": 3,
		"xp_mult": 1.35,
		"boss_shields": false,
		"accent": Color("#DE73FF"),
	},
	{
		"id": "obsidian_boss",
		"name": "Boss Trial — Obsidian Overlord",
		"desc": "Challenge the Obsidian Court! Enemy Queen, Rooks & Bishops start at Lv.3 with Shields; you earn +60% XP.",
		"vs_ai": true,
		"ai_depth": 2,
		"ai_ability_chance": 0.92,
		"white_start_lv": 1,
		"black_start_lv": 3,
		"xp_mult": 1.60,
		"boss_shields": true,
		"accent": Color("#FF5C77"),
	},
	{
		"id": "local_pvp",
		"name": "Local 2-Player (Pass & Play)",
		"desc": "Ivory Order vs. Obsidian Court hotseat duel on one display with full RPG leveling & abilities.",
		"vs_ai": false,
		"ai_depth": 0,
		"ai_ability_chance": 0.0,
		"white_start_lv": 1,
		"black_start_lv": 1,
		"xp_mult": 1.0,
		"boss_shields": false,
		"accent": Color("#FF9B4D"),
	},
]


static func get_mode(mode_id: String) -> Dictionary:
	for m in MATCH_MODES:
		if String(m["id"]) == mode_id:
			return m
	return MATCH_MODES[1]


static func get_class_def(ptype: String) -> Dictionary:
	return CLASSES.get(ptype, CLASSES[TYPE_PAWN])


static func level_for_xp(xp: int) -> int:
	var lv: int = 1
	for i in range(2, MAX_LEVEL + 1):
		if xp >= XP_THRESHOLDS[i]:
			lv = i
		else:
			break
	return lv


static func xp_progress(xp: int) -> Dictionary:
	var lv: int = level_for_xp(xp)
	if lv >= MAX_LEVEL:
		return {"level": MAX_LEVEL, "cur": 1, "need": 1, "ratio": 1.0, "maxed": true}
	var floor_xp: int = XP_THRESHOLDS[lv]
	var next_xp: int = XP_THRESHOLDS[lv + 1]
	var span: int = maxi(1, next_xp - floor_xp)
	var cur: int = maxi(0, xp - floor_xp)
	return {
		"level": lv,
		"cur": cur,
		"need": span,
		"ratio": clampf(float(cur) / float(span), 0.0, 1.0),
		"maxed": false,
	}


static func get_ability_cooldown(ptype: String, level: int) -> int:
	var cdef: Dictionary = get_class_def(ptype)
	var cd: int = int(cdef["lv3_cd"]) if level >= 3 else int(cdef["base_cd"])
	if level >= 4:
		cd = maxi(1, cd - 1)
	return cd


static func get_hero_name(side: int, ptype: String, file_idx: int) -> String:
	var is_w: bool = (side == SIDE_WHITE)
	match ptype:
		TYPE_PAWN:
			var arr := WHITE_PAWN_NAMES if is_w else BLACK_PAWN_NAMES
			return arr[clampi(file_idx, 0, arr.size() - 1)]
		TYPE_KNIGHT:
			if is_w:
				return "Sir Vance" if file_idx < 4 else "Lady Rowan"
			return "Vex" if file_idx < 4 else "Nyx"
		TYPE_BISHOP:
			if is_w:
				return "Isolde" if file_idx < 4 else "Thaddeus"
			return "Malice" if file_idx < 4 else "Vespera"
		TYPE_ROOK:
			if is_w:
				return "Bastion" if file_idx < 4 else "Aegis"
			return "Ironmaw" if file_idx < 4 else "Dreadfort"
		TYPE_QUEEN:
			return "Queen Lyra" if is_w else "Empress Morwen"
		TYPE_KING:
			return "King Aurelius" if is_w else "Lord Malakor"
	return "Champion"


static func square_name(pos: Vector2i) -> String:
	var files := "abcdefgh"
	if pos.x < 0 or pos.x > 7 or pos.y < 0 or pos.y > 7:
		return "??"
	return "%s%d" % [files[pos.x], 8 - pos.y]


static func side_name(side: int) -> String:
	return "Ivory Order" if side == SIDE_WHITE else "Obsidian Court"
