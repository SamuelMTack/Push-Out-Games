class_name LevelGenerator
extends RefCounted
## Seeded procedural 3D arena-dungeon generator for Shatter Sector.
## Generates guaranteed-connected rooms, wide 2-tile corridors, flanking loops,
## pillars, waist-high tactical cover crates, optional hazard grates,
## vertex-lit batched ArrayMeshes (GL-Compatibility safe), greedy-meshed BoxShape3D
## wall collisions (zero seam snagging), dynamic light hints, and an animated Exit Portal.

const CELL_SIZE := 3.2
const CELL_WALL := 0
const CELL_ROOM := 1
const CELL_CORRIDOR := 2
const CELL_HAZARD := 3
const CELL_PILLAR := 4


class GeneratedLevel:
	var root: Node3D
	var seed_value: int = 0
	var level_index: int = 0
	var grid_w: int = 27
	var grid_h: int = 27
	var cell_size: float = CELL_SIZE
	var wall_height: float = 4.0
	var grid: PackedByteArray = PackedByteArray()
	var explored: PackedByteArray = PackedByteArray()
	var rooms: Array[Rect2i] = []
	var start_room_idx: int = 0
	var exit_room_idx: int = 0
	var armory_room_indices: Array[int] = []
	var player_spawn: Vector3 = Vector3.ZERO
	var player_spawn_yaw: float = 0.0
	var portal_pos: Vector3 = Vector3.ZERO
	var portal_node: Node3D
	var portal_ring_outer: MeshInstance3D
	var portal_ring_inner: MeshInstance3D
	var portal_core: MeshInstance3D
	var portal_beam: MeshInstance3D
	var portal_mat_ring: StandardMaterial3D
	var portal_mat_core: StandardMaterial3D
	var portal_mat_beam: StandardMaterial3D
	var hazard_material: StandardMaterial3D
	var enemy_spawns: Array[Dictionary] = []
	var weapon_spawns: Array[Dictionary] = []
	var powerup_spawns: Array[Dictionary] = []
	var light_positions: Array[Vector3] = []
	var crate_positions: Array[Vector3] = []

	func get_cell(gx: int, gy: int) -> int:
		if gx < 0 or gy < 0 or gx >= grid_w or gy >= grid_h:
			return CELL_WALL
		return int(grid[gy * grid_w + gx])

	func set_cell(gx: int, gy: int, val: int) -> void:
		if gx < 0 or gy < 0 or gx >= grid_w or gy >= grid_h:
			return
		grid[gy * grid_w + gx] = val

	func is_walkable(gx: int, gy: int) -> bool:
		var c: int = get_cell(gx, gy)
		return c == CELL_ROOM or c == CELL_CORRIDOR or c == CELL_HAZARD

	func grid_to_world(gx: int, gy: int, y: float = 0.0) -> Vector3:
		return Vector3((float(gx) + 0.5) * cell_size, y, (float(gy) + 0.5) * cell_size)

	func world_to_grid(pos: Vector3) -> Vector2i:
		return Vector2i(int(floorf(pos.x / cell_size)), int(floorf(pos.z / cell_size)))

	func mark_explored_around(world_pos: Vector3, radius_cells: int = 4) -> void:
		var c: Vector2i = world_to_grid(world_pos)
		var r2: int = radius_cells * radius_cells
		for dy in range(-radius_cells, radius_cells + 1):
			var ny: int = c.y + dy
			if ny < 0 or ny >= grid_h:
				continue
			for dx in range(-radius_cells, radius_cells + 1):
				var nx: int = c.x + dx
				if nx < 0 or nx >= grid_w:
					continue
				if dx * dx + dy * dy <= r2:
					explored[ny * grid_w + nx] = 1

	func is_on_hazard(world_pos: Vector3) -> bool:
		var g: Vector2i = world_to_grid(world_pos)
		return get_cell(g.x, g.y) == CELL_HAZARD

	func set_portal_unlocked(unlocked: bool) -> void:
		if portal_mat_ring == null or portal_mat_core == null:
			return
		if unlocked:
			portal_mat_ring.albedo_color = Color("#42F58D")
			portal_mat_ring.emission = Color("#42F58D")
			portal_mat_ring.emission_energy_multiplier = 2.6
			portal_mat_core.albedo_color = Color(0.28, 1.0, 0.72, 0.72)
			portal_mat_core.emission = Color("#88FFD0")
			portal_mat_core.emission_energy_multiplier = 2.4
			if portal_mat_beam != null:
				portal_mat_beam.albedo_color = Color(0.26, 1.0, 0.65, 0.24)
		else:
			portal_mat_ring.albedo_color = Color("#FF3355")
			portal_mat_ring.emission = Color("#FF2244")
			portal_mat_ring.emission_energy_multiplier = 1.6
			portal_mat_core.albedo_color = Color(0.75, 0.08, 0.16, 0.48)
			portal_mat_core.emission = Color("#AA1128")
			portal_mat_core.emission_energy_multiplier = 1.1
			if portal_mat_beam != null:
				portal_mat_beam.albedo_color = Color(1.0, 0.18, 0.30, 0.09)


static func generate(level_index: int, level_data: FpsLevelData, seed_val: int, textures: Dictionary = {}) -> GeneratedLevel:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var gl := GeneratedLevel.new()
	gl.seed_value = seed_val
	gl.level_index = level_index
	gl.grid_w = clampi(level_data.grid_size, 21, 55)
	gl.grid_h = clampi(level_data.grid_size, 21, 55)
	gl.wall_height = level_data.wall_height
	gl.grid.resize(gl.grid_w * gl.grid_h)
	gl.grid.fill(CELL_WALL)
	gl.explored.resize(gl.grid_w * gl.grid_h)
	gl.explored.fill(0)

	# 1. Place Start Safe Room in a randomized corner quadrant
	var start_w: int = 4
	var start_h: int = 4
	var qx: int = rng.randi_range(0, 1)
	var qy: int = rng.randi_range(0, 1)
	var sx: int = rng.randi_range(2, 5) if qx == 0 else rng.randi_range(gl.grid_w - start_w - 5, gl.grid_w - start_w - 2)
	var sy: int = rng.randi_range(2, 5) if qy == 0 else rng.randi_range(gl.grid_h - start_h - 5, gl.grid_h - start_h - 2)
	var start_rect := Rect2i(sx, sy, start_w, start_h)
	gl.rooms.append(start_rect)
	_carve_room(gl, start_rect)
	gl.start_room_idx = 0

	# 2. Place remaining procedural rooms with guaranteed wall buffer
	var desired: int = clampi(level_data.target_rooms, 5, 16)
	var max_attempts: int = 380
	for _attempt in range(max_attempts):
		if gl.rooms.size() >= desired:
			break
		var rw: int = rng.randi_range(4, 7)
		var rh: int = rng.randi_range(4, 7)
		# Give occasional grand arena room for thrilling gunfights
		if gl.rooms.size() == desired - 1 or (gl.rooms.size() == 3 and level_index >= 2):
			rw = rng.randi_range(6, 8)
			rh = rng.randi_range(6, 8)
		var rx: int = rng.randi_range(2, gl.grid_w - rw - 2)
		var ry: int = rng.randi_range(2, gl.grid_h - rh - 2)
		var cand := Rect2i(rx, ry, rw, rh)
		var padded: Rect2i = cand.grow(2)
		var overlap: bool = false
		for existing in gl.rooms:
			if padded.intersects(existing):
				overlap = true
				break
		if not overlap:
			gl.rooms.append(cand)
			_carve_room(gl, cand)

	# Safety fallback if sparse padding resulted in fewer than 4 rooms
	if gl.rooms.size() < 4:
		for _fb in range(120):
			if gl.rooms.size() >= 5:
				break
			var cand := Rect2i(rng.randi_range(2, gl.grid_w - 6), rng.randi_range(2, gl.grid_h - 6), 4, 4)
			var padded: Rect2i = cand.grow(1)
			var ov: bool = false
			for existing in gl.rooms:
				if padded.intersects(existing):
					ov = true
					break
			if not ov:
				gl.rooms.append(cand)
				_carve_room(gl, cand)

	# 3. Connect all rooms via Prim's Minimum Spanning Tree (wide 2-tile corridors!)
	var n_rooms: int = gl.rooms.size()
	var in_tree: Array[bool] = []
	in_tree.resize(n_rooms)
	in_tree.fill(false)
	in_tree[0] = true
	var edges: Array[Vector2i] = []
	var deg: Array[int] = []
	deg.resize(n_rooms)
	deg.fill(0)

	for _step in range(n_rooms - 1):
		var best_u: int = -1
		var best_v: int = -1
		var best_d: float = 1e9
		for u in range(n_rooms):
			if not in_tree[u]:
				continue
			var cu: Vector2 = Vector2(_room_center(gl.rooms[u]))
			for v in range(n_rooms):
				if in_tree[v]:
					continue
				var cv: Vector2 = Vector2(_room_center(gl.rooms[v]))
				var d: float = cu.distance_squared_to(cv)
				if d < best_d:
					best_d = d
					best_u = u
					best_v = v
		if best_u >= 0 and best_v >= 0:
			in_tree[best_v] = true
			edges.append(Vector2i(best_u, best_v))
			deg[best_u] += 1
			deg[best_v] += 1
			_carve_corridor(gl, _room_center(gl.rooms[best_u]), _room_center(gl.rooms[best_v]), rng.randf() < 0.5)

	# 4. Add flanking loop corridors between nearby non-linked rooms
	var pair_cands: Array[Dictionary] = []
	for u in range(n_rooms):
		for v in range(u + 1, n_rooms):
			if edges.has(Vector2i(u, v)) or edges.has(Vector2i(v, u)):
				continue
			var d: float = Vector2(_room_center(gl.rooms[u])).distance_to(Vector2(_room_center(gl.rooms[v])))
			pair_cands.append({"u": u, "v": v, "d": d})
	pair_cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d"]) < float(b["d"]))
	var loops_added: int = 0
	for p in pair_cands:
		if loops_added >= level_data.loop_corridors:
			break
		var u: int = int(p["u"])
		var v: int = int(p["v"])
		_carve_corridor(gl, _room_center(gl.rooms[u]), _room_center(gl.rooms[v]), rng.randf() < 0.5)
		deg[u] += 1
		deg[v] += 1
		loops_added += 1

	# 5. BFS distance map from start room center -> guarantees reachability & finds farthest Exit/Boss Sanctum
	var start_c: Vector2i = _room_center(gl.rooms[0])
	var dist_map: PackedInt32Array = _bfs_distances(gl, start_c)
	var far_idx: int = 0
	var far_d: int = -1
	var nearest_idx: int = 1 if n_rooms > 1 else 0
	var near_d: int = 999999
	for i in range(1, n_rooms):
		var rc: Vector2i = _room_center(gl.rooms[i])
		var d: int = dist_map[rc.y * gl.grid_w + rc.x]
		if d < 0:
			# Defensive re-link if anything ever got isolated
			_carve_corridor(gl, start_c, rc, true)
			dist_map = _bfs_distances(gl, start_c)
			d = dist_map[rc.y * gl.grid_w + rc.x]
		if d > far_d:
			far_d = d
			far_idx = i
		if d < near_d:
			near_d = d
			nearest_idx = i
	gl.exit_room_idx = far_idx

	# Pick Armory room(s): nearest room gets guaranteed starter weapon upgrade, plus 1 mid room
	if nearest_idx != 0:
		gl.armory_room_indices.append(nearest_idx)
	for i in range(1, n_rooms):
		if i != far_idx and i != nearest_idx and gl.armory_room_indices.size() < 2:
			if deg[i] <= 2 or i == n_rooms / 2:
				gl.armory_room_indices.append(i)

	# 6. Compute Player Spawn & orient player directly toward open exit corridor!
	gl.player_spawn = gl.grid_to_world(start_c.x, start_c.y, 0.05)
	gl.player_spawn_yaw = _compute_spawn_yaw(gl, gl.rooms[0], start_c)
	var exit_c: Vector2i = _room_center(gl.rooms[gl.exit_room_idx])
	gl.portal_pos = gl.grid_to_world(exit_c.x, exit_c.y, 0.0)

	# 7. Decorate rooms with pillars, hazard grates, and waist-high cover crates
	var crate_cells: Dictionary = {}
	for ri in range(n_rooms):
		var r: Rect2i = gl.rooms[ri]
		var is_start: bool = (ri == gl.start_room_idx)
		var is_exit: bool = (ri == gl.exit_room_idx)
		var rc: Vector2i = _room_center(r)

		# Symmetric interior pillars inside large rooms (never touching walls/corridor mouths)
		if not is_start and r.size.x >= 6 and r.size.y >= 6:
			var p_coords: Array[Vector2i] = [
				Vector2i(r.position.x + 1, r.position.y + 1),
				Vector2i(r.end.x - 2, r.position.y + 1),
				Vector2i(r.position.x + 1, r.end.y - 2),
				Vector2i(r.end.x - 2, r.end.y - 2),
			]
			for pc in p_coords:
				if pc == rc or _is_near_corridor(gl, pc, 1):
					continue
				if is_exit or rng.randf() < 0.72:
					gl.set_cell(pc.x, pc.y, CELL_PILLAR)

		# Optional glowing hazard grates inside mid/large combat rooms (safe walkable perimeter always!)
		if level_data.has_hazard_tiles and not is_start and not is_exit and r.size.x >= 5 and r.size.y >= 5:
			if rng.randf() < 0.62:
				for hy in range(r.position.y + 2, r.end.y - 2):
					for hx in range(r.position.x + 2, r.end.x - 2):
						if gl.get_cell(hx, hy) == CELL_ROOM and rng.randf() < 0.78:
							gl.set_cell(hx, hy, CELL_HAZARD)

		# Waist-high cover crates (shoot over / jump onto)
		if not is_start and r.size.x >= 4 and r.size.y >= 4:
			var want_crates: int = rng.randi_range(1, 3) if rng.randf() < level_data.cover_density + 0.25 else 0
			for _ci in range(want_crates * 4):
				if want_crates <= 0:
					break
				var cx: int = rng.randi_range(r.position.x + 1, r.end.x - 2)
				var cy: int = rng.randi_range(r.position.y + 1, r.end.y - 2)
				var cp := Vector2i(cx, cy)
				if gl.get_cell(cx, cy) != CELL_ROOM:
					continue
				if is_exit and cp.distance_to(rc) < 2.1:
					continue
				if _is_near_corridor(gl, cp, 1) or crate_cells.has(cp):
					continue
				crate_cells[cp] = true
				gl.crate_positions.append(gl.grid_to_world(cx, cy, 0.0) + Vector3(rng.randf_range(-0.35, 0.35), 0.0, rng.randf_range(-0.35, 0.35)))
				want_crates -= 1

	# 8. Populate Light Hint Positions (every room center + spaced corridor points)
	for ri in range(n_rooms):
		var rc: Vector2i = _room_center(gl.rooms[ri])
		gl.light_positions.append(gl.grid_to_world(rc.x, rc.y, gl.wall_height - 0.55))

	# 9. Populate Guaranteed Weapon Drops
	var drop_guns: PackedStringArray = level_data.weapon_drop_ids
	for gi in range(drop_guns.size()):
		var wid: String = String(drop_guns[gi])
		var target_ri: int = gl.start_room_idx
		if gi == 0 and n_rooms > 1:
			# Put the level's signature new weapon near the edge of the start room or first connected room!
			target_ri = nearest_idx
		elif gl.armory_room_indices.size() > 0:
			target_ri = gl.armory_room_indices[gi % gl.armory_room_indices.size()]
		else:
			target_ri = clampi(1 + (gi % maxi(1, n_rooms - 1)), 0, n_rooms - 1)
		var wpos: Vector3 = _pick_free_room_pos(gl, gl.rooms[target_ri], crate_cells, rng, gl.portal_pos, 2.5)
		gl.weapon_spawns.append({"pos": wpos, "weapon_id": wid})

	# Also place a small starter shield or gun bonus right inside the Start Room on Level 1 & higher!
	var start_bonus_pos: Vector3 = _pick_free_room_pos(gl, gl.rooms[0], crate_cells, rng, gl.player_spawn, 2.2)
	gl.powerup_spawns.append({"pos": start_bonus_pos, "powerup_id": "armor"})

	# 10. Populate Power-Ups (mix of timed super buffs + instant medkit/armor/ammo)
	var super_pool: Array[String] = PowerupDatabase.TIMED_IDS.duplicate()
	var support_pool: Array[String] = ["medkit", "armor", "ammo"]
	var total_pups: int = maxi(3, level_data.powerup_count)
	for pi in range(total_pups):
		var ri: int = 1 + ((pi * 3 + rng.randi_range(0, 1)) % maxi(1, n_rooms - 1))
		var pid: String = ""
		if pi % 2 == 0:
			pid = super_pool[(level_index + pi / 2 + rng.randi_range(0, super_pool.size() - 1)) % super_pool.size()]
		else:
			pid = support_pool[pi % support_pool.size()]
		var ppos: Vector3 = _pick_free_room_pos(gl, gl.rooms[ri], crate_cells, rng, gl.portal_pos, 2.4)
		gl.powerup_spawns.append({"pos": ppos, "powerup_id": pid})

	# Always place a Medkit + Ammo Satchel in or near the Boss Sanctum if this level has a boss
	if level_data.has_boss:
		var er: Rect2i = gl.rooms[gl.exit_room_idx]
		gl.powerup_spawns.append({
			"pos": _pick_free_room_pos(gl, er, crate_cells, rng, gl.portal_pos, 3.0),
			"powerup_id": "medkit",
		})
		gl.powerup_spawns.append({
			"pos": _pick_free_room_pos(gl, er, crate_cells, rng, gl.portal_pos, 3.2),
			"powerup_id": "ammo",
		})

	# 11. Populate Enemy Spawns (safe distance from spawn, strong presence of level's flagship enemy!)
	var roster: PackedInt32Array = level_data.enemy_slots
	if roster.is_empty():
		roster = PackedInt32Array([level_index % 10])
	var target_enemies: int = maxi(4, level_data.enemy_count)
	var placed_positions: Array[Vector3] = []

	# Boss spawn in exit sanctum
	if level_data.has_boss:
		var boss_pos: Vector3 = gl.portal_pos + Vector3(0.0, 0.0, 0.0)
		# Offset slightly in front of portal toward room entry
		var offset_dir: Vector3 = (gl.player_spawn - gl.portal_pos)
		offset_dir.y = 0.0
		if offset_dir.length() > 0.1:
			offset_dir = offset_dir.normalized()
			var cand_b: Vector3 = gl.portal_pos + offset_dir * 2.2
			var cg: Vector2i = gl.world_to_grid(cand_b)
			if gl.is_walkable(cg.x, cg.y):
				boss_pos = cand_b
		gl.enemy_spawns.append({
			"pos": boss_pos,
			"room_idx": gl.exit_room_idx,
			"is_boss": true,
			"slot": clampi(level_data.boss_enemy_slot, 0, 9),
			"boss_title": level_data.boss_title,
		})
		placed_positions.append(boss_pos)

	for ei in range(target_enemies):
		var ri: int = 1 + (ei % maxi(1, n_rooms - 1))
		if n_rooms > 2 and rng.randf() < 0.35:
			ri = rng.randi_range(1, n_rooms - 1)
		var r: Rect2i = gl.rooms[ri]
		var chosen := Vector3.ZERO
		var ok: bool = false
		for _try in range(24):
			var gx: int = rng.randi_range(r.position.x, r.end.x - 1)
			var gy: int = rng.randi_range(r.position.y, r.end.y - 1)
			if gl.get_cell(gx, gy) != CELL_ROOM:
				continue
			if crate_cells.has(Vector2i(gx, gy)):
				continue
			var wp: Vector3 = gl.grid_to_world(gx, gy, 0.0) + Vector3(rng.randf_range(-0.65, 0.65), 0.0, rng.randf_range(-0.65, 0.65))
			if wp.distance_to(gl.player_spawn) < 9.5:
				continue
			var too_close: bool = false
			for prev in placed_positions:
				if wp.distance_to(prev) < 1.85:
					too_close = true
					break
			if not too_close:
				chosen = wp
				ok = true
				break
		if not ok:
			var rc: Vector2i = _room_center(r)
			chosen = gl.grid_to_world(rc.x, rc.y, 0.0)
			if chosen.distance_to(gl.player_spawn) < 6.0 and n_rooms > 1:
				var ec: Vector2i = _room_center(gl.rooms[gl.exit_room_idx])
				chosen = gl.grid_to_world(ec.x, ec.y, 0.0)
		var slot: int = level_data.flagship_enemy_slot if ei < maxi(2, target_enemies / 3) else int(roster[rng.randi_range(0, roster.size() - 1)])
		gl.enemy_spawns.append({
			"pos": chosen,
			"room_idx": ri,
			"is_boss": false,
			"slot": clampi(slot, 0, 9),
			"boss_title": "",
		})
		placed_positions.append(chosen)

	# 12. Build batched 3D meshes, greedy BoxShape3D colliders, ceiling lamp fixtures & Exit Portal
	gl.root = _build_geometry(gl, level_index, level_data, rng, textures)
	gl.mark_explored_around(gl.player_spawn, 5)
	return gl


static func _room_center(r: Rect2i) -> Vector2i:
	return Vector2i(r.position.x + r.size.x / 2, r.position.y + r.size.y / 2)


static func _carve_room(gl: GeneratedLevel, r: Rect2i) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			gl.set_cell(x, y, CELL_ROOM)


static func _carve_corridor(gl: GeneratedLevel, a: Vector2i, b: Vector2i, horiz_first: bool) -> void:
	var x: int = a.x
	var y: int = a.y
	if horiz_first:
		while x != b.x:
			_carve_corr_brush(gl, x, y)
			x += 1 if b.x > x else -1
		while y != b.y:
			_carve_corr_brush(gl, x, y)
			y += 1 if b.y > y else -1
	else:
		while y != b.y:
			_carve_corr_brush(gl, x, y)
			y += 1 if b.y > y else -1
		while x != b.x:
			_carve_corr_brush(gl, x, y)
			x += 1 if b.x > x else -1
	_carve_corr_brush(gl, b.x, b.y)


static func _carve_corr_brush(gl: GeneratedLevel, cx: int, cy: int) -> void:
	# 2x2 wide brush creates comfortable 6.4m arena corridors with smooth turning
	for dy in range(2):
		for dx in range(2):
			var nx: int = clampi(cx + dx, 1, gl.grid_w - 2)
			var ny: int = clampi(cy + dy, 1, gl.grid_h - 2)
			if gl.get_cell(nx, ny) == CELL_WALL:
				gl.set_cell(nx, ny, CELL_CORRIDOR)


static func _is_near_corridor(gl: GeneratedLevel, p: Vector2i, dist: int) -> bool:
	for dy in range(-dist, dist + 1):
		for dx in range(-dist, dist + 1):
			if gl.get_cell(p.x + dx, p.y + dy) == CELL_CORRIDOR:
				return true
	return false


static func _bfs_distances(gl: GeneratedLevel, start: Vector2i) -> PackedInt32Array:
	var total: int = gl.grid_w * gl.grid_h
	var dist := PackedInt32Array()
	dist.resize(total)
	dist.fill(-1)
	var queue: Array[Vector2i] = [start]
	dist[start.y * gl.grid_w + start.x] = 0
	var head: int = 0
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		var cd: int = dist[cur.y * gl.grid_w + cur.x]
		for d in dirs:
			var nx: int = cur.x + d.x
			var ny: int = cur.y + d.y
			if nx < 0 or ny < 0 or nx >= gl.grid_w or ny >= gl.grid_h:
				continue
			var idx: int = ny * gl.grid_w + nx
			if dist[idx] >= 0:
				continue
			if gl.is_walkable(nx, ny):
				dist[idx] = cd + 1
				queue.append(Vector2i(nx, ny))
	return dist


static func _compute_spawn_yaw(gl: GeneratedLevel, start_room: Rect2i, start_c: Vector2i) -> float:
	# Point camera straight at the nearest corridor opening exiting the start room
	var best_dir := Vector2(0.0, -1.0)
	var found: bool = false
	for x in range(start_room.position.x, start_room.end.x):
		if gl.get_cell(x, start_room.position.y - 1) == CELL_CORRIDOR:
			best_dir = Vector2(float(x - start_c.x), float(start_room.position.y - 1 - start_c.y))
			found = true
			break
		if gl.get_cell(x, start_room.end.y) == CELL_CORRIDOR:
			best_dir = Vector2(float(x - start_c.x), float(start_room.end.y - start_c.y))
			found = true
			break
	if not found:
		for y in range(start_room.position.y, start_room.end.y):
			if gl.get_cell(start_room.position.x - 1, y) == CELL_CORRIDOR:
				best_dir = Vector2(float(start_room.position.x - 1 - start_c.x), float(y - start_c.y))
				found = true
				break
			if gl.get_cell(start_room.end.x, y) == CELL_CORRIDOR:
				best_dir = Vector2(float(start_room.end.x - start_c.x), float(y - start_c.y))
				found = true
				break
	# Godot forward is -Z: yaw 0 looks along (0, 0, -1)
	return atan2(-best_dir.x, -best_dir.y)


static func _pick_free_room_pos(gl: GeneratedLevel, r: Rect2i, crate_cells: Dictionary, rng: RandomNumberGenerator, avoid: Vector3, min_avoid: float) -> Vector3:
	for _t in range(24):
		var gx: int = rng.randi_range(r.position.x, r.end.x - 1)
		var gy: int = rng.randi_range(r.position.y, r.end.y - 1)
		if gl.get_cell(gx, gy) != CELL_ROOM:
			continue
		if crate_cells.has(Vector2i(gx, gy)):
			continue
		var wp: Vector3 = gl.grid_to_world(gx, gy, 0.0)
		if wp.distance_to(avoid) >= min_avoid:
			return wp
	var rc: Vector2i = _room_center(r)
	return gl.grid_to_world(rc.x, rc.y, 0.0)


static func _is_special_room_cell(gl: GeneratedLevel, gx: int, gy: int) -> bool:
	var p := Vector2i(gx, gy)
	if gl.rooms[gl.exit_room_idx].grow(1).has_point(p):
		return true
	for ai in gl.armory_room_indices:
		if gl.rooms[ai].grow(1).has_point(p):
			return true
	return false


static func _vertex_light_at(gl: GeneratedLevel, wx: float, wz: float, is_corr: bool) -> float:
	var best: float = 0.0
	for lp in gl.light_positions:
		var dx: float = wx - lp.x
		var dz: float = wz - lp.z
		var d2: float = dx * dx + dz * dz
		var fall: float = 1.0 / (1.0 + d2 * 0.011)
		if fall > best:
			best = fall
	var base: float = 0.56 if is_corr else 0.70
	return clampf(base + best * 0.52, 0.50, 1.18)


static func _add_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, c0: Color, c1: Color, c2: Color, c3: Color, uv0: Vector2, uv1: Vector2, uv2: Vector2, uv3: Vector2) -> void:
	# Godot 4 front faces use CLOCKWISE winding: (v1 - v0).cross(v2 - v0).dot(n) < 0.
	if (p1 - p0).cross(p2 - p0).dot(n) <= 0.0:
		st.set_normal(n)
		st.set_color(c0); st.set_uv(uv0); st.add_vertex(p0)
		st.set_color(c1); st.set_uv(uv1); st.add_vertex(p1)
		st.set_color(c2); st.set_uv(uv2); st.add_vertex(p2)

		st.set_normal(n)
		st.set_color(c0); st.set_uv(uv0); st.add_vertex(p0)
		st.set_color(c2); st.set_uv(uv2); st.add_vertex(p2)
		st.set_color(c3); st.set_uv(uv3); st.add_vertex(p3)
	else:
		st.set_normal(n)
		st.set_color(c0); st.set_uv(uv0); st.add_vertex(p0)
		st.set_color(c3); st.set_uv(uv3); st.add_vertex(p3)
		st.set_color(c2); st.set_uv(uv2); st.add_vertex(p2)

		st.set_normal(n)
		st.set_color(c0); st.set_uv(uv0); st.add_vertex(p0)
		st.set_color(c2); st.set_uv(uv2); st.add_vertex(p2)
		st.set_color(c1); st.set_uv(uv1); st.add_vertex(p1)


static func _build_geometry(gl: GeneratedLevel, level_index: int, lv: FpsLevelData, rng: RandomNumberGenerator, textures: Dictionary = {}) -> Node3D:
	var root := Node3D.new()
	root.name = "GeneratedLevel_%02d" % (level_index + 1)

	var st_wall := SurfaceTool.new(); st_wall.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_acc := SurfaceTool.new(); st_acc.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_floor := SurfaceTool.new(); st_floor.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_ceil := SurfaceTool.new(); st_ceil.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_haz := SurfaceTool.new(); st_haz.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_lamp := SurfaceTool.new(); st_lamp.begin(Mesh.PRIMITIVE_TRIANGLES)

	var cs: float = gl.cell_size
	var wh: float = gl.wall_height
	var has_acc: bool = false
	var has_haz: bool = false
	var has_lamp: bool = false

	for gy in range(gl.grid_h):
		for gx in range(gl.grid_w):
			var cell: int = gl.get_cell(gx, gy)
			if cell == CELL_WALL or cell == CELL_PILLAR:
				continue

			var x0: float = float(gx) * cs
			var x1: float = x0 + cs
			var z0: float = float(gy) * cs
			var z1: float = z0 + cs
			var is_corr: bool = (cell == CELL_CORRIDOR)

			# Corner AO + baked room-center lighting for floor & ceiling
			var l00: float = _vertex_light_at(gl, x0, z0, is_corr) * _corner_ao(gl, gx, gy, -1, -1)
			var l10: float = _vertex_light_at(gl, x1, z0, is_corr) * _corner_ao(gl, gx, gy, 1, -1)
			var l11: float = _vertex_light_at(gl, x1, z1, is_corr) * _corner_ao(gl, gx, gy, 1, 1)
			var l01: float = _vertex_light_at(gl, x0, z1, is_corr) * _corner_ao(gl, gx, gy, -1, 1)

			# Slight warm/cool biome bounce tint on exit sanctum floor
			var floor_tint := Color.WHITE
			if gl.rooms[gl.exit_room_idx].has_point(Vector2i(gx, gy)):
				floor_tint = Color.WHITE.lerp(lv.accent_color.lightened(0.45), 0.16)

			# Floor quad (normal +Y, seen from above: (x0,z0)->(x1,z0)->(x1,z1)->(x0,z1))
			_add_quad(
				st_floor,
				Vector3(x0, 0.0, z0), Vector3(x1, 0.0, z0), Vector3(x1, 0.0, z1), Vector3(x0, 0.0, z1),
				Vector3.UP,
				floor_tint * l00, floor_tint * l10, floor_tint * l11, floor_tint * l01,
				Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)
			)

			# Ceiling quad (normal -Y, seen from below: (x0,z1)->(x1,z1)->(x1,z0)->(x0,z0))
			var cm: float = 0.86 if not is_corr else 0.72
			_add_quad(
				st_ceil,
				Vector3(x0, wh, z1), Vector3(x1, wh, z1), Vector3(x1, wh, z0), Vector3(x0, wh, z0),
				Vector3.DOWN,
				Color(l01 * cm, l01 * cm, l01 * cm), Color(l11 * cm, l11 * cm, l11 * cm),
				Color(l10 * cm, l10 * cm, l10 * cm), Color(l00 * cm, l00 * cm, l00 * cm),
				Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0)
			)

			# Optional glowing hazard grate overlay
			if cell == CELL_HAZARD:
				has_haz = true
				var pad: float = 0.14
				var hy: float = 0.025
				_add_quad(
					st_haz,
					Vector3(x0 + pad, hy, z0 + pad), Vector3(x1 - pad, hy, z0 + pad),
					Vector3(x1 - pad, hy, z1 - pad), Vector3(x0 + pad, hy, z1 - pad),
					Vector3.UP,
					Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE,
					Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)
				)

			# Exposed walls bordering solid tiles (CELL_WALL or CELL_PILLAR)
			var is_spec: bool = _is_special_room_cell(gl, gx, gy)
			var face_defs: Array = [
				# [nx, ny, p_bl, p_br, p_tr, p_tl, normal]
				[0, -1, Vector3(x0, 0.0, z0), Vector3(x1, 0.0, z0), Vector3(x1, wh, z0), Vector3(x0, wh, z0), Vector3(0, 0, 1)],
				[0, 1, Vector3(x1, 0.0, z1), Vector3(x0, 0.0, z1), Vector3(x0, wh, z1), Vector3(x1, wh, z1), Vector3(0, 0, -1)],
				[-1, 0, Vector3(x0, 0.0, z1), Vector3(x0, 0.0, z0), Vector3(x0, wh, z0), Vector3(x0, wh, z1), Vector3(1, 0, 0)],
				[1, 0, Vector3(x1, 0.0, z0), Vector3(x1, 0.0, z1), Vector3(x1, wh, z1), Vector3(x1, wh, z0), Vector3(-1, 0, 0)],
			]
			for fd in face_defs:
				var nb_x: int = gx + int(fd[0])
				var nb_y: int = gy + int(fd[1])
				var nb: int = gl.get_cell(nb_x, nb_y)
				if nb != CELL_WALL and nb != CELL_PILLAR:
					continue
				var use_accent: bool = false
				if nb == CELL_PILLAR:
					use_accent = true
				elif is_spec and ((gx + gy) % 2 == 0):
					use_accent = true
				elif ((gx * 7 + gy * 13 + int(fd[0]) * 3 + int(fd[1]) * 5) & 7) == 0 and rng.randf() < (lv.accent_wall_chance * 2.2 + 0.15):
					use_accent = true

				var p_bl: Vector3 = fd[2] as Vector3
				var p_br: Vector3 = fd[3] as Vector3
				var p_tr: Vector3 = fd[4] as Vector3
				var p_tl: Vector3 = fd[5] as Vector3
				var wn: Vector3 = fd[6] as Vector3

				var mid_l: float = _vertex_light_at(gl, (p_bl.x + p_br.x) * 0.5, (p_bl.z + p_br.z) * 0.5, is_corr)
				# Subtle directional side shading (N/S slightly brighter than E/W for instant Wolfenstein/DOOM depth read!)
				var dir_sh: float = 1.0 if absf(wn.z) > 0.5 else 0.87
				var bot_l: float = clampf(mid_l * dir_sh * 0.66, 0.34, 1.05)
				var top_l: float = clampf(mid_l * dir_sh * 0.90, 0.48, 1.18)
				var cb := Color(bot_l, bot_l, bot_l)
				var ct := Color(top_l, top_l, top_l)

				var target_st: SurfaceTool = st_acc if use_accent else st_wall
				if use_accent:
					has_acc = true
				# UV v=1 at bottom, v=0 at top so wainscoting/crowns/stripes orient upright!
				_add_quad(
					target_st,
					p_bl, p_br, p_tr, p_tl, wn,
					cb, cb, ct, ct,
					Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0)
				)

	# Glowing ceiling light strip panels centered in each room
	for lp in gl.light_positions:
		has_lamp = true
		var hw: float = 0.78
		var hd: float = 0.26
		var ly: float = wh - 0.03
		_add_quad(
			st_lamp,
			Vector3(lp.x - hw, ly, lp.z + hd), Vector3(lp.x + hw, ly, lp.z + hd),
			Vector3(lp.x + hw, ly, lp.z - hd), Vector3(lp.x - hw, ly, lp.z - hd),
			Vector3.DOWN,
			Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE,
			Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)
		)

	# Create StandardMaterial3Ds using this level's unique PNG textures
	var tex_wall: Texture2D = textures.get("wall", lv.wall_texture) as Texture2D
	if tex_wall == null:
		tex_wall = ImageUploadUtil.load_texture_from_path(lv.wall_texture_path, 1024)
	var tex_acc: Texture2D = textures.get("accent", lv.accent_texture) as Texture2D
	if tex_acc == null:
		tex_acc = ImageUploadUtil.load_texture_from_path(lv.accent_texture_path, 1024)
	var tex_floor: Texture2D = textures.get("floor", lv.floor_texture) as Texture2D
	if tex_floor == null:
		tex_floor = ImageUploadUtil.load_texture_from_path(lv.floor_texture_path, 1024)
	var tex_ceil: Texture2D = textures.get("ceiling", lv.ceiling_texture) as Texture2D
	if tex_ceil == null:
		tex_ceil = ImageUploadUtil.load_texture_from_path(lv.ceiling_texture_path, 1024)
	var tex_crate: Texture2D = textures.get("crate", null) as Texture2D
	if tex_crate == null:
		tex_crate = ImageUploadUtil.load_texture_from_path("res://assets/textures/crate.png", 1024)

	var mat_wall := _make_surface_mat(tex_wall, lv.wall_roughness, lv.wall_metallic, 0.0)
	var mat_acc := _make_surface_mat(tex_acc, maxf(0.25, lv.wall_roughness - 0.12), minf(0.65, lv.wall_metallic + 0.12), lv.accent_emission_energy)
	var mat_floor := _make_surface_mat(tex_floor, lv.floor_roughness, lv.wall_metallic * 0.6, 0.05)
	var mat_ceil := _make_surface_mat(tex_ceil, 0.84, 0.10, 0.12)

	var mi_wall := MeshInstance3D.new()
	mi_wall.name = "WallsMesh"
	mi_wall.mesh = st_wall.commit()
	mi_wall.material_override = mat_wall
	root.add_child(mi_wall)

	if has_acc:
		var mi_acc := MeshInstance3D.new()
		mi_acc.name = "AccentWallsMesh"
		mi_acc.mesh = st_acc.commit()
		mi_acc.material_override = mat_acc
		root.add_child(mi_acc)

	var mi_floor := MeshInstance3D.new()
	mi_floor.name = "FloorMesh"
	mi_floor.mesh = st_floor.commit()
	mi_floor.material_override = mat_floor
	root.add_child(mi_floor)

	var mi_ceil := MeshInstance3D.new()
	mi_ceil.name = "CeilingMesh"
	mi_ceil.mesh = st_ceil.commit()
	mi_ceil.material_override = mat_ceil
	root.add_child(mi_ceil)

	if has_lamp:
		var mat_lamp := StandardMaterial3D.new()
		mat_lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat_lamp.albedo_color = lv.light_color.lightened(0.35)
		var mi_lamp := MeshInstance3D.new()
		mi_lamp.name = "CeilingLamps"
		mi_lamp.mesh = st_lamp.commit()
		mi_lamp.material_override = mat_lamp
		root.add_child(mi_lamp)

	if has_haz:
		var mat_haz := StandardMaterial3D.new()
		mat_haz.albedo_color = Color(lv.hazard_color.r, lv.hazard_color.g, lv.hazard_color.b, 0.80)
		mat_haz.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_haz.emission_enabled = true
		mat_haz.emission = lv.hazard_color
		mat_haz.emission_energy_multiplier = 1.65
		mat_haz.roughness = 0.22
		gl.hazard_material = mat_haz
		var mi_haz := MeshInstance3D.new()
		mi_haz.name = "HazardGrates"
		mi_haz.mesh = st_haz.commit()
		mi_haz.material_override = mat_haz
		root.add_child(mi_haz)

	# Build unified StaticBody3D with greedy-meshed BoxShape3D colliders (zero seam snag!)
	var body := StaticBody3D.new()
	body.name = "LevelCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)

	var total_w: float = float(gl.grid_w) * cs
	var total_h: float = float(gl.grid_h) * cs

	var floor_col := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(total_w, 1.0, total_h)
	floor_col.shape = floor_box
	floor_col.position = Vector3(total_w * 0.5, -0.5, total_h * 0.5)
	body.add_child(floor_col)

	var ceil_col := CollisionShape3D.new()
	var ceil_box := BoxShape3D.new()
	ceil_box.size = Vector3(total_w, 1.0, total_h)
	ceil_col.shape = ceil_box
	ceil_col.position = Vector3(total_w * 0.5, wh + 0.5, total_h * 0.5)
	body.add_child(ceil_col)

	_add_greedy_wall_colliders(gl, body)

	# Tactical waist-high cover crates (visual + collider)
	if not gl.crate_positions.is_empty():
		var mat_crate := StandardMaterial3D.new()
		mat_crate.albedo_texture = tex_crate
		mat_crate.albedo_color = lv.crate_tint
		mat_crate.roughness = 0.58
		mat_crate.metallic = 0.28
		mat_crate.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var crate_mesh := BoxMesh.new()
		crate_mesh.size = Vector3(1.18, 1.12, 1.18)
		var crate_shape := BoxShape3D.new()
		crate_shape.size = Vector3(1.18, 1.12, 1.18)
		for cp in gl.crate_positions:
			var mi := MeshInstance3D.new()
			mi.mesh = crate_mesh
			mi.material_override = mat_crate
			mi.position = Vector3(cp.x, 0.56, cp.z)
			root.add_child(mi)
			var col := CollisionShape3D.new()
			col.shape = crate_shape
			col.position = Vector3(cp.x, 0.56, cp.z)
			body.add_child(col)

	# Start room subtle spawn pad ring so orientation feels grounded & crisp
	var pad := MeshInstance3D.new()
	var pad_mesh := CylinderMesh.new()
	pad_mesh.top_radius = 1.45
	pad_mesh.bottom_radius = 1.65
	pad_mesh.height = 0.05
	pad.mesh = pad_mesh
	var pad_mat := StandardMaterial3D.new()
	pad_mat.albedo_color = lv.accent_color.darkened(0.25)
	pad_mat.emission_enabled = true
	pad_mat.emission = lv.accent_color
	pad_mat.emission_energy_multiplier = 0.65
	pad.material_override = pad_mat
	pad.position = Vector3(gl.player_spawn.x, 0.025, gl.player_spawn.z)
	root.add_child(pad)

	# Animated 3D Exit Portal inside Exit/Boss Sanctum
	_build_exit_portal(gl, root)
	return root


static func _corner_ao(gl: GeneratedLevel, gx: int, gy: int, dx: int, dy: int) -> float:
	var solid: int = 0
	if not gl.is_walkable(gx + dx, gy):
		solid += 1
	if not gl.is_walkable(gx, gy + dy):
		solid += 1
	if not gl.is_walkable(gx + dx, gy + dy):
		solid += 1
	match solid:
		0: return 1.0
		1: return 0.87
		2: return 0.74
		_: return 0.66


static func _make_surface_mat(tex: Texture2D, rough: float, metal: float, em_energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.vertex_color_use_as_albedo = true
	mat.roughness = rough
	mat.metallic = metal
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if em_energy > 0.01 and tex != null:
		mat.emission_enabled = true
		mat.emission_texture = tex
		mat.emission_energy_multiplier = em_energy
	return mat


static func _add_greedy_wall_colliders(gl: GeneratedLevel, body: StaticBody3D) -> void:
	var w: int = gl.grid_w
	var h: int = gl.grid_h
	var cs: float = gl.cell_size
	var wh: float = gl.wall_height
	var used := PackedByteArray()
	used.resize(w * h)
	used.fill(0)

	# Only include solid tiles that actually border at least 1 walkable tile (tiny shape count!)
	for y in range(h):
		for x in range(w):
			if used[y * w + x] != 0 or not _needs_collider(gl, x, y):
				continue
			var rw: int = 1
			while x + rw < w and used[y * w + (x + rw)] == 0 and _needs_collider(gl, x + rw, y):
				rw += 1
			var rh: int = 1
			while y + rh < h:
				var row_ok: bool = true
				for rx in range(rw):
					if used[(y + rh) * w + (x + rx)] != 0 or not _needs_collider(gl, x + rx, y + rh):
						row_ok = false
						break
				if not row_ok:
					break
				rh += 1
			for ry in range(rh):
				for rx in range(rw):
					used[(y + ry) * w + (x + rx)] = 1
			var col := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(float(rw) * cs, wh, float(rh) * cs)
			col.shape = box
			col.position = Vector3((float(x) + float(rw) * 0.5) * cs, wh * 0.5, (float(y) + float(rh) * 0.5) * cs)
			body.add_child(col)


static func _needs_collider(gl: GeneratedLevel, x: int, y: int) -> bool:
	var c: int = gl.get_cell(x, y)
	if c != CELL_WALL and c != CELL_PILLAR:
		return false
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
			if gl.is_walkable(x + dx, y + dy):
				return true
	return false


static func _build_exit_portal(gl: GeneratedLevel, parent: Node3D) -> void:
	var p := Node3D.new()
	p.name = "ExitPortal"
	p.position = gl.portal_pos
	parent.add_child(p)
	gl.portal_node = p

	# Pedestal base
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 1.65
	bm.bottom_radius = 1.95
	bm.height = 0.22
	base.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color("#181E2E")
	bmat.metallic = 0.65
	bmat.roughness = 0.35
	base.material_override = bmat
	base.position = Vector3(0.0, 0.11, 0.0)
	p.add_child(base)

	var mat_ring := StandardMaterial3D.new()
	mat_ring.emission_enabled = true
	mat_ring.roughness = 0.2
	mat_ring.metallic = 0.5
	gl.portal_mat_ring = mat_ring

	var outer := MeshInstance3D.new()
	var om := TorusMesh.new()
	om.inner_radius = 1.18
	om.outer_radius = 1.42
	outer.mesh = om
	outer.material_override = mat_ring
	outer.position = Vector3(0.0, 1.75, 0.0)
	outer.rotation.x = PI * 0.5
	p.add_child(outer)
	gl.portal_ring_outer = outer

	var inner := MeshInstance3D.new()
	var im := TorusMesh.new()
	im.inner_radius = 0.80
	im.outer_radius = 0.96
	inner.mesh = im
	inner.material_override = mat_ring
	inner.position = Vector3(0.0, 1.75, 0.0)
	inner.rotation.x = PI * 0.5
	p.add_child(inner)
	gl.portal_ring_inner = inner

	var mat_core := StandardMaterial3D.new()
	mat_core.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_core.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_core.emission_enabled = true
	gl.portal_mat_core = mat_core

	var core := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.72
	cm.height = 1.44
	core.mesh = cm
	core.material_override = mat_core
	core.position = Vector3(0.0, 1.75, 0.0)
	p.add_child(core)
	gl.portal_core = core

	var mat_beam := StandardMaterial3D.new()
	mat_beam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_beam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_beam.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat_beam.cull_mode = BaseMaterial3D.CULL_DISABLED
	gl.portal_mat_beam = mat_beam

	var beam := MeshInstance3D.new()
	var beamm := CylinderMesh.new()
	beamm.top_radius = 1.15
	beamm.bottom_radius = 1.35
	beamm.height = gl.wall_height
	beam.mesh = beamm
	beam.material_override = mat_beam
	beam.position = Vector3(0.0, gl.wall_height * 0.5, 0.0)
	p.add_child(beam)
	gl.portal_beam = beam

	gl.set_portal_unlocked(false)
