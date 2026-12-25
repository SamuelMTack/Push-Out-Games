extends Node
## Autoload singleton for "Croc Snap".
## Stores all 4 handcrafted Bayou Platformer Levels (platforms, bouncy lily pads,
## moving rafts, bayou swim pools, thorn hazards, crates, enemies, shrimp arcs,
## 3 Golden King Prawns per stage & Seafood Boil Pot finish!), plus persistent JSON save.

const SAVE_PATH := "user://croc_snap_save.json"

const LEVELS := [
	{
		"id": 0,
		"name": "Cypress Dock Boardwalk",
		"subtitle": "Level 1 · Golden Sunset Bayou",
		"sky_top": Color(0.20, 0.36, 0.56),
		"sky_bot": Color(0.95, 0.66, 0.38),
		"tree_col": Color(0.14, 0.28, 0.20),
		"water_col": Color(0.10, 0.44, 0.48),
		"accent": Color(1.0, 0.78, 0.32),
		"length": 3550.0,
		"shrimp_goal": 12,
		"desc": "Run, jump, CHOMP crates & crabs, bounce on giant lily pads, and haul fresh shrimp to the dockside Boil Pot!",
	},
	{
		"id": 1,
		"name": "Misty Lily-Pad Marsh",
		"subtitle": "Level 2 · Emerald Cypress Swamp",
		"sky_top": Color(0.10, 0.28, 0.30),
		"sky_bot": Color(0.46, 0.74, 0.58),
		"tree_col": Color(0.08, 0.22, 0.16),
		"water_col": Color(0.08, 0.38, 0.34),
		"accent": Color(0.44, 0.96, 0.62),
		"length": 3950.0,
		"shrimp_goal": 15,
		"desc": "Use Mid-Air Lunge Snap Dash [Shift/K/RMB] and Belly-Flop Bounces [Down] across wide marsh lily pads!",
	},
	{
		"id": 2,
		"name": "Sunken Paddlewheel Cove",
		"subtitle": "Level 3 · Twilight Lantern Bayou",
		"sky_top": Color(0.10, 0.12, 0.30),
		"sky_bot": Color(0.46, 0.24, 0.44),
		"tree_col": Color(0.10, 0.14, 0.22),
		"water_col": Color(0.09, 0.26, 0.40),
		"accent": Color(1.0, 0.58, 0.34),
		"length": 4300.0,
		"shrimp_goal": 18,
		"desc": "Ride moving bayou ferry rafts, smash armored Snapping Turtles with Belly-Flop Pounds & claim high-tree prawns!",
	},
	{
		"id": 3,
		"name": "King Prawn Festival Pier",
		"subtitle": "Level 4 · Grand Bayou Seafood Boil Finale!",
		"sky_top": Color(0.06, 0.08, 0.22),
		"sky_bot": Color(0.26, 0.18, 0.42),
		"tree_col": Color(0.08, 0.12, 0.20),
		"water_col": Color(0.08, 0.28, 0.46),
		"accent": Color(1.0, 0.88, 0.34),
		"length": 4650.0,
		"shrimp_goal": 20,
		"desc": "The ultimate Bayou gauntlet! Gather a mountain of shrimp & King Prawns for Chef Chompy's Grand Feast with all his pals!",
	},
]

# Persistent progress
var highest_unlocked: int = 0
var level_records: Dictionary = {}   # str(id) -> {"best_shrimp": int, "best_prawns": int, "best_score": int}
var total_shrimp_boiled: int = 0


func _ready() -> void:
	load_progress()


func is_level_unlocked(idx: int) -> bool:
	return idx <= highest_unlocked


func get_record(idx: int) -> Dictionary:
	return level_records.get(str(idx), {})


func total_prawns_found() -> int:
	var c: int = 0
	for i in range(LEVELS.size()):
		c += int(get_record(i).get("best_prawns", 0))
	return c


func record_level_clear(idx: int, shrimp: int, prawns: int, score: int) -> void:
	var k: String = str(idx)
	var rec: Dictionary = level_records.get(k, {"best_shrimp": 0, "best_prawns": 0, "best_score": 0})
	rec["best_shrimp"] = maxi(int(rec.get("best_shrimp", 0)), shrimp)
	rec["best_prawns"] = maxi(int(rec.get("best_prawns", 0)), prawns)
	rec["best_score"] = maxi(int(rec.get("best_score", 0)), score)
	level_records[k] = rec
	total_shrimp_boiled += shrimp
	if idx + 1 < LEVELS.size() and highest_unlocked < idx + 1:
		highest_unlocked = idx + 1
	save_progress()


func save_progress() -> void:
	var data := {
		"highest_unlocked": highest_unlocked,
		"level_records": level_records,
		"total_shrimp_boiled": total_shrimp_boiled,
	}
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


func load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		var d: Dictionary = parsed as Dictionary
		highest_unlocked = clampi(int(d.get("highest_unlocked", 0)), 0, LEVELS.size() - 1)
		if d.get("level_records") is Dictionary:
			level_records = d["level_records"]
		total_shrimp_boiled = int(d.get("total_shrimp_boiled", 0))


static func build_level_blueprint(lvl_idx: int) -> Dictionary:
	## Handcrafted, verified reachable Bayou platforming layouts for all 4 levels!
	## Coordinate system: Y=560 is main boardwalk/bank top; Y=600..760 is swimmable Bayou water!
	var platforms: Array = []   # {"rect": Rect2, "kind": "ground"/"dock"/"branch"}
	var springs: Array = []     # {"pos": Vector2} bouncy giant lily pads
	var movers: Array = []      # {"x": float, "y": float, "w": float, "dx": float, "dy": float, "spd": float}
	var waters: Array = []      # Rect2 swimmable bayou water basins!
	var thorns: Array = []      # Rect2 prickly briar patches
	var crates: Array = []      # Vector2 cracked shrimp crates
	var enemies: Array = []     # {"kind": "crab"/"skeeter"/"turtle", "x": float, "y": float, "min_x": float, "max_x": float}
	var shrimps: Array = []     # Vector2 juicy pink shrimp
	var prawns: Array = []      # Vector2 3 secret Golden King Prawns!
	var boil_x: float = 3340.0

	match lvl_idx:
		0:
			# LEVEL 1: CYPRESS DOCK BOARDWALK
			boil_x = 3320.0
			waters = [Rect2(620, 610, 460, 180), Rect2(1720, 610, 560, 180), Rect2(2660, 610, 320, 180)]
			platforms = [
				{"rect": Rect2(-80, 560, 720, 220), "kind": "ground"},
				{"rect": Rect2(330, 445, 170, 26), "kind": "dock"},
				{"rect": Rect2(760, 490, 180, 26), "kind": "dock"},
				{"rect": Rect2(1060, 560, 680, 220), "kind": "ground"},
				{"rect": Rect2(1240, 430, 190, 26), "kind": "branch"},
				{"rect": Rect2(1480, 325, 190, 26), "kind": "branch"},
				{"rect": Rect2(1860, 480, 160, 26), "kind": "dock"},
				{"rect": Rect2(2090, 415, 150, 26), "kind": "dock"},
				{"rect": Rect2(2260, 560, 420, 220), "kind": "ground"},
				{"rect": Rect2(2400, 395, 180, 26), "kind": "branch"},
				{"rect": Rect2(2760, 470, 140, 26), "kind": "dock"},
				{"rect": Rect2(2960, 560, 660, 220), "kind": "ground"},
			]
			springs = [Vector2(690, 596), Vector2(1170, 546), Vector2(2330, 546)]
			thorns = [Rect2(1380, 536, 95, 26), Rect2(2510, 536, 95, 26)]
			crates = [Vector2(490, 528), Vector2(1310, 398), Vector2(2460, 363), Vector2(3080, 528)]
			enemies = [
				{"kind": "crab", "x": 420, "y": 532, "min_x": 280, "max_x": 580},
				{"kind": "crab", "x": 1560, "y": 532, "min_x": 1490, "max_x": 1700},
				{"kind": "skeeter", "x": 1940, "y": 360, "min_x": 1760, "max_x": 2180},
				{"kind": "crab", "x": 2410, "y": 532, "min_x": 2290, "max_x": 2490},
				{"kind": "skeeter", "x": 2820, "y": 350, "min_x": 2680, "max_x": 2960},
			]
			shrimps = [
				Vector2(260, 515), Vector2(360, 405), Vector2(430, 405), Vector2(690, 460),
				Vector2(820, 445), Vector2(880, 445), Vector2(1170, 430), Vector2(1290, 385),
				Vector2(1380, 385), Vector2(1540, 280), Vector2(1610, 280), Vector2(1890, 435),
				Vector2(1960, 435), Vector2(2150, 370), Vector2(2330, 430), Vector2(2450, 350),
				Vector2(2825, 425), Vector2(3040, 515), Vector2(3140, 515),
			]
			prawns = [Vector2(850, 660), Vector2(1575, 210), Vector2(2490, 290)]

		1:
			# LEVEL 2: MISTY LILY-PAD MARSH
			boil_x = 3720.0
			waters = [Rect2(500, 608, 920, 190), Rect2(1840, 608, 860, 190), Rect2(3020, 608, 380, 190)]
			platforms = [
				{"rect": Rect2(-80, 560, 600, 220), "kind": "ground"},
				{"rect": Rect2(660, 470, 150, 26), "kind": "dock"},
				{"rect": Rect2(950, 395, 160, 26), "kind": "branch"},
				{"rect": Rect2(1210, 470, 145, 26), "kind": "dock"},
				{"rect": Rect2(1400, 560, 460, 220), "kind": "ground"},
				{"rect": Rect2(1530, 370, 200, 26), "kind": "branch"},
				{"rect": Rect2(1980, 460, 155, 26), "kind": "dock"},
				{"rect": Rect2(2260, 365, 175, 26), "kind": "branch"},
				{"rect": Rect2(2520, 455, 145, 26), "kind": "dock"},
				{"rect": Rect2(2680, 560, 360, 220), "kind": "ground"},
				{"rect": Rect2(3130, 450, 150, 26), "kind": "dock"},
				{"rect": Rect2(3380, 560, 660, 220), "kind": "ground"},
			]
			springs = [Vector2(575, 594), Vector2(880, 594), Vector2(1470, 546), Vector2(1910, 594), Vector2(2180, 594), Vector2(2920, 546)]
			movers = [{"x": 2440, "y": 290, "w": 130, "dx": 140, "dy": 0, "spd": 1.4}]
			thorns = [Rect2(1610, 536, 110, 26), Rect2(2760, 536, 100, 26)]
			crates = [Vector2(360, 528), Vector2(1620, 338), Vector2(2340, 333), Vector2(3490, 528)]
			enemies = [
				{"kind": "crab", "x": 300, "y": 532, "min_x": 160, "max_x": 450},
				{"kind": "skeeter", "x": 820, "y": 350, "min_x": 640, "max_x": 1060},
				{"kind": "turtle", "x": 1760, "y": 530, "min_x": 1730, "max_x": 1830},
				{"kind": "skeeter", "x": 2120, "y": 340, "min_x": 1920, "max_x": 2340},
				{"kind": "crab", "x": 2860, "y": 532, "min_x": 2860, "max_x": 2990},
				{"kind": "skeeter", "x": 3210, "y": 340, "min_x": 3050, "max_x": 3360},
			]
			shrimps = [
				Vector2(240, 515), Vector2(575, 450), Vector2(720, 425), Vector2(880, 430),
				Vector2(1010, 350), Vector2(1060, 350), Vector2(1275, 425), Vector2(1580, 325),
				Vector2(1670, 325), Vector2(1910, 440), Vector2(2045, 415), Vector2(2180, 420),
				Vector2(2320, 320), Vector2(2390, 320), Vector2(2580, 410), Vector2(2920, 410),
				Vector2(3195, 405), Vector2(3460, 515), Vector2(3540, 515), Vector2(1060, 665),
				Vector2(2080, 665), Vector2(2280, 665),
			]
			prawns = [Vector2(1030, 270), Vector2(2440, 210), Vector2(3200, 665)]

		2:
			# LEVEL 3: SUNKEN PADDLEWHEEL COVE
			boil_x = 4060.0
			waters = [Rect2(480, 608, 760, 190), Rect2(1740, 608, 920, 190), Rect2(3100, 608, 620, 190)]
			platforms = [
				{"rect": Rect2(-80, 560, 580, 220), "kind": "ground"},
				{"rect": Rect2(840, 435, 160, 26), "kind": "dock"},
				{"rect": Rect2(1220, 560, 540, 220), "kind": "ground"},
				{"rect": Rect2(1340, 425, 180, 26), "kind": "branch"},
				{"rect": Rect2(1540, 305, 180, 26), "kind": "branch"},
				{"rect": Rect2(2080, 460, 170, 26), "kind": "dock"},
				{"rect": Rect2(2640, 560, 480, 220), "kind": "ground"},
				{"rect": Rect2(2760, 405, 220, 26), "kind": "branch"},
				{"rect": Rect2(3340, 425, 165, 26), "kind": "dock"},
				{"rect": Rect2(3700, 560, 680, 220), "kind": "ground"},
			]
			movers = [
				{"x": 650, "y": 495, "w": 135, "dx": 115, "dy": 0, "spd": 1.5},
				{"x": 1910, "y": 495, "w": 135, "dx": 110, "dy": 0, "spd": 1.6},
				{"x": 2440, "y": 385, "w": 135, "dx": 0, "dy": 95, "spd": 1.6},
				{"x": 3210, "y": 485, "w": 130, "dx": 90, "dy": 0, "spd": 1.8},
			]
			springs = [Vector2(1140, 594), Vector2(1285, 546), Vector2(2705, 546), Vector2(3600, 594)]
			thorns = [Rect2(1410, 536, 120, 26), Rect2(2830, 536, 115, 26)]
			crates = [Vector2(340, 528), Vector2(1620, 273), Vector2(2860, 373), Vector2(3820, 528)]
			enemies = [
				{"kind": "turtle", "x": 300, "y": 530, "min_x": 170, "max_x": 440},
				{"kind": "skeeter", "x": 920, "y": 330, "min_x": 760, "max_x": 1120},
				{"kind": "crab", "x": 1620, "y": 532, "min_x": 1545, "max_x": 1720},
				{"kind": "turtle", "x": 2150, "y": 430, "min_x": 2095, "max_x": 2230},
				{"kind": "skeeter", "x": 2520, "y": 290, "min_x": 2360, "max_x": 2680},
				{"kind": "turtle", "x": 3010, "y": 530, "min_x": 2960, "max_x": 3090},
				{"kind": "skeeter", "x": 3420, "y": 320, "min_x": 3260, "max_x": 3620},
			]
			shrimps = [
				Vector2(240, 515), Vector2(650, 445), Vector2(890, 390), Vector2(950, 390),
				Vector2(1140, 450), Vector2(1400, 380), Vector2(1460, 380), Vector2(1600, 260),
				Vector2(1910, 445), Vector2(2140, 415), Vector2(2200, 415), Vector2(2440, 290),
				Vector2(2820, 360), Vector2(2900, 360), Vector2(3210, 435), Vector2(3390, 380),
				Vector2(3455, 380), Vector2(3600, 440), Vector2(3800, 515), Vector2(3890, 515),
				Vector2(760, 665), Vector2(1920, 665), Vector2(2360, 665), Vector2(3360, 665),
			]
			prawns = [Vector2(1630, 195), Vector2(2440, 210), Vector2(3420, 665)]

		_:
			# LEVEL 4: KING PRAWN FESTIVAL PIER & GRAND BOIL FINALE!
			boil_x = 4400.0
			waters = [Rect2(460, 608, 860, 190), Rect2(1800, 608, 960, 190), Rect2(3180, 608, 860, 190)]
			platforms = [
				{"rect": Rect2(-80, 560, 560, 220), "kind": "ground"},
				{"rect": Rect2(760, 445, 165, 26), "kind": "dock"},
				{"rect": Rect2(1050, 355, 165, 26), "kind": "branch"},
				{"rect": Rect2(1300, 560, 520, 220), "kind": "ground"},
				{"rect": Rect2(1460, 415, 210, 26), "kind": "branch"},
				{"rect": Rect2(2040, 440, 175, 26), "kind": "dock"},
				{"rect": Rect2(2340, 330, 190, 26), "kind": "branch"},
				{"rect": Rect2(2740, 560, 460, 220), "kind": "ground"},
				{"rect": Rect2(2870, 395, 210, 26), "kind": "branch"},
				{"rect": Rect2(3460, 435, 175, 26), "kind": "dock"},
				{"rect": Rect2(3750, 345, 175, 26), "kind": "branch"},
				{"rect": Rect2(4020, 560, 720, 220), "kind": "ground"},
			]
			movers = [
				{"x": 610, "y": 495, "w": 130, "dx": 95, "dy": 0, "spd": 1.8},
				{"x": 1910, "y": 490, "w": 130, "dx": 95, "dy": 0, "spd": 1.9},
				{"x": 2610, "y": 445, "w": 130, "dx": 0, "dy": 95, "spd": 1.9},
				{"x": 3310, "y": 485, "w": 130, "dx": 100, "dy": 0, "spd": 2.0},
			]
			springs = [Vector2(540, 594), Vector2(1240, 594), Vector2(1380, 546), Vector2(2260, 594), Vector2(2810, 546), Vector2(3940, 594)]
			thorns = [Rect2(1500, 536, 125, 26), Rect2(2920, 536, 125, 26)]
			crates = [Vector2(340, 528), Vector2(1555, 383), Vector2(2430, 298), Vector2(2970, 363), Vector2(4140, 528)]
			enemies = [
				{"kind": "crab", "x": 310, "y": 532, "min_x": 160, "max_x": 430},
				{"kind": "skeeter", "x": 860, "y": 330, "min_x": 700, "max_x": 1160},
				{"kind": "turtle", "x": 1680, "y": 530, "min_x": 1640, "max_x": 1790},
				{"kind": "turtle", "x": 2120, "y": 410, "min_x": 2055, "max_x": 2200},
				{"kind": "skeeter", "x": 2440, "y": 240, "min_x": 2260, "max_x": 2620},
				{"kind": "crab", "x": 3100, "y": 532, "min_x": 3060, "max_x": 3180},
				{"kind": "skeeter", "x": 3560, "y": 325, "min_x": 3380, "max_x": 3740},
				{"kind": "turtle", "x": 3830, "y": 315, "min_x": 3765, "max_x": 3910},
			]
			shrimps = [
				Vector2(240, 515), Vector2(610, 445), Vector2(820, 400), Vector2(880, 400),
				Vector2(1110, 310), Vector2(1170, 310), Vector2(1520, 370), Vector2(1610, 370),
				Vector2(1910, 440), Vector2(2110, 395), Vector2(2170, 395), Vector2(2390, 285),
				Vector2(2480, 285), Vector2(2610, 345), Vector2(2920, 350), Vector2(3020, 350),
				Vector2(3310, 435), Vector2(3520, 390), Vector2(3585, 390), Vector2(3810, 300),
				Vector2(3875, 300), Vector2(4100, 515), Vector2(4190, 515), Vector2(4270, 515),
				Vector2(900, 665), Vector2(2120, 665), Vector2(3540, 665),
			]
			prawns = [Vector2(1140, 235), Vector2(2435, 200), Vector2(3840, 225)]

	return {
		"platforms": platforms,
		"springs": springs,
		"movers": movers,
		"waters": waters,
		"thorns": thorns,
		"crates": crates,
		"enemies": enemies,
		"shrimps": shrimps,
		"prawns": prawns,
		"boil_x": boil_x,
	}
