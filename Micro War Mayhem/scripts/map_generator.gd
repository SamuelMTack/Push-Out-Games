class_name MapGenerator
extends RefCounted
## Procedural randomized tactical battlefield generator for Micro War Mayhem.
## Generates navigable Company of Heroes style maps across 3 biomes with
## Tank Traps, Rocky Mountains, Burnt-Out Tanks, Occupyable Buildings,
## Dirt Roads, 3 Victory Capture Sectors, and Allied/Axis HQ Bunkers.

const WORLD_W := 1260.0
const WORLD_H := 560.0

const BUILDING_ARCHETYPES: Array[Dictionary] = [
	{"kind": "farmhouse", "label": "STONE FARMHOUSE", "w": 76.0, "h": 50.0, "hp": 265.0, "cap": 4},
	{"kind": "pillbox", "label": "CONCRETE PILLBOX", "w": 56.0, "h": 44.0, "hp": 340.0, "cap": 3},
	{"kind": "ruin", "label": "RUINED TOWNHOUSE", "w": 80.0, "h": 54.0, "hp": 235.0, "cap": 5},
	{"kind": "radio", "label": "RADIO OUTPOST", "w": 62.0, "h": 46.0, "hp": 225.0, "cap": 3},
]


static func generate(seed_val: int = 0, forced_biome: int = -1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	var actual_seed: int = seed_val if seed_val != 0 else int(Time.get_ticks_usec() % 899999 + 100000)
	rng.seed = actual_seed

	var biome_idx: int = forced_biome
	if biome_idx < 0 or biome_idx >= UnitCatalog.BIOMES.size():
		biome_idx = rng.randi_range(0, UnitCatalog.BIOMES.size() - 1)
	var biome: Dictionary = UnitCatalog.BIOMES[biome_idx]

	var allied_hq_pos := Vector2(82.0, WORLD_H * 0.5)
	var axis_hq_pos := Vector2(WORLD_W - 82.0, WORLD_H * 0.5)

	# 3 Strategic Capture Sectors (North, Center, South) with randomized horizontal jitter
	var sectors: Array[Dictionary] = [
		{
			"id": 0,
			"label": "NORTH RIDGE",
			"pos": Vector2(rng.randf_range(470.0, 790.0), rng.randf_range(86.0, 134.0)),
			"radius": 52.0,
			"owner": -1,
			"progress": 0.0, # -100 Axis .. +100 Allied
		},
		{
			"id": 1,
			"label": "CROSSROADS",
			"pos": Vector2(rng.randf_range(565.0, 695.0), rng.randf_range(246.0, 314.0)),
			"radius": 56.0,
			"owner": -1,
			"progress": 0.0,
		},
		{
			"id": 2,
			"label": "SOUTH FLANK",
			"pos": Vector2(rng.randf_range(470.0, 790.0), rng.randf_range(426.0, 474.0)),
			"radius": 52.0,
			"owner": -1,
			"progress": 0.0,
		},
	]

	# Keep track of reserved circular clearance zones (pos, radius) so nothing overlaps!
	var reserved: Array[Dictionary] = [
		{"pos": allied_hq_pos, "r": 122.0},
		{"pos": axis_hq_pos, "r": 122.0},
	]
	for sec in sectors:
		reserved.append({"pos": sec["pos"], "r": 68.0})

	# Dirt Road polylines linking HQs through the sectors
	var roads: Array[PackedVector2Array] = [
		PackedVector2Array([
			allied_hq_pos + Vector2(30.0, 0.0),
			Vector2(310.0, WORLD_H * 0.5 + rng.randf_range(-40.0, 40.0)),
			sectors[1]["pos"],
			Vector2(950.0, WORLD_H * 0.5 + rng.randf_range(-40.0, 40.0)),
			axis_hq_pos - Vector2(30.0, 0.0),
		]),
		PackedVector2Array([
			Vector2(310.0, WORLD_H * 0.5),
			sectors[0]["pos"],
			Vector2(950.0, WORLD_H * 0.5),
		]),
		PackedVector2Array([
			Vector2(310.0, WORLD_H * 0.5),
			sectors[2]["pos"],
			Vector2(950.0, WORLD_H * 0.5),
		]),
	]

	# 1) OCCUPYABLE BUILDINGS (5 buildings across strategic lanes!)
	var buildings: Array[Dictionary] = []
	var b_zones: Array[Rect2] = [
		Rect2(250.0, 75.0, 175.0, 145.0),
		Rect2(835.0, 75.0, 175.0, 145.0),
		Rect2(250.0, 340.0, 175.0, 145.0),
		Rect2(835.0, 340.0, 175.0, 145.0),
		Rect2(500.0, 165.0, 260.0, 230.0),
	]
	var next_b_id: int = 1
	for z_idx in range(b_zones.size()):
		var zone: Rect2 = b_zones[z_idx]
		var arch: Dictionary = BUILDING_ARCHETYPES[rng.randi_range(0, BUILDING_ARCHETYPES.size() - 1)]
		var bw: float = float(arch["w"])
		var bh: float = float(arch["h"])
		var rad: float = maxf(bw, bh) * 0.62
		var placed: Vector2 = _find_clear_spot(rng, zone, rad + 18.0, reserved)
		if placed == Vector2.ZERO:
			continue
		reserved.append({"pos": placed, "r": rad + 22.0})
		buildings.append({
			"id": next_b_id,
			"kind": str(arch["kind"]),
			"label": str(arch["label"]),
			"pos": placed,
			"size": Vector2(bw, bh),
			"rect": Rect2(placed - Vector2(bw * 0.5, bh * 0.5), Vector2(bw, bh)),
			"hp": float(arch["hp"]),
			"max_hp": float(arch["hp"]),
			"capacity": int(arch["cap"]),
			"team": -1,
			"occupants": [],
			"destroyed": false,
			"flash": 0.0,
		})
		next_b_id += 1

	# 2) ROCKY MOUNTAINS / IMPASSABLE RIDGES (3 to 4 crags blocking LOS & movement)
	var obstacles: Array[Dictionary] = []
	var next_obs_id: int = 1
	var mtn_count: int = rng.randi_range(3, 4)
	var mtn_zone := Rect2(240.0, 70.0, WORLD_W - 480.0, WORLD_H - 140.0)
	for _m in range(mtn_count):
		var rad: float = rng.randf_range(34.0, 48.0)
		var pos: Vector2 = _find_clear_spot(rng, mtn_zone, rad + 22.0, reserved)
		if pos == Vector2.ZERO:
			continue
		reserved.append({"pos": pos, "r": rad + 28.0})
		var verts: PackedVector2Array = _make_mountain_poly(rng, rad)
		var inner_verts: PackedVector2Array = PackedVector2Array()
		for v in verts:
			inner_verts.append(v * 0.56 + Vector2(-4.0, -4.0))
		obstacles.append({
			"id": next_obs_id,
			"kind": &"mountain",
			"pos": pos,
			"radius": rad * 0.90,
			"angle": 0.0,
			"blocks_los": true,
			"blocks_grenade": true,
			"cover_type": &"heavy",
			"poly": verts,
			"inner_poly": inner_verts,
		})
		next_obs_id += 1

	# 3) BURNT-OUT TANK WRECKS (4 charred hulks providing Heavy Cover + LOS block + smoke)
	var tank_count: int = rng.randi_range(4, 5)
	var mid_zone := Rect2(215.0, 62.0, WORLD_W - 430.0, WORLD_H - 124.0)
	for _t in range(tank_count):
		var rad: float = 27.0
		var pos: Vector2 = _find_clear_spot(rng, mid_zone, rad + 18.0, reserved)
		if pos == Vector2.ZERO:
			continue
		reserved.append({"pos": pos, "r": rad + 24.0})
		obstacles.append({
			"id": next_obs_id,
			"kind": &"tank_wreck",
			"pos": pos,
			"radius": 24.0,
			"angle": rng.randf_range(-PI, PI),
			"turret_angle": rng.randf_range(-PI, PI),
			"blocks_los": true,
			"blocks_grenade": false,
			"cover_type": &"heavy",
			"smoke_phase": rng.randf_range(0.0, TAU),
		})
		next_obs_id += 1

	# 4) TANK TRAPS & SANDBAG BARRICADES (8 to 10 tactical cover clusters!)
	var trap_count: int = rng.randi_range(8, 10)
	var trap_zone := Rect2(185.0, 56.0, WORLD_W - 370.0, WORLD_H - 112.0)
	for i_t in range(trap_count):
		var rad: float = 19.0
		var pos: Vector2 = Vector2.ZERO
		# Place first 3 traps strategically near the 3 capture sectors for juicy CoH cover fights!
		if i_t < 3:
			var sec_p: Vector2 = sectors[i_t]["pos"]
			for _attempt in range(18):
				var ang: float = rng.randf_range(0.0, TAU)
				var cand: Vector2 = sec_p + Vector2(cos(ang), sin(ang)) * rng.randf_range(56.0, 82.0)
				if trap_zone.has_point(cand) and _is_clear(cand, rad + 10.0, reserved, 2):
					pos = cand
					break
		if pos == Vector2.ZERO:
			pos = _find_clear_spot(rng, trap_zone, rad + 12.0, reserved)
		if pos == Vector2.ZERO:
			continue
		reserved.append({"pos": pos, "r": rad + 18.0})
		obstacles.append({
			"id": next_obs_id,
			"kind": &"tank_trap",
			"pos": pos,
			"radius": 17.5,
			"angle": rng.randf_range(-PI, PI),
			"blocks_los": false,
			"blocks_grenade": false,
			"cover_type": &"light",
			"is_sandbag": rng.randf() < 0.42,
		})
		next_obs_id += 1

	# Initial ambient battle craters
	var craters: Array[Dictionary] = []
	for _c in range(rng.randi_range(7, 12)):
		craters.append({
			"pos": Vector2(rng.randf_range(160.0, WORLD_W - 160.0), rng.randf_range(44.0, WORLD_H - 44.0)),
			"radius": rng.randf_range(10.0, 20.0),
			"alpha": rng.randf_range(0.32, 0.56),
		})

	return {
		"seed": actual_seed,
		"biome_idx": biome_idx,
		"biome": biome,
		"world_size": Vector2(WORLD_W, WORLD_H),
		"allied_hq": {
			"team": 0,
			"pos": allied_hq_pos,
			"rally": allied_hq_pos + Vector2(78.0, 0.0),
			"hp": 650.0,
			"max_hp": 650.0,
			"radius": 34.0,
			"flash": 0.0,
		},
		"axis_hq": {
			"team": 1,
			"pos": axis_hq_pos,
			"rally": axis_hq_pos - Vector2(78.0, 0.0),
			"hp": 650.0,
			"max_hp": 650.0,
			"radius": 34.0,
			"flash": 0.0,
		},
		"sectors": sectors,
		"roads": roads,
		"buildings": buildings,
		"obstacles": obstacles,
		"craters": craters,
	}


static func _find_clear_spot(rng: RandomNumberGenerator, zone: Rect2, min_r: float, reserved: Array[Dictionary]) -> Vector2:
	for _i in range(42):
		var cand := Vector2(
			rng.randf_range(zone.position.x, zone.position.x + zone.size.x),
			rng.randf_range(zone.position.y, zone.position.y + zone.size.y)
		)
		if _is_clear(cand, min_r, reserved, 0):
			return cand
	return Vector2.ZERO


static func _is_clear(cand: Vector2, min_r: float, reserved: Array[Dictionary], skip_sectors_from: int) -> bool:
	for idx in range(reserved.size()):
		var item: Dictionary = reserved[idx]
		var r: float = float(item["r"])
		if skip_sectors_from > 0 and idx >= 2 and idx <= 4:
			r *= 0.68
		if cand.distance_to(item["pos"] as Vector2) < (min_r + r):
			return false
	return true


static func _make_mountain_poly(rng: RandomNumberGenerator, base_r: float) -> PackedVector2Array:
	var count: int = rng.randi_range(7, 9)
	var pts := PackedVector2Array()
	for i in range(count):
		var a: float = (float(i) / float(count)) * TAU + rng.randf_range(-0.14, 0.14)
		var r: float = base_r * rng.randf_range(0.78, 1.12)
		pts.append(Vector2(cos(a) * r, sin(a) * r * 0.86))
	return pts
