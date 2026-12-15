class_name BattleEngine
extends RefCounted
## Core real-time Micro-RTS simulation engine for Micro War Mayhem.
## Handles asymmetric soldiers (cheap slow/inaccurate Riflemen, stationary-deploy MG Teams
## with directional suppression cones, AOE Grenadiers, Snipers, Medics), directional Cover,
## true Line-of-Sight occlusion, Occupyable Buildings with breach/collapse, Sector Capture,
## Victory Ticket drain, HQ destruction, and a tactical Enemy AI Commander.

signal match_ended(summary: Dictionary)
signal unit_recruited(team: int, unit_type: StringName)
signal sector_changed(sector_idx: int, new_owner: int)
signal shake_requested(trauma: float)

const MAX_UNITS_PER_TEAM := 22

var rng := RandomNumberGenerator.new()
var map_data: Dictionary = {}
var demo_mode: bool = false
var is_running: bool = false
var is_paused: bool = false
var is_over: bool = false
var time_scale: float = 1.0
var elapsed: float = 0.0

# Resources & Victory Tickets (0 = Allied Player, 1 = Axis AI)
var req: Array[float] = [170.0, 160.0]
var tickets: Array[float] = [200.0, 200.0]
var max_tickets: float = 200.0
var battle_heat: float = 0.0

# Live entities
var units: Array[Dictionary] = []
var projectiles: Array[Dictionary] = []
var explosions: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var callouts: Array[Dictionary] = []
var order_markers: Array[Dictionary] = []
var _next_unit_id: int = 1

# AI timers
var _ai_timers: Array[float] = [0.6, 0.9]
var _ai_income_mult: float = 1.0
var _ai_think_interval: float = 1.75

# Battle telemetry for After-Action Report
var player_ko: int = 0
var player_losses: int = 0
var buildings_occupied_count: int = 0
var grenade_hits_count: int = 0
var buildings_destroyed_count: int = 0


func setup_match(seed_val: int = 0, is_demo: bool = false) -> void:
	rng.randomize()
	demo_mode = is_demo
	var forced_biome: int = -1 if is_demo else GameState.biome_choice
	map_data = MapGenerator.generate(seed_val, forced_biome)

	var diff: Dictionary = GameState.get_difficulty_cfg()
	max_tickets = 160.0 if is_demo else float(diff["tickets"])
	tickets.assign([max_tickets, max_tickets])

	var supply_lv: int = 0 if is_demo else GameState.get_upgrade_level(&"supply_convoy")
	req.assign([175.0 + float(supply_lv) * 30.0, 165.0])
	_ai_income_mult = 1.0 if is_demo else float(diff["ai_income_mult"])
	_ai_think_interval = 1.45 if is_demo else float(diff["ai_think_interval"])

	units.clear()
	projectiles.clear()
	explosions.clear()
	particles.clear()
	callouts.clear()
	order_markers.clear()
	_next_unit_id = 1

	elapsed = 0.0
	battle_heat = 0.0
	is_running = true
	is_paused = false
	is_over = false
	player_ko = 0
	player_losses = 0
	buildings_occupied_count = 0
	grenade_hits_count = 0
	buildings_destroyed_count = 0
	_ai_timers.assign([0.4, 0.7])

	# Starting asymmetric squads for immediate action!
	var a_rally: Vector2 = map_data["allied_hq"]["rally"]
	var x_rally: Vector2 = map_data["axis_hq"]["rally"]

	_spawn_unit(0, UnitCatalog.TYPE_RIFLEMAN, a_rally + Vector2(0.0, -34.0))
	_spawn_unit(0, UnitCatalog.TYPE_RIFLEMAN, a_rally + Vector2(0.0, 34.0))
	_spawn_unit(0, UnitCatalog.TYPE_MG, a_rally + Vector2(-18.0, 0.0))
	_spawn_unit(0, UnitCatalog.TYPE_GRENADIER, a_rally + Vector2(20.0, 0.0))

	_spawn_unit(1, UnitCatalog.TYPE_RIFLEMAN, x_rally + Vector2(0.0, -34.0))
	_spawn_unit(1, UnitCatalog.TYPE_RIFLEMAN, x_rally + Vector2(0.0, 34.0))
	_spawn_unit(1, UnitCatalog.TYPE_MG, x_rally + Vector2(18.0, 0.0))
	_spawn_unit(1, UnitCatalog.TYPE_GRENADIER, x_rally + Vector2(-20.0, 0.0))

	if demo_mode:
		_spawn_unit(0, UnitCatalog.TYPE_SNIPER, a_rally + Vector2(-22.0, -56.0))
		_spawn_unit(1, UnitCatalog.TYPE_SNIPER, x_rally + Vector2(22.0, 56.0))


func step(raw_delta: float) -> void:
	if not is_running or is_paused or is_over:
		return

	var delta: float = minf(raw_delta, 0.05) * time_scale
	elapsed += delta
	battle_heat = maxf(0.0, battle_heat - delta * 0.45)

	_update_hq_flashes(delta)
	_update_sectors_and_economy(delta)
	_update_ai(delta)
	_update_units(delta)
	_update_projectiles(delta)
	_update_fx(delta)
	_check_win_conditions()


func get_income_rate(team: int) -> float:
	var base: float = 7.5
	if team == 0 and not demo_mode:
		base += float(GameState.get_upgrade_level(&"supply_convoy")) * 1.2
	var owned_sec: int = count_sectors(team)
	var rate: float = base + float(owned_sec) * 4.5
	if team == 1:
		rate *= _ai_income_mult
	return rate


func count_sectors(team: int) -> int:
	var c: int = 0
	for sec in map_data["sectors"]:
		if int(sec["owner"]) == team:
			c += 1
	return c


func count_team_units(team: int) -> int:
	var c: int = 0
	for u in units:
		if int(u["team"]) == team and float(u["hp"]) > 0.0:
			c += 1
	return c


func recruit_unit(team: int, unit_type: StringName) -> Dictionary:
	if is_over:
		return {"ok": false}
	if count_team_units(team) >= MAX_UNITS_PER_TEAM:
		return {"ok": false, "reason": "POP CAP REACHED (%d)" % MAX_UNITS_PER_TEAM}
	var spec: Dictionary = UnitCatalog.get_unit(unit_type)
	var cost: float = float(spec["cost"])
	if req[team] < cost - 0.01:
		return {"ok": false, "reason": "NEED $%d REQ" % int(cost)}

	req[team] -= cost
	var hq: Dictionary = map_data["allied_hq"] if team == 0 else map_data["axis_hq"]
	var rally: Vector2 = hq["rally"] as Vector2
	var jitter := Vector2(rng.randf_range(-18.0, 18.0), rng.randf_range(-36.0, 36.0))
	var spawn_pos: Vector2 = _clamp_to_map(rally + jitter)
	var u: Dictionary = _spawn_unit(team, unit_type, spawn_pos)
	unit_recruited.emit(team, unit_type)
	if team == 0 and not demo_mode:
		SfxPlayer.play_recruit()
		_add_callout(spawn_pos + Vector2(0.0, -14.0), "%s READY!" % str(spec["short"]), UiThemeFactory.ALLIED_BLUE)
	return {"ok": true, "unit": u}


func _spawn_unit(team: int, unit_type: StringName, pos: Vector2) -> Dictionary:
	var stats: Dictionary = UnitCatalog.get_effective_stats(unit_type, team)
	var facing: float = 0.0 if team == 0 else PI
	var u: Dictionary = {
		"id": _next_unit_id,
		"team": team,
		"type": unit_type,
		"short": str(stats["short"]),
		"name": str(stats["name"]),
		"pos": pos,
		"vel": Vector2.ZERO,
		"facing": facing,
		"hp": float(stats["max_hp"]),
		"max_hp": float(stats["max_hp"]),
		"speed": float(stats["speed"]),
		"radius": float(stats["radius"]),
		"range": float(stats["range"]),
		"cooldown": float(stats["cooldown"]),
		"fire_timer": rng.randf_range(0.05, 0.35),
		"damage": float(stats["damage"]),
		"spread": float(stats["spread"]),
		"proj_speed": float(stats["proj_speed"]),
		"needs_setup": bool(stats["needs_setup"]),
		"setup_time": float(stats["setup_time"]),
		"setup_state": 0, # 0 = mobile/packed, 1 = deploying, 2 = deployed
		"setup_progress": 0.0,
		"cone_half_rad": float(stats["cone_half_rad"]),
		"suppress_hit": float(stats["suppress_hit"]),
		"is_explosive": bool(stats["is_explosive"]),
		"blast_radius": float(stats["blast_radius"]),
		"building_mult": float(stats["building_mult"]),
		"pierce_cover": float(stats["pierce_cover"]),
		"heal_rate": float(stats["heal_rate"]),
		"heal_radius": float(stats["heal_radius"]),
		"accent": stats["accent"],
		"suppression": 0.0,
		"cover_level": 0, # 0 none, 1 light, 2 heavy, 3 garrison
		"garrison_id": -1,
		"order_type": &"idle", # idle, move, attack_move, target_unit, target_building, target_hq, enter_building
		"move_target": pos,
		"target_id": -1,
		"muzzle_flash": 0.0,
		"walk_phase": rng.randf_range(0.0, TAU),
		"hit_flash": 0.0,
		"heal_pulse": 0.0,
		"selected": false,
	}
	_next_unit_id += 1
	units.append(u)
	return u


# =========================================================
# PLAYER & AI TACTICAL ORDERS
# =========================================================
func order_move_group(unit_ids: Array[int], dest: Vector2, attack_move: bool = false, is_player: bool = true) -> void:
	if unit_ids.is_empty():
		return
	var slots: Array[Vector2] = compute_formation_positions(dest, unit_ids.size())
	for idx in range(unit_ids.size()):
		var u: Dictionary = find_unit_by_id(unit_ids[idx])
		if u.is_empty():
			continue
		if int(u["garrison_id"]) != -1:
			ungarrison_unit(u, dest)
		u["order_type"] = &"attack_move" if attack_move else &"move"
		u["move_target"] = slots[idx]
		u["target_id"] = -1
		if bool(u["needs_setup"]):
			u["setup_state"] = 0
			u["setup_progress"] = 0.0
	if is_player:
		SfxPlayer.play_order_confirm()
		_add_order_marker(dest, UiThemeFactory.BLAST_ORANGE if attack_move else UiThemeFactory.COVER_GREEN, "ATK" if attack_move else "MOVE")


func order_attack_unit(unit_ids: Array[int], enemy_id: int, is_player: bool = true) -> void:
	var enemy: Dictionary = find_unit_by_id(enemy_id)
	if enemy.is_empty():
		return
	for uid in unit_ids:
		var u: Dictionary = find_unit_by_id(uid)
		if u.is_empty():
			continue
		u["order_type"] = &"target_unit"
		u["target_id"] = enemy_id
	if is_player:
		SfxPlayer.play_order_confirm()
		_add_order_marker(enemy["pos"] as Vector2, UiThemeFactory.AXIS_RED, "TARGET")


func order_attack_building(unit_ids: Array[int], b_id: int, is_player: bool = true) -> void:
	var b: Dictionary = find_building_by_id(b_id)
	if b.is_empty() or bool(b["destroyed"]):
		return
	for uid in unit_ids:
		var u: Dictionary = find_unit_by_id(uid)
		if u.is_empty():
			continue
		u["order_type"] = &"target_building"
		u["target_id"] = b_id
	if is_player:
		SfxPlayer.play_order_confirm()
		_add_order_marker(b["pos"] as Vector2, UiThemeFactory.BLAST_ORANGE, "BREACH")


func order_attack_hq(unit_ids: Array[int], target_team: int, is_player: bool = true) -> void:
	var hq: Dictionary = map_data["allied_hq"] if target_team == 0 else map_data["axis_hq"]
	for uid in unit_ids:
		var u: Dictionary = find_unit_by_id(uid)
		if u.is_empty():
			continue
		u["order_type"] = &"target_hq"
		u["target_id"] = target_team
	if is_player:
		SfxPlayer.play_order_confirm()
		_add_order_marker(hq["pos"] as Vector2, UiThemeFactory.AXIS_RED, "ASSAULT HQ")


func order_enter_building(unit_ids: Array[int], b_id: int, is_player: bool = true) -> void:
	var b: Dictionary = find_building_by_id(b_id)
	if b.is_empty() or bool(b["destroyed"]):
		return
	for uid in unit_ids:
		var u: Dictionary = find_unit_by_id(uid)
		if u.is_empty():
			continue
		if int(u["garrison_id"]) == b_id:
			continue
		if int(u["garrison_id"]) != -1:
			ungarrison_unit(u, b["pos"] as Vector2)
		u["order_type"] = &"enter_building"
		u["target_id"] = b_id
		u["move_target"] = b["pos"] as Vector2
		if bool(u["needs_setup"]):
			u["setup_state"] = 0
			u["setup_progress"] = 0.0
	if is_player:
		SfxPlayer.play_order_confirm()
		_add_order_marker(b["pos"] as Vector2, UiThemeFactory.ALLIED_BLUE, "OCCUPY")


func order_stop_and_deploy(unit_ids: Array[int], face_point: Vector2 = Vector2.ZERO, is_player: bool = true) -> void:
	for uid in unit_ids:
		var u: Dictionary = find_unit_by_id(uid)
		if u.is_empty():
			continue
		u["order_type"] = &"idle"
		u["move_target"] = u["pos"] as Vector2
		u["target_id"] = -1
		if face_point != Vector2.ZERO:
			var d: Vector2 = face_point - (u["pos"] as Vector2)
			if d.length() > 6.0:
				u["facing"] = d.angle()
		if bool(u["needs_setup"]) and int(u["setup_state"]) == 0:
			u["setup_state"] = 1
			u["setup_progress"] = 0.0
	if is_player and not unit_ids.is_empty():
		SfxPlayer.play_order_confirm()


func ungarrison_building(b_id: int, exit_toward: Vector2 = Vector2.ZERO, is_player: bool = true) -> Array[int]:
	var b: Dictionary = find_building_by_id(b_id)
	var freed: Array[int] = []
	if b.is_empty():
		return freed
	var occ_copy: Array = (b["occupants"] as Array).duplicate()
	for uid in occ_copy:
		var u: Dictionary = find_unit_by_id(int(uid))
		if not u.is_empty():
			ungarrison_unit(u, exit_toward)
			freed.append(int(uid))
	if is_player and not freed.is_empty():
		SfxPlayer.play_garrison()
		if exit_toward != Vector2.ZERO:
			order_move_group(freed, exit_toward, false, false)
	return freed


func ungarrison_unit(u: Dictionary, toward: Vector2 = Vector2.ZERO) -> void:
	var bid: int = int(u["garrison_id"])
	if bid == -1:
		return
	var b: Dictionary = find_building_by_id(bid)
	u["garrison_id"] = -1
	if not b.is_empty():
		var occ: Array = b["occupants"]
		occ.erase(int(u["id"]))
		if occ.is_empty():
			b["team"] = -1
		var bpos: Vector2 = b["pos"] as Vector2
		var bsz: Vector2 = b["size"] as Vector2
		var dir: Vector2 = (toward - bpos) if toward != Vector2.ZERO else Vector2(-1.0 if int(u["team"]) == 0 else 1.0, 0.0)
		if dir.length() < 1.0:
			dir = Vector2(0.0, 1.0)
		dir = dir.normalized()
		var exit_dist: float = maxf(bsz.x, bsz.y) * 0.56 + 14.0
		u["pos"] = _clamp_to_map(bpos + dir * exit_dist + Vector2(rng.randf_range(-10.0, 10.0), rng.randf_range(-10.0, 10.0)))
	if bool(u["needs_setup"]):
		u["setup_state"] = 0
		u["setup_progress"] = 0.0


func compute_formation_positions(dest: Vector2, count: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if count <= 0:
		return out
	# Check if destination is right beside a Tank Trap or Burnt-Out Tank for smart CoH Cover Snap!
	var cover_obs: Dictionary = find_nearest_cover_obstacle(dest, 48.0)
	if not cover_obs.is_empty():
		var obs_pos: Vector2 = cover_obs["pos"] as Vector2
		var obs_r: float = float(cover_obs["radius"])
		var base_ang: float = (dest - obs_pos).angle()
		for i in range(count):
			var spread_i: float = float(i) - float(count - 1) * 0.5
			var ang: float = base_ang + spread_i * 0.44
			var p: Vector2 = obs_pos + Vector2(cos(ang), sin(ang)) * (obs_r + 14.0)
			out.append(_clamp_to_map(p))
		return out

	# Standard tactical grid formation spread
	var cols: int = mini(count, 4)
	var spacing: float = 24.0
	for i in range(count):
		var row: int = i / cols
		var col: int = i % cols
		var row_count: int = mini(cols, count - row * cols)
		var ox: float = (float(col) - float(row_count - 1) * 0.5) * spacing
		var oy: float = (float(row) - float((count - 1) / cols) * 0.5) * spacing
		out.append(_clamp_to_map(dest + Vector2(ox, oy)))
	return out


func find_nearest_cover_obstacle(pos: Vector2, max_dist: float) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = max_dist
	for obs in map_data.get("obstacles", []):
		var kind: StringName = obs["kind"]
		if kind == &"tank_trap" or kind == &"tank_wreck":
			var d: float = pos.distance_to(obs["pos"] as Vector2) - float(obs["radius"])
			if d < best_d:
				best_d = d
				best = obs
	return best


# =========================================================
# SECTORS, ECONOMY & TICKETS
# =========================================================
func _update_hq_flashes(delta: float) -> void:
	var ahq: Dictionary = map_data["allied_hq"]
	var xhq: Dictionary = map_data["axis_hq"]
	ahq["flash"] = maxf(0.0, float(ahq["flash"]) - delta)
	xhq["flash"] = maxf(0.0, float(xhq["flash"]) - delta)
	for b in map_data["buildings"]:
		b["flash"] = maxf(0.0, float(b["flash"]) - delta)


func _update_sectors_and_economy(delta: float) -> void:
	# Passive & Sector Requisition income
	req[0] = minf(999.0, req[0] + get_income_rate(0) * delta)
	req[1] = minf(999.0, req[1] + get_income_rate(1) * delta)

	# Capture point progression
	for sec in map_data["sectors"]:
		var sp: Vector2 = sec["pos"] as Vector2
		var sr: float = float(sec["radius"])
		var allied_near: int = 0
		var axis_near: int = 0
		for u in units:
			if float(u["hp"]) <= 0.0 or int(u["garrison_id"]) != -1:
				continue
			if (u["pos"] as Vector2).distance_to(sp) <= sr + 14.0:
				if int(u["team"]) == 0:
					allied_near += 1
				else:
					axis_near += 1

		var prev_owner: int = int(sec["owner"])
		var prog: float = float(sec["progress"])
		if allied_near > 0 and axis_near == 0:
			var rate: float = 16.0 + float(mini(allied_near, 4)) * 6.5
			prog = minf(100.0, prog + rate * delta)
		elif axis_near > 0 and allied_near == 0:
			var rate2: float = 16.0 + float(mini(axis_near, 4)) * 6.5
			prog = maxf(-100.0, prog - rate2 * delta)

		sec["progress"] = prog
		if prog >= 100.0 and prev_owner != 0:
			sec["owner"] = 0
			sector_changed.emit(int(sec["id"]), 0)
			if not demo_mode:
				SfxPlayer.play_sector_capture(true)
			_add_callout(sp + Vector2(0.0, -26.0), "SECTOR CAPTURED!", UiThemeFactory.ALLIED_BLUE)
		elif prog <= -100.0 and prev_owner != 1:
			sec["owner"] = 1
			sector_changed.emit(int(sec["id"]), 1)
			if not demo_mode:
				SfxPlayer.play_sector_capture(false)
			_add_callout(sp + Vector2(0.0, -26.0), "SECTOR LOST!", UiThemeFactory.AXIS_RED)
		elif absf(prog) < 25.0 and prev_owner != -1:
			sec["owner"] = -1

	# Company of Heroes Victory Ticket Drain when holding majority (2+ of 3 sectors)!
	var a_sec: int = count_sectors(0)
	var x_sec: int = count_sectors(1)
	if a_sec > x_sec:
		var drain: float = 2.4 * float(a_sec - x_sec)
		tickets[1] = maxf(0.0, tickets[1] - drain * delta)
	elif x_sec > a_sec:
		var drain2: float = 2.4 * float(x_sec - a_sec)
		tickets[0] = maxf(0.0, tickets[0] - drain2 * delta)


# =========================================================
# TACTICAL AI COMMANDER
# =========================================================
func _update_ai(delta: float) -> void:
	var teams_to_run: Array[int] = [1]
	if demo_mode:
		teams_to_run.push_front(0)
	for team in teams_to_run:
		_ai_timers[team] -= delta
		if _ai_timers[team] > 0.0:
			continue
		_ai_timers[team] = _ai_think_interval * rng.randf_range(0.85, 1.18)
		_run_ai_for_team(team)


func _run_ai_for_team(team: int) -> void:
	var enemy_team: int = 1 - team
	var my_units: Array[Dictionary] = []
	var count_by_type: Dictionary = {}
	for u in units:
		if int(u["team"]) == team and float(u["hp"]) > 0.0:
			my_units.append(u)
			var t: StringName = u["type"]
			count_by_type[t] = int(count_by_type.get(t, 0)) + 1

	# 1) Recruiting logic: smart combined-arms composition!
	if my_units.size() < 11:
		var want: StringName = UnitCatalog.TYPE_RIFLEMAN
		var r_cnt: int = int(count_by_type.get(UnitCatalog.TYPE_RIFLEMAN, 0))
		var mg_cnt: int = int(count_by_type.get(UnitCatalog.TYPE_MG, 0))
		var gr_cnt: int = int(count_by_type.get(UnitCatalog.TYPE_GRENADIER, 0))
		var sn_cnt: int = int(count_by_type.get(UnitCatalog.TYPE_SNIPER, 0))
		var md_cnt: int = int(count_by_type.get(UnitCatalog.TYPE_MEDIC, 0))

		# Check if opponent has occupied buildings -> recruit Grenadier to breach!
		var enemy_has_building: bool = false
		for b in map_data["buildings"]:
			if int(b["team"]) == enemy_team and not bool(b["destroyed"]):
				enemy_has_building = true
				break

		if r_cnt < 3:
			want = UnitCatalog.TYPE_RIFLEMAN
		elif enemy_has_building and gr_cnt < 3:
			want = UnitCatalog.TYPE_GRENADIER
		elif mg_cnt < 2:
			want = UnitCatalog.TYPE_MG
		elif gr_cnt < 2:
			want = UnitCatalog.TYPE_GRENADIER
		elif md_cnt < 1 and my_units.size() >= 5:
			want = UnitCatalog.TYPE_MEDIC
		elif sn_cnt < 1 and elapsed > 20.0:
			want = UnitCatalog.TYPE_SNIPER
		else:
			var roll: float = rng.randf()
			if roll < 0.42:
				want = UnitCatalog.TYPE_RIFLEMAN
			elif roll < 0.68:
				want = UnitCatalog.TYPE_GRENADIER
			elif roll < 0.88:
				want = UnitCatalog.TYPE_MG
			else:
				want = UnitCatalog.TYPE_SNIPER

		var spec: Dictionary = UnitCatalog.get_unit(want)
		if req[team] >= float(spec["cost"]):
			recruit_unit(team, want)

	# 2) Tactical movement, garrisoning & target assignment for idle units
	for u in my_units:
		if int(u["garrison_id"]) != -1:
			# Eject from building if it's about to collapse!
			var cur_b: Dictionary = find_building_by_id(int(u["garrison_id"]))
			if not cur_b.is_empty() and float(cur_b["hp"]) < float(cur_b["max_hp"]) * 0.22:
				ungarrison_unit(u, map_data["axis_hq"]["pos"] if team == 1 else map_data["allied_hq"]["pos"])
			continue

		if str(u["order_type"]) != "idle":
			continue

		var utype: StringName = u["type"]
		var upos: Vector2 = u["pos"] as Vector2

		var single_id: Array[int] = [int(u["id"])]

		# Grenadiers hunt enemy-occupied buildings first!
		if utype == UnitCatalog.TYPE_GRENADIER:
			var eb: Dictionary = _find_nearest_enemy_building(upos, enemy_team)
			if not eb.is_empty():
				order_attack_building(single_id, int(eb["id"]), false)
				continue

		# MGs & Riflemen love garrisoning empty strategic buildings near midfield!
		if (utype == UnitCatalog.TYPE_MG or utype == UnitCatalog.TYPE_RIFLEMAN) and rng.randf() < 0.45:
			var gb: Dictionary = _find_good_garrison_building(upos, team)
			if not gb.is_empty():
				order_enter_building(single_id, int(gb["id"]), false)
				continue

		# Otherwise push toward an unowned capture sector (or enemy HQ if holding all 3!)
		var target_sec: Dictionary = _pick_ai_sector(upos, team)
		if not target_sec.is_empty():
			var sp: Vector2 = target_sec["pos"] as Vector2
			var offset := Vector2(rng.randf_range(-34.0, 34.0), rng.randf_range(-34.0, 34.0))
			# MGs set up slightly back from the flag facing enemy side!
			if utype == UnitCatalog.TYPE_MG:
				offset = Vector2(64.0 if team == 1 else -64.0, rng.randf_range(-28.0, 28.0))
			order_move_group(single_id, _clamp_to_map(sp + offset), true, false)
		else:
			order_attack_hq(single_id, enemy_team, false)


func _find_nearest_enemy_building(from: Vector2, enemy_team: int) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = 99999.0
	for b in map_data["buildings"]:
		if not bool(b["destroyed"]) and int(b["team"]) == enemy_team and not (b["occupants"] as Array).is_empty():
			var d: float = from.distance_to(b["pos"] as Vector2)
			if d < best_d:
				best_d = d
				best = b
	return best


func _find_good_garrison_building(from: Vector2, team: int) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = 380.0
	for b in map_data["buildings"]:
		if bool(b["destroyed"]):
			continue
		var bt: int = int(b["team"])
		if bt != -1 and bt != team:
			continue
		var occ: Array = b["occupants"]
		if occ.size() >= mini(2, int(b["capacity"])):
			continue
		var d: float = from.distance_to(b["pos"] as Vector2)
		if d < best_d:
			best_d = d
			best = b
	return best


func _pick_ai_sector(from: Vector2, team: int) -> Dictionary:
	var best: Dictionary = {}
	var best_score: float = -99999.0
	for sec in map_data["sectors"]:
		if int(sec["owner"]) == team:
			continue
		var d: float = from.distance_to(sec["pos"] as Vector2)
		var score: float = 1000.0 - d + rng.randf_range(-110.0, 110.0)
		if score > best_score:
			best_score = score
			best = sec
	return best


# =========================================================
# UNIT MOVEMENT, COVER, DEPLOYMENT & COMBAT
# =========================================================
func _update_units(delta: float) -> void:
	for u in units:
		if float(u["hp"]) <= 0.0:
			continue
		u["muzzle_flash"] = maxf(0.0, float(u["muzzle_flash"]) - delta)
		u["hit_flash"] = maxf(0.0, float(u["hit_flash"]) - delta)
		u["heal_pulse"] = maxf(0.0, float(u["heal_pulse"]) - delta)
		u["fire_timer"] = maxf(0.0, float(u["fire_timer"]) - delta)

		# Suppression decay (faster when in cover or garrisoned)
		var sup: float = float(u["suppression"])
		if sup > 0.0:
			var decay: float = 24.0 if int(u["cover_level"]) >= 2 else 14.0
			u["suppression"] = maxf(0.0, sup - decay * delta)

		# Medic Healing Aura (heals nearby friendly soldiers + repairs garrisoned building!)
		if float(u["heal_rate"]) > 0.0:
			_apply_medic_aura(u, delta)

		# Garrisoned unit behavior
		if int(u["garrison_id"]) != -1:
			_step_garrisoned_unit(u, delta)
			continue

		# Field unit movement + cover evaluation + combat
		_step_field_unit(u, delta)

	# Soft unit-to-unit separation so troops never stack into a single blob
	_separate_field_units(delta)

	# Remove dead units cleanly
	var alive: Array[Dictionary] = []
	for u in units:
		if float(u["hp"]) > 0.0:
			alive.append(u)
	units = alive


func _apply_medic_aura(medic: Dictionary, delta: float) -> void:
	var mpos: Vector2 = medic["pos"] as Vector2
	var team: int = int(medic["team"])
	var h_rad: float = float(medic["heal_radius"])
	var h_rate: float = float(medic["heal_rate"])
	var healed_any: bool = false

	var gid: int = int(medic["garrison_id"])
	if gid != -1:
		var b: Dictionary = find_building_by_id(gid)
		if not b.is_empty() and not bool(b["destroyed"]) and float(b["hp"]) < float(b["max_hp"]):
			b["hp"] = minf(float(b["max_hp"]), float(b["hp"]) + h_rate * 1.4 * delta)
			healed_any = true

	for ally in units:
		if int(ally["team"]) != team or float(ally["hp"]) <= 0.0:
			continue
		if float(ally["hp"]) >= float(ally["max_hp"]) - 0.1:
			continue
		var same_b: bool = (gid != -1 and int(ally["garrison_id"]) == gid)
		if same_b or (ally["pos"] as Vector2).distance_to(mpos) <= h_rad:
			ally["hp"] = minf(float(ally["max_hp"]), float(ally["hp"]) + h_rate * delta)
			healed_any = true

	if healed_any:
		medic["heal_pulse"] = 0.25


func _step_garrisoned_unit(u: Dictionary, delta: float) -> void:
	var b: Dictionary = find_building_by_id(int(u["garrison_id"]))
	if b.is_empty() or bool(b["destroyed"]):
		u["garrison_id"] = -1
		return

	u["pos"] = b["pos"] as Vector2
	u["cover_level"] = 3
	# MGs deploy super quickly inside building windows!
	if bool(u["needs_setup"]):
		if int(u["setup_state"]) < 2:
			u["setup_state"] = 1
			u["setup_progress"] = float(u["setup_progress"]) + delta * 3.0
			if float(u["setup_progress"]) >= float(u["setup_time"]):
				u["setup_state"] = 2

	# Acquire target within boosted garrison range (+22%)
	var eff_range: float = float(u["range"]) * 1.22
	var target_info: Dictionary = _acquire_combat_target(u, eff_range, true)
	if not target_info.is_empty():
		var tpos: Vector2 = target_info["pos"] as Vector2
		u["facing"] = (tpos - (b["pos"] as Vector2)).angle()
		if not bool(u["needs_setup"]) or int(u["setup_state"]) == 2:
			_try_fire_weapon(u, target_info)


func _step_field_unit(u: Dictionary, delta: float) -> void:
	var upos: Vector2 = u["pos"] as Vector2
	var order: StringName = u["order_type"]
	var eff_range: float = float(u["range"])
	var is_mg: bool = bool(u["needs_setup"])

	# Determine desired movement vs combat target
	var wants_to_move: bool = false
	var move_goal: Vector2 = u["move_target"] as Vector2
	var combat_target: Dictionary = {}

	if order == &"enter_building":
		var b: Dictionary = find_building_by_id(int(u["target_id"]))
		if b.is_empty() or bool(b["destroyed"]) or (int(b["team"]) != -1 and int(b["team"]) != int(u["team"])):
			u["order_type"] = &"idle"
		else:
			var bpos: Vector2 = b["pos"] as Vector2
			var bsz: Vector2 = b["size"] as Vector2
			var enter_r: float = maxf(bsz.x, bsz.y) * 0.54 + 14.0
			if upos.distance_to(bpos) <= enter_r:
				var occ: Array = b["occupants"]
				if occ.size() < int(b["capacity"]):
					occ.append(int(u["id"]))
					b["team"] = int(u["team"])
					u["garrison_id"] = int(b["id"])
					u["pos"] = bpos
					u["order_type"] = &"idle"
					if int(u["team"]) == 0:
						buildings_occupied_count += 1
						if not demo_mode:
							SfxPlayer.play_garrison()
							_add_callout(bpos + Vector2(0.0, -24.0), "OCCUPIED!", UiThemeFactory.ALLIED_BLUE)
					return
				else:
					u["order_type"] = &"idle"
			else:
				wants_to_move = true
				move_goal = bpos
	elif order == &"target_unit":
		var en: Dictionary = find_unit_by_id(int(u["target_id"]))
		if en.is_empty() or float(en["hp"]) <= 0.0:
			u["order_type"] = &"idle"
		else:
			var epos: Vector2 = en["pos"] as Vector2
			var d: float = upos.distance_to(epos)
			var can_see: bool = _can_hit_target(u, epos, int(en["garrison_id"]))
			if d <= eff_range * 0.96 and can_see:
				combat_target = {"kind": &"unit", "ref": en, "pos": epos}
			else:
				wants_to_move = true
				move_goal = epos
	elif order == &"target_building":
		var b2: Dictionary = find_building_by_id(int(u["target_id"]))
		if b2.is_empty() or bool(b2["destroyed"]) or int(b2["team"]) == int(u["team"]):
			u["order_type"] = &"idle"
		else:
			var bpos2: Vector2 = b2["pos"] as Vector2
			var d2: float = upos.distance_to(bpos2)
			if d2 <= eff_range * 0.96 and _can_hit_target(u, bpos2, int(b2["id"])):
				combat_target = {"kind": &"building", "ref": b2, "pos": bpos2}
			else:
				wants_to_move = true
				move_goal = bpos2
	elif order == &"target_hq":
		var t_team: int = int(u["target_id"])
		var hq: Dictionary = map_data["allied_hq"] if t_team == 0 else map_data["axis_hq"]
		var hpos: Vector2 = hq["pos"] as Vector2
		if upos.distance_to(hpos) <= eff_range * 0.94:
			combat_target = {"kind": &"hq", "ref": hq, "pos": hpos}
		else:
			wants_to_move = true
			move_goal = hpos
	elif order == &"move":
		if upos.distance_to(move_goal) > 8.0:
			wants_to_move = true
		else:
			u["order_type"] = &"idle"
	elif order == &"attack_move":
		combat_target = _acquire_combat_target(u, eff_range, false)
		if combat_target.is_empty():
			if upos.distance_to(move_goal) > 10.0:
				wants_to_move = true
			else:
				u["order_type"] = &"idle"
	else:
		combat_target = _acquire_combat_target(u, eff_range, false)

	# Execute movement if needed
	if wants_to_move:
		var sup: float = float(u["suppression"])
		var sup_slow: float = 0.28 if sup >= 80.0 else (0.60 if sup >= 40.0 else 1.0)
		var move_spd: float = float(u["speed"]) * sup_slow
		var desired_dir: Vector2 = (move_goal - upos).normalized()
		var steer_dir: Vector2 = _avoid_obstacles_dir(upos, desired_dir, float(u["radius"]))
		var new_pos: Vector2 = _clamp_to_map(upos + steer_dir * move_spd * delta)
		new_pos = _resolve_solid_collisions(new_pos, float(u["radius"]), int(u["target_id"]) if order == &"enter_building" else -1)
		u["vel"] = (new_pos - upos) / maxf(0.001, delta)
		u["pos"] = new_pos
		u["facing"] = lerp_angle(float(u["facing"]), steer_dir.angle(), clampf(delta * 10.0, 0.0, 1.0))
		u["walk_phase"] = float(u["walk_phase"]) + delta * (8.5 * sup_slow)
		if is_mg:
			u["setup_state"] = 0
			u["setup_progress"] = 0.0
	else:
		u["vel"] = Vector2.ZERO
		# Stationary! Update MG tripod setup or combat facing
		if is_mg:
			_step_mg_setup_and_fire(u, combat_target, delta)
		elif not combat_target.is_empty():
			var tpos: Vector2 = combat_target["pos"] as Vector2
			u["facing"] = lerp_angle(float(u["facing"]), (tpos - upos).angle(), clampf(delta * 12.0, 0.0, 1.0))
			_try_fire_weapon(u, combat_target)

	# Mobile units (non-MG) can also fire on the move at opportunistic targets (with extra inaccuracy!)
	if wants_to_move and not is_mg and order != &"enter_building":
		var opp: Dictionary = _acquire_combat_target(u, eff_range * 0.90, false)
		if not opp.is_empty():
			_try_fire_weapon(u, opp, true)

	# Update directional ambient cover level for UI shield display
	u["cover_level"] = _compute_ambient_cover_level(u["pos"] as Vector2)


func _step_mg_setup_and_fire(u: Dictionary, combat_target: Dictionary, delta: float) -> void:
	var st: int = int(u["setup_state"])
	var upos: Vector2 = u["pos"] as Vector2
	var cone: float = float(u["cone_half_rad"])

	# If we have a target while DEPLOYED, verify it's inside our firing arc cone!
	if st == 2:
		var cone_target: Dictionary = _acquire_combat_target(u, float(u["range"]), false, true)
		if not cone_target.is_empty():
			_try_fire_weapon(u, cone_target)
			return
		# If an enemy is outside our cone, pack up and rotate toward them!
		if not combat_target.is_empty():
			var ang_to: float = ((combat_target["pos"] as Vector2) - upos).angle()
			if absf(angle_difference(float(u["facing"]), ang_to)) > cone:
				u["facing"] = ang_to
				u["setup_state"] = 1
				u["setup_progress"] = 0.0
		return

	# Begin deploying automatically when stationary!
	if st == 0:
		if not combat_target.is_empty():
			u["facing"] = ((combat_target["pos"] as Vector2) - upos).angle()
		u["setup_state"] = 1
		u["setup_progress"] = 0.0
	elif st == 1:
		if not combat_target.is_empty():
			u["facing"] = lerp_angle(float(u["facing"]), ((combat_target["pos"] as Vector2) - upos).angle(), clampf(delta * 6.0, 0.0, 1.0))
		u["setup_progress"] = float(u["setup_progress"]) + delta
		if float(u["setup_progress"]) >= float(u["setup_time"]):
			u["setup_state"] = 2
			if int(u["team"]) == 0 and not demo_mode:
				SfxPlayer.play_mg_deploy()
				_add_callout(upos + Vector2(0.0, -16.0), "MG DEPLOYED!", UiThemeFactory.BRASS_GOLD)


func _acquire_combat_target(u: Dictionary, max_r: float, is_garrisoned: bool, enforce_mg_cone: bool = false) -> Dictionary:
	var upos: Vector2 = u["pos"] as Vector2
	var my_team: int = int(u["team"])
	var enemy_team: int = 1 - my_team
	var facing: float = float(u["facing"])
	var cone: float = float(u["cone_half_rad"])
	var my_b_id: int = int(u["garrison_id"])

	var best: Dictionary = {}
	var best_score: float = -99999.0

	# 1) Enemy soldiers (field + garrisoned!)
	for en in units:
		if int(en["team"]) != enemy_team or float(en["hp"]) <= 0.0:
			continue
		var epos: Vector2 = en["pos"] as Vector2
		var d: float = upos.distance_to(epos)
		if d > max_r:
			continue
		if enforce_mg_cone and not is_garrisoned:
			if absf(angle_difference(facing, (epos - upos).angle())) > cone:
				continue
		if not _can_hit_target(u, epos, int(en["garrison_id"]), my_b_id):
			continue
		var score: float = 500.0 - d
		# Snipers prioritize deployed MGs! Grenadiers prioritize garrisoned troops & clusters!
		if u["type"] == UnitCatalog.TYPE_SNIPER and en["type"] == UnitCatalog.TYPE_MG:
			score += 180.0
		if bool(u["is_explosive"]) and int(en["garrison_id"]) != -1:
			score += 210.0
		if bool(u["is_explosive"]) and en["type"] == UnitCatalog.TYPE_MG and int(en["setup_state"]) == 2:
			score += 160.0
		if score > best_score:
			best_score = score
			best = {"kind": &"unit", "ref": en, "pos": epos}

	if not best.is_empty():
		return best

	# 2) Enemy HQ if in range!
	var ehq: Dictionary = map_data["axis_hq"] if my_team == 0 else map_data["allied_hq"]
	var hpos: Vector2 = ehq["pos"] as Vector2
	if upos.distance_to(hpos) <= max_r:
		if not enforce_mg_cone or is_garrisoned or absf(angle_difference(facing, (hpos - upos).angle())) <= cone:
			return {"kind": &"hq", "ref": ehq, "pos": hpos}

	return {}


func _try_fire_weapon(u: Dictionary, target_info: Dictionary, on_the_move: bool = false) -> void:
	if float(u["fire_timer"]) > 0.0:
		return

	var sup: float = float(u["suppression"])
	var cd_mult: float = 1.90 if sup >= 80.0 else (1.45 if sup >= 40.0 else 1.0)
	u["fire_timer"] = float(u["cooldown"]) * cd_mult * rng.randf_range(0.92, 1.08)
	u["muzzle_flash"] = 0.10

	var upos: Vector2 = u["pos"] as Vector2
	var tpos: Vector2 = target_info["pos"] as Vector2
	var shot_origin: Vector2 = upos
	if int(u["garrison_id"]) != -1:
		var b: Dictionary = find_building_by_id(int(u["garrison_id"]))
		if not b.is_empty():
			var dir_w: Vector2 = (tpos - (b["pos"] as Vector2)).normalized()
			var bsz: Vector2 = b["size"] as Vector2
			shot_origin = (b["pos"] as Vector2) + Vector2(dir_w.x * bsz.x * 0.42, dir_w.y * bsz.y * 0.42)

	var base_ang: float = (tpos - shot_origin).angle()
	var spread: float = float(u["spread"])
	if on_the_move:
		spread *= 1.45
	if sup >= 40.0:
		spread *= 1.55
	var final_ang: float = base_ang + rng.randf_range(-spread, spread)

	var utype: StringName = u["type"]
	if not demo_mode:
		if utype == UnitCatalog.TYPE_RIFLEMAN:
			SfxPlayer.play_rifle()
		elif utype == UnitCatalog.TYPE_MG:
			SfxPlayer.play_mg_shot()
		elif utype == UnitCatalog.TYPE_GRENADIER:
			SfxPlayer.play_grenade_toss()
		elif utype == UnitCatalog.TYPE_SNIPER:
			SfxPlayer.play_sniper()
		else:
			SfxPlayer.play_smg()

	if bool(u["is_explosive"]):
		# Launch arcing AOE Grenade!
		var aim_err := Vector2(rng.randf_range(-16.0, 16.0), rng.randf_range(-16.0, 16.0)) * (1.5 if on_the_move else 1.0)
		var dest_p: Vector2 = _clamp_to_map(tpos + aim_err)
		var dist: float = shot_origin.distance_to(dest_p)
		var flight_time: float = clampf(dist / float(u["proj_speed"]), 0.42, 1.15)
		projectiles.append({
			"is_grenade": true,
			"team": int(u["team"]),
			"start": shot_origin,
			"pos": shot_origin,
			"dest": dest_p,
			"t": 0.0,
			"duration": flight_time,
			"damage": float(u["damage"]),
			"blast_radius": float(u["blast_radius"]),
			"building_mult": float(u["building_mult"]),
			"suppress": float(u["suppress_hit"]),
		})
	else:
		# Direct-fire bullet / tracer!
		var vel: Vector2 = Vector2(cos(final_ang), sin(final_ang)) * float(u["proj_speed"])
		var max_life: float = (float(u["range"]) * 1.38) / maxf(10.0, float(u["proj_speed"]))
		projectiles.append({
			"is_grenade": false,
			"team": int(u["team"]),
			"shooter_type": utype,
			"shooter_b_id": int(u["garrison_id"]),
			"origin": shot_origin,
			"pos": shot_origin + vel.normalized() * 10.0,
			"prev_pos": shot_origin,
			"vel": vel,
			"life": max_life,
			"damage": float(u["damage"]),
			"building_mult": float(u["building_mult"]),
			"pierce_cover": float(u["pierce_cover"]),
			"suppress": float(u["suppress_hit"]),
		})


# =========================================================
# PROJECTILES, BALLISTICS, AOE EXPLOSIONS & DAMAGE
# =========================================================
func _update_projectiles(delta: float) -> void:
	var kept: Array[Dictionary] = []
	for p in projectiles:
		if bool(p["is_grenade"]):
			var t: float = float(p["t"]) + delta
			var dur: float = float(p["duration"])
			p["t"] = t
			var frac: float = clampf(t / maxf(0.01, dur), 0.0, 1.0)
			p["pos"] = (p["start"] as Vector2).lerp(p["dest"] as Vector2, frac)
			if frac >= 1.0:
				_detonate_grenade(p)
			else:
				kept.append(p)
		else:
			var life: float = float(p["life"]) - delta
			if life <= 0.0:
				continue
			p["life"] = life
			var prev: Vector2 = p["pos"] as Vector2
			var next: Vector2 = prev + (p["vel"] as Vector2) * delta
			p["prev_pos"] = prev
			p["pos"] = next
			if not _check_bullet_hit(p):
				kept.append(p)
	projectiles = kept


func _check_bullet_hit(p: Dictionary) -> bool:
	var pos: Vector2 = p["pos"] as Vector2
	var team: int = int(p["team"])
	var enemy_team: int = 1 - team
	var origin: Vector2 = p["origin"] as Vector2
	var shooter_b_id: int = int(p["shooter_b_id"])

	# Out of bounds
	if pos.x < 0.0 or pos.x > MapGenerator.WORLD_W or pos.y < 0.0 or pos.y > MapGenerator.WORLD_H:
		return true

	# 1) Check solid LOS-blocking obstacles (Mountains & Tank Wrecks if far enough from origin)
	for obs in map_data["obstacles"]:
		if not bool(obs["blocks_los"]):
			continue
		var opos: Vector2 = obs["pos"] as Vector2
		var orad: float = float(obs["radius"])
		if pos.distance_to(opos) <= orad:
			if origin.distance_to(opos) > orad + 24.0:
				_spawn_sparks(pos, Color("#C4B9A5"), 4)
				return true

	# 2) Check Enemy Buildings (if occupied by enemy, bullets pepper building & occupants!)
	for b in map_data["buildings"]:
		if bool(b["destroyed"]) or int(b["id"]) == shooter_b_id:
			continue
		var rect: Rect2 = b["rect"] as Rect2
		if rect.has_point(pos):
			if int(b["team"]) == enemy_team:
				_damage_building(b, float(p["damage"]) * float(p["building_mult"]), false, team)
				var occ: Array = b["occupants"]
				if not occ.is_empty():
					var victim: Dictionary = find_unit_by_id(int(occ[rng.randi_range(0, occ.size() - 1)]))
					if not victim.is_empty():
						_apply_damage_to_unit(victim, float(p["damage"]), float(p["suppress"]), origin, float(p["pierce_cover"]), true)
				_spawn_sparks(pos, Color("#E3C27A"), 4)
				return true
			elif int(b["team"]) != team:
				_spawn_sparks(pos, Color("#B5ACA0"), 3)
				return true

	# 3) Check Enemy HQ Bunker
	var ehq: Dictionary = map_data["axis_hq"] if team == 0 else map_data["allied_hq"]
	if pos.distance_to(ehq["pos"] as Vector2) <= float(ehq["radius"]):
		ehq["hp"] = maxf(0.0, float(ehq["hp"]) - float(p["damage"]) * 0.85)
		ehq["flash"] = 0.14
		_spawn_sparks(pos, Color("#FFAA4F"), 5)
		return true

	# 4) Check Enemy Field Soldiers
	for en in units:
		if int(en["team"]) != enemy_team or float(en["hp"]) <= 0.0 or int(en["garrison_id"]) != -1:
			continue
		if pos.distance_to(en["pos"] as Vector2) <= float(en["radius"]) + 3.5:
			_apply_damage_to_unit(en, float(p["damage"]), float(p["suppress"]), origin, float(p["pierce_cover"]), false)
			_spawn_sparks(pos, Color("#FFD275"), 4)
			return true

	return false


func _detonate_grenade(p: Dictionary) -> void:
	var pos: Vector2 = p["dest"] as Vector2
	var team: int = int(p["team"])
	var enemy_team: int = 1 - team
	var blast_r: float = float(p["blast_radius"])
	var base_dmg: float = float(p["damage"])
	var b_mult: float = float(p["building_mult"])

	battle_heat = minf(1.0, battle_heat + 0.35)
	if not demo_mode:
		SfxPlayer.play_explosion()
	shake_requested.emit(0.42)

	# Visual blast ring, particles & permanent ground scorch crater!
	explosions.append({
		"pos": pos,
		"radius": blast_r,
		"life": 0.42,
		"max_life": 0.42,
	})
	_spawn_sparks(pos, Color("#FF8838"), 16)
	_spawn_sparks(pos, Color("#FFE278"), 10)
	var craters: Array = map_data["craters"]
	craters.append({"pos": pos, "radius": rng.randf_range(12.0, 19.0), "alpha": 0.58})
	if craters.size() > 55:
		craters.remove_at(0)

	var hit_enemies: int = 0

	# 1) AOE Splash vs Enemy Field Soldiers (ignores directional cover!)
	for en in units:
		if int(en["team"]) != enemy_team or float(en["hp"]) <= 0.0 or int(en["garrison_id"]) != -1:
			continue
		var d: float = pos.distance_to(en["pos"] as Vector2)
		if d <= blast_r:
			var falloff: float = lerpf(1.0, 0.38, clampf(d / maxf(1.0, blast_r), 0.0, 1.0))
			_apply_damage_to_unit(en, base_dmg * falloff, float(p["suppress"]) * falloff, pos, 1.0, false)
			hit_enemies += 1

	# 2) Massive Breach Damage vs Enemy-Occupied Buildings & Troops Inside!
	for b in map_data["buildings"]:
		if bool(b["destroyed"]):
			continue
		var bpos: Vector2 = b["pos"] as Vector2
		var bsz: Vector2 = b["size"] as Vector2
		var reach: float = blast_r + maxf(bsz.x, bsz.y) * 0.45
		if pos.distance_to(bpos) <= reach:
			if int(b["team"]) == enemy_team or int(b["team"]) == -1:
				_damage_building(b, base_dmg * b_mult, true, team)
				if int(b["team"]) == enemy_team:
					var occ: Array = (b["occupants"] as Array).duplicate()
					for uid in occ:
						var vic: Dictionary = find_unit_by_id(int(uid))
						if not vic.is_empty():
							# Grenades blast right through building windows!
							_apply_damage_to_unit(vic, base_dmg * 0.72, 26.0, pos, 1.0, false)
							hit_enemies += 1
					_add_callout(bpos + Vector2(0.0, -28.0), "BREACH!", UiThemeFactory.BLAST_ORANGE)

	# 3) Splash vs Enemy HQ
	var ehq: Dictionary = map_data["axis_hq"] if team == 0 else map_data["allied_hq"]
	if pos.distance_to(ehq["pos"] as Vector2) <= blast_r + float(ehq["radius"]):
		ehq["hp"] = maxf(0.0, float(ehq["hp"]) - base_dmg * 1.15)
		ehq["flash"] = 0.22

	if team == 0 and hit_enemies > 0:
		grenade_hits_count += hit_enemies


func _damage_building(b: Dictionary, amount: float, is_explosive: bool, attacker_team: int) -> void:
	if bool(b["destroyed"]):
		return
	var mult: float = 1.0 if is_explosive else 0.45
	b["hp"] = maxf(0.0, float(b["hp"]) - amount * mult)
	b["flash"] = 0.14
	if float(b["hp"]) <= 0.0:
		b["destroyed"] = true
		var bpos: Vector2 = b["pos"] as Vector2
		if not demo_mode:
			SfxPlayer.play_building_collapse()
		shake_requested.emit(0.55)
		_spawn_sparks(bpos, Color("#A89A84"), 22)
		explosions.append({"pos": bpos, "radius": 52.0, "life": 0.48, "max_life": 0.48})
		_add_callout(bpos + Vector2(0.0, -24.0), "COLLAPSED!", UiThemeFactory.AXIS_RED)
		if attacker_team == 0:
			buildings_destroyed_count += 1
		# Eject and injure surviving occupants!
		var occ: Array = (b["occupants"] as Array).duplicate()
		for uid in occ:
			var u: Dictionary = find_unit_by_id(int(uid))
			if not u.is_empty():
				ungarrison_unit(u, Vector2.ZERO)
				u["hp"] = maxf(8.0, float(u["hp"]) - 28.0)
				u["suppression"] = minf(100.0, float(u["suppression"]) + 65.0)
		b["occupants"] = []
		b["team"] = -1


func _apply_damage_to_unit(u: Dictionary, raw_dmg: float, suppress_add: float, source_pos: Vector2, pierce_cover: float, in_garrison: bool) -> void:
	if float(u["hp"]) <= 0.0:
		return

	var cover_reduction: float = 0.0
	if in_garrison:
		cover_reduction = 0.65
	else:
		var directional_cov: int = _evaluate_directional_cover(u["pos"] as Vector2, source_pos)
		if directional_cov == 2:
			cover_reduction = 0.54
		elif directional_cov == 1:
			cover_reduction = 0.42

	# Apply Allied Fortified Cover Doctrine upgrade
	if int(u["team"]) == 0 and cover_reduction > 0.0 and not demo_mode:
		cover_reduction = minf(0.82, cover_reduction + float(GameState.get_upgrade_level(&"fortify_cover")) * 0.055)

	var eff_reduction: float = cover_reduction * (1.0 - clampf(pierce_cover, 0.0, 1.0))
	var final_dmg: float = maxf(1.0, raw_dmg * (1.0 - eff_reduction))
	u["hp"] = float(u["hp"]) - final_dmg
	u["hit_flash"] = 0.14

	var prev_sup: float = float(u["suppression"])
	var sup_mult: float = 1.0 - eff_reduction * 0.55
	var new_sup: float = minf(100.0, prev_sup + suppress_add * sup_mult)
	u["suppression"] = new_sup
	if prev_sup < 80.0 and new_sup >= 80.0:
		_add_callout((u["pos"] as Vector2) + Vector2(0.0, -18.0), "PINNED!", UiThemeFactory.SUPPRESS_AMBER)

	if float(u["hp"]) <= 0.0:
		_on_unit_killed(u)


func _on_unit_killed(u: Dictionary) -> void:
	var gid: int = int(u["garrison_id"])
	if gid != -1:
		var b: Dictionary = find_building_by_id(gid)
		if not b.is_empty():
			(b["occupants"] as Array).erase(int(u["id"]))
			if (b["occupants"] as Array).is_empty():
				b["team"] = -1
	var pos: Vector2 = u["pos"] as Vector2
	var col: Color = UiThemeFactory.ALLIED_BLUE if int(u["team"]) == 0 else UiThemeFactory.AXIS_RED
	_spawn_sparks(pos, col.lightened(0.25), 9)
	if int(u["team"]) == 1:
		player_ko += 1
		req[0] = minf(999.0, req[0] + 10.0) # Small combat bounty!
	else:
		player_losses += 1
		req[1] = minf(999.0, req[1] + 8.0)


# =========================================================
# GEOMETRY, COVER, LOS & COLLISION STEERING
# =========================================================
func _compute_ambient_cover_level(pos: Vector2) -> int:
	var best: int = 0
	for obs in map_data["obstacles"]:
		var kind: StringName = obs["kind"]
		var d: float = pos.distance_to(obs["pos"] as Vector2) - float(obs["radius"])
		if kind == &"tank_wreck" and d <= 24.0:
			best = maxi(best, 2)
		elif kind == &"tank_trap" and d <= 22.0:
			best = maxi(best, 1)
	return best


func _evaluate_directional_cover(unit_pos: Vector2, shooter_pos: Vector2) -> int:
	var to_shooter: Vector2 = (shooter_pos - unit_pos).normalized()
	var best: int = 0
	for obs in map_data["obstacles"]:
		var kind: StringName = obs["kind"]
		if kind != &"tank_trap" and kind != &"tank_wreck":
			continue
		var opos: Vector2 = obs["pos"] as Vector2
		var d: float = unit_pos.distance_to(opos) - float(obs["radius"])
		if d > 26.0:
			continue
		var to_obs: Vector2 = (opos - unit_pos).normalized()
		if to_obs.dot(to_shooter) > 0.15:
			best = maxi(best, 2 if kind == &"tank_wreck" else 1)
	return best


func _can_hit_target(u: Dictionary, target_pos: Vector2, target_b_id: int = -1, shooter_b_id: int = -1) -> bool:
	var from: Vector2 = u["pos"] as Vector2
	var is_grenade: bool = bool(u["is_explosive"])

	# Obstacles check
	for obs in map_data["obstacles"]:
		var blocks: bool = bool(obs["blocks_grenade"]) if is_grenade else bool(obs["blocks_los"])
		if not blocks:
			continue
		var opos: Vector2 = obs["pos"] as Vector2
		var orad: float = float(obs["radius"])
		# Allow shooting OVER cover you're personally hugging (unless it's a tall Mountain!)
		if obs["kind"] != &"mountain" and (from.distance_to(opos) <= orad + 26.0 or target_pos.distance_to(opos) <= orad + 26.0):
			continue
		if _segment_hits_circle(from, target_pos, opos, orad * 0.88):
			return false

	# Buildings block direct bullets (not lobbed grenades) unless shooter/target is inside that building
	if not is_grenade:
		for b in map_data["buildings"]:
			if bool(b["destroyed"]):
				continue
			var bid: int = int(b["id"])
			if bid == shooter_b_id or bid == target_b_id:
				continue
			var bpos: Vector2 = b["pos"] as Vector2
			var bsz: Vector2 = b["size"] as Vector2
			if _segment_hits_circle(from, target_pos, bpos, minf(bsz.x, bsz.y) * 0.45):
				return false
	return true


func _segment_hits_circle(a: Vector2, b: Vector2, c: Vector2, r: float) -> bool:
	var ab: Vector2 = b - a
	var len_sq: float = ab.length_squared()
	if len_sq < 0.001:
		return a.distance_to(c) <= r
	var t: float = clampf((c - a).dot(ab) / len_sq, 0.0, 1.0)
	var closest: Vector2 = a + ab * t
	return closest.distance_to(c) <= r


func _avoid_obstacles_dir(pos: Vector2, desired: Vector2, unit_r: float) -> Vector2:
	var steer: Vector2 = desired
	for obs in map_data["obstacles"]:
		var opos: Vector2 = obs["pos"] as Vector2
		var avoid_r: float = float(obs["radius"]) + unit_r + 16.0
		var diff: Vector2 = pos - opos
		var d: float = diff.length()
		if d < avoid_r and d > 0.01:
			var push: Vector2 = diff.normalized()
			var tangent := Vector2(-push.y, push.x)
			if tangent.dot(desired) < 0.0:
				tangent = -tangent
			var weight: float = clampf(1.0 - d / avoid_r, 0.0, 1.0)
			steer += (push * 0.9 + tangent * 1.35) * weight * 1.4
	return steer.normalized()


func _resolve_solid_collisions(pos: Vector2, unit_r: float, ignore_building_id: int) -> Vector2:
	var p: Vector2 = pos
	for obs in map_data["obstacles"]:
		var opos: Vector2 = obs["pos"] as Vector2
		var min_d: float = float(obs["radius"]) + unit_r
		var diff: Vector2 = p - opos
		var d: float = diff.length()
		if d < min_d and d > 0.001:
			p = opos + diff.normalized() * min_d

	for b in map_data["buildings"]:
		if bool(b["destroyed"]) or int(b["id"]) == ignore_building_id:
			continue
		var rect: Rect2 = b["rect"] as Rect2
		var expanded := rect.grow(unit_r)
		if expanded.has_point(p):
			var bpos: Vector2 = b["pos"] as Vector2
			var dx_l: float = absf(p.x - expanded.position.x)
			var dx_r: float = absf((expanded.position.x + expanded.size.x) - p.x)
			var dy_t: float = absf(p.y - expanded.position.y)
			var dy_b: float = absf((expanded.position.y + expanded.size.y) - p.y)
			var m: float = minf(minf(dx_l, dx_r), minf(dy_t, dy_b))
			if m == dx_l:
				p.x = expanded.position.x
			elif m == dx_r:
				p.x = expanded.position.x + expanded.size.x
			elif m == dy_t:
				p.y = expanded.position.y
			else:
				p.y = expanded.position.y + expanded.size.y
			if p.distance_to(bpos) < 2.0:
				p.y += expanded.size.y * 0.6
	return _clamp_to_map(p)


func _separate_field_units(delta: float) -> void:
	var n: int = units.size()
	for i in range(n):
		var a: Dictionary = units[i]
		if float(a["hp"]) <= 0.0 or int(a["garrison_id"]) != -1:
			continue
		for j in range(i + 1, n):
			var b: Dictionary = units[j]
			if float(b["hp"]) <= 0.0 or int(b["garrison_id"]) != -1:
				continue
			var pa: Vector2 = a["pos"] as Vector2
			var pb: Vector2 = b["pos"] as Vector2
			var min_d: float = float(a["radius"]) + float(b["radius"]) + 3.0
			var diff: Vector2 = pa - pb
			var d: float = diff.length()
			if d < min_d and d > 0.01:
				var push: Vector2 = diff.normalized() * (min_d - d) * minf(1.0, delta * 9.0) * 0.5
				a["pos"] = _clamp_to_map(pa + push)
				b["pos"] = _clamp_to_map(pb - push)


func _clamp_to_map(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, 22.0, MapGenerator.WORLD_W - 22.0), clampf(p.y, 22.0, MapGenerator.WORLD_H - 22.0))


# =========================================================
# FX & WIN CONDITIONS
# =========================================================
func _spawn_sparks(pos: Vector2, col: Color, count: int) -> void:
	if not GameState.particles_enabled and not demo_mode:
		return
	for _i in range(count):
		var ang: float = rng.randf_range(0.0, TAU)
		var spd: float = rng.randf_range(35.0, 145.0)
		particles.append({
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"color": col,
			"size": rng.randf_range(1.8, 4.2),
			"life": rng.randf_range(0.18, 0.45),
			"max_life": 0.45,
		})
	if particles.size() > 260:
		particles.assign(particles.slice(particles.size() - 260))


func _add_callout(pos: Vector2, text: String, col: Color) -> void:
	callouts.append({"pos": pos, "text": text, "color": col, "life": 1.15, "max_life": 1.15})


func _add_order_marker(pos: Vector2, col: Color, label: String) -> void:
	order_markers.append({"pos": pos, "color": col, "label": label, "life": 0.65, "max_life": 0.65})


func _update_fx(delta: float) -> void:
	var kept_e: Array[Dictionary] = []
	for e in explosions:
		e["life"] = float(e["life"]) - delta
		if float(e["life"]) > 0.0:
			kept_e.append(e)
	explosions = kept_e

	var kept_p: Array[Dictionary] = []
	for pt in particles:
		pt["life"] = float(pt["life"]) - delta
		if float(pt["life"]) > 0.0:
			pt["pos"] = (pt["pos"] as Vector2) + (pt["vel"] as Vector2) * delta
			pt["vel"] = (pt["vel"] as Vector2) * maxf(0.0, 1.0 - delta * 4.5)
			kept_p.append(pt)
	particles = kept_p

	var kept_c: Array[Dictionary] = []
	for c in callouts:
		c["life"] = float(c["life"]) - delta
		if float(c["life"]) > 0.0:
			c["pos"] = (c["pos"] as Vector2) + Vector2(0.0, -22.0 * delta)
			kept_c.append(c)
	callouts = kept_c

	var kept_o: Array[Dictionary] = []
	for o in order_markers:
		o["life"] = float(o["life"]) - delta
		if float(o["life"]) > 0.0:
			kept_o.append(o)
	order_markers = kept_o


func _check_win_conditions() -> void:
	var ahq_hp: float = float(map_data["allied_hq"]["hp"])
	var xhq_hp: float = float(map_data["axis_hq"]["hp"])

	var allied_win: bool = tickets[1] <= 0.0 or xhq_hp <= 0.0
	var axis_win: bool = tickets[0] <= 0.0 or ahq_hp <= 0.0

	if not allied_win and not axis_win:
		return

	if demo_mode:
		# On Main Menu demo, automatically roll a fresh random map & skirmish!
		setup_match(0, true)
		return

	is_over = true
	is_running = false
	var victory: bool = allied_win and not axis_win
	var reason: String = "ENEMY HQ DESTROYED" if xhq_hp <= 0.0 else ("ENEMY TICKETS DEPLETED" if allied_win else ("ALLIED HQ FALLEN" if ahq_hp <= 0.0 else "ALLIED TICKETS DEPLETED"))
	var stars_award: int = GameState.record_battle_result(victory, player_ko, buildings_occupied_count, grenade_hits_count)

	match_ended.emit({
		"victory": victory,
		"reason": reason,
		"duration": elapsed,
		"player_ko": player_ko,
		"player_losses": player_losses,
		"buildings_occupied": buildings_occupied_count,
		"buildings_destroyed": buildings_destroyed_count,
		"grenade_hits": grenade_hits_count,
		"stars_award": stars_award,
		"biome_name": str(map_data["biome"]["name"]),
		"seed": int(map_data["seed"]),
	})


# =========================================================
# LOOKUPS
# =========================================================
func find_unit_by_id(uid: int) -> Dictionary:
	for u in units:
		if int(u["id"]) == uid:
			return u
	return {}


func find_building_by_id(bid: int) -> Dictionary:
	for b in map_data.get("buildings", []):
		if int(b["id"]) == bid:
			return b
	return {}


func pick_building_at(world_pos: Vector2) -> Dictionary:
	for b in map_data.get("buildings", []):
		if bool(b["destroyed"]):
			continue
		if (b["rect"] as Rect2).grow(6.0).has_point(world_pos):
			return b
	return {}


func pick_unit_at(world_pos: Vector2, team_filter: int = -1) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = 20.0
	for u in units:
		if float(u["hp"]) <= 0.0 or int(u["garrison_id"]) != -1:
			continue
		if team_filter != -1 and int(u["team"]) != team_filter:
			continue
		var d: float = world_pos.distance_to(u["pos"] as Vector2)
		if d < best_d:
			best_d = d
			best = u
	return best
