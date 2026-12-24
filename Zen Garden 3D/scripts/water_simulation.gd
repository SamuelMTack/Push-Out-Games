class_name WaterSimulation
extends Node3D
## High-Performance Coupled 3D Shallow-Water Fluid Physics Engine for Karesansui 3D Zen Garden.
## - Virtual-pipe hydrostatic flow solver (mass-conserving, CFL-clamped, zero instability)
## - Zero-allocation dynamic water mesh builder scanning ONLY the wet bounding region
## - 30Hz throttled GPU mesh uploads while keeping 60Hz fluid physics responsive
## - Automatically conforms to ANY dynamic GardenOutline polygon

const GRID_W := SandSimulation.GRID_W
const GRID_H := SandSimulation.GRID_H
const BIT_OUTSIDE := SandSimulation.BIT_OUTSIDE

const MIN_RENDER_DEPTH := 0.004
const SEEP_THRESHOLD := 0.0028
const MAX_WATER_DEPTH := 1.15
const GRAVITY_PIPE := 18.0
const FLUX_DAMP := 0.90

var sand_sim: SandSimulation = null

var _depth := PackedFloat32Array()
var _flux_r := PackedFloat32Array()
var _flux_l := PackedFloat32Array()
var _flux_d := PackedFloat32Array()
var _flux_u := PackedFloat32Array()
var _wave := PackedFloat32Array()
var _wave_vel := PackedFloat32Array()
var _speed := PackedFloat32Array()

# Pre-allocated reusable water mesh buffers (zero per-frame heap churn!)
var _vert_map := PackedInt32Array()
var _w_verts := PackedVector3Array()
var _w_norms := PackedVector3Array()
var _w_cols := PackedColorArray()
var _w_indices := PackedInt32Array()
var _w_arrays: Array = []

var _array_mesh: ArrayMesh
var _mesh_inst: MeshInstance3D
var _water_mat: ShaderMaterial

var _has_water: bool = false
var _fluid_active: bool = false
var _mesh_dirty: bool = false
var _active_frames: int = 0
var _wet_sync_accum: float = 0.0
var _mesh_rebuild_accum: float = 0.0

# Active fluid region & wet bounding box (keeps idle CPU near 0% and skips dry quads!)
var _fx0: int = 1
var _fx1: int = GRID_W - 2
var _fz0: int = 1
var _fz1: int = GRID_H - 2
var _wet_x0: int = GRID_W - 1
var _wet_x1: int = 0
var _wet_z0: int = GRID_H - 1
var _wet_z1: int = 0


func _ready() -> void:
	var n: int = GRID_W * GRID_H
	_depth.resize(n)
	_flux_r.resize(n)
	_flux_l.resize(n)
	_flux_d.resize(n)
	_flux_u.resize(n)
	_wave.resize(n)
	_wave_vel.resize(n)
	_speed.resize(n)
	_vert_map.resize(n)
	_w_arrays.resize(Mesh.ARRAY_MAX)

	_water_mat = ShaderMaterial.new()
	_water_mat.shader = load("res://shaders/zen_water_surface.gdshader")

	_array_mesh = ArrayMesh.new()
	_mesh_inst = MeshInstance3D.new()
	_mesh_inst.name = "CustomWaterSurface"
	_mesh_inst.mesh = _array_mesh
	_mesh_inst.material_override = _water_mat
	_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh_inst.extra_cull_margin = 3.0
	add_child(_mesh_inst)


func bind_sand(sim: SandSimulation) -> void:
	sand_sim = sim


func has_water() -> bool:
	return _has_water


func on_outline_changed(old_domain: Dictionary, preserve_water: bool = true) -> void:
	if sand_sim == null:
		return
	if not preserve_water or not _has_water:
		clear_all_water()
		return

	var old_depth: PackedFloat32Array = _depth.duplicate()
	var old_min_x: float = float(old_domain.get("min_x", -5.0))
	var old_min_z: float = float(old_domain.get("min_z", -4.0))
	var old_inv_w: float = float(GRID_W - 1) / maxf(0.5, float(old_domain.get("w", 10.0)))
	var old_inv_d: float = float(GRID_H - 1) / maxf(0.5, float(old_domain.get("d", 8.0)))
	var blocked: PackedByteArray = sand_sim.get_blocked_ref()

	var found: bool = false
	_wet_x0 = GRID_W - 1
	_wet_x1 = 0
	_wet_z0 = GRID_H - 1
	_wet_z1 = 0

	var wz: float = sand_sim.bed_min_z
	var cell_dx: float = sand_sim.cell_dx
	var cell_dz: float = sand_sim.cell_dz
	for gz in range(GRID_H):
		var row: int = gz * GRID_W
		var wx: float = sand_sim.bed_min_x
		for gx in range(GRID_W):
			var idx: int = row + gx
			_flux_r[idx] = 0.0
			_flux_l[idx] = 0.0
			_flux_d[idx] = 0.0
			_flux_u[idx] = 0.0
			_wave[idx] = 0.0
			_wave_vel[idx] = 0.0
			_speed[idx] = 0.0
			if blocked[idx] != 0:
				_depth[idx] = 0.0
				wx += cell_dx
				continue
			var ogx: float = (wx - old_min_x) * old_inv_w
			var ogz: float = (wz - old_min_z) * old_inv_d
			if ogx >= 0.0 and ogx <= float(GRID_W - 1) and ogz >= 0.0 and ogz <= float(GRID_H - 1):
				var ox0: int = clampi(int(ogx), 0, GRID_W - 2)
				var oz0: int = clampi(int(ogz), 0, GRID_H - 2)
				var fx: float = ogx - float(ox0)
				var fz: float = ogz - float(oz0)
				var r0: int = oz0 * GRID_W
				var r1: int = r0 + GRID_W
				var d_val: float = lerpf(
					lerpf(old_depth[r0 + ox0], old_depth[r0 + ox0 + 1], fx),
					lerpf(old_depth[r1 + ox0], old_depth[r1 + ox0 + 1], fx),
					fz
				)
				_depth[idx] = d_val
				if d_val > MIN_RENDER_DEPTH:
					found = true
					if gx < _wet_x0: _wet_x0 = gx
					if gx > _wet_x1: _wet_x1 = gx
					if gz < _wet_z0: _wet_z0 = gz
					if gz > _wet_z1: _wet_z1 = gz
			else:
				_depth[idx] = 0.0
			wx += cell_dx
		wz += cell_dz

	_has_water = found
	if _has_water:
		_mark_fluid_region(_wet_x0 - 2, _wet_z0 - 2, _wet_x1 + 2, _wet_z1 + 2)
		sand_sim.sync_wetness_from_water(_depth, _wet_x0 - 2, _wet_z0 - 2, _wet_x1 + 2, _wet_z1 + 2)
		_rebuild_water_mesh()
	else:
		_fluid_active = false
		_mesh_dirty = false
		_array_mesh.clear_surfaces()


func clear_all_water() -> void:
	if _has_water:
		var n: int = GRID_W * GRID_H
		for i in range(n):
			_depth[i] = 0.0
			_flux_r[i] = 0.0
			_flux_l[i] = 0.0
			_flux_d[i] = 0.0
			_flux_u[i] = 0.0
			_wave[i] = 0.0
			_wave_vel[i] = 0.0
			_speed[i] = 0.0
		_array_mesh.clear_surfaces()
		if sand_sim != null:
			sand_sim.clear_all_wetness()
	_has_water = false
	_fluid_active = false
	_mesh_dirty = false
	_wet_x0 = GRID_W - 1
	_wet_x1 = 0
	_wet_z0 = GRID_H - 1
	_wet_z1 = 0


func sample_depth_world(pos: Vector3) -> float:
	if not _has_water or sand_sim == null:
		return 0.0
	var gx: int = clampi(int(round((pos.x - sand_sim.bed_min_x) * sand_sim.inv_bed_w_cells)), 0, GRID_W - 1)
	var gz: int = clampi(int(round((pos.z - sand_sim.bed_min_z) * sand_sim.inv_bed_d_cells)), 0, GRID_H - 1)
	return _depth[gz * GRID_W + gx]


func sample_surface_y_world(pos: Vector3) -> float:
	if sand_sim == null:
		return 0.0
	var sh: float = sand_sim.sample_height_world(pos)
	if not _has_water:
		return sh
	return sh + sample_depth_world(pos)


func wake_region(world_pos: Vector3, radius: float) -> void:
	if not _has_water or sand_sim == null:
		return
	var gx: int = int((world_pos.x - sand_sim.bed_min_x) * sand_sim.inv_bed_w_cells)
	var gz: int = int((world_pos.z - sand_sim.bed_min_z) * sand_sim.inv_bed_d_cells)
	var rx: int = int(ceil(radius / sand_sim.cell_dx)) + 4
	var rz: int = int(ceil(radius / sand_sim.cell_dz)) + 4
	_mark_fluid_region(gx - rx, gz - rz, gx + rx, gz + rz)


func wake_all() -> void:
	if not _has_water:
		return
	_mark_fluid_region(1, 1, GRID_W - 2, GRID_H - 2)


func _mark_fluid_region(x0: int, z0: int, x1: int, z1: int) -> void:
	var cx0: int = clampi(x0, 1, GRID_W - 2)
	var cz0: int = clampi(z0, 1, GRID_H - 2)
	var cx1: int = clampi(x1, 1, GRID_W - 2)
	var cz1: int = clampi(z1, 1, GRID_H - 2)
	if not _fluid_active:
		_fx0 = cx0
		_fz0 = cz0
		_fx1 = cx1
		_fz1 = cz1
		_mesh_rebuild_accum = 0.032
	else:
		_fx0 = mini(_fx0, cx0)
		_fz0 = mini(_fz0, cz0)
		_fx1 = maxi(_fx1, cx1)
		_fz1 = maxi(_fz1, cz1)
	_fluid_active = true
	_active_frames = 0
	_mesh_dirty = true


# =============================================================================
# 1. POURING, DRAINING, SPLASH RIPPLES & WATERFALL PHYSICS EMITTERS
# =============================================================================
func pour_water(world_pos: Vector3, amount: float, radius: float = 0.36) -> float:
	if sand_sim == null or amount <= 0.0001:
		return 0.0
	var cgx: int = int(round((world_pos.x - sand_sim.bed_min_x) * sand_sim.inv_bed_w_cells))
	var cgz: int = int(round((world_pos.z - sand_sim.bed_min_z) * sand_sim.inv_bed_d_cells))
	var cell_dx: float = sand_sim.cell_dx
	var cell_dz: float = sand_sim.cell_dz
	var rx: int = maxi(2, int(ceil(radius / cell_dx)))
	var rz: int = maxi(2, int(ceil(radius / cell_dz)))
	var x_lo: int = maxi(1, cgx - rx)
	var x_hi: int = mini(GRID_W - 2, cgx + rx)
	var z_lo: int = maxi(1, cgz - rz)
	var z_hi: int = mini(GRID_H - 2, cgz + rz)

	var blocked: PackedByteArray = sand_sim.get_blocked_ref()
	var r_sq: float = radius * radius
	var inv_r: float = 1.0 / radius
	var w_sum: float = 0.0
	var cells: Array[int] = []
	var weights: Array[float] = []

	var wz: float = sand_sim.bed_min_z + float(z_lo) * cell_dz
	var wx_start: float = sand_sim.bed_min_x + float(x_lo) * cell_dx
	for gz in range(z_lo, z_hi + 1):
		var dz: float = wz - world_pos.z
		var dz_sq: float = dz * dz
		var row_off: int = gz * GRID_W
		var wx: float = wx_start
		for gx in range(x_lo, x_hi + 1):
			var idx: int = row_off + gx
			if blocked[idx] == 0:
				var dx: float = wx - world_pos.x
				var d_sq: float = dx * dx + dz_sq
				if d_sq < r_sq:
					var u: float = 1.0 - sqrt(d_sq) * inv_r
					var wt: float = u * u
					w_sum += wt
					cells.append(idx)
					weights.append(wt)
			wx += cell_dx
		wz += cell_dz

	if w_sum <= 0.0001:
		return 0.0

	var added: float = 0.0
	var inv_w_sum: float = amount / w_sum
	for k in range(cells.size()):
		var c_idx: int = cells[k]
		var wt_k: float = weights[k]
		var new_d: float = minf(MAX_WATER_DEPTH, _depth[c_idx] + wt_k * inv_w_sum)
		added += (new_d - _depth[c_idx])
		_depth[c_idx] = new_d
		_wave_vel[c_idx] += 0.14 * sqrt(wt_k)

	if added > 0.0001:
		_has_water = true
		if x_lo < _wet_x0: _wet_x0 = x_lo
		if x_hi > _wet_x1: _wet_x1 = x_hi
		if z_lo < _wet_z0: _wet_z0 = z_lo
		if z_hi > _wet_z1: _wet_z1 = z_hi
		_mark_fluid_region(x_lo - 4, z_lo - 4, x_hi + 4, z_hi + 4)
	return added


func drain_water(world_pos: Vector3, amount: float, radius: float = 0.56) -> float:
	if not _has_water or sand_sim == null or amount <= 0.0001:
		return 0.0
	var cgx: int = int(round((world_pos.x - sand_sim.bed_min_x) * sand_sim.inv_bed_w_cells))
	var cgz: int = int(round((world_pos.z - sand_sim.bed_min_z) * sand_sim.inv_bed_d_cells))
	var cell_dx: float = sand_sim.cell_dx
	var cell_dz: float = sand_sim.cell_dz
	var rx: int = maxi(2, int(ceil(radius / cell_dx)))
	var rz: int = maxi(2, int(ceil(radius / cell_dz)))
	var x_lo: int = maxi(1, cgx - rx)
	var x_hi: int = mini(GRID_W - 2, cgx + rx)
	var z_lo: int = maxi(1, cgz - rz)
	var z_hi: int = mini(GRID_H - 2, cgz + rz)

	var r_sq: float = radius * radius
	var inv_r: float = 1.0 / radius
	var drained: float = 0.0
	var wz: float = sand_sim.bed_min_z + float(z_lo) * cell_dz
	var wx_start: float = sand_sim.bed_min_x + float(x_lo) * cell_dx
	for gz in range(z_lo, z_hi + 1):
		var dz: float = wz - world_pos.z
		var dz_sq: float = dz * dz
		var row_off: int = gz * GRID_W
		var wx: float = wx_start
		for gx in range(x_lo, x_hi + 1):
			var idx: int = row_off + gx
			var cur_d: float = _depth[idx]
			if cur_d > 0.0001:
				var dx: float = wx - world_pos.x
				var d_sq: float = dx * dx + dz_sq
				if d_sq < r_sq:
					var u: float = 1.0 - sqrt(d_sq) * inv_r
					var take: float = minf(cur_d, amount * (0.25 + 0.75 * u))
					_depth[idx] = cur_d - take
					drained += take
			wx += cell_dx
		wz += cell_dz

	if drained > 0.0001:
		_mark_fluid_region(x_lo - 4, z_lo - 4, x_hi + 4, z_hi + 4)
	return drained


func trigger_splash(world_pos: Vector3, radius: float = 0.45, strength: float = 0.35) -> bool:
	if not _has_water or sand_sim == null:
		return false
	var cgx: int = int(round((world_pos.x - sand_sim.bed_min_x) * sand_sim.inv_bed_w_cells))
	var cgz: int = int(round((world_pos.z - sand_sim.bed_min_z) * sand_sim.inv_bed_d_cells))
	var cell_dx: float = sand_sim.cell_dx
	var cell_dz: float = sand_sim.cell_dz
	var rx: int = maxi(2, int(ceil(radius / cell_dx)))
	var rz: int = maxi(2, int(ceil(radius / cell_dz)))
	var x_lo: int = maxi(1, cgx - rx)
	var x_hi: int = mini(GRID_W - 2, cgx + rx)
	var z_lo: int = maxi(1, cgz - rz)
	var z_hi: int = mini(GRID_H - 2, cgz + rz)

	var r_sq: float = radius * radius
	var inv_r: float = 1.0 / radius
	var hit_any: bool = false
	var wz: float = sand_sim.bed_min_z + float(z_lo) * cell_dz
	var wx_start: float = sand_sim.bed_min_x + float(x_lo) * cell_dx
	for gz in range(z_lo, z_hi + 1):
		var dz: float = wz - world_pos.z
		var dz_sq: float = dz * dz
		var row_off: int = gz * GRID_W
		var wx: float = wx_start
		for gx in range(x_lo, x_hi + 1):
			var idx: int = row_off + gx
			if _depth[idx] >= MIN_RENDER_DEPTH:
				var dx: float = wx - world_pos.x
				var d_sq: float = dx * dx + dz_sq
				if d_sq < r_sq:
					var u: float = 1.0 - sqrt(d_sq) * inv_r
					_wave_vel[idx] += strength * (u - 0.35) * 1.4
					_speed[idx] = minf(1.0, _speed[idx] + strength * u)
					hit_any = true
			wx += cell_dx
		wz += cell_dz

	if hit_any:
		_mark_fluid_region(x_lo - 6, z_lo - 6, x_hi + 6, z_hi + 6)
	return hit_any


func feed_basin_emitter(spout_pos: Vector3, target_surface_y: float, flow_rate: float) -> bool:
	if sand_sim == null:
		return false
	var sand_y: float = sand_sim.sample_height_world(spout_pos)
	var cur_y: float = sand_y + sample_depth_world(spout_pos)
	if sand_y < target_surface_y - 0.03 and cur_y < target_surface_y:
		var add_amt: float = minf(flow_rate, (target_surface_y - cur_y) * 1.8)
		pour_water(spout_pos, add_amt, 0.34)
		return true
	return false


# =============================================================================
# 2. SHALLOW-WATER VIRTUAL PIPE PHYSICS + WAVE PROPAGATION
# =============================================================================
func _physics_process(delta: float) -> void:
	if not _has_water or sand_sim == null:
		return

	if _fluid_active:
		var dt_c: float = minf(delta, 0.033)
		var sub_dt: float = dt_c * 0.5
		var max_change: float = _step_pipe_flow(sub_dt)
		max_change = maxf(max_change, _step_pipe_flow(sub_dt))
		_step_wave_ripples(dt_c)
		_active_frames += 1
		_mesh_dirty = true

		_wet_sync_accum += delta
		if _wet_sync_accum >= 0.14:
			_wet_sync_accum = 0.0
			sand_sim.sync_wetness_from_water(_depth, _fx0 - 2, _fz0 - 2, _fx1 + 2, _fz1 + 2)

		if max_change < 0.00018 and _active_frames > 36:
			_fluid_active = false
			sand_sim.sync_wetness_from_water(_depth, _wet_x0 - 2, _wet_z0 - 2, _wet_x1 + 2, _wet_z1 + 2)
			_rebuild_water_mesh()
			_mesh_dirty = false
			return

	if _mesh_dirty:
		_mesh_rebuild_accum += delta
		if _mesh_rebuild_accum >= 0.032:
			_mesh_rebuild_accum = 0.0
			_rebuild_water_mesh()
			_mesh_dirty = false


func _step_pipe_flow(dt: float) -> float:
	var x0: int = clampi(_fx0, 1, GRID_W - 2)
	var x1: int = clampi(_fx1, 1, GRID_W - 2)
	var z0: int = clampi(_fz0, 1, GRID_H - 2)
	var z1: int = clampi(_fz1, 1, GRID_H - 2)
	var sand_h: PackedFloat32Array = sand_sim.get_heights_ref()
	var blocked: PackedByteArray = sand_sim.get_blocked_ref()

	var expand_l: bool = false
	var expand_r: bool = false
	var expand_u: bool = false
	var expand_d: bool = false
	var g_dt: float = dt * GRAVITY_PIPE

	# Pass 1: Update virtual pipe outflows from hydrostatic head differences
	for gz in range(z0, z1 + 1):
		var row: int = gz * GRID_W
		for gx in range(x0, x1 + 1):
			var idx: int = row + gx
			var d: float = _depth[idx]
			if d <= 0.0001 or blocked[idx] != 0:
				_flux_r[idx] = 0.0
				_flux_l[idx] = 0.0
				_flux_d[idx] = 0.0
				_flux_u[idx] = 0.0
				continue

			var h_tot: float = sand_h[idx] + d
			var f_r: float = 0.0
			var f_l: float = 0.0
			var f_d: float = 0.0
			var f_u: float = 0.0

			if gx < GRID_W - 2 and blocked[idx + 1] == 0:
				f_r = maxf(0.0, _flux_r[idx] * FLUX_DAMP + g_dt * (h_tot - (sand_h[idx + 1] + _depth[idx + 1])))
			if gx > 1 and blocked[idx - 1] == 0:
				f_l = maxf(0.0, _flux_l[idx] * FLUX_DAMP + g_dt * (h_tot - (sand_h[idx - 1] + _depth[idx - 1])))
			if gz < GRID_H - 2 and blocked[idx + GRID_W] == 0:
				f_d = maxf(0.0, _flux_d[idx] * FLUX_DAMP + g_dt * (h_tot - (sand_h[idx + GRID_W] + _depth[idx + GRID_W])))
			if gz > 1 and blocked[idx - GRID_W] == 0:
				f_u = maxf(0.0, _flux_u[idx] * FLUX_DAMP + g_dt * (h_tot - (sand_h[idx - GRID_W] + _depth[idx - GRID_W])))

			var out_tot: float = (f_r + f_l + f_d + f_u) * dt
			if out_tot > d and out_tot > 0.000001:
				var sc: float = d / out_tot
				f_r *= sc
				f_l *= sc
				f_d *= sc
				f_u *= sc

			_flux_r[idx] = f_r
			_flux_l[idx] = f_l
			_flux_d[idx] = f_d
			_flux_u[idx] = f_u

	# Pass 2: Apply net volume change & update wet bounding box
	var max_dh: float = 0.0
	var any_wet: bool = false
	for gz in range(z0, z1 + 1):
		var row2: int = gz * GRID_W
		for gx in range(x0, x1 + 1):
			var idx2: int = row2 + gx
			if blocked[idx2] != 0:
				_depth[idx2] = 0.0
				continue
			var inflow: float = _flux_r[idx2 - 1] + _flux_l[idx2 + 1] + _flux_d[idx2 - GRID_W] + _flux_u[idx2 + GRID_W]
			var outflow: float = _flux_r[idx2] + _flux_l[idx2] + _flux_d[idx2] + _flux_u[idx2]
			var old_d: float = _depth[idx2]
			var new_d: float = clampf(old_d + (inflow - outflow) * dt, 0.0, MAX_WATER_DEPTH)

			if new_d > 0.0 and new_d < SEEP_THRESHOLD and sand_h[idx2] >= -0.015:
				new_d = maxf(0.0, new_d - dt * 0.012)

			_depth[idx2] = new_d
			var abs_ch: float = absf(new_d - old_d)
			if abs_ch > max_dh:
				max_dh = abs_ch

			var vel_x: float = (_flux_r[idx2 - 1] - _flux_l[idx2] + _flux_r[idx2] - _flux_l[idx2 + 1]) * 0.5
			var vel_z: float = (_flux_d[idx2 - GRID_W] - _flux_u[idx2] + _flux_d[idx2] - _flux_u[idx2 + GRID_W]) * 0.5
			var spd: float = clampf(sqrt(vel_x * vel_x + vel_z * vel_z) * 1.4, 0.0, 1.0)
			_speed[idx2] = lerpf(_speed[idx2], spd, 0.35)

			if new_d > MIN_RENDER_DEPTH:
				any_wet = true
				if gx < _wet_x0: _wet_x0 = gx
				if gx > _wet_x1: _wet_x1 = gx
				if gz < _wet_z0: _wet_z0 = gz
				if gz > _wet_z1: _wet_z1 = gz
				if gx <= x0 + 1: expand_l = true
				if gx >= x1 - 1: expand_r = true
				if gz <= z0 + 1: expand_u = true
				if gz >= z1 - 1: expand_d = true

	if expand_l: _fx0 = maxi(1, _fx0 - 2)
	if expand_r: _fx1 = mini(GRID_W - 2, _fx1 + 2)
	if expand_u: _fz0 = maxi(1, _fz0 - 2)
	if expand_d: _fz1 = mini(GRID_H - 2, _fz1 + 2)

	if not any_wet and max_dh < 0.00005:
		_recheck_has_water()
	return max_dh


func _step_wave_ripples(dt: float) -> void:
	var x0: int = clampi(_fx0, 1, GRID_W - 2)
	var x1: int = clampi(_fx1, 1, GRID_W - 2)
	var z0: int = clampi(_fz0, 1, GRID_H - 2)
	var z1: int = clampi(_fz1, 1, GRID_H - 2)
	for gz in range(z0, z1 + 1):
		var row: int = gz * GRID_W
		for gx in range(x0, x1 + 1):
			var idx: int = row + gx
			if _depth[idx] < MIN_RENDER_DEPTH:
				_wave[idx] = 0.0
				_wave_vel[idx] = 0.0
				continue
			var avg_w: float = 0.25 * (_wave[idx - 1] + _wave[idx + 1] + _wave[idx - GRID_W] + _wave[idx + GRID_W])
			var acc: float = (avg_w - _wave[idx]) * 48.0
			_wave_vel[idx] = (_wave_vel[idx] + acc * dt) * 0.91
			_wave[idx] = clampf(_wave[idx] + _wave_vel[idx] * dt, -0.025, 0.025)


func _recheck_has_water() -> void:
	_wet_x0 = GRID_W - 1
	_wet_x1 = 0
	_wet_z0 = GRID_H - 1
	_wet_z1 = 0
	var found: bool = false
	for gz in range(GRID_H):
		var row: int = gz * GRID_W
		for gx in range(GRID_W):
			if _depth[row + gx] > MIN_RENDER_DEPTH:
				found = true
				if gx < _wet_x0: _wet_x0 = gx
				if gx > _wet_x1: _wet_x1 = gx
				if gz < _wet_z0: _wet_z0 = gz
				if gz > _wet_z1: _wet_z1 = gz
	_has_water = found
	if not found:
		_array_mesh.clear_surfaces()


# =============================================================================
# 3. ZERO-ALLOCATION DYNAMIC 3D WATER MESH (SCANS ONLY WET REGION!)
# =============================================================================
func _emit_water_vertex(
	idx: int,
	cgx: int,
	cgz: int,
	ref_surf: float,
	sand_h: PackedFloat32Array,
	sand_verts: PackedVector3Array,
	blocked: PackedByteArray,
	inv_2dx: float,
	inv_2dz: float
) -> int:
	var v_id: int = _vert_map[idx]
	if v_id != -1:
		return v_id
	v_id = _w_verts.size()
	_vert_map[idx] = v_id

	var sv: Vector3 = sand_verts[idx]
	var dc: float = _depth[idx]
	var wy: float
	var alpha_edge: float
	if dc >= MIN_RENDER_DEPTH:
		wy = sand_h[idx] + dc + _wave[idx]
		alpha_edge = clampf((dc - MIN_RENDER_DEPTH) / 0.022, 0.25, 1.0)
	elif (blocked[idx] & BIT_OUTSIDE) != 0:
		wy = minf(ref_surf, 0.13)
		alpha_edge = 0.92
	else:
		wy = minf(ref_surf, sand_h[idx] - 0.008)
		alpha_edge = 0.0

	_w_verts.append(Vector3(sv.x, wy, sv.z))

	var xm: int = maxi(0, cgx - 1)
	var xp: int = mini(GRID_W - 1, cgx + 1)
	var zm: int = maxi(0, cgz - 1) * GRID_W
	var zp: int = mini(GRID_H - 1, cgz + 1) * GRID_W
	var r_cur: int = cgz * GRID_W
	var sC: float = sand_h[idx] + dc + _wave[idx]
	var iL: int = r_cur + xm
	var iR: int = r_cur + xp
	var iD: int = zm + cgx
	var iU: int = zp + cgx
	var sL: float = sC if (blocked[iL] & BIT_OUTSIDE) != 0 else (sand_h[iL] + _depth[iL] + _wave[iL])
	var sR: float = sC if (blocked[iR] & BIT_OUTSIDE) != 0 else (sand_h[iR] + _depth[iR] + _wave[iR])
	var sD: float = sC if (blocked[iD] & BIT_OUTSIDE) != 0 else (sand_h[iD] + _depth[iD] + _wave[iD])
	var sU: float = sC if (blocked[iU] & BIT_OUTSIDE) != 0 else (sand_h[iU] + _depth[iU] + _wave[iU])
	var nx_v: float = (sL - sR) * inv_2dx
	var nz_v: float = (sD - sU) * inv_2dz
	var inv_l: float = 1.0 / sqrt(nx_v * nx_v + 1.0 + nz_v * nz_v)
	_w_norms.append(Vector3(nx_v * inv_l, inv_l, nz_v * inv_l))

	var depth01: float = clampf(dc / 0.42, 0.0, 1.0)
	var wave01: float = clampf(absf(_wave[idx]) * 48.0, 0.0, 1.0)
	_w_cols.append(Color(depth01, _speed[idx], wave01, alpha_edge))
	return v_id


func _rebuild_water_mesh() -> void:
	if not _has_water or sand_sim == null or _wet_x1 < _wet_x0 or _wet_z1 < _wet_z0:
		_array_mesh.clear_surfaces()
		return

	var sand_h: PackedFloat32Array = sand_sim.get_heights_ref()
	var sand_verts: PackedVector3Array = sand_sim.get_verts_ref()
	var blocked: PackedByteArray = sand_sim.get_blocked_ref()

	var qx0: int = clampi(_wet_x0 - 1, 0, GRID_W - 2)
	var qx1: int = clampi(_wet_x1 + 1, 0, GRID_W - 2)
	var qz0: int = clampi(_wet_z0 - 1, 0, GRID_H - 2)
	var qz1: int = clampi(_wet_z1 + 1, 0, GRID_H - 2)

	# Clear only the wet slice of _vert_map instead of all 13,312 ints!
	for gz in range(qz0, qz1 + 2):
		var r_clr: int = gz * GRID_W
		for gx in range(qx0, qx1 + 2):
			_vert_map[r_clr + gx] = -1

	_w_verts.clear()
	_w_norms.clear()
	_w_cols.clear()
	_w_indices.clear()

	var inv_2dx: float = 1.0 / (2.0 * sand_sim.cell_dx)
	var inv_2dz: float = 1.0 / (2.0 * sand_sim.cell_dz)

	for gz in range(qz0, qz1 + 1):
		var row0: int = gz * GRID_W
		var row1: int = row0 + GRID_W
		for gx in range(qx0, qx1 + 1):
			var i00: int = row0 + gx
			var i10: int = i00 + 1
			var i01: int = row1 + gx
			var i11: int = i01 + 1
			var d00: float = _depth[i00]
			var d10: float = _depth[i10]
			var d01: float = _depth[i01]
			var d11: float = _depth[i11]
			if d00 < MIN_RENDER_DEPTH and d10 < MIN_RENDER_DEPTH and d01 < MIN_RENDER_DEPTH and d11 < MIN_RENDER_DEPTH:
				continue

			var wet_surf_sum: float = 0.0
			var wet_cnt: int = 0
			if d00 >= MIN_RENDER_DEPTH:
				wet_surf_sum += sand_h[i00] + d00; wet_cnt += 1
			if d10 >= MIN_RENDER_DEPTH:
				wet_surf_sum += sand_h[i10] + d10; wet_cnt += 1
			if d01 >= MIN_RENDER_DEPTH:
				wet_surf_sum += sand_h[i01] + d01; wet_cnt += 1
			if d11 >= MIN_RENDER_DEPTH:
				wet_surf_sum += sand_h[i11] + d11; wet_cnt += 1
			var ref_surf: float = wet_surf_sum / float(maxi(1, wet_cnt))

			var v0: int = _emit_water_vertex(i00, gx, gz, ref_surf, sand_h, sand_verts, blocked, inv_2dx, inv_2dz)
			var v1: int = _emit_water_vertex(i10, gx + 1, gz, ref_surf, sand_h, sand_verts, blocked, inv_2dx, inv_2dz)
			var v2: int = _emit_water_vertex(i11, gx + 1, gz + 1, ref_surf, sand_h, sand_verts, blocked, inv_2dx, inv_2dz)
			var v3: int = _emit_water_vertex(i01, gx, gz + 1, ref_surf, sand_h, sand_verts, blocked, inv_2dx, inv_2dz)

			_w_indices.append(v0)
			_w_indices.append(v1)
			_w_indices.append(v2)
			_w_indices.append(v0)
			_w_indices.append(v2)
			_w_indices.append(v3)

	_array_mesh.clear_surfaces()
	if _w_indices.is_empty():
		return
	_w_arrays[Mesh.ARRAY_VERTEX] = _w_verts
	_w_arrays[Mesh.ARRAY_NORMAL] = _w_norms
	_w_arrays[Mesh.ARRAY_COLOR] = _w_cols
	_w_arrays[Mesh.ARRAY_INDEX] = _w_indices
	_array_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _w_arrays)
	_array_mesh.surface_set_material(0, _water_mat)


# =============================================================================
# 4. SAVE / LOAD SERIALIZATION
# =============================================================================
func export_water_base64() -> String:
	if not _has_water:
		return ""
	var raw := PackedByteArray()
	var n: int = GRID_W * GRID_H
	raw.resize(n * 2)
	for i in range(n):
		var d01: float = clampf(_depth[i] / MAX_WATER_DEPTH, 0.0, 1.0)
		var d16: int = clampi(int(round(d01 * 65535.0)), 0, 65535)
		raw[i * 2] = (d16 >> 8) & 0xFF
		raw[i * 2 + 1] = d16 & 0xFF
	var comp: PackedByteArray = raw.compress(FileAccess.COMPRESSION_DEFLATE)
	return Marshalls.raw_to_base64(comp)


func import_water_base64(b64: String) -> bool:
	clear_all_water()
	if b64.is_empty():
		return false
	var comp: PackedByteArray = Marshalls.base64_to_raw(b64)
	var expected: int = GRID_W * GRID_H * 2
	var raw: PackedByteArray = comp.decompress(expected, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() != expected:
		return false
	var found: bool = false
	for gz in range(GRID_H):
		var row: int = gz * GRID_W
		for gx in range(GRID_W):
			var i: int = row + gx
			if sand_sim != null and sand_sim.is_cell_outside(i):
				_depth[i] = 0.0
				continue
			var hi: int = raw[i * 2]
			var lo: int = raw[i * 2 + 1]
			var d: float = (float((hi << 8) | lo) / 65535.0) * MAX_WATER_DEPTH
			_depth[i] = d
			if d > MIN_RENDER_DEPTH:
				found = true
				if gx < _wet_x0: _wet_x0 = gx
				if gx > _wet_x1: _wet_x1 = gx
				if gz < _wet_z0: _wet_z0 = gz
				if gz > _wet_z1: _wet_z1 = gz
	_has_water = found
	if _has_water:
		_mark_fluid_region(_wet_x0 - 2, _wet_z0 - 2, _wet_x1 + 2, _wet_z1 + 2)
		if sand_sim != null:
			sand_sim.sync_wetness_from_water(_depth, _wet_x0 - 2, _wet_z0 - 2, _wet_x1 + 2, _wet_z1 + 2)
		_rebuild_water_mesh()
	return true
