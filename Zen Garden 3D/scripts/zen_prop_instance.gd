class_name ZenPropInstance
extends Node3D
## Live interactive 3D placed Zen Stone, Water, Fire, Plant, Moss, or Accent with:
## - Gravity drop & damped spring settle physics onto sand/water
## - Living Water Physics emitters (Waterfalls & Bamboo Fountains)
## - Living Fire Physics (wind-bent volumetric flames, flickering OmniLight3D, rising embers/smoke,
##   water extinguishing with steam sizzle, and hand rekindling!)
## - 5-Minute (300s) Real-Time Moss & Bonsai Growth System with targeted Trimming Shears pruning!

signal impacted_sand(prop: ZenPropInstance)
signal water_spout_pulse(spray_pos: Vector3, basin_pos: Vector3, amount: float, spray_count: int)
signal fire_emit_pulse(world_pos: Vector3, ember_count: int, smoke_count: int, is_steam: bool, spread: float)

const FULL_GROWTH_SEC := 300.0  # Exact 5 minutes to full lush wild overgrowth

var prop_id: String = "monolith"
var prop_seed: int = 0
var base_rx: float = 0.45
var base_rz: float = 0.40
var impact_depth: float = 0.055
var scale_factor: float = 1.0
var base_rot_y: float = 0.0
var is_ghost: bool = false

# Drop & spring settle physics
var _falling: bool = false
var _vel_y: float = 0.0
var _target_y: float = 0.0
var _wobble_t: float = 0.0
var _wobble_amp: float = 0.0
var _wobble_axis := Vector3(1.0, 0.0, 0.0)

# Animated water / plant / lantern sub-parts
var lantern_light: OmniLight3D = null
var lantern_core: MeshInstance3D = null
var sway_node: Node3D = null
var bamboo_arm: Node3D = null
var koi_orbit_a: Node3D = null
var koi_orbit_b: Node3D = null
var waterfall_foam: MeshInstance3D = null
var highlight_ring: MeshInstance3D = null

# Living Fire Physics sub-parts
var is_fire_feature: bool = false
var is_lit: bool = true
var fire_flame_node: Node3D = null
var fire_mats: Array[ShaderMaterial] = []
var fire_light: OmniLight3D = null
var fire_ember_bed: MeshInstance3D = null
var fire_origin_local := Vector3(0.0, 0.45, 0.0)
var fire_strength: float = 1.0
var _fire_intensity_cur: float = 1.0
var _fire_emit_accum: float = 0.0

# 5-Minute Moss & Bonsai Growth + Trimming state
var growth_kind: String = ""  # "" | "moss" | "bonsai"
var growth_age: float = 0.0   # 0.0 .. FULL_GROWTH_SEC
var clipping_color := Color(0.28, 0.56, 0.22)
var _growth_parts: Array[Dictionary] = []
var _growth_vis_accum: float = 0.0

var _anim_t: float = 0.0
var _bamboo_cycle: float = 0.0
var _bamboo_tipped: bool = false
var _water_emit_accum: float = 0.0
var _night_factor: float = 0.0
var _wind_xz := Vector2(0.20, 0.06)


func setup(p_id: String, rx: float, rz: float, depth: float, sc: float, ghost: bool = false) -> void:
	prop_id = p_id
	base_rx = rx
	base_rz = rz
	impact_depth = depth
	scale_factor = sc
	is_ghost = ghost
	scale = Vector3.ONE * sc
	_anim_t = randf_range(0.0, 12.0)
	_bamboo_cycle = randf_range(1.0, 5.0)
	if not ghost:
		_create_highlight_ring()


func get_world_rx() -> float:
	return base_rx * scale_factor


func get_world_rz() -> float:
	return base_rz * scale_factor


func set_yaw(rad: float) -> void:
	base_rot_y = wrapf(rad, -PI, PI)
	rotation = Vector3(rotation.x, base_rot_y, rotation.z)


func export_trim_states() -> Array:
	var out: Array = []
	for gp in _growth_parts:
		out.append(float(gp["trim_mult"]))
	return out


func import_trim_states(states: Array) -> void:
	var n: int = mini(_growth_parts.size(), states.size())
	for i in range(n):
		_growth_parts[i]["trim_mult"] = clampf(float(states[i]), 0.0, 1.0)
	_apply_growth_visuals()


func register_growth_part(node: Node3D, target_scale: Vector3, start_threshold: float) -> void:
	_growth_parts.append({
		"node": node,
		"target_scale": target_scale,
		"threshold": clampf(start_threshold, 0.0, 0.85),
		"trim_mult": 1.0,
	})
	node.scale = Vector3.ZERO
	node.visible = false


func set_growth_age(sec: float) -> void:
	growth_age = clampf(sec, 0.0, FULL_GROWTH_SEC)
	for gp in _growth_parts:
		gp["trim_mult"] = 1.0
	_apply_growth_visuals()


func get_growth_fraction() -> float:
	if growth_kind.is_empty():
		return 0.0
	return clampf(growth_age / FULL_GROWTH_SEC, 0.0, 1.0)


func is_trimmable() -> bool:
	return not growth_kind.is_empty() and _growth_parts.size() > 0


func update_growth(delta: float, speed_mult: float, moisture_bonus: float = 1.0) -> void:
	if is_ghost or growth_kind.is_empty() or _growth_parts.is_empty():
		return
	var prev_age: float = growth_age
	growth_age = minf(FULL_GROWTH_SEC, growth_age + delta * speed_mult * moisture_bonus)
	var any_regrow: bool = false
	for gp in _growth_parts:
		var tm: float = float(gp["trim_mult"])
		if tm < 1.0:
			gp["trim_mult"] = minf(1.0, tm + (delta * speed_mult * moisture_bonus) / (FULL_GROWTH_SEC * 0.55))
			any_regrow = true
	if absf(growth_age - prev_age) > 0.001 or any_regrow:
		# Throttle 3D visual scale updates to 4Hz (completely smooth for a 5-min cycle, saves tons of transform dirtying!)
		_growth_vis_accum += delta * maxf(1.0, speed_mult * 0.25)
		if _growth_vis_accum >= 0.25 or growth_age >= FULL_GROWTH_SEC:
			_growth_vis_accum = 0.0
			_apply_growth_visuals()


func _apply_growth_visuals() -> void:
	if _growth_parts.is_empty():
		return
	var g01: float = clampf(growth_age / FULL_GROWTH_SEC, 0.0, 1.0)
	for gp in _growth_parts:
		var node: Node3D = gp["node"]
		if not is_instance_valid(node):
			continue
		var th: float = float(gp["threshold"])
		var local_g: float = clampf((g01 - th) / maxf(0.15, 1.0 - th), 0.0, 1.0)
		var smooth_g: float = local_g * local_g * (3.0 - 2.0 * local_g) * float(gp["trim_mult"])
		if smooth_g <= 0.015:
			node.visible = false
			node.scale = Vector3.ZERO
		else:
			node.visible = true
			var t_sc: Vector3 = gp["target_scale"]
			node.scale = t_sc * smooth_g


func trim_at_world(hit_pos: Vector3, radius: float = 0.65) -> Array[Vector3]:
	## Snips overgrown moss tufts or bonsai shoots near hit_pos; returns world positions of trimmed snips!
	var snipped_positions: Array[Vector3] = []
	if is_ghost or growth_kind.is_empty() or _growth_parts.is_empty():
		return snipped_positions

	var active_before: int = 0
	var active_after: int = 0
	for gp in _growth_parts:
		var node: Node3D = gp["node"]
		if not is_instance_valid(node) or not node.visible:
			continue
		active_before += 1
		var w_pos: Vector3 = node.global_position
		var dist_xz: float = Vector2(w_pos.x - hit_pos.x, w_pos.z - hit_pos.z).length()
		if dist_xz <= radius:
			gp["trim_mult"] = 0.0
			node.visible = false
			node.scale = Vector3.ZERO
			snipped_positions.append(w_pos)
		else:
			active_after += 1

	if not snipped_positions.is_empty():
		if active_after == 0:
			growth_age = 0.0
		else:
			var ratio_left: float = float(active_after) / float(maxi(1, active_before))
			growth_age = maxf(0.0, growth_age * ratio_left)
		_wobble_amp = 0.06
		_wobble_t = 0.0
		_wobble_axis = Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)).normalized()
	return snipped_positions


func set_wind(w_xz: Vector2) -> void:
	_wind_xz = w_xz


func extinguish_by_water() -> bool:
	if not is_fire_feature or not is_lit:
		return false
	is_lit = false
	SfxPlayer.play("fire_sizzle", 0.06, 0.90)
	var fp: Vector3 = global_transform * fire_origin_local
	fire_emit_pulse.emit(fp, 0, 12, true, 0.24)
	return true


func rekindle() -> bool:
	if not is_fire_feature or is_lit:
		return false
	is_lit = true
	SfxPlayer.play("fire_ignite", 0.06, 0.85)
	var fp: Vector3 = global_transform * fire_origin_local
	fire_emit_pulse.emit(fp, 14, 2, false, 0.20)
	return true


func drop_from_height(target_ground_y: float, drop_offset: float = 0.68) -> void:
	_target_y = target_ground_y - impact_depth * 0.35
	position.y = _target_y + drop_offset
	_vel_y = -0.35
	_falling = true


func snap_to_ground(target_ground_y: float) -> void:
	_target_y = target_ground_y - impact_depth * 0.35
	position.y = _target_y
	_falling = false
	_vel_y = 0.0


func nudge_interact() -> void:
	_wobble_amp = 0.11
	_wobble_t = 0.0
	_wobble_axis = Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)).normalized()
	if is_fire_feature:
		if is_lit:
			# Clicking a lit fire feature stokes sparks; clicking an extinguished one rekindles it!
			var fp: Vector3 = global_transform * fire_origin_local
			fire_emit_pulse.emit(fp, 10, 2, false, 0.20)
			SfxPlayer.play("fire_ignite", 0.08, 0.55)
		else:
			rekindle()
	elif prop_id == "bamboo_fountain":
		_bamboo_cycle = 5.95
		SfxPlayer.play("bamboo_klock", 0.04, 0.90)
	elif prop_id == "koi_pond" or prop_id == "stone_waterfall" or prop_id == "stone_stream" or prop_id == "koi_basin":
		SfxPlayer.play("water_drop", 0.08, 0.85)
	else:
		SfxPlayer.play("stone_pick", 0.08, 0.72)


func set_highlighted(on: bool) -> void:
	if highlight_ring != null:
		highlight_ring.visible = on


func set_night_factor(night_val: float) -> void:
	_night_factor = clampf(night_val, 0.0, 1.0)


func _create_highlight_ring() -> void:
	var torus := TorusMesh.new()
	var avg_r: float = maxf(base_rx, base_rz) * 1.12
	torus.inner_radius = maxf(0.10, avg_r - 0.03)
	torus.outer_radius = avg_r + 0.03
	torus.rings = 32
	torus.ring_segments = 12
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.98, 0.84, 0.48, 0.88)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	highlight_ring = MeshInstance3D.new()
	highlight_ring.mesh = torus
	highlight_ring.material_override = mat
	highlight_ring.position.y = 0.04
	highlight_ring.visible = false
	add_child(highlight_ring)


func _process(delta: float) -> void:
	_anim_t += delta

	# 1. Gravity drop & physical settle onto sand
	if _falling:
		_vel_y -= 15.5 * delta
		position.y += _vel_y * delta
		if position.y <= _target_y:
			position.y = _target_y
			_falling = false
			_vel_y = 0.0
			_wobble_amp = 0.08
			_wobble_t = 0.0
			_wobble_axis = Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)).normalized()
			impacted_sand.emit(self)

	# 2. Damped settle wobble (strictly preserves base_rot_y!)
	if _wobble_amp > 0.002:
		_wobble_t += delta
		var ang: float = sin(_wobble_t * 22.0) * _wobble_amp * exp(-_wobble_t * 6.5)
		rotation = Vector3(_wobble_axis.x * ang, base_rot_y, _wobble_axis.z * ang)
		if _wobble_t > 0.85:
			_wobble_amp = 0.0
			rotation = Vector3(0.0, base_rot_y, 0.0)

	if is_ghost:
		return

	# 3. Living Fire Physics (wind-bent flickering flame tongues, glowing embers, light & smoke)
	if is_fire_feature:
		var target_i: float = 1.0 if is_lit else 0.0
		_fire_intensity_cur = lerpf(_fire_intensity_cur, target_i, minf(1.0, delta * 5.0))
		var flicker: float = 0.84 + 0.16 * sin(_anim_t * 11.3) * sin(_anim_t * 6.7 + 1.4) + 0.08 * cos(_anim_t * 19.1)
		var eff_i: float = _fire_intensity_cur * flicker

		if fire_flame_node != null:
			fire_flame_node.visible = _fire_intensity_cur > 0.02
			fire_flame_node.scale = Vector3.ONE * clampf(0.45 + 0.55 * _fire_intensity_cur, 0.0, 1.2)
		for fm in fire_mats:
			fm.set_shader_parameter("wind_dir", _wind_xz)
			fm.set_shader_parameter("intensity", eff_i * 1.15)
		if fire_light != null:
			var night_boost: float = lerpf(1.0, 2.35, _night_factor)
			fire_light.light_energy = fire_strength * 2.1 * eff_i * night_boost
			fire_light.omni_range = lerpf(3.4, 6.8, _night_factor) * clampf(fire_strength, 0.6, 1.4)
		if fire_ember_bed != null and fire_ember_bed.material_override is StandardMaterial3D:
			var emat: StandardMaterial3D = fire_ember_bed.material_override as StandardMaterial3D
			emat.emission_energy_multiplier = 2.6 * eff_i

		if is_lit:
			_fire_emit_accum += delta
			var emit_rate: float = 0.14 / maxf(0.45, fire_strength)
			if _fire_emit_accum >= emit_rate:
				_fire_emit_accum = 0.0
				var fp: Vector3 = global_transform * fire_origin_local
				var emb_c: int = 2 if fire_strength >= 0.9 else 1
				var smk_c: int = 1 if (fire_strength >= 0.8 and randf() < 0.45) else 0
				fire_emit_pulse.emit(fp, emb_c, smk_c, false, 0.14 * fire_strength)

	# 4. Warm flickering stone lantern glow (when not driven as a full firepit)
	if lantern_light != null and not is_fire_feature:
		var l_flick: float = 0.88 + 0.12 * sin(_anim_t * 5.7) * sin(_anim_t * 3.1 + 1.2)
		lantern_light.light_energy = lerpf(0.65, 3.6, _night_factor) * l_flick
		lantern_light.omni_range = lerpf(3.2, 6.2, _night_factor)

	# 5. Gentle plant & bamboo breeze sway (coupled to live courtyard wind!)
	if sway_node != null:
		sway_node.rotation.z = sin(_anim_t * 1.25) * 0.032 - _wind_xz.x * 0.08
		sway_node.rotation.x = cos(_anim_t * 0.95) * 0.022 + _wind_xz.y * 0.08

	# 6. Swimming 3D Koi fish gliding peacefully around pond
	if koi_orbit_a != null:
		koi_orbit_a.rotation.y += delta * 0.52
	if koi_orbit_b != null:
		koi_orbit_b.rotation.y -= delta * 0.38

	# 7. Pulsing waterfall plunge-pool mist/foam + live physical water outflow
	if waterfall_foam != null:
		var p_sc: float = 0.92 + 0.12 * sin(_anim_t * 4.5)
		waterfall_foam.scale = Vector3(p_sc, 1.0, p_sc)
		_water_emit_accum += delta
		if _water_emit_accum >= 0.09:
			_water_emit_accum = 0.0
			var spray_p: Vector3 = global_transform * Vector3(0.0, 0.24, 0.20)
			var basin_p: Vector3 = global_transform * Vector3(0.0, 0.0, 0.88)
			water_spout_pulse.emit(spray_p, basin_p, 0.12, 2)

	# 8. Rocking Shishi-odoshi bamboo water fountain
	if bamboo_arm != null:
		_bamboo_cycle += delta
		var period: float = 7.0
		if _bamboo_cycle >= period:
			_bamboo_cycle -= period
			_bamboo_tipped = false
		if _bamboo_cycle < 5.6:
			var fill_u: float = _bamboo_cycle / 5.6
			bamboo_arm.rotation.z = lerpf(-0.26, 0.06, fill_u * fill_u)
		elif _bamboo_cycle < 6.15:
			var tip_u: float = (_bamboo_cycle - 5.6) / 0.55
			bamboo_arm.rotation.z = lerpf(0.06, 0.58, sin(tip_u * PI * 0.5))
			if tip_u > 0.35 and not _bamboo_tipped:
				var tip_spray: Vector3 = global_transform * Vector3(0.28, 0.36, 0.0)
				var tip_basin: Vector3 = global_transform * Vector3(0.66, 0.0, 0.0)
				water_spout_pulse.emit(tip_spray, tip_basin, 0.45, 7)
		else:
			var back_u: float = (_bamboo_cycle - 6.15) / 0.85
			if not _bamboo_tipped and back_u > 0.36:
				_bamboo_tipped = true
				SfxPlayer.play("bamboo_klock", 0.05, 0.42)
			bamboo_arm.rotation.z = lerpf(0.58, -0.26, minf(1.0, back_u * 2.2))
