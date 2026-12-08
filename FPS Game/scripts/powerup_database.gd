class_name PowerupDatabase
extends RefCounted
## Central definitions for all 8 glowing 3D power-ups & pickups in Shatter Sector.

const TIMED_IDS: Array[String] = [
	"quad_damage",
	"hyper_speed",
	"overdrive",
	"invuln",
	"radar",
]

const ALL_IDS: Array[String] = [
	"medkit",
	"armor",
	"ammo",
	"quad_damage",
	"hyper_speed",
	"overdrive",
	"invuln",
	"radar",
]


static func get_all() -> Dictionary:
	return {
		"medkit": {
			"id": "medkit",
			"name": "Medkit",
			"short": "+35 HP",
			"glyph": "+",
			"timed": false,
			"duration": 0.0,
			"value": 35.0,
			"color": Color("#36F288"),
			"shape": "cross",
			"desc": "Instantly restores 35 Health.",
		},
		"armor": {
			"id": "armor",
			"name": "Armor Cell",
			"short": "+40 SHIELD",
			"glyph": "◈",
			"timed": false,
			"duration": 0.0,
			"value": 40.0,
			"color": Color("#3CE8FF"),
			"shape": "shield",
			"desc": "Adds 40 Shield Armor (absorbs 60% of damage).",
		},
		"ammo": {
			"id": "ammo",
			"name": "Ammo Satchel",
			"short": "AMMO+",
			"glyph": "▤",
			"timed": false,
			"duration": 0.0,
			"value": 1.0,
			"color": Color("#FFB833"),
			"shape": "box",
			"desc": "Refills reserve ammo across all owned guns.",
		},
		"quad_damage": {
			"id": "quad_damage",
			"name": "Quad Damage",
			"short": "2.5× DMG",
			"glyph": "⚡",
			"timed": true,
			"duration": 12.0,
			"value": 2.5,
			"color": Color("#FF3B8D"),
			"shape": "octa",
			"desc": "Multiply ALL weapon damage by 2.5× for 12s!",
		},
		"hyper_speed": {
			"id": "hyper_speed",
			"name": "Hyper Speed",
			"short": "1.5× SPD",
			"glyph": "»",
			"timed": true,
			"duration": 12.0,
			"value": 1.5,
			"color": Color("#FFE042"),
			"shape": "prism",
			"desc": "Boost movement, jump height, and reload speed for 12s!",
		},
		"overdrive": {
			"id": "overdrive",
			"name": "Rapid Overdrive",
			"short": "OVERDRIVE",
			"glyph": "∞",
			"timed": true,
			"duration": 10.0,
			"value": 1.75,
			"color": Color("#FF7A29"),
			"shape": "torus",
			"desc": "1.75× fire rate & bottomless magazine (zero ammo spent) for 10s!",
		},
		"invuln": {
			"id": "invuln",
			"name": "Aegis Barrier",
			"short": "INVULN",
			"glyph": "★",
			"timed": true,
			"duration": 8.0,
			"value": 1.0,
			"color": Color("#E0F2FF"),
			"shape": "sphere",
			"desc": "Full invulnerability deflecting all enemy & hazard damage for 8s!",
		},
		"radar": {
			"id": "radar",
			"name": "Nano-Radar",
			"short": "RADAR+MAG",
			"glyph": "◎",
			"timed": true,
			"duration": 16.0,
			"value": 1.0,
			"color": Color("#94FF3B"),
			"shape": "beacon",
			"desc": "Reveals every enemy & pickup on the map + pulls drops toward you for 16s!",
		},
	}


static func get_powerup(pid: String) -> Dictionary:
	var all: Dictionary = get_all()
	if all.has(pid):
		return all[pid] as Dictionary
	return all["medkit"] as Dictionary
