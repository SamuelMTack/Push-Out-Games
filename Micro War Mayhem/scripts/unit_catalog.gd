class_name UnitCatalog
extends RefCounted
## Definitions for all 5 asymmetric soldier classes, biomes, and building templates.

const TYPE_RIFLEMAN := &"rifleman"
const TYPE_MG := &"mg_gunner"
const TYPE_GRENADIER := &"grenadier"
const TYPE_SNIPER := &"sniper"
const TYPE_MEDIC := &"medic"

const UNIT_ORDER: Array[StringName] = [
	TYPE_RIFLEMAN,
	TYPE_MG,
	TYPE_GRENADIER,
	TYPE_SNIPER,
	TYPE_MEDIC,
]

const UNITS: Dictionary = {
	TYPE_RIFLEMAN: {
		"id": TYPE_RIFLEMAN,
		"hotkey": "1",
		"name": "RIFLEMAN",
		"short": "RFL",
		"tag": "CHEAP • SLOW",
		"desc": "Cheap frontline trooper. Slow, inaccurate bolt-action fire — shines in numbers, cover & flag captures.",
		"cost": 45,
		"max_hp": 76.0,
		"speed": 94.0,
		"radius": 9.5,
		"range": 175.0,
		"cooldown": 1.38,
		"damage": 17.0,
		"spread": 0.22,
		"proj_speed": 430.0,
		"needs_setup": false,
		"setup_time": 0.0,
		"cone_half_rad": PI,
		"suppress_hit": 3.5,
		"is_explosive": false,
		"blast_radius": 0.0,
		"building_mult": 0.85,
		"pierce_cover": 0.0,
		"heal_rate": 0.0,
		"heal_radius": 0.0,
		"accent": Color("#8BC9FF"),
	},
	TYPE_MG: {
		"id": TYPE_MG,
		"hotkey": "2",
		"name": "MG TEAM",
		"short": "HMG",
		"tag": "DEPLOY • PIN",
		"desc": "Must stop & deploy tripod to shoot! Unleashes rapid tracer bursts in a 72° cone that suppress enemies.",
		"cost": 105,
		"max_hp": 96.0,
		"speed": 64.0,
		"radius": 11.0,
		"range": 255.0,
		"cooldown": 0.14,
		"damage": 6.5,
		"spread": 0.085,
		"proj_speed": 520.0,
		"needs_setup": true,
		"setup_time": 1.05,
		"cone_half_rad": 0.64,
		"suppress_hit": 16.5,
		"is_explosive": false,
		"blast_radius": 0.0,
		"building_mult": 0.70,
		"pierce_cover": 0.0,
		"heal_rate": 0.0,
		"heal_radius": 0.0,
		"accent": Color("#FFD24C"),
	},
	TYPE_GRENADIER: {
		"id": TYPE_GRENADIER,
		"hotkey": "3",
		"name": "GRENADIER",
		"short": "GRN",
		"tag": "AOE BLAST",
		"desc": "Lobs arcing AOE frag grenades that ignore cover, wreck stationary MGs, and breach occupied buildings!",
		"cost": 95,
		"max_hp": 86.0,
		"speed": 82.0,
		"radius": 10.0,
		"range": 212.0,
		"cooldown": 2.40,
		"damage": 45.0,
		"spread": 0.09,
		"proj_speed": 215.0,
		"needs_setup": false,
		"setup_time": 0.0,
		"cone_half_rad": PI,
		"suppress_hit": 18.0,
		"is_explosive": true,
		"blast_radius": 62.0,
		"building_mult": 2.35,
		"pierce_cover": 1.0,
		"heal_rate": 0.0,
		"heal_radius": 0.0,
		"accent": Color("#FF7940"),
	},
	TYPE_SNIPER: {
		"id": TYPE_SNIPER,
		"hotkey": "4",
		"name": "SNIPER",
		"short": "SNP",
		"tag": "LONG RANGE",
		"desc": "Pinpoint long-range marksman. Pierces light cover and picks off deployed MG gunners from afar.",
		"cost": 125,
		"max_hp": 58.0,
		"speed": 88.0,
		"radius": 9.0,
		"range": 318.0,
		"cooldown": 2.55,
		"damage": 56.0,
		"spread": 0.012,
		"proj_speed": 740.0,
		"needs_setup": false,
		"setup_time": 0.0,
		"cone_half_rad": PI,
		"suppress_hit": 12.0,
		"is_explosive": false,
		"blast_radius": 0.0,
		"building_mult": 0.65,
		"pierce_cover": 0.55,
		"heal_rate": 0.0,
		"heal_radius": 0.0,
		"accent": Color("#C28BFF"),
	},
	TYPE_MEDIC: {
		"id": TYPE_MEDIC,
		"hotkey": "5",
		"name": "MEDIC",
		"short": "MED",
		"tag": "HEAL AURA",
		"desc": "Light SMG trooper who automatically heals nearby friendly soldiers and patches damaged garrisons.",
		"cost": 80,
		"max_hp": 84.0,
		"speed": 92.0,
		"radius": 9.5,
		"range": 135.0,
		"cooldown": 0.56,
		"damage": 8.5,
		"spread": 0.14,
		"proj_speed": 420.0,
		"needs_setup": false,
		"setup_time": 0.0,
		"cone_half_rad": PI,
		"suppress_hit": 3.0,
		"is_explosive": false,
		"blast_radius": 0.0,
		"building_mult": 0.60,
		"pierce_cover": 0.0,
		"heal_rate": 9.5,
		"heal_radius": 84.0,
		"accent": Color("#42F0B5"),
	},
}

const BIOMES: Array[Dictionary] = [
	{
		"id": &"normandy",
		"name": "NORMANDY BOCAGE",
		"base_a": Vector3(0.25, 0.32, 0.19),
		"base_b": Vector3(0.18, 0.24, 0.14),
		"dirt": Vector3(0.32, 0.26, 0.18),
		"road": Color("#635746"),
		"rock_base": Color("#4A5054"),
		"rock_hi": Color("#767E82"),
		"roof": Color("#8A4435"),
		"wall": Color("#BEB49E"),
	},
	{
		"id": &"crossroads",
		"name": "ASHEN CROSSROADS",
		"base_a": Vector3(0.23, 0.24, 0.22),
		"base_b": Vector3(0.16, 0.17, 0.16),
		"dirt": Vector3(0.26, 0.22, 0.19),
		"road": Color("#4A4947"),
		"rock_base": Color("#3C4045"),
		"rock_hi": Color("#656B73"),
		"roof": Color("#5B636E"),
		"wall": Color("#9A958C"),
	},
	{
		"id": &"canyon",
		"name": "SCORCHED CANYON",
		"base_a": Vector3(0.42, 0.33, 0.21),
		"base_b": Vector3(0.32, 0.24, 0.15),
		"dirt": Vector3(0.48, 0.37, 0.23),
		"road": Color("#806544"),
		"rock_base": Color("#6E4832"),
		"rock_hi": Color("#A36E4C"),
		"roof": Color("#9B5E3A"),
		"wall": Color("#D4BE9B"),
	},
]


static func get_unit(unit_type: StringName) -> Dictionary:
	return UNITS.get(unit_type, UNITS[TYPE_RIFLEMAN])


static func get_effective_stats(unit_type: StringName, team: int) -> Dictionary:
	var base: Dictionary = get_unit(unit_type).duplicate(true)
	if team != 0:
		return base

	# Apply persistent Allied Commander Doctrine upgrades!
	var hp_lv: int = GameState.get_upgrade_level(&"field_medkits")
	base["max_hp"] = float(base["max_hp"]) * (1.0 + float(hp_lv) * 0.10)

	if unit_type == TYPE_RIFLEMAN:
		var r_lv: int = GameState.get_upgrade_level(&"rifle_drill")
		base["spread"] = maxf(0.11, float(base["spread"]) * (1.0 - float(r_lv) * 0.10))
		base["cooldown"] = maxf(0.92, float(base["cooldown"]) * (1.0 - float(r_lv) * 0.08))
	elif unit_type == TYPE_MG:
		var mg_lv: int = GameState.get_upgrade_level(&"quick_tripod")
		base["setup_time"] = maxf(0.45, float(base["setup_time"]) * (1.0 - float(mg_lv) * 0.14))
		base["cone_half_rad"] = minf(1.05, float(base["cone_half_rad"]) + float(mg_lv) * 0.08)
	elif unit_type == TYPE_GRENADIER:
		var gr_lv: int = GameState.get_upgrade_level(&"he_shells")
		base["blast_radius"] = float(base["blast_radius"]) + float(gr_lv) * 6.0
		base["damage"] = float(base["damage"]) * (1.0 + float(gr_lv) * 0.10)
		base["building_mult"] = float(base["building_mult"]) + float(gr_lv) * 0.25
	elif unit_type == TYPE_MEDIC:
		base["heal_rate"] = float(base["heal_rate"]) * (1.0 + float(hp_lv) * 0.18)

	return base
