class_name ZenProps
extends RefCounted
## Procedural 3D Sculptural Catalog of 27 Zen Garden Pieces:
## - 4 Zen Stones
## - 5 Living Water Features (Koi Pond, Tiered Waterfall, Winding Brook, Bamboo Fountain, Lotus Basin)
## - 7 Plant Features (Living Bonsai, Red Maple, Cherry Blossom, Black Pine, Bamboo Grove, Fern Tuft, Azalea Shrub)
## - 4 Moss Features (Moss Hillock, Velvet Moss Carpet, Moss Stepping Path, Moss Shrine Stone)
## - 4 Fire Features (Iron Fire Brazier, Stone Courtyard Hearth, Garden Fire Torch, Stone Fire Bowl)
## - 3 Architectural Accents (Stone Lantern, Vermilion Arch Bridge, Courtyard Torii Gate)

const CATALOG := [
	# ---- ZEN STONES ----
	{"id": "monolith", "name": "Standing Monolith", "jp": "Tateishi", "category": "stone", "rx": 0.44, "rz": 0.38, "depth": 0.065, "desc": "Craggy volcanic guardian boulder with mossy ridges."},
	{"id": "river_stone", "name": "Reclining Boulder", "jp": "Fuseishi", "category": "stone", "rx": 0.62, "rz": 0.44, "depth": 0.058, "desc": "Smooth water-worn slate boulder resting low in sand."},
	{"id": "cairn", "name": "Balance Cairn", "jp": "Tsumi-ishi", "category": "stone", "rx": 0.34, "rz": 0.34, "depth": 0.048, "desc": "Three stacked river pebbles poised in quiet balance."},
	{"id": "moss_cluster", "name": "Mossy Stone Island", "jp": "Shima-ishi", "category": "stone", "rx": 0.72, "rz": 0.56, "depth": 0.052, "desc": "Granite outcrop trio nestled in a velvet moss cushion."},

	# ---- WATER FEATURES ----
	{"id": "koi_pond", "name": "Koi Lotus Pond", "jp": "Ike", "category": "water", "rx": 1.05, "rz": 0.85, "depth": 0.055, "desc": "Stone-rimmed reflective pond with swimming 3D Koi and blooming lotus."},
	{"id": "stone_waterfall", "name": "Tiered Waterfall", "jp": "Taki", "category": "water", "rx": 0.78, "rz": 0.72, "depth": 0.058, "desc": "Mossy granite cascade pouring shimmering ribbons into a plunge pool."},
	{"id": "stone_stream", "name": "Winding Brook", "jp": "Yarimizu", "category": "water", "rx": 0.96, "rz": 0.48, "depth": 0.044, "desc": "Pebble-lined clear brook section—chain pieces or span with a bridge."},
	{"id": "bamboo_fountain", "name": "Bamboo Fountain", "jp": "Shishi-odoshi", "category": "water", "rx": 0.46, "rz": 0.40, "depth": 0.048, "desc": "Rocking bamboo water fountain with gentle hollow chime."},
	{"id": "koi_basin", "name": "Lotus Water Basin", "jp": "Tsukubai", "category": "water", "rx": 0.46, "rz": 0.46, "depth": 0.052, "desc": "Carved granite water basin with shimmering surface and pink lotus."},

	# ---- PLANT FEATURES ----
	{"id": "living_bonsai", "name": "Living Zen Bonsai", "jp": "Matsu-Bonsai", "category": "plant", "rx": 0.44, "rz": 0.38, "depth": 0.042, "desc": "Ceramic-pot Japanese bonsai that grows wild shoots over 5m—prune with Shears!"},
	{"id": "maple_bonsai", "name": "Red Maple Bonsai", "jp": "Momiji", "category": "plant", "rx": 0.46, "rz": 0.46, "depth": 0.045, "desc": "Sculpted crimson maple that sprouts new foliage over 5m—trimmable with Shears."},
	{"id": "cherry_blossom", "name": "Cherry Blossom", "jp": "Sakura", "category": "plant", "rx": 0.54, "rz": 0.54, "depth": 0.045, "desc": "Flowering sakura tree that blooms overgrown shoots over 5m—trimmable."},
	{"id": "black_pine", "name": "Windswept Black Pine", "jp": "Kuromatsu", "category": "plant", "rx": 0.52, "rz": 0.48, "depth": 0.048, "desc": "Classic gnarled niwaki pine that sprouts fresh needles over 5m—trimmable."},
	{"id": "bamboo_grove", "name": "Bamboo Grove", "jp": "Take-bayashi", "category": "plant", "rx": 0.48, "rz": 0.44, "depth": 0.040, "desc": "Cluster of tall segmented jade bamboo stalks swaying softly."},
	{"id": "fern_cluster", "name": "Woodland Ferns", "jp": "Shida", "category": "plant", "rx": 0.42, "rz": 0.42, "depth": 0.028, "desc": "Radiating rosette of arching emerald forest fern fronds."},
	{"id": "azalea_bush", "name": "Flowering Azalea", "jp": "Karikomi", "category": "plant", "rx": 0.50, "rz": 0.44, "depth": 0.032, "desc": "Clipped Japanese shrub that grows wild shoots over 5m—prune with Shears."},

	# ---- MOSS FEATURES (Grow over 5m — trim back with Shears!) ----
	{"id": "moss_mound", "name": "Moss Hillock", "jp": "Koke-yama", "category": "moss", "rx": 0.68, "rz": 0.54, "depth": 0.036, "desc": "Velvet moss mound that grows wild tufts after 5m—trim back with Shears!"},
	{"id": "moss_carpet", "name": "Velvet Moss Carpet", "jp": "Koke-niwa", "category": "moss", "rx": 0.96, "rz": 0.78, "depth": 0.020, "desc": "Wide cushion moss bed that spreads lush tufts over 5m—trimmable."},
	{"id": "moss_stepping_stones", "name": "Moss Stepping Path", "jp": "Tobi-ishi", "category": "moss", "rx": 0.92, "rz": 0.46, "depth": 0.024, "desc": "Flat stepping stones in living moss that creeps over stones in 5m—trimmable."},
	{"id": "moss_lantern_rock", "name": "Moss Shrine Stone", "jp": "Koke-iwa", "category": "moss", "rx": 0.62, "rz": 0.54, "depth": 0.048, "desc": "Ancient boulder draped in living moss that thickens over 5m—trimmable."},

	# ---- FIRE FEATURES (Flickering 3D Fire Physics!) ----
	{"id": "fire_brazier", "name": "Iron Fire Brazier", "jp": "Kagaribi", "category": "fire", "rx": 0.44, "rz": 0.44, "depth": 0.048, "desc": "Wrought-iron temple brazier with dancing wind-bent flames, embers & smoke."},
	{"id": "stone_firepit", "name": "Stone Courtyard Hearth", "jp": "Irori", "category": "fire", "rx": 0.70, "rz": 0.66, "depth": 0.052, "desc": "River-stone fire ring with glowing logs, crackling flame & rising sparks."},
	{"id": "bamboo_torch", "name": "Garden Fire Torch", "jp": "Taimatsu", "category": "fire", "rx": 0.26, "rz": 0.26, "depth": 0.040, "desc": "Slender iron-banded bamboo torch with lively flickering wind-swept flame."},
	{"id": "fire_bowl", "name": "Stone Fire Bowl", "jp": "Hi-bachi", "category": "fire", "rx": 0.42, "rz": 0.42, "depth": 0.044, "desc": "Carved granite hearth dish with brass rim and calm meditative flame."},

	# ---- ARCHITECTURAL ACCENTS ----
	{"id": "lantern", "name": "Stone Lantern", "jp": "Yukimi-doro", "category": "accent", "rx": 0.38, "rz": 0.38, "depth": 0.050, "desc": "Carved pagoda lantern with real flickering flame—extinguishable by water!"},
	{"id": "arch_bridge", "name": "Arch Footbridge", "jp": "Taiko-bashi", "category": "accent", "rx": 0.88, "rz": 0.42, "depth": 0.032, "desc": "Curved vermilion-and-cedar footbridge for sand rivers or flowing brooks."},
	{"id": "torii_mini", "name": "Garden Shrine Gate", "jp": "Torii", "category": "accent", "rx": 0.68, "rz": 0.28, "depth": 0.036, "desc": "Graceful vermilion wooden Japanese garden gate with dark lintel."},
]


static func get_spec(prop_id: String) -> Dictionary:
	for item in CATALOG:
		if String(item["id"]) == prop_id:
			return item
	return CATALOG[0]


static func create_prop(prop_id: String, scale_factor: float = 1.0, is_ghost: bool = false, seed_val: int = 0) -> ZenPropInstance:
	var spec: Dictionary = get_spec(prop_id)
	var inst := ZenPropInstance.new()
	inst.setup(
		prop_id,
		float(spec["rx"]),
		float(spec["rz"]),
		float(spec["depth"]),
		scale_factor,
		is_ghost
	)

	var use_seed: int = seed_val if seed_val > 0 else ((absi(hash(prop_id)) % 800000) + randi_range(1, 99999))
	inst.prop_seed = use_seed
	match prop_id:
		# Stones
		"monolith":
			_build_monolith(inst, use_seed)
		"river_stone":
			_build_river_stone(inst, use_seed)
		"cairn":
			_build_cairn(inst, use_seed)
		"moss_cluster":
			_build_moss_cluster(inst, use_seed)
		# Water Features
		"koi_pond":
			_build_koi_pond(inst, use_seed)
		"stone_waterfall":
			_build_stone_waterfall(inst, use_seed)
		"stone_stream":
			_build_stone_stream(inst, use_seed)
		"bamboo_fountain":
			_build_bamboo_fountain(inst)
		"koi_basin":
			_build_koi_basin(inst)
		# Plant Features
		"living_bonsai":
			_build_living_bonsai(inst)
		"maple_bonsai":
			_build_maple_bonsai(inst)
		"cherry_blossom":
			_build_cherry_blossom(inst)
		"black_pine":
			_build_black_pine(inst)
		"bamboo_grove":
			_build_bamboo_grove(inst)
		"fern_cluster":
			_build_fern_cluster(inst)
		"azalea_bush":
			_build_azalea_bush(inst, use_seed)
		# Moss Features
		"moss_mound":
			_build_moss_mound(inst, use_seed)
		"moss_carpet":
			_build_moss_carpet(inst, use_seed)
		"moss_stepping_stones":
			_build_moss_stepping_stones(inst, use_seed)
		"moss_lantern_rock":
			_build_moss_lantern_rock(inst, use_seed)
		# Fire Features
		"fire_brazier":
			_build_fire_brazier(inst, is_ghost)
		"stone_firepit":
			_build_stone_firepit(inst, use_seed, is_ghost)
		"bamboo_torch":
			_build_bamboo_torch(inst, is_ghost)
		"fire_bowl":
			_build_fire_bowl(inst, is_ghost)
		# Accents
		"lantern":
			_build_lantern(inst, is_ghost)
		"arch_bridge":
			_build_arch_bridge(inst)
		"torii_mini":
			_build_torii_mini(inst)
		_:
			_build_monolith(inst, use_seed)

	if is_ghost:
		_apply_ghost_material(inst)
	return inst


static func _make_stone_mat(col_a: Color, col_b: Color, moss_amt: float, rough: float = 0.85) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/zen_stone.gdshader")
	mat.set_shader_parameter("rock_color_a", col_a)
	mat.set_shader_parameter("rock_color_b", col_b)
	mat.set_shader_parameter("moss_color", Color(0.24, 0.43, 0.19))
	mat.set_shader_parameter("moss_amount", moss_amt)
	mat.set_shader_parameter("rock_roughness", rough)
	return mat


static func _make_foliage_mat(base_col: Color, hi_col: Color, leaf_sc: float = 14.0, rim: float = 0.24, rough: float = 0.84) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/zen_foliage.gdshader")
	mat.set_shader_parameter("color_base", base_col)
	mat.set_shader_parameter("color_highlight", hi_col)
	mat.set_shader_parameter("leaf_scale", leaf_sc)
	mat.set_shader_parameter("subsurface_rim", rim)
	mat.set_shader_parameter("rough_val", rough)
	return mat


static func _make_wood_mat(light_col: Color, dark_col: Color, grain_sc: float = 8.5, rough: float = 0.64) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/zen_wood.gdshader")
	mat.set_shader_parameter("wood_light", light_col)
	mat.set_shader_parameter("wood_dark", dark_col)
	mat.set_shader_parameter("grain_scale", grain_sc)
	mat.set_shader_parameter("plank_freq", 0.0)
	mat.set_shader_parameter("base_roughness", rough)
	return mat


static func _make_std_mat(albedo: Color, rough: float = 0.72, metallic: float = 0.0, emission: Color = Color.BLACK, emission_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = rough
	m.metallic = metallic
	if emission_e > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = emission_e
	return m


static func _build_organic_rock_mesh(extents: Vector3, seed_val: int, cragginess: float = 0.24, flat_bottom: bool = true) -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 12
	sphere.rings = 9

	var st := SurfaceTool.new()
	st.create_from(sphere, 0)
	var mdt := MeshDataTool.new()
	mdt.create_from_surface(st.commit(), 0)

	var p1: float = float(seed_val % 97) * 0.17
	var p2: float = float((seed_val / 7) % 89) * 0.23
	var p3: float = float((seed_val / 19) % 73) * 0.31

	for i in range(mdt.get_vertex_count()):
		var v: Vector3 = mdt.get_vertex(i)
		var n1: float = sin(v.x * 2.9 + p1) * cos(v.y * 2.4 + p2) * sin(v.z * 3.1 + p3)
		var n2: float = sin((v.x + v.z) * 5.2 - p2) * cos((v.y - v.x) * 4.7 + p1) * 0.45
		var disp: float = 1.0 + (n1 + n2) * cragginess
		var nv := Vector3(v.x * extents.x * disp, v.y * extents.y * disp, v.z * extents.z * disp)
		if flat_bottom and nv.y < -extents.y * 0.28:
			nv.y = lerpf(nv.y, -extents.y * 0.28, 0.72)
		nv.y += extents.y * 0.48
		mdt.set_vertex(i, nv)

	var out_mesh := ArrayMesh.new()
	mdt.commit_to_surface(out_mesh)
	var st2 := SurfaceTool.new()
	st2.create_from(out_mesh, 0)
	st2.generate_normals()
	return st2.commit()


static func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, sc: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = sc
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


# =============================================================================
# ZEN STONES
# =============================================================================
static func _build_monolith(parent: ZenPropInstance, seed_val: int) -> void:
	var mat: Material = _make_stone_mat(Color(0.32, 0.33, 0.36), Color(0.17, 0.18, 0.21), 0.46, 0.86)
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.42, 0.76, 0.34), seed_val, 0.26, true), mat, Vector3.ZERO, Vector3(0.04, 0.0, -0.05))
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.24, 0.28, 0.22), seed_val + 41, 0.22, true), mat, Vector3(0.26, -0.02, 0.14), Vector3(0.0, 0.7, 0.08))


static func _build_river_stone(parent: ZenPropInstance, seed_val: int) -> void:
	var mat: Material = _make_stone_mat(Color(0.36, 0.37, 0.38), Color(0.22, 0.23, 0.25), 0.30, 0.68)
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.62, 0.29, 0.43), seed_val, 0.14, true), mat, Vector3(0.0, -0.02, 0.0))


static func _build_cairn(parent: ZenPropInstance, seed_val: int) -> void:
	var mat1: Material = _make_stone_mat(Color(0.38, 0.37, 0.36), Color(0.22, 0.22, 0.24), 0.22, 0.72)
	var mat2: Material = _make_stone_mat(Color(0.46, 0.44, 0.41), Color(0.28, 0.27, 0.26), 0.14, 0.66)
	var mat3: Material = _make_stone_mat(Color(0.31, 0.33, 0.35), Color(0.18, 0.19, 0.21), 0.08, 0.62)
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.34, 0.15, 0.30), seed_val, 0.10, true), mat1, Vector3.ZERO)
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.24, 0.12, 0.21), seed_val + 13, 0.10, true), mat2, Vector3(0.01, 0.21, -0.01), Vector3(0.02, 0.4, -0.02))
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.15, 0.09, 0.14), seed_val + 29, 0.09, true), mat3, Vector3(-0.01, 0.37, 0.01), Vector3(-0.03, 1.1, 0.03))


static func _build_moss_cluster(parent: ZenPropInstance, seed_val: int) -> void:
	var moss_mat: Material = _make_foliage_mat(Color(0.18, 0.36, 0.14), Color(0.32, 0.54, 0.20), 19.0, 0.18, 0.94)
	var rock_mat: Material = _make_stone_mat(Color(0.34, 0.35, 0.37), Color(0.18, 0.19, 0.21), 0.56, 0.88)
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.72, 0.15, 0.56), seed_val + 3, 0.12, true), moss_mat, Vector3(0.0, -0.03, 0.0))
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.30, 0.42, 0.26), seed_val + 11, 0.26, true), rock_mat, Vector3(-0.14, 0.04, -0.04))
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.22, 0.26, 0.20), seed_val + 23, 0.24, true), rock_mat, Vector3(0.22, 0.02, 0.09), Vector3(0.0, 1.2, 0.0))
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.16, 0.18, 0.15), seed_val + 37, 0.22, true), rock_mat, Vector3(0.06, 0.02, -0.22), Vector3(0.0, 2.3, 0.0))
	_attach_moss_overgrowth(parent, 0.68, 0.52, 0.05, 8, seed_val + 91)


static func _make_water_mat(radius_norm: float = 0.5, flow_spd: float = 0.85, ripple_sc: float = 9.5) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/zen_water.gdshader")
	m.set_shader_parameter("radius_norm", radius_norm)
	m.set_shader_parameter("flow_speed", flow_spd)
	m.set_shader_parameter("ripple_scale", ripple_sc)
	return m


static func _make_waterfall_mat(speed: float = 2.6) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/zen_waterfall.gdshader")
	m.set_shader_parameter("cascade_speed", speed)
	return m


static func _build_subdivided_disc(radius: float, radial_segs: int = 28, ring_steps: int = 5) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	verts.append(Vector3.ZERO)
	norms.append(Vector3.UP)
	uvs.append(Vector2(0.5, 0.5))

	for r_i in range(1, ring_steps + 1):
		var rad: float = radius * (float(r_i) / float(ring_steps))
		for s_i in range(radial_segs):
			var a: float = float(s_i) * TAU / float(radial_segs)
			var vx: float = cos(a) * rad
			var vz: float = sin(a) * rad
			verts.append(Vector3(vx, 0.0, vz))
			norms.append(Vector3.UP)
			uvs.append(Vector2(0.5 + vx / (2.0 * radius), 0.5 + vz / (2.0 * radius)))

	# Center fan (clockwise upward winding)
	for s_i in range(radial_segs):
		var nxt: int = (s_i + 1) % radial_segs
		indices.append(0)
		indices.append(1 + s_i)
		indices.append(1 + nxt)

	# Concentric rings
	for r_i in range(1, ring_steps):
		var inner_start: int = 1 + (r_i - 1) * radial_segs
		var outer_start: int = 1 + r_i * radial_segs
		for s_i in range(radial_segs):
			var nxt_r: int = (s_i + 1) % radial_segs
			var i0: int = inner_start + s_i
			var i1: int = inner_start + nxt_r
			var o0: int = outer_start + s_i
			var o1: int = outer_start + nxt_r
			indices.append(i0)
			indices.append(o0)
			indices.append(o1)
			indices.append(i0)
			indices.append(o1)
			indices.append(i1)

	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static func _build_curved_stream_mesh(length: float = 1.80, half_width: float = 0.27, segs_l: int = 24, segs_w: int = 5) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	for li in range(segs_l + 1):
		var u: float = float(li) / float(segs_l)
		var px: float = (u - 0.5) * length
		var pz: float = sin((u - 0.5) * PI * 1.35) * 0.22
		# Gentle pinch at ends so connected segments blend seamlessly
		var pinch: float = 0.86 + 0.14 * sin(u * PI)
		var hw: float = half_width * pinch
		for wi in range(segs_w + 1):
			var v: float = float(wi) / float(segs_w)
			var off_z: float = (v - 0.5) * 2.0 * hw
			verts.append(Vector3(px, 0.0, pz + off_z))
			norms.append(Vector3.UP)
			uvs.append(Vector2(u, v))

	var stride: int = segs_w + 1
	for li in range(segs_l):
		for wi in range(segs_w):
			var i00: int = li * stride + wi
			var i10: int = (li + 1) * stride + wi
			var i01: int = li * stride + wi + 1
			var i11: int = (li + 1) * stride + wi + 1
			indices.append(i00)
			indices.append(i10)
			indices.append(i11)
			indices.append(i00)
			indices.append(i11)
			indices.append(i01)

	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


# =============================================================================
# WATER FEATURES
# =============================================================================
static func _build_koi_pond(parent: ZenPropInstance, seed_val: int) -> void:
	var stone_mat := _make_stone_mat(Color(0.36, 0.38, 0.40), Color(0.18, 0.20, 0.22), 0.52, 0.78)
	var dark_bed := _make_std_mat(Color(0.05, 0.13, 0.17), 0.92)
	var water_mat := _make_water_mat(0.88, 0.72, 8.8)
	var pad_mat := _make_foliage_mat(Color(0.16, 0.42, 0.18), Color(0.30, 0.58, 0.24), 16.0, 0.16, 0.64)
	var lotus_mat := _make_std_mat(Color(0.97, 0.65, 0.76), 0.52)
	var koi_orange := _make_std_mat(Color(0.96, 0.42, 0.14), 0.35)
	var koi_white := _make_std_mat(Color(0.96, 0.94, 0.90), 0.35)

	# Dark pond floor + crisp subdivided reflective water surface (zero radial clamping artifacts!)
	var bed := CylinderMesh.new(); bed.top_radius = 0.92; bed.bottom_radius = 0.94; bed.height = 0.08; bed.radial_segments = 28
	_add_mesh(parent, bed, dark_bed, Vector3(0.0, 0.02, 0.0), Vector3.ZERO, Vector3(1.06, 1.0, 0.86))
	var wat_m: ArrayMesh = _build_subdivided_disc(0.88, 32, 6)
	var wat_mi := _add_mesh(parent, wat_m, water_mat, Vector3(0.0, 0.115, 0.0), Vector3.ZERO, Vector3(1.05, 1.0, 0.85))
	wat_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Natural ring of mossy border stones around perimeter
	var rim_count: int = 12
	for k in range(rim_count):
		var a: float = float(k) * TAU / float(rim_count) + sin(float(k) * 1.7) * 0.12
		var px: float = cos(a) * 0.92
		var pz: float = sin(a) * 0.74
		var ext := Vector3(0.24 + float(k % 3) * 0.05, 0.12 + float((k + 1) % 3) * 0.04, 0.20)
		_add_mesh(parent, _build_organic_rock_mesh(ext, seed_val + k * 13, 0.18, true), stone_mat, Vector3(px, 0.02, pz), Vector3(0.0, a, 0.0))

	# Lily pads & blooming pink lotus
	var pad := CylinderMesh.new(); pad.top_radius = 0.14; pad.bottom_radius = 0.14; pad.height = 0.012
	_add_mesh(parent, pad, pad_mat, Vector3(-0.36, 0.13, -0.18))
	_add_mesh(parent, pad, pad_mat, Vector3(-0.20, 0.13, -0.32), Vector3.ZERO, Vector3(0.75, 1.0, 0.75))
	_add_mesh(parent, pad, pad_mat, Vector3(0.42, 0.13, 0.22), Vector3.ZERO, Vector3(0.85, 1.0, 0.85))
	var pet := SphereMesh.new(); pet.radius = 0.045; pet.height = 0.095
	for lp in range(6):
		var la: float = float(lp) * TAU / 6.0
		_add_mesh(parent, pet, lotus_mat, Vector3(-0.36 + cos(la) * 0.05, 0.16, -0.18 + sin(la) * 0.05), Vector3(sin(la) * 0.45, 0.0, -cos(la) * 0.45), Vector3(0.7, 1.0, 0.5))

	# Two animated swimming 3D Koi fish gliding peacefully beneath the translucent water surface!
	var fish_body := SphereMesh.new(); fish_body.radius = 0.045; fish_body.height = 0.20
	var fish_tail := PrismMesh.new(); fish_tail.size = Vector3(0.015, 0.09, 0.08)

	var orb_a := Node3D.new(); orb_a.position = Vector3(0.02, 0.095, 0.0); parent.add_child(orb_a)
	parent.koi_orbit_a = orb_a
	_add_mesh(orb_a, fish_body, koi_orange, Vector3(0.36, 0.0, 0.0), Vector3(PI * 0.5, 0.0, 0.0), Vector3(0.75, 1.0, 0.55))
	_add_mesh(orb_a, fish_tail, koi_white, Vector3(0.36, 0.0, -0.11), Vector3(0.0, 0.0, PI * 0.5))

	var orb_b := Node3D.new(); orb_b.position = Vector3(-0.06, 0.09, 0.04); parent.add_child(orb_b)
	parent.koi_orbit_b = orb_b
	_add_mesh(orb_b, fish_body, koi_white, Vector3(0.50, 0.0, 0.0), Vector3(-PI * 0.5, 0.0, 0.0), Vector3(0.70, 0.92, 0.52))
	_add_mesh(orb_b, fish_tail, koi_orange, Vector3(0.50, 0.0, 0.10), Vector3(0.0, 0.0, PI * 0.5))


static func _build_stone_waterfall(parent: ZenPropInstance, seed_val: int) -> void:
	var cliff_mat := _make_stone_mat(Color(0.30, 0.32, 0.35), Color(0.15, 0.16, 0.19), 0.62, 0.82)
	var water_mat := _make_water_mat(0.45, 1.45, 12.0)
	var fall_mat := _make_waterfall_mat(2.8)
	var foam_mat := _make_std_mat(Color(0.90, 0.97, 0.99), 0.38, 0.0, Color(0.76, 0.90, 0.94), 0.34)
	foam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	foam_mat.albedo_color.a = 0.68

	# Stacked mossy cliff boulders forming upper & middle waterfall ledges
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.58, 0.62, 0.42), seed_val, 0.25, true), cliff_mat, Vector3(0.0, 0.08, -0.24))
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.36, 0.40, 0.34), seed_val + 17, 0.24, true), cliff_mat, Vector3(-0.36, 0.02, -0.06))
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.34, 0.36, 0.32), seed_val + 31, 0.24, true), cliff_mat, Vector3(0.36, 0.02, -0.04))
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.36, 0.22, 0.28), seed_val + 43, 0.18, true), cliff_mat, Vector3(0.0, 0.24, 0.04))

	# Animated flowing translucent waterfall curtains (subdivided ribbons using zen_waterfall.gdshader!)
	var upper_sheet := PlaneMesh.new()
	upper_sheet.size = Vector2(0.24, 0.50)
	upper_sheet.subdivide_width = 6
	upper_sheet.subdivide_depth = 12
	var u_mi := _add_mesh(parent, upper_sheet, fall_mat, Vector3(0.0, 0.64, -0.01), Vector3(PI * 0.5 - 0.24, 0.0, 0.0))
	u_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var lower_sheet := PlaneMesh.new()
	lower_sheet.size = Vector2(0.30, 0.38)
	lower_sheet.subdivide_width = 6
	lower_sheet.subdivide_depth = 10
	var l_mi := _add_mesh(parent, lower_sheet, fall_mat, Vector3(0.0, 0.27, 0.19), Vector3(PI * 0.5 - 0.20, 0.0, 0.0))
	l_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Plunge pool at front base + animated rippling disc & frothy foam ring
	var pool := CylinderMesh.new(); pool.top_radius = 0.52; pool.bottom_radius = 0.56; pool.height = 0.10; pool.radial_segments = 22
	_add_mesh(parent, pool, cliff_mat, Vector3(0.0, 0.05, 0.26))
	var wat_m: ArrayMesh = _build_subdivided_disc(0.45, 24, 5)
	var wat_mi := _add_mesh(parent, wat_m, water_mat, Vector3(0.0, 0.115, 0.26))
	wat_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var foam := TorusMesh.new(); foam.inner_radius = 0.07; foam.outer_radius = 0.18; foam.rings = 16; foam.ring_segments = 8
	var f_mi := _add_mesh(parent, foam, foam_mat, Vector3(0.0, 0.128, 0.22))
	f_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.waterfall_foam = f_mi


static func _build_stone_stream(parent: ZenPropInstance, seed_val: int) -> void:
	var stone_mat := _make_stone_mat(Color(0.38, 0.40, 0.41), Color(0.20, 0.22, 0.24), 0.45, 0.78)
	var water_mat := _make_water_mat(0.75, 1.55, 11.5)
	var dark_bed := _make_std_mat(Color(0.08, 0.18, 0.22), 0.90)

	# Single continuous smooth curved river bed & water ribbon (ZERO overlapping circle seams or Z-fighting!)
	var bed_mesh: ArrayMesh = _build_curved_stream_mesh(1.82, 0.30, 24, 4)
	_add_mesh(parent, bed_mesh, dark_bed, Vector3(0.0, 0.025, 0.0))
	var wat_mesh: ArrayMesh = _build_curved_stream_mesh(1.78, 0.26, 24, 5)
	var wat_mi := _add_mesh(parent, wat_mesh, water_mat, Vector3(0.0, 0.068, 0.0))
	wat_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Natural wet river pebbles flanking both curving banks
	for i in range(6):
		var u: float = float(i) / 5.0
		var px: float = (u - 0.5) * 1.62
		var pz: float = sin((u - 0.5) * PI * 1.35) * 0.22
		for side in [-1.0, 1.0]:
			var ext := Vector3(0.16 + float((i + int(side > 0)) % 2) * 0.04, 0.085, 0.14)
			_add_mesh(parent, _build_organic_rock_mesh(ext, seed_val + i * 19 + int(side * 7), 0.16, true), stone_mat, Vector3(px + side * 0.05, 0.015, pz + side * 0.31))


static func _build_bamboo_fountain(parent: ZenPropInstance) -> void:
	var stone_mat := _make_stone_mat(Color(0.35, 0.37, 0.36), Color(0.20, 0.22, 0.22), 0.52, 0.82)
	var bam_mat := _make_wood_mat(Color(0.54, 0.62, 0.30), Color(0.36, 0.44, 0.19), 11.5, 0.50)
	var bam_dark := _make_wood_mat(Color(0.38, 0.46, 0.22), Color(0.24, 0.31, 0.14), 10.0, 0.58)
	var water_mat := _make_water_mat(0.30, 1.05, 14.0)

	var rim := CylinderMesh.new(); rim.top_radius = 0.36; rim.bottom_radius = 0.40; rim.height = 0.22; rim.radial_segments = 18
	_add_mesh(parent, rim, stone_mat, Vector3(0.08, 0.11, 0.0))
	var wat_m: ArrayMesh = _build_subdivided_disc(0.31, 20, 4)
	var wat_mi := _add_mesh(parent, wat_m, water_mat, Vector3(0.08, 0.225, 0.0))
	wat_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var post := CylinderMesh.new(); post.top_radius = 0.042; post.bottom_radius = 0.048; post.height = 0.82
	_add_mesh(parent, post, bam_dark, Vector3(-0.28, 0.41, 0.0))
	var spout := CylinderMesh.new(); spout.top_radius = 0.028; spout.bottom_radius = 0.032; spout.height = 0.36
	_add_mesh(parent, spout, bam_mat, Vector3(-0.12, 0.68, 0.0), Vector3(0.0, 0.0, -1.25))

	var up := CylinderMesh.new(); up.top_radius = 0.024; up.bottom_radius = 0.026; up.height = 0.42
	_add_mesh(parent, up, bam_dark, Vector3(0.02, 0.26, -0.14))
	_add_mesh(parent, up, bam_dark, Vector3(0.02, 0.26, 0.14))

	var pivot := Node3D.new()
	pivot.position = Vector3(0.02, 0.42, 0.0)
	parent.add_child(pivot)
	parent.bamboo_arm = pivot

	var arm := CylinderMesh.new(); arm.top_radius = 0.036; arm.bottom_radius = 0.040; arm.height = 0.56
	_add_mesh(pivot, arm, bam_mat, Vector3(0.04, 0.0, 0.0), Vector3(0.0, 0.0, PI * 0.5))


static func _build_koi_basin(parent: ZenPropInstance) -> void:
	var stone_mat := _make_stone_mat(Color(0.42, 0.43, 0.44), Color(0.24, 0.25, 0.27), 0.38, 0.80)
	var water_mat := _make_water_mat(0.36, 0.62, 13.0)
	var pad_mat := _make_foliage_mat(Color(0.18, 0.42, 0.18), Color(0.32, 0.58, 0.24), 16.0, 0.16, 0.66)
	var lotus_mat := _make_std_mat(Color(0.96, 0.64, 0.74), 0.55)
	var center_mat := _make_std_mat(Color(0.98, 0.84, 0.34), 0.60)

	var bowl := CylinderMesh.new(); bowl.top_radius = 0.44; bowl.bottom_radius = 0.36; bowl.height = 0.30; bowl.radial_segments = 22
	_add_mesh(parent, bowl, stone_mat, Vector3(0.0, 0.15, 0.0))
	var rim := TorusMesh.new(); rim.inner_radius = 0.32; rim.outer_radius = 0.46; rim.rings = 22; rim.ring_segments = 10
	_add_mesh(parent, rim, stone_mat, Vector3(0.0, 0.30, 0.0))
	var wat_m: ArrayMesh = _build_subdivided_disc(0.36, 22, 4)
	var wat_mi := _add_mesh(parent, wat_m, water_mat, Vector3(0.0, 0.295, 0.0))
	wat_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var pad := CylinderMesh.new(); pad.top_radius = 0.10; pad.bottom_radius = 0.10; pad.height = 0.012
	_add_mesh(parent, pad, pad_mat, Vector3(-0.11, 0.31, 0.08))
	_add_mesh(parent, pad, pad_mat, Vector3(0.14, 0.31, -0.09), Vector3.ZERO, Vector3(0.8, 1.0, 0.8))

	var petal := SphereMesh.new(); petal.radius = 0.042; petal.height = 0.09
	for k in range(6):
		var a: float = float(k) * TAU / 6.0
		_add_mesh(parent, petal, lotus_mat, Vector3(-0.11 + cos(a) * 0.048, 0.34, 0.08 + sin(a) * 0.048), Vector3(sin(a) * 0.48, 0.0, -cos(a) * 0.48), Vector3(0.7, 1.0, 0.5))
	var core := SphereMesh.new(); core.radius = 0.028; core.height = 0.04
	_add_mesh(parent, core, center_mat, Vector3(-0.11, 0.35, 0.08))


# =============================================================================
# GROWTH OVERGROWTH HELPERS (MOSS TUFTS & BONSAI SHOOTS FOR 5-MIN GROWTH!)
# =============================================================================
static func _attach_moss_overgrowth(parent: ZenPropInstance, rx: float, rz: float, base_y: float, count: int, seed_val: int) -> void:
	parent.growth_kind = "moss"
	parent.clipping_color = Color(0.32, 0.58, 0.20)
	var lush_a := _make_foliage_mat(Color(0.24, 0.48, 0.16), Color(0.42, 0.68, 0.22), 20.0, 0.22, 0.92)
	var lush_b := _make_foliage_mat(Color(0.30, 0.56, 0.18), Color(0.50, 0.76, 0.25), 22.0, 0.26, 0.90)
	var tuft_mesh := _build_organic_rock_mesh(Vector3(0.24, 0.15, 0.22), seed_val, 0.24, true)
	var stalk_m := CylinderMesh.new(); stalk_m.top_radius = 0.008; stalk_m.bottom_radius = 0.014; stalk_m.height = 0.18
	for i in range(count):
		var a: float = float(i) * TAU / float(count) + sin(float(seed_val + i)) * 0.25
		var ring_m: float = 0.55 + float(i % 3) * 0.28
		var px: float = cos(a) * rx * ring_m
		var pz: float = sin(a) * rz * ring_m
		var holder := Node3D.new()
		holder.position = Vector3(px, base_y, pz)
		holder.rotation.y = a
		parent.add_child(holder)
		var tuft_mi := _add_mesh(holder, tuft_mesh, lush_a if (i % 2) == 0 else lush_b, Vector3.ZERO)
		tuft_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Wild bright mossy grass-blade sprouts on mature overgrowth
		var st1 := _add_mesh(holder, stalk_m, lush_b, Vector3(0.04, 0.12, 0.02), Vector3(0.20, 0.0, -0.18))
		st1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var st2 := _add_mesh(holder, stalk_m, lush_a, Vector3(-0.04, 0.10, -0.03), Vector3(-0.18, 0.0, 0.22))
		st2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var t_sc := Vector3(0.85 + float(i % 3) * 0.22, 0.85 + float((i + 1) % 3) * 0.25, 0.85 + float(i % 3) * 0.22)
		parent.register_growth_part(holder, t_sc, float(i) / float(maxi(1, count)) * 0.65)


static func _attach_bonsai_shoots(parent: ZenPropInstance, host_node: Node3D, anchors: Array, shoot_col: Color, tip_col: Color, seed_val: int) -> void:
	parent.growth_kind = "bonsai"
	parent.clipping_color = shoot_col
	var twig_mat := _make_wood_mat(Color(0.36, 0.26, 0.18), Color(0.22, 0.15, 0.10), 10.0, 0.84)
	var leaf_a := _make_foliage_mat(shoot_col * 0.82, tip_col, 16.0, 0.30, 0.78)
	var leaf_b := _make_foliage_mat(shoot_col, tip_col.lerp(Color.WHITE, 0.16), 18.0, 0.34, 0.74)
	var twig_m := CylinderMesh.new(); twig_m.top_radius = 0.008; twig_m.bottom_radius = 0.016; twig_m.height = 0.24
	var puff_m := _build_organic_rock_mesh(Vector3(0.18, 0.11, 0.16), seed_val, 0.26, false)

	for i in range(anchors.size()):
		var an: Dictionary = anchors[i]
		var holder := Node3D.new()
		holder.position = an["pos"]
		holder.rotation = an["rot"]
		host_node.add_child(holder)
		var tw_mi := _add_mesh(holder, twig_m, twig_mat, Vector3(0.0, 0.11, 0.0))
		tw_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pf1 := _add_mesh(holder, puff_m, leaf_a if (i % 2) == 0 else leaf_b, Vector3(0.0, 0.22, 0.0))
		pf1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pf2 := _add_mesh(holder, puff_m, leaf_b if (i % 2) == 0 else leaf_a, Vector3(0.06, 0.28, 0.03), Vector3.ZERO, Vector3(0.75, 0.75, 0.75))
		pf2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var t_sc: Vector3 = an.get("sc", Vector3.ONE)
		parent.register_growth_part(holder, t_sc, float(i) / float(maxi(1, anchors.size())) * 0.68)


static func _attach_flame_plume(parent: ZenPropInstance, origin: Vector3, width: float, height: float, strength: float, is_ghost: bool) -> void:
	parent.is_fire_feature = true
	parent.is_lit = true
	parent.fire_origin_local = origin
	parent.fire_strength = strength

	var flame_root := Node3D.new()
	flame_root.position = origin
	parent.add_child(flame_root)
	parent.fire_flame_node = flame_root

	var sh: Shader = load("res://shaders/zen_fire.gdshader")
	var quad := QuadMesh.new()
	quad.size = Vector2(width, height)
	quad.subdivide_width = 4
	quad.subdivide_depth = 8

	# 3 crossed volumetric flame planes (0, 60, 120 deg) so flames look rich & 3D from every orbit angle!
	for k in range(3):
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("flame_speed", 4.8 + float(k) * 0.7)
		mat.set_shader_parameter("intensity", 1.15)
		parent.fire_mats.append(mat)

		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = mat
		mi.position = Vector3(0.0, height * 0.44, 0.0)
		mi.rotation.y = float(k) * PI / 3.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame_root.add_child(mi)

	if not is_ghost:
		var fl := OmniLight3D.new()
		fl.position = origin + Vector3(0.0, height * 0.52, 0.0)
		fl.light_color = Color(1.0, 0.64, 0.24)
		fl.light_energy = strength * 2.1
		fl.omni_range = 4.6 * clampf(strength, 0.7, 1.4)
		fl.omni_attenuation = 1.35
		fl.shadow_enabled = false
		parent.add_child(fl)
		parent.fire_light = fl


static func _add_branch_segment(
	parent: Node3D,
	p_from: Vector3,
	p_to: Vector3,
	r_bot: float,
	r_top: float,
	mat: Material,
	add_joint_knot: bool = true
) -> void:
	## Connects p_from -> p_to with an exact oriented tapered cylinder + subtle overlap & rounded knot
	## so tree trunks, elbows, and limbs are 100% seamlessly connected from every viewing angle!
	var seg: Vector3 = p_to - p_from
	var seg_len: float = seg.length()
	if seg_len < 0.005:
		return
	var dir: Vector3 = seg / seg_len
	var cyl := CylinderMesh.new()
	cyl.top_radius = r_top
	cyl.bottom_radius = r_bot
	cyl.height = seg_len + 0.04
	cyl.radial_segments = 10

	var up_ref := Vector3.FORWARD if absf(dir.y) > 0.985 else Vector3.UP
	var x_axis: Vector3 = up_ref.cross(dir).normalized()
	var z_axis: Vector3 = x_axis.cross(dir).normalized()
	var basis := Basis(x_axis, dir, z_axis)

	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.material_override = mat
	mi.transform = Transform3D(basis, (p_from + p_to) * 0.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)

	if add_joint_knot:
		var kn := SphereMesh.new()
		kn.radius = r_top * 1.05
		kn.height = r_top * 2.10
		kn.radial_segments = 8
		kn.rings = 5
		var kmi := MeshInstance3D.new()
		kmi.mesh = kn
		kmi.material_override = mat
		kmi.position = p_to
		kmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		parent.add_child(kmi)


static func _add_canopy_pad(parent: Node3D, tip_pos: Vector3, ext: Vector3, seed_val: int, mat: Material, cragginess: float = 0.17, flat_bottom: bool = true) -> Vector3:
	## Places an organic foliage cloud/pad so the branch tip penetrates squarely into its lower interior.
	## Returns the true visual center of the placed foliage pad (for anchoring growth shoots cleanly).
	var mesh_pos := tip_pos - Vector3(0.0, ext.y * 0.28, 0.0)
	_add_mesh(parent, _build_organic_rock_mesh(ext, seed_val, cragginess, flat_bottom), mat, mesh_pos)
	return mesh_pos + Vector3(0.0, ext.y * 0.48, 0.0)


# =============================================================================
# PLANT FEATURES (SEAMLESSLY CONNECTED TRUNKS, BRANCHES, CANOPIES & SHOOTS!)
# =============================================================================
static func _build_living_bonsai(parent: ZenPropInstance) -> void:
	# Authentic Ceramic-Pot Japanese Living Zen Bonsai (Matsu-Bonsai)
	var stand_mat := _make_wood_mat(Color(0.28, 0.18, 0.12), Color(0.15, 0.09, 0.06), 8.5, 0.48)
	var pot_mat := _make_std_mat(Color(0.13, 0.22, 0.35), 0.26, 0.12)
	var moss_mat := _make_foliage_mat(Color(0.18, 0.38, 0.15), Color(0.32, 0.56, 0.21), 22.0, 0.18, 0.94)
	var bark_mat := _make_wood_mat(Color(0.36, 0.25, 0.17), Color(0.21, 0.14, 0.09), 11.0, 0.86)
	var foliage_a := _make_foliage_mat(Color(0.12, 0.33, 0.16), Color(0.26, 0.52, 0.23), 16.0, 0.26, 0.82)
	var foliage_b := _make_foliage_mat(Color(0.16, 0.40, 0.19), Color(0.32, 0.58, 0.26), 18.0, 0.28, 0.80)

	# Lacquered cedar display stand & glazed indigo ceramic bonsai tray
	var stand := BoxMesh.new(); stand.size = Vector3(0.76, 0.06, 0.56)
	_add_mesh(parent, stand, stand_mat, Vector3(0.0, 0.03, 0.0))
	var pot := BoxMesh.new(); pot.size = Vector3(0.68, 0.18, 0.48)
	_add_mesh(parent, pot, pot_mat, Vector3(0.0, 0.15, 0.0))
	var rim := BoxMesh.new(); rim.size = Vector3(0.73, 0.035, 0.53)
	_add_mesh(parent, rim, pot_mat, Vector3(0.0, 0.24, 0.0))
	var soil := BoxMesh.new(); soil.size = Vector3(0.60, 0.04, 0.40)
	_add_mesh(parent, soil, moss_mat, Vector3(0.0, 0.245, 0.0))

	var sway := Node3D.new(); sway.position = Vector3(0.0, 0.25, 0.0); parent.add_child(sway)
	parent.sway_node = sway

	# Continuous connected S-curved bonsai trunk & sculptural horizontal limbs
	var p_root := Vector3(0.0, -0.04, 0.0)
	var p_bend1 := Vector3(-0.14, 0.28, 0.02)
	var p_bend2 := Vector3(0.09, 0.60, 0.0)
	var p_apex := Vector3(0.02, 0.86, 0.0)

	var p_left_tip := Vector3(-0.38, 0.56, 0.06)
	var p_right_tip := Vector3(0.42, 0.71, -0.05)
	var p_back_tip := Vector3(-0.08, 0.74, -0.20)

	_add_branch_segment(sway, p_root, p_bend1, 0.105, 0.072, bark_mat, true)
	_add_branch_segment(sway, p_bend1, p_bend2, 0.072, 0.048, bark_mat, true)
	_add_branch_segment(sway, p_bend2, p_apex, 0.048, 0.026, bark_mat, false)

	_add_branch_segment(sway, p_bend1.lerp(p_bend2, 0.22), p_left_tip, 0.044, 0.022, bark_mat, false)
	_add_branch_segment(sway, p_bend1.lerp(p_bend2, 0.78), p_right_tip, 0.038, 0.020, bark_mat, false)
	_add_branch_segment(sway, p_bend2.lerp(p_apex, 0.35), p_back_tip, 0.030, 0.017, bark_mat, false)

	# Manicured base bonsai needle cloud pads seated directly onto each branch tip
	var c_left: Vector3 = _add_canopy_pad(sway, p_left_tip, Vector3(0.28, 0.11, 0.23), 501, foliage_a, 0.16, true)
	var c_right: Vector3 = _add_canopy_pad(sway, p_right_tip, Vector3(0.29, 0.11, 0.24), 509, foliage_b, 0.16, true)
	var c_apex: Vector3 = _add_canopy_pad(sway, p_apex, Vector3(0.33, 0.13, 0.27), 521, foliage_a, 0.16, true)
	var c_back: Vector3 = _add_canopy_pad(sway, p_back_tip, Vector3(0.23, 0.10, 0.21), 523, foliage_b, 0.16, true)

	# 12 Wild Living Shoots rooted directly inside the 4 foliage pads (grow over 5m, trimmable!)
	var shoots := [
		{"pos": c_left + Vector3(-0.10, 0.02, 0.08), "rot": Vector3(0.25, 0.0, 0.58), "sc": Vector3(1.05, 1.15, 1.05)},
		{"pos": c_left + Vector3(0.02, 0.04, -0.08), "rot": Vector3(-0.30, 0.2, 0.38), "sc": Vector3(1.0, 1.12, 1.0)},
		{"pos": c_left + Vector3(-0.16, -0.01, -0.02), "rot": Vector3(0.0, 0.0, 0.72), "sc": Vector3(0.98, 1.12, 0.98)},
		{"pos": c_right + Vector3(0.10, 0.02, 0.08), "rot": Vector3(0.26, 0.1, -0.55), "sc": Vector3(1.1, 1.2, 1.08)},
		{"pos": c_right + Vector3(0.02, 0.04, -0.10), "rot": Vector3(-0.34, -0.2, -0.42), "sc": Vector3(1.0, 1.1, 1.0)},
		{"pos": c_right + Vector3(0.16, -0.01, -0.02), "rot": Vector3(0.05, 0.0, -0.72), "sc": Vector3(1.02, 1.15, 1.02)},
		{"pos": c_apex + Vector3(0.06, 0.04, 0.12), "rot": Vector3(0.40, 0.0, -0.18), "sc": Vector3(1.08, 1.2, 1.08)},
		{"pos": c_apex + Vector3(-0.10, 0.05, 0.04), "rot": Vector3(0.12, 0.4, 0.30), "sc": Vector3(1.12, 1.25, 1.12)},
		{"pos": c_apex + Vector3(0.14, 0.03, -0.10), "rot": Vector3(-0.28, -0.3, -0.34), "sc": Vector3(1.02, 1.18, 1.02)},
		{"pos": c_apex + Vector3(-0.02, 0.06, -0.04), "rot": Vector3(-0.10, 0.0, 0.08), "sc": Vector3(1.15, 1.28, 1.15)},
		{"pos": c_back + Vector3(-0.08, 0.03, -0.06), "rot": Vector3(-0.42, 0.2, 0.32), "sc": Vector3(0.98, 1.12, 0.98)},
		{"pos": c_back + Vector3(0.08, 0.02, 0.06), "rot": Vector3(0.45, 0.0, -0.22), "sc": Vector3(0.95, 1.1, 0.95)},
	]
	_attach_bonsai_shoots(parent, sway, shoots, Color(0.28, 0.58, 0.24), Color(0.44, 0.70, 0.26), 541)


static func _build_maple_bonsai(parent: ZenPropInstance) -> void:
	var moss_mat := _make_foliage_mat(Color(0.18, 0.36, 0.14), Color(0.30, 0.52, 0.20), 20.0, 0.18, 0.94)
	var bark_mat := _make_wood_mat(Color(0.34, 0.24, 0.18), Color(0.20, 0.13, 0.10), 10.5, 0.86)
	var leaf_a := _make_foliage_mat(Color(0.64, 0.14, 0.12), Color(0.92, 0.32, 0.16), 14.0, 0.34, 0.78)
	var leaf_b := _make_foliage_mat(Color(0.76, 0.22, 0.13), Color(0.98, 0.48, 0.20), 15.5, 0.38, 0.76)
	var leaf_c := _make_foliage_mat(Color(0.50, 0.10, 0.10), Color(0.78, 0.22, 0.14), 13.0, 0.28, 0.82)

	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.46, 0.12, 0.44), 77, 0.10, true), moss_mat, Vector3(0.0, -0.02, 0.0))
	var sway := Node3D.new(); sway.position = Vector3(0.0, 0.06, 0.0); parent.add_child(sway)
	parent.sway_node = sway

	# Continuous sculpted Japanese Maple skeleton (trunk + 4 connected branches reaching every canopy!)
	var p_root := Vector3(0.0, -0.05, 0.0)
	var p_mid := Vector3(-0.11, 0.44, 0.02)
	var p_upper := Vector3(0.01, 0.84, 0.0)
	var p_crown := Vector3(-0.04, 1.12, -0.03)

	var p_right := Vector3(0.34, 0.82, -0.08)
	var p_left := Vector3(-0.36, 0.92, 0.11)
	var p_front := Vector3(0.16, 0.94, 0.23)

	_add_branch_segment(sway, p_root, p_mid, 0.118, 0.078, bark_mat, true)
	_add_branch_segment(sway, p_mid, p_upper, 0.078, 0.052, bark_mat, true)
	_add_branch_segment(sway, p_upper, p_crown, 0.052, 0.028, bark_mat, false)

	_add_branch_segment(sway, p_mid.lerp(p_upper, 0.28), p_right, 0.048, 0.025, bark_mat, false)
	_add_branch_segment(sway, p_mid.lerp(p_upper, 0.62), p_left, 0.044, 0.024, bark_mat, false)
	_add_branch_segment(sway, p_mid.lerp(p_upper, 0.80), p_front, 0.036, 0.020, bark_mat, false)

	var c_mid: Vector3 = _add_canopy_pad(sway, p_upper + Vector3(0.02, 0.12, 0.02), Vector3(0.42, 0.18, 0.36), 101, leaf_a, 0.18, false)
	var c_right: Vector3 = _add_canopy_pad(sway, p_right, Vector3(0.33, 0.15, 0.28), 107, leaf_b, 0.18, false)
	var c_left: Vector3 = _add_canopy_pad(sway, p_left, Vector3(0.32, 0.15, 0.27), 113, leaf_c, 0.18, false)
	var c_crown: Vector3 = _add_canopy_pad(sway, p_crown, Vector3(0.30, 0.14, 0.26), 127, leaf_b, 0.18, false)
	var c_front: Vector3 = _add_canopy_pad(sway, p_front, Vector3(0.26, 0.13, 0.23), 131, leaf_a, 0.18, false)

	var shoots := [
		{"pos": c_right + Vector3(0.10, 0.02, -0.02), "rot": Vector3(0.12, 0.0, -0.62), "sc": Vector3(1.12, 1.22, 1.12)},
		{"pos": c_left + Vector3(-0.10, 0.02, 0.02), "rot": Vector3(0.20, 0.0, 0.62), "sc": Vector3(1.12, 1.22, 1.12)},
		{"pos": c_crown + Vector3(-0.02, 0.06, 0.0), "rot": Vector3(-0.14, 0.0, 0.14), "sc": Vector3(1.18, 1.30, 1.18)},
		{"pos": c_front + Vector3(0.04, 0.04, 0.06), "rot": Vector3(0.46, 0.0, -0.22), "sc": Vector3(1.08, 1.18, 1.08)},
		{"pos": c_mid + Vector3(-0.14, 0.05, -0.14), "rot": Vector3(-0.42, 0.0, 0.28), "sc": Vector3(1.05, 1.18, 1.05)},
		{"pos": c_mid + Vector3(0.18, 0.04, 0.0), "rot": Vector3(0.05, 0.0, -0.44), "sc": Vector3(1.08, 1.22, 1.08)},
		{"pos": c_left + Vector3(0.04, 0.06, -0.08), "rot": Vector3(-0.18, 0.0, 0.36), "sc": Vector3(1.05, 1.18, 1.05)},
		{"pos": c_crown + Vector3(0.08, 0.04, 0.10), "rot": Vector3(0.30, 0.0, -0.12), "sc": Vector3(1.08, 1.22, 1.08)},
	]
	_attach_bonsai_shoots(parent, sway, shoots, Color(0.92, 0.34, 0.16), Color(0.98, 0.54, 0.22), 149)


static func _build_cherry_blossom(parent: ZenPropInstance) -> void:
	var moss_mat := _make_foliage_mat(Color(0.20, 0.38, 0.16), Color(0.32, 0.54, 0.22), 20.0, 0.18, 0.94)
	var bark_mat := _make_wood_mat(Color(0.30, 0.21, 0.19), Color(0.17, 0.11, 0.11), 10.0, 0.84)
	var pink_a := _make_foliage_mat(Color(0.86, 0.58, 0.68), Color(1.0, 0.86, 0.91), 14.0, 0.38, 0.72)
	var pink_b := _make_foliage_mat(Color(0.92, 0.70, 0.78), Color(1.0, 0.94, 0.96), 15.5, 0.40, 0.70)
	var pink_c := _make_foliage_mat(Color(0.78, 0.44, 0.56), Color(0.96, 0.74, 0.82), 13.5, 0.34, 0.75)

	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.50, 0.12, 0.48), 53, 0.10, true), moss_mat, Vector3(0.0, -0.02, 0.0))
	var sway := Node3D.new(); sway.position = Vector3(0.0, 0.06, 0.0); parent.add_child(sway)
	parent.sway_node = sway

	# Continuous graceful Sakura trunk & spreading blossom boughs reaching every petal cloud!
	var p_root := Vector3(0.0, -0.05, 0.0)
	var p_fork := Vector3(0.08, 0.56, 0.01)
	var p_upper := Vector3(0.02, 1.08, -0.02)
	var p_crown := Vector3(-0.08, 1.32, -0.08)

	var p_left := Vector3(-0.40, 1.00, 0.14)
	var p_right := Vector3(0.44, 1.06, -0.12)
	var p_front := Vector3(0.18, 1.08, 0.28)

	_add_branch_segment(sway, p_root, p_fork, 0.128, 0.082, bark_mat, true)
	_add_branch_segment(sway, p_fork, p_upper, 0.082, 0.052, bark_mat, true)
	_add_branch_segment(sway, p_upper, p_crown, 0.052, 0.028, bark_mat, false)

	_add_branch_segment(sway, p_fork.lerp(p_upper, 0.20), p_left, 0.050, 0.026, bark_mat, false)
	_add_branch_segment(sway, p_fork.lerp(p_upper, 0.34), p_right, 0.048, 0.025, bark_mat, false)
	_add_branch_segment(sway, p_fork.lerp(p_upper, 0.65), p_front, 0.038, 0.021, bark_mat, false)

	var c_main: Vector3 = _add_canopy_pad(sway, p_upper + Vector3(0.02, 0.10, 0.02), Vector3(0.52, 0.24, 0.46), 201, pink_b, 0.20, false)
	var c_left: Vector3 = _add_canopy_pad(sway, p_left, Vector3(0.39, 0.19, 0.35), 211, pink_a, 0.20, false)
	var c_right: Vector3 = _add_canopy_pad(sway, p_right, Vector3(0.38, 0.19, 0.33), 223, pink_c, 0.20, false)
	var c_crown: Vector3 = _add_canopy_pad(sway, p_crown, Vector3(0.36, 0.17, 0.32), 229, pink_a, 0.20, false)
	var c_front: Vector3 = _add_canopy_pad(sway, p_front, Vector3(0.32, 0.16, 0.28), 239, pink_b, 0.20, false)

	var shoots := [
		{"pos": c_left + Vector3(-0.12, 0.03, 0.04), "rot": Vector3(0.15, 0.0, 0.66), "sc": Vector3(1.12, 1.22, 1.12)},
		{"pos": c_right + Vector3(0.12, 0.04, -0.02), "rot": Vector3(-0.15, 0.0, -0.64), "sc": Vector3(1.12, 1.22, 1.12)},
		{"pos": c_crown + Vector3(-0.02, 0.07, 0.0), "rot": Vector3(-0.12, 0.0, 0.14), "sc": Vector3(1.20, 1.28, 1.20)},
		{"pos": c_front + Vector3(0.06, 0.04, 0.08), "rot": Vector3(0.50, 0.0, -0.22), "sc": Vector3(1.08, 1.18, 1.08)},
		{"pos": c_main + Vector3(-0.18, 0.06, -0.14), "rot": Vector3(-0.40, 0.0, 0.36), "sc": Vector3(1.08, 1.18, 1.08)},
		{"pos": c_main + Vector3(0.18, 0.06, 0.06), "rot": Vector3(0.18, 0.0, -0.34), "sc": Vector3(1.12, 1.22, 1.12)},
	]
	_attach_bonsai_shoots(parent, sway, shoots, Color(0.98, 0.78, 0.85), Color(1.0, 0.90, 0.94), 251)


static func _build_black_pine(parent: ZenPropInstance) -> void:
	var moss_mat := _make_foliage_mat(Color(0.16, 0.34, 0.14), Color(0.28, 0.50, 0.20), 20.0, 0.18, 0.94)
	var bark_mat := _make_wood_mat(Color(0.36, 0.26, 0.19), Color(0.20, 0.14, 0.10), 11.0, 0.88)
	var pine_a := _make_foliage_mat(Color(0.10, 0.28, 0.15), Color(0.24, 0.46, 0.22), 16.5, 0.24, 0.84)
	var pine_b := _make_foliage_mat(Color(0.14, 0.36, 0.18), Color(0.28, 0.54, 0.26), 18.0, 0.26, 0.82)

	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.48, 0.12, 0.44), 61, 0.12, true), moss_mat, Vector3(0.0, -0.02, 0.0))
	var sway := Node3D.new(); sway.position = Vector3(0.0, 0.06, 0.0); parent.add_child(sway)
	parent.sway_node = sway

	# Continuous windswept Kuromatsu Niwaki pine trunk + left/right/crown limbs connecting every needle pad!
	var p_root := Vector3(0.0, -0.05, 0.0)
	var p_elbow := Vector3(-0.16, 0.40, 0.02)
	var p_mid := Vector3(0.12, 0.82, 0.02)
	var p_apex := Vector3(0.22, 1.16, -0.06)

	var p_left_pad := Vector3(-0.30, 0.74, 0.11)
	var p_right_limb := Vector3(0.56, 0.80, -0.06)
	var p_mid_pad := Vector3(0.08, 1.00, 0.02)

	_add_branch_segment(sway, p_root, p_elbow, 0.126, 0.084, bark_mat, true)
	_add_branch_segment(sway, p_elbow, p_mid, 0.084, 0.056, bark_mat, true)
	_add_branch_segment(sway, p_mid, p_apex, 0.056, 0.028, bark_mat, false)

	_add_branch_segment(sway, p_elbow.lerp(p_mid, 0.32), p_left_pad, 0.048, 0.025, bark_mat, false)
	_add_branch_segment(sway, p_elbow.lerp(p_mid, 0.74), p_right_limb, 0.050, 0.026, bark_mat, false)
	_add_branch_segment(sway, p_mid, p_mid_pad, 0.044, 0.026, bark_mat, false)

	var c_left: Vector3 = _add_canopy_pad(sway, p_left_pad, Vector3(0.35, 0.12, 0.28), 307, pine_a, 0.15, true)
	var c_mid: Vector3 = _add_canopy_pad(sway, p_mid_pad, Vector3(0.42, 0.13, 0.34), 311, pine_b, 0.15, true)
	var c_right: Vector3 = _add_canopy_pad(sway, p_right_limb, Vector3(0.39, 0.11, 0.30), 317, pine_a, 0.15, true)
	var c_apex: Vector3 = _add_canopy_pad(sway, p_apex, Vector3(0.30, 0.10, 0.25), 331, pine_b, 0.15, true)

	var shoots := [
		{"pos": c_left + Vector3(-0.12, 0.03, 0.04), "rot": Vector3(0.20, 0.0, 0.55), "sc": Vector3(1.12, 1.18, 1.12)},
		{"pos": c_right + Vector3(0.14, 0.02, 0.0), "rot": Vector3(0.0, 0.0, -0.70), "sc": Vector3(1.12, 1.18, 1.12)},
		{"pos": c_apex + Vector3(0.0, 0.05, 0.0), "rot": Vector3(-0.14, 0.0, -0.16), "sc": Vector3(1.18, 1.30, 1.18)},
		{"pos": c_mid + Vector3(-0.06, 0.04, 0.16), "rot": Vector3(0.45, 0.0, 0.20), "sc": Vector3(1.08, 1.18, 1.08)},
		{"pos": c_right + Vector3(-0.12, 0.04, 0.14), "rot": Vector3(0.34, 0.0, -0.44), "sc": Vector3(1.04, 1.14, 1.04)},
		{"pos": c_mid + Vector3(-0.14, 0.04, -0.16), "rot": Vector3(-0.42, 0.0, 0.28), "sc": Vector3(1.08, 1.18, 1.08)},
	]
	_attach_bonsai_shoots(parent, sway, shoots, Color(0.26, 0.54, 0.24), Color(0.40, 0.66, 0.26), 349)


static func _build_bamboo_grove(parent: ZenPropInstance) -> void:
	var moss_mat := _make_foliage_mat(Color(0.18, 0.36, 0.14), Color(0.30, 0.52, 0.20), 20.0, 0.18, 0.94)
	var culm_a := _make_wood_mat(Color(0.50, 0.64, 0.28), Color(0.34, 0.48, 0.18), 11.0, 0.48)
	var culm_b := _make_wood_mat(Color(0.40, 0.54, 0.22), Color(0.26, 0.39, 0.15), 11.5, 0.52)
	var node_ring := _make_std_mat(Color(0.66, 0.70, 0.40), 0.56)
	var leaf_mat := _make_foliage_mat(Color(0.18, 0.42, 0.16), Color(0.36, 0.62, 0.24), 17.0, 0.30, 0.76)

	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.46, 0.10, 0.42), 89, 0.10, true), moss_mat, Vector3(0.0, -0.02, 0.0))
	var sway := Node3D.new(); sway.position = Vector3(0.0, 0.04, 0.0); parent.add_child(sway)
	parent.sway_node = sway

	var stalks := [
		{"pos": Vector3(-0.14, 0.0, -0.08), "h": 1.65, "r": 0.036, "tilt": Vector3(0.03, 0.0, 0.06), "mat": culm_a},
		{"pos": Vector3(0.12, 0.0, -0.10), "h": 1.42, "r": 0.032, "tilt": Vector3(-0.04, 0.0, -0.07), "mat": culm_b},
		{"pos": Vector3(0.0, 0.0, 0.14), "h": 1.80, "r": 0.040, "tilt": Vector3(0.05, 0.0, -0.03), "mat": culm_a},
		{"pos": Vector3(-0.22, 0.0, 0.12), "h": 1.18, "r": 0.028, "tilt": Vector3(-0.03, 0.0, 0.10), "mat": culm_b},
		{"pos": Vector3(0.22, 0.0, 0.08), "h": 1.32, "r": 0.030, "tilt": Vector3(0.06, 0.0, -0.09), "mat": culm_a},
	]
	for idx_s in range(stalks.size()):
		var sk: Dictionary = stalks[idx_s]
		var h: float = float(sk["h"])
		var r: float = float(sk["r"])
		# Local tilted pivot keeps culm, joint rings, and top foliage crown 100% concentrically aligned!
		var stalk_root := Node3D.new()
		stalk_root.position = sk["pos"]
		stalk_root.rotation = sk["tilt"]
		sway.add_child(stalk_root)

		var cyl := CylinderMesh.new(); cyl.top_radius = r * 0.82; cyl.bottom_radius = r; cyl.height = h
		_add_mesh(stalk_root, cyl, sk["mat"], Vector3(0.0, h * 0.5, 0.0))

		var ring_m := TorusMesh.new()
		ring_m.inner_radius = r * 0.78
		ring_m.outer_radius = r * 1.16
		ring_m.rings = 10
		ring_m.ring_segments = 6
		for jy in [0.34, 0.70, 1.06, 1.42]:
			if jy < h - 0.16:
				var jr := _add_mesh(stalk_root, ring_m, node_ring, Vector3(0.0, jy, 0.0))
				jr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		# Feathery bamboo foliage crown seated cleanly on top of the tilted culm tip
		_add_canopy_pad(stalk_root, Vector3(0.0, h - 0.03, 0.0), Vector3(0.26, 0.13, 0.24), 400 + idx_s * 17, leaf_mat, 0.22, false)


static func _build_fern_cluster(parent: ZenPropInstance) -> void:
	var stone_mat := _make_stone_mat(Color(0.32, 0.34, 0.34), Color(0.18, 0.20, 0.20), 0.60, 0.85)
	var fern_a := _make_foliage_mat(Color(0.16, 0.42, 0.17), Color(0.30, 0.60, 0.24), 18.0, 0.28, 0.78)
	var fern_b := _make_foliage_mat(Color(0.24, 0.50, 0.20), Color(0.40, 0.68, 0.28), 20.0, 0.30, 0.76)

	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.26, 0.12, 0.24), 73, 0.18, true), stone_mat, Vector3(0.0, -0.01, 0.0))
	var sway := Node3D.new(); sway.position = Vector3(0.0, 0.05, 0.0); parent.add_child(sway)
	parent.sway_node = sway

	var frond := BoxMesh.new(); frond.size = Vector3(0.11, 0.016, 0.44)
	for k in range(10):
		var a: float = float(k) * TAU / 10.0
		var tilt: float = -0.34 - float(k % 2) * 0.22
		var mat_f: Material = fern_a if (k % 2) == 0 else fern_b
		var pivot := Node3D.new()
		pivot.rotation.y = a
		sway.add_child(pivot)
		_add_mesh(pivot, frond, mat_f, Vector3(0.0, 0.14 + float(k % 2) * 0.06, 0.20), Vector3(tilt, 0.0, 0.0))


static func _build_azalea_bush(parent: ZenPropInstance, seed_val: int) -> void:
	var foliage := _make_foliage_mat(Color(0.14, 0.35, 0.15), Color(0.28, 0.52, 0.22), 18.0, 0.24, 0.86)
	var bloom_a := _make_foliage_mat(Color(0.86, 0.30, 0.44), Color(1.0, 0.56, 0.66), 14.0, 0.36, 0.64)
	var bloom_b := _make_foliage_mat(Color(0.92, 0.52, 0.62), Color(1.0, 0.78, 0.84), 14.0, 0.36, 0.62)

	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.50, 0.30, 0.44), seed_val, 0.12, true), foliage, Vector3(0.0, 0.0, 0.0))
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.32, 0.22, 0.30), seed_val + 17, 0.12, true), foliage, Vector3(0.24, -0.02, 0.14))

	# Scattered coral-pink azalea flower clusters across top dome
	var fl := SphereMesh.new(); fl.radius = 0.052; fl.height = 0.08
	var spots := [
		Vector3(-0.22, 0.36, 0.12), Vector3(0.04, 0.44, -0.08), Vector3(0.24, 0.35, -0.14),
		Vector3(-0.08, 0.41, 0.22), Vector3(0.32, 0.26, 0.18), Vector3(-0.28, 0.28, -0.16),
		Vector3(0.14, 0.40, 0.16), Vector3(-0.14, 0.39, -0.20),
	]
	for i in range(spots.size()):
		_add_mesh(parent, fl, bloom_a if (i % 2) == 0 else bloom_b, spots[i])
	var shoots := [
		{"pos": Vector3(-0.34, 0.32, 0.18), "rot": Vector3(0.25, 0.0, 0.58), "sc": Vector3(1.0, 1.1, 1.0)},
		{"pos": Vector3(0.38, 0.28, 0.12), "rot": Vector3(0.15, 0.0, -0.62), "sc": Vector3(1.0, 1.1, 1.0)},
		{"pos": Vector3(0.0, 0.44, 0.0), "rot": Vector3(0.0, 0.0, 0.10), "sc": Vector3(1.05, 1.15, 1.05)},
		{"pos": Vector3(-0.18, 0.38, -0.26), "rot": Vector3(-0.48, 0.0, 0.32), "sc": Vector3(0.95, 1.1, 0.95)},
		{"pos": Vector3(0.24, 0.36, -0.22), "rot": Vector3(-0.42, 0.0, -0.35), "sc": Vector3(0.95, 1.1, 0.95)},
		{"pos": Vector3(0.08, 0.36, 0.30), "rot": Vector3(0.52, 0.0, -0.10), "sc": Vector3(1.0, 1.1, 1.0)},
	]
	_attach_bonsai_shoots(parent, parent, shoots, Color(0.24, 0.52, 0.22), Color(0.96, 0.46, 0.58), seed_val + 61)


# =============================================================================
# MOSS FEATURES (ALL GROW LUSH WILD OVERGROWTH OVER 5 MINUTES — TRIMMABLE!)
# =============================================================================
static func _build_moss_mound(parent: ZenPropInstance, seed_val: int) -> void:
	var moss_mat := _make_foliage_mat(Color(0.18, 0.38, 0.15), Color(0.34, 0.58, 0.22), 20.0, 0.20, 0.94)
	var pebble_mat := _make_stone_mat(Color(0.76, 0.74, 0.70), Color(0.55, 0.53, 0.50), 0.05, 0.70)
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.68, 0.24, 0.54), seed_val, 0.14, true), moss_mat, Vector3(0.0, -0.02, 0.0))
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.14, 0.08, 0.11), seed_val + 9, 0.08, true), pebble_mat, Vector3(-0.22, 0.16, 0.10))
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.11, 0.06, 0.09), seed_val + 17, 0.08, true), pebble_mat, Vector3(0.26, 0.12, -0.14))
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.09, 0.05, 0.08), seed_val + 23, 0.08, true), pebble_mat, Vector3(0.08, 0.21, 0.06))
	_attach_moss_overgrowth(parent, 0.66, 0.52, 0.08, 10, seed_val + 31)


static func _build_moss_carpet(parent: ZenPropInstance, seed_val: int) -> void:
	var moss_deep := _make_foliage_mat(Color(0.15, 0.34, 0.13), Color(0.28, 0.50, 0.19), 18.0, 0.18, 0.95)
	var moss_bright := _make_foliage_mat(Color(0.24, 0.46, 0.17), Color(0.42, 0.66, 0.24), 21.0, 0.22, 0.94)
	var moss_mid := _make_foliage_mat(Color(0.19, 0.40, 0.15), Color(0.35, 0.58, 0.21), 19.5, 0.20, 0.95)
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.92, 0.085, 0.72), seed_val, 0.14, true), moss_deep, Vector3(0.0, -0.02, 0.0))
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.56, 0.095, 0.46), seed_val + 11, 0.15, true), moss_bright, Vector3(-0.26, -0.01, -0.14))
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.52, 0.090, 0.44), seed_val + 29, 0.15, true), moss_mid, Vector3(0.30, -0.01, 0.16))
	_attach_moss_overgrowth(parent, 0.92, 0.72, 0.04, 12, seed_val + 47)


static func _build_moss_stepping_stones(parent: ZenPropInstance, seed_val: int) -> void:
	var moss_mat := _make_foliage_mat(Color(0.18, 0.38, 0.14), Color(0.34, 0.58, 0.21), 20.0, 0.20, 0.94)
	var slab_mat := _make_stone_mat(Color(0.46, 0.46, 0.45), Color(0.28, 0.28, 0.29), 0.22, 0.76)

	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.92, 0.08, 0.44), seed_val, 0.14, true), moss_mat, Vector3(0.0, -0.02, 0.0))
	var positions := [Vector3(-0.56, 0.04, 0.06), Vector3(0.02, 0.05, -0.08), Vector3(0.58, 0.04, 0.08)]
	for i in range(positions.size()):
		var cyl := CylinderMesh.new(); cyl.top_radius = 0.22; cyl.bottom_radius = 0.25; cyl.height = 0.08; cyl.radial_segments = 10
		_add_mesh(parent, cyl, slab_mat, positions[i], Vector3(0.0, float(i) * 0.7, 0.0), Vector3(1.15, 1.0, 0.86))
	_attach_moss_overgrowth(parent, 0.86, 0.40, 0.04, 9, seed_val + 59)


static func _build_moss_lantern_rock(parent: ZenPropInstance, seed_val: int) -> void:
	var rock_mat := _make_stone_mat(Color(0.34, 0.35, 0.36), Color(0.18, 0.19, 0.21), 0.72, 0.88)
	var moss_bright := _make_foliage_mat(Color(0.24, 0.46, 0.17), Color(0.42, 0.66, 0.24), 21.0, 0.22, 0.94)
	var moss_deep := _make_foliage_mat(Color(0.16, 0.36, 0.13), Color(0.30, 0.52, 0.20), 19.0, 0.18, 0.95)
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.60, 0.32, 0.50), seed_val, 0.20, true), rock_mat, Vector3(0.0, 0.0, 0.0))
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.46, 0.11, 0.38), seed_val + 7, 0.16, true), moss_bright, Vector3(-0.04, 0.33, 0.02))
	_add_mesh(parent, _build_organic_rock_mesh(Vector3(0.26, 0.14, 0.22), seed_val + 19, 0.16, true), moss_deep, Vector3(0.28, 0.14, 0.18))
	_attach_moss_overgrowth(parent, 0.54, 0.44, 0.16, 9, seed_val + 73)


# =============================================================================
# FIRE FEATURES (LIVE 3D FLICKERING FLAMES, EMBERS, SMOKE & WATER EXTINGUISHING!)
# =============================================================================
static func _build_fire_brazier(parent: ZenPropInstance, is_ghost: bool) -> void:
	var iron := _make_std_mat(Color(0.16, 0.16, 0.18), 0.48, 0.72)
	var char_wood := _make_std_mat(Color(0.14, 0.11, 0.10), 0.92)
	var coals := _make_std_mat(Color(0.32, 0.08, 0.03), 0.82, 0.0, Color(1.0, 0.34, 0.05), 2.4)

	# 3 curved wrought-iron tripod legs + ring base
	var ring := TorusMesh.new(); ring.inner_radius = 0.26; ring.outer_radius = 0.31; ring.rings = 18; ring.ring_segments = 8
	_add_mesh(parent, ring, iron, Vector3(0.0, 0.04, 0.0))
	var leg := CylinderMesh.new(); leg.top_radius = 0.025; leg.bottom_radius = 0.030; leg.height = 0.62
	for k in range(3):
		var a: float = float(k) * TAU / 3.0
		_add_mesh(parent, leg, iron, Vector3(cos(a) * 0.22, 0.30, sin(a) * 0.22), Vector3(sin(a) * 0.16, 0.0, -cos(a) * 0.16))

	# Iron basket bowl + vertical cage ribs
	var dish := CylinderMesh.new(); dish.top_radius = 0.30; dish.bottom_radius = 0.18; dish.height = 0.16; dish.radial_segments = 14
	_add_mesh(parent, dish, iron, Vector3(0.0, 0.56, 0.0))
	var top_ring := TorusMesh.new(); top_ring.inner_radius = 0.28; top_ring.outer_radius = 0.32; top_ring.rings = 18; top_ring.ring_segments = 8
	_add_mesh(parent, top_ring, iron, Vector3(0.0, 0.78, 0.0))
	var rib := CylinderMesh.new(); rib.top_radius = 0.012; rib.bottom_radius = 0.012; rib.height = 0.24
	for r_k in range(8):
		var ra: float = float(r_k) * TAU / 8.0
		_add_mesh(parent, rib, iron, Vector3(cos(ra) * 0.29, 0.67, sin(ra) * 0.29))

	# Glowing ember coal mound + stacked firewood billets
	var coal_m := SphereMesh.new(); coal_m.radius = 0.22; coal_m.height = 0.14
	parent.fire_ember_bed = _add_mesh(parent, coal_m, coals, Vector3(0.0, 0.63, 0.0))
	var log_m := CylinderMesh.new(); log_m.top_radius = 0.036; log_m.bottom_radius = 0.040; log_m.height = 0.36
	for l_i in range(3):
		var la: float = float(l_i) * TAU / 3.0 + 0.3
		_add_mesh(parent, log_m, char_wood, Vector3(cos(la) * 0.08, 0.70, sin(la) * 0.08), Vector3(0.55, la, 0.2))

	_attach_flame_plume(parent, Vector3(0.0, 0.68, 0.0), 0.52, 0.74, 1.15, is_ghost)


static func _build_stone_firepit(parent: ZenPropInstance, seed_val: int, is_ghost: bool) -> void:
	var stone_mat := _make_stone_mat(Color(0.32, 0.32, 0.34), Color(0.16, 0.16, 0.18), 0.22, 0.88)
	var char_wood := _make_std_mat(Color(0.16, 0.12, 0.10), 0.92)
	var coals := _make_std_mat(Color(0.36, 0.09, 0.03), 0.80, 0.0, Color(1.0, 0.36, 0.06), 2.8)

	# Circular ring of 10 river boulders
	for k in range(10):
		var a: float = float(k) * TAU / 10.0
		var px: float = cos(a) * 0.56
		var pz: float = sin(a) * 0.52
		var ext := Vector3(0.20 + float(k % 2) * 0.04, 0.13 + float((k + 1) % 3) * 0.03, 0.18)
		_add_mesh(parent, _build_organic_rock_mesh(ext, seed_val + k * 11, 0.18, true), stone_mat, Vector3(px, 0.0, pz), Vector3(0.0, a, 0.0))

	# Glowing central hearth coals & teepee logs
	var coal_m := CylinderMesh.new(); coal_m.top_radius = 0.42; coal_m.bottom_radius = 0.46; coal_m.height = 0.10; coal_m.radial_segments = 16
	parent.fire_ember_bed = _add_mesh(parent, coal_m, coals, Vector3(0.0, 0.06, 0.0))
	var log_m := CylinderMesh.new(); log_m.top_radius = 0.044; log_m.bottom_radius = 0.050; log_m.height = 0.52
	for l_i in range(4):
		var la: float = float(l_i) * PI * 0.5 + 0.35
		_add_mesh(parent, log_m, char_wood, Vector3(cos(la) * 0.12, 0.18, sin(la) * 0.12), Vector3(0.68, la, 0.0))

	_attach_flame_plume(parent, Vector3(0.0, 0.16, 0.0), 0.68, 0.92, 1.40, is_ghost)


static func _build_bamboo_torch(parent: ZenPropInstance, is_ghost: bool) -> void:
	var bam := _make_wood_mat(Color(0.48, 0.52, 0.28), Color(0.32, 0.36, 0.17), 11.0, 0.56)
	var iron := _make_std_mat(Color(0.18, 0.18, 0.20), 0.46, 0.68)
	var coals := _make_std_mat(Color(0.30, 0.08, 0.03), 0.82, 0.0, Color(1.0, 0.38, 0.06), 2.2)

	var post := CylinderMesh.new(); post.top_radius = 0.036; post.bottom_radius = 0.048; post.height = 1.28
	_add_mesh(parent, post, bam, Vector3(0.0, 0.64, 0.0))
	var cup := CylinderMesh.new(); cup.top_radius = 0.13; cup.bottom_radius = 0.05; cup.height = 0.22; cup.radial_segments = 12
	_add_mesh(parent, cup, iron, Vector3(0.0, 1.32, 0.0))
	var band := TorusMesh.new(); band.inner_radius = 0.115; band.outer_radius = 0.145; band.rings = 14; band.ring_segments = 8
	_add_mesh(parent, band, iron, Vector3(0.0, 1.42, 0.0))

	var ember := SphereMesh.new(); ember.radius = 0.09; ember.height = 0.09
	parent.fire_ember_bed = _add_mesh(parent, ember, coals, Vector3(0.0, 1.42, 0.0))

	_attach_flame_plume(parent, Vector3(0.0, 1.43, 0.0), 0.34, 0.56, 0.90, is_ghost)


static func _build_fire_bowl(parent: ZenPropInstance, is_ghost: bool) -> void:
	var stone_mat := _make_stone_mat(Color(0.38, 0.37, 0.36), Color(0.20, 0.20, 0.21), 0.20, 0.80)
	var brass := _make_std_mat(Color(0.84, 0.68, 0.34), 0.34, 0.68)
	var coals := _make_std_mat(Color(0.34, 0.09, 0.04), 0.80, 0.0, Color(1.0, 0.38, 0.08), 2.2)

	var bowl := CylinderMesh.new(); bowl.top_radius = 0.38; bowl.bottom_radius = 0.24; bowl.height = 0.24; bowl.radial_segments = 18
	_add_mesh(parent, bowl, stone_mat, Vector3(0.0, 0.12, 0.0))
	var rim := TorusMesh.new(); rim.inner_radius = 0.34; rim.outer_radius = 0.40; rim.rings = 20; rim.ring_segments = 8
	_add_mesh(parent, rim, brass, Vector3(0.0, 0.24, 0.0))
	var coal_m := CylinderMesh.new(); coal_m.top_radius = 0.30; coal_m.bottom_radius = 0.30; coal_m.height = 0.05; coal_m.radial_segments = 16
	parent.fire_ember_bed = _add_mesh(parent, coal_m, coals, Vector3(0.0, 0.22, 0.0))

	_attach_flame_plume(parent, Vector3(0.0, 0.24, 0.0), 0.40, 0.52, 0.85, is_ghost)


# =============================================================================
# ARCHITECTURAL ACCENTS
# =============================================================================
static func _build_lantern(parent: ZenPropInstance, is_ghost: bool) -> void:
	var stone_mat: Material = _make_stone_mat(Color(0.56, 0.54, 0.50), Color(0.36, 0.35, 0.33), 0.34, 0.88)
	var base := CylinderMesh.new(); base.top_radius = 0.28; base.bottom_radius = 0.36; base.height = 0.16; base.radial_segments = 6
	_add_mesh(parent, base, stone_mat, Vector3(0.0, 0.08, 0.0))
	var shaft := CylinderMesh.new(); shaft.top_radius = 0.12; shaft.bottom_radius = 0.15; shaft.height = 0.52; shaft.radial_segments = 8
	_add_mesh(parent, shaft, stone_mat, Vector3(0.0, 0.40, 0.0))
	var plat := CylinderMesh.new(); plat.top_radius = 0.30; plat.bottom_radius = 0.20; plat.height = 0.12; plat.radial_segments = 6
	_add_mesh(parent, plat, stone_mat, Vector3(0.0, 0.70, 0.0))

	var pillar := CylinderMesh.new(); pillar.top_radius = 0.026; pillar.bottom_radius = 0.026; pillar.height = 0.26; pillar.radial_segments = 6
	for k in range(4):
		var a: float = float(k) * PI * 0.5 + PI * 0.25
		_add_mesh(parent, pillar, stone_mat, Vector3(cos(a) * 0.18, 0.88, sin(a) * 0.18))

	# Real live animated flickering candle flame inside the stone lantern fire-chamber!
	_attach_flame_plume(parent, Vector3(0.0, 0.77, 0.0), 0.16, 0.24, 0.58, is_ghost)

	var roof := CylinderMesh.new(); roof.top_radius = 0.10; roof.bottom_radius = 0.46; roof.height = 0.22; roof.radial_segments = 6
	_add_mesh(parent, roof, stone_mat, Vector3(0.0, 1.10, 0.0))
	var finial := SphereMesh.new(); finial.radius = 0.075; finial.height = 0.16
	_add_mesh(parent, finial, stone_mat, Vector3(0.0, 1.25, 0.0))


static func _build_arch_bridge(parent: ZenPropInstance) -> void:
	var wood_mat := _make_wood_mat(Color(0.54, 0.37, 0.22), Color(0.34, 0.22, 0.13), 8.0, 0.66)
	var vermilion := _make_wood_mat(Color(0.80, 0.20, 0.14), Color(0.62, 0.13, 0.10), 7.5, 0.48)
	var brass_mat := _make_std_mat(Color(0.86, 0.70, 0.34), 0.30, 0.76)

	var plank := BoxMesh.new(); plank.size = Vector3(0.14, 0.045, 0.68)
	var count: int = 11
	for i in range(count):
		var u: float = float(i) / float(count - 1) - 0.5
		var px: float = u * 1.56
		var py: float = 0.06 + cos(u * PI) * 0.26
		var slope_rot: float = -sin(u * PI) * 0.42
		_add_mesh(parent, plank, wood_mat, Vector3(px, py, 0.0), Vector3(0.0, 0.0, slope_rot))

	var post_m := BoxMesh.new(); post_m.size = Vector3(0.055, 0.26, 0.055)
	var cap_m := SphereMesh.new(); cap_m.radius = 0.036; cap_m.height = 0.065
	var rail_m := BoxMesh.new(); rail_m.size = Vector3(0.36, 0.042, 0.042)
	for side_z in [-0.32, 0.32]:
		for k in range(5):
			var u2: float = float(k) / 4.0 - 0.5
			var px2: float = u2 * 1.48
			var py2: float = 0.18 + cos(u2 * PI) * 0.26
			_add_mesh(parent, post_m, vermilion, Vector3(px2, py2, side_z))
			_add_mesh(parent, cap_m, brass_mat, Vector3(px2, py2 + 0.14, side_z))
		for r_i in range(4):
			var u_mid: float = (float(r_i) + 0.5) / 4.0 - 0.5
			var rx_p: float = u_mid * 1.48
			var ry_p: float = 0.29 + cos(u_mid * PI) * 0.26
			var r_rot: float = -sin(u_mid * PI) * 0.40
			_add_mesh(parent, rail_m, vermilion, Vector3(rx_p, ry_p, side_z), Vector3(0.0, 0.0, r_rot))


static func _build_torii_mini(parent: ZenPropInstance) -> void:
	var vermilion := _make_wood_mat(Color(0.82, 0.19, 0.14), Color(0.64, 0.12, 0.09), 7.5, 0.46)
	var dark_cap := _make_std_mat(Color(0.13, 0.13, 0.15), 0.52, 0.12)
	var stone_base := _make_stone_mat(Color(0.32, 0.32, 0.34), Color(0.18, 0.18, 0.20), 0.18, 0.84)

	var base := CylinderMesh.new(); base.top_radius = 0.095; base.bottom_radius = 0.115; base.height = 0.16
	var col := CylinderMesh.new(); col.top_radius = 0.065; col.bottom_radius = 0.075; col.height = 1.28
	for side_x in [-0.46, 0.46]:
		_add_mesh(parent, base, stone_base, Vector3(side_x, 0.08, 0.0))
		_add_mesh(parent, col, vermilion, Vector3(side_x, 0.72, 0.0))

	# Lower tie beam (Nuki) & center tablet
	var nuki := BoxMesh.new(); nuki.size = Vector3(1.26, 0.09, 0.07)
	_add_mesh(parent, nuki, vermilion, Vector3(0.0, 1.12, 0.0))
	var tablet := BoxMesh.new(); tablet.size = Vector3(0.16, 0.22, 0.08)
	_add_mesh(parent, tablet, dark_cap, Vector3(0.0, 1.24, 0.0))

	# Upper lintel (Kasagi) with upturned dark roof cap
	var lintel := BoxMesh.new(); lintel.size = Vector3(1.48, 0.10, 0.13)
	_add_mesh(parent, lintel, vermilion, Vector3(0.0, 1.36, 0.0))
	var cap := BoxMesh.new(); cap.size = Vector3(1.56, 0.07, 0.16)
	_add_mesh(parent, cap, dark_cap, Vector3(0.0, 1.44, 0.0))


static func _apply_ghost_material(node: Node) -> void:
	var ghost_mat := StandardMaterial3D.new()
	ghost_mat.albedo_color = Color(0.95, 0.85, 0.54, 0.52)
	ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_mat.emission_enabled = true
	ghost_mat.emission = Color(0.92, 0.78, 0.42)
	ghost_mat.emission_energy_multiplier = 0.45
	_recolor_recursive(node, ghost_mat)


static func _recolor_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch in node.get_children():
		_recolor_recursive(ch, mat)
