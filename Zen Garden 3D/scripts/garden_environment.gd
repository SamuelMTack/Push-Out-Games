class_name GardenEnvironment
extends Node3D
## Japanese Kyoto Temple Courtyard Architecture, Smooth Crossfading 4-Preset Time-of-Day
## Lighting, Procedural Hinoki Wood / Voronoi River-Pebble / Washi Shoji / Botanical Foliage
## Shaders, Kawara Tiled Eaves, Perimeter Hillside Sanctuary Trees, and Drifting 3D Petals/Fireflies.
## Dynamically extrudes the cedar retaining timber frame, beveled coping lip, brass corner joinery,
## wet Voronoi pebble trench, recessed moss courtyard apron, and surrounding temple architecture
## around ANY exterior GardenOutline shape & size (Rectangle, Triangle, Octagon, Winding Path, etc.).

signal atmosphere_changed(night_factor: float)

const RAIL_THICKNESS := 0.28
const TRENCH_WIDTH := 0.85

const PRESETS := [
	{
		"id": "golden",
		"label": "Golden Hour",
		"sun_rot": Vector3(-0.34, 0.72, 0.0),
		"sun_col": Color(1.0, 0.80, 0.54),
		"sun_energy": 1.62,
		"fill_col": Color(0.54, 0.64, 0.82),
		"fill_energy": 0.24,
		"sky_top": Color(0.22, 0.35, 0.58),
		"sky_horizon": Color(0.95, 0.64, 0.42),
		"ground_col": Color(0.18, 0.16, 0.13),
		"ambient_col": Color(0.48, 0.40, 0.35),
		"ambient_energy": 0.48,
		"night": 0.15,
		"music": "koto",
	},
	{
		"id": "morning",
		"label": "Morning Mist",
		"sun_rot": Vector3(-0.56, -0.58, 0.0),
		"sun_col": Color(1.0, 0.96, 0.88),
		"sun_energy": 1.44,
		"fill_col": Color(0.68, 0.78, 0.88),
		"fill_energy": 0.30,
		"sky_top": Color(0.36, 0.58, 0.82),
		"sky_horizon": Color(0.84, 0.90, 0.92),
		"ground_col": Color(0.22, 0.25, 0.23),
		"ambient_col": Color(0.56, 0.63, 0.67),
		"ambient_energy": 0.60,
		"night": 0.0,
		"music": "koto",
	},
	{
		"id": "dusk",
		"label": "Tranquil Dusk",
		"sun_rot": Vector3(-0.22, 1.15, 0.0),
		"sun_col": Color(0.94, 0.50, 0.44),
		"sun_energy": 0.82,
		"fill_col": Color(0.38, 0.34, 0.56),
		"fill_energy": 0.22,
		"sky_top": Color(0.11, 0.11, 0.25),
		"sky_horizon": Color(0.72, 0.39, 0.45),
		"ground_col": Color(0.11, 0.10, 0.14),
		"ambient_col": Color(0.30, 0.24, 0.36),
		"ambient_energy": 0.40,
		"night": 0.68,
		"music": "rain",
	},
	{
		"id": "moonlit",
		"label": "Moonlit Night",
		"sun_rot": Vector3(-0.62, -0.82, 0.0),
		"sun_col": Color(0.62, 0.75, 0.98),
		"sun_energy": 0.62,
		"fill_col": Color(0.22, 0.30, 0.48),
		"fill_energy": 0.20,
		"sky_top": Color(0.03, 0.05, 0.12),
		"sky_horizon": Color(0.10, 0.15, 0.28),
		"ground_col": Color(0.05, 0.06, 0.09),
		"ambient_col": Color(0.16, 0.22, 0.34),
		"ambient_energy": 0.36,
		"night": 1.0,
		"music": "rain",
	},
]

var current_preset_idx: int = 0
var current_night_factor: float = 0.15

var _world_env: WorldEnvironment
var _env: Environment
var _sky_mat: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _fill_light: DirectionalLight3D
var _shoji_mat: ShaderMaterial
var _veranda_light: OmniLight3D

# Cached procedural materials (initialized once for instant zero-hitch outline rebuilds!)
var _mat_cedar_frame: ShaderMaterial
var _mat_dark_cedar: ShaderMaterial
var _mat_engawa_wood: ShaderMaterial
var _mat_bamboo: ShaderMaterial
var _mat_rope_dark: StandardMaterial3D
var _mat_brass_cap: StandardMaterial3D
var _mat_kawara_tile: StandardMaterial3D
var _mat_moss_ground: ShaderMaterial
var _mat_pebble_bed: ShaderMaterial
var _mat_stone_step: ShaderMaterial
var _mat_basin_slate: ShaderMaterial
var _mat_bark: ShaderMaterial
var _mat_pine_dark: ShaderMaterial
var _mat_cedar_mid: ShaderMaterial
var _mat_maple_red: ShaderMaterial
var _mat_sakura_soft: ShaderMaterial

# Dynamic rebuildable courtyard containers
var _frame_root: Node3D
var _surroundings_root: Node3D
var _cur_courtyard_bounds := Rect2(-5.0, -4.0, 10.0, 8.0)
var _courtyard_span: float = 11.6

# Smooth crossfading lighting transition state
var _blend_active: bool = false
var _blend_t: float = 1.0
const BLEND_DURATION := 0.85
var _from_state: Dictionary = {}
var _to_state: Dictionary = {}

# Drifting 3D Maple Petals & Night Fireflies
const MOTE_COUNT := 52
var _mote_mm: MultiMesh
var _mote_mmi: MultiMeshInstance3D
var _mote_mat: StandardMaterial3D
var _motes: Array[Dictionary] = []
var _mote_span_x: float = 7.2
var _mote_span_z: float = 5.4
var _time: float = 0.0


func _ready() -> void:
	_build_lighting()
	_init_materials()

	_frame_root = Node3D.new()
	_frame_root.name = "GardenFrameRoot"
	add_child(_frame_root)

	_surroundings_root = Node3D.new()
	_surroundings_root.name = "TempleSurroundingsRoot"
	add_child(_surroundings_root)

	_veranda_light = OmniLight3D.new()
	_veranda_light.light_color = Color(1.0, 0.79, 0.46)
	_veranda_light.light_energy = 0.65
	_veranda_light.omni_range = 12.0
	add_child(_veranda_light)

	_build_drifting_motes()

	var default_outline := GardenOutline.new()
	rebuild_for_outline(default_outline, true)
	apply_preset(0, true)


func _build_lighting() -> void:
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_curve = 0.18
	_sky_mat.ground_curve = 0.12
	_sky_mat.sun_angle_max = 26.0
	_sky_mat.sun_curve = 0.12

	var sky := Sky.new()
	sky.sky_material = _sky_mat

	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.tonemap_exposure = 1.04
	_env.glow_enabled = true
	_env.glow_intensity = 0.36
	_env.glow_bloom = 0.14
	_env.glow_hdr_threshold = 0.96
	_env.fog_enabled = true
	_env.fog_density = 0.010
	_env.fog_aerial_perspective = 0.38

	_world_env = WorldEnvironment.new()
	_world_env.environment = _env
	add_child(_world_env)

	# Single-pass 4096x4096 Orthogonal shadow map tightly fitted to camera distance + Soft High PCF blur:
	# yields ~2-4mm shadow texels (zero pixelation, zero cascade seams, AND only 1 shadow pass per frame!)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 19.0
	_sun.directional_shadow_fade_start = 0.88
	_sun.shadow_bias = 0.015
	_sun.shadow_normal_bias = 0.75
	_sun.shadow_blur = 2.4
	add_child(_sun)

	_fill_light = DirectionalLight3D.new()
	_fill_light.shadow_enabled = false
	_fill_light.rotation = Vector3(-0.72, -2.35, 0.0)
	_fill_light.light_color = Color(0.56, 0.66, 0.84)
	_fill_light.light_energy = 0.24
	add_child(_fill_light)


func _init_materials() -> void:
	_mat_cedar_frame = _make_wood_mat(Color(0.46, 0.31, 0.19), Color(0.28, 0.18, 0.10), 6.2, 0.0, 0.64)
	_mat_dark_cedar = _make_wood_mat(Color(0.27, 0.18, 0.12), Color(0.15, 0.10, 0.07), 7.2, 0.0, 0.72)
	_mat_engawa_wood = _make_wood_mat(Color(0.54, 0.38, 0.23), Color(0.36, 0.24, 0.14), 5.8, 2.35, 0.56)
	_mat_bamboo = _make_wood_mat(Color(0.54, 0.56, 0.32), Color(0.38, 0.41, 0.21), 11.5, 0.0, 0.58)
	_mat_rope_dark = _make_std_mat(Color(0.12, 0.11, 0.10), 0.90)
	_mat_brass_cap = _make_std_mat(Color(0.74, 0.58, 0.28), 0.34, 0.76)
	_mat_kawara_tile = _make_std_mat(Color(0.16, 0.18, 0.21), 0.54, 0.12)
	_mat_moss_ground = _make_ground_mat(0, Color(0.16, 0.28, 0.13), Color(0.27, 0.42, 0.17))
	_mat_pebble_bed = _make_ground_mat(1, Color(0.16, 0.18, 0.20), Color(0.30, 0.32, 0.35))
	_mat_stone_step = _make_stone_mat(Color(0.48, 0.47, 0.45), Color(0.30, 0.30, 0.31), 0.30, 0.80)
	_mat_basin_slate = _make_stone_mat(Color(0.16, 0.17, 0.19), Color(0.10, 0.11, 0.12), 0.0, 0.90)

	_shoji_mat = ShaderMaterial.new()
	_shoji_mat.shader = load("res://shaders/zen_shoji.gdshader")
	_shoji_mat.set_shader_parameter("paper_color", Color(0.95, 0.91, 0.82))
	_shoji_mat.set_shader_parameter("glow_color", Color(1.0, 0.78, 0.42))
	_shoji_mat.set_shader_parameter("glow_strength", 0.42)

	_mat_bark = _make_wood_mat(Color(0.28, 0.20, 0.15), Color(0.16, 0.11, 0.08), 8.0, 0.0, 0.88)
	_mat_pine_dark = _make_foliage_mat(Color(0.10, 0.23, 0.13), Color(0.18, 0.34, 0.18), 7.0, 0.20, 0.88)
	_mat_cedar_mid = _make_foliage_mat(Color(0.15, 0.30, 0.15), Color(0.26, 0.44, 0.20), 8.5, 0.24, 0.86)
	_mat_maple_red = _make_foliage_mat(Color(0.62, 0.16, 0.12), Color(0.88, 0.34, 0.16), 9.5, 0.34, 0.82)
	_mat_sakura_soft = _make_foliage_mat(Color(0.84, 0.56, 0.65), Color(0.98, 0.82, 0.88), 9.0, 0.36, 0.80)


func _capture_lighting_state() -> Dictionary:
	return {
		"sun_rot": _sun.rotation,
		"sun_col": _sun.light_color,
		"sun_energy": _sun.light_energy,
		"fill_col": _fill_light.light_color,
		"fill_energy": _fill_light.light_energy,
		"sky_top": _sky_mat.sky_top_color,
		"sky_horizon": _sky_mat.sky_horizon_color,
		"ground_col": _sky_mat.ground_bottom_color,
		"ambient_col": _env.ambient_light_color,
		"ambient_energy": _env.ambient_light_energy,
		"night": current_night_factor,
	}


func _apply_lighting_values(st: Dictionary) -> void:
	current_night_factor = float(st["night"])
	_sun.rotation = st["sun_rot"]
	_sun.light_color = st["sun_col"]
	_sun.light_energy = float(st["sun_energy"])

	_fill_light.light_color = st["fill_col"]
	_fill_light.light_energy = float(st["fill_energy"])
	_fill_light.rotation = Vector3(-0.70, float((st["sun_rot"] as Vector3).y) + PI, 0.0)

	_sky_mat.sky_top_color = st["sky_top"]
	_sky_mat.sky_horizon_color = st["sky_horizon"]
	_sky_mat.ground_bottom_color = st["ground_col"]
	_sky_mat.ground_horizon_color = st["sky_horizon"]

	_env.ambient_light_color = st["ambient_col"]
	_env.ambient_light_energy = float(st["ambient_energy"])
	_env.fog_light_color = st["sky_horizon"]

	if _shoji_mat != null:
		_shoji_mat.set_shader_parameter("glow_strength", lerpf(0.22, 1.55, current_night_factor))
	if _veranda_light != null:
		_veranda_light.light_energy = lerpf(0.28, 2.15, current_night_factor)
	if _mote_mat != null:
		var firefly_mix: float = clampf((current_night_factor - 0.35) / 0.35, 0.0, 1.0)
		_mote_mat.albedo_color = Color(0.86, 0.24, 0.18).lerp(Color(1.0, 0.88, 0.44), firefly_mix)
		_mote_mat.emission_enabled = firefly_mix > 0.05
		_mote_mat.emission = Color(1.0, 0.82, 0.34)
		_mote_mat.emission_energy_multiplier = 3.2 * firefly_mix


func apply_preset(idx: int, instant: bool = false) -> void:
	current_preset_idx = clampi(idx, 0, PRESETS.size() - 1)
	var p: Dictionary = PRESETS[current_preset_idx]

	if instant:
		_blend_active = false
		_blend_t = 1.0
		_apply_lighting_values(p)
	else:
		_from_state = _capture_lighting_state()
		_to_state = p
		_blend_t = 0.0
		_blend_active = true

	GameSettings.set_music_track(String(p["music"]))
	atmosphere_changed.emit(float(p["night"]))


func _make_std_mat(col: Color, rough: float = 0.78, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metallic
	return m


func _make_wood_mat(light_col: Color, dark_col: Color, grain_sc: float = 6.5, plank_f: float = 0.0, rough: float = 0.64) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/zen_wood.gdshader")
	m.set_shader_parameter("wood_light", light_col)
	m.set_shader_parameter("wood_dark", dark_col)
	m.set_shader_parameter("grain_scale", grain_sc)
	m.set_shader_parameter("plank_freq", plank_f)
	m.set_shader_parameter("base_roughness", rough)
	return m


func _make_ground_mat(mode: int, col_a: Color, col_b: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/zen_ground.gdshader")
	m.set_shader_parameter("ground_mode", mode)
	m.set_shader_parameter("color_a", col_a)
	m.set_shader_parameter("color_b", col_b)
	return m


func _make_stone_mat(col_a: Color, col_b: Color, moss_amt: float = 0.35, rough: float = 0.82) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/zen_stone.gdshader")
	m.set_shader_parameter("rock_color_a", col_a)
	m.set_shader_parameter("rock_color_b", col_b)
	m.set_shader_parameter("moss_color", Color(0.24, 0.42, 0.18))
	m.set_shader_parameter("moss_amount", moss_amt)
	m.set_shader_parameter("rock_roughness", rough)
	return m


func _make_foliage_mat(base_col: Color, hi_col: Color, leaf_sc: float = 10.0, rim: float = 0.24, rough: float = 0.86) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/zen_foliage.gdshader")
	m.set_shader_parameter("color_base", base_col)
	m.set_shader_parameter("color_highlight", hi_col)
	m.set_shader_parameter("leaf_scale", leaf_sc)
	m.set_shader_parameter("subsurface_rim", rim)
	m.set_shader_parameter("rough_val", rough)
	return m


func _add_box_to(parent: Node3D, size_v: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, shadows: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size_v
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# =============================================================================
# DYNAMIC POLYGON GARDEN FRAME + PEBBLE TRENCH + RECESSED MOSS COURTYARD
# =============================================================================
func rebuild_for_outline(outline: GardenOutline, rebuild_surroundings: bool = true) -> void:
	if outline == null or outline.polygon.size() < 3:
		return

	var p_in: PackedVector2Array = GardenOutline.ensure_cw(outline.polygon)
	var smooth_joins: bool = outline.is_smooth_shape()

	var p_frame_out: PackedVector2Array = GardenOutline.offset_outward(p_in, RAIL_THICKNESS, smooth_joins)
	var p_coping_out: PackedVector2Array = GardenOutline.offset_outward(p_in, RAIL_THICKNESS + 0.032, smooth_joins)
	var p_trench_out: PackedVector2Array = GardenOutline.offset_outward(p_frame_out, TRENCH_WIDTH, true)

	# Clear and rebuild immediate frame/basin/trench/moss meshes
	for ch in _frame_root.get_children():
		ch.queue_free()

	# 1. Outer Velvet Moss Courtyard Apron with exact recessed cutout matching P_trench_out
	var apron_lim: float = 42.0
	var apron_outer := PackedVector2Array([
		Vector2(-apron_lim, -apron_lim),
		Vector2(apron_lim, -apron_lim),
		Vector2(apron_lim, apron_lim),
		Vector2(-apron_lim, apron_lim),
	])
	var moss_mi := MeshInstance3D.new()
	moss_mi.mesh = _build_ring_prism_mesh(apron_outer, p_trench_out, -0.62, -0.22, true, false)
	moss_mi.material_override = _mat_moss_ground
	moss_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_frame_root.add_child(moss_mi)

	# 2. Dark Wet Voronoi River-Pebble Border Trench hugging P_frame_out tightly
	var pebble_mi := MeshInstance3D.new()
	pebble_mi.mesh = _build_ring_prism_mesh(p_trench_out, p_frame_out, -0.36, -0.14, false, true)
	pebble_mi.material_override = _mat_pebble_bed
	pebble_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_frame_root.add_child(pebble_mi)

	# 3. Deep Sunken Slate Basin Floor (-1.06m) sealing the full diggable sand pit
	var basin_mi := MeshInstance3D.new()
	basin_mi.mesh = _build_ring_prism_mesh(p_frame_out, PackedVector2Array(), -1.16, -0.98, false, false)
	basin_mi.material_override = _mat_basin_slate
	basin_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_frame_root.add_child(basin_mi)

	# 4. Handcrafted Deep Hinoki Cedar Timber Retaining Frame (-1.04m up to +0.175m)
	var frame_mi := MeshInstance3D.new()
	frame_mi.mesh = _build_ring_prism_mesh(p_frame_out, p_in, -1.04, 0.175, true, true)
	frame_mi.material_override = _mat_cedar_frame
	frame_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_frame_root.add_child(frame_mi)

	# 5. Subtle Beveled Dark-Cedar Coping Lip cleanly atop the timber rail (+0.175m .. +0.218m, zero overlap!)
	var coping_mi := MeshInstance3D.new()
	coping_mi.mesh = _build_ring_prism_mesh(p_coping_out, p_in, 0.175, 0.218, true, true)
	coping_mi.material_override = _mat_dark_cedar
	coping_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_frame_root.add_child(coping_mi)

	# 6. Architectural Dark-Cedar Corner Joinery Pillars & Brushed Brass Cap Plates
	_build_joinery_caps(outline, p_in, p_frame_out)

	# Determine whether surrounding temple courtyard needs rebuilding (always on explicit rebuild,
	# or automatically if live-dragged outline gets close to current fences/veranda!)
	var bb: Rect2 = GardenOutline.polygon_bounds(p_trench_out)
	var needs_expand: bool = (
		bb.position.x < _cur_courtyard_bounds.position.x - 0.1
		or bb.end.x > _cur_courtyard_bounds.end.x + 0.1
		or bb.position.y < _cur_courtyard_bounds.position.y - 0.1
		or bb.end.y > _cur_courtyard_bounds.end.y + 0.1
	)
	if rebuild_surroundings or needs_expand:
		_cur_courtyard_bounds = bb.grow(0.45)
		_rebuild_courtyard_surroundings(bb)


func _build_joinery_caps(outline: GardenOutline, p_in: PackedVector2Array, p_frame_out: PackedVector2Array) -> void:
	var n: int = p_in.size()
	if outline.is_winding_path():
		# Place graceful dark-cedar + brass temple gateway bollard accents along the walkway perimeter
		var post_cyl := CylinderMesh.new()
		post_cyl.top_radius = 0.155; post_cyl.bottom_radius = 0.165; post_cyl.height = 0.42; post_cyl.radial_segments = 12
		var cap_cyl := CylinderMesh.new()
		cap_cyl.top_radius = 0.115; cap_cyl.bottom_radius = 0.125; cap_cyl.height = 0.026; cap_cyl.radial_segments = 12

		# Place accented joinery bollards at regular spacing along the path outer rim
		var total_len: float = 0.0
		for i in range(p_frame_out.size()):
			total_len += p_frame_out[i].distance_to(p_frame_out[(i + 1) % p_frame_out.size()])
		var target_step: float = maxf(3.2, total_len / 10.0)
		var accum: float = target_step * 0.5
		for i in range(p_frame_out.size()):
			var a: Vector2 = p_frame_out[i]
			var b: Vector2 = p_frame_out[(i + 1) % p_frame_out.size()]
			var seg_l: float = a.distance_to(b)
			accum += seg_l
			if accum >= target_step:
				accum -= target_step
				var mid_out: Vector2 = (a + b) * 0.5
				var cp_in: Vector2 = GardenOutline.closest_point_on_polygon(mid_out, p_in)
				var pos: Vector2 = mid_out.lerp(cp_in, 0.5)
				_place_round_joinery_post(pos, post_cyl, cap_cyl)
		return

	if outline.shape_id == "circle":
		var post_c := CylinderMesh.new()
		post_c.top_radius = 0.16; post_c.bottom_radius = 0.17; post_c.height = 0.42; post_c.radial_segments = 12
		var cap_c := CylinderMesh.new()
		cap_c.top_radius = 0.12; cap_c.bottom_radius = 0.125; cap_c.height = 0.026; cap_c.radial_segments = 12
		var step_i: int = maxi(1, n / 8)
		for i in range(0, n, step_i):
			var v_in: Vector2 = p_in[i]
			var v_prev: Vector2 = p_in[(i - 1 + n) % n]
			var v_next: Vector2 = p_in[(i + 1) % n]
			var tang: Vector2 = (v_next - v_prev).normalized()
			var out_n := Vector2(tang.y, -tang.x)
			_place_round_joinery_post(v_in + out_n * (RAIL_THICKNESS * 0.5), post_c, cap_c)
		return

	# Angular polygons (Rectangle, Triangle, Octagon, Hexagon, L-Corner, Diamond, Custom):
	# Place crisp architectural dark-cedar corner joinery blocks + brushed brass caps at each corner!
	var cyl_post := CylinderMesh.new()
	cyl_post.top_radius = 0.18; cyl_post.bottom_radius = 0.19; cyl_post.height = 0.42; cyl_post.radial_segments = 8
	var cyl_cap := CylinderMesh.new()
	cyl_cap.top_radius = 0.135; cyl_cap.bottom_radius = 0.145; cyl_cap.height = 0.026; cyl_cap.radial_segments = 8

	for i in range(n):
		var p_prev: Vector2 = p_in[(i - 1 + n) % n]
		var p_cur: Vector2 = p_in[i]
		var p_next: Vector2 = p_in[(i + 1) % n]
		var e1: Vector2 = (p_cur - p_prev).normalized()
		var e2: Vector2 = (p_next - p_cur).normalized()
		var dot_e: float = e1.dot(e2)
		if dot_e > 0.94:
			continue  # Straight segment, no corner post needed
		var n1 := Vector2(e1.y, -e1.x)
		var n2 := Vector2(e2.y, -e2.x)
		var denom: float = maxf(0.38, 1.0 + n1.dot(n2))
		var miter_off: Vector2 = (n1 + n2) * (RAIL_THICKNESS * 0.5 / denom)
		if miter_off.length() > RAIL_THICKNESS * 1.15:
			miter_off = miter_off.normalized() * (RAIL_THICKNESS * 1.15)
		var cpos: Vector2 = p_cur + miter_off

		if absf(dot_e) < 0.14:
			# Crisp 90-degree corner (Rectangle / L-Corner): classic square cedar joinery block + square brass cap!
			var yaw: float = atan2(e1.x, e1.y)
			_add_box_to(_frame_root, Vector3(0.35, 0.42, 0.35), Vector3(cpos.x, 0.01, cpos.y), _mat_dark_cedar, Vector3(0.0, yaw, 0.0))
			_add_box_to(_frame_root, Vector3(0.25, 0.025, 0.25), Vector3(cpos.x, 0.232, cpos.y), _mat_brass_cap, Vector3(0.0, yaw, 0.0))
		else:
			# Acute or obtuse corner (Triangle 60°, Octagon 135°, Hexagon 120°, Diamond, Custom):
			# Chamfered octagonal dark-cedar corner pillar + brushed brass temple medallion!
			_place_round_joinery_post(cpos, cyl_post, cyl_cap)


func _place_round_joinery_post(pos: Vector2, post_mesh: Mesh, cap_mesh: Mesh) -> void:
	var pm := MeshInstance3D.new()
	pm.mesh = post_mesh
	pm.material_override = _mat_dark_cedar
	pm.position = Vector3(pos.x, 0.01, pos.y)
	pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_frame_root.add_child(pm)

	var cm := MeshInstance3D.new()
	cm.mesh = cap_mesh
	cm.material_override = _mat_brass_cap
	cm.position = Vector3(pos.x, 0.232, pos.y)
	cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_frame_root.add_child(cm)


func _rebuild_courtyard_surroundings(trench_bb: Rect2) -> void:
	for ch in _surroundings_root.get_children():
		ch.queue_free()

	# Courtyard envelope strictly outside the pebble trench on all 4 sides
	var min_x: float = minf(-5.8, trench_bb.position.x)
	var max_x: float = maxf(5.8, trench_bb.end.x)
	var min_z: float = minf(-4.8, trench_bb.position.y)
	var max_z: float = maxf(4.8, trench_bb.end.y)
	var cx: float = (min_x + max_x) * 0.5
	var span_w: float = max_x - min_x
	var span_d: float = max_z - min_z

	_courtyard_span = maxf(span_w, span_d)
	if _sun != null:
		_sun.directional_shadow_max_distance = clampf(_courtyard_span * 1.65, 16.0, 30.0)

	# 1. Back Temple Engawa Veranda Deck & Glowing Washi Shoji Screens (-Z side)
	var eng_z: float = min_z - 1.48
	var eng_w: float = maxf(13.6, span_w + 2.6)
	_add_box_to(_surroundings_root, Vector3(eng_w, 0.36, 2.25), Vector3(cx, 0.05, eng_z), _mat_engawa_wood)
	_add_box_to(_surroundings_root, Vector3(eng_w + 0.08, 0.10, 0.12), Vector3(cx, 0.19, eng_z + 1.09), _mat_dark_cedar)

	var bay_count: int = clampi(int(round(eng_w / 3.1)), 4, 7)
	var bay_w: float = (eng_w - 1.2) / float(bay_count)
	var wall_z: float = eng_z - 1.02

	for i_foot in range(bay_count + 1):
		var fx: float = cx - (eng_w - 1.2) * 0.5 + float(i_foot) * bay_w
		_add_box_to(_surroundings_root, Vector3(0.22, 0.24, 0.22), Vector3(fx, -0.14, eng_z + 0.92), _mat_stone_step)

	# Carved Kutsu-nugi-ishi temple entry step stone tucked cleanly in front of veranda (never clipping trench!)
	_add_box_to(_surroundings_root, Vector3(1.56, 0.17, 0.62), Vector3(cx, -0.07, eng_z + 1.32), _mat_stone_step)

	# Shoji Wall Backdrop
	_add_box_to(_surroundings_root, Vector3(eng_w, 0.28, 0.24), Vector3(cx, 2.74, wall_z), _mat_dark_cedar)
	_add_box_to(_surroundings_root, Vector3(eng_w, 0.10, 0.20), Vector3(cx, 0.27, wall_z + 0.02), _mat_dark_cedar)
	var panel_w: float = bay_w - 0.20
	for i_col in range(bay_count + 1):
		var px: float = cx - (eng_w - 1.2) * 0.5 + float(i_col) * bay_w
		_add_box_to(_surroundings_root, Vector3(0.19, 2.86, 0.20), Vector3(px, 1.46, wall_z), _mat_dark_cedar)
		if i_col < bay_count:
			var panel_x: float = px + bay_w * 0.5
			_add_box_to(_surroundings_root, Vector3(panel_w, 0.44, 0.06), Vector3(panel_x, 0.52, wall_z + 0.01), _mat_cedar_frame)
			_add_box_to(_surroundings_root, Vector3(panel_w, 1.88, 0.04), Vector3(panel_x, 1.66, wall_z - 0.015), _shoji_mat, Vector3.ZERO, false)
			for r_y in [0.76, 1.18, 1.60, 2.02, 2.44]:
				_add_box_to(_surroundings_root, Vector3(panel_w + 0.02, 0.036, 0.036), Vector3(panel_x, r_y, wall_z + 0.026), _mat_dark_cedar)
			for k_rx in range(4):
				var frac_x: float = (float(k_rx) + 0.5) / 4.0 - 0.5
				_add_box_to(_surroundings_root, Vector3(0.036, 1.88, 0.036), Vector3(panel_x + frac_x * panel_w, 1.66, wall_z + 0.026), _mat_dark_cedar)

	# Overhanging Temple Eaves with cedar rafters & Kawara roof tiles
	var roof_pitch: float = 0.16
	var roof_w: float = eng_w + 0.8
	var roof_center := Vector3(cx, 2.98, eng_z + 0.18)
	_add_box_to(_surroundings_root, Vector3(roof_w, 0.14, 2.72), roof_center, _mat_dark_cedar, Vector3(roof_pitch, 0.0, 0.0))
	_add_box_to(_surroundings_root, Vector3(roof_w + 0.12, 0.10, 2.78), roof_center + Vector3(0.0, 0.11, -0.02), _mat_kawara_tile, Vector3(roof_pitch, 0.0, 0.0))

	var rafter_cnt: int = maxi(11, int(round(roof_w / 1.05)))
	var rafter_box := BoxMesh.new()
	rafter_box.size = Vector3(0.075, 0.085, 2.55)
	var rafter_xforms: Array[Transform3D] = []
	var rafter_basis := Basis.from_euler(Vector3(roof_pitch, 0.0, 0.0))
	for rf_i in range(rafter_cnt):
		var u_rf: float = float(rf_i) / float(maxi(1, rafter_cnt - 1)) - 0.5
		rafter_xforms.append(Transform3D(rafter_basis, Vector3(cx + u_rf * (roof_w - 0.9), 2.86, eng_z + 0.18)))
	_add_multimesh(_surroundings_root, rafter_box, _mat_cedar_frame, rafter_xforms, false)

	var tile_rib := CylinderMesh.new()
	tile_rib.top_radius = 0.042; tile_rib.bottom_radius = 0.042; tile_rib.height = 2.78; tile_rib.radial_segments = 6
	var tile_cnt: int = maxi(21, int(round(roof_w / 0.58)))
	var tile_xforms: Array[Transform3D] = []
	var tile_basis := Basis.from_euler(Vector3(PI * 0.5 + roof_pitch, 0.0, 0.0))
	for tr_i in range(tile_cnt):
		var u_tr: float = float(tr_i) / float(maxi(1, tile_cnt - 1)) - 0.5
		tile_xforms.append(Transform3D(tile_basis, Vector3(cx + u_tr * (roof_w - 0.3), 3.13, eng_z + 0.16)))
	_add_multimesh(_surroundings_root, tile_rib, _mat_kawara_tile, tile_xforms, false)

	# Keep veranda warm bounce light aligned with veranda
	if _veranda_light != null:
		_veranda_light.position = Vector3(cx, 1.85, eng_z + 0.55)
		_veranda_light.omni_range = maxf(11.0, eng_w * 0.85)

	# 2. Left & Right Woven Bamboo Courtyard Fences (batched into MultiMeshes -> 2 draw calls instead of 90!)
	var fence_left_x: float = min_x - 0.88
	var fence_right_x: float = max_x + 0.88
	var fence_z0: float = eng_z + 0.72
	var fence_z1: float = max_z + 0.85
	var fence_len: float = maxf(6.0, fence_z1 - fence_z0)
	var fence_cz: float = (fence_z0 + fence_z1) * 0.5

	var post_cyl := CylinderMesh.new()
	post_cyl.top_radius = 0.043; post_cyl.bottom_radius = 0.048; post_cyl.height = 1.66; post_cyl.radial_segments = 6
	var twine_band := BoxMesh.new()
	twine_band.size = Vector3(0.105, 0.095, 0.06)
	var stave_cnt: int = clampi(int(round(fence_len * 2.55)), 18, 44)
	var stave_xforms: Array[Transform3D] = []
	var knot_xforms: Array[Transform3D] = []

	for side_x in [fence_left_x, fence_right_x]:
		_add_box_to(_surroundings_root, Vector3(0.08, 0.08, fence_len), Vector3(side_x, 0.44, fence_cz), _mat_dark_cedar)
		_add_box_to(_surroundings_root, Vector3(0.08, 0.08, fence_len), Vector3(side_x, 1.38, fence_cz), _mat_dark_cedar)
		_add_box_to(_surroundings_root, Vector3(0.11, 0.07, fence_len + 0.08), Vector3(side_x, 1.56, fence_cz), _mat_bamboo)
		for end_z in [fence_z0, fence_z1]:
			_add_box_to(_surroundings_root, Vector3(0.16, 1.72, 0.16), Vector3(side_x, 0.76, end_z), _mat_dark_cedar)
			_add_box_to(_surroundings_root, Vector3(0.19, 0.04, 0.19), Vector3(side_x, 1.64, end_z), _mat_kawara_tile, Vector3.ZERO, false)
		for k_st in range(stave_cnt):
			var pz: float = lerpf(fence_z0 + 0.16, fence_z1 - 0.16, float(k_st) / float(maxi(1, stave_cnt - 1)))
			var h_jit: float = sin(float(k_st) * 2.3 + side_x) * 0.035
			stave_xforms.append(Transform3D(Basis.IDENTITY, Vector3(side_x, 0.72 + h_jit, pz)))
			if (k_st % 4) == 1:
				knot_xforms.append(Transform3D(Basis.IDENTITY, Vector3(side_x, 0.44, pz)))
				knot_xforms.append(Transform3D(Basis.IDENTITY, Vector3(side_x, 1.38, pz)))

	_add_multimesh(_surroundings_root, post_cyl, _mat_bamboo, stave_xforms, true)
	_add_multimesh(_surroundings_root, twine_band, _mat_rope_dark, knot_xforms, false)

	# 3. Natural Mossy Stepping Stones along the front courtyard edge (+Z)
	var step_cyl := CylinderMesh.new()
	step_cyl.top_radius = 0.42; step_cyl.bottom_radius = 0.46; step_cyl.height = 0.13; step_cyl.radial_segments = 12
	var step_cnt: int = clampi(int(round(span_w * 0.48)), 4, 8)
	var front_z: float = max_z + 0.76
	var step_xforms: Array[Transform3D] = []
	for st_i in range(step_cnt):
		var u_st: float = float(st_i) / float(maxi(1, step_cnt - 1)) - 0.5
		var sx_p: float = cx + u_st * (span_w * 0.62)
		var b_st := Basis(Vector3.UP, float(st_i) * 0.65).scaled(Vector3(1.16 + float(st_i % 2) * 0.10, 1.0, 0.84 - float((st_i + 1) % 2) * 0.08))
		step_xforms.append(Transform3D(b_st, Vector3(sx_p, -0.17, front_z + sin(sx_p * 1.15) * 0.18)))
	_add_multimesh(_surroundings_root, step_cyl, _mat_stone_step, step_xforms, false)

	# 4. Perimeter Kyoto Hillside Sanctuary Trees cleanly framing the adapted fences & eaves
	_build_background_sanctuary(fence_left_x, fence_right_x, eng_z, max_z, cx, span_w)

	_mote_span_x = maxf(7.2, span_w * 0.62 + 1.5)
	_mote_span_z = maxf(5.4, span_d * 0.60 + 1.4)


func _add_multimesh(parent: Node3D, mesh: Mesh, mat: Material, xforms: Array[Transform3D], shadows: bool = false) -> MultiMeshInstance3D:
	if xforms.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = xforms.size()
	mm.mesh = mesh
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
	return mmi


func _build_background_sanctuary(left_x: float, right_x: float, eng_z: float, front_z: float, cx: float, span_w: float) -> void:
	# Batched into 5 MultiMesh draw calls instead of 48 individual tree & puff nodes!
	var trunk_m := CylinderMesh.new()
	trunk_m.top_radius = 0.14; trunk_m.bottom_radius = 0.24; trunk_m.height = 3.2; trunk_m.radial_segments = 6
	var crown_sp := SphereMesh.new()
	crown_sp.radius = 1.0; crown_sp.height = 1.75; crown_sp.radial_segments = 10; crown_sp.rings = 7

	var cz: float = (eng_z + front_z) * 0.5
	var back_z: float = eng_z - 4.8
	var trees := [
		{"pos": Vector3(left_x - 2.3, -0.2, eng_z + 1.6), "h": 1.15, "r": 1.55, "mat_k": 2},
		{"pos": Vector3(left_x - 3.1, -0.2, cz), "h": 1.40, "r": 1.85, "mat_k": 1},
		{"pos": Vector3(left_x - 2.4, -0.2, front_z + 0.4), "h": 1.05, "r": 1.45, "mat_k": 0},
		{"pos": Vector3(left_x - 4.8, -0.2, eng_z - 1.2), "h": 1.65, "r": 2.20, "mat_k": 0},
		{"pos": Vector3(right_x + 2.4, -0.2, eng_z + 2.0), "h": 1.25, "r": 1.65, "mat_k": 3},
		{"pos": Vector3(right_x + 3.0, -0.2, cz + 0.6), "h": 1.18, "r": 1.60, "mat_k": 2},
		{"pos": Vector3(right_x + 2.6, -0.2, front_z + 0.8), "h": 1.35, "r": 1.80, "mat_k": 1},
		{"pos": Vector3(right_x + 4.7, -0.2, eng_z - 1.0), "h": 1.70, "r": 2.30, "mat_k": 0},
		{"pos": Vector3(cx - span_w * 0.52, 0.4, back_z), "h": 1.85, "r": 2.50, "mat_k": 0},
		{"pos": Vector3(cx - span_w * 0.16, 0.6, back_z - 0.8), "h": 1.95, "r": 2.70, "mat_k": 1},
		{"pos": Vector3(cx + span_w * 0.22, 0.5, back_z - 0.4), "h": 1.75, "r": 2.40, "mat_k": 2},
		{"pos": Vector3(cx + span_w * 0.58, 0.4, back_z + 0.3), "h": 1.80, "r": 2.50, "mat_k": 0},
	]

	var trunk_xforms: Array[Transform3D] = []
	var crown_buckets: Array = [[], [], [], []]
	var crown_mats: Array[Material] = [_mat_pine_dark, _mat_cedar_mid, _mat_maple_red, _mat_sakura_soft]

	for t_i in range(trees.size()):
		var td: Dictionary = trees[t_i]
		var bp: Vector3 = td["pos"]
		var sc_h: float = float(td["h"])
		var sc_r: float = float(td["r"])
		var mk: int = int(td["mat_k"])

		trunk_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(sc_h * 0.85, sc_h, sc_h * 0.85)), bp + Vector3(0.0, 1.5 * sc_h, 0.0)))

		var offsets := [
			Vector3(0.0, 2.9 * sc_h, 0.0),
			Vector3(-0.62 * sc_r, 2.45 * sc_h, 0.35 * sc_r),
			Vector3(0.58 * sc_r, 2.55 * sc_h, -0.32 * sc_r),
		]
		var scales := [
			Vector3(sc_r, sc_r * 0.62, sc_r * 0.94),
			Vector3(sc_r * 0.78, sc_r * 0.52, sc_r * 0.76),
			Vector3(sc_r * 0.74, sc_r * 0.50, sc_r * 0.72),
		]
		var bucket: Array = crown_buckets[mk]
		for c_k in range(3):
			var b_c := Basis(Vector3.UP, float(t_i) * 1.1 + float(c_k) * 0.9).scaled(scales[c_k])
			bucket.append(Transform3D(b_c, bp + offsets[c_k]))

	_add_multimesh(_surroundings_root, trunk_m, _mat_bark, trunk_xforms, false)
	for m_i in range(4):
		var raw_b: Array = crown_buckets[m_i]
		if not raw_b.is_empty():
			var typed_b: Array[Transform3D] = []
			for xf in raw_b:
				typed_b.append(xf as Transform3D)
			_add_multimesh(_surroundings_root, crown_sp, crown_mats[m_i], typed_b, false)


# =============================================================================
# EXTRUDED 3D POLYGON RING / SLAB BUILDER (MATHEMATICALLY VERIFIED NORMALS!)
# =============================================================================
func _build_ring_prism_mesh(
	outer: PackedVector2Array,
	hole: PackedVector2Array,
	y_bot: float,
	y_top: float,
	build_inner_wall: bool,
	build_outer_wall: bool
) -> ArrayMesh:
	var am := ArrayMesh.new()
	if outer.size() < 3:
		return am

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var indices := PackedInt32Array()

	var cw_out: PackedVector2Array = GardenOutline.ensure_cw(outer)
	var simple_caps: Array[PackedVector2Array] = []
	if hole.size() >= 3:
		simple_caps = GardenOutline.subtract_polygon_to_simple(cw_out, GardenOutline.ensure_cw(hole))
	else:
		simple_caps.append(cw_out)

	# 1. Top Horizontal Face (+Y normal, verified clockwise winding in XZ)
	for sp in simple_caps:
		if sp.size() < 3:
			continue
		var tri_idx: PackedInt32Array = Geometry2D.triangulate_polygon(sp)
		var base_v: int = verts.size()
		for p in sp:
			verts.append(Vector3(p.x, y_top, p.y))
			norms.append(Vector3.UP)
		var k: int = 0
		while k + 2 < tri_idx.size():
			var a_i: int = tri_idx[k]
			var b_i: int = tri_idx[k + 1]
			var c_i: int = tri_idx[k + 2]
			var p0: Vector2 = sp[a_i]
			var p1: Vector2 = sp[b_i]
			var p2: Vector2 = sp[c_i]
			var cross_2d: float = (p1.x - p0.x) * (p2.y - p0.y) - (p1.y - p0.y) * (p2.x - p0.x)
			if cross_2d > 0.0:
				indices.append(base_v + a_i)
				indices.append(base_v + b_i)
				indices.append(base_v + c_i)
			elif cross_2d < 0.0:
				indices.append(base_v + a_i)
				indices.append(base_v + c_i)
				indices.append(base_v + b_i)
			k += 3

	# 2. Outer Vertical Wall (normals strictly outward from cw_out)
	if build_outer_wall:
		_append_extruded_wall(verts, norms, indices, cw_out, y_bot, y_top, true)

	# 3. Inner Vertical Wall (normals strictly inward into hole)
	if build_inner_wall and hole.size() >= 3:
		_append_extruded_wall(verts, norms, indices, GardenOutline.ensure_cw(hole), y_bot, y_top, false)

	if indices.is_empty():
		return am
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = indices
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return am


func _append_extruded_wall(
	verts: PackedVector3Array,
	norms: PackedVector3Array,
	indices: PackedInt32Array,
	cw_poly: PackedVector2Array,
	y_bot: float,
	y_top: float,
	face_outward: bool
) -> void:
	var n: int = cw_poly.size()
	for i in range(n):
		var p0: Vector2 = cw_poly[i]
		var p1: Vector2 = cw_poly[(i + 1) % n]
		var d: Vector2 = p1 - p0
		if d.length_squared() < 1e-8:
			continue
		var n2d: Vector2 = Vector2(d.y, -d.x).normalized() if face_outward else Vector2(-d.y, d.x).normalized()
		var n3 := Vector3(n2d.x, 0.0, n2d.y)

		var t0 := Vector3(p0.x, y_top, p0.y)
		var t1 := Vector3(p1.x, y_top, p1.y)
		var b0 := Vector3(p0.x, y_bot, p0.y)
		var b1 := Vector3(p1.x, y_bot, p1.y)

		var bv: int = verts.size()
		verts.append(t0)  # bv + 0
		verts.append(t1)  # bv + 1
		verts.append(b1)  # bv + 2
		verts.append(b0)  # bv + 3
		for _k in range(4):
			norms.append(n3)

		# Verify Godot CW front-face normal ((v2 - v0) x (v1 - v0)) aligns with desired normal n3
		var tri_n: Vector3 = (b1 - t0).cross(t1 - t0)
		if tri_n.dot(n3) >= 0.0:
			indices.append(bv)
			indices.append(bv + 1)
			indices.append(bv + 2)
			indices.append(bv)
			indices.append(bv + 2)
			indices.append(bv + 3)
		else:
			indices.append(bv)
			indices.append(bv + 2)
			indices.append(bv + 1)
			indices.append(bv)
			indices.append(bv + 3)
			indices.append(bv + 2)


func _build_drifting_motes() -> void:
	_mote_mm = MultiMesh.new()
	_mote_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mote_mm.instance_count = MOTE_COUNT
	var petal := PrismMesh.new()
	petal.size = Vector3(0.056, 0.068, 0.012)
	_mote_mm.mesh = petal

	_mote_mat = StandardMaterial3D.new()
	_mote_mat.albedo_color = Color(0.86, 0.24, 0.18)
	_mote_mat.roughness = 0.60

	_mote_mmi = MultiMeshInstance3D.new()
	_mote_mmi.multimesh = _mote_mm
	_mote_mmi.material_override = _mote_mat
	_mote_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mote_mmi)

	for i_m in range(MOTE_COUNT):
		_motes.append({
			"pos": Vector3(randf_range(-6.5, 6.5), randf_range(0.3, 4.2), randf_range(-5.2, 5.2)),
			"phase": randf_range(0.0, TAU),
			"speed": randf_range(0.28, 0.62),
		})


func update_camera_shadow_fit(cam_dist: float) -> void:
	## Tightly hugs the 4096x4096 shadow frustum around the current zoom distance so close-ups
	## get ultra-fine ~2mm shadow texels while wide shots cleanly shadow the full garden!
	if _sun == null:
		return
	var target_max: float = clampf(cam_dist + _courtyard_span * 0.72, 12.0, 32.0)
	if absf(target_max - _sun.directional_shadow_max_distance) > 0.20:
		_sun.directional_shadow_max_distance = target_max


func _process(delta: float) -> void:
	_time += delta

	if _blend_active:
		_blend_t = minf(1.0, _blend_t + delta / BLEND_DURATION)
		var u: float = _blend_t * _blend_t * (3.0 - 2.0 * _blend_t)
		var cur_st := {
			"sun_rot": (_from_state["sun_rot"] as Vector3).lerp(_to_state["sun_rot"] as Vector3, u),
			"sun_col": (_from_state["sun_col"] as Color).lerp(_to_state["sun_col"] as Color, u),
			"sun_energy": lerpf(float(_from_state["sun_energy"]), float(_to_state["sun_energy"]), u),
			"fill_col": (_from_state["fill_col"] as Color).lerp(_to_state["fill_col"] as Color, u),
			"fill_energy": lerpf(float(_from_state["fill_energy"]), float(_to_state["fill_energy"]), u),
			"sky_top": (_from_state["sky_top"] as Color).lerp(_to_state["sky_top"] as Color, u),
			"sky_horizon": (_from_state["sky_horizon"] as Color).lerp(_to_state["sky_horizon"] as Color, u),
			"ground_col": (_from_state["ground_col"] as Color).lerp(_to_state["ground_col"] as Color, u),
			"ambient_col": (_from_state["ambient_col"] as Color).lerp(_to_state["ambient_col"] as Color, u),
			"ambient_energy": lerpf(float(_from_state["ambient_energy"]), float(_to_state["ambient_energy"]), u),
			"night": lerpf(float(_from_state["night"]), float(_to_state["night"]), u),
		}
		_apply_lighting_values(cur_st)
		if _blend_t >= 1.0:
			_blend_active = false

	var is_firefly: bool = current_night_factor > 0.5
	for i in range(MOTE_COUNT):
		var d: Dictionary = _motes[i]
		var p: Vector3 = d["pos"]
		var ph: float = float(d["phase"])
		var spd: float = float(d["speed"])
		if is_firefly:
			p.x += sin(_time * 0.65 + ph) * 0.24 * delta
			p.y += cos(_time * 0.90 + ph * 1.3) * 0.16 * delta
			p.z += cos(_time * 0.55 + ph) * 0.22 * delta
			p.y = clampf(p.y, 0.35, 2.8)
			var pulse: float = 0.50 + 0.50 * sin(_time * 2.6 + ph)
			_mote_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (0.68 * pulse)), p))
		else:
			p.x += (0.42 + 0.18 * sin(_time + ph)) * spd * delta
			p.y -= 0.32 * spd * delta
			p.z += cos(_time * 0.8 + ph) * 0.24 * delta
			if p.y < 0.05 or p.x > _mote_span_x:
				p = Vector3(randf_range(-_mote_span_x, _mote_span_x * 0.55), randf_range(3.2, 4.8), randf_range(-_mote_span_z, _mote_span_z))
			var b := Basis.from_euler(Vector3(_time * 1.15 + ph, _time * 0.78, sin(_time + ph)))
			_mote_mm.set_instance_transform(i, Transform3D(b, p))
		d["pos"] = p
