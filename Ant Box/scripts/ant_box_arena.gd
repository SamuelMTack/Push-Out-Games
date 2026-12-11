class_name AntBoxArena
extends Control
## Core living Ant Box simulation Control.
## Manages Tamagotchi ants, giant intruder bugs, droppable flowers & snacks,
## acid projectiles, floating combat/care text, particle bursts, pheromone rallies,
## ant inspection/petting, and escalating waves!

signal stats_updated
signal ant_selected(ant: AntEntity)
signal banner_requested(title: String, subtitle: String, tint: Color)
signal log_event(message: String)

enum ToolMode {
	HAND,
	DROP_FLOWER,
	DROP_COOKIE,
	DROP_HONEY,
	DROP_BERRY
}

var tool_mode: int = ToolMode.HAND
var ants: Array[AntEntity] = []
var bugs: Array[BugEntity] = []
var treats: Array[TreatEntity] = []
var projectiles: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var floating_texts: Array[Dictionary] = []
var memorials: Array[Dictionary] = []
var decor_pebbles: Array[Dictionary] = []

var selected_ant_uid: int = -1
var rally_point: Vector2 = Vector2.ZERO
var rally_timer: float = 0.0

var _next_uid: int = 1
var _time: float = 0.0
var _mound_glow: float = 0.0
var _shake_amp: float = 0.0
var _box_rect: Rect2 = Rect2(10.0, 10.0, 860.0, 500.0)
var _mound_pos: Vector2 = Vector2(128.0, 260.0)
var _decor_built_size: Vector2 = Vector2.ZERO

# Auto-wave countdown & passive nectar trickle
var auto_wave_timer: float = 22.0
var _passive_nectar_accum: float = 0.0
var _drag_drop_cooldown: float = 0.0
var _is_dragging: bool = false
var _hover_pos: Vector2 = Vector2(-100.0, -100.0)
var _is_hovered: bool = false

# Showcase mode flag (used by Main Menu live background terrarium!)
var showcase_mode: bool = false


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_on_resized)
	_update_layout_bounds()


func _on_resized() -> void:
	_update_layout_bounds()


func _update_layout_bounds() -> void:
	if size.x < 40.0 or size.y < 40.0:
		return
	var pad: float = 6.0
	_box_rect = Rect2(pad, pad, size.x - pad * 2.0, size.y - pad * 2.0)
	var inner := _get_inner_bounds()
	_mound_pos = Vector2(inner.position.x + minf(120.0, inner.size.x * 0.17), inner.position.y + inner.size.y * 0.52)
	if _decor_built_size.distance_to(size) > 24.0:
		_rebuild_decor()


func _get_inner_bounds() -> Rect2:
	return _box_rect.grow(-22.0)


func _rebuild_decor() -> void:
	_decor_built_size = size
	decor_pebbles.clear()
	var inner := _get_inner_bounds()
	var rng := RandomNumberGenerator.new()
	rng.seed = 482026

	# Warm sand speckles
	for _i in range(95):
		var sp := Vector2(
			rng.randf_range(inner.position.x + 12.0, inner.end.x - 12.0),
			rng.randf_range(inner.position.y + 12.0, inner.end.y - 12.0)
		)
		var shade: float = rng.randf_range(0.62, 0.88)
		decor_pebbles.append({
			"kind": "speck",
			"pos": sp,
			"r": rng.randf_range(1.2, 2.8),
			"col": Color(shade * 0.92, shade * 0.74, shade * 0.50, 0.42)
		})

	# River pebbles
	for _i in range(14):
		var pp := Vector2(
			rng.randf_range(inner.position.x + 28.0, inner.end.x - 28.0),
			rng.randf_range(inner.position.y + 24.0, inner.end.y - 24.0)
		)
		if pp.distance_to(_mound_pos) < 76.0:
			continue
		var tones: Array[Color] = [Color("#9E8E7E"), Color("#B89F86"), Color("#867B72"), Color("#C5AF92")]
		decor_pebbles.append({
			"kind": "pebble",
			"pos": pp,
			"r": rng.randf_range(5.5, 11.5),
			"col": tones[rng.randi() % tones.size()]
		})

	# 3 cute terrarium twigs
	for _i in range(3):
		var tp := Vector2(
			rng.randf_range(inner.position.x + 140.0, inner.end.x - 110.0),
			rng.randf_range(inner.position.y + 42.0, inner.end.y - 42.0)
		)
		decor_pebbles.append({
			"kind": "twig",
			"pos": tp,
			"r": rng.randf_range(26.0, 44.0),
			"ang": rng.randf_range(-0.8, 0.8),
			"col": Color("#6D4A2E")
		})


func setup_starting_colony() -> void:
	ants.clear()
	bugs.clear()
	treats.clear()
	projectiles.clear()
	particles.clear()
	floating_texts.clear()
	memorials.clear()
	selected_ant_uid = -1
	_update_layout_bounds()

	# Spawn a lively starter colony: 5 Workers, 2 Soldiers, 1 Fire Ant
	for _i in range(5):
		_spawn_ant_internal("worker", _mound_pos + Vector2(randf_range(24.0, 120.0), randf_range(-70.0, 70.0)))
	for _i in range(2):
		_spawn_ant_internal("soldier", _mound_pos + Vector2(randf_range(40.0, 140.0), randf_range(-65.0, 65.0)))
	_spawn_ant_internal("fire", _mound_pos + Vector2(randf_range(55.0, 130.0), randf_range(-40.0, 40.0)))

	# Give one starter ant a gentle need so players immediately see Tamagotchi personality!
	if ants.size() >= 3:
		ants[0].hunger = 32.0
		ants[1].fun = 30.0
		ants[2].energy = 29.0

	# Drop a welcoming Wildflower and a Cookie Crumb in the box
	var inner := _get_inner_bounds()
	_spawn_treat_internal("flower", inner.position + Vector2(inner.size.x * 0.42, inner.size.y * 0.34))
	_spawn_treat_internal("cookie", inner.position + Vector2(inner.size.x * 0.56, inner.size.y * 0.62))

	stats_updated.emit()


func setup_menu_showcase() -> void:
	showcase_mode = true
	ants.clear()
	bugs.clear()
	treats.clear()
	_update_layout_bounds()
	var inner := _get_inner_bounds()
	var castes: Array[String] = ["worker", "worker", "worker", "soldier", "fire", "acid", "royal"]
	for i in range(castes.size()):
		var p := Vector2(
			randf_range(inner.position.x + 80.0, inner.end.x - 80.0),
			randf_range(inner.position.y + 50.0, inner.end.y - 50.0)
		)
		var ant := _spawn_ant_internal(castes[i], p)
		if i == 0:
			ant.hunger = 30.0
		elif i == 1:
			ant.fun = 28.0
		elif i == 2:
			ant.energy = 26.0
	_spawn_treat_internal("flower", inner.position + Vector2(inner.size.x * 0.65, inner.size.y * 0.35))
	_spawn_treat_internal("cookie", inner.position + Vector2(inner.size.x * 0.38, inner.size.y * 0.72))


func summon_ant(caste_id: String, free_override: bool = false) -> bool:
	var def: Dictionary = GameState.get_ant_def(caste_id)
	var cost: int = 0 if free_override else int(def["cost"])
	if cost > 0 and not GameState.spend_nectar(cost):
		_spawn_floating_text(_mound_pos + Vector2(0.0, -30.0), "Need %d Nectar!" % cost, Color("#FF7868"))
		return false
	var spawn_p: Vector2 = _mound_pos + Vector2.from_angle(randf_range(-1.1, 1.1)) * randf_range(16.0, 32.0)
	var ant := _spawn_ant_internal(caste_id, spawn_p)
	ant.set_reaction("happy", "Ready!", 1.8)
	_mound_glow = 1.0
	_spawn_burst(_mound_pos, Color("#FFE07A"), 10)
	if not showcase_mode:
		GameState.record_ant_summoned()
		SfxPlayer.play_summon()
		log_event.emit("Summoned %s (%s)!" % [ant.ant_name, String(def["name"])])
	stats_updated.emit()
	return true


func _spawn_ant_internal(caste_id: String, spawn_pos: Vector2) -> AntEntity:
	var inner := _get_inner_bounds()
	var clamped := Vector2(
		clampf(spawn_pos.x, inner.position.x + 14.0, inner.end.x - 14.0),
		clampf(spawn_pos.y, inner.position.y + 14.0, inner.end.y - 14.0)
	)
	var ant := AntEntity.create(_next_uid, caste_id, clamped)
	_next_uid += 1
	ant.wander_target = _random_point_in_box()
	ants.append(ant)
	return ant


func drop_treat(kind_id: String, pos: Vector2, free_override: bool = false) -> bool:
	var inner := _get_inner_bounds()
	if not inner.has_point(pos):
		pos = Vector2(
			clampf(pos.x, inner.position.x + 22.0, inner.end.x - 22.0),
			clampf(pos.y, inner.position.y + 22.0, inner.end.y - 22.0)
		)
	var def: Dictionary = GameState.get_treat_def(kind_id)
	var cost: int = 0 if free_override else int(def["cost"])
	if cost > 0 and not GameState.spend_nectar(cost):
		_spawn_floating_text(pos, "Need %d Nectar!" % cost, Color("#FF7868"))
		return false
	_spawn_treat_internal(kind_id, pos)
	if not showcase_mode:
		GameState.record_treat_dropped()
		SfxPlayer.play_treat_drop(kind_id == "flower")
	# Nearby idle/bored ants notice the treat immediately!
	for ant in ants:
		if ant.pos.distance_to(pos) < 180.0 and not ant.is_napping:
			if kind_id == "flower":
				ant.set_reaction("flower", "Ooh!", 1.8)
			elif ant.is_hungry():
				ant.set_reaction("yum", "Snack!", 1.6)
	stats_updated.emit()
	return true


func _spawn_treat_internal(kind_id: String, pos: Vector2) -> TreatEntity:
	var t := TreatEntity.create(_next_uid, kind_id, pos)
	_next_uid += 1
	treats.append(t)
	return t


func spawn_bug(species_id: String, wave_scale: float = 1.0) -> BugEntity:
	var inner := _get_inner_bounds()
	# Spawn along the right or top/bottom far side of the terrarium so ants have room to swarm
	var side: int = randi() % 3
	var sp: Vector2
	if side == 0:
		sp = Vector2(inner.end.x - 36.0, randf_range(inner.position.y + 42.0, inner.end.y - 42.0))
	elif side == 1:
		sp = Vector2(randf_range(inner.position.x + inner.size.x * 0.55, inner.end.x - 36.0), inner.position.y + 34.0)
	else:
		sp = Vector2(randf_range(inner.position.x + inner.size.x * 0.55, inner.end.x - 36.0), inner.end.y - 34.0)

	var b := BugEntity.create(_next_uid, species_id, sp, wave_scale)
	_next_uid += 1
	b.wander_target = _random_point_in_box()
	bugs.append(b)
	_spawn_burst(sp, b.accent_color, 14)
	_shake_amp = maxf(_shake_amp, 5.5 if b.threat >= 4 else 3.2)

	if not showcase_mode:
		SfxPlayer.play_bug_spawn()
		log_event.emit("A %s entered the Ant Box!" % b.bug_name)
		# Wake nearby bored ants & excite fighters!
		for ant in ants:
			if not ant.is_napping and randf() < 0.45:
				ant.set_reaction("fight", "Attack!", 1.8)
	stats_updated.emit()
	return b


func launch_next_wave() -> void:
	var next_w: int = GameState.current_wave + 1
	GameState.set_wave(next_w)
	var scale: float = 1.0 + float(next_w - 1) * 0.14
	var roster: Array[String] = []

	if next_w == 1:
		roster = ["cockroach"]
	elif next_w == 2:
		roster = ["cockroach", "centipede"]
	elif next_w == 3:
		roster = ["beetle", "cockroach"]
	elif next_w == 4:
		roster = ["centipede", "mantis"]
	elif next_w % 5 == 0:
		roster = ["goliath"]
		if next_w >= 10:
			roster.append("centipede")
	else:
		var pool: Array[String] = ["cockroach", "centipede", "beetle", "mantis", "spider"]
		var count: int = mini(4, 2 + int(next_w / 4))
		for _i in range(count):
			roster.append(pool[randi() % pool.size()])

	for sp_id in roster:
		spawn_bug(sp_id, scale)

	var is_boss: bool = (next_w % 5 == 0)
	var title: String = "BOSS WAVE %d — STAG GOLIATH!" % next_w if is_boss else "INTRUDER WAVE %d!" % next_w
	var sub: String = "%d Giant Bug%s entered the terrarium!" % [roster.size(), "s" if roster.size() > 1 else ""]
	banner_requested.emit(title, sub, Color("#F5C443") if is_boss else Color("#F25F4C"))
	auto_wave_timer = 26.0


func trigger_swarm_rally(target_pos: Vector2) -> void:
	rally_point = target_pos
	rally_timer = 5.0
	SfxPlayer.play_rally()
	_spawn_burst(target_pos, Color("#FFE278"), 9)
	for ant in ants:
		if not ant.is_napping and ant.energy > 18.0:
			ant.fun = minf(100.0, ant.fun + 4.0)
			if not bugs.is_empty():
				ant.set_reaction("fight", "Swarm!", 1.4)


func get_selected_ant() -> AntEntity:
	if selected_ant_uid < 0:
		return null
	for ant in ants:
		if ant.uid == selected_ant_uid and ant.alive:
			return ant
	selected_ant_uid = -1
	return null


func pet_selected_ant() -> void:
	var ant := get_selected_ant()
	if ant != null:
		ant.pet()
		SfxPlayer.play_pet()
		_spawn_burst(ant.pos, Color("#FF7CA3"), 8)
		_spawn_floating_text(ant.pos + Vector2(0.0, -18.0), "+Fun +HP <3", Color("#FF8EB3"))
		stats_updated.emit()


func get_battle_tension() -> float:
	if bugs.is_empty():
		return 0.0
	var score: float = 0.0
	for b in bugs:
		score += 0.35 + float(b.threat) * 0.16
	return clampf(score, 0.0, 1.0)


func get_colony_mood_summary() -> Dictionary:
	var happy_c: int = 0
	var hungry_c: int = 0
	var tired_c: int = 0
	var bored_c: int = 0
	for ant in ants:
		if ant.is_happy():
			happy_c += 1
		if ant.is_hungry():
			hungry_c += 1
		if ant.is_tired() or ant.is_napping:
			tired_c += 1
		if ant.is_bored():
			bored_c += 1
	return {
		"alive": ants.size(),
		"happy": happy_c,
		"hungry": hungry_c,
		"tired": tired_c,
		"bored": bored_c,
		"bugs": bugs.size()
	}


func _gui_input(event: InputEvent) -> void:
	if showcase_mode:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			drop_treat("flower" if randf() < 0.5 else "cookie", event.position, true)
		return

	if event is InputEventMouseMotion:
		_hover_pos = event.position
		_is_hovered = true
		if _is_dragging and tool_mode != ToolMode.HAND and _drag_drop_cooldown <= 0.0:
			_handle_box_click(event.position)
			_drag_drop_cooldown = 0.24
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_is_dragging = event.pressed
			if event.pressed:
				_handle_box_click(event.position)
				_drag_drop_cooldown = 0.24
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			# Right click always drops a quick Pheromone Rally Ping!
			trigger_swarm_rally(event.position)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_is_hovered = false
		_is_dragging = false


func _handle_box_click(click_pos: Vector2) -> void:
	if tool_mode == ToolMode.DROP_FLOWER:
		drop_treat("flower", click_pos)
		return
	elif tool_mode == ToolMode.DROP_COOKIE:
		drop_treat("cookie", click_pos)
		return
	elif tool_mode == ToolMode.DROP_HONEY:
		drop_treat("honey", click_pos)
		return
	elif tool_mode == ToolMode.DROP_BERRY:
		drop_treat("berry", click_pos)
		return

	# HAND mode: check if clicking on an ant to Inspect & Pet it!
	var best_ant: AntEntity = null
	var best_dist: float = 26.0
	for ant in ants:
		var d: float = ant.pos.distance_to(click_pos)
		if d < best_dist:
			best_dist = d
			best_ant = ant

	if best_ant != null:
		selected_ant_uid = best_ant.uid
		best_ant.pet()
		SfxPlayer.play_pet()
		_spawn_burst(best_ant.pos, Color("#FF8AB0"), 8)
		_spawn_floating_text(best_ant.pos + Vector2(0.0, -18.0), "Pet! <3", Color("#FF99BC"))
		ant_selected.emit(best_ant)
		stats_updated.emit()
		return

	# Clicking empty sand or a bug in HAND mode sends a Pheromone Rally!
	trigger_swarm_rally(click_pos)


func _process(delta: float) -> void:
	var raw_dt: float = minf(delta, 0.05)
	var dt: float = raw_dt * (1.0 if showcase_mode else GameState.sim_speed)
	_time += dt
	if _mound_glow > 0.0:
		_mound_glow = maxf(0.0, _mound_glow - raw_dt * 1.8)
	if _shake_amp > 0.0:
		_shake_amp = maxf(0.0, _shake_amp - raw_dt * 16.0)
	if rally_timer > 0.0:
		rally_timer = maxf(0.0, rally_timer - dt)
	if _drag_drop_cooldown > 0.0:
		_drag_drop_cooldown = maxf(0.0, _drag_drop_cooldown - raw_dt)

	# Gentle passive colony nectar income from thriving ants (and keeps game flowing!)
	if not showcase_mode:
		var happy_bonus: float = 0.0
		for a in ants:
			if a.is_happy():
				happy_bonus += 0.28
			else:
				happy_bonus += 0.10
		_passive_nectar_accum += (0.55 + happy_bonus) * dt
		if _passive_nectar_accum >= 1.0:
			var whole: int = int(floor(_passive_nectar_accum))
			_passive_nectar_accum -= float(whole)
			GameState.add_nectar(whole)

		# Optional Auto-Wave mode
		if GameState.auto_waves and bugs.is_empty():
			auto_wave_timer -= dt
			if auto_wave_timer <= 0.0:
				launch_next_wave()
	else:
		# Showcase mode periodically tosses a flower or snack if scarce
		if treats.size() < 2 and randf() < dt * 0.25:
			_spawn_treat_internal("flower" if randf() < 0.5 else "cookie", _random_point_in_box())

	_update_treats(dt)
	_update_ants(dt)
	_update_bugs(dt)
	_update_projectiles(dt)
	_update_vfx(dt)

	# Clean up dead entities
	var ant_died: bool = false
	for i in range(ants.size() - 1, -1, -1):
		if not ants[i].alive:
			var fallen: AntEntity = ants[i]
			ant_died = true
			if fallen.uid == selected_ant_uid:
				selected_ant_uid = -1
				ant_selected.emit(null)
			_on_ant_fallen(fallen)
			ants.remove_at(i)

	var bug_died: bool = false
	for i in range(bugs.size() - 1, -1, -1):
		if not bugs[i].alive:
			var defeated: BugEntity = bugs[i]
			bug_died = true
			_on_bug_defeated(defeated)
			bugs.remove_at(i)

	for i in range(treats.size() - 1, -1, -1):
		if not treats[i].alive:
			treats.remove_at(i)

	if ant_died or bug_died:
		stats_updated.emit()

	queue_redraw()


func _update_treats(dt: float) -> void:
	for t in treats:
		var was_air: bool = not t.is_landed()
		t.update(dt)
		if was_air and t.is_landed():
			_spawn_burst(t.pos, t.color, 7)


func _update_ants(dt: float) -> void:
	var inner := _get_inner_bounds()

	for ant in ants:
		if not ant.alive:
			continue

		# Check nearby flowers & royal aura
		var near_flower: bool = false
		for t in treats:
			if t.is_flower() and t.is_landed() and ant.pos.distance_to(t.pos) <= t.aura_radius:
				near_flower = true
				break
		var near_royal: bool = false
		if not ant.inspire_aura:
			for other in ants:
				if other.alive and other.inspire_aura and ant.pos.distance_to(other.pos) <= 95.0:
					near_royal = true
					break

		var nearest_bug: BugEntity = _find_nearest_bug(ant.pos)
		var in_combat: bool = nearest_bug != null and not ant.is_napping

		ant.update_needs(dt, in_combat, near_flower, near_royal)

		# Decide whether to nap if exhausted (unless player rallied or critically defending)
		if not ant.is_napping and ant.energy < 22.0 and (bugs.is_empty() or ant.energy < 10.0):
			if ant.pos.distance_to(_mound_pos) < 58.0 or near_flower:
				ant.is_napping = true
				ant.vel = Vector2.ZERO
				continue

		if ant.is_napping:
			# Wake up immediately if a giant bug gets dangerously close to the sleeper!
			if nearest_bug != null and ant.pos.distance_to(nearest_bug.pos) < nearest_bug.radius + 45.0:
				ant.is_napping = false
				ant.set_reaction("ouch", "Eek!", 1.4)
			else:
				ant.pos += ant.knockback_vel * dt
				ant.knockback_vel = ant.knockback_vel.lerp(Vector2.ZERO, minf(1.0, dt * 8.0))
				continue

		# Priority AI behavior:
		# 1. If starving / low HP and a food treat is available, grab a bite!
		# 2. If giant bugs are present, swarm and battle them!
		# 3. If tired, head to the Nest Mound or a Flower to nap.
		# 4. If hungry or bored, seek the best matching treat (snack or flower).
		# 5. If rally active, scurry to rally point.
		# 6. Otherwise forage treats or playfully wander the Ant Box!
		var desired_vel := Vector2.ZERO
		var eff_speed: float = ant.get_effective_speed()

		var urgent_food: TreatEntity = _find_best_treat(ant, true)
		var should_eat_now: bool = (
			urgent_food != null
			and (ant.hunger < 28.0 or ant.hp < ant.max_hp * 0.42 or (bugs.is_empty() and (ant.is_hungry() or ant.is_bored() or ant.is_tired())))
		)

		if should_eat_now and urgent_food != null:
			var dist_t: float = ant.pos.distance_to(urgent_food.pos)
			if dist_t <= 22.0 and urgent_food.is_landed():
				_ant_consume_treat(ant, urgent_food)
			else:
				desired_vel = (urgent_food.pos - ant.pos).normalized() * eff_speed
		elif nearest_bug != null:
			var to_bug: Vector2 = nearest_bug.pos - ant.pos
			var dist_b: float = to_bug.length()
			var engage_dist: float = nearest_bug.radius + ant.attack_range

			if rally_timer > 0.0 and rally_point.distance_to(nearest_bug.pos) < 120.0:
				eff_speed *= 1.16

			if dist_b <= engage_dist:
				ant.facing = lerp_angle(ant.facing, to_bug.angle(), minf(1.0, dt * 14.0))
				# Acid spitters keep smart mid-range spacing
				if ant.acid_ranged and dist_b < nearest_bug.radius + 54.0:
					desired_vel = -to_bug.normalized() * (eff_speed * 0.65)
				if ant.attack_timer <= 0.0:
					_ant_attack_bug(ant, nearest_bug)
			else:
				# Slight flanking angle so ants surround giant bugs naturally!
				var flank_ang: float = sin(float(ant.uid) * 1.9 + _time * 0.5) * 0.38
				desired_vel = to_bug.normalized().rotated(flank_ang) * eff_speed
		elif ant.is_tired():
			var nap_spot: Vector2 = _mound_pos
			var flw := _find_nearest_flower(ant.pos)
			if flw != null and ant.pos.distance_to(flw.pos) < ant.pos.distance_to(_mound_pos):
				nap_spot = flw.pos + Vector2.from_angle(float(ant.uid)) * 18.0
			if ant.pos.distance_to(nap_spot) < 38.0:
				ant.is_napping = true
			else:
				desired_vel = (nap_spot - ant.pos).normalized() * (eff_speed * 0.85)
		elif rally_timer > 0.0:
			var to_r: Vector2 = rally_point - ant.pos
			if to_r.length() > 26.0:
				desired_vel = to_r.normalized() * (eff_speed * 1.15)
		else:
			# Casual foraging or playful terrarium wandering
			var casual_treat: TreatEntity = _find_best_treat(ant, false)
			if casual_treat != null and (ant.hunger < 82.0 or ant.fun < 80.0 or ant.energy < 80.0 or ant.type_id == "worker"):
				var dist_ct: float = ant.pos.distance_to(casual_treat.pos)
				if dist_ct <= 22.0 and casual_treat.is_landed():
					_ant_consume_treat(ant, casual_treat)
				else:
					desired_vel = (casual_treat.pos - ant.pos).normalized() * (eff_speed * 0.85)
			else:
				ant.wander_timer -= dt
				if ant.wander_timer <= 0.0 or ant.pos.distance_to(ant.wander_target) < 18.0:
					ant.wander_target = _random_point_in_box()
					ant.wander_timer = randf_range(2.2, 5.2)
				desired_vel = (ant.wander_target - ant.pos).normalized() * (eff_speed * 0.55)

		# Gentle ant-to-ant separation so swarms spread nicely around bugs & snacks
		var sep := Vector2.ZERO
		for other in ants:
			if other == ant or not other.alive:
				continue
			var diff: Vector2 = ant.pos - other.pos
			var d_sq: float = diff.length_squared()
			var min_d: float = ant.radius + other.radius + 2.0
			if d_sq > 0.01 and d_sq < min_d * min_d:
				var d: float = sqrt(d_sq)
				sep += (diff / d) * (min_d - d) * 3.8

		ant.vel = ant.vel.lerp(desired_vel + sep, minf(1.0, dt * 8.5))
		ant.pos += (ant.vel + ant.knockback_vel) * dt
		ant.knockback_vel = ant.knockback_vel.lerp(Vector2.ZERO, minf(1.0, dt * 7.5))

		# Keep strictly inside terrarium glass walls
		ant.pos.x = clampf(ant.pos.x, inner.position.x + ant.radius, inner.end.x - ant.radius)
		ant.pos.y = clampf(ant.pos.y, inner.position.y + ant.radius, inner.end.y - ant.radius)

		var spd: float = ant.vel.length()
		if spd > 6.0:
			ant.facing = lerp_angle(ant.facing, ant.vel.angle(), minf(1.0, dt * 11.0))
			ant.leg_phase += dt * (4.5 + spd * 0.16)


func _ant_consume_treat(ant: AntEntity, t: TreatEntity) -> void:
	if ant.eat_cooldown > 0.0 or not t.alive:
		return
	if not t.take_bite():
		return
	ant.eat_cooldown = 1.15
	ant.snacks_eaten += 1
	ant.hunger = minf(100.0, ant.hunger + t.hunger_gain)
	ant.energy = minf(100.0, ant.energy + t.energy_gain)
	ant.fun = minf(100.0, ant.fun + t.fun_gain)
	ant.hp = minf(ant.max_hp, ant.hp + t.heal_gain)
	ant.hop_vz = 75.0

	if t.type_id == "honey":
		ant.sugar_rush_timer = 7.5
		ant.set_reaction("yum", "Zoom!", 1.8)
	elif t.type_id == "flower":
		ant.set_reaction("flower", "Lovely!", 1.8)
	else:
		ant.set_reaction("yum", "Yum!", 1.6)

	if not showcase_mode:
		SfxPlayer.play_nibble()
		# Workers & foragers convert bites into colony Nectar!
		if ant.forage_bonus > 0:
			var bonus: int = ant.forage_bonus if t.type_id == "bug_meat" else maxi(2, int(ant.forage_bonus / 2))
			GameState.add_nectar(bonus)
			_spawn_floating_text(t.pos + Vector2(0.0, -14.0), "+%d Nectar" % bonus, Color("#FFE278"))
	_spawn_burst(t.pos, t.color, 5)


func _ant_attack_bug(ant: AntEntity, bug: BugEntity) -> void:
	ant.attack_timer = ant.get_effective_attack_cd()
	ant.lunge_anim = 1.0
	var dmg: float = ant.get_effective_damage()

	if ant.acid_ranged:
		projectiles.append({
			"pos": ant.pos + Vector2.from_angle(ant.facing) * 8.0,
			"target_uid": bug.uid,
			"vel": (bug.pos - ant.pos).normalized() * 310.0,
			"dmg": dmg,
			"ant_uid": ant.uid,
			"life": 1.4
		})
		if not showcase_mode:
			SfxPlayer.play_acid()
		return

	var dealt: float = bug.take_damage(dmg, false, ant.burn_dps)
	if ant.inspire_aura and randf() < 0.22:
		bug.stun_timer = maxf(bug.stun_timer, 0.55)
	_spawn_burst(bug.pos + (ant.pos - bug.pos).normalized() * bug.radius * 0.7, Color("#FFDD88"), 4)
	if not showcase_mode:
		SfxPlayer.play_bite()
	if dealt >= 14.0:
		_spawn_floating_text(bug.pos + Vector2(randf_range(-14.0, 14.0), -bug.radius), "-%d" % int(round(dealt)), Color("#FFF0B8"))
	if not bug.alive:
		ant.kills += 1
		ant.fun = minf(100.0, ant.fun + 24.0)
		ant.set_reaction("happy", "Victory!", 2.4)


func _update_bugs(dt: float) -> void:
	var inner := _get_inner_bounds()
	for bug in bugs:
		if not bug.alive:
			continue

		if bug.hit_flash > 0.0:
			bug.hit_flash = maxf(0.0, bug.hit_flash - dt * 4.5)
		if bug.attack_anim > 0.0:
			bug.attack_anim = maxf(0.0, bug.attack_anim - dt * 3.8)
		if bug.shockwave_anim > 0.0:
			bug.shockwave_anim = maxf(0.0, bug.shockwave_anim - dt * 2.2)
		if bug.acid_timer > 0.0:
			bug.acid_timer = maxf(0.0, bug.acid_timer - dt)
		if bug.burn_timer > 0.0:
			bug.burn_timer = maxf(0.0, bug.burn_timer - dt)
			bug.take_damage(bug.burn_dps * dt, false, 0.0)
			if not bug.alive:
				continue
		if bug.attack_timer > 0.0:
			bug.attack_timer = maxf(0.0, bug.attack_timer - dt)
		if bug.special_cd > 0.0:
			bug.special_cd = maxf(0.0, bug.special_cd - dt)

		# Vertical pounce physics (Wolf Spider)
		if bug.hop_z > 0.0 or bug.hop_vz != 0.0:
			bug.hop_z += bug.hop_vz * dt
			bug.hop_vz -= 520.0 * dt
			if bug.hop_z <= 0.0:
				bug.hop_z = 0.0
				bug.hop_vz = 0.0
				if bug.type_id == "spider":
					_bug_spider_land(bug)

		if bug.stun_timer > 0.0:
			bug.stun_timer = maxf(0.0, bug.stun_timer - dt)
			bug.update_segments(dt)
			continue

		# Handle active telegraph (Horned Beetle charge or Goliath slam)
		if bug.telegraph_timer > 0.0:
			bug.telegraph_timer -= dt
			bug.leg_phase += dt * 16.0
			if bug.telegraph_timer <= 0.0:
				if bug.telegraph_kind == "charge":
					bug.charge_timer = 0.65
					_shake_amp = maxf(_shake_amp, 4.0)
				elif bug.telegraph_kind == "slam":
					_bug_goliath_slam(bug)
				bug.telegraph_kind = ""
			bug.update_segments(dt)
			continue

		# Handle active Beetle horn bull-rush!
		if bug.charge_timer > 0.0:
			bug.charge_timer -= dt
			bug.vel = bug.charge_dir * (bug.speed * 3.8)
			bug.pos += bug.vel * dt
			bug.facing = bug.charge_dir.angle()
			bug.leg_phase += dt * 24.0
			# Fling ants in the beetle's path!
			for ant in ants:
				if ant.alive and ant.pos.distance_to(bug.pos) < bug.radius + ant.radius + 10.0:
					if ant.hit_flash <= 0.05:
						_damage_ant(ant, bug.damage * 0.72, (ant.pos - bug.pos).normalized() * 240.0 + Vector2(0.0, 0.0), true)
			bug.pos.x = clampf(bug.pos.x, inner.position.x + bug.radius, inner.end.x - bug.radius)
			bug.pos.y = clampf(bug.pos.y, inner.position.y + bug.radius, inner.end.y - bug.radius)
			bug.update_segments(dt)
			continue

		# Target nearest ant (or snack for cheeky Cockroach!)
		var target_ant: AntEntity = _find_nearest_ant(bug.pos)
		var target_treat: TreatEntity = null
		if bug.type_id == "cockroach" and not treats.is_empty():
			for t in treats:
				if t.is_landed() and not t.is_flower() and t.pos.distance_to(bug.pos) < 170.0:
					target_treat = t
					break

		var move_dir := Vector2.ZERO
		if target_treat != null and (target_ant == null or bug.pos.distance_to(target_treat.pos) < bug.pos.distance_to(target_ant.pos) * 0.75):
			var d_tr: Vector2 = target_treat.pos - bug.pos
			if d_tr.length() < bug.radius + 14.0:
				if bug.attack_timer <= 0.0:
					bug.attack_timer = 0.85
					bug.attack_anim = 1.0
					target_treat.take_bite()
					_spawn_floating_text(target_treat.pos + Vector2(0.0, -14.0), "Roach stole snack!", Color("#FF9955"))
			else:
				move_dir = d_tr.normalized()
		elif target_ant != null:
			var to_ant: Vector2 = target_ant.pos - bug.pos
			var dist_a: float = to_ant.length()

			# Trigger species-specific special attacks!
			if bug.special_cd <= 0.0:
				if bug.type_id == "beetle" and dist_a > 55.0 and dist_a < 260.0:
					bug.telegraph_kind = "charge"
					bug.telegraph_timer = 0.75
					bug.charge_dir = to_ant.normalized()
					bug.facing = bug.charge_dir.angle()
					bug.special_cd = 5.4
					continue
				elif bug.type_id == "spider" and dist_a > 60.0 and dist_a < 210.0 and bug.hop_z <= 0.5:
					bug.hop_vz = 230.0
					bug.vel = to_ant.normalized() * 240.0
					bug.facing = to_ant.angle()
					bug.special_cd = 4.6
					continue
				elif bug.type_id == "goliath" and dist_a < 110.0:
					bug.telegraph_kind = "slam"
					bug.telegraph_timer = 0.90
					bug.special_cd = 5.8
					continue

			if dist_a <= bug.radius + target_ant.radius + 12.0:
				bug.facing = lerp_angle(bug.facing, to_ant.angle(), minf(1.0, dt * 10.0))
				if bug.attack_timer <= 0.0:
					_bug_melee_attack(bug, target_ant)
			else:
				move_dir = to_ant.normalized()
		else:
			bug.wander_timer -= dt
			if bug.wander_timer <= 0.0 or bug.pos.distance_to(bug.wander_target) < 28.0:
				bug.wander_target = _random_point_in_box()
				bug.wander_timer = randf_range(2.0, 4.2)
			move_dir = (bug.wander_target - bug.pos).normalized() * 0.65

		if bug.hop_z <= 0.5:
			bug.vel = bug.vel.lerp(move_dir * bug.speed, minf(1.0, dt * 6.5))
		bug.pos += bug.vel * dt
		bug.pos.x = clampf(bug.pos.x, inner.position.x + bug.radius, inner.end.x - bug.radius)
		bug.pos.y = clampf(bug.pos.y, inner.position.y + bug.radius, inner.end.y - bug.radius)

		var b_spd: float = bug.vel.length()
		if b_spd > 5.0:
			bug.facing = lerp_angle(bug.facing, bug.vel.angle(), minf(1.0, dt * 7.5))
			bug.leg_phase += dt * (4.0 + b_spd * 0.12)

		bug.update_segments(dt)


func _bug_melee_attack(bug: BugEntity, primary_ant: AntEntity) -> void:
	bug.attack_timer = bug.attack_cd
	bug.attack_anim = 1.0
	SfxPlayer.play_bug_hit()

	var cleave_limit: int = 1
	var cleave_radius: float = bug.radius + 26.0
	if bug.type_id == "mantis":
		cleave_limit = 3
		cleave_radius = bug.radius + 36.0
	elif bug.type_id == "centipede" or bug.type_id == "goliath":
		cleave_limit = 2
		cleave_radius = bug.radius + 32.0

	var hits: int = 0
	var kb_dir: Vector2 = (primary_ant.pos - bug.pos).normalized()
	_damage_ant(primary_ant, bug.damage, kb_dir * 130.0, bug.type_id == "beetle")
	hits += 1

	if cleave_limit > 1:
		for ant in ants:
			if hits >= cleave_limit:
				break
			if ant == primary_ant or not ant.alive:
				continue
			if ant.pos.distance_to(bug.pos) <= cleave_radius:
				_damage_ant(ant, bug.damage * 0.78, (ant.pos - bug.pos).normalized() * 125.0, false)
				hits += 1


func _bug_spider_land(bug: BugEntity) -> void:
	SfxPlayer.play_bug_hit()
	_spawn_burst(bug.pos, Color("#DCE8F2"), 12)
	_shake_amp = maxf(_shake_amp, 3.8)
	for ant in ants:
		if ant.alive and ant.pos.distance_to(bug.pos) <= 72.0:
			ant.slow_timer = 3.2
			_damage_ant(ant, bug.damage * 0.75, (ant.pos - bug.pos).normalized() * 130.0, false)


func _bug_goliath_slam(bug: BugEntity) -> void:
	bug.shockwave_anim = 1.0
	bug.attack_anim = 1.0
	SfxPlayer.play_bug_hit()
	_shake_amp = maxf(_shake_amp, 8.5)
	_spawn_burst(bug.pos, Color("#FFD25A"), 22)
	for ant in ants:
		if ant.alive and ant.pos.distance_to(bug.pos) <= 104.0:
			_damage_ant(ant, bug.damage * 0.92, (ant.pos - bug.pos).normalized() * 250.0, true)


func _damage_ant(ant: AntEntity, dmg: float, knockback: Vector2, launch_hop: bool) -> void:
	if not ant.alive:
		return
	ant.hp -= dmg
	ant.hit_flash = 1.0
	ant.knockback_vel += knockback
	if launch_hop:
		ant.hop_vz = maxf(ant.hop_vz, 130.0)
	_spawn_burst(ant.pos, Color("#FF745C"), 5)
	if ant.hp <= 0.0:
		ant.hp = 0.0
		ant.alive = false
	elif randf() < 0.35:
		ant.set_reaction("ouch", "Ouch!", 1.2)


func _on_ant_fallen(ant: AntEntity) -> void:
	memorials.append({"pos": ant.pos, "life": 18.0, "max_life": 18.0})
	_spawn_burst(ant.pos, Color("#FFF4D4"), 10)
	_spawn_floating_text(ant.pos + Vector2(0.0, -14.0), "%s fell..." % ant.ant_name, Color("#FF9E94"))
	if not showcase_mode:
		GameState.record_ant_lost()
		SfxPlayer.play_ant_died()
		log_event.emit("%s fell in battle! (%d kills)" % [ant.ant_name, ant.kills])
		# Nearby comrade ants react!
		for other in ants:
			if other.alive and other.pos.distance_to(ant.pos) < 110.0 and randf() < 0.45:
				other.set_reaction("fight", "Avenge!", 1.8)


func _on_bug_defeated(bug: BugEntity) -> void:
	_shake_amp = maxf(_shake_amp, 6.5 if bug.threat >= 4 else 4.2)
	_spawn_burst(bug.pos, bug.accent_color, 22)
	_spawn_burst(bug.pos, Color("#FFE278"), 14)

	# Drop juicy Bug Feast protein treats for victorious ants to swarm!
	var meat_count: int = 3 if bug.threat >= 5 else (2 if bug.threat >= 3 else 1)
	for _i in range(meat_count):
		var mp: Vector2 = bug.pos + Vector2.from_angle(randf_range(0.0, TAU)) * randf_range(12.0, 34.0)
		_spawn_treat_internal("bug_meat", mp)

	if not showcase_mode:
		GameState.add_nectar(bug.reward)
		GameState.record_bug_defeated(bug.type_id)
		SfxPlayer.play_bug_ko()
		_spawn_floating_text(bug.pos + Vector2(0.0, -24.0), "%s Defeated! +%d Nectar" % [bug.bug_name, bug.reward], Color("#FFE266"))
		log_event.emit("Defeated %s! Earned +%d Nectar & protein feast!" % [bug.bug_name, bug.reward])


func _update_projectiles(dt: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var pr: Dictionary = projectiles[i]
		pr["life"] = float(pr["life"]) - dt
		var pos: Vector2 = pr["pos"]
		var vel: Vector2 = pr["vel"]

		# Gentle homing toward target bug
		var target_bug: BugEntity = null
		for b in bugs:
			if b.uid == int(pr["target_uid"]) and b.alive:
				target_bug = b
				break
		if target_bug != null:
			var desired := (target_bug.pos - pos).normalized() * 320.0
			vel = vel.lerp(desired, minf(1.0, dt * 8.0))
		pos += vel * dt
		pr["pos"] = pos
		pr["vel"] = vel

		var hit := false
		for b in bugs:
			if b.alive and pos.distance_to(b.pos) <= b.radius + 7.0:
				b.take_damage(float(pr["dmg"]), true, 0.0)
				_spawn_burst(pos, Color("#80FF5E"), 7)
				if not b.alive:
					for ant in ants:
						if ant.uid == int(pr["ant_uid"]):
							ant.kills += 1
							break
				hit = true
				break

		if hit or float(pr["life"]) <= 0.0:
			projectiles.remove_at(i)


func _update_vfx(dt: float) -> void:
	for i in range(particles.size() - 1, -1, -1):
		var pt: Dictionary = particles[i]
		pt["life"] = float(pt["life"]) - dt
		if float(pt["life"]) <= 0.0:
			particles.remove_at(i)
			continue
		pt["pos"] = (pt["pos"] as Vector2) + (pt["vel"] as Vector2) * dt
		pt["vel"] = (pt["vel"] as Vector2) * (1.0 - minf(1.0, dt * 4.5))

	for i in range(floating_texts.size() - 1, -1, -1):
		var ft: Dictionary = floating_texts[i]
		ft["life"] = float(ft["life"]) - dt
		if float(ft["life"]) <= 0.0:
			floating_texts.remove_at(i)
			continue
		ft["pos"] = (ft["pos"] as Vector2) + Vector2(0.0, -28.0 * dt)

	for i in range(memorials.size() - 1, -1, -1):
		memorials[i]["life"] = float(memorials[i]["life"]) - dt
		if float(memorials[i]["life"]) <= 0.0:
			memorials.remove_at(i)


func _spawn_burst(pos: Vector2, col: Color, count: int) -> void:
	for _i in range(count):
		var ang: float = randf_range(0.0, TAU)
		var spd: float = randf_range(35.0, 125.0)
		particles.append({
			"pos": pos,
			"vel": Vector2.from_angle(ang) * spd,
			"r": randf_range(2.2, 4.8),
			"col": col,
			"life": randf_range(0.28, 0.58),
			"max_life": 0.58
		})


func _spawn_floating_text(pos: Vector2, text_val: String, col: Color) -> void:
	floating_texts.append({
		"pos": pos,
		"text": text_val,
		"col": col,
		"life": 1.35,
		"max_life": 1.35
	})


func _find_nearest_bug(from_pos: Vector2) -> BugEntity:
	var best: BugEntity = null
	var best_d: float = INF
	for b in bugs:
		if not b.alive:
			continue
		var d: float = from_pos.distance_squared_to(b.pos)
		if d < best_d:
			best_d = d
			best = b
	return best


func _find_nearest_ant(from_pos: Vector2) -> AntEntity:
	var best: AntEntity = null
	var best_d: float = INF
	for a in ants:
		if not a.alive:
			continue
		var d: float = from_pos.distance_squared_to(a.pos)
		if d < best_d:
			best_d = d
			best = a
	return best


func _find_nearest_flower(from_pos: Vector2) -> TreatEntity:
	var best: TreatEntity = null
	var best_d: float = INF
	for t in treats:
		if t.alive and t.is_flower() and t.is_landed():
			var d: float = from_pos.distance_squared_to(t.pos)
			if d < best_d:
				best_d = d
				best = t
	return best


func _find_best_treat(ant: AntEntity, urgent: bool) -> TreatEntity:
	var best: TreatEntity = null
	var best_score: float = -INF
	for t in treats:
		if not t.alive or not t.is_landed():
			continue
		var dist: float = ant.pos.distance_to(t.pos)
		var score: float = -dist * 0.45
		if ant.is_hungry():
			score += t.hunger_gain * 3.0
		if ant.is_tired():
			score += t.energy_gain * 2.8
		if ant.is_bored():
			score += t.fun_gain * 3.2
		if ant.hp < ant.max_hp * 0.55:
			score += t.heal_gain * 2.5
		if not urgent:
			score += 35.0
		if score > best_score:
			best_score = score
			best = t
	return best


func _random_point_in_box() -> Vector2:
	var inner := _get_inner_bounds()
	return Vector2(
		randf_range(inner.position.x + 28.0, inner.end.x - 28.0),
		randf_range(inner.position.y + 28.0, inner.end.y - 28.0)
	)


func _draw() -> void:
	var shake_off := Vector2.ZERO
	if _shake_amp > 0.1:
		shake_off = Vector2(randf_range(-_shake_amp, _shake_amp), randf_range(-_shake_amp, _shake_amp))
		draw_set_transform(shake_off, 0.0, Vector2.ONE)

	# 1. Terrarium wooden frame, sand, moss, pebbles, ant mound, memorials
	BoxRenderer.draw_terrarium(self, _box_rect, _mound_pos, decor_pebbles, memorials, _time, _mound_glow)

	# 2. Pheromone rally beacon
	if rally_timer > 0.0:
		var pulse: float = fmod(_time * 1.8, 1.0)
		var rr: float = lerpf(10.0, 44.0, pulse)
		draw_arc(rally_point, rr, 0.0, TAU, 28, Color(1.0, 0.88, 0.34, (1.0 - pulse) * 0.85), 2.4, true)
		draw_circle(rally_point, 5.0, Color("#FFE266"))

	# 3. Dropped Treats (Flowers, Cookie Crumbs, Honeycombs, Berries, Bug Feasts)
	for t in treats:
		BoxRenderer.draw_treat(self, t, _time)

	# 4. Expressive Ants
	for ant in ants:
		BoxRenderer.draw_ant(self, ant, ant.uid == selected_ant_uid, _time)

	# 5. Giant Intruder Bugs
	for bug in bugs:
		BoxRenderer.draw_bug(self, bug, _time)

	# 6. Formic Acid Spit Projectiles
	for pr in projectiles:
		var p: Vector2 = pr["pos"]
		draw_circle(p, 5.0, Color(0.45, 0.98, 0.35, 0.90))
		draw_circle(p, 2.5, Color("#E9FFC7"))

	# 7. Particle bursts
	for pt in particles:
		var a: float = clampf(float(pt["life"]) / float(pt["max_life"]), 0.0, 1.0)
		var col: Color = pt["col"]
		draw_circle(pt["pos"], float(pt["r"]) * a, Color(col.r, col.g, col.b, a))

	# 8. Tamagotchi Thought Bubbles (drawn cleanly above entities with smart anti-overlap!)
	var bubble_candidates: Array[Dictionary] = []
	for ant in ants:
		var b: Dictionary = ant.get_active_bubble()
		if not b.is_empty():
			var prio: int = int(b["priority"])
			if ant.uid == selected_ant_uid:
				prio += 5
			bubble_candidates.append({"ant": ant, "bubble": b, "prio": prio})

	bubble_candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["prio"]) > int(b["prio"])
	)

	var max_bubbles: int = 99 if GameState.show_all_bubbles else 7
	var placed_centers: Array[Vector2] = []
	var shown: int = 0
	for item in bubble_candidates:
		if shown >= max_bubbles:
			break
		var ant: AntEntity = item["ant"]
		var b_pos: Vector2 = ant.pos - Vector2(0.0, 34.0)
		if not GameState.show_all_bubbles and ant.uid != selected_ant_uid:
			var overlaps := false
			for pc in placed_centers:
				if absf(pc.x - b_pos.x) < 62.0 and absf(pc.y - b_pos.y) < 24.0:
					overlaps = true
					break
			if overlaps:
				continue
		BoxRenderer.draw_thought_bubble(self, ant, item["bubble"], _time)
		placed_centers.append(b_pos)
		shown += 1

	# 9. Floating reward / combat / care numbers
	var font: Font = ThemeDB.fallback_font
	for ft in floating_texts:
		var a: float = clampf(float(ft["life"]) / float(ft["max_life"]), 0.0, 1.0)
		var c_col: Color = ft["col"]
		var fp: Vector2 = ft["pos"]
		draw_string(font, fp + Vector2(1.0, 1.5), String(ft["text"]), HORIZONTAL_ALIGNMENT_CENTER, -1, 12, Color(0.08, 0.04, 0.02, a * 0.85))
		draw_string(font, fp, String(ft["text"]), HORIZONTAL_ALIGNMENT_CENTER, -1, 12, Color(c_col.r, c_col.g, c_col.b, a))

	# 10. Treat drop preview reticle when holding a Flower or Snack tool!
	if _is_hovered and not showcase_mode and tool_mode != ToolMode.HAND and _get_inner_bounds().has_point(_hover_pos):
		var preview_col: Color = Color("#FF8AB0")
		var preview_label: String = "Drop Flower"
		if tool_mode == ToolMode.DROP_COOKIE:
			preview_col = Color("#E5AA5C")
			preview_label = "Drop Snack"
		elif tool_mode == ToolMode.DROP_HONEY:
			preview_col = Color("#FFD24C")
			preview_label = "Drop Honey"
		elif tool_mode == ToolMode.DROP_BERRY:
			preview_col = Color("#F24C74")
			preview_label = "Drop Berry"
		draw_arc(_hover_pos, 18.0, 0.0, TAU, 24, preview_col, 2.0, true)
		draw_circle(_hover_pos, 4.0, preview_col)
		draw_string(font, _hover_pos + Vector2(-28.0, -24.0), preview_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#FFF7E4"))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
