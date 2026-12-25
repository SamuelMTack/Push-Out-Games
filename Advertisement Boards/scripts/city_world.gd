class_name CityWorld
extends Node2D
## Live Procedural Randomly Generated & Randomly Growing City Simulation
## for "Mega Advertiser City Builder: Advertisement Boards".
## Simulates organic road/district growth, Cars (Sedans, Taxis, Vans, Express Buses),
## Pedestrians (Commuters & VIP Tourists), Rush Hour waves, Limited Advertisement Boards,
## Point-Milestone Upgrades (Tier 1..4), and Board Relocation.

signal hud_updated(state: Dictionary)
signal board_selected(board_info: Dictionary)
signal board_deselected
signal event_banner(text: String, col: Color)
signal level_finished(victory: bool, summary: Dictionary)

enum Tile { GRASS = 0, WATER = 1, ROAD = 2, BUILDING = 3 }

const GRID_W := 28
const GRID_H := 14
const TILE := 42.0
const ORIGIN := Vector2(52.0, 74.0)

const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var is_running: bool = false
var is_infinity: bool = false
var sim_speed: float = 1.0
var is_paused_plan: bool = false
var lvl_cfg: Dictionary = {}

# Grid & City Entities
var _grid: Array = []          # [y][x] -> Tile
var _buildings: Dictionary = {} # Vector2i -> Dictionary
var _bridge_cells: Dictionary = {} # Vector2i -> true
var _road_cells: Array[Vector2i] = []
var _boards: Array[Dictionary] = []
var _next_board_id: int = 1
var _selected_board_id: int = -1
var _moving_board_id: int = -1
var _hover_cell := Vector2i(-1, -1)

# Traffic & Effects
var _cars: Array[Dictionary] = []
var _people: Array[Dictionary] = []
var _next_entity_id: int = 1
var _beams: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _rings: Array[Dictionary] = []

# Economy, Points, Timers & Telemetry
var score: int = 0
var target_points: int = 1600
var time_left: float = 90.0
var elapsed_time: float = 0.0
var max_boards: int = 4
var upgrade_charges: int = 0
var milestones_hit: int = 0
var next_milestone: int = 220
var prev_milestone: int = 0

var car_impressions: int = 0
var person_impressions: int = 0
var upgrades_done: int = 0
var rush_hour_left: float = 0.0
var _rush_timer: float = 30.0
var _growth_timer: float = 3.0
var _spawn_timer: float = 0.0
var _hud_tick: float = 0.0
var _anim_t: float = 0.0
var _relocate_cd: float = 0.0

var _board_textures: Array[Texture2D] = []


func _ready() -> void:
	for i in range(CityData.BOARD_TIERS.size()):
		var t_info: Dictionary = CityData.BOARD_TIERS[i]
		_board_textures.append(TextureLoader.tex(String(t_info["sprite"])))
	start_preview_city()


func start_preview_city() -> void:
	## Animated living mini-city running smoothly behind the Title & Level Select menus!
	lvl_cfg = CityData.LEVELS[4]
	is_infinity = true
	is_running = false
	sim_speed = 1.0
	is_paused_plan = false
	_reset_state_and_generate()
	# Place 2 demo glowing billboards on the title backdrop so the city feels immediately alive
	var placed_demo: int = 0
	for b_cell in _buildings.keys():
		if placed_demo >= 2:
			break
		var bc: Vector2i = b_cell
		if _is_valid_board_cell(bc):
			_create_board(bc, 3 if placed_demo == 0 else 2)
			placed_demo += 1
	queue_redraw()


func start_campaign_level(level_idx: int) -> void:
	lvl_cfg = CityData.LEVELS[clampi(level_idx, 0, CityData.LEVELS.size() - 1)]
	is_infinity = false
	is_running = true
	sim_speed = 1.0
	is_paused_plan = false
	_reset_state_and_generate()
	_emit_hud()
	event_banner.emit("🏙 %s — PLACE %d BOARDS NEAR BUSY ROADS & SIDEWALKS!" % [String(lvl_cfg["name"]).to_upper(), max_boards], lvl_cfg["accent"])


func start_infinity_mode() -> void:
	lvl_cfg = CityData.INFINITY_CONFIG
	is_infinity = true
	is_running = true
	sim_speed = 1.0
	is_paused_plan = false
	_reset_state_and_generate()
	_emit_hud()
	event_banner.emit("∞ INFINITY MEGA-CITY — GROW FOREVER! EVERY 2ND MILESTONE ADDS +1 BOARD!", Color(0.42, 0.94, 1.0))


func _reset_state_and_generate() -> void:
	randomize()
	score = 0
	target_points = int(lvl_cfg["target_points"])
	time_left = float(lvl_cfg["time_limit"])
	elapsed_time = 0.0
	max_boards = int(lvl_cfg["start_boards"])
	upgrade_charges = 0
	milestones_hit = 0
	prev_milestone = 0
	next_milestone = int(lvl_cfg["upgrade_base"])
	car_impressions = 0
	person_impressions = 0
	upgrades_done = 0
	rush_hour_left = 0.0
	_rush_timer = float(lvl_cfg["rush_interval"])
	_growth_timer = float(lvl_cfg["growth_interval"]) * 0.65
	_spawn_timer = 0.0
	_relocate_cd = 0.0

	_boards.clear()
	_next_board_id = 1
	_selected_board_id = -1
	_moving_board_id = -1
	_cars.clear()
	_people.clear()
	_beams.clear()
	_popups.clear()
	_rings.clear()
	_buildings.clear()
	_bridge_cells.clear()
	_road_cells.clear()

	_generate_initial_city()
	# Seed initial bustling cars & pedestrians immediately so action starts at second 0!
	for _c in range(12):
		_spawn_car()
	for _p in range(18):
		_spawn_person()
	board_deselected.emit()


# =============================================================================
# RANDOM PROCEDURAL CITY GENERATION & ORGANIC LIVE GROWTH
# =============================================================================
func _generate_initial_city() -> void:
	_grid.clear()
	for _y in range(GRID_H):
		var row: Array[int] = []
		row.resize(GRID_W)
		row.fill(Tile.GRASS)
		_grid.append(row)

	# 1. Optional meandering procedural river with bridges!
	var river_xs: Array[int] = []
	if bool(lvl_cfg["has_river"]):
		var rx: int = randi_range(11, 16)
		for y in range(GRID_H):
			if y > 0 and y % 4 == 0:
				rx = clampi(rx + randi_range(-1, 1), 9, 18)
			_grid[y][rx] = Tile.WATER
			_grid[y][mini(GRID_W - 1, rx + 1)] = Tile.WATER
			river_xs.append(rx)

	# 2. Central Avenue Crossroads & Bridges
	var cy: int = randi_range(5, 8)
	var cx: int = randi_range(11, 16)
	if bool(lvl_cfg["has_river"]):
		# Build 2–3 horizontal bridges cleanly spanning the river!
		var n_br: int = int(lvl_cfg["river_bridges"])
		var bridge_ys: Array[int] = []
		if n_br <= 2:
			bridge_ys.assign([randi_range(3, 5), randi_range(8, 10)])
		else:
			bridge_ys.assign([randi_range(2, 3), randi_range(6, 7), randi_range(10, 11)])
		for by in bridge_ys:
			var rx_b: int = river_xs[by]
			for x in range(maxi(4, rx_b - 4), mini(GRID_W - 4, rx_b + 6)):
				_set_road(Vector2i(x, by))
		# Connect west & east vertical avenues linking the bridges!
		var west_ax: int = maxi(4, river_xs[bridge_ys[0]] - 3)
		var east_ax: int = mini(GRID_W - 5, river_xs[bridge_ys[0]] + 4)
		for y in range(bridge_ys[0], bridge_ys[bridge_ys.size() - 1] + 1):
			_set_road(Vector2i(west_ax, y))
			_set_road(Vector2i(east_ax, y))
	else:
		for x in range(cx - 5, cx + 6):
			_set_road(Vector2i(x, cy))
		for y in range(cy - 3, cy + 4):
			_set_road(Vector2i(cx, y))

	# 3. Grow random branching starter avenues up to start_roads
	var target_r: int = int(lvl_cfg["start_roads"])
	var safety: int = 0
	while _road_cells.size() < target_r and safety < 60:
		safety += 1
		_extend_random_road(false)

	# 4. Seed initial residential, office, shopping mall, park & subway buildings
	var seed_kinds := ["house", "house", "office", "mall", "subway", "house", "office", "park", "house", "mall"]
	for sk in seed_kinds:
		_place_random_building(sk, false)


func _in_bounds(c: Vector2i) -> bool:
	return c.x >= 1 and c.x < GRID_W - 1 and c.y >= 1 and c.y < GRID_H - 1


func _set_road(c: Vector2i) -> void:
	if not _in_bounds(c):
		return
	if _grid[c.y][c.x] == Tile.ROAD:
		return
	if _has_board_at(c):
		return
	if _buildings.has(c):
		_buildings.erase(c)
	if _grid[c.y][c.x] == Tile.WATER:
		_bridge_cells[c] = true
	_grid[c.y][c.x] = Tile.ROAD
	_road_cells.append(c)


func _extend_random_road(announce: bool) -> bool:
	if _road_cells.is_empty():
		return false
	for _attempt in range(18):
		var start_c: Vector2i = _road_cells[randi() % _road_cells.size()]
		var d: Vector2i = DIRS[randi() % 4]
		var steps: int = randi_range(2, 4)
		var cand: Array[Vector2i] = []
		var ok: bool = true
		for s in range(1, steps + 1):
			var nc: Vector2i = start_c + d * s
			if not _in_bounds(nc) or _has_board_at(nc) or _grid[nc.y][nc.x] == Tile.WATER or _grid[nc.y][nc.x] == Tile.BUILDING:
				ok = false
				break
			if _grid[nc.y][nc.x] == Tile.ROAD:
				# Connecting into an existing road creates a great traffic loop!
				break
			# Avoid ugly 2x2 thick asphalt blobs
			var perp := Vector2i(-d.y, d.x)
			if _is_road(nc + perp) and _is_road(nc + perp - d):
				ok = false; break
			if _is_road(nc - perp) and _is_road(nc - perp - d):
				ok = false; break
			cand.append(nc)
		if ok and cand.size() >= 1:
			for rc in cand:
				_set_road(rc)
			if announce:
				var last_p: Vector2 = _cell_center(cand[cand.size() - 1])
				_rings.append({"pos": last_p, "r": 12.0, "max_r": 64.0, "col": Color(0.75, 0.88, 1.0), "age": 0.0, "life": 0.55})
				AudioEngine.play("city_grow", randf_range(0.92, 1.08), 0.65)
			return true
	return false


func _place_random_building(forced_kind: String, announce: bool) -> bool:
	var candidates: Array[Vector2i] = []
	for rc in _road_cells:
		for d in DIRS:
			var nc: Vector2i = rc + d
			if _in_bounds(nc) and _grid[nc.y][nc.x] == Tile.GRASS and not _has_board_at(nc):
				if not candidates.has(nc):
					candidates.append(nc)
	if candidates.is_empty():
		return false
	var chosen: Vector2i = candidates[randi() % candidates.size()]
	var kind: String = forced_kind
	if kind == "":
		var roll: float = randf()
		if roll < 0.34: kind = "house"
		elif roll < 0.60: kind = "office"
		elif roll < 0.78: kind = "mall"
		elif roll < 0.89: kind = "subway"
		elif roll < 0.96: kind = "park"
		else: kind = "stadium"

	var col_b: Color = Color(0.84, 0.44, 0.36)
	var h_px: float = 12.0
	match kind:
		"house":
			var house_cols := [Color(0.86, 0.48, 0.38), Color(0.90, 0.72, 0.42), Color(0.56, 0.74, 0.86), Color(0.84, 0.56, 0.64)]
			col_b = house_cols[randi() % house_cols.size()]
			h_px = randf_range(10.0, 15.0)
		"office":
			var off_cols := [Color(0.36, 0.54, 0.78), Color(0.44, 0.60, 0.72), Color(0.48, 0.46, 0.74)]
			col_b = off_cols[randi() % off_cols.size()]
			h_px = randf_range(20.0, 30.0)
		"mall":
			col_b = Color(0.92, 0.38, 0.56)
			h_px = 17.0
		"subway":
			col_b = Color(0.24, 0.76, 0.86)
			h_px = 11.0
		"park":
			col_b = Color(0.28, 0.70, 0.38)
			h_px = 4.0
		"stadium":
			col_b = Color(0.96, 0.74, 0.24)
			h_px = 22.0

	_grid[chosen.y][chosen.x] = Tile.BUILDING
	_buildings[chosen] = {
		"kind": kind,
		"col": col_b,
		"h": h_px,
		"pop": 0.0 if announce else 1.0,
		"level": 1,
	}

	if announce:
		var cp: Vector2 = _cell_center(chosen)
		_rings.append({"pos": cp, "r": 8.0, "max_r": 72.0, "col": col_b.lightened(0.35), "age": 0.0, "life": 0.65})
		AudioEngine.play("city_grow", randf_range(0.98, 1.18), 0.72)
		if kind == "subway":
			event_banner.emit("🚇 NEW SUBWAY STATION OPENED — HEAVY FOOT TRAFFIC!", Color(0.42, 0.94, 1.0))
			for _k in range(5): _spawn_person(chosen)
		elif kind == "mall":
			event_banner.emit("🛍 NEW SHOPPING MALL BUILT — SHOPPERS & CARS FLOCKING!", Color(1.0, 0.56, 0.74))
			for _k in range(3): _spawn_car(); _spawn_person(chosen)
		elif kind == "stadium":
			event_banner.emit("🏟 MEGA STADIUM OPENED — MASSIVE CROWD BOOM!", Color(1.0, 0.88, 0.34))
			for _k in range(7): _spawn_person(chosen)
			for _k2 in range(4): _spawn_car()
	return true


func _grow_city_step() -> void:
	var roll: float = randf()
	if roll < 0.38:
		if not _extend_random_road(true):
			_place_random_building("", true)
	elif roll < 0.88:
		if not _place_random_building("", true):
			_extend_random_road(true)
	else:
		# Densify an existing building into a taller high-rise!
		if not _buildings.is_empty():
			var keys: Array = _buildings.keys()
			var k_cell: Vector2i = keys[randi() % keys.size()]
			var b: Dictionary = _buildings[k_cell]
			if int(b["level"]) < 3 and String(b["kind"]) != "park":
				b["level"] = int(b["level"]) + 1
				b["h"] = float(b["h"]) + 9.0
				b["pop"] = 0.25
				_rings.append({"pos": _cell_center(k_cell), "r": 10.0, "max_r": 62.0, "col": Color(1.0, 0.88, 0.42), "age": 0.0, "life": 0.55})
				AudioEngine.play("city_grow", 1.22, 0.62)


func _is_road(c: Vector2i) -> bool:
	return c.x >= 0 and c.x < GRID_W and c.y >= 0 and c.y < GRID_H and _grid[c.y][c.x] == Tile.ROAD


func _cell_center(c: Vector2i) -> Vector2:
	return ORIGIN + Vector2((float(c.x) + 0.5) * TILE, (float(c.y) + 0.5) * TILE)


func _screen_to_cell(pos: Vector2) -> Vector2i:
	var rel: Vector2 = pos - ORIGIN
	var cx: int = int(floor(rel.x / TILE))
	var cy: int = int(floor(rel.y / TILE))
	if cx < 0 or cx >= GRID_W or cy < 0 or cy >= GRID_H:
		return Vector2i(-1, -1)
	return Vector2i(cx, cy)


# =============================================================================
# ADVERTISEMENT BOARD PLACEMENT, UPGRADES & RELOCATION
# =============================================================================
func _has_board_at(c: Vector2i) -> bool:
	for bd in _boards:
		if (bd["cell"] as Vector2i) == c:
			return true
	return false


func _get_board_at(c: Vector2i) -> Dictionary:
	for bd in _boards:
		if (bd["cell"] as Vector2i) == c:
			return bd
	return {}


func _get_board_by_id(bid: int) -> Dictionary:
	for bd in _boards:
		if int(bd["id"]) == bid:
			return bd
	return {}


func _is_valid_board_cell(c: Vector2i) -> bool:
	if not _in_bounds(c):
		return false
	var t: int = _grid[c.y][c.x]
	if t == Tile.WATER or t == Tile.ROAD:
		return false
	if _has_board_at(c):
		return false
	# Must be within 1 tile (including diagonal) of a road so passing cars & people can see it!
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if _is_road(Vector2i(c.x + dx, c.y + dy)):
				return true
	return false


func _create_board(c: Vector2i, tier: int = 1) -> Dictionary:
	var bd := {
		"id": _next_board_id,
		"cell": c,
		"pos": _cell_center(c),
		"tier": tier,
		"points_earned": 0,
		"impressions": 0,
		"pulse": 0.0,
		"pop": 0.0,
	}
	_next_board_id += 1
	_boards.append(bd)
	return bd


func upgrade_selected_board() -> bool:
	if _selected_board_id < 0 or upgrade_charges <= 0:
		return false
	var bd: Dictionary = _get_board_by_id(_selected_board_id)
	if bd.is_empty():
		return false
	var cur_t: int = int(bd["tier"])
	if cur_t >= CityData.BOARD_TIERS.size():
		return false
	upgrade_charges -= 1
	upgrades_done += 1
	bd["tier"] = cur_t + 1
	bd["pop"] = 0.0
	var t_info: Dictionary = CityData.get_tier_info(int(bd["tier"]))
	_rings.append({"pos": bd["pos"], "r": 16.0, "max_r": float(t_info["radius_tiles"]) * TILE, "col": t_info["col"], "age": 0.0, "life": 0.72})
	AudioEngine.play("board_upgrade", 0.96 + float(cur_t) * 0.08, 0.98)
	event_banner.emit("⚡ UPGRADED TO TIER %d: %s (%sx PTS)!" % [int(bd["tier"]), String(t_info["name"]).to_upper(), str(t_info["mult"])], t_info["col"])
	_emit_board_selected(bd)
	_emit_hud()
	return true


func start_relocate_selected_board() -> void:
	if _selected_board_id < 0:
		return
	if _relocate_cd > 0.0:
		event_banner.emit("RELOCATE READY IN %ds!" % int(ceil(_relocate_cd)), Color(1.0, 0.65, 0.42))
		return
	_moving_board_id = _selected_board_id
	event_banner.emit("CLICK ANY ROADSIDE LOT OR ROOFTOP TO RELOCATE THIS BOARD!", Color(0.54, 0.94, 1.0))


func cancel_selection() -> void:
	_selected_board_id = -1
	_moving_board_id = -1
	board_deselected.emit()


func set_sim_speed(spd: float) -> void:
	sim_speed = clampf(spd, 1.0, 3.0)
	is_paused_plan = false
	_emit_hud()


func toggle_plan_pause() -> void:
	is_paused_plan = not is_paused_plan
	_emit_hud()


func _emit_board_selected(bd: Dictionary) -> void:
	var t_info: Dictionary = CityData.get_tier_info(int(bd["tier"]))
	var next_t: Dictionary = CityData.get_tier_info(mini(4, int(bd["tier"]) + 1))
	board_selected.emit({
		"id": int(bd["id"]),
		"tier": int(bd["tier"]),
		"name": String(t_info["name"]),
		"desc": String(t_info["desc"]),
		"mult": float(t_info["mult"]),
		"radius_tiles": float(t_info["radius_tiles"]),
		"col": t_info["col"],
		"points_earned": int(bd["points_earned"]),
		"impressions": int(bd["impressions"]),
		"can_upgrade": upgrade_charges > 0 and int(bd["tier"]) < 4,
		"is_max": int(bd["tier"]) >= 4,
		"next_name": String(next_t["name"]),
		"next_mult": float(next_t["mult"]),
		"next_milestone": next_milestone,
		"relocate_cd": _relocate_cd,
	})


func _unhandled_input(event: InputEvent) -> void:
	if not is_running:
		return
	if event is InputEventMouseMotion:
		_hover_cell = _screen_to_cell(get_local_mouse_position())
	elif event is InputEventMouseButton and event.pressed:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		var cell: Vector2i = _screen_to_cell(get_local_mouse_position())
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			cancel_selection()
			return
		if mb.button_index != MOUSE_BUTTON_LEFT or cell.x < 0:
			return

		# 1. Completing a Board Relocation?
		if _moving_board_id >= 0:
			if _is_valid_board_cell(cell):
				var mbd: Dictionary = _get_board_by_id(_moving_board_id)
				if not mbd.is_empty():
					mbd["cell"] = cell
					mbd["pos"] = _cell_center(cell)
					mbd["pop"] = 0.0
					_relocate_cd = 8.0
					_moving_board_id = -1
					var ti: Dictionary = CityData.get_tier_info(int(mbd["tier"]))
					_rings.append({"pos": mbd["pos"], "r": 12.0, "max_r": float(ti["radius_tiles"]) * TILE, "col": ti["col"], "age": 0.0, "life": 0.55})
					AudioEngine.play("place_board", 1.1, 0.92)
					_emit_board_selected(mbd)
					_emit_hud()
			else:
				event_banner.emit("PLACE ON A ROADSIDE LOT OR ROOFTOP NEXT TO A ROAD!", Color(1.0, 0.52, 0.45))
			return

		# 2. Clicking an existing Advertisement Board -> Select (or Shift-Click Quick Upgrade!)
		var existing: Dictionary = _get_board_at(cell)
		if not existing.is_empty():
			_selected_board_id = int(existing["id"])
			AudioEngine.play("ui_click", 1.05, 0.72)
			if Input.is_key_pressed(KEY_SHIFT) and upgrade_charges > 0 and int(existing["tier"]) < 4:
				upgrade_selected_board()
			else:
				_emit_board_selected(existing)
			return

		# 3. Clicking a valid empty roadside lot or rooftop -> Place a new Advertisement Board!
		if _boards.size() < max_boards:
			if _is_valid_board_cell(cell):
				var new_bd: Dictionary = _create_board(cell, 1)
				_selected_board_id = int(new_bd["id"])
				var t1: Dictionary = CityData.get_tier_info(1)
				_rings.append({"pos": new_bd["pos"], "r": 10.0, "max_r": float(t1["radius_tiles"]) * TILE, "col": t1["col"], "age": 0.0, "life": 0.52})
				AudioEngine.play("place_board", randf_range(0.95, 1.08), 0.92)
				_emit_board_selected(new_bd)
				_emit_hud()
			else:
				event_banner.emit("BOARDS MUST BE PLACED BESIDE A ROAD (LOT OR ROOFTOP)!", Color(1.0, 0.65, 0.42))
		else:
			if upgrade_charges > 0:
				event_banner.emit("BOARD LIMIT REACHED (%d/%d) — CLICK A BOARD TO UPGRADE IT!" % [_boards.size(), max_boards], Color(1.0, 0.88, 0.36))
			else:
				event_banner.emit("ALL %d BOARDS PLACED — CLICK ONE TO INSPECT OR RELOCATE!" % max_boards, Color(0.82, 0.92, 1.0))


# =============================================================================
# LIVE TRAFFIC SPAWNING, NAVIGATION & IMPRESSION SCORING
# =============================================================================
func _spawn_car() -> void:
	if _road_cells.size() < 2:
		return
	var start_c: Vector2i = _road_cells[randi() % _road_cells.size()]
	var nbrs: Array[Vector2i] = _road_neighbors(start_c)
	if nbrs.is_empty():
		return
	var next_c: Vector2i = nbrs[randi() % nbrs.size()]
	var roll: float = randf()
	var kind: String = "sedan"
	var pts: int = 12
	var spd: float = randf_range(76.0, 108.0)
	var col: Color = Color(0.95, 0.34, 0.36)
	var sz := Vector2(14.0, 8.0)
	if roll < 0.56:
		var cols := [Color(0.94, 0.36, 0.38), Color(0.32, 0.66, 0.96), Color(0.34, 0.84, 0.58), Color(0.92, 0.62, 0.28), Color(0.88, 0.90, 0.96)]
		col = cols[randi() % cols.size()]
	elif roll < 0.78:
		kind = "taxi"; pts = 16; spd = randf_range(94.0, 122.0); col = Color(1.0, 0.84, 0.16)
	elif roll < 0.92:
		kind = "van"; pts = 18; spd = randf_range(68.0, 88.0); col = Color(0.84, 0.92, 0.98); sz = Vector2(16.0, 9.0)
	else:
		kind = "bus"; pts = 36; spd = randf_range(58.0, 74.0); col = Color(0.24, 0.52, 0.94); sz = Vector2(22.0, 10.0)

	_cars.append({
		"id": _next_entity_id,
		"kind": kind,
		"pts": pts,
		"spd": spd,
		"col": col,
		"sz": sz,
		"from": start_c,
		"to": next_c,
		"t": randf(),
		"pos": _cell_center(start_c),
		"dir": Vector2(next_c - start_c).normalized(),
		"seen": {},
	})
	_next_entity_id += 1


func _spawn_person(near_building: Vector2i = Vector2i(-1, -1)) -> void:
	if _road_cells.is_empty():
		return
	var start_c: Vector2i = _road_cells[randi() % _road_cells.size()]
	if near_building.x >= 0:
		for d in DIRS:
			if _is_road(near_building + d):
				start_c = near_building + d
				break
	var nbrs: Array[Vector2i] = _road_neighbors(start_c)
	if nbrs.is_empty():
		return
	var next_c: Vector2i = nbrs[randi() % nbrs.size()]
	var is_vip: bool = randf() < 0.12
	var p_cols := [Color(1.0, 0.56, 0.76), Color(0.56, 0.92, 1.0), Color(0.98, 0.86, 0.44), Color(0.76, 0.62, 1.0), Color(0.56, 0.96, 0.66)]
	_people.append({
		"id": _next_entity_id,
		"vip": is_vip,
		"pts": 25 if is_vip else 8,
		"spd": randf_range(26.0, 42.0),
		"col": Color(1.0, 0.90, 0.28) if is_vip else p_cols[randi() % p_cols.size()],
		"side": 1.0 if randf() < 0.5 else -1.0,
		"from": start_c,
		"to": next_c,
		"t": randf(),
		"pos": _cell_center(start_c),
		"ph": randf_range(0.0, TAU),
		"seen": {},
	})
	_next_entity_id += 1


func _road_neighbors(c: Vector2i) -> Array[Vector2i]:
	var res: Array[Vector2i] = []
	for d in DIRS:
		var nc: Vector2i = c + d
		if _is_road(nc):
			res.append(nc)
	return res


func _process(delta: float) -> void:
	_anim_t += delta
	var eff_dt: float = 0.0 if (is_running and is_paused_plan) else (delta * (sim_speed if is_running else 1.0))

	if eff_dt > 0.0:
		if _relocate_cd > 0.0:
			_relocate_cd = maxf(0.0, _relocate_cd - eff_dt)
		_step_simulation(eff_dt)

	# Visual animations still tick smoothly even during Plan Pause
	for b_val in _buildings.values():
		var bd_b: Dictionary = b_val
		if float(bd_b["pop"]) < 1.0:
			bd_b["pop"] = minf(1.0, float(bd_b["pop"]) + delta * 3.8)
	for bd in _boards:
		if float(bd["pop"]) < 1.0:
			bd["pop"] = minf(1.0, float(bd["pop"]) + delta * 4.5)
		if float(bd["pulse"]) > 0.0:
			bd["pulse"] = maxf(0.0, float(bd["pulse"]) - delta * 2.8)

	_update_vfx(delta)

	if is_running:
		_hud_tick += delta
		if _hud_tick >= 0.14:
			_hud_tick = 0.0
			_emit_hud()
			if _selected_board_id >= 0:
				var sb: Dictionary = _get_board_by_id(_selected_board_id)
				if not sb.is_empty():
					_emit_board_selected(sb)

	queue_redraw()


func _step_simulation(dt: float) -> void:
	elapsed_time += dt

	# 1. Level Timer Check (Campaign mode)
	if is_running and not is_infinity:
		time_left = maxf(0.0, time_left - dt)
		if time_left <= 0.0:
			is_running = false
			var won: bool = (score >= target_points)
			AudioEngine.play("victory" if won else "time_up", 1.0, 1.0)
			level_finished.emit(won, _build_summary())
			return

	# 2. Periodic Random City Expansion!
	_growth_timer -= dt
	if _growth_timer <= 0.0:
		_growth_timer = float(lvl_cfg["growth_interval"]) * randf_range(0.82, 1.18)
		if is_running:
			_grow_city_step()

	# 3. Periodic Rush Hour Surge Waves!
	if rush_hour_left > 0.0:
		rush_hour_left = maxf(0.0, rush_hour_left - dt)
	else:
		_rush_timer -= dt
		if _rush_timer <= 0.0 and is_running:
			rush_hour_left = 11.0
			_rush_timer = float(lvl_cfg["rush_interval"])
			AudioEngine.play("rush_hour", 1.0, 0.92)
			event_banner.emit("🚦 RUSH HOUR SURGE! 2× CARS & PEDESTRIANS FLOODING THE CITY!", Color(1.0, 0.84, 0.30))

	# 4. Dynamic Traffic Population Scaling as City Grows!
	_spawn_timer += dt
	if _spawn_timer >= 0.35:
		_spawn_timer = 0.0
		var b_cnt: int = _buildings.size()
		var rush_m: float = 1.75 if rush_hour_left > 0.0 else 1.0
		var desired_cars: int = mini(96, int((10.0 + float(b_cnt) * 1.45) * rush_m))
		var desired_ppl: int = mini(135, int((15.0 + float(b_cnt) * 1.95) * rush_m))
		if _cars.size() < desired_cars:
			_spawn_car()
		if _people.size() < desired_ppl:
			_spawn_person()

	# 5. Move Cars cleanly along right-hand road lanes
	for car in _cars:
		_tick_seen_dict(car["seen"], dt)
		var spd_px: float = float(car["spd"]) * (1.25 if rush_hour_left > 0.0 else 1.0)
		var nt: float = float(car["t"]) + (spd_px / TILE) * dt
		if nt >= 1.0:
			var prev_c: Vector2i = car["from"]
			var cur_c: Vector2i = car["to"]
			var nbrs: Array[Vector2i] = _road_neighbors(cur_c)
			var next_c: Vector2i = prev_c
			if nbrs.size() > 1:
				var choices: Array[Vector2i] = []
				for nb in nbrs:
					if nb != prev_c:
						choices.append(nb)
				next_c = choices[randi() % choices.size()]
			elif nbrs.size() == 1:
				next_c = nbrs[0]
			car["from"] = cur_c
			car["to"] = next_c
			nt = fmod(nt, 1.0)
		car["t"] = nt
		var p0: Vector2 = _cell_center(car["from"])
		var p1: Vector2 = _cell_center(car["to"])
		var dvec: Vector2 = (p1 - p0).normalized() if p0.distance_to(p1) > 0.1 else Vector2.RIGHT
		var right_lane := Vector2(-dvec.y, dvec.x) * 6.5
		car["dir"] = dvec
		car["pos"] = p0.lerp(p1, nt) + right_lane

	# 6. Move Pedestrians cleanly along sidewalks!
	for person in _people:
		_tick_seen_dict(person["seen"], dt)
		var p_spd: float = float(person["spd"]) * (1.2 if rush_hour_left > 0.0 else 1.0)
		var nt2: float = float(person["t"]) + (p_spd / TILE) * dt
		if nt2 >= 1.0:
			var prev_c2: Vector2i = person["from"]
			var cur_c2: Vector2i = person["to"]
			var nbrs2: Array[Vector2i] = _road_neighbors(cur_c2)
			var next_c2: Vector2i = prev_c2
			if nbrs2.size() > 1:
				var choices2: Array[Vector2i] = []
				for nb2 in nbrs2:
					if nb2 != prev_c2:
						choices2.append(nb2)
				# Tier 3/4 Neon Billboards gently attract strolling pedestrians!
				next_c2 = _pick_pedestrian_next(choices2)
			elif nbrs2.size() == 1:
				next_c2 = nbrs2[0]
			person["from"] = cur_c2
			person["to"] = next_c2
			nt2 = fmod(nt2, 1.0)
		person["t"] = nt2
		var q0: Vector2 = _cell_center(person["from"])
		var q1: Vector2 = _cell_center(person["to"])
		var dv2: Vector2 = (q1 - q0).normalized() if q0.distance_to(q1) > 0.1 else Vector2.RIGHT
		var sw_off := Vector2(-dv2.y, dv2.x) * (15.5 * float(person["side"]))
		person["pos"] = q0.lerp(q1, nt2) + sw_off

	# 7. Score Passing Cars & Pedestrians inside Advertisement Board Zones!
	for bd in _boards:
		var bid: int = int(bd["id"])
		var bpos: Vector2 = bd["pos"]
		var t_info: Dictionary = CityData.get_tier_info(int(bd["tier"]))
		var rad_px: float = float(t_info["radius_tiles"]) * TILE
		var rad2: float = rad_px * rad_px
		var mult: float = float(t_info["mult"])
		var cd: float = float(t_info["scan_cd"])
		var bcol: Color = t_info["col"]

		for car2 in _cars:
			var seen_c: Dictionary = car2["seen"]
			if seen_c.has(bid):
				continue
			var cp: Vector2 = car2["pos"]
			if bpos.distance_squared_to(cp) <= rad2:
				seen_c[bid] = cd
				var gain: int = int(round(float(car2["pts"]) * mult))
				_award_impression(bd, cp, gain, true, bcol)

		for per2 in _people:
			var seen_p: Dictionary = per2["seen"]
			if seen_p.has(bid):
				continue
			var pp: Vector2 = per2["pos"]
			if bpos.distance_squared_to(pp) <= rad2:
				seen_p[bid] = cd
				var gain2: int = int(round(float(per2["pts"]) * mult))
				_award_impression(bd, pp, gain2, false, bcol)


func _pick_pedestrian_next(choices: Array[Vector2i]) -> Vector2i:
	if choices.size() <= 1 or _boards.is_empty():
		return choices[0]
	var best_c: Vector2i = choices[randi() % choices.size()]
	if randf() < 0.35:
		var best_d: float = 1e9
		for ch in choices:
			var cp: Vector2 = _cell_center(ch)
			for bd in _boards:
				if int(bd["tier"]) >= 3:
					var d: float = cp.distance_squared_to(bd["pos"])
					if d < best_d:
						best_d = d
						best_c = ch
	return best_c


func _tick_seen_dict(d: Dictionary, dt: float) -> void:
	if d.is_empty():
		return
	var to_del: Array = []
	for k in d.keys():
		var nv: float = float(d[k]) - dt
		if nv <= 0.0:
			to_del.append(k)
		else:
			d[k] = nv
	for dk in to_del:
		d.erase(dk)


func _award_impression(bd: Dictionary, target_pos: Vector2, gain: int, is_car: bool, col: Color) -> void:
	bd["points_earned"] = int(bd["points_earned"]) + gain
	bd["impressions"] = int(bd["impressions"]) + 1
	bd["pulse"] = 1.0

	if _beams.size() < 48:
		_beams.append({"a": bd["pos"], "b": target_pos, "col": col, "age": 0.0, "life": 0.24})
	if _popups.size() < 36:
		_popups.append({"pos": target_pos + Vector2(0.0, -8.0), "text": "+%d" % gain, "col": col, "age": 0.0, "life": 0.72})

	if not is_running:
		return

	score += gain
	if is_car:
		car_impressions += 1
	else:
		person_impressions += 1

	AudioEngine.play("impression", 0.92 + float(int(bd["tier"])) * 0.12 + randf_range(-0.04, 0.04), 0.38)

	# Check Point Milestones for Board Upgrades (and Bonus Boards in Infinity Mode!)
	while score >= next_milestone:
		prev_milestone = next_milestone
		milestones_hit += 1
		upgrade_charges += 1
		var step: float = float(lvl_cfg["upgrade_step"])
		next_milestone += int(round(step * (1.0 + float(milestones_hit) * 0.24)))
		AudioEngine.play("upgrade_ready", 1.0, 0.94)
		if is_infinity and milestones_hit % 2 == 0 and max_boards < 18:
			max_boards += 1
			event_banner.emit("⚡ UPGRADE READY + 1 BONUS ADVERTISEMENT BOARD UNLOCKED (%d MAX)!" % max_boards, Color(0.45, 0.96, 1.0))
		else:
			event_banner.emit("⚡ POINT MILESTONE HIT! UPGRADE READY — CLICK ANY BOARD TO UPGRADE!", Color(1.0, 0.90, 0.34))


func _update_vfx(delta: float) -> void:
	var bi: int = _beams.size() - 1
	while bi >= 0:
		_beams[bi]["age"] = float(_beams[bi]["age"]) + delta
		if float(_beams[bi]["age"]) >= float(_beams[bi]["life"]):
			_beams.remove_at(bi)
		bi -= 1

	var pi: int = _popups.size() - 1
	while pi >= 0:
		_popups[pi]["age"] = float(_popups[pi]["age"]) + delta
		_popups[pi]["pos"] = (_popups[pi]["pos"] as Vector2) + Vector2(0.0, -30.0 * delta)
		if float(_popups[pi]["age"]) >= float(_popups[pi]["life"]):
			_popups.remove_at(pi)
		pi -= 1

	var ri: int = _rings.size() - 1
	while ri >= 0:
		_rings[ri]["age"] = float(_rings[ri]["age"]) + delta
		if float(_rings[ri]["age"]) >= float(_rings[ri]["life"]):
			_rings.remove_at(ri)
		ri -= 1


func _build_summary() -> Dictionary:
	return {
		"level_id": int(lvl_cfg["id"]),
		"level_name": String(lvl_cfg["name"]),
		"is_infinity": is_infinity,
		"score": score,
		"target_points": target_points,
		"car_impressions": car_impressions,
		"person_impressions": person_impressions,
		"total_impressions": car_impressions + person_impressions,
		"boards_placed": _boards.size(),
		"upgrades_done": upgrades_done,
		"buildings_grown": _buildings.size(),
		"elapsed_time": elapsed_time,
	}


func get_current_summary() -> Dictionary:
	return _build_summary()


func _emit_hud() -> void:
	hud_updated.emit({
		"level_name": String(lvl_cfg.get("name", "")),
		"is_infinity": is_infinity,
		"score": score,
		"target_points": target_points,
		"time_left": time_left,
		"elapsed_time": elapsed_time,
		"boards_used": _boards.size(),
		"max_boards": max_boards,
		"upgrade_charges": upgrade_charges,
		"prev_milestone": prev_milestone,
		"next_milestone": next_milestone,
		"car_impressions": car_impressions,
		"person_impressions": person_impressions,
		"buildings_count": _buildings.size(),
		"rush_active": rush_hour_left > 0.0,
		"sim_speed": sim_speed,
		"plan_paused": is_paused_plan,
	})


# =============================================================================
# CRISP 2.5D LIVING CITY, TRAFFIC & NEON BILLBOARD RENDERING (_draw)
# =============================================================================
func _draw() -> void:
	var theme: String = String(lvl_cfg.get("theme", "day"))
	var g_col: Color = lvl_cfg.get("ground_col", Color(0.22, 0.44, 0.28))
	var g_alt: Color = lvl_cfg.get("grass_alt", Color(0.19, 0.40, 0.25))
	var is_night: bool = (theme == "night")
	var is_dusk: bool = (theme == "dusk")

	# Outer viewport border frame
	draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), g_col.darkened(0.45))

	# 1. City Terrain, River Water & Asphalt Roads
	var road_col := Color(0.20, 0.23, 0.29) if not is_night else Color(0.13, 0.15, 0.22)
	var sidewalk_col := Color(0.58, 0.60, 0.64) if not is_night else Color(0.28, 0.31, 0.40)

	for y in range(GRID_H):
		for x in range(GRID_W):
			var r := Rect2(ORIGIN.x + float(x) * TILE, ORIGIN.y + float(y) * TILE, TILE, TILE)
			var t: int = _grid[y][x]
			if t == Tile.WATER:
				var shimmer: float = 0.5 + 0.5 * sin(_anim_t * 2.6 + float(y) * 0.8 + float(x) * 0.4)
				var w_col := Color(0.10, 0.42, 0.68).lerp(Color(0.18, 0.58, 0.82), shimmer * 0.35)
				if is_night:
					w_col = Color(0.05, 0.16, 0.36).lerp(Color(0.10, 0.28, 0.52), shimmer * 0.4)
				draw_rect(r, w_col)
				draw_line(r.position + Vector2(6.0, 14.0 + shimmer * 6.0), r.position + Vector2(TILE - 8.0, 14.0 + shimmer * 6.0), Color(0.75, 0.94, 1.0, 0.22), 2.0)
			elif t == Tile.ROAD:
				# Sidewalk rim + asphalt road core
				draw_rect(r, sidewalk_col)
				draw_rect(r.grow(-4.0), road_col)
				# Seamless asphalt connectors into neighboring roads
				var c := Vector2i(x, y)
				if _is_road(c + Vector2i(1, 0)):
					draw_rect(Rect2(r.position.x + TILE - 5.0, r.position.y + 4.0, 6.0, TILE - 8.0), road_col)
				if _is_road(c + Vector2i(-1, 0)):
					draw_rect(Rect2(r.position.x - 1.0, r.position.y + 4.0, 6.0, TILE - 8.0), road_col)
				if _is_road(c + Vector2i(0, 1)):
					draw_rect(Rect2(r.position.x + 4.0, r.position.y + TILE - 5.0, TILE - 8.0, 6.0), road_col)
				if _is_road(c + Vector2i(0, -1)):
					draw_rect(Rect2(r.position.x + 4.0, r.position.y - 1.0, TILE - 8.0, 6.0), road_col)
				# Dashed yellow lane centerline
				var cen: Vector2 = r.get_center()
				var dash_c := Color(0.96, 0.80, 0.28, 0.72)
				if _is_road(c + Vector2i(1, 0)) or _is_road(c + Vector2i(-1, 0)):
					draw_line(cen + Vector2(-10.0, 0.0), cen + Vector2(10.0, 0.0), dash_c, 1.8)
				if _is_road(c + Vector2i(0, 1)) or _is_road(c + Vector2i(0, -1)):
					draw_line(cen + Vector2(0.0, -10.0), cen + Vector2(0.0, 10.0), dash_c, 1.8)
				# Steel bridge guardrails on river crossings!
				if _bridge_cells.has(c):
					var rail_c := Color(0.84, 0.88, 0.96, 0.92)
					draw_line(r.position + Vector2(0.0, 3.0), r.position + Vector2(TILE, 3.0), rail_c, 3.5)
					draw_line(r.position + Vector2(0.0, TILE - 3.0), r.position + Vector2(TILE, TILE - 3.0), rail_c, 3.5)
			else:
				draw_rect(r, g_col if (x + y) % 2 == 0 else g_alt)

	# 2. Coverage Radius Preview for Placed Boards (subtle glow; bold for selected!)
	for bd in _boards:
		var bid: int = int(bd["id"])
		var bpos: Vector2 = bd["pos"]
		var ti: Dictionary = CityData.get_tier_info(int(bd["tier"]))
		var rad: float = float(ti["radius_tiles"]) * TILE
		var col: Color = ti["col"]
		var is_sel: bool = (bid == _selected_board_id)
		var fill_a: float = 0.16 if is_sel else 0.065
		var rim_a: float = 0.88 if is_sel else 0.34
		draw_circle(bpos, rad, Color(col.r, col.g, col.b, fill_a))
		draw_arc(bpos, rad, 0.0, TAU, 44, Color(col.r, col.g, col.b, rim_a), 2.8 if is_sel else 1.6)

	# 3. Hover Placement / Relocation Preview Circle!
	if is_running and _hover_cell.x >= 0 and (_moving_board_id >= 0 or _boards.size() < max_boards):
		if _get_board_at(_hover_cell).is_empty():
			var valid: bool = _is_valid_board_cell(_hover_cell)
			var h_tier: int = 1
			if _moving_board_id >= 0:
				var mbd: Dictionary = _get_board_by_id(_moving_board_id)
				if not mbd.is_empty():
					h_tier = int(mbd["tier"])
			var hti: Dictionary = CityData.get_tier_info(h_tier)
			var h_rad: float = float(hti["radius_tiles"]) * TILE
			var h_pos: Vector2 = _cell_center(_hover_cell)
			var h_col := Color(0.42, 0.96, 0.72) if valid else Color(1.0, 0.32, 0.34)
			draw_circle(h_pos, h_rad, Color(h_col.r, h_col.g, h_col.b, 0.14 if valid else 0.08))
			draw_arc(h_pos, h_rad, 0.0, TAU, 40, Color(h_col.r, h_col.g, h_col.b, 0.82), 2.4)
			var hr := Rect2(ORIGIN.x + float(_hover_cell.x) * TILE, ORIGIN.y + float(_hover_cell.y) * TILE, TILE, TILE)
			draw_rect(hr, Color(h_col.r, h_col.g, h_col.b, 0.28), true)
			draw_rect(hr, h_col, false, 2.2)

	# 4. 2.5D Extruded Buildings (drawn top-to-bottom for clean depth overlap!)
	for y in range(GRID_H):
		for x in range(GRID_W):
			var c := Vector2i(x, y)
			if not _buildings.has(c):
				continue
			var b: Dictionary = _buildings[c]
			var pop: float = float(b["pop"])
			var k: String = String(b["kind"])
			var col_b: Color = b["col"]
			var h_px: float = float(b["h"]) * pop
			var base_r := Rect2(ORIGIN.x + float(x) * TILE + 4.0, ORIGIN.y + float(y) * TILE + 4.0, TILE - 8.0, TILE - 8.0)

			if k == "park":
				draw_rect(base_r, Color(0.24, 0.64, 0.34))
				for t_off in [Vector2(9.0, 10.0), Vector2(24.0, 12.0), Vector2(16.0, 23.0)]:
					draw_circle(base_r.position + t_off, 6.5 * pop, Color(0.16, 0.48, 0.24))
					draw_circle(base_r.position + t_off + Vector2(-1.5, -1.5), 4.5 * pop, Color(0.32, 0.78, 0.42))
				continue

			# Drop shadow
			draw_rect(Rect2(base_r.position + Vector2(5.0, 5.0), base_r.size), Color(0.02, 0.04, 0.08, 0.36))
			# Side extruded wall
			draw_rect(Rect2(base_r.position.x, base_r.position.y - h_px, base_r.size.x, base_r.size.y + h_px), col_b.darkened(0.32))
			# Lit top rooftop
			var roof_r := Rect2(base_r.position.x, base_r.position.y - h_px, base_r.size.x, base_r.size.y)
			draw_rect(roof_r, col_b)
			draw_rect(roof_r, col_b.lightened(0.28), false, 1.5)

			# Glowing lit facade windows on Dusk / Night maps or Offices/Malls
			var win_c := Color(1.0, 0.90, 0.52, 0.85) if (is_night or is_dusk) else Color(0.84, 0.95, 1.0, 0.65)
			if h_px > 9.0:
				var wy: float = base_r.position.y + base_r.size.y - 6.0
				while wy > base_r.position.y + base_r.size.y - h_px + 4.0:
					for wx in range(4, int(base_r.size.x) - 6, 8):
						draw_rect(Rect2(base_r.position.x + float(wx), wy, 4.0, 3.0), win_c)
					wy -= 6.0

			# Iconic rooftop badges for Subway / Mall / Stadium
			if k == "subway":
				draw_circle(roof_r.get_center(), 8.5, Color(0.10, 0.22, 0.38))
				draw_arc(roof_r.get_center(), 8.5, 0.0, TAU, 16, Color(0.42, 0.96, 1.0), 2.2)
			elif k == "stadium":
				draw_arc(roof_r.get_center(), 11.0, 0.0, TAU, 20, Color(1.0, 0.96, 0.72), 3.0)

	# 5. Live Cars & Pedestrians!
	for car in _cars:
		var pos: Vector2 = car["pos"]
		var dvec: Vector2 = car["dir"]
		var ang: float = atan2(dvec.y, dvec.x)
		var sz: Vector2 = car["sz"]
		draw_set_transform(pos, ang, Vector2.ONE)
		# Soft car headlights at Dusk / Night
		if is_night or is_dusk:
			draw_colored_polygon(PackedVector2Array([
				Vector2(sz.x * 0.5, -sz.y * 0.35),
				Vector2(sz.x * 0.5 + 16.0, -sz.y * 0.95),
				Vector2(sz.x * 0.5 + 16.0, sz.y * 0.95),
				Vector2(sz.x * 0.5, sz.y * 0.35),
			]), Color(1.0, 0.96, 0.74, 0.22 if is_night else 0.12))
		# Drop shadow + painted body + windshield
		draw_rect(Rect2(-sz * 0.5 + Vector2(1.5, 2.0), sz), Color(0.02, 0.04, 0.08, 0.42))
		draw_rect(Rect2(-sz * 0.5, sz), car["col"])
		draw_rect(Rect2(sz.x * 0.06, -sz.y * 0.36, sz.x * 0.26, sz.y * 0.72), Color(0.14, 0.24, 0.36, 0.85))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	for person in _people:
		var pp: Vector2 = person["pos"]
		var bob: float = sin(_anim_t * 10.0 + float(person["ph"])) * 1.4
		draw_circle(pp + Vector2(1.0, 2.0), 3.4, Color(0.02, 0.04, 0.08, 0.38))
		if bool(person["vip"]):
			draw_circle(pp + Vector2(0.0, bob), 5.6, Color(1.0, 0.88, 0.30, 0.45))
		draw_circle(pp + Vector2(0.0, bob), 3.3, person["col"])
		draw_circle(pp + Vector2(0.0, bob - 1.0), 1.5, Color(1.0, 0.94, 0.86))

	# 6. Glowing Impression Scan Beams & Expanding Rings
	for bm in _beams:
		var bu: float = 1.0 - float(bm["age"]) / float(bm["life"])
		var bc: Color = bm["col"]
		draw_line(bm["a"], bm["b"], Color(bc.r, bc.g, bc.b, bu * 0.72), 2.0)

	for rg in _rings:
		var ru: float = float(rg["age"]) / float(rg["life"])
		var rr: float = lerpf(float(rg["r"]), float(rg["max_r"]), ru)
		var rc: Color = rg["col"]
		draw_arc(rg["pos"], rr, 0.0, TAU, 32, Color(rc.r, rc.g, rc.b, (1.0 - ru) * 0.85), 3.0)

	# 7. Placed Advertisement Boards (Sprites + Tier Halo + Upgrade Ready Badge!)
	var font: Font = ThemeDB.fallback_font
	for bd in _boards:
		var bid: int = int(bd["id"])
		var bpos: Vector2 = bd["pos"]
		var tier: int = int(bd["tier"])
		var ti: Dictionary = CityData.get_tier_info(tier)
		var bcol: Color = ti["col"]
		var pop_s: float = 0.5 + 0.5 * sin(minf(1.0, float(bd["pop"])) * PI * 0.5)
		var pulse_s: float = 1.0 + float(bd["pulse"]) * 0.14
		var b_y_off: float = 0.0
		if _buildings.has(bd["cell"]):
			b_y_off = -float((_buildings[bd["cell"]] as Dictionary)["h"]) * 0.75

		var draw_p := bpos + Vector2(0.0, b_y_off - 8.0)
		# Neon ambient glow under Tier 2..4 billboards!
		if tier >= 2:
			draw_circle(draw_p, 24.0 + float(tier) * 4.5, Color(bcol.r, bcol.g, bcol.b, 0.22 + float(bd["pulse"]) * 0.22))

		var b_tex: Texture2D = _board_textures[clampi(tier - 1, 0, _board_textures.size() - 1)]
		if b_tex != null:
			var sz_b: float = (44.0 + float(tier) * 5.0) * pop_s * pulse_s
			draw_texture_rect(b_tex, Rect2(draw_p - Vector2(sz_b * 0.5, sz_b * 0.62), Vector2(sz_b, sz_b)), false)

		# Selected golden target bracket
		if bid == _selected_board_id:
			draw_arc(draw_p, 26.0 + sin(_anim_t * 7.0) * 2.5, 0.0, TAU, 28, Color(1.0, 0.96, 0.68), 3.0)

		# Pulsing "⚡ UP" badge right over upgradeable boards when Upgrade Charge is ready!
		if is_running and upgrade_charges > 0 and tier < 4:
			var up_bob: float = sin(_anim_t * 8.0 + float(bid)) * 3.5
			var badge_p := draw_p + Vector2(0.0, -34.0 + up_bob)
			draw_circle(badge_p, 11.0, Color(1.0, 0.84, 0.20, 0.95))
			if font != null:
				draw_string(font, badge_p + Vector2(-5.0, 5.0), "▲", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.08, 0.10, 0.18))

	# 8. Floating "+PTS" Score Popups!
	if font != null:
		for po in _popups:
			var pu: float = 1.0 - float(po["age"]) / float(po["life"])
			var pp2: Vector2 = po["pos"]
			var pc: Color = po["col"]
			draw_string(font, pp2 + Vector2(-19.0, 1.5), String(po["text"]), HORIZONTAL_ALIGNMENT_CENTER, 40.0, 13, Color(0.02, 0.04, 0.08, pu * 0.85))
			draw_string(font, pp2 + Vector2(-20.0, 0.0), String(po["text"]), HORIZONTAL_ALIGNMENT_CENTER, 40.0, 13, Color(pc.r, pc.g, pc.b, pu))
