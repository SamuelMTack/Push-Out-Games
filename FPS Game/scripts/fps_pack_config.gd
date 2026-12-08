class_name FpsPackConfig
extends Resource
## Master pack configuration resource (config/fps_pack.tres).
## Lets creators swap any of the 10 enemy images or any of the 10 level texture sets
## directly inside the Godot Inspector without touching a single line of code.

@export_group("Pack Branding")
@export var pack_id: String = "shatter_sector_v1"
@export var game_title: String = "SHATTER SECTOR"
@export var game_subtitle: String = "10-LEVEL PROCEDURAL ARCADE FPS"
@export var unlock_all_levels: bool = true

@export_group("Quick Swap Enemy Images (10 Slots)")
## Drag & drop up to 10 Texture2D images here to override the default enemies globally.
@export var quick_enemy_images: Array[Texture2D] = []

@export_group("Enemy Roster (10 Distinct Archetypes)")
@export var enemy_configs: Array[FpsEnemyData] = []

@export_group("Campaign Levels (10 Textured Biomes)")
@export var level_configs: Array[FpsLevelData] = []


func get_level_count() -> int:
	return level_configs.size() if not level_configs.is_empty() else 10


func get_enemy_count() -> int:
	return enemy_configs.size() if not enemy_configs.is_empty() else 10


func get_level_data(index: int) -> FpsLevelData:
	if level_configs.is_empty():
		return _build_default_levels()[clampi(index, 0, 9)]
	return level_configs[clampi(index, 0, level_configs.size() - 1)]


func get_enemy_data(slot: int) -> FpsEnemyData:
	if enemy_configs.is_empty():
		return _build_default_enemies()[clampi(slot, 0, 9)]
	return enemy_configs[clampi(slot, 0, enemy_configs.size() - 1)]


static func create_default_pack() -> FpsPackConfig:
	var p := FpsPackConfig.new()
	p.enemy_configs = _build_default_enemies()
	p.level_configs = _build_default_levels()
	return p


static func _build_default_enemies() -> Array[FpsEnemyData]:
	var specs: Array[Dictionary] = [
		{
			"name": "Scrap Drone", "role": "SCOUT", "arch": FpsEnemyData.Archetype.SCOUT, "lvl": 1,
			"col": "#FF9436", "proj": "#FFB347", "hp": 52.0, "spd": 4.3, "dmg": 8.0,
			"cd": 1.75, "pspd": 15.0, "rng": 9.5, "melee": false, "hover": true, "h": 1.85, "pts": 100
		},
		{
			"name": "Spore Stalker", "role": "RUSHER", "arch": FpsEnemyData.Archetype.RUSHER, "lvl": 2,
			"col": "#3AF283", "proj": "#5BFF9D", "hp": 68.0, "spd": 6.4, "dmg": 13.0,
			"cd": 0.95, "pspd": 14.0, "rng": 2.2, "melee": true, "hover": false, "h": 2.15, "pts": 130
		},
		{
			"name": "Neon Phantom", "role": "STRAFER", "arch": FpsEnemyData.Archetype.STRAFER, "lvl": 3,
			"col": "#FF3EC8", "proj": "#3CE8FF", "hp": 74.0, "spd": 5.5, "dmg": 9.0,
			"cd": 1.25, "pspd": 19.5, "rng": 11.5, "melee": false, "hover": false, "h": 2.22, "pts": 160
		},
		{
			"name": "Anubis Sentinel", "role": "BRUISER", "arch": FpsEnemyData.Archetype.BRUISER, "lvl": 4,
			"col": "#F5C242", "proj": "#FFE066", "hp": 118.0, "spd": 3.8, "dmg": 14.0,
			"cd": 1.80, "pspd": 16.5, "rng": 10.0, "melee": false, "hover": false, "h": 2.42, "pts": 200
		},
		{
			"name": "Frost Wraith", "role": "CRYO", "arch": FpsEnemyData.Archetype.CRYO, "lvl": 5,
			"col": "#5CE6FF", "proj": "#9BF2FF", "hp": 88.0, "spd": 4.9, "dmg": 11.0,
			"cd": 1.55, "pspd": 21.0, "rng": 13.0, "melee": false, "hover": true, "h": 2.30, "pts": 220
		},
		{
			"name": "Sludge Brute", "role": "HEAVY TANK", "arch": FpsEnemyData.Archetype.TANK, "lvl": 6,
			"col": "#8DF527", "proj": "#B6FF42", "hp": 175.0, "spd": 3.0, "dmg": 12.0,
			"cd": 2.05, "pspd": 13.5, "rng": 8.5, "melee": false, "hover": false, "h": 2.60, "pts": 270
		},
		{
			"name": "Cinder Imp", "role": "BOMBER", "arch": FpsEnemyData.Archetype.BOMBER, "lvl": 7,
			"col": "#FF5B2E", "proj": "#FF8822", "hp": 98.0, "spd": 5.3, "dmg": 16.0,
			"cd": 1.85, "pspd": 15.5, "rng": 11.0, "melee": false, "hover": false, "h": 2.10, "pts": 290
		},
		{
			"name": "Crimson Baron", "role": "DUELIST", "arch": FpsEnemyData.Archetype.DUELIST, "lvl": 8,
			"col": "#FF3358", "proj": "#FF5C8A", "hp": 132.0, "spd": 5.2, "dmg": 10.0,
			"cd": 1.70, "pspd": 22.0, "rng": 12.5, "melee": false, "hover": false, "h": 2.38, "pts": 340
		},
		{
			"name": "Astral Eye", "role": "SNIPER", "arch": FpsEnemyData.Archetype.EYE_SNIPER, "lvl": 9,
			"col": "#B275FF", "proj": "#D4A3FF", "hp": 124.0, "spd": 4.4, "dmg": 18.0,
			"cd": 2.15, "pspd": 26.5, "rng": 15.5, "melee": false, "hover": true, "h": 2.25, "pts": 380
		},
		{
			"name": "Singularity Overlord", "role": "APEX BOSS", "arch": FpsEnemyData.Archetype.OVERLORD, "lvl": 10,
			"col": "#FFD24A", "proj": "#FF2E5C", "hp": 260.0, "spd": 4.5, "dmg": 15.0,
			"cd": 1.50, "pspd": 19.0, "rng": 12.0, "melee": false, "hover": false, "h": 2.85, "pts": 600
		},
	]
	var out: Array[FpsEnemyData] = []
	for i in range(specs.size()):
		var s: Dictionary = specs[i]
		var e := FpsEnemyData.new()
		e.slot_index = i
		e.enemy_name = String(s["name"])
		e.role_tag = String(s["role"])
		e.archetype = int(s["arch"]) as FpsEnemyData.Archetype
		e.intro_level = int(s["lvl"])
		e.default_image_path = "res://assets/enemies/enemy_%02d.png" % (i + 1)
		e.accent_color = Color(String(s["col"]))
		e.projectile_color = Color(String(s["proj"]))
		e.max_hp = float(s["hp"])
		e.move_speed = float(s["spd"])
		e.attack_damage = float(s["dmg"])
		e.fire_interval = float(s["cd"])
		e.projectile_speed = float(s["pspd"])
		e.preferred_range = float(s["rng"])
		e.melee_only = bool(s["melee"])
		e.hovering = bool(s["hover"])
		e.sprite_height = float(s["h"])
		e.score_value = int(s["pts"])
		out.append(e)
	return out


static func _build_default_levels() -> Array[FpsLevelData]:
	var specs: Array[Dictionary] = [
		{
			"title": "Industrial Hangar", "tag": "RUST & STEEL",
			"brief": "Clear rogue Scrap Drones from the cargo bay. Grab the Scatter Shotgun inside!",
			"accent": "#FFA23A", "crate": "#A6AFB8", "amb": "#3A424E", "ambe": 0.90,
			"lcol": "#FFE1B5", "lene": 2.8, "fog": "#171C24", "fogd": 0.018,
			"wr": 0.68, "fr": 0.72, "wm": 0.25, "em": 0.35, "haz": false, "hcol": "#FF9922",
			"grid": 27, "rooms": 6, "wh": 4.0, "loops": 2, "ach": 0.28, "cov": 0.45,
			"ecnt": 10, "eslots": [0, 0, 0, 1], "flag": 0,
			"boss": false, "bslot": 0, "btitle": "",
			"guns": ["shotgun"], "pups": 4, "bpm": 112.0, "root": 55.0, "par": 70.0
		},
		{
			"title": "Verdant Overgrowth", "tag": "MOSS & RUIN",
			"brief": "Ancient flagstones crawling with feral Spore Stalkers. Watch tight corners!",
			"accent": "#3CF084", "crate": "#7C9178", "amb": "#2D4234", "ambe": 0.92,
			"lcol": "#C8FFD8", "lene": 2.7, "fog": "#101E15", "fogd": 0.020,
			"wr": 0.85, "fr": 0.82, "wm": 0.05, "em": 0.40, "haz": false, "hcol": "#3CF084",
			"grid": 29, "rooms": 7, "wh": 4.2, "loops": 2, "ach": 0.26, "cov": 0.48,
			"ecnt": 13, "eslots": [1, 1, 0], "flag": 1,
			"boss": false, "bslot": 1, "btitle": "",
			"guns": ["shotgun", "smg"], "pups": 5, "bpm": 118.0, "root": 61.74, "par": 80.0
		},
		{
			"title": "Neon Cybergrid", "tag": "SYNTH & CHROME",
			"brief": "Agile Neon Phantoms guard the server core. Unlock the Plasma Rifle & defeat the Sector Boss.",
			"accent": "#3CE8FF", "crate": "#5C75A6", "amb": "#1F2848", "ambe": 0.95,
			"lcol": "#8CEFFF", "lene": 3.0, "fog": "#090D1F", "fogd": 0.019,
			"wr": 0.36, "fr": 0.32, "wm": 0.48, "em": 0.58, "haz": false, "hcol": "#FF3EC8",
			"grid": 31, "rooms": 8, "wh": 4.3, "loops": 3, "ach": 0.32, "cov": 0.45,
			"ecnt": 15, "eslots": [2, 2, 0, 1], "flag": 2,
			"boss": true, "bslot": 2, "btitle": "CYBER PHANTOM PRIME",
			"guns": ["smg", "plasma"], "pups": 5, "bpm": 126.0, "root": 65.41, "par": 95.0
		},
		{
			"title": "Sandstone Crypt", "tag": "GOLD & DUNE",
			"brief": "Torchlit corridors defended by armored Anubis Sentinels. Aim high for crits!",
			"accent": "#F5C242", "crate": "#C7A66B", "amb": "#4D3B24", "ambe": 0.94,
			"lcol": "#FFE099", "lene": 2.9, "fog": "#21170C", "fogd": 0.020,
			"wr": 0.84, "fr": 0.78, "wm": 0.14, "em": 0.34, "haz": false, "hcol": "#FFA822",
			"grid": 33, "rooms": 8, "wh": 4.5, "loops": 3, "ach": 0.25, "cov": 0.50,
			"ecnt": 17, "eslots": [3, 3, 1, 2], "flag": 3,
			"boss": false, "bslot": 3, "btitle": "",
			"guns": ["plasma", "shotgun"], "pups": 6, "bpm": 122.0, "root": 58.27, "par": 100.0
		},
		{
			"title": "Cryo Facility", "tag": "ICE & TITANIUM",
			"brief": "Sub-zero labs haunted by Frost Wraiths. Claim the piercing Rail Sniper in the vault!",
			"accent": "#66EAFF", "crate": "#A6C8DC", "amb": "#364F66", "ambe": 0.98,
			"lcol": "#D4F6FF", "lene": 3.0, "fog": "#112233", "fogd": 0.019,
			"wr": 0.42, "fr": 0.35, "wm": 0.36, "em": 0.48, "haz": false, "hcol": "#5CE6FF",
			"grid": 35, "rooms": 9, "wh": 4.4, "loops": 3, "ach": 0.28, "cov": 0.45,
			"ecnt": 19, "eslots": [4, 4, 2, 3], "flag": 4,
			"boss": true, "bslot": 4, "btitle": "GLACIAL ARCH-WRAITH",
			"guns": ["rail", "plasma"], "pups": 6, "bpm": 130.0, "root": 73.42, "par": 115.0
		},
		{
			"title": "Toxic Foundry", "tag": "SLUDGE & IRON",
			"brief": "Avoid glowing radioactive floor grates while shredding heavy Sludge Brutes.",
			"accent": "#94F72C", "crate": "#7E8B6A", "amb": "#2B3824", "ambe": 0.92,
			"lcol": "#D6FF96", "lene": 2.8, "fog": "#0E170B", "fogd": 0.022,
			"wr": 0.66, "fr": 0.56, "wm": 0.34, "em": 0.52, "haz": true, "hcol": "#78F518",
			"grid": 37, "rooms": 10, "wh": 4.6, "loops": 3, "ach": 0.30, "cov": 0.52,
			"ecnt": 21, "eslots": [5, 5, 1, 3, 4], "flag": 5,
			"boss": false, "bslot": 5, "btitle": "",
			"guns": ["rail", "smg", "shotgun"], "pups": 7, "bpm": 134.0, "root": 49.0, "par": 120.0
		},
		{
			"title": "Magma Citadel", "tag": "OBSIDIAN & LAVA",
			"brief": "Volcanic halls packed with explosive Cinder Imps. Unleash the Vulcan Minigun!",
			"accent": "#FF602E", "crate": "#78574E", "amb": "#3E221D", "ambe": 0.92,
			"lcol": "#FFB07A", "lene": 3.1, "fog": "#1C0B08", "fogd": 0.021,
			"wr": 0.78, "fr": 0.70, "wm": 0.16, "em": 0.65, "haz": true, "hcol": "#FF4F12",
			"grid": 39, "rooms": 11, "wh": 4.8, "loops": 4, "ach": 0.30, "cov": 0.50,
			"ecnt": 24, "eslots": [6, 6, 5, 3, 2], "flag": 6,
			"boss": true, "bslot": 6, "btitle": "INFERNAL PYRO-LORD",
			"guns": ["minigun", "plasma"], "pups": 7, "bpm": 140.0, "root": 55.0, "par": 135.0
		},
		{
			"title": "Velvet Manor", "tag": "CRIMSON & OAK",
			"brief": "Gothic marble chambers ruled by Crimson Barons. Claim the Nova Rocket Launcher!",
			"accent": "#FF3B66", "crate": "#8F6B56", "amb": "#38212C", "ambe": 0.90,
			"lcol": "#FFD4B2", "lene": 2.9, "fog": "#160A11", "fogd": 0.021,
			"wr": 0.58, "fr": 0.32, "wm": 0.18, "em": 0.38, "haz": false, "hcol": "#FF3358",
			"grid": 41, "rooms": 11, "wh": 4.8, "loops": 4, "ach": 0.28, "cov": 0.50,
			"ecnt": 26, "eslots": [7, 7, 6, 4, 2], "flag": 7,
			"boss": false, "bslot": 7, "btitle": "",
			"guns": ["rocket", "minigun"], "pups": 8, "bpm": 136.0, "root": 61.74, "par": 140.0
		},
		{
			"title": "Starlight Observatory", "tag": "ASTRAL & BRASS",
			"brief": "Celestial vaults watched by hovering Astral Eyes. Use cover against sniper beams!",
			"accent": "#B57CFF", "crate": "#7278A8", "amb": "#23254A", "ambe": 0.95,
			"lcol": "#D4C2FF", "lene": 3.0, "fog": "#0B0C20", "fogd": 0.018,
			"wr": 0.44, "fr": 0.34, "wm": 0.40, "em": 0.56, "haz": false, "hcol": "#B57CFF",
			"grid": 43, "rooms": 12, "wh": 5.0, "loops": 4, "ach": 0.30, "cov": 0.55,
			"ecnt": 29, "eslots": [8, 8, 7, 6, 4, 5], "flag": 8,
			"boss": true, "bslot": 8, "btitle": "THE CELESTIAL WATCHER",
			"guns": ["rocket", "rail", "minigun"], "pups": 8, "bpm": 146.0, "root": 69.30, "par": 155.0
		},
		{
			"title": "Singularity Core", "tag": "VOID & PRISM",
			"brief": "Final Sector! Battle the combined horde and shatter the Singularity Overlord!",
			"accent": "#FFD24A", "crate": "#7A6A8C", "amb": "#261E38", "ambe": 0.98,
			"lcol": "#FFE5A3", "lene": 3.2, "fog": "#090612", "fogd": 0.017,
			"wr": 0.38, "fr": 0.30, "wm": 0.52, "em": 0.68, "haz": true, "hcol": "#FF2E5C",
			"grid": 45, "rooms": 13, "wh": 5.2, "loops": 5, "ach": 0.35, "cov": 0.55,
			"ecnt": 32, "eslots": [9, 8, 7, 6, 5, 4, 3, 2], "flag": 9,
			"boss": true, "bslot": 9, "btitle": "SINGULARITY OVERLORD",
			"guns": ["rocket", "minigun", "rail", "plasma"], "pups": 10, "bpm": 154.0, "root": 55.0, "par": 185.0
		},
	]
	var out: Array[FpsLevelData] = []
	for i in range(specs.size()):
		var s: Dictionary = specs[i]
		var lv := FpsLevelData.new()
		lv.level_number = i + 1
		lv.level_title = String(s["title"])
		lv.theme_tag = String(s["tag"])
		lv.briefing = String(s["brief"])
		lv.accent_color = Color(String(s["accent"]))
		lv.wall_texture_path = "res://assets/textures/level_%02d/wall.png" % (i + 1)
		lv.accent_texture_path = "res://assets/textures/level_%02d/accent.png" % (i + 1)
		lv.floor_texture_path = "res://assets/textures/level_%02d/floor.png" % (i + 1)
		lv.ceiling_texture_path = "res://assets/textures/level_%02d/ceiling.png" % (i + 1)
		lv.crate_tint = Color(String(s["crate"]))
		lv.ambient_color = Color(String(s["amb"]))
		lv.ambient_energy = float(s["ambe"])
		lv.light_color = Color(String(s["lcol"]))
		lv.light_energy = float(s["lene"])
		lv.fog_color = Color(String(s["fog"]))
		lv.fog_density = float(s["fogd"])
		lv.wall_roughness = float(s["wr"])
		lv.floor_roughness = float(s["fr"])
		lv.wall_metallic = float(s["wm"])
		lv.accent_emission_energy = float(s["em"])
		lv.has_hazard_tiles = bool(s["haz"])
		lv.hazard_color = Color(String(s["hcol"]))
		lv.hazard_dps = 11.0 + float(i) * 1.4
		lv.grid_size = int(s["grid"])
		lv.target_rooms = int(s["rooms"])
		lv.wall_height = float(s["wh"])
		lv.loop_corridors = int(s["loops"])
		lv.accent_wall_chance = float(s["ach"])
		lv.cover_density = float(s["cov"])
		lv.enemy_count = int(s["ecnt"])
		var slots_arr := PackedInt32Array()
		for v in s["eslots"]:
			slots_arr.append(int(v))
		lv.enemy_slots = slots_arr
		lv.flagship_enemy_slot = int(s["flag"])
		lv.has_boss = bool(s["boss"])
		lv.boss_enemy_slot = int(s["bslot"])
		lv.boss_title = String(s["btitle"])
		var guns_arr := PackedStringArray()
		for g in s["guns"]:
			guns_arr.append(String(g))
		lv.weapon_drop_ids = guns_arr
		lv.powerup_count = int(s["pups"])
		lv.music_bpm = float(s["bpm"])
		lv.music_root_hz = float(s["root"])
		lv.par_time_sec = float(s["par"])
		out.append(lv)
	return out
