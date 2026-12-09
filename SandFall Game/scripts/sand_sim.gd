class_name SandSim
extends RefCounted
## High-performance Falling-Sand Cellular Automata + Hybrid Ballistic Physics Engine.
## Uses flat PackedByteArrays, 16x16 dirty chunk wake/sleep, incremental RGBA8 albedo
## and emissive glow buffers, temperature tracking, Wireworld-style metal/water
## electric conduction, 6-pattern Fireworks, explosive flying debris, and FastLZ snapshots.

enum GravityMode {
	NORMAL = 0,
	LOW_G = 1,
	ZERO_G = 2,
	REVERSE = 3,
}

enum BrushShape {
	CIRCLE = 0,
	SQUARE = 1,
	SPRAY = 2,
}

const CHUNK_SHIFT := 4
const CHUNK_SIZE := 16
const MAX_UNDO_STATES := 8

# Vibrant 16-color palette for firework sparks & blossoms
const SPARK_PALETTE: Array[Color] = [
	Color("#FFE066"), # 0 Warm Gold
	Color("#FF5CA8"), # 1 Neon Rose
	Color("#3CE8FF"), # 2 Electric Cyan
	Color("#5EFB6E"), # 3 Vivid Emerald
	Color("#B178FF"), # 4 Astral Violet
	Color("#FF7838"), # 5 Solar Orange
	Color("#FF3B5C"), # 6 Ruby Red
	Color("#FFFFFF"), # 7 Diamond White
	Color("#FFD1DC"), # 8 Sakura Pink (blossom)
	Color("#FDE047"), # 9 Sunburst Yellow
	Color("#38BDF8"), # 10 Sky Blue
	Color("#C084FC"), # 11 Orchid Purple
	Color("#34D399"), # 12 Mint Jade
	Color("#FB7185"), # 13 Coral Bloom
	Color("#FDBA74"), # 14 Peach Glow
	Color("#93C5FD"), # 15 Ice Spark
]

var width: int = 256
var height: int = 144
var cell_count: int = 0
var chunks_w: int = 16
var chunks_h: int = 9
var chunk_count: int = 144

# Core per-cell arrays
var grid: PackedByteArray = PackedByteArray()
var life: PackedByteArray = PackedByteArray()
var aux: PackedByteArray = PackedByteArray()
var temp: PackedByteArray = PackedByteArray()
var stamp: PackedByteArray = PackedByteArray()

# Incrementally updated GPU image backing arrays (zero full-grid render pass!)
var albedo_bytes: PackedByteArray = PackedByteArray()
var glow_bytes: PackedByteArray = PackedByteArray()
var heat_bytes: PackedByteArray = PackedByteArray()

# Dirty chunk wake/sleep buffers
var _chunk_active: PackedByteArray = PackedByteArray()
var _chunk_next: PackedByteArray = PackedByteArray()
var active_chunk_count: int = 0

# Simulation settings & runtime state
var gravity_mode: int = GravityMode.NORMAL
var wind_strength: float = 0.0 # -1.0 (left) .. 0.0 (calm) .. +1.0 (right)
var ceiling_solid: bool = true
var side_wrap: bool = false
var step_index: int = 0
var _tick_stamp: int = 1
var _sand_hue_phase: float = 0.0
var _rng := RandomNumberGenerator.new()

# Physics limits
var max_free_pixels: int = 560
var max_fx_sparks: int = 950
var max_active_rockets: int = 36

# Hybrid sub-pixel ballistic entities
var rockets: Array[Dictionary] = []
var meteors: Array[Dictionary] = []
var free_pixels: Array[Dictionary] = []
var fx_sparks: Array[Dictionary] = []
var bolts: Array[Dictionary] = []
var shockwaves: Array[Dictionary] = []

# Per-step camera shake impulse & events polled by host
var pending_shake: float = 0.0
var pending_reactions: Array[String] = []
var pending_sfx: Array[Dictionary] = []
var _reaction_seen_tick: Dictionary = {}

# Live stats & challenge telemetry
var total_particles: int = 0
var count_flora: int = 0
var count_oil: int = 0
var count_water: int = 0
var stat_glass_forged: int = 0
var stat_obsidian_forged: int = 0
var stat_fireworks_burst: int = 0
var stat_rain_condensed: int = 0
var stat_explosions: int = 0
var _stats_countdown: int = 0

# Undo ring buffer
var _undo_stack: Array[Dictionary] = []
var current_preset_id: String = "blank"
var pixels_dirty: bool = true


func _init(w: int = 256, h: int = 144) -> void:
	Elements.ensure_init()
	Reactions.ensure_init()
	_rng.randomize()
	resize_grid(w, h)


func resize_grid(w: int, h: int) -> void:
	width = maxi(64, (w / CHUNK_SIZE) * CHUNK_SIZE)
	height = maxi(48, (h / CHUNK_SIZE) * CHUNK_SIZE)
	cell_count = width * height
	chunks_w = width >> CHUNK_SHIFT
	chunks_h = height >> CHUNK_SHIFT
	chunk_count = chunks_w * chunks_h

	grid.resize(cell_count)
	life.resize(cell_count)
	aux.resize(cell_count)
	temp.resize(cell_count)
	stamp.resize(cell_count)
	albedo_bytes.resize(cell_count * 4)
	glow_bytes.resize(cell_count * 4)
	heat_bytes.resize(cell_count)
	_chunk_active.resize(chunk_count)
	_chunk_next.resize(chunk_count)
	clear(false)


func clear(push_undo_state: bool = false) -> void:
	if push_undo_state:
		push_undo()
	grid.fill(Elements.Id.EMPTY)
	life.fill(0)
	aux.fill(0)
	temp.fill(Elements.AMBIENT_TEMP)
	stamp.fill(0)
	albedo_bytes.fill(0)
	glow_bytes.fill(0)
	heat_bytes.fill(Elements.AMBIENT_TEMP)
	_chunk_active.fill(0)
	_chunk_next.fill(0)
	rockets.clear()
	meteors.clear()
	free_pixels.clear()
	fx_sparks.clear()
	bolts.clear()
	shockwaves.clear()
	pending_shake = 0.0
	active_chunk_count = 0
	total_particles = 0
	count_flora = 0
	count_oil = 0
	count_water = 0
	pixels_dirty = true


func reset_challenge_stats() -> void:
	stat_glass_forged = 0
	stat_obsidian_forged = 0
	stat_fireworks_burst = 0
	stat_rain_condensed = 0
	stat_explosions = 0
	recount_stats()


func push_undo() -> void:
	var snap: Dictionary = {
		"w": width,
		"h": height,
		"grid": grid.compress(FileAccess.COMPRESSION_FASTLZ),
		"life": life.compress(FileAccess.COMPRESSION_FASTLZ),
		"aux": aux.compress(FileAccess.COMPRESSION_FASTLZ),
		"temp": temp.compress(FileAccess.COMPRESSION_FASTLZ),
	}
	_undo_stack.append(snap)
	if _undo_stack.size() > MAX_UNDO_STATES:
		_undo_stack.remove_at(0)


func can_undo() -> bool:
	return not _undo_stack.is_empty()


func pop_undo() -> bool:
	if _undo_stack.is_empty():
		return false
	var snap: Dictionary = _undo_stack.pop_back()
	if int(snap.get("w", 0)) != width or int(snap.get("h", 0)) != height:
		return false
	var g_raw: PackedByteArray = (snap["grid"] as PackedByteArray).decompress(cell_count, FileAccess.COMPRESSION_FASTLZ)
	var l_raw: PackedByteArray = (snap["life"] as PackedByteArray).decompress(cell_count, FileAccess.COMPRESSION_FASTLZ)
	var a_raw: PackedByteArray = (snap["aux"] as PackedByteArray).decompress(cell_count, FileAccess.COMPRESSION_FASTLZ)
	var t_raw: PackedByteArray = (snap["temp"] as PackedByteArray).decompress(cell_count, FileAccess.COMPRESSION_FASTLZ)
	if g_raw.size() != cell_count:
		return false
	grid = g_raw
	life = l_raw
	aux = a_raw
	temp = t_raw
	stamp.fill(0)
	rockets.clear()
	meteors.clear()
	free_pixels.clear()
	rebuild_all_visuals()
	wake_all()
	recount_stats()
	return true


func export_snapshot() -> Dictionary:
	return {
		"version": 1,
		"w": width,
		"h": height,
		"preset": current_preset_id,
		"particles": total_particles,
		"grid": grid.compress(FileAccess.COMPRESSION_FASTLZ),
		"life": life.compress(FileAccess.COMPRESSION_FASTLZ),
		"aux": aux.compress(FileAccess.COMPRESSION_FASTLZ),
		"temp": temp.compress(FileAccess.COMPRESSION_FASTLZ),
	}


func import_snapshot(snap: Dictionary, save_undo: bool = true) -> bool:
	var sw: int = int(snap.get("w", 0))
	var sh: int = int(snap.get("h", 0))
	if sw <= 0 or sh <= 0:
		return false
	if save_undo:
		push_undo()
	if sw != width or sh != height:
		resize_grid(sw, sh)
	var expected: int = sw * sh
	var g_raw: PackedByteArray = (snap["grid"] as PackedByteArray).decompress(expected, FileAccess.COMPRESSION_FASTLZ)
	var l_raw: PackedByteArray = (snap["life"] as PackedByteArray).decompress(expected, FileAccess.COMPRESSION_FASTLZ)
	var a_raw: PackedByteArray = (snap["aux"] as PackedByteArray).decompress(expected, FileAccess.COMPRESSION_FASTLZ)
	var t_raw: PackedByteArray = (snap["temp"] as PackedByteArray).decompress(expected, FileAccess.COMPRESSION_FASTLZ)
	if g_raw.size() != expected or l_raw.size() != expected or a_raw.size() != expected or t_raw.size() != expected:
		return false
	grid = g_raw
	life = l_raw
	aux = a_raw
	temp = t_raw
	stamp.fill(0)
	rockets.clear()
	meteors.clear()
	free_pixels.clear()
	fx_sparks.clear()
	bolts.clear()
	shockwaves.clear()
	current_preset_id = String(snap.get("preset", "custom"))
	rebuild_all_visuals()
	wake_all()
	recount_stats()
	return true


func build_thumbnail_image() -> Image:
	var img: Image = Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, albedo_bytes)
	# Composite onto dark obsidian background for crisp thumbnail visibility
	var out: Image = Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	out.fill(Color("#090D18"))
	out.blend_rect(img, Rect2i(0, 0, width, height), Vector2i.ZERO)
	out.resize(128, 72, Image.INTERPOLATE_NEAREST)
	return out


func wake_all() -> void:
	_chunk_active.fill(1)
	_chunk_next.fill(1)


func is_chunk_active(cx: int, cy: int) -> bool:
	if cx < 0 or cy < 0 or cx >= chunks_w or cy >= chunks_h:
		return false
	return _chunk_active[cy * chunks_w + cx] != 0


func _wake(x: int, y: int) -> void:
	var cx: int = x >> CHUNK_SHIFT
	var cy: int = y >> CHUNK_SHIFT
	var ci: int = cy * chunks_w + cx
	_chunk_next[ci] = 1
	var lx: int = x & 15
	var ly: int = y & 15
	if lx == 0 and cx > 0:
		_chunk_next[ci - 1] = 1
	elif lx == 15 and cx < chunks_w - 1:
		_chunk_next[ci + 1] = 1
	if ly == 0 and cy > 0:
		_chunk_next[ci - chunks_w] = 1
	elif ly == 15 and cy < chunks_h - 1:
		_chunk_next[ci + chunks_w] = 1


func _wake_rect(x0: int, y0: int, x1: int, y1: int) -> void:
	var cx0: int = clampi((x0 - 1) >> CHUNK_SHIFT, 0, chunks_w - 1)
	var cy0: int = clampi((y0 - 1) >> CHUNK_SHIFT, 0, chunks_h - 1)
	var cx1: int = clampi((x1 + 1) >> CHUNK_SHIFT, 0, chunks_w - 1)
	var cy1: int = clampi((y1 + 1) >> CHUNK_SHIFT, 0, chunks_h - 1)
	for cy in range(cy0, cy1 + 1):
		var row: int = cy * chunks_w
		for cx in range(cx0, cx1 + 1):
			_chunk_next[row + cx] = 1


func _trigger_reaction(rid: String) -> void:
	var last_tick: int = int(_reaction_seen_tick.get(rid, -9999))
	if step_index - last_tick < 20:
		return
	_reaction_seen_tick[rid] = step_index
	pending_reactions.append(rid)


func _emit_sfx(kind: String, intensity: float = 1.0) -> void:
	if pending_sfx.size() < 12:
		pending_sfx.append({"kind": kind, "intensity": intensity})


func get_cell_id(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= width or y >= height:
		return Elements.Id.EMPTY
	return grid[y * width + x]


func get_cell_temp(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= width or y >= height:
		return Elements.AMBIENT_TEMP
	return temp[y * width + x]


func get_cell_aux(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= width or y >= height:
		return 0
	return aux[y * width + x]


func _wrap_x(x: int) -> int:
	if side_wrap:
		if x < 0:
			return width - 1
		if x >= width:
			return 0
	return x


func set_cell(x: int, y: int, eid: int, custom_aux: int = -1, custom_life: int = -1) -> void:
	if x < 0 or y < 0 or x >= width or y >= height:
		return
	var idx: int = y * width + x
	var prev: int = grid[idx]
	if prev == Elements.Id.EMPTY and eid != Elements.Id.EMPTY:
		total_particles += 1
	elif prev != Elements.Id.EMPTY and eid == Elements.Id.EMPTY:
		total_particles = maxi(0, total_particles - 1)

	grid[idx] = eid
	temp[idx] = Elements.base_temps[eid]

	if eid == Elements.Id.EMPTY:
		life[idx] = 0
		aux[idx] = 0
		var b0: int = idx * 4
		albedo_bytes[b0] = 0
		albedo_bytes[b0 + 1] = 0
		albedo_bytes[b0 + 2] = 0
		albedo_bytes[b0 + 3] = 0
		glow_bytes[b0] = 0
		glow_bytes[b0 + 1] = 0
		glow_bytes[b0 + 2] = 0
		glow_bytes[b0 + 3] = 0
		_wake(x, y)
		pixels_dirty = true
		return

	var a_val: int = custom_aux
	var l_val: int = custom_life
	match eid:
		Elements.Id.SAND:
			if a_val < 0:
				var band: int = int(sin(_sand_hue_phase) * 28.0)
				a_val = clampi(128 + band + _rng.randi_range(-26, 26), 0, 255)
			if l_val < 0:
				l_val = 0
		Elements.Id.SOIL:
			if a_val < 0:
				a_val = _rng.randi_range(0, 95) # < 128 = dry, >= 128 = damp
			if l_val < 0:
				l_val = 0
		Elements.Id.CLONER:
			if a_val < 0:
				a_val = 0 # unassigned
			if l_val < 0:
				l_val = 0
		Elements.Id.METAL:
			if a_val < 0:
				a_val = 0 # electric state (0 = neutral)
			if l_val < 0:
				l_val = ((x * 5 + y * 13) & 31)
		Elements.Id.WATER:
			if a_val < 0:
				a_val = 0 # electric charge state
			if l_val < 0:
				l_val = _rng.randi_range(0, 63) # bit 7 = salty brine
		Elements.Id.PLANT:
			if a_val < 0:
				a_val = _rng.randi_range(0, 127)
			if l_val < 0:
				l_val = _rng.randi_range(12, 30) # hydration / growth charge
		Elements.Id.SEED:
			if a_val < 0:
				a_val = _rng.randi_range(0, 15)
			if l_val < 0:
				l_val = _rng.randi_range(38, 86) # sprout tree energy
		Elements.Id.BLOSSOM:
			if a_val < 0:
				var choices: Array[int] = [1, 8, 9, 11, 13, 14]
				a_val = choices[_rng.randi_range(0, choices.size() - 1)]
			if l_val < 0:
				l_val = 255
		Elements.Id.FUSE:
			if a_val < 0:
				a_val = 0 # 0 = dormant, 1 = burning
			if l_val < 0:
				l_val = 0
		Elements.Id.MORTAR:
			if a_val < 0:
				a_val = _rng.randi_range(0, 7) # rocket hue
			if l_val < 0:
				l_val = 0
		Elements.Id.FIRE:
			if a_val < 0:
				a_val = _rng.randi_range(0, 255)
			if l_val < 0:
				l_val = _rng.randi_range(26, 62)
		Elements.Id.EMBER:
			if a_val < 0:
				a_val = _rng.randi_range(0, 255)
			if l_val < 0:
				l_val = _rng.randi_range(50, 135)
		Elements.Id.SMOKE:
			if a_val < 0:
				a_val = _rng.randi_range(0, 255)
			if l_val < 0:
				l_val = _rng.randi_range(95, 195)
		Elements.Id.STEAM:
			if a_val < 0:
				a_val = _rng.randi_range(0, 255)
			if l_val < 0:
				l_val = _rng.randi_range(140, 240)
		Elements.Id.GAS:
			if a_val < 0:
				a_val = _rng.randi_range(0, 255)
			if l_val < 0:
				l_val = 250
		Elements.Id.SPARK:
			if a_val < 0:
				a_val = 0
			if l_val < 0:
				l_val = _rng.randi_range(18, 52)
		Elements.Id.CRYO:
			if a_val < 0:
				a_val = _rng.randi_range(0, 255)
			if l_val < 0:
				l_val = _rng.randi_range(160, 250)
		_:
			if a_val < 0:
				a_val = _rng.randi_range(0, 255)
			if l_val < 0:
				l_val = 0

	aux[idx] = a_val
	life[idx] = l_val
	_paint_pixel_bytes(idx, x, y, eid, a_val, l_val)
	_wake(x, y)
	pixels_dirty = true


func _paint_pixel_bytes(idx: int, x: int, y: int, eid: int, a_val: int, l_val: int) -> void:
	var b0: int = idx * 4
	var r: int = 0
	var g: int = 0
	var b: int = 0
	var a: int = 255
	var gr: int = 0
	var gg: int = 0
	var gb: int = 0
	var ga: int = 0

	match eid:
		Elements.Id.EMPTY:
			a = 0
		Elements.Id.SAND:
			var d: int = (a_val - 128) >> 2
			r = clampi(235 + d, 192, 255)
			g = clampi(193 + (d * 3) / 4, 150, 232)
			b = clampi(102 + (d >> 1), 68, 146)
		Elements.Id.SOIL:
			if a_val >= 128: # damp fertile soil
				var d: int = (a_val & 31) - 16
				r = clampi(76 + (d >> 1), 48, 102)
				g = clampi(52 + (d >> 1), 32, 74)
				b = clampi(34 + (d >> 2), 20, 52)
			else:
				var d: int = (a_val & 31) - 16
				r = clampi(126 + d, 92, 156)
				g = clampi(88 + (d * 3) / 4, 62, 114)
				b = clampi(54 + (d >> 1), 36, 76)
		Elements.Id.SALT:
			var d: int = (a_val & 31) - 10
			r = clampi(232 + d, 208, 255)
			g = clampi(239 + d, 218, 255)
			b = clampi(248 + (d >> 1), 230, 255)
		Elements.Id.SNOW:
			var d: int = (a_val & 23) - 8
			r = clampi(218 + d, 196, 250)
			g = clampi(238 + d, 218, 255)
			b = 255
			gr = 24; gg = 46; gb = 72; ga = 24
		Elements.Id.ASH:
			var d: int = (a_val & 31) - 16
			r = clampi(104 + d, 72, 138)
			g = clampi(107 + d, 74, 140)
			b = clampi(114 + d, 80, 148)
		Elements.Id.GUNPOWDER:
			var d: int = (a_val & 31) - 16
			r = clampi(58 + d, 34, 88)
			g = clampi(61 + d, 36, 90)
			b = clampi(68 + d, 42, 98)
		Elements.Id.SEED:
			var d: int = (a_val & 7) * 4 - 14
			r = clampi(182 + d, 140, 216)
			g = clampi(216 + d, 175, 245)
			b = clampi(88 + (d >> 1), 62, 122)
		Elements.Id.WATER:
			if a_val >= 5: # electrified water!
				r = 165; g = 246; b = 255; a = 240
				gr = 100; gg = 235; gb = 255; ga = 240
			elif (l_val & 128) != 0: # sparkling salty brine
				var sh: int = ((l_val + x + step_index) & 15) - 6
				r = clampi(66 + sh, 40, 120)
				g = clampi(186 + sh, 152, 224)
				b = clampi(246 + (sh >> 1), 220, 255)
				a = 222
				gr = 12; gg = 42; gb = 76; ga = 36
			else:
				var sh: int = ((l_val & 15) - 7) * 2
				r = clampi(34 + sh, 16, 78)
				g = clampi(152 + sh, 118, 198)
				b = clampi(244 + (sh >> 1), 210, 255)
				a = 216
				gr = 8; gg = 34; gb = 70; ga = 28
		Elements.Id.OIL:
			# Iridescent dark amber-violet sheen
			var ir: int = ((a_val + x * 3 + y * 5) & 31)
			r = 68 + (ir >> 1)
			g = 46 + (ir >> 2)
			b = 34 + (16 if ir > 23 else 0)
			a = 242
		Elements.Id.LAVA:
			var hot: int = (a_val & 63)
			r = 255
			g = clampi(76 + hot * 2, 58, 226)
			b = clampi(14 + (hot >> 1), 8, 92)
			gr = 255; gg = clampi(92 + hot, 70, 200); gb = 18; ga = 245
		Elements.Id.ACID:
			var bub: int = (a_val & 31)
			r = clampi(84 + bub * 2, 56, 175)
			g = clampi(242 + (bub >> 1), 215, 255)
			b = clampi(44 + bub, 22, 110)
			a = 232
			gr = 70; gg = 255; gb = 36; ga = 180
		Elements.Id.CRYO:
			var sw: int = (a_val & 31)
			r = clampi(74 + sw * 3, 52, 198)
			g = clampi(234 + (sw >> 1), 205, 255)
			b = 255
			a = 228
			gr = 46; gg = 220; gb = 255; ga = 165
		Elements.Id.NITRO:
			var gl: int = (a_val & 31)
			r = 255
			g = clampi(52 + gl * 2, 38, 138)
			b = clampi(88 + gl, 62, 152)
			a = 236
			gr = 255; gg = 56; gb = 92; ga = 172
		Elements.Id.STONE:
			var n: int = (((x * 17 ^ y * 31) + a_val) & 31) - 16
			var strata: int = int(sin(float(y) * 0.35 + float(x) * 0.06) * 10.0)
			r = clampi(112 + n + strata, 74, 152)
			g = clampi(118 + n + strata, 80, 158)
			b = clampi(132 + n + strata, 92, 172)
		Elements.Id.WOOD:
			var grain: int = int(sin(float(y) * 0.72 + sin(float(x) * 0.14) * 2.2) * 16.0)
			var n: int = (a_val & 15) - 8
			r = clampi(144 + grain + n, 94, 184)
			g = clampi(94 + (grain * 2) / 3 + n, 58, 128)
			b = clampi(52 + (grain >> 1) + (n >> 1), 30, 82)
		Elements.Id.METAL:
			if a_val >= 5: # live high-voltage current!
				r = 165; g = 248; b = 255
				gr = 110; gg = 240; gb = 255; ga = 255
			elif a_val >= 1: # brief fading warm spark trail
				r = 132; g = 200; b = 228
				gr = 40; gg = 128; gb = 175; ga = 95
			else:
				var diag: int = ((x + y) & 7) * 4 - 14
				var rivet: int = 18 if ((x & 7) == 0 and (y & 7) == 0) else 0
				r = clampi(150 + diag + rivet, 112, 206)
				g = clampi(168 + diag + rivet, 128, 222)
				b = clampi(188 + diag + rivet, 146, 240)
		Elements.Id.GLASS:
			var glint: int = 38 if ((x + y * 2) % 11 == 0) else 0
			r = clampi(158 + glint, 130, 232)
			g = clampi(224 + (glint >> 1), 196, 255)
			b = clampi(245 + (glint >> 2), 220, 255)
			a = 176
			gr = 32; gg = 84; gb = 108; ga = 42
		Elements.Id.ICE:
			var facet: int = (((x * 3 - y * 2) & 15) - 7) * 3
			r = clampi(152 + facet, 118, 222)
			g = clampi(226 + (facet >> 1), 196, 255)
			b = 255
			a = 228
			gr = 32; gg = 96; gb = 148; ga = 52
		Elements.Id.OBSIDIAN:
			var fl: int = (((x * 13 ^ y * 29) + a_val) & 31)
			var sheen: int = 28 if fl > 26 else 0
			r = clampi(42 + (fl >> 2) + sheen, 24, 96)
			g = clampi(28 + (fl >> 3) + (sheen >> 1), 16, 68)
			b = clampi(66 + (fl >> 1) + sheen, 42, 134)
			gr = 48; gg = 18; gb = 96; ga = 44
		Elements.Id.PLANT:
			var v: int = (a_val & 31) - 16
			var lush: int = 18 if l_val > 14 else 0
			r = clampi(44 + v, 20, 92)
			g = clampi(182 + v + lush, 122, 242)
			b = clampi(76 + (v >> 1), 40, 126)
			gr = 14; gg = 62; gb = 24; ga = 26
		Elements.Id.BLOSSOM:
			var pc: Color = SPARK_PALETTE[a_val % SPARK_PALETTE.size()]
			r = int(pc.r * 255.0)
			g = int(pc.g * 255.0)
			b = int(pc.b * 255.0)
			gr = int(pc.r * 210.0)
			gg = int(pc.g * 210.0)
			gb = int(pc.b * 210.0)
			ga = 115
		Elements.Id.CLONER:
			var pulse: int = ((x ^ y) & 3) * 14
			if a_val > 0 and a_val < Elements.Id.COUNT:
				var sc: Color = Elements.swatches[a_val]
				r = clampi(int(lerpf(210.0, sc.r * 255.0, 0.35)) + (pulse >> 1), 120, 255)
				g = clampi(int(lerpf(62.0, sc.g * 255.0, 0.35)) + (pulse >> 1), 40, 255)
				b = clampi(int(lerpf(235.0, sc.b * 255.0, 0.35)) + (pulse >> 1), 120, 255)
			else:
				r = clampi(205 + pulse, 175, 255)
				g = clampi(62 + (pulse >> 1), 42, 120)
				b = clampi(232 + (pulse >> 1), 195, 255)
			gr = 200; gg = 58; gb = 235; ga = 140
		Elements.Id.VOID:
			var rim: int = 24 if ((x + y) & 3) == 0 else 0
			r = 18 + rim
			g = 12 + (rim >> 1)
			b = 36 + rim * 2
			gr = 72; gg = 28; gb = 165; ga = 110
		Elements.Id.FUSE:
			if a_val == 1:
				r = 255; g = 240; b = 145
				gr = 255; gg = 210; gb = 90; ga = 255
			else:
				var braid: bool = ((x + y) & 1) == 0
				r = 224 if braid else 172
				g = 76 if braid else 128
				b = 64 if braid else 48
				gr = 52; gg = 16; gb = 10; ga = 28
		Elements.Id.TNT:
			var stripe: bool = (y % 4) == 0
			if stripe:
				r = 245; g = 220; b = 152
			else:
				var n: int = (a_val & 15) - 8
				r = clampi(226 + n, 195, 248)
				g = clampi(52 + (n >> 1), 34, 78)
				b = clampi(48 + (n >> 1), 32, 74)
			gr = 140; gg = 22; gb = 18; ga = 58
		Elements.Id.MORTAR:
			var pc: Color = SPARK_PALETTE[a_val % 8]
			var band: bool = (y % 3) == 0
			if band:
				r = int(pc.r * 255.0)
				g = int(pc.g * 255.0)
				b = int(pc.b * 255.0)
				gr = int(pc.r * 200.0); gg = int(pc.g * 200.0); gb = int(pc.b * 200.0); ga = 135
			else:
				r = 232; g = 182; b = 54
				gr = 148; gg = 104; gb = 20; ga = 72
		Elements.Id.FIRE:
			if l_val > 38:
				r = 255; g = 244; b = 170
				gr = 255; gg = 215; gb = 105; ga = 255
			elif l_val > 22:
				r = 255; g = 158 + ((l_val - 22) * 5); b = 34
				gr = 255; gg = 136; gb = 24; ga = 255
			else:
				r = clampi(180 + l_val * 3, 140, 255)
				g = clampi(32 + l_val * 4, 24, 140)
				b = 12
				gr = 240; gg = 62; gb = 12; ga = clampi(l_val * 10, 60, 220)
		Elements.Id.EMBER:
			var pulse: int = ((l_val * 3 + a_val) & 31)
			r = clampi(196 + pulse * 2, 160, 255)
			g = clampi(58 + pulse * 2, 34, 142)
			b = 16
			gr = 255; gg = 82; gb = 14; ga = clampi(130 + pulse * 3, 100, 235)
		Elements.Id.SMOKE:
			var shade: int = clampi(62 + (a_val & 31), 44, 108)
			r = shade; g = shade + 3; b = shade + 9
			a = clampi(l_val + 40, 48, 178)
		Elements.Id.STEAM:
			var shade: int = clampi(196 + (a_val & 31), 178, 242)
			r = shade; g = shade + 8; b = mini(255, shade + 16)
			a = clampi(l_val / 2 + 54, 52, 168)
			gr = 52; gg = 72; gb = 92; ga = 28
		Elements.Id.GAS:
			var sh: int = (a_val & 31)
			r = 164 + sh
			g = 198 + (sh >> 1)
			b = 62 + (sh >> 1)
			a = 112
			gr = 84; gg = 118; gb = 22; ga = 52
		Elements.Id.SPARK:
			var pc: Color = SPARK_PALETTE[a_val % SPARK_PALETTE.size()]
			var bright: float = clampf(float(l_val) / 28.0, 0.35, 1.0)
			r = int(lerpf(pc.r * 255.0, 255.0, bright * 0.45))
			g = int(lerpf(pc.g * 255.0, 255.0, bright * 0.45))
			b = int(lerpf(pc.b * 255.0, 255.0, bright * 0.45))
			gr = int(pc.r * 255.0)
			gg = int(pc.g * 255.0)
			gb = int(pc.b * 255.0)
			ga = int(bright * 255.0)

	albedo_bytes[b0] = r
	albedo_bytes[b0 + 1] = g
	albedo_bytes[b0 + 2] = b
	albedo_bytes[b0 + 3] = a
	glow_bytes[b0] = gr
	glow_bytes[b0 + 1] = gg
	glow_bytes[b0 + 2] = gb
	glow_bytes[b0 + 3] = ga


func rebuild_all_visuals() -> void:
	for y in range(height):
		var row: int = y * width
		for x in range(width):
			var idx: int = row + x
			_paint_pixel_bytes(idx, x, y, grid[idx], aux[idx], life[idx])
	pixels_dirty = true


func sync_heat_bytes() -> void:
	heat_bytes = temp.duplicate()


func _swap(idx_a: int, ax: int, ay: int, idx_b: int, bx: int, by: int) -> void:
	var tg: int = grid[idx_a]; grid[idx_a] = grid[idx_b]; grid[idx_b] = tg
	var tl: int = life[idx_a]; life[idx_a] = life[idx_b]; life[idx_b] = tl
	var ta: int = aux[idx_a]; aux[idx_a] = aux[idx_b]; aux[idx_b] = ta
	var tt: int = temp[idx_a]; temp[idx_a] = temp[idx_b]; temp[idx_b] = tt
	stamp[idx_a] = _tick_stamp
	stamp[idx_b] = _tick_stamp

	var ba: int = idx_a * 4
	var bb: int = idx_b * 4
	for k in range(4):
		var c: int = albedo_bytes[ba + k]
		albedo_bytes[ba + k] = albedo_bytes[bb + k]
		albedo_bytes[bb + k] = c
		var g: int = glow_bytes[ba + k]
		glow_bytes[ba + k] = glow_bytes[bb + k]
		glow_bytes[bb + k] = g

	_wake(ax, ay)
	_wake(bx, by)
	pixels_dirty = true


func _move_to_empty(idx_a: int, ax: int, ay: int, idx_b: int, bx: int, by: int) -> void:
	grid[idx_b] = grid[idx_a]
	life[idx_b] = life[idx_a]
	aux[idx_b] = aux[idx_a]
	temp[idx_b] = temp[idx_a]
	stamp[idx_b] = _tick_stamp

	grid[idx_a] = Elements.Id.EMPTY
	life[idx_a] = 0
	aux[idx_a] = 0
	temp[idx_a] = Elements.AMBIENT_TEMP

	var ba: int = idx_a * 4
	var bb: int = idx_b * 4
	albedo_bytes[bb] = albedo_bytes[ba]
	albedo_bytes[bb + 1] = albedo_bytes[ba + 1]
	albedo_bytes[bb + 2] = albedo_bytes[ba + 2]
	albedo_bytes[bb + 3] = albedo_bytes[ba + 3]
	albedo_bytes[ba] = 0
	albedo_bytes[ba + 1] = 0
	albedo_bytes[ba + 2] = 0
	albedo_bytes[ba + 3] = 0

	glow_bytes[bb] = glow_bytes[ba]
	glow_bytes[bb + 1] = glow_bytes[ba + 1]
	glow_bytes[bb + 2] = glow_bytes[ba + 2]
	glow_bytes[bb + 3] = glow_bytes[ba + 3]
	glow_bytes[ba] = 0
	glow_bytes[ba + 1] = 0
	glow_bytes[ba + 2] = 0
	glow_bytes[ba + 3] = 0

	_wake(ax, ay)
	_wake(bx, by)
	pixels_dirty = true


# ------------------------------------------------------------------------------
# BRUSH / TOOL INTERACTION API
# ------------------------------------------------------------------------------

func paint_brush(cx: int, cy: int, radius: int, eid: int, shape: int = BrushShape.CIRCLE, overwrite: bool = false) -> void:
	if eid == Elements.Id.FIREWORK:
		spawn_firework(float(cx), float(cy))
		return
	if eid == Elements.Id.LIGHTNING:
		cast_lightning(cx, cy)
		return
	if eid == Elements.Id.METEOR:
		spawn_meteor(float(cx), float(cy))
		return

	_sand_hue_phase += 0.045
	var r: int = maxi(0, radius)
	var r_sq: int = r * r
	var is_eraser: bool = (eid == Elements.Id.EMPTY)
	var state: int = Elements.states[eid]
	var is_loose: bool = (state == Elements.MatterState.POWDER or state == Elements.MatterState.LIQUID or state == Elements.MatterState.GAS)
	var is_solid: bool = (state == Elements.MatterState.SOLID)
	var painted_any: bool = false

	for dy in range(-r, r + 1):
		var py: int = cy + dy
		if py < 0 or py >= height:
			continue
		for dx in range(-r, r + 1):
			var px: int = cx + dx
			if px < 0 or px >= width:
				continue
			if shape == BrushShape.CIRCLE or shape == BrushShape.SPRAY:
				if dx * dx + dy * dy > r_sq + (1 if r <= 2 else 0):
					continue
			if shape == BrushShape.SPRAY and not is_eraser:
				if _rng.randf() > 0.28:
					continue
			elif is_loose and r >= 2 and not is_eraser:
				if _rng.randf() > (0.62 if state == Elements.MatterState.GAS else 0.72):
					continue
			elif eid == Elements.Id.SEED and r >= 2:
				if _rng.randf() > 0.16:
					continue

			var cur: int = grid[py * width + px]
			if is_eraser:
				if cur != Elements.Id.EMPTY:
					set_cell(px, py, Elements.Id.EMPTY)
					painted_any = true
			elif overwrite or is_solid or cur == Elements.Id.EMPTY or (eid == Elements.Id.FIRE and Elements.states[cur] == Elements.MatterState.GAS):
				if cur != eid:
					set_cell(px, py, eid)
					painted_any = true

	if painted_any:
		_wake_rect(cx - r, cy - r, cx + r, cy + r)
		if eid == Elements.Id.SAND or eid == Elements.Id.SALT or eid == Elements.Id.SOIL or eid == Elements.Id.GUNPOWDER:
			_emit_sfx("sand", 0.5)
		elif eid == Elements.Id.WATER or eid == Elements.Id.OIL or eid == Elements.Id.CRYO or eid == Elements.Id.NITRO:
			_emit_sfx("water", 0.5)
		elif eid == Elements.Id.FIRE or eid == Elements.Id.LAVA:
			_emit_sfx("fire", 0.45)
		elif eid == Elements.Id.ACID:
			_emit_sfx("sizzle", 0.35)


func paint_line(x0: int, y0: int, x1: int, y1: int, radius: int, eid: int, shape: int = BrushShape.CIRCLE, overwrite: bool = false) -> void:
	if eid == Elements.Id.FIREWORK or eid == Elements.Id.LIGHTNING or eid == Elements.Id.METEOR:
		paint_brush(x1, y1, radius, eid, shape, overwrite)
		return
	var dx: int = x1 - x0
	var dy: int = y1 - y0
	var steps: int = maxi(1, int(ceil(sqrt(float(dx * dx + dy * dy)) / maxf(1.0, float(radius) * 0.45))))
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var px: int = int(round(lerpf(float(x0), float(x1), t)))
		var py: int = int(round(lerpf(float(y0), float(y1), t)))
		paint_brush(px, py, radius, eid, shape, overwrite)


func apply_wind_gust(cx: float, cy: float, dvx: float, dvy: float, radius: float = 20.0) -> void:
	var r_int: int = int(ceil(radius))
	var r_sq: float = radius * radius
	var fx: float = clampf(dvx, -260.0, 260.0)
	var fy: float = clampf(dvy, -260.0, 260.0)
	var mag: float = sqrt(fx * fx + fy * fy)
	if mag < 1.0:
		return

	var x0: int = maxi(0, int(cx) - r_int)
	var x1: int = mini(width - 1, int(cx) + r_int)
	var y0: int = maxi(0, int(cy) - r_int)
	var y1: int = mini(height - 1, int(cy) + r_int)
	_wake_rect(x0, y0, x1, y1)

	for _k in range(52):
		var px: int = _rng.randi_range(x0, x1)
		var py: int = _rng.randi_range(y0, y1)
		var ddx: float = float(px) - cx
		var ddy: float = float(py) - cy
		var d2: float = ddx * ddx + ddy * ddy
		if d2 > r_sq:
			continue
		var idx: int = py * width + px
		var eid: int = grid[idx]
		if eid == Elements.Id.EMPTY:
			continue
		var st: int = Elements.states[eid]
		if st == Elements.MatterState.SOLID:
			continue
		var falloff: float = 1.0 - sqrt(d2) / radius
		if st == Elements.MatterState.GAS:
			var nx: int = clampi(px + int(round(fx * 0.025 * falloff + _rng.randf_range(-1.0, 1.0))), 0, width - 1)
			var ny: int = clampi(py + int(round(fy * 0.025 * falloff + _rng.randf_range(-1.0, 1.0))), 0, height - 1)
			var nidx: int = ny * width + nx
			if grid[nidx] == Elements.Id.EMPTY:
				_move_to_empty(idx, px, py, nidx, nx, ny)
		elif free_pixels.size() < max_free_pixels and _rng.randf() < 0.36 * falloff:
			_launch_cell_as_debris(px, py, fx * (0.45 + falloff * 0.45) + _rng.randf_range(-18.0, 18.0), fy * (0.45 + falloff * 0.45) - 18.0)

	# Push active ballistic sparks & debris
	for fp in free_pixels:
		var ddx: float = float(fp["x"]) - cx
		var ddy: float = float(fp["y"]) - cy
		var d2: float = ddx * ddx + ddy * ddy
		if d2 < r_sq * 1.6:
			var f: float = 1.0 - sqrt(d2) / (radius * 1.26)
			fp["vx"] = float(fp["vx"]) + fx * 0.20 * f
			fp["vy"] = float(fp["vy"]) + fy * 0.20 * f

	for sp in fx_sparks:
		var ddx: float = float(sp["x"]) - cx
		var ddy: float = float(sp["y"]) - cy
		var d2: float = ddx * ddx + ddy * ddy
		if d2 < r_sq * 2.0:
			var f: float = 1.0 - sqrt(d2) / (radius * 1.42)
			sp["vx"] = float(sp["vx"]) + fx * 0.24 * f
			sp["vy"] = float(sp["vy"]) + fy * 0.24 * f


func apply_vortex(cx: float, cy: float, radius: float = 34.0, dt: float = 0.016) -> void:
	var r_int: int = int(ceil(radius))
	var r_sq: float = radius * radius
	var x0: int = maxi(0, int(cx) - r_int)
	var x1: int = mini(width - 1, int(cx) + r_int)
	var y0: int = maxi(0, int(cy) - r_int)
	var y1: int = mini(height - 1, int(cy) + r_int)
	_wake_rect(x0, y0, x1, y1)

	for _k in range(44):
		if free_pixels.size() >= max_free_pixels:
			break
		var px: int = _rng.randi_range(x0, x1)
		var py: int = _rng.randi_range(y0, y1)
		var ddx: float = cx - float(px)
		var ddy: float = cy - float(py)
		var d2: float = ddx * ddx + ddy * ddy
		if d2 > r_sq or d2 < 9.0:
			continue
		var idx: int = py * width + px
		var eid: int = grid[idx]
		if eid == Elements.Id.EMPTY:
			continue
		var st: int = Elements.states[eid]
		if st == Elements.MatterState.SOLID:
			continue
		var dist: float = sqrt(d2)
		var nx: float = ddx / dist
		var ny: float = ddy / dist
		# Swirl tangential + inward pull
		var speed: float = 55.0 + (1.0 - dist / radius) * 80.0
		_launch_cell_as_debris(px, py, (nx * 0.65 - ny * 0.78) * speed, (ny * 0.65 + nx * 0.78) * speed)

	for fp in free_pixels:
		var ddx: float = cx - float(fp["x"])
		var ddy: float = cy - float(fp["y"])
		var d2: float = ddx * ddx + ddy * ddy
		if d2 < r_sq * 2.4 and d2 > 4.0:
			var dist: float = sqrt(d2)
			var nx: float = ddx / dist
			var ny: float = ddy / dist
			var pull: float = lerpf(420.0, 90.0, clampf(dist / (radius * 1.5), 0.0, 1.0))
			fp["vx"] = float(fp["vx"]) + (nx * pull - ny * pull * 0.62) * dt
			fp["vy"] = float(fp["vy"]) + (ny * pull + nx * pull * 0.62) * dt
			fp["life_air"] = 0.0 # stay orbiting while held!


func trigger_shockwave_pulse(cx: float, cy: float, radius: float = 28.0, power: float = 160.0) -> void:
	_add_shockwave(cx, cy, radius * 1.85, 0.36, 0.022)
	pending_shake = maxf(pending_shake, 5.5)
	_emit_sfx("boom", 0.55)
	var r_int: int = int(ceil(radius))
	var r_sq: float = radius * radius
	for dy in range(-r_int, r_int + 1):
		var py: int = int(cy) + dy
		if py < 0 or py >= height:
			continue
		for dx in range(-r_int, r_int + 1):
			var px: int = int(cx) + dx
			if px < 0 or px >= width:
				continue
			var d2: float = float(dx * dx + dy * dy)
			if d2 > r_sq:
				continue
			var idx: int = py * width + px
			var eid: int = grid[idx]
			if eid == Elements.Id.EMPTY:
				continue
			if eid == Elements.Id.NITRO and d2 < r_sq * 0.65:
				explode(px, py, 16, 220, true)
				continue
			if eid == Elements.Id.GLASS and d2 < r_sq * 0.35 and _rng.randf() < 0.35:
				set_cell(px, py, Elements.Id.SAND)
				eid = Elements.Id.SAND
			if Elements.states[eid] != Elements.MatterState.SOLID:
				if free_pixels.size() < max_free_pixels and _rng.randf() < 0.52:
					var dist: float = maxf(1.0, sqrt(d2))
					var f: float = 1.0 - dist / radius
					_launch_cell_as_debris(px, py, (float(dx) / dist) * power * f + _rng.randf_range(-20, 20), (float(dy) / dist) * power * f - 42.0 * f)
	_wake_rect(int(cx) - r_int, int(cy) - r_int, int(cx) + r_int, int(cy) + r_int)


func spawn_firework(gx: float, gy: float, hue_idx: int = -1, pattern: int = -1, launch_vy: float = -1.0) -> void:
	if rockets.size() >= max_active_rockets:
		return
	var h: int = hue_idx if hue_idx >= 0 else _rng.randi_range(0, 7)
	var pat: int = pattern if pattern >= 0 else _rng.randi_range(0, 5)
	var clamped_y: float = clampf(gy, 14.0, float(height - 3))
	# Choose flight speed & fuse so bursts bloom beautifully in the upper 20%..55% of screen
	var target_apex: float = clampf(_rng.randf_range(float(height) * 0.14, minf(clamped_y - 18.0, float(height) * 0.56)), 10.0, float(height) * 0.65)
	var climb_dist: float = maxf(14.0, clamped_y - target_apex)
	var vy: float = launch_vy if launch_vy < -1.5 else -sqrt(2.0 * 96.0 * climb_dist) * _rng.randf_range(0.95, 1.12)
	var fuse_t: float = clampf(absf(vy) / 104.0 * _rng.randf_range(0.76, 0.96), 0.24, 1.35)
	rockets.append({
		"x": clampf(gx, 4.0, float(width - 5)),
		"y": clamped_y,
		"vx": _rng.randf_range(-18.0, 18.0),
		"vy": vy,
		"fuse": fuse_t,
		"hue": h,
		"hue2": (h + _rng.randi_range(1, 5)) % 8,
		"pattern": pat,
		"wobble": _rng.randf_range(0.0, TAU),
		"trail_t": 0.0,
	})
	_emit_sfx("whoosh", 0.85)


func spawn_meteor(target_x: float, target_y: float) -> void:
	if meteors.size() >= 10:
		return
	var from_left: bool = target_x >= float(width) * 0.35
	var sx: float = clampf(target_x + (-72.0 if from_left else 72.0) + _rng.randf_range(-16.0, 16.0), 4.0, float(width - 5))
	var sy: float = maxf(2.0, minf(target_y - 46.0, 8.0))
	var ddx: float = target_x - sx
	var ddy: float = maxf(24.0, target_y - sy)
	var dist: float = maxf(1.0, sqrt(ddx * ddx + ddy * ddy))
	var spd: float = 175.0
	meteors.append({
		"x": sx,
		"y": sy,
		"vx": (ddx / dist) * spd,
		"vy": (ddy / dist) * spd,
		"radius": _rng.randi_range(9, 13),
		"target_y": clampf(target_y, 20.0, float(height - 3)),
	})
	_emit_sfx("whoosh", 1.1)


func cast_lightning(sx: int, sy: int) -> void:
	var x: float = float(clampi(sx, 2, width - 3))
	var y: float = float(clampi(sy, 0, height - 2))
	var pts := PackedVector2Array()
	pts.append(Vector2(x, y))
	var hit_anything: bool = false

	for _step in range(38):
		var nx: float = clampf(x + _rng.randf_range(-7.5, 7.5), 1.0, float(width - 2))
		var ny: float = minf(float(height - 1), y + _rng.randf_range(3.5, 8.5))
		var sub: int = maxi(1, int(ceil(Vector2(nx - x, ny - y).length())))
		for s in range(1, sub + 1):
			var t: float = float(s) / float(sub)
			var gx: int = clampi(int(round(lerpf(x, nx, t))), 0, width - 1)
			var gy: int = clampi(int(round(lerpf(y, ny, t))), 0, height - 1)
			var idx: int = gy * width + gx
			var eid: int = grid[idx]
			if eid == Elements.Id.EMPTY or Elements.states[eid] == Elements.MatterState.GAS:
				if eid == Elements.Id.GAS:
					_ignite_cell(gx, gy)
				if _rng.randf() < 0.08:
					_spawn_fx_spark(float(gx), float(gy), _rng.randf_range(-38, 38), _rng.randf_range(-38, 38), Color("#7CEBFF"), 0.22, 1.4, 0.92, 30.0)
				continue
			# Struck a particle!
			pts.append(Vector2(float(gx), float(gy)))
			_lightning_impact(gx, gy, eid)
			hit_anything = true
			break
		if hit_anything:
			break
		x = nx
		y = ny
		pts.append(Vector2(x, y))
		# Occasional forked sub-branch
		if _rng.randf() < 0.24:
			var bpts := PackedVector2Array()
			var bx: float = x
			var by: float = y
			bpts.append(Vector2(bx, by))
			var dir_x: float = -1.0 if _rng.randf() < 0.5 else 1.0
			for _b in range(_rng.randi_range(3, 6)):
				bx = clampf(bx + dir_x * _rng.randf_range(2.0, 6.5), 1.0, float(width - 2))
				by = minf(float(height - 1), by + _rng.randf_range(2.5, 6.5))
				bpts.append(Vector2(bx, by))
			bolts.append({"points": bpts, "age": 0.0, "max_age": 0.16, "width": 1.3, "color": Color("#8CEFFF")})
		if y >= float(height - 2):
			_lightning_impact(int(x), height - 1, grid[(height - 1) * width + int(x)])
			break

	bolts.append({"points": pts, "age": 0.0, "max_age": 0.22, "width": 2.6, "color": Color("#E0FCFF")})
	pending_shake = maxf(pending_shake, 3.2)
	_emit_sfx("zap", 1.0)


func _lightning_impact(gx: int, gy: int, eid: int) -> void:
	if eid == Elements.Id.METAL or eid == Elements.Id.WATER:
		_energize_disk(gx, gy, 3)
		if eid == Elements.Id.METAL:
			_trigger_reaction("wire_conduction")
	elif eid == Elements.Id.SAND:
		# Fuse sand into crystalline Fulgurite Glass!
		var forged: int = 0
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				if dx * dx + dy * dy <= 10:
					var px: int = gx + dx
					var py: int = gy + dy
					if px >= 0 and py >= 0 and px < width and py < height:
						if grid[py * width + px] == Elements.Id.SAND and _rng.randf() < 0.72:
							set_cell(px, py, Elements.Id.GLASS)
							forged += 1
		if forged > 0:
			stat_glass_forged += forged
			_trigger_reaction("fulgurite")
	elif eid == Elements.Id.TNT or eid == Elements.Id.NITRO:
		explode(gx, gy, 17, 230, true)
	elif eid == Elements.Id.MORTAR:
		_fire_mortar_at(gx, gy)
	else:
		# Ignite & spark impact disk
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				if dx * dx + dy * dy <= 9:
					var px: int = gx + dx
					var py: int = gy + dy
					if px >= 0 and py >= 0 and px < width and py < height:
						var tid: int = grid[py * width + px]
						if tid == Elements.Id.METAL or tid == Elements.Id.WATER:
							_energize_cell(px, py)
						elif tid == Elements.Id.SAND and _rng.randf() < 0.55:
							set_cell(px, py, Elements.Id.GLASS)
							stat_glass_forged += 1
							_trigger_reaction("fulgurite")
						elif Elements.flammabilities[tid] > 0:
							_ignite_cell(px, py)
						elif tid == Elements.Id.EMPTY and _rng.randf() < 0.45:
							set_cell(px, py, Elements.Id.SPARK, 2, _rng.randi_range(12, 26))

	for _i in range(14):
		var ang: float = _rng.randf_range(0.0, TAU)
		var spd: float = _rng.randf_range(28.0, 96.0)
		_spawn_fx_spark(float(gx), float(gy), cos(ang) * spd, sin(ang) * spd - 20.0, Color("#7CEBFF"), _rng.randf_range(0.18, 0.42), 1.8, 0.90, 90.0)


func _energize_cell(x: int, y: int) -> void:
	var idx: int = y * width + x
	var eid: int = grid[idx]
	if (eid == Elements.Id.METAL or eid == Elements.Id.WATER) and aux[idx] == 0:
		aux[idx] = 8
		_paint_pixel_bytes(idx, x, y, eid, 8, life[idx])
		_wake(x, y)
		pixels_dirty = true


func _energize_disk(cx: int, cy: int, rad: int) -> void:
	for dy in range(-rad, rad + 1):
		var py: int = cy + dy
		if py < 0 or py >= height:
			continue
		for dx in range(-rad, rad + 1):
			var px: int = cx + dx
			if px < 0 or px >= width:
				continue
			if dx * dx + dy * dy <= rad * rad:
				_energize_cell(px, py)


func explode(cx: int, cy: int, radius: int, power: int, is_big: bool = true) -> void:
	stat_explosions += 1
	var r_sq: int = radius * radius
	var x0: int = maxi(0, cx - radius)
	var x1: int = mini(width - 1, cx + radius)
	var y0: int = maxi(0, cy - radius)
	var y1: int = mini(height - 1, cy + radius)
	var chain_bombs: Array[Vector2i] = []

	for py in range(y0, y1 + 1):
		var dy: int = py - cy
		for px in range(x0, x1 + 1):
			var dx: int = px - cx
			var d2: int = dx * dx + dy * dy
			if d2 > r_sq:
				continue
			var dist: float = sqrt(float(d2))
			var falloff: float = 1.0 - dist / float(maxi(1, radius))
			var idx: int = py * width + px
			var eid: int = grid[idx]
			if eid == Elements.Id.EMPTY:
				if falloff > 0.42 and _rng.randf() < 0.34:
					set_cell(px, py, Elements.Id.FIRE, -1, _rng.randi_range(18, 42))
				elif falloff > 0.15 and _rng.randf() < 0.18:
					set_cell(px, py, Elements.Id.SMOKE, -1, _rng.randi_range(70, 145))
				continue
			if eid == Elements.Id.CLONER or eid == Elements.Id.VOID:
				continue
			if (eid == Elements.Id.TNT or eid == Elements.Id.NITRO) and (px != cx or py != cy) and falloff > 0.22:
				set_cell(px, py, Elements.Id.EMPTY)
				if chain_bombs.size() < 4:
					chain_bombs.append(Vector2i(px, py))
				continue
			if eid == Elements.Id.MORTAR:
				_fire_mortar_at(px, py)
				continue
			if eid == Elements.Id.GUNPOWDER or eid == Elements.Id.GAS:
				set_cell(px, py, Elements.Id.FIRE, -1, _rng.randi_range(28, 56))
				continue

			var bres: int = Elements.blast_resist[eid]
			var eff_power: float = float(power) * (falloff * 0.85 + 0.25) * _rng.randf_range(0.75, 1.25)
			if eff_power > float(bres):
				if eid == Elements.Id.GLASS:
					set_cell(px, py, Elements.Id.SAND)
					eid = Elements.Id.SAND
				if Elements.states[eid] != Elements.MatterState.SOLID and free_pixels.size() < max_free_pixels and _rng.randf() < 0.32:
					var inv_d: float = 1.0 / maxf(1.0, dist)
					var spd: float = (70.0 + float(radius) * 6.5) * (0.5 + falloff * 0.8)
					_launch_cell_as_debris(px, py, float(dx) * inv_d * spd + _rng.randf_range(-24, 24), float(dy) * inv_d * spd - 36.0)
				else:
					var roll: float = _rng.randf()
					if roll < 0.32 * falloff:
						set_cell(px, py, Elements.Id.FIRE, -1, _rng.randi_range(22, 52))
					elif roll < 0.48 * falloff:
						set_cell(px, py, Elements.Id.SPARK, 0 if _rng.randf() < 0.6 else 5, _rng.randi_range(16, 36))
					elif roll < 0.62:
						set_cell(px, py, Elements.Id.SMOKE, -1, _rng.randi_range(80, 165))
					else:
						set_cell(px, py, Elements.Id.EMPTY)
			elif Elements.flammabilities[eid] > 0 and _rng.randf() < 0.45:
				_ignite_cell(px, py)

	_wake_rect(x0 - 4, y0 - 4, x1 + 4, y1 + 4)

	var spark_n: int = 28 if is_big else 12
	for _i in range(spark_n):
		var ang: float = _rng.randf_range(0.0, TAU)
		var spd: float = _rng.randf_range(32.0, 128.0 if is_big else 78.0)
		var scol: Color = SPARK_PALETTE[0] if _rng.randf() < 0.55 else SPARK_PALETTE[5]
		_spawn_fx_spark(float(cx), float(cy), cos(ang) * spd, sin(ang) * spd - 24.0, scol, _rng.randf_range(0.24, 0.62), 2.1 if is_big else 1.5, 0.93, 125.0, 0.20)

	if is_big:
		_add_shockwave(float(cx), float(cy), float(radius) * 3.1, 0.42, 0.028)
		pending_shake = maxf(pending_shake, clampf(float(radius) * 0.55, 4.0, 13.0))
		_emit_sfx("boom", clampf(float(radius) / 14.0, 0.65, 1.3))
		_trigger_reaction("tnt_detonate")
	else:
		_add_shockwave(float(cx), float(cy), float(radius) * 2.2, 0.26, 0.012)
		pending_shake = maxf(pending_shake, 2.2)
		_emit_sfx("pop", 0.7)

	# Chain trigger nearby TNT/Nitro
	for bpos in chain_bombs:
		explode(bpos.x, bpos.y, maxi(10, radius - 1), power, true)


func _launch_cell_as_debris(px: int, py: int, vx: float, vy: float) -> void:
	var idx: int = py * width + px
	var eid: int = grid[idx]
	if eid == Elements.Id.EMPTY or Elements.states[eid] == Elements.MatterState.SOLID:
		return
	var b0: int = idx * 4
	var col := Color8(albedo_bytes[b0], albedo_bytes[b0 + 1], albedo_bytes[b0 + 2], 255)
	var a_val: int = aux[idx]
	var l_val: int = life[idx]
	set_cell(px, py, Elements.Id.EMPTY)
	free_pixels.append({
		"x": float(px),
		"y": float(py),
		"vx": clampf(vx, -260.0, 260.0),
		"vy": clampf(vy, -260.0, 260.0),
		"id": eid,
		"aux": a_val,
		"life": l_val,
		"color": col,
		"life_air": 0.0,
	})


func _spawn_fx_spark(
	x: float,
	y: float,
	vx: float,
	vy: float,
	col: Color,
	max_age: float,
	sz: float = 1.8,
	drag: float = 0.94,
	grav: float = 82.0,
	deposit: float = 0.0,
	split_hue: int = -1,
	sparkle: bool = false
) -> void:
	if fx_sparks.size() >= max_fx_sparks:
		return
	fx_sparks.append({
		"x": x,
		"y": y,
		"px": x,
		"py": y,
		"vx": vx,
		"vy": vy,
		"color": col,
		"age": 0.0,
		"max_age": max_age,
		"size": sz,
		"drag": drag,
		"grav": grav,
		"deposit": deposit,
		"split_hue": split_hue,
		"sparkle": sparkle,
	})


func _add_shockwave(gx: float, gy: float, max_r: float, dur: float, strength: float) -> void:
	if shockwaves.size() >= 4:
		shockwaves.remove_at(0)
	shockwaves.append({
		"gx": gx,
		"gy": gy,
		"radius": 2.0,
		"max_radius": max_r,
		"age": 0.0,
		"max_age": dur,
		"strength": strength,
	})


func _detonate_firework(rx: float, ry: float, hue1: int, hue2: int, pattern: int) -> void:
	stat_fireworks_burst += 1
	_trigger_reaction("firework_burst")
	_emit_sfx("firework", 1.0)
	pending_shake = maxf(pending_shake, 3.0)
	_add_shockwave(rx, ry, 34.0, 0.34, 0.015)

	var c1: Color = SPARK_PALETTE[hue1 % SPARK_PALETTE.size()]
	var c2: Color = SPARK_PALETTE[hue2 % SPARK_PALETTE.size()]
	var gx: int = clampi(int(round(rx)), 1, width - 2)
	var gy: int = clampi(int(round(ry)), 1, height - 2)

	# Stamp central incandescent flash + smoke puff directly into grid
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if dx * dx + dy * dy <= 5:
				var px: int = clampi(gx + dx, 0, width - 1)
				var py: int = clampi(gy + dy, 0, height - 1)
				var tid: int = grid[py * width + px]
				if tid == Elements.Id.EMPTY:
					set_cell(px, py, Elements.Id.SPARK, hue1, _rng.randi_range(20, 38))
				elif Elements.flammabilities[tid] > 0:
					_ignite_cell(px, py)

	match pattern:
		0: # PEONY — classic lush glowing two-tone sphere
			var n: int = 58
			for i in range(n):
				var ang: float = (TAU * float(i)) / float(n) + _rng.randf_range(-0.08, 0.08)
				var ring: float = _rng.randf_range(0.32, 1.08)
				var spd: float = 82.0 * ring
				var col: Color = c1 if ring > 0.62 else c2
				_spawn_fx_spark(rx, ry, cos(ang) * spd, sin(ang) * spd, col, _rng.randf_range(0.65, 1.15), 2.1, 0.945, 58.0, 0.16, -1, ring > 0.8)
		1: # CHRYSANTHEMUM — long bright streaking trails + grid glitter
			var n: int = 48
			for i in range(n):
				var ang: float = (TAU * float(i)) / float(n) + _rng.randf_range(-0.04, 0.04)
				var spd: float = _rng.randf_range(64.0, 104.0)
				_spawn_fx_spark(rx, ry, cos(ang) * spd, sin(ang) * spd, c1, _rng.randf_range(0.85, 1.35), 2.4, 0.955, 68.0, 0.34, -1, true)
			for i in range(18):
				var ang: float = _rng.randf_range(0.0, TAU)
				var spd: float = _rng.randf_range(22.0, 48.0)
				_spawn_fx_spark(rx, ry, cos(ang) * spd, sin(ang) * spd, Color("#FFFFFF"), _rng.randf_range(0.45, 0.78), 1.6, 0.92, 42.0, 0.0)
		2: # DOUBLE RING — tilted concentric dual rings
			var tilt: float = _rng.randf_range(-0.55, 0.55)
			var ct: float = cos(tilt)
			var st: float = sin(tilt)
			for i in range(36):
				var a: float = (TAU * float(i)) / 36.0
				var lx: float = cos(a) * 86.0
				var ly: float = sin(a) * 52.0
				_spawn_fx_spark(rx, ry, lx * ct - ly * st, lx * st + ly * ct, c1, 0.95, 2.2, 0.95, 42.0, 0.14)
			for i in range(24):
				var a: float = (TAU * float(i)) / 24.0
				var lx: float = cos(a) * 44.0
				var ly: float = sin(a) * 44.0
				_spawn_fx_spark(rx, ry, lx, ly, c2, 0.85, 2.0, 0.94, 42.0, 0.10, -1, true)
		3: # WILLOW CASCADE — golden drooping glittering streamers
			var gold: Color = Color("#FFE380") if (hue1 & 1) == 0 else Color("#E0F2FE")
			for i in range(44):
				var ang: float = (TAU * float(i)) / 44.0 + _rng.randf_range(-0.07, 0.07)
				var spd: float = _rng.randf_range(28.0, 74.0)
				_spawn_fx_spark(rx, ry, cos(ang) * spd, sin(ang) * spd - 14.0, gold, _rng.randf_range(1.25, 1.85), 2.1, 0.925, 92.0, 0.28, -1, true)
		4: # CROSSETTE SPLIT — bright comets that split mid-air into mini bursts!
			var n: int = 12
			for i in range(n):
				var ang: float = (TAU * float(i)) / float(n) + _rng.randf_range(-0.08, 0.08)
				var spd: float = _rng.randf_range(68.0, 92.0)
				var col: Color = c1 if (i & 1) == 0 else c2
				_spawn_fx_spark(rx, ry, cos(ang) * spd, sin(ang) * spd, col, 0.40, 2.9, 0.96, 48.0, 0.15, hue2 if (i & 1) == 0 else hue1, false)
		_: # HEART / SPIRAL PINWHEEL
			if (hue1 & 1) == 0:
				# Parametric glowing Heart!
				for i in range(44):
					var t: float = (TAU * float(i)) / 44.0
					var hx: float = 16.0 * pow(sin(t), 3.0)
					var hy: float = -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
					_spawn_fx_spark(rx, ry, hx * 4.4, hy * 4.4, c1 if i % 2 == 0 else c2, 1.05, 2.2, 0.948, 36.0, 0.12, -1, true)
			else:
				# Rainbow Spiral Pinwheel!
				for i in range(54):
					var t: float = float(i) / 54.0
					var ang: float = t * TAU * 3.0
					var spd: float = 20.0 + t * 88.0
					var rc: Color = SPARK_PALETTE[i % 8]
					_spawn_fx_spark(rx, ry, cos(ang) * spd, sin(ang) * spd, rc, 0.85 + t * 0.45, 2.1, 0.945, 44.0, 0.16, -1, true)


func _fire_mortar_at(gx: int, gy: int) -> void:
	var h: int = aux[gy * width + gx] % 8
	# Clear a small contiguous cluster of mortar cells so one shell launches one rocket
	var fired_count: int = 0
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var px: int = gx + dx
			var py: int = gy + dy
			if px >= 0 and py >= 0 and px < width and py < height:
				if grid[py * width + px] == Elements.Id.MORTAR:
					set_cell(px, py, Elements.Id.SMOKE, -1, _rng.randi_range(60, 110))
					fired_count += 1
	if fired_count > 0:
		spawn_firework(float(gx), float(maxi(6, gy - 2)), h, -1)


# ------------------------------------------------------------------------------
# MAIN SIMULATION STEP
# ------------------------------------------------------------------------------

func step(dt: float = 0.0166) -> void:
	step_index += 1
	_tick_stamp = (_tick_stamp + 1) & 0xFF
	if _tick_stamp == 0:
		stamp.fill(0)
		_tick_stamp = 1

	# Swap dirty chunk flags
	var tmp: PackedByteArray = _chunk_active
	_chunk_active = _chunk_next
	_chunk_next = tmp
	_chunk_next.fill(0)

	var grav_dir: int = 1
	var fall_chance: float = 1.0
	match gravity_mode:
		GravityMode.NORMAL:
			grav_dir = 1; fall_chance = 1.0
		GravityMode.LOW_G:
			grav_dir = 1; fall_chance = 0.48
		GravityMode.ZERO_G:
			grav_dir = 0; fall_chance = 0.0
		GravityMode.REVERSE:
			grav_dir = -1; fall_chance = 0.92

	var flip_x: bool = (step_index & 1) == 1
	var active_cnt: int = 0

	if grav_dir >= 0:
		for cy in range(chunks_h - 1, -1, -1):
			var crow: int = cy * chunks_w
			var y_start: int = (cy << CHUNK_SHIFT) + CHUNK_SIZE - 1
			var y_end: int = cy << CHUNK_SHIFT
			for cxi in range(chunks_w):
				var cx: int = (chunks_w - 1 - cxi) if flip_x else cxi
				if _chunk_active[crow + cx] == 0:
					continue
				active_cnt += 1
				var x_base: int = cx << CHUNK_SHIFT
				for y in range(y_start, y_end - 1, -1):
					var row: int = y * width
					var row_flip: bool = ((y + step_index) & 1) == 1
					if row_flip:
						for lx in range(CHUNK_SIZE - 1, -1, -1):
							var x: int = x_base + lx
							var idx: int = row + x
							var eid: int = grid[idx]
							if eid != Elements.Id.EMPTY and stamp[idx] != _tick_stamp:
								_update_cell(idx, x, y, eid, grav_dir, fall_chance)
					else:
						for lx in range(CHUNK_SIZE):
							var x: int = x_base + lx
							var idx: int = row + x
							var eid: int = grid[idx]
							if eid != Elements.Id.EMPTY and stamp[idx] != _tick_stamp:
								_update_cell(idx, x, y, eid, grav_dir, fall_chance)
	else:
		# Reverse gravity: iterate top-to-bottom
		for cy in range(chunks_h):
			var crow: int = cy * chunks_w
			var y_start: int = cy << CHUNK_SHIFT
			var y_end: int = y_start + CHUNK_SIZE
			for cxi in range(chunks_w):
				var cx: int = (chunks_w - 1 - cxi) if flip_x else cxi
				if _chunk_active[crow + cx] == 0:
					continue
				active_cnt += 1
				var x_base: int = cx << CHUNK_SHIFT
				for y in range(y_start, y_end):
					var row: int = y * width
					var row_flip: bool = ((y + step_index) & 1) == 1
					if row_flip:
						for lx in range(CHUNK_SIZE - 1, -1, -1):
							var x: int = x_base + lx
							var idx: int = row + x
							var eid: int = grid[idx]
							if eid != Elements.Id.EMPTY and stamp[idx] != _tick_stamp:
								_update_cell(idx, x, y, eid, grav_dir, fall_chance)
					else:
						for lx in range(CHUNK_SIZE):
							var x: int = x_base + lx
							var idx: int = row + x
							var eid: int = grid[idx]
							if eid != Elements.Id.EMPTY and stamp[idx] != _tick_stamp:
								_update_cell(idx, x, y, eid, grav_dir, fall_chance)

	active_chunk_count = active_cnt
	step_ballistics(dt)

	_stats_countdown -= 1
	if _stats_countdown <= 0:
		_stats_countdown = 14
		recount_stats()


func step_ballistics(dt: float) -> void:
	var g_acc: float = 112.0
	match gravity_mode:
		GravityMode.LOW_G:
			g_acc = 42.0
		GravityMode.ZERO_G:
			g_acc = 0.0
		GravityMode.REVERSE:
			g_acc = -95.0
	var wind_acc: float = wind_strength * 48.0

	# 1. Firework Rockets
	var ri: int = rockets.size() - 1
	while ri >= 0:
		var rk: Dictionary = rockets[ri]
		var rx: float = float(rk["x"])
		var ry: float = float(rk["y"])
		var vx: float = float(rk["vx"])
		var vy: float = float(rk["vy"])
		var wob: float = float(rk["wobble"]) + dt * 16.0
		var fuse: float = float(rk["fuse"]) - dt

		vx += (sin(wob) * 24.0 + wind_acc * 0.45) * dt
		vy += (g_acc * 0.85) * dt
		rx += vx * dt
		ry += vy * dt

		if side_wrap:
			if rx < 0.0:
				rx += float(width)
			elif rx >= float(width):
				rx -= float(width)
		else:
			if rx < 2.0 or rx > float(width - 3):
				vx = -vx * 0.6
				rx = clampf(rx, 2.0, float(width - 3))

		var trail_t: float = float(rk["trail_t"]) + dt
		if trail_t >= 0.018:
			trail_t = 0.0
			_spawn_fx_spark(rx, ry + 1.0, -vx * 0.15 + _rng.randf_range(-14, 14), _rng.randf_range(8, 28), Color("#FFE28A"), _rng.randf_range(0.18, 0.36), 1.6, 0.91, 45.0)
			var tgx: int = clampi(int(rx), 0, width - 1)
			var tgy: int = clampi(int(ry) + 1, 0, height - 1)
			if grid[tgy * width + tgx] == Elements.Id.EMPTY and _rng.randf() < 0.55:
				set_cell(tgx, tgy, Elements.Id.SMOKE, -1, _rng.randi_range(38, 72))

		var gx: int = clampi(int(rx), 0, width - 1)
		var gy: int = clampi(int(ry), 0, height - 1)
		var hit_solid: bool = (ry <= 4.0) or (Elements.states[grid[gy * width + gx]] == Elements.MatterState.SOLID)

		if fuse <= 0.0 or hit_solid or (gravity_mode == GravityMode.NORMAL and vy > 12.0):
			_detonate_firework(rx, ry, int(rk["hue"]), int(rk["hue2"]), int(rk["pattern"]))
			rockets.remove_at(ri)
		else:
			rk["x"] = rx; rk["y"] = ry; rk["vx"] = vx; rk["vy"] = vy
			rk["wobble"] = wob; rk["fuse"] = fuse; rk["trail_t"] = trail_t
		ri -= 1

	# 2. Blazing Meteors
	var mi: int = meteors.size() - 1
	while mi >= 0:
		var mt: Dictionary = meteors[mi]
		var mx: float = float(mt["x"]) + float(mt["vx"]) * dt
		var my: float = float(mt["y"]) + float(mt["vy"]) * dt
		var mrad: int = int(mt["radius"])
		var gx: int = clampi(int(mx), 0, width - 1)
		var gy: int = clampi(int(my), 0, height - 1)

		for _t in range(3):
			_spawn_fx_spark(mx + _rng.randf_range(-2, 2), my + _rng.randf_range(-2, 2), -float(mt["vx"]) * 0.25 + _rng.randf_range(-28, 28), -float(mt["vy"]) * 0.25 + _rng.randf_range(-28, 28), SPARK_PALETTE[5 if _rng.randf() < 0.6 else 0], _rng.randf_range(0.22, 0.45), 2.4, 0.92, 35.0)
		if grid[gy * width + gx] == Elements.Id.EMPTY:
			set_cell(gx, gy, Elements.Id.FIRE, -1, _rng.randi_range(28, 52))

		var cur: int = grid[gy * width + gx]
		var hit: bool = my >= float(height - 2) or mx <= 1.0 or mx >= float(width - 2) or (cur != Elements.Id.EMPTY and Elements.states[cur] != Elements.MatterState.GAS and my >= float(mt["target_y"]) * 0.55)
		if hit:
			explode(gx, gy, mrad + 5, 225, true)
			# Deposit glowing molten Lava core in crater
			for dy in range(-4, 5):
				for dx in range(-4, 5):
					if dx * dx + dy * dy <= 14 and _rng.randf() < 0.68:
						var px: int = clampi(gx + dx, 0, width - 1)
						var py: int = clampi(gy + dy, 0, height - 1)
						if grid[py * width + px] == Elements.Id.EMPTY or grid[py * width + px] == Elements.Id.FIRE:
							set_cell(px, py, Elements.Id.LAVA)
			meteors.remove_at(mi)
		else:
			mt["x"] = mx; mt["y"] = my
		mi -= 1

	# 3. Free Ballistic Pixel Debris (re-enters cellular grid on landing!)
	var fi: int = free_pixels.size() - 1
	while fi >= 0:
		var fp: Dictionary = free_pixels[fi]
		var x: float = float(fp["x"])
		var y: float = float(fp["y"])
		var vx: float = float(fp["vx"]) + wind_acc * dt
		var vy: float = float(fp["vy"]) + g_acc * dt
		vx *= 0.992
		vy *= 0.994
		var nx: float = x + vx * dt
		var ny: float = y + vy * dt
		var air_t: float = float(fp["life_air"]) + dt

		if side_wrap:
			if nx < 0.0:
				nx += float(width)
			elif nx >= float(width):
				nx -= float(width)
		elif nx < 0.0 or nx >= float(width - 1):
			vx = -vx * 0.45
			nx = clampf(nx, 0.0, float(width - 1))

		if ceiling_solid and ny < 0.0:
			vy = absf(vy) * 0.35
			ny = 0.0

		var landed: bool = false
		if ny >= float(height - 1):
			ny = float(height - 1)
			landed = true
		elif air_t > 0.06:
			var gx: int = clampi(int(nx), 0, width - 1)
			var gy: int = clampi(int(ny), 0, height - 1)
			var hit_id: int = grid[gy * width + gx]
			if hit_id != Elements.Id.EMPTY and Elements.states[hit_id] != Elements.MatterState.GAS:
				landed = true
				nx = clampf(x, 0.0, float(width - 1))
				ny = clampf(y, 0.0, float(height - 1))

		if landed or air_t > 4.2:
			var px: int = clampi(int(round(nx)), 0, width - 1)
			var py: int = clampi(int(round(ny)), 0, height - 1)
			var eid: int = int(fp["id"])
			if grid[py * width + px] == Elements.Id.EMPTY:
				set_cell(px, py, eid, int(fp["aux"]), int(fp["life"]))
			else:
				# Place in nearest open neighbor
				var placed: bool = false
				for r in range(1, 4):
					for ox in [-r, 0, r]:
						for oy in [-r, 0, r]:
							var tx: int = clampi(px + ox, 0, width - 1)
							var ty: int = clampi(py + oy, 0, height - 1)
							if grid[ty * width + tx] == Elements.Id.EMPTY:
								set_cell(tx, ty, eid, int(fp["aux"]), int(fp["life"]))
								placed = true
								break
						if placed:
							break
					if placed:
						break
			# Nitro landing hard explodes!
			if eid == Elements.Id.NITRO and (vx * vx + vy * vy) > 4800.0:
				explode(px, py, 14, 210, true)
			free_pixels.remove_at(fi)
		else:
			fp["x"] = nx; fp["y"] = ny; fp["vx"] = vx; fp["vy"] = vy; fp["life_air"] = air_t
		fi -= 1

	# 4. High-Speed Emissive Firework & Explosion Sparks
	var si: int = fx_sparks.size() - 1
	while si >= 0:
		var sp: Dictionary = fx_sparks[si]
		var age: float = float(sp["age"]) + dt
		var max_age: float = float(sp["max_age"])
		var x: float = float(sp["x"])
		var y: float = float(sp["y"])
		var drag: float = float(sp["drag"])
		var vx: float = (float(sp["vx"]) + wind_acc * 0.55 * dt) * pow(drag, dt * 60.0)
		var vy: float = (float(sp["vy"]) + float(sp["grav"]) * (0.2 if gravity_mode == GravityMode.ZERO_G else 1.0) * dt) * pow(drag, dt * 60.0)
		var nx: float = x + vx * dt
		var ny: float = y + vy * dt

		if age >= max_age or nx < 0.0 or nx >= float(width) or ny < 0.0 or ny >= float(height):
			var sh: int = int(sp["split_hue"])
			if sh >= 0 and nx > 2.0 and nx < float(width - 3) and ny > 2.0 and ny < float(height - 3):
				# Crossette secondary mini-burst!
				var sc: Color = SPARK_PALETTE[sh % SPARK_PALETTE.size()]
				for k in range(8):
					var ang: float = (TAU * float(k)) / 8.0 + _rng.randf_range(-0.1, 0.1)
					_spawn_fx_spark(nx, ny, cos(ang) * 46.0, sin(ang) * 46.0, sc, _rng.randf_range(0.45, 0.78), 1.8, 0.93, 62.0, 0.18, -1, true)
				_emit_sfx("crackle", 0.55)
			fx_sparks.remove_at(si)
		else:
			# Interact with flammable terrain or drop occasional real grid spark!
			var gx: int = clampi(int(nx), 0, width - 1)
			var gy: int = clampi(int(ny), 0, height - 1)
			var tid: int = grid[gy * width + gx]
			if tid != Elements.Id.EMPTY:
				if Elements.flammabilities[tid] > 60:
					_ignite_cell(gx, gy)
				elif Elements.states[tid] == Elements.MatterState.SOLID:
					vy = -vy * 0.35
					vx *= 0.55
					ny = y
			elif float(sp["deposit"]) > 0.0 and _rng.randf() < float(sp["deposit"]) * dt * 7.5:
				var p_idx: int = _nearest_palette_idx(sp["color"] as Color)
				set_cell(gx, gy, Elements.Id.SPARK, p_idx, _rng.randi_range(10, 22))
			sp["px"] = x; sp["py"] = y; sp["x"] = nx; sp["y"] = ny; sp["vx"] = vx; sp["vy"] = vy; sp["age"] = age
		si -= 1

	# 5. Lightning Bolts
	var bi: int = bolts.size() - 1
	while bi >= 0:
		var bl: Dictionary = bolts[bi]
		bl["age"] = float(bl["age"]) + dt
		if float(bl["age"]) >= float(bl["max_age"]):
			bolts.remove_at(bi)
		bi -= 1

	# 6. Shader Shockwave Rings
	var wi: int = shockwaves.size() - 1
	while wi >= 0:
		var sw: Dictionary = shockwaves[wi]
		var age: float = float(sw["age"]) + dt
		var max_age: float = float(sw["max_age"])
		if age >= max_age:
			shockwaves.remove_at(wi)
		else:
			var prog: float = age / max_age
			sw["age"] = age
			sw["radius"] = lerpf(2.0, float(sw["max_radius"]), 1.0 - pow(1.0 - prog, 2.5))
		wi -= 1


func _nearest_palette_idx(c: Color) -> int:
	var best_i: int = 0
	var best_d: float = 999.0
	for i in range(8):
		var p: Color = SPARK_PALETTE[i]
		var d: float = absf(c.r - p.r) + absf(c.g - p.g) + absf(c.b - p.b)
		if d < best_d:
			best_d = d
			best_i = i
	return best_i


# ------------------------------------------------------------------------------
# PER-CELL CELLULAR AUTOMATA RULES
# ------------------------------------------------------------------------------

func _update_cell(idx: int, x: int, y: int, eid: int, grav_dir: int, fall_chance: float) -> void:
	match eid:
		Elements.Id.SAND:
			_step_powder(idx, x, y, eid, grav_dir, fall_chance, false)
		Elements.Id.SOIL:
			_step_soil(idx, x, y, grav_dir, fall_chance)
		Elements.Id.SALT:
			_step_salt(idx, x, y, grav_dir, fall_chance)
		Elements.Id.SNOW:
			_step_snow(idx, x, y, grav_dir, fall_chance)
		Elements.Id.ASH:
			_step_ash(idx, x, y, grav_dir, fall_chance)
		Elements.Id.GUNPOWDER:
			_step_powder(idx, x, y, eid, grav_dir, fall_chance, false)
		Elements.Id.SEED:
			_step_seed(idx, x, y, grav_dir, fall_chance)
		Elements.Id.WATER:
			_step_water(idx, x, y, grav_dir, fall_chance)
		Elements.Id.OIL:
			_step_oil(idx, x, y, grav_dir, fall_chance)
		Elements.Id.LAVA:
			_step_lava(idx, x, y, grav_dir, fall_chance)
		Elements.Id.ACID:
			_step_acid(idx, x, y, grav_dir, fall_chance)
		Elements.Id.CRYO:
			_step_cryo(idx, x, y, grav_dir, fall_chance)
		Elements.Id.NITRO:
			_step_liquid(idx, x, y, eid, grav_dir, fall_chance, 4)
		Elements.Id.METAL:
			_step_metal(idx, x, y)
		Elements.Id.ICE:
			_step_ice(idx, x, y)
		Elements.Id.PLANT:
			_step_plant(idx, x, y)
		Elements.Id.CLONER:
			_step_cloner(idx, x, y)
		Elements.Id.VOID:
			_step_void(idx, x, y)
		Elements.Id.FUSE:
			_step_fuse(idx, x, y)
		Elements.Id.FIRE:
			_step_fire(idx, x, y, grav_dir)
		Elements.Id.EMBER:
			_step_ember(idx, x, y)
		Elements.Id.SMOKE:
			_step_smoke(idx, x, y, grav_dir)
		Elements.Id.STEAM:
			_step_steam(idx, x, y, grav_dir)
		Elements.Id.GAS:
			_step_gas(idx, x, y, grav_dir)
		Elements.Id.SPARK:
			_step_spark(idx, x, y, grav_dir)
		_:
			# Gently relax residual heat/cold toward ambient temperature on solid blocks
			var cur_t: int = temp[idx]
			if cur_t != Elements.AMBIENT_TEMP and _rng.randf() < 0.08:
				if cur_t > Elements.AMBIENT_TEMP:
					temp[idx] = maxi(Elements.AMBIENT_TEMP, cur_t - 1)
				else:
					temp[idx] = mini(Elements.AMBIENT_TEMP, cur_t + 1)
				_wake(x, y)


func _try_wind_drift(idx: int, x: int, y: int, prob: float) -> bool:
	if absf(wind_strength) < 0.08:
		return false
	if _rng.randf() > absf(wind_strength) * prob:
		return false
	var dir: int = 1 if wind_strength > 0.0 else -1
	var nx: int = _wrap_x(x + dir)
	if nx < 0 or nx >= width:
		return false
	var nidx: int = y * width + nx
	if grid[nidx] == Elements.Id.EMPTY:
		_move_to_empty(idx, x, y, nidx, nx, y)
		return true
	return false


func _step_powder(idx: int, x: int, y: int, eid: int, grav_dir: int, fall_chance: float, floaty: bool) -> bool:
	if grav_dir == 0:
		if _try_wind_drift(idx, x, y, 0.28 if floaty else 0.14):
			return true
		if _rng.randf() < 0.08:
			_wake(x, y)
		return false

	if fall_chance < 1.0 and _rng.randf() > fall_chance:
		_wake(x, y)
		return false

	if floaty:
		if _try_wind_drift(idx, x, y, 0.48):
			return true
		if _rng.randf() < 0.35:
			var jx: int = _wrap_x(x + (-1 if _rng.randf() < 0.5 else 1))
			if jx >= 0 and jx < width and grid[y * width + jx] == Elements.Id.EMPTY:
				_move_to_empty(idx, x, y, y * width + jx, jx, y)
				return true

	var ny: int = y + grav_dir
	if ny < 0 or ny >= height:
		return false

	var dens: int = Elements.densities[eid]
	var below: int = ny * width + x
	var bid: int = grid[below]
	if bid == Elements.Id.EMPTY:
		_move_to_empty(idx, x, y, below, x, ny)
		return true
	var bst: int = Elements.states[bid]
	if (bst == Elements.MatterState.LIQUID or bst == Elements.MatterState.GAS) and Elements.densities[bid] < dens:
		# Sink through lighter liquid/gas with slight drag
		if bst == Elements.MatterState.GAS or _rng.randf() < (0.35 if floaty else 0.72):
			_swap(idx, x, y, below, x, ny)
			return true
		_wake(x, y)

	var d1: int = -1 if (_rng.randi() & 1) == 0 else 1
	var d2: int = -d1
	for d in [d1, d2]:
		var nx: int = _wrap_x(x + d)
		if nx < 0 or nx >= width:
			continue
		var diag: int = ny * width + nx
		var did: int = grid[diag]
		if did == Elements.Id.EMPTY:
			_move_to_empty(idx, x, y, diag, nx, ny)
			return true
		var dst: int = Elements.states[did]
		if (dst == Elements.MatterState.LIQUID or dst == Elements.MatterState.GAS) and Elements.densities[did] < dens:
			_swap(idx, x, y, diag, nx, ny)
			return true

	return false


func _step_liquid(idx: int, x: int, y: int, eid: int, grav_dir: int, fall_chance: float, disp: int) -> bool:
	if grav_dir == 0:
		if _try_wind_drift(idx, x, y, 0.25):
			return true
		var rx: int = _wrap_x(x + _rng.randi_range(-1, 1))
		var ry: int = clampi(y + _rng.randi_range(-1, 1), 0, height - 1)
		if rx >= 0 and rx < width and grid[ry * width + rx] == Elements.Id.EMPTY and _rng.randf() < 0.22:
			_move_to_empty(idx, x, y, ry * width + rx, rx, ry)
			return true
		_wake(x, y)
		return false

	if fall_chance < 1.0 and _rng.randf() > fall_chance:
		_wake(x, y)
		return false

	var dens: int = Elements.densities[eid]
	var ny: int = y + grav_dir
	if ny >= 0 and ny < height:
		var below: int = ny * width + x
		var bid: int = grid[below]
		if bid == Elements.Id.EMPTY:
			_move_to_empty(idx, x, y, below, x, ny)
			return true
		var bst: int = Elements.states[bid]
		if (bst == Elements.MatterState.LIQUID or bst == Elements.MatterState.GAS) and Elements.densities[bid] < dens:
			if eid == Elements.Id.WATER and bid == Elements.Id.OIL:
				_trigger_reaction("oil_buoyancy")
			_swap(idx, x, y, below, x, ny)
			return true

		# Diagonally down
		var d1: int = -1 if (_rng.randi() & 1) == 0 else 1
		for d in [d1, -d1]:
			var nx: int = _wrap_x(x + d)
			if nx < 0 or nx >= width:
				continue
			var diag: int = ny * width + nx
			var did: int = grid[diag]
			if did == Elements.Id.EMPTY:
				_move_to_empty(idx, x, y, diag, nx, ny)
				return true
			var dst: int = Elements.states[did]
			if (dst == Elements.MatterState.LIQUID or dst == Elements.MatterState.GAS) and Elements.densities[did] < dens:
				if eid == Elements.Id.WATER and did == Elements.Id.OIL:
					_trigger_reaction("oil_buoyancy")
				_swap(idx, x, y, diag, nx, ny)
				return true

	# Horizontal dispersion flow (check up to `disp` cells for crisp water leveling)
	var hdir: int = -1 if (_rng.randi() & 1) == 0 else 1
	if absf(wind_strength) > 0.15 and _rng.randf() < absf(wind_strength) * 0.45:
		hdir = 1 if wind_strength > 0.0 else -1

	for pass_dir in [hdir, -hdir]:
		var reach_x: int = x
		var can_swap: bool = false
		var swap_x: int = x
		for s in range(1, disp + 1):
			var tx: int = _wrap_x(x + pass_dir * s)
			if tx < 0 or tx >= width:
				break
			var tid: int = grid[y * width + tx]
			if tid == Elements.Id.EMPTY:
				reach_x = tx
				# Prefer stopping early if there's a drop underneath!
				if ny >= 0 and ny < height and grid[ny * width + tx] == Elements.Id.EMPTY:
					break
			elif Elements.states[tid] == Elements.MatterState.LIQUID and Elements.densities[tid] < dens:
				can_swap = true
				swap_x = tx
				break
			else:
				break
		if reach_x != x:
			_move_to_empty(idx, x, y, y * width + reach_x, reach_x, y)
			return true
		if can_swap:
			if eid == Elements.Id.WATER and grid[y * width + swap_x] == Elements.Id.OIL:
				_trigger_reaction("oil_buoyancy")
			_swap(idx, x, y, y * width + swap_x, swap_x, y)
			return true

	return false


func _step_soil(idx: int, x: int, y: int, grav_dir: int, fall_chance: float) -> void:
	var a_val: int = aux[idx]
	if a_val < 128 and _rng.randf() < 0.08:
		# Absorb moisture from adjacent Water or damp Soil
		for ox_oy in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
			var nx: int = x + ox_oy.x
			var ny: int = y + ox_oy.y
			if nx >= 0 and ny >= 0 and nx < width and ny < height:
				var nidx: int = ny * width + nx
				var nid: int = grid[nidx]
				if nid == Elements.Id.WATER:
					aux[idx] = a_val | 128
					_paint_pixel_bytes(idx, x, y, Elements.Id.SOIL, aux[idx], life[idx])
					if _rng.randf() < 0.22:
						set_cell(nx, ny, Elements.Id.EMPTY)
					_wake(x, y)
					pixels_dirty = true
					break
				elif nid == Elements.Id.SOIL and aux[nidx] >= 128 and _rng.randf() < 0.14:
					aux[idx] = a_val | 128
					_paint_pixel_bytes(idx, x, y, Elements.Id.SOIL, aux[idx], life[idx])
					_wake(x, y)
					pixels_dirty = true
					break
	_step_powder(idx, x, y, Elements.Id.SOIL, grav_dir, fall_chance, false)


func _step_salt(idx: int, x: int, y: int, grav_dir: int, fall_chance: float) -> void:
	for ox_oy in [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]:
		var nx: int = x + ox_oy.x
		var ny: int = y + ox_oy.y
		if nx >= 0 and ny >= 0 and nx < width and ny < height:
			var nidx: int = ny * width + nx
			var nid: int = grid[nidx]
			if nid == Elements.Id.ICE and _rng.randf() < 0.09:
				set_cell(nx, ny, Elements.Id.WATER, 0, 128 | _rng.randi_range(0, 31))
				set_cell(x, y, Elements.Id.EMPTY)
				_trigger_reaction("salt_deice")
				return
			elif nid == Elements.Id.WATER and (life[nidx] & 128) == 0 and _rng.randf() < 0.04:
				life[nidx] = life[nidx] | 128
				_paint_pixel_bytes(nidx, nx, ny, Elements.Id.WATER, aux[nidx], life[nidx])
				set_cell(x, y, Elements.Id.EMPTY)
				return
	_step_powder(idx, x, y, Elements.Id.SALT, grav_dir, fall_chance, false)


func _step_snow(idx: int, x: int, y: int, grav_dir: int, fall_chance: float) -> void:
	if _rng.randf() < 0.08:
		for ox_oy in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
			var nx: int = x + ox_oy.x
			var ny: int = y + ox_oy.y
			if nx >= 0 and ny >= 0 and nx < width and ny < height:
				var nid: int = grid[ny * width + nx]
				if nid == Elements.Id.FIRE or nid == Elements.Id.LAVA or nid == Elements.Id.STEAM or nid == Elements.Id.EMBER:
					set_cell(x, y, Elements.Id.WATER)
					return
				if nid == Elements.Id.SALT and _rng.randf() < 0.25:
					set_cell(x, y, Elements.Id.WATER)
					_trigger_reaction("salt_deice")
					return
	_step_powder(idx, x, y, Elements.Id.SNOW, grav_dir, fall_chance * 0.65, true)


func _step_ash(idx: int, x: int, y: int, grav_dir: int, fall_chance: float) -> void:
	if _rng.randf() < 0.14:
		for ox_oy in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
			var nx: int = x + ox_oy.x
			var ny: int = y + ox_oy.y
			if nx >= 0 and ny >= 0 and nx < width and ny < height:
				if grid[ny * width + nx] == Elements.Id.WATER:
					set_cell(x, y, Elements.Id.SOIL, 128 + _rng.randi_range(0, 31))
					if _rng.randf() < 0.45:
						set_cell(nx, ny, Elements.Id.EMPTY)
					_trigger_reaction("ash_compost")
					return
	_step_powder(idx, x, y, Elements.Id.ASH, grav_dir, fall_chance * 0.72, true)


func _step_seed(idx: int, x: int, y: int, grav_dir: int, fall_chance: float) -> void:
	if _step_powder(idx, x, y, Elements.Id.SEED, grav_dir, fall_chance, false):
		return
	# Resting! Check if seated on fertile ground (Soil/Sand/Plant)
	var by: int = clampi(y + 1, 0, height - 1)
	var under: int = grid[by * width + x]
	var near_water: bool = false
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var nx: int = x + dx
			var ny: int = y + dy
			if nx >= 0 and ny >= 0 and nx < width and ny < height:
				var nid: int = grid[ny * width + nx]
				if nid == Elements.Id.WATER or (nid == Elements.Id.SOIL and aux[ny * width + nx] >= 128):
					near_water = true
					break
		if near_water:
			break

	if under == Elements.Id.SOIL or (under == Elements.Id.SAND and near_water):
		var energy: int = maxi(26, life[idx])
		if near_water or _rng.randf() < 0.03:
			set_cell(x, y, Elements.Id.PLANT, _rng.randi_range(0, 31), mini(255, energy + (32 if near_water else 0)))
			_trigger_reaction("sprout_seed")
			_emit_sfx("sprout", 0.7)
		else:
			_wake(x, y)


func _step_water(idx: int, x: int, y: int, grav_dir: int, fall_chance: float) -> void:
	var chg: int = aux[idx]
	if chg > 0:
		if chg >= 6:
			for ox_oy in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				var nx: int = x + ox_oy.x
				var ny: int = y + ox_oy.y
				if nx >= 0 and ny >= 0 and nx < width and ny < height:
					var nidx: int = ny * width + nx
					var nid: int = grid[nidx]
					if (nid == Elements.Id.WATER or nid == Elements.Id.METAL) and aux[nidx] == 0:
						aux[nidx] = 8
						stamp[nidx] = _tick_stamp
						_paint_pixel_bytes(nidx, nx, ny, nid, 8, life[nidx])
						_wake(nx, ny)
					elif Elements.flammabilities[nid] >= 180:
						_ignite_cell(nx, ny)
		aux[idx] = chg - 1
		_paint_pixel_bytes(idx, x, y, Elements.Id.WATER, aux[idx], life[idx])
		_wake(x, y)
		pixels_dirty = true

	_step_liquid(idx, x, y, Elements.Id.WATER, grav_dir, fall_chance, 7)


func _step_oil(idx: int, x: int, y: int, grav_dir: int, fall_chance: float) -> void:
	# Oil floats above water if directly underneath water
	if grav_dir > 0 and y > 0:
		var above: int = (y - 1) * width + x
		if grid[above] == Elements.Id.WATER:
			_swap(idx, x, y, above, x, y - 1)
			_trigger_reaction("oil_buoyancy")
			return
	_step_liquid(idx, x, y, Elements.Id.OIL, grav_dir, fall_chance, 5)


func _step_lava(idx: int, x: int, y: int, grav_dir: int, fall_chance: float) -> void:
	# Subtle magma flicker
	if ((step_index + idx) & 7) == 0:
		aux[idx] = (aux[idx] + _rng.randi_range(1, 9)) & 255
		_paint_pixel_bytes(idx, x, y, Elements.Id.LAVA, aux[idx], life[idx])
		pixels_dirty = true

	# Check thermal interactions with 4-neighbors
	for ox_oy in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		var nx: int = x + ox_oy.x
		var ny: int = y + ox_oy.y
		if nx < 0 or ny < 0 or nx >= width or ny >= height:
			continue
		var nidx: int = ny * width + nx
		var nid: int = grid[nidx]
		if nid == Elements.Id.EMPTY:
			if ox_oy.y == -1 and _rng.randf() < 0.0045:
				set_cell(nx, ny, Elements.Id.FIRE, -1, _rng.randi_range(14, 30))
			continue
		if nid == Elements.Id.WATER:
			set_cell(x, y, Elements.Id.OBSIDIAN)
			set_cell(nx, ny, Elements.Id.STEAM)
			stat_obsidian_forged += 1
			_trigger_reaction("obsidian_quench")
			_emit_sfx("sizzle", 0.75)
			return
		elif nid == Elements.Id.CRYO:
			set_cell(x, y, Elements.Id.OBSIDIAN)
			set_cell(nx, ny, Elements.Id.STEAM)
			stat_obsidian_forged += 1
			_trigger_reaction("obsidian_quench")
			_emit_sfx("sizzle", 0.85)
			return
		elif nid == Elements.Id.ICE or nid == Elements.Id.SNOW:
			set_cell(nx, ny, Elements.Id.WATER if _rng.randf() < 0.6 else Elements.Id.STEAM)
			if _rng.randf() < 0.25:
				set_cell(x, y, Elements.Id.STONE)
				return
		elif nid == Elements.Id.SAND and _rng.randf() < 0.022:
			set_cell(nx, ny, Elements.Id.GLASS)
			stat_glass_forged += 1
			_trigger_reaction("molten_glass")
			_emit_sfx("sizzle", 0.45)
		elif Elements.flammabilities[nid] > 0:
			_ignite_cell(nx, ny)
		temp[nidx] = mini(255, temp[nidx] + 8)

	# Keep lava slowly alive to animate shimmer & radiate heat
	_wake(x, y)
	if (step_index & 1) == 0:
		_step_liquid(idx, x, y, Elements.Id.LAVA, grav_dir, fall_chance, 2)


func _step_acid(idx: int, x: int, y: int, grav_dir: int, fall_chance: float) -> void:
	if ((step_index + idx) & 7) == 0:
		aux[idx] = _rng.randi_range(0, 31)
		_paint_pixel_bytes(idx, x, y, Elements.Id.ACID, aux[idx], life[idx])
		pixels_dirty = true

	var dirs: Array[Vector2i] = [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]
	var d: Vector2i = dirs[_rng.randi_range(0, 3)]
	var nx: int = x + d.x
	var ny: int = y + d.y
	if nx >= 0 and ny >= 0 and nx < width and ny < height:
		var nid: int = grid[ny * width + nx]
		if nid != Elements.Id.EMPTY and nid != Elements.Id.ACID:
			var ares: int = Elements.acid_resist[nid]
			if ares < 255:
				var chance: float = (1.0 - float(ares) / 260.0) * 0.22
				if _rng.randf() < chance:
					if nid == Elements.Id.WATER:
						# Slowly diluted by large water bodies
						if _rng.randf() < 0.15:
							set_cell(x, y, Elements.Id.WATER)
							return
					else:
						set_cell(nx, ny, Elements.Id.GAS if _rng.randf() < 0.16 else (Elements.Id.SMOKE if _rng.randf() < 0.45 else Elements.Id.EMPTY))
						_trigger_reaction("acid_dissolve")
						_emit_sfx("sizzle", 0.5)
						if _rng.randf() < 0.58:
							set_cell(x, y, Elements.Id.EMPTY)
							return
			_wake(x, y)

	_step_liquid(idx, x, y, Elements.Id.ACID, grav_dir, fall_chance, 5)


func _step_cryo(idx: int, x: int, y: int, grav_dir: int, fall_chance: float) -> void:
	for ox_oy in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0)]:
		var nx: int = x + ox_oy.x
		var ny: int = y + ox_oy.y
		if nx < 0 or ny < 0 or nx >= width or ny >= height:
			continue
		var nidx: int = ny * width + nx
		var nid: int = grid[nidx]
		if nid == Elements.Id.WATER and _rng.randf() < 0.24:
			set_cell(nx, ny, Elements.Id.ICE)
			_trigger_reaction("cryo_freeze")
			_emit_sfx("freeze", 0.6)
			if _rng.randf() < 0.35:
				set_cell(x, y, Elements.Id.EMPTY)
				return
		elif nid == Elements.Id.STEAM and _rng.randf() < 0.36:
			set_cell(nx, ny, Elements.Id.SNOW)
			_trigger_reaction("cryo_snow")
			_emit_sfx("freeze", 0.5)
		elif nid == Elements.Id.FIRE or nid == Elements.Id.EMBER:
			set_cell(nx, ny, Elements.Id.SMOKE)
			set_cell(x, y, Elements.Id.STEAM)
			return
		elif nid == Elements.Id.LAVA:
			set_cell(nx, ny, Elements.Id.OBSIDIAN)
			set_cell(x, y, Elements.Id.STEAM)
			stat_obsidian_forged += 1
			_trigger_reaction("obsidian_quench")
			_emit_sfx("sizzle", 0.8)
			return
		temp[nidx] = maxi(4, temp[nidx] - 12)

	# Slowly boils off on contact with open air
	if y > 0 and grid[(y - 1) * width + x] == Elements.Id.EMPTY and _rng.randf() < 0.003:
		var lv: int = life[idx]
		if lv <= 4:
			set_cell(x, y, Elements.Id.EMPTY)
			return
		life[idx] = lv - 4
	_step_liquid(idx, x, y, Elements.Id.CRYO, grav_dir, fall_chance, 6)


func _step_metal(idx: int, x: int, y: int) -> void:
	var chg: int = aux[idx]
	if chg == 0:
		return
	if chg >= 6:
		for dy in range(-1, 2):
			var ny: int = y + dy
			if ny < 0 or ny >= height:
				continue
			for dx in range(-1, 2):
				if dx == 0 and dy == 0:
					continue
				var nx: int = x + dx
				if nx < 0 or nx >= width:
					continue
				var nidx: int = ny * width + nx
				var nid: int = grid[nidx]
				if (nid == Elements.Id.METAL or nid == Elements.Id.WATER) and aux[nidx] == 0:
					aux[nidx] = 8
					stamp[nidx] = _tick_stamp
					_paint_pixel_bytes(nidx, nx, ny, nid, 8, life[nidx])
					_wake(nx, ny)
				elif nid == Elements.Id.FUSE or nid == Elements.Id.TNT or nid == Elements.Id.MORTAR or nid == Elements.Id.GUNPOWDER or nid == Elements.Id.NITRO or nid == Elements.Id.GAS or nid == Elements.Id.OIL:
					_ignite_cell(nx, ny)
	aux[idx] = chg - 1
	_paint_pixel_bytes(idx, x, y, Elements.Id.METAL, aux[idx], life[idx])
	_wake(x, y)
	pixels_dirty = true


func _step_ice(idx: int, x: int, y: int) -> void:
	var t: int = temp[idx]
	if t > 118 and _rng.randf() < 0.06:
		set_cell(x, y, Elements.Id.WATER)
		return
	for ox_oy in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		var nx: int = x + ox_oy.x
		var ny: int = y + ox_oy.y
		if nx >= 0 and ny >= 0 and nx < width and ny < height:
			var nid: int = grid[ny * width + nx]
			if nid == Elements.Id.FIRE or nid == Elements.Id.EMBER or nid == Elements.Id.STEAM or nid == Elements.Id.LAVA:
				if _rng.randf() < 0.14:
					set_cell(x, y, Elements.Id.WATER)
					return
				_wake(x, y)


func _step_plant(idx: int, x: int, y: int) -> void:
	var energy: int = life[idx]
	# Drink nearby Water or absorb moisture from damp Soil
	if energy < 48 and _rng.randf() < 0.14:
		for dy in range(-1, 2):
			var ny: int = y + dy
			if ny < 0 or ny >= height:
				continue
			for dx in range(-1, 2):
				var nx: int = x + dx
				if nx < 0 or nx >= width:
					continue
				var nidx: int = ny * width + nx
				var nid: int = grid[nidx]
				if nid == Elements.Id.WATER:
					set_cell(nx, ny, Elements.Id.EMPTY)
					energy = mini(200, energy + 28)
					life[idx] = energy
					_paint_pixel_bytes(idx, x, y, Elements.Id.PLANT, aux[idx], energy)
					_wake(x, y)
					pixels_dirty = true
					break
				elif nid == Elements.Id.PLANT and life[nidx] > energy + 10:
					var transfer: int = (life[nidx] - energy) >> 1
					life[nidx] -= transfer
					energy += transfer
					life[idx] = energy
					_wake(x, y)
					break

	if energy <= 3:
		return

	_wake(x, y)
	if _rng.randf() > 0.09:
		return

	# Grow organically upward & branch sideways (avoid clumping into ugly solid blobs)
	var dirs: Array[Vector2i] = [
		Vector2i(0, -1), Vector2i(0, -1), Vector2i(0, -1),
		Vector2i(-1, -1), Vector2i(1, -1),
		Vector2i(-1, 0), Vector2i(1, 0),
	]
	var d: Vector2i = dirs[_rng.randi_range(0, dirs.size() - 1)]
	var gx: int = x + d.x
	var gy: int = y + d.y
	if gx < 1 or gy < 2 or gx >= width - 1 or gy >= height - 1:
		return
	if grid[gy * width + gx] != Elements.Id.EMPTY:
		return

	# Count neighboring plant cells around target so branches stay airy and lacy!
	var p_nbrs: int = 0
	for ny in range(gy - 1, gy + 2):
		for nx in range(gx - 1, gx + 2):
			var tid: int = grid[ny * width + nx]
			if tid == Elements.Id.PLANT or tid == Elements.Id.BLOSSOM:
				p_nbrs += 1
	if p_nbrs > 2:
		life[idx] = maxi(0, energy - 2)
		return

	if energy <= 10 and d.y <= 0 and _rng.randf() < 0.34:
		# Bloom a vibrant glowing flower petal!
		set_cell(gx, gy, Elements.Id.BLOSSOM)
		life[idx] = 0
		_trigger_reaction("blossom_bloom")
		_emit_sfx("sprout", 0.45)
	else:
		var child_e: int = maxi(0, energy - _rng.randi_range(4, 9))
		set_cell(gx, gy, Elements.Id.PLANT, _rng.randi_range(0, 63), child_e)
		life[idx] = maxi(0, energy - _rng.randi_range(8, 15))
		_paint_pixel_bytes(idx, x, y, Elements.Id.PLANT, aux[idx], life[idx])
		pixels_dirty = true


func _step_cloner(idx: int, x: int, y: int) -> void:
	var target: int = aux[idx]
	if target == 0:
		for ox_oy in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
			var nx: int = x + ox_oy.x
			var ny: int = y + ox_oy.y
			if nx >= 0 and ny >= 0 and nx < width and ny < height:
				var nid: int = grid[ny * width + nx]
				if nid != Elements.Id.EMPTY and nid != Elements.Id.CLONER and nid != Elements.Id.VOID:
					aux[idx] = nid
					_paint_pixel_bytes(idx, x, y, Elements.Id.CLONER, nid, 0)
					_wake(x, y)
					pixels_dirty = true
					return
		return

	_wake(x, y)
	if _rng.randf() > 0.22:
		return
	var emit_dirs: Array[Vector2i] = [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]
	if Elements.states[target] == Elements.MatterState.GAS:
		emit_dirs = [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0)]
	for d in emit_dirs:
		var nx: int = x + d.x
		var ny: int = y + d.y
		if nx >= 0 and ny >= 0 and nx < width and ny < height:
			if grid[ny * width + nx] == Elements.Id.EMPTY:
				set_cell(nx, ny, target)
				return


func _step_void(_idx: int, x: int, y: int) -> void:
	for dy in range(-1, 2):
		var ny: int = y + dy
		if ny < 0 or ny >= height:
			continue
		for dx in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
			var nx: int = x + dx
			if nx < 0 or nx >= width:
				continue
			var nid: int = grid[ny * width + nx]
			if nid != Elements.Id.EMPTY and nid != Elements.Id.VOID and nid != Elements.Id.CLONER:
				set_cell(nx, ny, Elements.Id.EMPTY)
				_wake(x, y)


func _step_fuse(idx: int, x: int, y: int) -> void:
	if aux[idx] != 1:
		return
	_wake(x, y)
	var lv: int = life[idx]
	if lv > 0:
		life[idx] = lv - 1
		if _rng.randf() < 0.35:
			_spawn_fx_spark(float(x), float(y), _rng.randf_range(-28, 28), _rng.randf_range(-38, -8), Color("#FFE066"), 0.20, 1.5, 0.90, 90.0)
		return

	# Propagate steadily to adjacent fuse & trigger payloads!
	for dy in range(-2, 3):
		var ny: int = y + dy
		if ny < 0 or ny >= height:
			continue
		for dx in range(-2, 3):
			if dx == 0 and dy == 0:
				continue
			var nx: int = x + dx
			if nx < 0 or nx >= width:
				continue
			var nidx: int = ny * width + nx
			var nid: int = grid[nidx]
			if nid == Elements.Id.FUSE and aux[nidx] == 0 and absi(dx) <= 1 and absi(dy) <= 1:
				aux[nidx] = 1
				life[nidx] = 3 # smooth visible burn speed!
				_paint_pixel_bytes(nidx, nx, ny, Elements.Id.FUSE, 1, 3)
				_wake(nx, ny)
				_emit_sfx("fuse", 0.55)
			elif nid == Elements.Id.MORTAR or nid == Elements.Id.TNT or nid == Elements.Id.GUNPOWDER or nid == Elements.Id.NITRO or nid == Elements.Id.OIL or nid == Elements.Id.GAS:
				_ignite_cell(nx, ny)
	set_cell(x, y, Elements.Id.SPARK if _rng.randf() < 0.35 else (Elements.Id.ASH if _rng.randf() < 0.25 else Elements.Id.EMPTY), 0, 12)


func _step_fire(idx: int, x: int, y: int, grav_dir: int) -> void:
	var lv: int = life[idx]
	if lv <= 2:
		if _rng.randf() < 0.22:
			set_cell(x, y, Elements.Id.SMOKE, -1, _rng.randi_range(45, 95))
		else:
			set_cell(x, y, Elements.Id.EMPTY)
		return
	lv -= _rng.randi_range(1, 3)
	life[idx] = lv
	_paint_pixel_bytes(idx, x, y, Elements.Id.FIRE, aux[idx], lv)
	pixels_dirty = true

	# Check neighbors for ignition or extinguishing
	for ox_oy in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
		var nx: int = x + ox_oy.x
		var ny: int = y + ox_oy.y
		if nx < 0 or ny < 0 or nx >= width or ny >= height:
			continue
		var nidx: int = ny * width + nx
		var nid: int = grid[nidx]
		if nid == Elements.Id.WATER:
			set_cell(x, y, Elements.Id.STEAM)
			if _rng.randf() < 0.36:
				set_cell(nx, ny, Elements.Id.STEAM)
			_trigger_reaction("steam_boil")
			_emit_sfx("sizzle", 0.45)
			return
		elif nid == Elements.Id.CRYO:
			set_cell(x, y, Elements.Id.SMOKE)
			return
		var flam: int = Elements.flammabilities[nid]
		if flam > 0 and _rng.randi_range(0, 255) < (flam >> 2) + 8:
			_ignite_cell(nx, ny)

	# Rise with turbulent dance
	var up_dir: int = -1 if grav_dir >= 0 else 1
	var jx: int = _rng.randi_range(-1, 1)
	if absf(wind_strength) > 0.1 and _rng.randf() < absf(wind_strength) * 0.65:
		jx = 1 if wind_strength > 0.0 else -1
	var nx: int = _wrap_x(x + jx)
	var ny: int = y + (up_dir if _rng.randf() < 0.78 else 0)
	if ny < 0 or ny >= height:
		if not ceiling_solid and ny < 0:
			set_cell(x, y, Elements.Id.EMPTY)
		else:
			_wake(x, y)
		return
	if nx >= 0 and nx < width:
		var nidx: int = ny * width + nx
		var nid: int = grid[nidx]
		if nid == Elements.Id.EMPTY:
			_move_to_empty(idx, x, y, nidx, nx, ny)
			return
		elif nid == Elements.Id.SMOKE or nid == Elements.Id.STEAM:
			_swap(idx, x, y, nidx, nx, ny)
			return
	_wake(x, y)


func _step_ember(idx: int, x: int, y: int) -> void:
	var lv: int = life[idx]
	if lv <= 1:
		set_cell(x, y, Elements.Id.ASH if _rng.randf() < 0.55 else Elements.Id.EMPTY)
		return
	life[idx] = lv - 1
	_paint_pixel_bytes(idx, x, y, Elements.Id.EMBER, aux[idx], lv - 1)
	_wake(x, y)
	pixels_dirty = true

	if y > 0 and grid[(y - 1) * width + x] == Elements.Id.EMPTY and _rng.randf() < 0.14:
		set_cell(x, y - 1, Elements.Id.FIRE, -1, _rng.randi_range(16, 36))

	if _rng.randf() < 0.12:
		var d: Vector2i = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)][_rng.randi_range(0, 3)]
		var nx: int = x + d.x
		var ny: int = y + d.y
		if nx >= 0 and ny >= 0 and nx < width and ny < height:
			var nid: int = grid[ny * width + nx]
			if nid == Elements.Id.WATER:
				set_cell(x, y, Elements.Id.ASH)
				set_cell(nx, ny, Elements.Id.STEAM)
				_trigger_reaction("steam_boil")
			elif Elements.flammabilities[nid] > 0 and _rng.randi_range(0, 255) < (Elements.flammabilities[nid] >> 2):
				_ignite_cell(nx, ny)


func _step_smoke(idx: int, x: int, y: int, grav_dir: int) -> void:
	var lv: int = life[idx]
	if lv <= 1:
		set_cell(x, y, Elements.Id.EMPTY)
		return
	if _rng.randf() < 0.55:
		life[idx] = lv - 1
		albedo_bytes[idx * 4 + 3] = clampi(lv + 36, 38, 172)
		pixels_dirty = true
	_step_gas_motion(idx, x, y, grav_dir, 0.52)


func _step_steam(idx: int, x: int, y: int, grav_dir: int) -> void:
	var lv: int = life[idx]
	var near_top: bool = (y <= 14 and grav_dir >= 0) or (y >= height - 15 and grav_dir < 0)
	if near_top:
		if _rng.randf() < 0.018 or lv <= 2:
			# Real water cycle: condense back into falling rain droplet!
			set_cell(x, y, Elements.Id.WATER)
			stat_rain_condensed += 1
			_trigger_reaction("rain_cycle")
			return
	if lv > 2 and _rng.randf() < (0.85 if near_top else 0.25):
		life[idx] = lv - 1
	elif lv <= 2:
		if _rng.randf() < 0.45:
			set_cell(x, y, Elements.Id.WATER)
			stat_rain_condensed += 1
			_trigger_reaction("rain_cycle")
		else:
			set_cell(x, y, Elements.Id.EMPTY)
		return
	_step_gas_motion(idx, x, y, grav_dir, 0.68)


func _step_gas(idx: int, x: int, y: int, grav_dir: int) -> void:
	_step_gas_motion(idx, x, y, grav_dir, 0.48)


func _step_gas_motion(idx: int, x: int, y: int, grav_dir: int, rise_prob: float) -> void:
	var up_dir: int = -1 if grav_dir >= 0 else 1
	if grav_dir == 0:
		up_dir = _rng.randi_range(-1, 1)
	var dx: int = _rng.randi_range(-1, 1)
	if absf(wind_strength) > 0.08 and _rng.randf() < absf(wind_strength) * 0.72:
		dx = 1 if wind_strength > 0.0 else -1
	var dy: int = up_dir if _rng.randf() < rise_prob else 0
	var nx: int = _wrap_x(x + dx)
	var ny: int = y + dy

	if ny < 0 or ny >= height:
		if not ceiling_solid and ny < 0:
			set_cell(x, y, Elements.Id.EMPTY)
			return
		ny = y

	if nx >= 0 and nx < width:
		var nidx: int = ny * width + nx
		var nid: int = grid[nidx]
		if nid == Elements.Id.EMPTY:
			_move_to_empty(idx, x, y, nidx, nx, ny)
			return
		elif Elements.states[nid] == Elements.MatterState.LIQUID and dy == up_dir and _rng.randf() < 0.4:
			_swap(idx, x, y, nidx, nx, ny)
			return
	_wake(x, y)


func _step_spark(idx: int, x: int, y: int, grav_dir: int) -> void:
	var lv: int = life[idx]
	if lv <= 1:
		set_cell(x, y, Elements.Id.EMPTY)
		return
	life[idx] = lv - 1
	_paint_pixel_bytes(idx, x, y, Elements.Id.SPARK, aux[idx], lv - 1)
	pixels_dirty = true

	# Check ignition on neighbors
	for ox_oy in [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]:
		var nx: int = x + ox_oy.x
		var ny: int = y + ox_oy.y
		if nx >= 0 and ny >= 0 and nx < width and ny < height:
			var nid: int = grid[ny * width + nx]
			if Elements.flammabilities[nid] > 90:
				_ignite_cell(nx, ny)
			elif nid == Elements.Id.METAL and aux[ny * width + nx] == 0 and _rng.randf() < 0.25:
				_energize_cell(nx, ny)

	var dy: int = (1 if grav_dir >= 0 else -1) if _rng.randf() < 0.55 else 0
	var dx: int = _rng.randi_range(-1, 1)
	if absf(wind_strength) > 0.15 and _rng.randf() < absf(wind_strength) * 0.5:
		dx = 1 if wind_strength > 0.0 else -1
	var nx: int = _wrap_x(x + dx)
	var ny: int = clampi(y + dy, 0, height - 1)
	if nx >= 0 and nx < width and grid[ny * width + nx] == Elements.Id.EMPTY:
		_move_to_empty(idx, x, y, ny * width + nx, nx, ny)
	else:
		_wake(x, y)


func _ignite_cell(x: int, y: int) -> void:
	var idx: int = y * width + x
	var eid: int = grid[idx]
	match eid:
		Elements.Id.OIL:
			set_cell(x, y, Elements.Id.FIRE, -1, _rng.randi_range(44, 68))
			_trigger_reaction("oil_inferno")
			_emit_sfx("fire", 0.65)
		Elements.Id.WOOD:
			set_cell(x, y, Elements.Id.EMBER, -1, _rng.randi_range(85, 165))
			_emit_sfx("fire", 0.4)
		Elements.Id.PLANT, Elements.Id.BLOSSOM, Elements.Id.SEED:
			set_cell(x, y, Elements.Id.EMBER if _rng.randf() < 0.35 else Elements.Id.FIRE, -1, _rng.randi_range(26, 52))
			_trigger_reaction("wildfire")
			_emit_sfx("fire", 0.5)
		Elements.Id.FUSE:
			if aux[idx] == 0:
				aux[idx] = 1
				life[idx] = 3
				_paint_pixel_bytes(idx, x, y, Elements.Id.FUSE, 1, 3)
				_wake(x, y)
				_emit_sfx("fuse", 0.65)
		Elements.Id.GUNPOWDER:
			_trigger_reaction("gunpowder_pop")
			explode(x, y, 7, 92, false)
		Elements.Id.GAS:
			_trigger_reaction("gas_flash")
			# Rapid flash-wave blast across methane pocket!
			set_cell(x, y, Elements.Id.FIRE, -1, _rng.randi_range(34, 58))
			for dy in range(-4, 5):
				for dx in range(-4, 5):
					if dx * dx + dy * dy <= 16:
						var px: int = x + dx
						var py: int = y + dy
						if px >= 0 and py >= 0 and px < width and py < height:
							if grid[py * width + px] == Elements.Id.GAS:
								set_cell(px, py, Elements.Id.FIRE, -1, _rng.randi_range(30, 56))
			pending_shake = maxf(pending_shake, 2.8)
			_emit_sfx("pop", 0.85)
		Elements.Id.TNT:
			set_cell(x, y, Elements.Id.EMPTY)
			explode(x, y, 16, 225, true)
		Elements.Id.NITRO:
			set_cell(x, y, Elements.Id.EMPTY)
			explode(x, y, 18, 240, true)
		Elements.Id.MORTAR:
			_fire_mortar_at(x, y)


func recount_stats() -> void:
	var tot: int = 0
	var fl: int = 0
	var oi: int = 0
	var wa: int = 0
	for i in range(cell_count):
		var eid: int = grid[i]
		if eid == Elements.Id.EMPTY:
			continue
		tot += 1
		if eid == Elements.Id.PLANT or eid == Elements.Id.BLOSSOM:
			fl += 1
		elif eid == Elements.Id.OIL:
			oi += 1
		elif eid == Elements.Id.WATER:
			wa += 1
	total_particles = tot
	count_flora = fl
	count_oil = oi
	count_water = wa


# ------------------------------------------------------------------------------
# BUILT-IN HAND-CRAFTED PLAYABLE SCENE PRESETS (8 SCENES + MENU DIORAMA)
# ------------------------------------------------------------------------------

func _fill_rect(x0: int, y0: int, x1: int, y1: int, eid: int, custom_aux: int = -1, custom_life: int = -1) -> void:
	var ax0: int = clampi(mini(x0, x1), 0, width - 1)
	var ax1: int = clampi(maxi(x0, x1), 0, width - 1)
	var ay0: int = clampi(mini(y0, y1), 0, height - 1)
	var ay1: int = clampi(maxi(y0, y1), 0, height - 1)
	for y in range(ay0, ay1 + 1):
		for x in range(ax0, ax1 + 1):
			set_cell(x, y, eid, custom_aux, custom_life)


func _fill_circle(cx: int, cy: int, rad: int, eid: int, custom_aux: int = -1) -> void:
	var r2: int = rad * rad
	for dy in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			if dx * dx + dy * dy <= r2:
				set_cell(cx + dx, cy + dy, eid, custom_aux)


func _draw_thick_line(x0: int, y0: int, x1: int, y1: int, rad: int, eid: int, custom_aux: int = -1) -> void:
	var dist: float = sqrt(float((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0)))
	var steps: int = maxi(1, int(ceil(dist * 1.5)))
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var px: int = int(round(lerpf(float(x0), float(x1), t)))
		var py: int = int(round(lerpf(float(y0), float(y1), t)))
		_fill_circle(px, py, rad, eid, custom_aux)


func load_preset(preset_id: String, save_undo: bool = false) -> void:
	clear(save_undo)
	current_preset_id = preset_id
	gravity_mode = GravityMode.NORMAL
	wind_strength = 0.0

	match preset_id:
		"terrarium":
			_preset_terrarium()
		"fireworks_castle":
			_preset_fireworks_castle()
		"volcano":
			_preset_volcano()
		"oil_rig":
			_preset_oil_rig()
		"acid_lab":
			_preset_acid_lab()
		"hourglass":
			_preset_hourglass()
		"circuit_cannon":
			_preset_circuit_cannon()
		"menu_diorama":
			_preset_menu_diorama()
		_:
			current_preset_id = "blank"

	wake_all()
	recount_stats()


func _preset_terrarium() -> void:
	var w: int = width
	var h: int = height
	# Rolling stone bedrock & valley basin
	for x in range(w):
		var nx: float = float(x) / float(w)
		var ridge: float = 0.78 - 0.22 * exp(-pow((nx - 0.14) * 5.2, 2.0)) - 0.16 * exp(-pow((nx - 0.86) * 4.8, 2.0)) + 0.10 * exp(-pow((nx - 0.52) * 4.6, 2.0))
		var top_y: int = int(ridge * float(h))
		for y in range(top_y, h):
			set_cell(x, y, Elements.Id.STONE)
		# Fertile soil blanket on hills
		if nx < 0.36 or nx > 0.66:
			var soil_h: int = 8 + int(sin(nx * 24.0) * 3.0)
			for y in range(top_y - soil_h, top_y):
				set_cell(x, y, Elements.Id.SOIL, 128 + _rng.randi_range(0, 28) if y > top_y - 5 else _rng.randi_range(0, 48))
		else:
			# Sandy pond bed
			for y in range(top_y - 4, top_y):
				set_cell(x, y, Elements.Id.SAND)

	# Clear crystal pond in the valley
	var water_line: int = int(float(h) * 0.76)
	for x in range(int(w * 0.28), int(w * 0.74)):
		for y in range(water_line, h):
			if grid[y * w + x] == Elements.Id.EMPTY:
				set_cell(x, y, Elements.Id.WATER)

	# Upper rocky waterfall shelf with endless Water Cloner
	_draw_thick_line(14, int(h * 0.30), int(w * 0.24), int(h * 0.36), 3, Elements.Id.STONE)
	_fill_rect(14, int(h * 0.22), 18, int(h * 0.28), Elements.Id.STONE)
	_fill_rect(20, int(h * 0.25), 24, int(h * 0.26), Elements.Id.CLONER, Elements.Id.WATER)

	# Middle stepping stone island with mossy soil & mini garden
	_draw_thick_line(int(w * 0.36), int(h * 0.48), int(w * 0.52), int(h * 0.46), 3, Elements.Id.STONE)
	for x in range(int(w * 0.38), int(w * 0.51)):
		_fill_rect(x, int(h * 0.42), x, int(h * 0.44), Elements.Id.SOIL, 144)

	# Right snowy mountain peak
	for x in range(int(w * 0.79), int(w * 0.94)):
		for y in range(int(h * 0.46), int(h * 0.62)):
			if grid[y * w + x] == Elements.Id.EMPTY and y + 1 < h and grid[(y + 1) * w + x] != Elements.Id.EMPTY:
				_fill_rect(x, y - 3, x, y, Elements.Id.SNOW)
				break

	# Pre-sprouted lush trees & flowers + falling seeds
	for sx in [int(w * 0.14), int(w * 0.24), int(w * 0.44), int(w * 0.72), int(w * 0.80)]:
		for y in range(20, h - 10):
			if grid[y * w + sx] == Elements.Id.SOIL:
				for stem in range(1, 9):
					set_cell(sx, y - stem, Elements.Id.PLANT, _rng.randi_range(0, 31), 58)
				set_cell(sx - 2, y - 6, Elements.Id.PLANT, 12, 48)
				set_cell(sx + 2, y - 7, Elements.Id.PLANT, 22, 48)
				set_cell(sx, y - 9, Elements.Id.BLOSSOM)
				break

	# Tiny void overflow drain at far bottom corners to prevent flooding
	_fill_rect(int(w * 0.50), h - 2, int(w * 0.54), h - 1, Elements.Id.VOID)

	# Floating wood footbridge over the pond
	_draw_thick_line(int(w * 0.31), water_line - 4, int(w * 0.69), water_line - 4, 1, Elements.Id.WOOD)


func _preset_fireworks_castle() -> void:
	var w: int = width
	var h: int = height
	var floor_y: int = h - 14
	# Ground + water moat
	_fill_rect(0, floor_y, w - 1, h - 1, Elements.Id.STONE)
	_fill_rect(int(w * 0.14), floor_y, int(w * 0.26), floor_y + 7, Elements.Id.WATER)
	_fill_rect(int(w * 0.74), floor_y, int(w * 0.86), floor_y + 7, Elements.Id.WATER)

	# Central keep & twin battlements
	var cx: int = w / 2
	_fill_rect(cx - 46, floor_y - 24, cx + 46, floor_y - 1, Elements.Id.STONE)
	_fill_rect(cx - 38, floor_y - 18, cx + 38, floor_y - 5, Elements.Id.EMPTY) # hollow chamber
	# Gunpowder & TNT salute room inside keep
	_fill_rect(cx - 12, floor_y - 9, cx + 12, floor_y - 5, Elements.Id.GUNPOWDER)
	_fill_rect(cx - 4, floor_y - 14, cx + 4, floor_y - 10, Elements.Id.TNT)

	# Left & Right tall towers
	for side in [-1, 1]:
		var tx: int = cx + side * 42
		_fill_rect(tx - 10, floor_y - 44, tx + 10, floor_y - 1, Elements.Id.STONE)
		_fill_rect(tx - 12, floor_y - 47, tx + 12, floor_y - 44, Elements.Id.WOOD)
		# Crenellations
		for m in range(-12, 13, 6):
			_fill_rect(tx + m, floor_y - 51, tx + m + 2, floor_y - 48, Elements.Id.STONE)

	# Center crown platform
	_fill_rect(cx - 18, floor_y - 34, cx + 18, floor_y - 25, Elements.Id.STONE)
	_fill_rect(cx - 20, floor_y - 36, cx + 20, floor_y - 34, Elements.Id.WOOD)

	# Place 9 vibrant Mortar batteries across ground flanks, towers & crown!
	var mortars: Array[Vector3i] = [
		Vector3i(int(w * 0.08), floor_y - 3, 2),
		Vector3i(cx - 48, floor_y - 49, 1),
		Vector3i(cx - 36, floor_y - 49, 0),
		Vector3i(cx - 14, floor_y - 38, 3),
		Vector3i(cx, floor_y - 38, 4),
		Vector3i(cx + 14, floor_y - 38, 5),
		Vector3i(cx + 36, floor_y - 49, 0),
		Vector3i(cx + 48, floor_y - 49, 6),
		Vector3i(int(w * 0.92), floor_y - 3, 2),
	]
	for mp in mortars:
		_fill_rect(mp.x - 1, mp.y - 1, mp.x + 1, mp.y + 1, Elements.Id.MORTAR, mp.z)

	# Outer flank platforms
	_fill_rect(int(w * 0.04), floor_y - 2, int(w * 0.13), floor_y - 1, Elements.Id.WOOD)
	_fill_rect(int(w * 0.87), floor_y - 2, int(w * 0.96), floor_y - 1, Elements.Id.WOOD)

	# Connected braided Fuse network spanning from left starter tail to every mortar!
	_draw_thick_line(int(w * 0.04), floor_y - 3, int(w * 0.08), floor_y - 3, 0, Elements.Id.FUSE)
	_draw_thick_line(int(w * 0.09), floor_y - 3, cx - 52, floor_y - 3, 0, Elements.Id.FUSE) # bridge fuse across moat
	_draw_thick_line(cx - 52, floor_y - 3, cx - 52, floor_y - 49, 0, Elements.Id.FUSE)
	_draw_thick_line(cx - 52, floor_y - 49, cx - 32, floor_y - 49, 0, Elements.Id.FUSE)
	_draw_thick_line(cx - 32, floor_y - 49, cx - 18, floor_y - 38, 0, Elements.Id.FUSE)
	_draw_thick_line(cx - 18, floor_y - 38, cx + 18, floor_y - 38, 0, Elements.Id.FUSE)
	_draw_thick_line(cx + 18, floor_y - 38, cx + 32, floor_y - 49, 0, Elements.Id.FUSE)
	_draw_thick_line(cx + 32, floor_y - 49, cx + 52, floor_y - 49, 0, Elements.Id.FUSE)
	_draw_thick_line(cx + 52, floor_y - 49, cx + 52, floor_y - 3, 0, Elements.Id.FUSE)
	_draw_thick_line(cx + 52, floor_y - 3, int(w * 0.92), floor_y - 3, 0, Elements.Id.FUSE)
	# Drop fuse inside central TNT salute room (delayed finale!)
	_draw_thick_line(cx + 22, floor_y - 38, cx + 22, floor_y - 8, 0, Elements.Id.FUSE)
	_draw_thick_line(cx + 22, floor_y - 8, cx + 10, floor_y - 8, 0, Elements.Id.FUSE)

	# Light-me wood torch stand on far left (starts dormant OR user drops a spark — wait: let's launch 2 welcome fireworks!)
	spawn_firework(float(cx - 28), float(floor_y - 40), 1, 0)
	spawn_firework(float(cx + 28), float(floor_y - 40), 2, 2)


func _preset_volcano() -> void:
	var w: int = width
	var h: int = height
	var vx: int = int(w * 0.42)
	var peak_y: int = int(h * 0.34)
	# Seafloor & sloping volcanic cone
	for x in range(w):
		var dist: float = absf(float(x - vx))
		var cone: float = float(h - 14) - 82.0 * exp(-pow(dist / 42.0, 1.75))
		var sy: int = clampi(int(cone), peak_y, h - 10)
		for y in range(sy, h):
			var mat: int = Elements.Id.OBSIDIAN if (dist < 16.0 and _rng.randf() < 0.45) else Elements.Id.STONE
			set_cell(x, y, mat)

	# Carve magma conduit & caldera bowl
	for y in range(peak_y - 2, h - 24):
		var half_w: int = 8 if y < peak_y + 14 else (5 if y < h - 48 else 14)
		_fill_rect(vx - half_w, y, vx + half_w, y, Elements.Id.LAVA if y > peak_y + 6 else Elements.Id.EMPTY)

	# Slow Lava emitter deep inside the caldera
	_fill_rect(vx - 2, peak_y + 16, vx + 2, peak_y + 17, Elements.Id.CLONER, Elements.Id.LAVA)

	# Golden sand beach on right slope (lava turns sand to glass!)
	for x in range(int(w * 0.56), int(w * 0.72)):
		for y in range(20, h - 10):
			if grid[y * w + x] == Elements.Id.STONE:
				_fill_rect(x, y - 7, x, y - 1, Elements.Id.SAND)
				break

	# Deep blue ocean on the right
	var sea_y: int = h - 38
	for x in range(int(w * 0.62), w):
		for y in range(sea_y, h):
			if grid[y * w + x] == Elements.Id.EMPTY:
				set_cell(x, y, Elements.Id.WATER)

	# Left dark oil cove!
	for x in range(0, int(w * 0.24)):
		for y in range(h - 32, h):
			if grid[y * w + x] == Elements.Id.EMPTY:
				set_cell(x, y, Elements.Id.WATER if y > h - 22 else Elements.Id.OIL)


func _preset_oil_rig() -> void:
	var w: int = width
	var h: int = height
	var floor_h: int = maxi(8, int(h * 0.08))
	var water_top: int = int(h * 0.70)
	var oil_top: int = int(h * 0.62)
	var deck_y: int = int(h * 0.54)
	var tower_top: int = int(h * 0.28)
	var dome_cy: int = int(h * 0.34)
	var dome_rx: int = maxi(20, int(w * 0.125))
	var dome_ry: int = maxi(14, int(h * 0.165))

	_fill_rect(0, h - floor_h, w - 1, h - 1, Elements.Id.STONE)

	# Deep ocean Water topped with a thick floating Oil slick!
	_fill_rect(0, water_top, w - 1, h - floor_h - 1, Elements.Id.WATER)
	_fill_rect(0, oil_top, w - 1, water_top - 1, Elements.Id.OIL)

	# Offshore wooden & steel derrick rig
	var rx: int = w >> 1
	var half_deck: int = maxi(22, int(w * 0.13))
	_fill_rect(rx - half_deck, deck_y, rx + half_deck, deck_y + 3, Elements.Id.METAL)
	_fill_rect(rx - half_deck + 4, deck_y + 4, rx - half_deck + 8, h - floor_h - 1, Elements.Id.METAL)
	_fill_rect(rx + half_deck - 8, deck_y + 4, rx + half_deck - 4, h - floor_h - 1, Elements.Id.METAL)
	_fill_rect(rx - 2, deck_y + 4, rx + 2, h - floor_h - 1, Elements.Id.WOOD)

	# Upper wooden tower frame
	var tw_b: int = maxi(12, int(w * 0.07))
	var tw_t: int = maxi(4, int(w * 0.025))
	_draw_thick_line(rx - tw_b, deck_y - 1, rx - tw_t, tower_top, 1, Elements.Id.WOOD)
	_draw_thick_line(rx + tw_b, deck_y - 1, rx + tw_t, tower_top, 1, Elements.Id.WOOD)
	var mid1_y: int = int(lerpf(float(deck_y), float(tower_top), 0.36))
	var mid2_y: int = int(lerpf(float(deck_y), float(tower_top), 0.68))
	_fill_rect(rx - int(tw_b * 0.78), mid1_y, rx + int(tw_b * 0.78), mid1_y + 2, Elements.Id.WOOD)
	_fill_rect(rx - int(tw_b * 0.56), mid2_y, rx + int(tw_b * 0.56), mid2_y + 2, Elements.Id.WOOD)
	# Barrels of TNT on deck
	_fill_rect(rx - half_deck + 10, deck_y - 6, rx - half_deck + 15, deck_y - 1, Elements.Id.TNT)
	_fill_rect(rx + half_deck - 15, deck_y - 6, rx + half_deck - 10, deck_y - 1, Elements.Id.TNT)

	# Glass dome trapping flammable Methane Gas pocket above!
	for deg in range(180, 361, 2):
		var a: float = deg_to_rad(float(deg))
		var gx: int = rx + int(cos(a) * float(dome_rx))
		var gy: int = dome_cy + int(sin(a) * float(dome_ry))
		_fill_circle(gx, gy, 1, Elements.Id.GLASS)
	for py in range(maxi(2, dome_cy - dome_ry + 2), mini(h - 1, dome_cy)):
		for px in range(maxi(1, rx - dome_rx + 3), mini(w - 1, rx + dome_rx - 2)):
			var dx: float = float(px - rx) / maxf(1.0, float(dome_rx - 3))
			var dy: float = float(py - dome_cy) / maxf(1.0, float(dome_ry - 3))
			if dx * dx + dy * dy < 0.85 and grid[py * w + px] == Elements.Id.EMPTY:
				set_cell(px, py, Elements.Id.GAS)

	# Inviting Fuse leading from left shore ledge right down into the oil slick
	var ledge_y: int = maxi(10, oil_top - 14)
	_fill_rect(0, ledge_y, maxi(16, int(w * 0.085)), ledge_y + 4, Elements.Id.STONE)
	_draw_thick_line(8, ledge_y - 1, maxi(20, int(w * 0.11)), oil_top + 2, 0, Elements.Id.FUSE)


func _preset_acid_lab() -> void:
	var w: int = width
	var h: int = height
	var sx: float = float(w) / 256.0
	var sy: float = float(h) / 144.0
	var floor_y: int = h - maxi(7, int(10.0 * sy))
	_fill_rect(0, floor_y, w - 1, h - 1, Elements.Id.OBSIDIAN)

	# 3 Acid-proof Glass Flasks suspended above test vats!
	var specs: Array[Dictionary] = [
		{"cx": int(w * 0.21), "fill": Elements.Id.ACID, "vat": Elements.Id.STONE, "plug": Elements.Id.WOOD},
		{"cx": int(w * 0.50), "fill": Elements.Id.CRYO, "vat": Elements.Id.WATER, "plug": Elements.Id.METAL},
		{"cx": int(w * 0.79), "fill": Elements.Id.NITRO, "vat": Elements.Id.LAVA, "plug": Elements.Id.WOOD},
	]
	var ftop: int = int(18.0 * sy)
	var fbot: int = int(58.0 * sy)
	var neck_h: int = maxi(6, int(10.0 * sy))
	var fw: int = maxi(14, int(22.0 * sx))
	var pw: int = maxi(3, int(4.0 * sx))
	var vw: int = maxi(18, int(27.0 * sx))
	var vtop: int = h - int(46.0 * sy)

	for sp in specs:
		var cx: int = int(sp["cx"])
		# Glass funnel flask
		_draw_thick_line(cx - fw, ftop, cx - fw, fbot - neck_h, 1, Elements.Id.GLASS)
		_draw_thick_line(cx + fw, ftop, cx + fw, fbot - neck_h, 1, Elements.Id.GLASS)
		_draw_thick_line(cx - fw, fbot - neck_h, cx - pw - 1, fbot, 1, Elements.Id.GLASS)
		_draw_thick_line(cx + fw, fbot - neck_h, cx + pw + 1, fbot, 1, Elements.Id.GLASS)
		# Removable stopper plug (erase or burn!)
		_fill_rect(cx - pw, fbot, cx + pw, fbot + 2, int(sp["plug"]))
		# Fill liquid inside flask
		for py in range(ftop + maxi(4, int(8.0 * sy)), fbot):
			var hw: int = fw - 3 if py < fbot - neck_h else maxi(pw, int(lerpf(float(fw - 3), float(pw), float(py - (fbot - neck_h)) / float(neck_h))))
			_fill_rect(cx - hw, py, cx + hw, py, int(sp["fill"]))

		# Bottom Obsidian/Glass test vat
		_fill_rect(cx - vw, vtop, cx - vw + 2, floor_y - 1, Elements.Id.GLASS)
		_fill_rect(cx + vw - 2, vtop, cx + vw, floor_y - 1, Elements.Id.GLASS)
		var fill_y: int = vtop + maxi(8, int(14.0 * sy))
		_fill_rect(cx - vw + 3, fill_y, cx + vw - 3, floor_y - 1, int(sp["vat"]))
		if int(sp["vat"]) == Elements.Id.STONE:
			_fill_rect(cx - int(vw * 0.68), vtop + int(6.0 * sy), cx + int(vw * 0.68), fill_y - 1, Elements.Id.METAL)
			_fill_rect(cx - int(vw * 0.45), vtop + 2, cx + int(vw * 0.45), vtop + maxi(3, int(5.0 * sy)), Elements.Id.WOOD)


func _preset_hourglass() -> void:
	var w: int = width
	var h: int = height
	var sx: float = float(w) / 256.0
	var sy: float = float(h) / 144.0
	var cols: Array[Dictionary] = [
		{"cx": int(w * 0.22), "mat": Elements.Id.SAND},
		{"cx": int(w * 0.50), "mat": Elements.Id.SALT},
		{"cx": int(w * 0.78), "mat": Elements.Id.SNOW},
	]
	var hw_out: int = maxi(16, int(25.0 * sx))
	var y_emit: int = maxi(5, int(9.0 * sy))
	var y_top: int = int(20.0 * sy)
	var y_neck: int = int(56.0 * sy)
	var y_bulb: int = int(96.0 * sy)
	var y_col: int = int(106.0 * sy)
	var y_drain: int = h - maxi(6, int(9.0 * sy))

	for c in cols:
		var cx: int = int(c["cx"])
		# Emitter crown
		_fill_rect(cx - maxi(4, int(6.0 * sx)), y_emit, cx + maxi(4, int(6.0 * sx)), y_emit + 1, Elements.Id.CLONER, int(c["mat"]))
		# Upper Glass funnel
		_draw_thick_line(cx - hw_out, y_top, cx - 3, y_neck, 1, Elements.Id.GLASS)
		_draw_thick_line(cx + hw_out, y_top, cx + 3, y_neck, 1, Elements.Id.GLASS)
		# Lower Glass inverted bulb
		_draw_thick_line(cx - 3, y_neck + 3, cx - hw_out, y_bulb, 1, Elements.Id.GLASS)
		_draw_thick_line(cx + 3, y_neck + 3, cx + hw_out, y_bulb, 1, Elements.Id.GLASS)
		# Pachinko wooden pegs inside lower chamber
		var peg_x: int = maxi(8, int(11.0 * sx))
		_fill_circle(cx, int(lerpf(float(y_neck), float(y_bulb), 0.45)), 2, Elements.Id.WOOD)
		for ox in [-peg_x, 0, peg_x]:
			_fill_circle(cx + ox, int(lerpf(float(y_neck), float(y_bulb), 0.80)), 2, Elements.Id.WOOD)
		# Bottom collector funnel into Void drain
		_draw_thick_line(cx - hw_out - 2, y_col, cx - 7, y_drain - 1, 1, Elements.Id.STONE)
		_draw_thick_line(cx + hw_out + 2, y_col, cx + 7, y_drain - 1, 1, Elements.Id.STONE)
		_fill_rect(cx - 6, y_drain, cx + 6, y_drain + 2, Elements.Id.VOID)
		# Pre-fill upper funnel
		var fy0: int = y_top + maxi(4, int(6.0 * sy))
		var fy1: int = y_neck - 3
		for py in range(fy0, fy1):
			var hw: int = maxi(2, int(lerpf(float(hw_out - 7), 2.0, float(py - fy0) / maxf(1.0, float(fy1 - fy0)))))
			_fill_rect(cx - hw, py, cx + hw, py, int(c["mat"]))


func _preset_circuit_cannon() -> void:
	var w: int = width
	var h: int = height
	_fill_rect(0, h - 10, w - 1, h - 1, Elements.Id.STONE)

	var pad_x0: int = int(w * 0.055)
	var pad_x1: int = int(w * 0.12)
	var top_y: int = maxi(22, int(h * 0.24))
	var mid_y: int = int(h * 0.50)

	# Starter lightning pad on the left (zap with Lightning tool!)
	_fill_rect(pad_x0, int(h * 0.43), pad_x1, int(h * 0.56), Elements.Id.METAL)
	_fill_rect(pad_x0 - 2, int(h * 0.57), pad_x1 + 2, int(h * 0.59), Elements.Id.GLASS)

	# Branch 1 (Top): Instant metal rail to 4 Mortar rockets!
	_draw_thick_line(pad_x1, int(h * 0.45), int(w * 0.28), top_y, 1, Elements.Id.METAL)
	_draw_thick_line(int(w * 0.28), top_y, int(w * 0.84), top_y, 1, Elements.Id.METAL)
	for i in range(4):
		var mx: int = int(w * (0.40 + float(i) * 0.135))
		_fill_rect(mx - 4, top_y + 2, mx + 4, top_y + 4, Elements.Id.GLASS)
		_fill_rect(mx - 1, top_y - 5, mx + 1, top_y - 2, Elements.Id.MORTAR, (i * 2) % 8)

	# Branch 2 (Middle): Metal -> Water bridge conductor -> Gunpowder trench!
	var wt0: int = int(w * 0.32)
	var wt1: int = int(w * 0.46)
	var gp0: int = int(w * 0.57)
	_fill_rect(wt0, mid_y - 3, wt1, mid_y + 6, Elements.Id.GLASS)
	_fill_rect(wt0 + 2, mid_y - 2, wt1 - 2, mid_y + 4, Elements.Id.WATER)
	_draw_thick_line(pad_x1, mid_y, wt0 + 3, mid_y, 1, Elements.Id.METAL)
	_draw_thick_line(wt1 - 3, mid_y, gp0 + 2, mid_y, 1, Elements.Id.METAL)
	_fill_rect(gp0, mid_y + 2, int(w * 0.89), mid_y + 4, Elements.Id.STONE)
	_fill_rect(gp0 + 2, mid_y - 1, int(w * 0.87), mid_y + 1, Elements.Id.GUNPOWDER)

	# Branch 3 (Bottom): Metal -> Delay Fuse -> TNT + Nitro Bunker!
	_draw_thick_line(pad_x1, int(h * 0.54), int(w * 0.33), h - 20, 1, Elements.Id.METAL)
	_draw_thick_line(int(w * 0.33), h - 20, int(w * 0.68), h - 20, 0, Elements.Id.FUSE)
	_fill_rect(int(w * 0.70), h - 34, int(w * 0.89), h - 11, Elements.Id.STONE)
	_fill_rect(int(w * 0.72), h - 30, int(w * 0.87), h - 13, Elements.Id.EMPTY)
	_fill_rect(int(w * 0.73), h - 22, int(w * 0.79), h - 13, Elements.Id.TNT)
	_fill_rect(int(w * 0.80), h - 22, int(w * 0.86), h - 13, Elements.Id.NITRO)
	_draw_thick_line(int(w * 0.68), h - 20, int(w * 0.73), h - 20, 0, Elements.Id.FUSE)


func _preset_menu_diorama() -> void:
	var w: int = width
	var h: int = height
	# Sweeping symmetrical obsidian & stone cavern floor for live background
	for x in range(w):
		var nx: float = float(x) / float(w)
		var hill: float = 0.84 - 0.16 * exp(-pow((nx - 0.12) * 5.0, 2.0)) - 0.18 * exp(-pow((nx - 0.88) * 5.0, 2.0)) + 0.08 * exp(-pow((nx - 0.50) * 4.2, 2.0))
		var sy: int = int(hill * float(h))
		for y in range(sy, h):
			set_cell(x, y, Elements.Id.STONE)
		if nx < 0.28:
			_fill_rect(x, sy - 6, x, sy - 1, Elements.Id.SOIL, 142)
		elif nx > 0.72:
			_fill_rect(x, sy - 5, x, sy - 1, Elements.Id.SAND)

	# Glowing central lagoon
	for x in range(int(w * 0.25), int(w * 0.75)):
		for y in range(int(h * 0.80), h):
			if grid[y * w + x] == Elements.Id.EMPTY:
				set_cell(x, y, Elements.Id.WATER)

	# Left cascading waterfall ledge + blooming garden
	_draw_thick_line(6, int(h * 0.42), int(w * 0.17), int(h * 0.48), 2, Elements.Id.STONE)
	_fill_rect(10, int(h * 0.36), 14, int(h * 0.37), Elements.Id.CLONER, Elements.Id.WATER)
	for sx in [int(w * 0.08), int(w * 0.16), int(w * 0.22)]:
		for y in range(40, h - 10):
			if grid[y * w + sx] == Elements.Id.SOIL:
				for s in range(1, 8):
					set_cell(sx, y - s, Elements.Id.PLANT, 16, 62)
				set_cell(sx, y - 8, Elements.Id.BLOSSOM)
				break

	# Right golden sand cascade ledge + small lava vent
	_draw_thick_line(w - 7, int(h * 0.38), int(w * 0.83), int(h * 0.46), 2, Elements.Id.STONE)
	_fill_rect(w - 16, int(h * 0.30), w - 12, int(h * 0.31), Elements.Id.CLONER, Elements.Id.SAND)
	_fill_rect(int(w * 0.85), int(h * 0.62), int(w * 0.90), int(h * 0.65), Elements.Id.OBSIDIAN)
	_fill_rect(int(w * 0.86), int(h * 0.61), int(w * 0.89), int(h * 0.61), Elements.Id.LAVA)

	# Bottom subtle Void drains so diorama runs infinitely cleanly
	_fill_rect(int(w * 0.46), h - 2, int(w * 0.54), h - 1, Elements.Id.VOID)
	_fill_rect(int(w * 0.79), h - 2, int(w * 0.84), h - 1, Elements.Id.VOID)
