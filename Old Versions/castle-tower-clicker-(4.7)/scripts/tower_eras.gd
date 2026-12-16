class_name TowerEras
extends RefCounted
## Catalog of 12 endlessly looping architectural masonry eras, sky altitudes,
## heraldic banners, and window glow palettes for Skyward Citadel.

const LOOP_ALTITUDE_M: float = 6000.0
const BRICKS_PER_COURSE: int = 7
const COURSES_PER_STORY: int = 5
const METERS_PER_COURSE: float = 1.4
const METERS_PER_STORY: float = 7.0 # 5 courses * 1.4m

const ERAS: Array[Dictionary] = [
	{
		"index": 0,
		"id": "fieldstone",
		"name": "Mossy Fieldstone",
		"biome": "Emerald Meadowlands",
		"start_m": 0.0,
		"gold_mult": 1.0,
		"grain_style": 0,
		"stone_base": Color("#8B867A"),
		"stone_hi": Color("#B8B2A4"),
		"stone_lo": Color("#555249"),
		"mortar": Color("#3C3A33"),
		"accent": Color("#5A8E46"),
		"roof_col": Color("#8E3B2E"),
		"trim_col": Color("#706B5E"),
		"window_tint": Color("#FFBE55"),
		"torch_color": Color("#FF9430"),
		"sun_tint": Color("#FFF3D4"),
		"shadow_tint": Color("#2E3B4E"),
		"has_moss": true,
		"has_gargoyles": false,
		"has_icicles": false,
		"has_runes": false,
		"has_halo_rings": false,
	},
	{
		"index": 1,
		"id": "limestone",
		"name": "Dressed Limestone",
		"biome": "Sunlit Foothills",
		"start_m": 100.0,
		"gold_mult": 1.6,
		"grain_style": 1,
		"stone_base": Color("#CFC2A7"),
		"stone_hi": Color("#EFE5CE"),
		"stone_lo": Color("#8D7E63"),
		"mortar": Color("#5E5442"),
		"accent": Color("#B93B34"),
		"roof_col": Color("#385E82"),
		"trim_col": Color("#DFD1B4"),
		"window_tint": Color("#FFC966"),
		"torch_color": Color("#FF9D38"),
		"sun_tint": Color("#FFF6DF"),
		"shadow_tint": Color("#3A475C"),
		"has_moss": false,
		"has_gargoyles": false,
		"has_icicles": false,
		"has_runes": false,
		"has_halo_rings": false,
	},
	{
		"index": 2,
		"id": "sandstone",
		"name": "Sandstone Bastion",
		"biome": "Golden Cloudline",
		"start_m": 250.0,
		"gold_mult": 2.6,
		"grain_style": 2,
		"stone_base": Color("#D39D63"),
		"stone_hi": Color("#F4C892"),
		"stone_lo": Color("#8B5A2F"),
		"mortar": Color("#593A21"),
		"accent": Color("#469B8E"),
		"roof_col": Color("#2E7A72"),
		"trim_col": Color("#E4B67B"),
		"window_tint": Color("#FFD670"),
		"torch_color": Color("#FFAA3B"),
		"sun_tint": Color("#FFE6B3"),
		"shadow_tint": Color("#4A3447"),
		"has_moss": false,
		"has_gargoyles": false,
		"has_icicles": false,
		"has_runes": false,
		"has_halo_rings": false,
	},
	{
		"index": 3,
		"id": "slate",
		"name": "Slate Keep",
		"biome": "Misty High Peaks",
		"start_m": 450.0,
		"gold_mult": 4.2,
		"grain_style": 3,
		"stone_base": Color("#6A7787"),
		"stone_hi": Color("#99A9BC"),
		"stone_lo": Color("#3D4754"),
		"mortar": Color("#252D38"),
		"accent": Color("#D4A64E"),
		"roof_col": Color("#2A3B52"),
		"trim_col": Color("#8A9AB0"),
		"window_tint": Color("#FFAE42"),
		"torch_color": Color("#FF7F2A"),
		"sun_tint": Color("#E6ECFF"),
		"shadow_tint": Color("#1D273A"),
		"has_moss": false,
		"has_gargoyles": true,
		"has_icicles": false,
		"has_runes": false,
		"has_halo_rings": false,
	},
	{
		"index": 4,
		"id": "marble",
		"name": "White Marble Spire",
		"biome": "Cumulus Citadel",
		"start_m": 700.0,
		"gold_mult": 7.0,
		"grain_style": 4,
		"stone_base": Color("#E3E7F0"),
		"stone_hi": Color("#FFFFFF"),
		"stone_lo": Color("#A0ABC0"),
		"mortar": Color("#79869E"),
		"accent": Color("#E5B84B"),
		"roof_col": Color("#2D63A8"),
		"trim_col": Color("#F0C860"),
		"window_tint": Color("#75E2FF"),
		"torch_color": Color("#FFD35C"),
		"sun_tint": Color("#FFF9ED"),
		"shadow_tint": Color("#435478"),
		"has_moss": false,
		"has_gargoyles": false,
		"has_icicles": false,
		"has_runes": false,
		"has_halo_rings": false,
	},
	{
		"index": 5,
		"id": "obsidian",
		"name": "Obsidian & Brass",
		"biome": "Thunderhead Squall",
		"start_m": 1050.0,
		"gold_mult": 12.0,
		"grain_style": 5,
		"stone_base": Color("#363344"),
		"stone_hi": Color("#615B78"),
		"stone_lo": Color("#191722"),
		"mortar": Color("#0F0E16"),
		"accent": Color("#E29A3F"),
		"roof_col": Color("#8B5322"),
		"trim_col": Color("#E09E42"),
		"window_tint": Color("#FF8636"),
		"torch_color": Color("#5EE6FF"),
		"sun_tint": Color("#C2D4FF"),
		"shadow_tint": Color("#11101C"),
		"has_moss": false,
		"has_gargoyles": true,
		"has_icicles": false,
		"has_runes": false,
		"has_halo_rings": false,
	},
	{
		"index": 6,
		"id": "glacial",
		"name": "Glacial Alabaster",
		"biome": "Stratosphere Frost",
		"start_m": 1500.0,
		"gold_mult": 21.0,
		"grain_style": 6,
		"stone_base": Color("#A9D8F0"),
		"stone_hi": Color("#E8FAFF"),
		"stone_lo": Color("#5B8FB2"),
		"mortar": Color("#386588"),
		"accent": Color("#6BFFDF"),
		"roof_col": Color("#2E6D99"),
		"trim_col": Color("#CFF4FF"),
		"window_tint": Color("#70FFE8"),
		"torch_color": Color("#6BE8FF"),
		"sun_tint": Color("#DCF4FF"),
		"shadow_tint": Color("#1E385C"),
		"has_moss": false,
		"has_gargoyles": false,
		"has_icicles": true,
		"has_runes": false,
		"has_halo_rings": false,
	},
	{
		"index": 7,
		"id": "sunforged",
		"name": "Sunforged Gold",
		"biome": "Twilight Mesosphere",
		"start_m": 2050.0,
		"gold_mult": 36.0,
		"grain_style": 7,
		"stone_base": Color("#D9A438"),
		"stone_hi": Color("#FFE684"),
		"stone_lo": Color("#8C5B14"),
		"mortar": Color("#52330B"),
		"accent": Color("#3B78E8"),
		"roof_col": Color("#244A9E"),
		"trim_col": Color("#FFE175"),
		"window_tint": Color("#FFF199"),
		"torch_color": Color("#FFCC44"),
		"sun_tint": Color("#FFD699"),
		"shadow_tint": Color("#3C214A"),
		"has_moss": false,
		"has_gargoyles": false,
		"has_icicles": false,
		"has_runes": true,
		"has_halo_rings": false,
	},
	{
		"index": 8,
		"id": "starlight",
		"name": "Starlight Aetherium",
		"biome": "Aurora Thermosphere",
		"start_m": 2750.0,
		"gold_mult": 64.0,
		"grain_style": 8,
		"stone_base": Color("#35407A"),
		"stone_hi": Color("#697AC2"),
		"stone_lo": Color("#1B2147"),
		"mortar": Color("#142842"),
		"accent": Color("#4CFCE0"),
		"roof_col": Color("#1F6B7A"),
		"trim_col": Color("#5EFCE2"),
		"window_tint": Color("#56FFE2"),
		"torch_color": Color("#4BF5D0"),
		"sun_tint": Color("#A9FFE8"),
		"shadow_tint": Color("#0F1533"),
		"has_moss": false,
		"has_gargoyles": true,
		"has_icicles": false,
		"has_runes": true,
		"has_halo_rings": false,
	},
	{
		"index": 9,
		"id": "moonstone",
		"name": "Celestial Moonstone",
		"biome": "Orbital Exosphere",
		"start_m": 3600.0,
		"gold_mult": 115.0,
		"grain_style": 9,
		"stone_base": Color("#B8B2DB"),
		"stone_hi": Color("#EFEAFF"),
		"stone_lo": Color("#6C6396"),
		"mortar": Color("#403966"),
		"accent": Color("#B48EFF"),
		"roof_col": Color("#51408C"),
		"trim_col": Color("#E4DAFF"),
		"window_tint": Color("#C9A6FF"),
		"torch_color": Color("#B694FF"),
		"sun_tint": Color("#E8DCFF"),
		"shadow_tint": Color("#161230"),
		"has_moss": false,
		"has_gargoyles": false,
		"has_icicles": false,
		"has_runes": true,
		"has_halo_rings": true,
	},
	{
		"index": 10,
		"id": "nebula",
		"name": "Nebula Prismstone",
		"biome": "Astral Nebula",
		"start_m": 4650.0,
		"gold_mult": 210.0,
		"grain_style": 10,
		"stone_base": Color("#6B3B8E"),
		"stone_hi": Color("#C278F2"),
		"stone_lo": Color("#34184E"),
		"mortar": Color("#211238"),
		"accent": Color("#FF6CD6"),
		"roof_col": Color("#9A2D84"),
		"trim_col": Color("#FF94E4"),
		"window_tint": Color("#FF8AE2"),
		"torch_color": Color("#FF66CC"),
		"sun_tint": Color("#FFD1F5"),
		"shadow_tint": Color("#140924"),
		"has_moss": false,
		"has_gargoyles": false,
		"has_icicles": false,
		"has_runes": true,
		"has_halo_rings": true,
	},
	{
		"index": 11,
		"id": "eternity",
		"name": "Eternity Crownstone",
		"biome": "Celestial Veil",
		"start_m": 5400.0,
		"gold_mult": 390.0,
		"grain_style": 11,
		"stone_base": Color("#F5ECE0"),
		"stone_hi": Color("#FFFFFF"),
		"stone_lo": Color("#C6AD87"),
		"mortar": Color("#8B6E43"),
		"accent": Color("#FFD84D"),
		"roof_col": Color("#C99224"),
		"trim_col": Color("#FFE57F"),
		"window_tint": Color("#FFF5B8"),
		"torch_color": Color("#FFE266"),
		"sun_tint": Color("#FFF9DB"),
		"shadow_tint": Color("#2E2144"),
		"has_moss": false,
		"has_gargoyles": false,
		"has_icicles": false,
		"has_runes": true,
		"has_halo_rings": true,
	},
]

const HERALDRY_STYLES: Array[Dictionary] = [
	{
		"id": "crimson_lion",
		"name": "Crimson Lion",
		"primary": Color("#B8252E"),
		"secondary": Color("#F5C84B"),
		"trim": Color("#FFE285"),
		"emblem": "lion",
		"unlock_m": 0.0,
	},
	{
		"id": "azure_griffin",
		"name": "Azure Griffin",
		"primary": Color("#1F5CA8"),
		"secondary": Color("#E6F2FF"),
		"trim": Color("#7FD6FF"),
		"emblem": "griffin",
		"unlock_m": 100.0,
	},
	{
		"id": "emerald_stag",
		"name": "Emerald Stag",
		"primary": Color("#1D784E"),
		"secondary": Color("#F0D06B"),
		"trim": Color("#6DF2A8"),
		"emblem": "stag",
		"unlock_m": 450.0,
	},
	{
		"id": "obsidian_dragon",
		"name": "Obsidian Dragon",
		"primary": Color("#272133"),
		"secondary": Color("#FF6A38"),
		"trim": Color("#FFB24C"),
		"emblem": "dragon",
		"unlock_m": 1050.0,
	},
	{
		"id": "solar_phoenix",
		"name": "Solar Phoenix",
		"primary": Color("#C4571D"),
		"secondary": Color("#FFE86E"),
		"trim": Color("#FFF5B0"),
		"emblem": "phoenix",
		"unlock_m": 2050.0,
	},
	{
		"id": "astral_crown",
		"name": "Astral Crown",
		"primary": Color("#5A2E9C"),
		"secondary": Color("#5CFFE8"),
		"trim": Color("#FF94E4"),
		"emblem": "crown",
		"unlock_m": 3600.0,
	},
]

const WINDOW_STYLES: Array[Dictionary] = [
	{
		"id": "adaptive",
		"name": "Era Adaptive",
		"color": Color("#FFC966"),
		"core": Color("#FFF6D6"),
		"adaptive": true,
		"unlock_m": 0.0,
	},
	{
		"id": "hearth",
		"name": "Warm Candlelight",
		"color": Color("#FFAC38"),
		"core": Color("#FFF2C2"),
		"adaptive": false,
		"unlock_m": 0.0,
	},
	{
		"id": "sapphire",
		"name": "Arcane Sapphire",
		"color": Color("#3DCBFF"),
		"core": Color("#E0FAFF"),
		"adaptive": false,
		"unlock_m": 250.0,
	},
	{
		"id": "emerald",
		"name": "Alchemist Emerald",
		"color": Color("#38F09B"),
		"core": Color("#DEFFF0"),
		"adaptive": false,
		"unlock_m": 700.0,
	},
	{
		"id": "solar",
		"name": "Imperial Gold",
		"color": Color("#FFE04D"),
		"core": Color("#FFFDE0"),
		"adaptive": false,
		"unlock_m": 1500.0,
	},
	{
		"id": "starfire",
		"name": "Starfire Violet",
		"color": Color("#D07CFF"),
		"core": Color("#F8E5FF"),
		"adaptive": false,
		"unlock_m": 2750.0,
	},
]


static func get_loop_number(altitude_m: float) -> int:
	return int(floor(maxf(0.0, altitude_m) / LOOP_ALTITUDE_M)) + 1


static func get_cycle_altitude(altitude_m: float) -> float:
	return fposmod(maxf(0.0, altitude_m), LOOP_ALTITUDE_M)


static func get_era_index_for_altitude(altitude_m: float) -> int:
	var cyc: float = get_cycle_altitude(altitude_m)
	var chosen: int = 0
	for i in range(ERAS.size()):
		if cyc >= float(ERAS[i]["start_m"]):
			chosen = i
		else:
			break
	return chosen


static func get_era_for_altitude(altitude_m: float) -> Dictionary:
	return ERAS[get_era_index_for_altitude(altitude_m)]


static func get_era_by_index(idx: int) -> Dictionary:
	return ERAS[clampi(idx, 0, ERAS.size() - 1)]


static func get_next_era_altitude(altitude_m: float) -> float:
	var loop_idx: int = get_loop_number(altitude_m) - 1
	var cyc: float = get_cycle_altitude(altitude_m)
	for i in range(ERAS.size()):
		var sm: float = float(ERAS[i]["start_m"])
		if sm > cyc + 0.01:
			return float(loop_idx) * LOOP_ALTITUDE_M + sm
	return float(loop_idx + 1) * LOOP_ALTITUDE_M


static func get_era_progress(altitude_m: float) -> float:
	var idx: int = get_era_index_for_altitude(altitude_m)
	var cyc: float = get_cycle_altitude(altitude_m)
	var cur_start: float = float(ERAS[idx]["start_m"])
	var next_start: float = float(ERAS[idx + 1]["start_m"]) if idx + 1 < ERAS.size() else LOOP_ALTITUDE_M
	return clampf((cyc - cur_start) / maxf(1.0, next_start - cur_start), 0.0, 1.0)


static func get_heraldry(heraldry_id: String) -> Dictionary:
	for h in HERALDRY_STYLES:
		if String(h["id"]) == heraldry_id:
			return h
	return HERALDRY_STYLES[0]


static func get_window_style(style_id: String) -> Dictionary:
	for w in WINDOW_STYLES:
		if String(w["id"]) == style_id:
			return w
	return WINDOW_STYLES[0]
