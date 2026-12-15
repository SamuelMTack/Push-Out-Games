class_name DigTerrain
extends RefCounted
## Destructible 2D cross-section earth grid with 6 geological strata, chunked ImageTexture rendering,
## dynamic bevel/crack shading, glowing mineral veins, and cellular falling-sand physics.

const WORLD_W := 768.0
const CELL_SIZE := 4.0
const GRID_W := 192
const GRID_H := 640
const WORLD_H := 2560.0
const PX_PER_METER := 14.0
const MAX_DEPTH_M := 180.0

const CHUNK_ROWS := 80
const CHUNK_COUNT := 8 # 8 * 80 = 640

const MAT_AIR := 0
const MAT_TOPSOIL := 1
const MAT_CLAY := 2
const MAT_SHALE := 3
const MAT_BASALT := 4
const MAT_CRYSTAL := 5
const MAT_MAGMA := 6
const MAT_SAND := 7
const MAT_VEIN := 8
const MAT_BEDROCK := 9

const STRATA: Array[Dictionary] = [
	{
		"name": "Sunlit Topsoil",
		"min_m": 0.0,
		"max_m": 18.0,
		"mat": MAT_TOPSOIL,
		"hardness": 1,
		"hp": 1.15,
		"color": Color("#7A5236"),
		"dark": Color("#593923"),
		"accent": Color("#52D97F"),
		"cave_bg": Color("#2E1F16"),
	},
	{
		"name": "Ochre Clay & Sandstone",
		"min_m": 18.0,
		"max_m": 42.0,
		"mat": MAT_CLAY,
		"hardness": 2,
		"hp": 3.4,
		"color": Color("#B0673B"),
		"dark": Color("#7F4324"),
		"accent": Color("#F2A852"),
		"cave_bg": Color("#382117"),
	},
	{
		"name": "Slate Shale & Limestone",
		"min_m": 42.0,
		"max_m": 72.0,
		"mat": MAT_SHALE,
		"hardness": 3,
		"hp": 8.6,
		"color": Color("#5A687D"),
		"dark": Color("#3C4657"),
		"accent": Color("#74C7E8"),
		"cave_bg": Color("#1D2330"),
	},
	{
		"name": "Basalt & Copper Cavern",
		"min_m": 72.0,
		"max_m": 106.0,
		"mat": MAT_BASALT,
		"hardness": 4,
		"hp": 21.0,
		"color": Color("#3A3D4B"),
		"dark": Color("#242632"),
		"accent": Color("#EB864B"),
		"cave_bg": Color("#161720"),
	},
	{
		"name": "Amethyst Crystal Geode",
		"min_m": 106.0,
		"max_m": 142.0,
		"mat": MAT_CRYSTAL,
		"hardness": 5,
		"hp": 48.0,
		"color": Color("#4F3970"),
		"dark": Color("#31204A"),
		"accent": Color("#BA87FF"),
		"cave_bg": Color("#1B122A"),
	},
	{
		"name": "Molten Magma Vault",
		"min_m": 142.0,
		"max_m": 183.0,
		"mat": MAT_MAGMA,
		"hardness": 6,
		"hp": 112.0,
		"color": Color("#2D2129"),
		"dark": Color("#191217"),
		"accent": Color("#FF6A57"),
		"cave_bg": Color("#241114"),
	},
]

var cell_mat: PackedByteArray = PackedByteArray()
var cell_hp: PackedFloat32Array = PackedFloat32Array()
var cell_max_hp: PackedFloat32Array = PackedFloat32Array()
var cell_var: PackedByteArray = PackedByteArray()

var chunk_images: Array[Image] = []
var chunk_textures: Array[ImageTexture] = []
var chunk_dirty: PackedByteArray = PackedByteArray()

var _active_sand: PackedInt32Array = PackedInt32Array()
var _sand_queued: PackedByteArray = PackedByteArray()
var _rng := RandomNumberGenerator.new()


static func get_stratum_index_for_depth(depth_m: float) -> int:
	for i in range(STRATA.size()):
		if depth_m < float(STRATA[i]["max_m"]):
			return i
	return STRATA.size() - 1


static func get_stratum_for_depth(depth_m: float) -> Dictionary:
	return STRATA[get_stratum_index_for_depth(depth_m)]


static func world_y_to_depth_m(world_y: float) -> float:
	return clampf(world_y / PX_PER_METER, 0.0, MAX_DEPTH_M)


static func depth_m_to_world_y(depth_m: float) -> float:
	return clampf(depth_m * PX_PER_METER, 0.0, WORLD_H - CELL_SIZE * 6.0)


func generate_world(seed_val: int) -> void:
	_rng.seed = seed_val
	var total: int = GRID_W * GRID_H
	cell_mat.resize(total)
	cell_hp.resize(total)
	cell_max_hp.resize(total)
	cell_var.resize(total)
	_sand_queued.resize(total)
	_sand_queued.fill(0)
	_active_sand.clear()

	var phase_a: float = _rng.randf_range(0.0, TAU)
	var phase_b: float = _rng.randf_range(0.0, TAU)
	var phase_c: float = _rng.randf_range(0.0, TAU)

	# Pre-generate organic sand pockets and ore vein pockets
	var sand_pockets: Array[Vector3] = [] # x, y, radius (in cells)
	for _i in range(28):
		var sx: float = _rng.randf_range(16.0, float(GRID_W - 16))
		var sy: float = _rng.randf_range(28.0, 410.0)
		var sr: float = _rng.randf_range(7.0, 15.0)
		sand_pockets.append(Vector3(sx, sy, sr))

	var vein_pockets: Array[Vector3] = []
	for _i in range(44):
		var vx: float = _rng.randf_range(14.0, float(GRID_W - 14))
		var vy: float = _rng.randf_range(20.0, float(GRID_H - 22))
		var vr: float = _rng.randf_range(4.0, 8.5)
		vein_pockets.append(Vector3(vx, vy, vr))

	for y in range(GRID_H):
		var base_depth_m: float = (float(y) * CELL_SIZE) / PX_PER_METER
		for x in range(GRID_W):
			var idx: int = y * GRID_W + x
			var h_val: int = _hash_int(x, y, seed_val)
			cell_var[idx] = h_val & 255

			if y >= GRID_H - 4:
				cell_mat[idx] = MAT_BEDROCK
				cell_hp[idx] = 999999.0
				cell_max_hp[idx] = 999999.0
				continue

			# Wavy geological strata offset
			var wave: float = (
				sin(float(x) * 0.055 + phase_a) * 2.1
				+ sin(float(x) * 0.13 + float(y) * 0.015 + phase_b) * 1.15
				+ cos(float(x) * 0.028 + phase_c) * 1.6
			)
			var eff_depth: float = maxf(0.0, base_depth_m + wave)
			var s_idx: int = get_stratum_index_for_depth(eff_depth)
			var s_info: Dictionary = STRATA[s_idx]
			var mat: int = int(s_info["mat"])
			var hp: float = float(s_info["hp"]) * (0.88 + float(h_val & 31) / 110.0)

			# Slight vertical gradient within each stratum
			hp *= 1.0 + clampf((eff_depth - float(s_info["min_m"])) / 35.0, 0.0, 0.35)

			cell_mat[idx] = mat
			cell_hp[idx] = hp
			cell_max_hp[idx] = hp

	# Stamp Loose Falling Sand pockets (cellular physics!)
	for sp in sand_pockets:
		var cx: int = int(sp.x)
		var cy: int = int(sp.y)
		var rad: float = sp.z
		var irad: int = int(ceil(rad))
		for y in range(maxi(10, cy - irad), mini(GRID_H - 8, cy + irad + 1)):
			for x in range(maxi(4, cx - irad), mini(GRID_W - 4, cx + irad + 1)):
				var dx: float = float(x - cx)
				var dy: float = float(y - cy) * 1.28
				if dx * dx + dy * dy <= rad * rad:
					var idx: int = y * GRID_W + x
					if cell_mat[idx] != MAT_BEDROCK:
						cell_mat[idx] = MAT_SAND
						cell_hp[idx] = 0.85
						cell_max_hp[idx] = 0.85

	# Stamp Glowing Mineral Ore Veins
	for vp in vein_pockets:
		var cx: int = int(vp.x)
		var cy: int = int(vp.y)
		var rad: float = vp.z
		var irad: int = int(ceil(rad))
		for y in range(maxi(12, cy - irad), mini(GRID_H - 8, cy + irad + 1)):
			for x in range(maxi(4, cx - irad), mini(GRID_W - 4, cx + irad + 1)):
				var dx: float = float(x - cx) * 0.78
				var dy: float = float(y - cy) * 1.45
				var idx: int = y * GRID_W + x
				var wobble: float = (float(cell_var[idx]) / 255.0 - 0.5) * 2.4
				if dx * dx + dy * dy <= (rad + wobble) * (rad + wobble):
					if cell_mat[idx] != MAT_BEDROCK and cell_mat[idx] != MAT_SAND:
						cell_mat[idx] = MAT_VEIN
						cell_hp[idx] = cell_max_hp[idx] * 1.25
						cell_max_hp[idx] = cell_hp[idx]

	# Carve a welcoming starter crater right under the surface hoist so digging starts immediately!
	var crater_cx: int = GRID_W / 2
	for y in range(0, 10):
		var span: int = maxi(2, 16 - y * 2)
		for x in range(crater_cx - span, crater_cx + span + 1):
			if x >= 0 and x < GRID_W:
				var dx: float = float(x - crater_cx) / float(maxi(1, span))
				var dy: float = float(y) / 9.0
				if dx * dx + dy * dy < 0.92:
					var idx: int = y * GRID_W + x
					cell_mat[idx] = MAT_AIR
					cell_hp[idx] = 0.0

	_init_chunks()
	_rebuild_all_chunks()


func _init_chunks() -> void:
	chunk_images.clear()
	chunk_textures.clear()
	chunk_dirty.resize(CHUNK_COUNT)
	chunk_dirty.fill(0)
	for _c in range(CHUNK_COUNT):
		var img := Image.create_empty(GRID_W, CHUNK_ROWS, false, Image.FORMAT_RGBA8)
		chunk_images.append(img)
		chunk_textures.append(ImageTexture.create_from_image(img))


func _rebuild_all_chunks() -> void:
	for y in range(GRID_H):
		var c: int = y / CHUNK_ROWS
		var ly: int = y % CHUNK_ROWS
		var img: Image = chunk_images[c]
		for x in range(GRID_W):
			img.set_pixel(x, ly, _compute_cell_color(x, y))
	for c in range(CHUNK_COUNT):
		chunk_textures[c].update(chunk_images[c])
		chunk_dirty[c] = 0


func flush_dirty_chunks() -> void:
	for c in range(CHUNK_COUNT):
		if chunk_dirty[c] != 0:
			chunk_textures[c].update(chunk_images[c])
			chunk_dirty[c] = 0


func _refresh_cell_visual(x: int, y: int) -> void:
	if x < 0 or x >= GRID_W or y < 0 or y >= GRID_H:
		return
	var c: int = y / CHUNK_ROWS
	var ly: int = y % CHUNK_ROWS
	chunk_images[c].set_pixel(x, ly, _compute_cell_color(x, y))
	chunk_dirty[c] = 1


func _refresh_cell_and_neighbors(x: int, y: int) -> void:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			_refresh_cell_visual(x + dx, y + dy)


func _compute_cell_color(x: int, y: int) -> Color:
	var idx: int = y * GRID_W + x
	var mat: int = cell_mat[idx]
	if mat == MAT_AIR:
		return Color(0.0, 0.0, 0.0, 0.0)

	var v_byte: int = cell_var[idx]
	var v_norm: float = float(v_byte) / 255.0
	var col: Color

	match mat:
		MAT_TOPSOIL:
			if y <= 2:
				# Lush sunlit meadow grass cap!
				col = Color("#4CC25A").lerp(Color("#76DE63"), v_norm)
			elif y == 3 and (v_byte % 3 != 0):
				col = Color("#3F9E4A").lerp(Color("#5C7A3A"), v_norm)
			else:
				col = Color("#7A5236").lerp(Color("#5E3C25"), v_norm * 0.72)
				# Subtle meadow pebbles & tiny root fibers
				if v_byte > 236:
					col = Color("#9B8674")
				elif y < 22 and v_byte < 16:
					col = Color("#997149")
		MAT_CLAY:
			var band: float = 0.5 + 0.5 * sin(float(y) * 0.34 + float(x) * 0.06)
			col = Color("#B56A3D").lerp(Color("#CE8A50"), band * 0.65).lerp(Color("#884928"), v_norm * 0.38)
			if v_byte > 242:
				col = Color("#DFB98A")
		MAT_SHALE:
			var slate_band: float = 0.5 + 0.5 * sin(float(y) * 0.42 - float(x) * 0.04)
			col = Color("#58667B").lerp(Color("#6F7E94"), slate_band * 0.52).lerp(Color("#3F4A5C"), v_norm * 0.45)
			if v_byte > 240:
				col = Color("#B7C4D4") # pale limestone fossil fleck
		MAT_BASALT:
			var hex_col: float = 0.5 + 0.5 * sin(float(x) * 0.55)
			col = Color("#393D4C").lerp(Color("#292C38"), v_norm * 0.55 + hex_col * 0.16)
			if v_byte > 243:
				col = Color("#D98245") # copper mineral fleck
		MAT_CRYSTAL:
			col = Color("#503973").lerp(Color("#352252"), v_norm * 0.58)
			if v_byte > 244:
				col = Color("#C896FF") # amethyst glint
			elif v_byte < 10:
				col = Color("#4EE8A8") # jade quartz glint
		MAT_MAGMA:
			col = Color("#2B2028").lerp(Color("#1A1318"), v_norm * 0.62)
			var crack_n: float = sin(float(x) * 0.25 + float(y) * 0.33) * cos(float(x) * 0.19 - float(y) * 0.21)
			if crack_n > 0.78 or v_byte > 248:
				col = Color("#FF7A38").lerp(Color("#FFD05A"), v_norm)
		MAT_SAND:
			col = Color("#D4A55D").lerp(Color("#B88542"), v_norm * 0.55)
			if v_byte > 228:
				col = Color("#F2D296")
		MAT_VEIN:
			var depth_m: float = world_y_to_depth_m(float(y) * CELL_SIZE)
			var s_col: Color = get_stratum_for_depth(depth_m)["color"]
			var vein_glow: Color = Color("#FFD65C") if depth_m < 80.0 else Color("#6BF2CA")
			if depth_m >= 125.0:
				vein_glow = Color("#FF9AE2")
			col = s_col.lerp(vein_glow, 0.52 + v_norm * 0.36)
		MAT_BEDROCK:
			col = Color("#1B171A").lerp(Color("#2D272B"), v_norm * 0.45)
		_:
			col = Color("#6B4C35")

	# Edge beveling against excavated air for crisp 2D cross-section relief!
	var air_up: bool = (y > 0 and cell_mat[idx - GRID_W] == MAT_AIR)
	var air_down: bool = (y + 1 < GRID_H and cell_mat[idx + GRID_W] == MAT_AIR)
	var air_left: bool = (x > 0 and cell_mat[idx - 1] == MAT_AIR)
	var air_right: bool = (x + 1 < GRID_W and cell_mat[idx + 1] == MAT_AIR)

	if air_up and y > 2:
		col = col.lightened(0.18)
	elif air_left or air_right:
		col = col.darkened(0.12)
	if air_down:
		col = col.darkened(0.24)

	# Fracture darkening as tough soil/rock takes shovel damage
	if mat != MAT_BEDROCK and cell_max_hp[idx] > 0.01:
		var ratio: float = clampf(cell_hp[idx] / cell_max_hp[idx], 0.0, 1.0)
		if ratio < 0.94:
			var dmg: float = 1.0 - ratio
			var crack_pat: float = 0.0
			if ((x * 7 + y * 13 + v_byte) & 7) == 0:
				crack_pat = 0.28 * dmg
			col = col.darkened(dmg * 0.26 + crack_pat)

	col.a = 1.0
	return col


func get_mat_hardness(mat: int, y_cell: int) -> int:
	match mat:
		MAT_TOPSOIL, MAT_SAND:
			return 1
		MAT_CLAY:
			return 2
		MAT_SHALE:
			return 3
		MAT_BASALT:
			return 4
		MAT_CRYSTAL:
			return 5
		MAT_MAGMA:
			return 6
		MAT_VEIN:
			var s_info: Dictionary = get_stratum_for_depth(world_y_to_depth_m(float(y_cell) * CELL_SIZE))
			return int(s_info["hardness"])
		MAT_BEDROCK:
			return 99
		_:
			return 1


func get_mat_particle_color(mat: int) -> Color:
	match mat:
		MAT_TOPSOIL:
			return Color("#8A5D3E")
		MAT_CLAY:
			return Color("#C27645")
		MAT_SHALE:
			return Color("#6B7B93")
		MAT_BASALT:
			return Color("#494E61")
		MAT_CRYSTAL:
			return Color("#7E5CB3")
		MAT_MAGMA:
			return Color("#FF7940")
		MAT_SAND:
			return Color("#DFB468")
		MAT_VEIN:
			return Color("#FFD863")
		_:
			return Color("#8B6345")


## Carves a circular scoop into the terrain grid. Returns summary dictionary for physics, VFX & SFX.
func carve_circle(world_pos: Vector2, radius_px: float, dig_power: float, shovel_pen: int, instant_clear: bool = false) -> Dictionary:
	var cx: int = int(floor(world_pos.x / CELL_SIZE))
	var cy: int = int(floor(world_pos.y / CELL_SIZE))
	var r_cells: float = radius_px / CELL_SIZE
	var ir: int = int(ceil(r_cells)) + 1

	var x0: int = maxi(0, cx - ir)
	var x1: int = mini(GRID_W - 1, cx + ir)
	var y0: int = maxi(0, cy - ir)
	var y1: int = mini(GRID_H - 1, cy + ir)

	var cells_dug: int = 0
	var cells_damaged: int = 0
	var vein_dug: int = 0
	var hard_clink: bool = false
	var req_hardness: int = 1
	var dominant_mat: int = MAT_TOPSOIL
	var any_rock: bool = false

	for y in range(y0, y1 + 1):
		var wy: float = (float(y) + 0.5) * CELL_SIZE
		var dy: float = wy - world_pos.y
		for x in range(x0, x1 + 1):
			var idx: int = y * GRID_W + x
			var mat: int = cell_mat[idx]
			if mat == MAT_AIR or mat == MAT_BEDROCK:
				continue
			var wx: float = (float(x) + 0.5) * CELL_SIZE
			var dx: float = wx - world_pos.x
			var dist: float = sqrt(dx * dx + dy * dy)
			if dist > radius_px:
				continue

			var hardness: int = get_mat_hardness(mat, y)
			if hardness >= 3:
				any_rock = true
			var eff: float = 1.0
			if not instant_clear and hardness > shovel_pen:
				var deficit: int = hardness - shovel_pen
				eff = 0.22 if deficit == 1 else 0.08
				hard_clink = true
				req_hardness = maxi(req_hardness, hardness)

			var falloff: float = clampf(1.15 - (dist / maxf(1.0, radius_px)) * 0.65, 0.35, 1.15)
			var dmg: float = (9999.0 if instant_clear else dig_power * eff * falloff)

			cell_hp[idx] -= dmg
			cells_damaged += 1
			dominant_mat = mat

			if cell_hp[idx] <= 0.0:
				cell_hp[idx] = 0.0
				if mat == MAT_VEIN:
					vein_dug += 1
				cell_mat[idx] = MAT_AIR
				cells_dug += 1
				_wake_sand_neighbors(x, y)

	# Refresh visuals inside dirty bounds (+1 border for bevel shading)
	if cells_damaged > 0 or cells_dug > 0:
		var rx0: int = maxi(0, x0 - 1)
		var rx1: int = mini(GRID_W - 1, x1 + 1)
		var ry0: int = maxi(0, y0 - 1)
		var ry1: int = mini(GRID_H - 1, y1 + 1)
		for y in range(ry0, ry1 + 1):
			var c: int = y / CHUNK_ROWS
			var ly: int = y % CHUNK_ROWS
			var img: Image = chunk_images[c]
			for x in range(rx0, rx1 + 1):
				img.set_pixel(x, ly, _compute_cell_color(x, y))
			chunk_dirty[c] = 1

	return {
		"cells_dug": cells_dug,
		"cells_damaged": cells_damaged,
		"vein_dug": vein_dug,
		"hard_clink": hard_clink,
		"req_hardness": req_hardness,
		"dominant_mat": dominant_mat,
		"any_rock": any_rock,
		"color": get_mat_particle_color(dominant_mat),
	}


# ===========================================================================
# Falling Loose Sand Cellular Physics
# ===========================================================================

func _enqueue_sand(x: int, y: int) -> void:
	if x < 0 or x >= GRID_W or y < 0 or y >= GRID_H - 5:
		return
	var idx: int = y * GRID_W + x
	if cell_mat[idx] != MAT_SAND or _sand_queued[idx] != 0:
		return
	_sand_queued[idx] = 1
	_active_sand.append(idx)


func _wake_sand_neighbors(x: int, y: int) -> void:
	_enqueue_sand(x, y - 1)
	_enqueue_sand(x - 1, y - 1)
	_enqueue_sand(x + 1, y - 1)
	_enqueue_sand(x - 1, y)
	_enqueue_sand(x + 1, y)


func step_sand(max_grains: int = 220) -> int:
	if _active_sand.is_empty():
		return 0
	var moved: int = 0
	var next_active: PackedInt32Array = PackedInt32Array()
	var processed: int = 0
	var total_queued: int = _active_sand.size()

	# Process bottom-most grains first by iterating from the end / checking budget
	for i in range(total_queued):
		var idx: int = _active_sand[i]
		if processed >= max_grains:
			next_active.append(idx)
			continue
		processed += 1
		_sand_queued[idx] = 0
		if cell_mat[idx] != MAT_SAND:
			continue
		var x: int = idx % GRID_W
		var y: int = idx / GRID_W
		if y + 1 >= GRID_H - 4:
			continue

		var dst_x: int = -1
		var dst_y: int = y + 1
		var down_idx: int = dst_y * GRID_W + x
		if cell_mat[down_idx] == MAT_AIR:
			dst_x = x
		else:
			var left_first: bool = ((idx + processed) & 1) == 0
			var d1: int = -1 if left_first else 1
			var d2: int = -d1
			if x + d1 >= 0 and x + d1 < GRID_W and cell_mat[dst_y * GRID_W + (x + d1)] == MAT_AIR:
				dst_x = x + d1
			elif x + d2 >= 0 and x + d2 < GRID_W and cell_mat[dst_y * GRID_W + (x + d2)] == MAT_AIR:
				dst_x = x + d2

		if dst_x != -1:
			var dst_idx: int = dst_y * GRID_W + dst_x
			cell_mat[dst_idx] = MAT_SAND
			cell_hp[dst_idx] = cell_hp[idx]
			cell_max_hp[dst_idx] = cell_max_hp[idx]
			cell_var[dst_idx] = cell_var[idx]

			cell_mat[idx] = MAT_AIR
			cell_hp[idx] = 0.0
			moved += 1

			_refresh_cell_and_neighbors(x, y)
			_refresh_cell_and_neighbors(dst_x, dst_y)

			# Wake the moved grain and any sand sitting above its old spot!
			if _sand_queued[dst_idx] == 0:
				_sand_queued[dst_idx] = 1
				next_active.append(dst_idx)
			for wx in range(x - 1, x + 2):
				var wy: int = y - 1
				if wx >= 0 and wx < GRID_W and wy >= 0:
					var widx: int = wy * GRID_W + wx
					if cell_mat[widx] == MAT_SAND and _sand_queued[widx] == 0:
						_sand_queued[widx] = 1
						next_active.append(widx)

	_active_sand = next_active
	return moved


# ===========================================================================
# Physics Collision & Burial Queries
# ===========================================================================

func is_solid_cell(x: int, y: int) -> bool:
	if y < 0:
		return false
	if x < 0 or x >= GRID_W or y >= GRID_H:
		return true
	return cell_mat[y * GRID_W + x] != MAT_AIR


func is_solid_world(pos: Vector2) -> bool:
	if pos.y < 0.0:
		return pos.x < 0.0 or pos.x >= WORLD_W
	var gx: int = int(floor(pos.x / CELL_SIZE))
	var gy: int = int(floor(pos.y / CELL_SIZE))
	return is_solid_cell(gx, gy)


func get_mat_world(pos: Vector2) -> int:
	if pos.y < 0.0 or pos.x < 0.0 or pos.x >= WORLD_W:
		return MAT_AIR
	var gx: int = clampi(int(floor(pos.x / CELL_SIZE)), 0, GRID_W - 1)
	var gy: int = clampi(int(floor(pos.y / CELL_SIZE)), 0, GRID_H - 1)
	return cell_mat[gy * GRID_W + gx]


func estimate_normal_world(pos: Vector2) -> Vector2:
	var gx: int = int(floor(pos.x / CELL_SIZE))
	var gy: int = int(floor(pos.y / CELL_SIZE))
	var nx: float = 0.0
	var ny: float = 0.0
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if dx == 0 and dy == 0:
				continue
			if is_solid_cell(gx + dx, gy + dy):
				nx -= float(dx)
				ny -= float(dy)
	var n := Vector2(nx, ny)
	if n.length_squared() < 0.001:
		return Vector2.UP
	return n.normalized()


func compute_circle_burial_ratio(pos: Vector2, radius_px: float) -> float:
	var cx: int = int(floor(pos.x / CELL_SIZE))
	var cy: int = int(floor(pos.y / CELL_SIZE))
	var ir: int = maxi(1, int(ceil(radius_px / CELL_SIZE)))
	var total: int = 0
	var solid: int = 0
	var r2: float = radius_px * radius_px
	for y in range(cy - ir, cy + ir + 1):
		var wy: float = (float(y) + 0.5) * CELL_SIZE
		var dy: float = wy - pos.y
		for x in range(cx - ir, cx + ir + 1):
			var wx: float = (float(x) + 0.5) * CELL_SIZE
			var dx: float = wx - pos.x
			if dx * dx + dy * dy <= r2:
				total += 1
				if is_solid_cell(x, y):
					solid += 1
	if total <= 0:
		return 0.0
	return float(solid) / float(total)


func compute_bottom_support(pos: Vector2, radius_px: float) -> float:
	var samples: int = 9
	var hits: int = 0
	for i in range(samples):
		var t: float = float(i) / float(samples - 1)
		var ang: float = lerpf(PI * 0.20, PI * 0.80, t)
		var probe := pos + Vector2(cos(ang), sin(ang)) * (radius_px + 3.0)
		if is_solid_world(probe):
			hits += 1
	return float(hits) / float(samples)


## Finds the nearest open-air point along a segment from `from_pos` to `to_pos`.
## Keeps the physics shovel grounded in excavated tunnels and pushing against dirt walls!
func trace_shovel_stop(from_pos: Vector2, to_pos: Vector2, blade_pad: float = 5.0) -> Dictionary:
	var delta: Vector2 = to_pos - from_pos
	var dist: float = delta.length()
	if dist < 0.5:
		return {"pos": to_pos, "hit": is_solid_world(to_pos), "hit_pos": to_pos}
	var steps: int = clampi(int(ceil(dist / 3.5)), 1, 90)
	var prev: Vector2 = from_pos
	for s in range(1, steps + 1):
		var p: Vector2 = from_pos.lerp(to_pos, float(s) / float(steps))
		if is_solid_world(p):
			var dir: Vector2 = delta / dist
			var stop_p: Vector2 = prev.lerp(p, 0.35) - dir * minf(blade_pad, dist * 0.25)
			return {"pos": stop_p, "hit": true, "hit_pos": p}
		prev = p
	return {"pos": to_pos, "hit": false, "hit_pos": to_pos}


func _hash_int(x: int, y: int, seed_val: int) -> int:
	var h: int = (x * 374761393 + y * 668265263 + seed_val * 1442695041) & 0x7FFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF
	return h ^ (h >> 16)

