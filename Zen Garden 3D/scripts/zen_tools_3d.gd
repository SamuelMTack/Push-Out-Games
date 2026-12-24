class_name ZenTools3D
extends Node3D
## Interactive 3D Held Tool Rig (Bamboo Rake, Wooden Shovel with live sand mound,
## Hinoki Smoothing Stick, Bamboo Water Ladle & Black-Steel Bonsai Shears)
## driven by exact analytical critically-damped 2nd-order springs, curve banking,
## smooth entrance/switch choreography, ground-projection reticle & 3D particle pools.

enum ToolType { RAKE = 0, SHOVEL = 1, SMOOTHER = 2, PLACE = 3, HAND = 4, WATER = 5, SHEARS = 6, OUTLINE = 7 }

var active_tool: int = ToolType.RAKE
var rake_tines: int = 5
var rake_width: float = 0.82
var smoother_width: float = 1.15
var shovel_fill: float = 0.0  # 0.0 .. 1.0 physical sand carried in scoop

var _tool_pivot: Node3D       # World-space cursor position + yaw
var _anim_rig: Node3D         # Expressive local articulation (lift, pitch, roll, scoop/snip offsets, scale)
var _rake_root: Node3D
var _shovel_root: Node3D
var _shovel_sand_pile: MeshInstance3D
var _smoother_root: Node3D
var _smoother_bar_mi: MeshInstance3D
var _ladle_root: Node3D
var _ladle_water_mi: MeshInstance3D
var _shears_root: Node3D
var _shear_blade_l: Node3D
var _shear_blade_r: Node3D
var _shear_snip_t: float = 0.0
var _shear_snip_dur: float = 0.28

# Subtle ground-projection reticle ring floating softly over the sand
var _ground_ring: MeshInstance3D
var _ground_ring_mat: StandardMaterial3D
var _ring_radius_cur: float = 0.42

# Exact critically-damped 2nd-order spring kinematics
var _target_pos := Vector3.ZERO
var _pos_cur := Vector3.ZERO
var _pos_vel := Vector3.ZERO
var _has_seeded_pos: bool = false

var _smooth_dir := Vector2(0.0, 1.0)
var _target_yaw: float = 0.0
var _cur_yaw: float = 0.0
var _yaw_vel: float = 0.0

var _lift_cur: float = 0.24
var _lift_vel: float = 0.0
var _pitch_cur: float = 0.0
var _pitch_vel: float = 0.0
var _roll_cur: float = 0.0
var _roll_vel: float = 0.0

# Smooth entrance/exit fade & tool-switch flourish
var _engaged: bool = false
var _pouring: bool = false
var _hover_valid: bool = false
var _vis_blend: float = 0.0
var _switch_pop_t: float = 0.0
var _anim_t: float = 0.0
var _work_phase: float = 0.0

# Pooled 3D granular flying sand grains (lightweight MultiMeshInstance3D!)
const MAX_GRAINS := 160
var _grain_mm: MultiMesh
var _grain_mmi: MultiMeshInstance3D
var _grain_pos: Array[Vector3] = []
var _grain_vel: Array[Vector3] = []
var _grain_life: PackedFloat32Array = PackedFloat32Array()
var _grain_max_life: PackedFloat32Array = PackedFloat32Array()
var _grain_cursor: int = 0
var _grain_active: int = 0
var _grain_mat: StandardMaterial3D

# Dedicated 3D Water Droplet Particle Pool (for Water Ladle, Waterfalls, Fountains & Stone Splashes!)
const MAX_DROPS := 140
var _drop_mm: MultiMesh
var _drop_mmi: MultiMeshInstance3D
var _drop_pos: Array[Vector3] = []
var _drop_vel: Array[Vector3] = []
var _drop_life: PackedFloat32Array = PackedFloat32Array()
var _drop_cursor: int = 0
var _drop_active: int = 0

# Dedicated 3D Leaf & Moss Clippings Particle Pool (fluttering down when trimming!)
const MAX_CLIPS := 120
var _clip_mm: MultiMesh
var _clip_mmi: MultiMeshInstance3D
var _clip_pos: Array[Vector3] = []
var _clip_vel: Array[Vector3] = []
var _clip_life: PackedFloat32Array = PackedFloat32Array()
var _clip_cursor: int = 0
var _clip_active: int = 0


func _ready() -> void:
	_tool_pivot = Node3D.new()
	add_child(_tool_pivot)

	_anim_rig = Node3D.new()
	_tool_pivot.add_child(_anim_rig)

	_rake_root = Node3D.new()
	_anim_rig.add_child(_rake_root)
	rebuild_rake_mesh(rake_tines, rake_width)

	_shovel_root = Node3D.new()
	_anim_rig.add_child(_shovel_root)
	_build_shovel_mesh()

	_smoother_root = Node3D.new()
	_anim_rig.add_child(_smoother_root)
	_build_smoother_mesh()

	_ladle_root = Node3D.new()
	_anim_rig.add_child(_ladle_root)
	_build_ladle_mesh()

	_shears_root = Node3D.new()
	_anim_rig.add_child(_shears_root)
	_build_shears_mesh()

	_build_ground_reticle()
	_build_grain_pool()
	_build_drop_pool()
	_build_clip_pool()
	set_tool(ToolType.RAKE)


func _make_wood_mat(light_col: Color, dark_col: Color, scale: float = 9.0, rough: float = 0.56) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/zen_wood.gdshader")
	m.set_shader_parameter("wood_light", light_col)
	m.set_shader_parameter("wood_dark", dark_col)
	m.set_shader_parameter("grain_scale", scale)
	m.set_shader_parameter("plank_freq", 0.0)
	m.set_shader_parameter("base_roughness", rough)
	return m


func _build_ground_reticle() -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.94
	torus.outer_radius = 1.00
	torus.rings = 32
	torus.ring_segments = 8

	_ground_ring_mat = StandardMaterial3D.new()
	_ground_ring_mat.albedo_color = Color(0.95, 0.85, 0.56, 0.34)
	_ground_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ground_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ground_ring_mat.no_depth_test = false

	_ground_ring = MeshInstance3D.new()
	_ground_ring.mesh = torus
	_ground_ring.material_override = _ground_ring_mat
	_ground_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ground_ring.visible = false
	add_child(_ground_ring)


func set_tool(t: int) -> void:
	if active_tool != t:
		_switch_pop_t = 1.0
		# Soft upward tuck so the newly drawn tool settles gracefully onto the sand
		_lift_cur += 0.20
		_lift_vel = -0.35
	active_tool = t
	_rake_root.visible = (t == ToolType.RAKE)
	_shovel_root.visible = (t == ToolType.SHOVEL)
	_smoother_root.visible = (t == ToolType.SMOOTHER)
	_ladle_root.visible = (t == ToolType.WATER)
	_shears_root.visible = (t == ToolType.SHEARS)


func set_smoother_width(width: float) -> void:
	smoother_width = clampf(width, 0.65, 1.80)
	if _smoother_bar_mi != null and _smoother_bar_mi.mesh is BoxMesh:
		(_smoother_bar_mi.mesh as BoxMesh).size = Vector3(smoother_width, 0.125, 0.048)


func set_sand_grain_color(col: Color) -> void:
	if _grain_mat != null:
		_grain_mat.albedo_color = col
	if _shovel_sand_pile != null and _shovel_sand_pile.material_override is StandardMaterial3D:
		(_shovel_sand_pile.material_override as StandardMaterial3D).albedo_color = col


func update_cursor(world_pos: Vector3, dir_xz: Vector2, engaged: bool, pouring: bool, visible_on_bed: bool) -> void:
	var was_valid: bool = _hover_valid
	_hover_valid = visible_on_bed and (
		active_tool == ToolType.RAKE
		or active_tool == ToolType.SHOVEL
		or active_tool == ToolType.SMOOTHER
		or active_tool == ToolType.WATER
		or active_tool == ToolType.SHEARS
	)
	_engaged = engaged
	_pouring = pouring
	if visible_on_bed:
		if not _has_seeded_pos or (not was_valid and _vis_blend < 0.04):
			_pos_cur = world_pos
			_pos_vel = Vector3.ZERO
			_has_seeded_pos = true
		_target_pos = world_pos
	# Low-pass filter stroke heading so sub-pixel mouse jitter never twitches tool yaw
	if dir_xz.length_squared() > 0.0025:
		var dn: Vector2 = dir_xz.normalized()
		var blend_w: float = 0.24 if engaged else 0.14
		_smooth_dir = _smooth_dir.lerp(dn, blend_w)
		if _smooth_dir.length_squared() > 0.0001:
			_smooth_dir = _smooth_dir.normalized()
			_target_yaw = atan2(-_smooth_dir.x, -_smooth_dir.y)


func rebuild_rake_mesh(tines: int, width: float) -> void:
	rake_tines = clampi(tines, 3, 7)
	rake_width = clampf(width, 0.52, 1.35)
	for ch in _rake_root.get_children():
		ch.queue_free()

	var bamboo_mat := _make_wood_mat(Color(0.82, 0.69, 0.42), Color(0.62, 0.48, 0.24), 11.0, 0.48)
	var dark_wood := _make_wood_mat(Color(0.48, 0.33, 0.19), Color(0.28, 0.18, 0.10), 9.0, 0.62)
	var copper := StandardMaterial3D.new()
	copper.albedo_color = Color(0.76, 0.48, 0.26)
	copper.roughness = 0.34
	copper.metallic = 0.78

	# Hand-beveled cedar crossbeam bar along X axis
	var beam := BoxMesh.new()
	beam.size = Vector3(rake_width + 0.11, 0.056, 0.062)
	var beam_mi := MeshInstance3D.new()
	beam_mi.mesh = beam
	beam_mi.material_override = dark_wood
	beam_mi.position = Vector3(0.0, 0.125, 0.0)
	_rake_root.add_child(beam_mi)

	# End-cap trim blocks on crossbeam
	var cap_m := BoxMesh.new()
	cap_m.size = Vector3(0.024, 0.062, 0.068)
	for end_s in [-1.0, 1.0]:
		var cap_mi := MeshInstance3D.new()
		cap_mi.mesh = cap_m
		cap_mi.material_override = copper
		cap_mi.position = Vector3(end_s * (rake_width * 0.5 + 0.052), 0.125, 0.0)
		_rake_root.add_child(cap_mi)

	# Tapered individual wooden tines pointing down into the sand
	var tine_m := CylinderMesh.new()
	tine_m.top_radius = 0.017; tine_m.bottom_radius = 0.008; tine_m.height = 0.175; tine_m.radial_segments = 10
	for i_tine in range(rake_tines):
		var u: float = (float(i_tine) / float(maxi(1, rake_tines - 1)) - 0.5) if rake_tines > 1 else 0.0
		var tm := MeshInstance3D.new()
		tm.mesh = tine_m
		tm.material_override = bamboo_mat
		tm.position = Vector3(u * rake_width, 0.036, 0.0)
		_rake_root.add_child(tm)

	# Long angled bamboo handle extending cleanly backward (+Z) and upward (+Y)
	var handle := CylinderMesh.new()
	handle.top_radius = 0.021; handle.bottom_radius = 0.026; handle.height = 1.66; handle.radial_segments = 12
	var h_mi := MeshInstance3D.new()
	h_mi.mesh = handle
	h_mi.material_override = bamboo_mat
	h_mi.position = Vector3(0.0, 0.66, 0.62)
	h_mi.rotation = Vector3(0.84, 0.0, 0.0)
	_rake_root.add_child(h_mi)

	# Authentic bamboo node rings along the handle shaft
	var node_m := TorusMesh.new()
	node_m.inner_radius = 0.020; node_m.outer_radius = 0.028; node_m.rings = 12; node_m.ring_segments = 6
	var h_dir := Vector3(0.0, cos(0.84), sin(0.84))
	for n_off in [-0.45, -0.05, 0.35, 0.72]:
		var n_mi := MeshInstance3D.new()
		n_mi.mesh = node_m
		n_mi.material_override = dark_wood
		n_mi.position = Vector3(0.0, 0.66, 0.62) + h_dir * n_off
		n_mi.rotation = Vector3(0.84, 0.0, 0.0)
		_rake_root.add_child(n_mi)

	# Copper collar wrap at handle/beam join
	var collar_m := CylinderMesh.new()
	collar_m.top_radius = 0.030; collar_m.bottom_radius = 0.030; collar_m.height = 0.07; collar_m.radial_segments = 12
	var col_mi := MeshInstance3D.new()
	col_mi.mesh = collar_m
	col_mi.material_override = copper
	col_mi.position = Vector3(0.0, 0.16, 0.06)
	col_mi.rotation = Vector3(0.84, 0.0, 0.0)
	_rake_root.add_child(col_mi)

	# Diagonal brace struts
	var strut := CylinderMesh.new()
	strut.top_radius = 0.011; strut.bottom_radius = 0.011; strut.height = 0.38; strut.radial_segments = 8
	for s_side in [-1.0, 1.0]:
		var s_mi := MeshInstance3D.new()
		s_mi.mesh = strut
		s_mi.material_override = dark_wood
		s_mi.position = Vector3(s_side * rake_width * 0.24, 0.22, 0.14)
		s_mi.rotation = Vector3(0.65, 0.0, s_side * 0.56)
		_rake_root.add_child(s_mi)


func _build_shovel_mesh() -> void:
	var cedar := _make_wood_mat(Color(0.68, 0.48, 0.30), Color(0.46, 0.30, 0.16), 9.5, 0.58)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.28, 0.29, 0.32)
	metal.roughness = 0.36
	metal.metallic = 0.72
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.84, 0.68, 0.34)
	brass.roughness = 0.32
	brass.metallic = 0.76

	# Forged iron scoop floor + chamfered front lip
	var blade := BoxMesh.new()
	blade.size = Vector3(0.36, 0.026, 0.44)
	var b_mi := MeshInstance3D.new()
	b_mi.mesh = blade
	b_mi.material_override = metal
	b_mi.position = Vector3(0.0, 0.06, -0.02)
	b_mi.rotation = Vector3(0.18, 0.0, 0.0)
	_shovel_root.add_child(b_mi)

	# Raised flared scoop side walls
	var wall := BoxMesh.new()
	wall.size = Vector3(0.022, 0.095, 0.41)
	for w_side in [-1.0, 1.0]:
		var w_mi := MeshInstance3D.new()
		w_mi.mesh = wall
		w_mi.material_override = metal
		w_mi.position = Vector3(w_side * 0.175, 0.102, 0.0)
		w_mi.rotation = Vector3(0.18, 0.0, w_side * 0.18)
		_shovel_root.add_child(w_mi)

	# Back wall of scoop + forged socket ferrule
	var back_w := BoxMesh.new()
	back_w.size = Vector3(0.35, 0.105, 0.024)
	var bw_mi := MeshInstance3D.new()
	bw_mi.mesh = back_w
	bw_mi.material_override = metal
	bw_mi.position = Vector3(0.0, 0.132, 0.19)
	_shovel_root.add_child(bw_mi)

	var ferrule := CylinderMesh.new()
	ferrule.top_radius = 0.027; ferrule.bottom_radius = 0.032; ferrule.height = 0.16; ferrule.radial_segments = 12
	var f_mi := MeshInstance3D.new()
	f_mi.mesh = ferrule
	f_mi.material_override = brass
	f_mi.position = Vector3(0.0, 0.19, 0.24)
	f_mi.rotation = Vector3(0.84, 0.0, 0.0)
	_shovel_root.add_child(f_mi)

	# Dynamic 3D sand pile inside the shovel scoop (grows smoothly as you dig!)
	var pile_m := SphereMesh.new()
	pile_m.radius = 0.165; pile_m.height = 0.21; pile_m.radial_segments = 14; pile_m.rings = 8
	var pile_mat := StandardMaterial3D.new()
	pile_mat.albedo_color = Color(0.92, 0.90, 0.85)
	pile_mat.roughness = 0.90
	_shovel_sand_pile = MeshInstance3D.new()
	_shovel_sand_pile.mesh = pile_m
	_shovel_sand_pile.material_override = pile_mat
	_shovel_sand_pile.position = Vector3(0.0, 0.125, 0.02)
	_shovel_sand_pile.scale = Vector3.ZERO
	_shovel_root.add_child(_shovel_sand_pile)

	# Cedar handle shaft + turned ergonomic T-grip
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.022; shaft.bottom_radius = 0.024; shaft.height = 1.24; shaft.radial_segments = 12
	var sh_mi := MeshInstance3D.new()
	sh_mi.mesh = shaft
	sh_mi.material_override = cedar
	sh_mi.position = Vector3(0.0, 0.56, 0.64)
	sh_mi.rotation = Vector3(0.84, 0.0, 0.0)
	_shovel_root.add_child(sh_mi)

	var tgrip := CylinderMesh.new()
	tgrip.top_radius = 0.021; tgrip.bottom_radius = 0.021; tgrip.height = 0.22; tgrip.radial_segments = 12
	var tg_mi := MeshInstance3D.new()
	tg_mi.mesh = tgrip
	tg_mi.material_override = cedar
	tg_mi.position = Vector3(0.0, 0.97, 1.10)
	tg_mi.rotation = Vector3(0.0, 0.0, PI * 0.5)
	_shovel_root.add_child(tg_mi)


func _build_smoother_mesh() -> void:
	var hinoki := _make_wood_mat(Color(0.86, 0.74, 0.52), Color(0.68, 0.54, 0.34), 10.0, 0.48)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.86, 0.70, 0.35)
	brass.roughness = 0.30
	brass.metallic = 0.76

	# Wide flat chamfered Hinoki leveling bar (Nara-shi)
	var bar := BoxMesh.new()
	bar.size = Vector3(smoother_width, 0.125, 0.048)
	_smoother_bar_mi = MeshInstance3D.new()
	_smoother_bar_mi.mesh = bar
	_smoother_bar_mi.material_override = hinoki
	_smoother_bar_mi.position = Vector3(0.0, 0.072, 0.0)
	_smoother_bar_mi.rotation = Vector3(0.18, 0.0, 0.0)
	_smoother_root.add_child(_smoother_bar_mi)

	var collar := BoxMesh.new()
	collar.size = Vector3(0.15, 0.075, 0.082)
	var c_mi := MeshInstance3D.new()
	c_mi.mesh = collar
	c_mi.material_override = brass
	c_mi.position = Vector3(0.0, 0.122, 0.03)
	_smoother_root.add_child(c_mi)

	var handle := CylinderMesh.new()
	handle.top_radius = 0.020; handle.bottom_radius = 0.024; handle.height = 1.56; handle.radial_segments = 12
	var h_mi := MeshInstance3D.new()
	h_mi.mesh = handle
	h_mi.material_override = hinoki
	h_mi.position = Vector3(0.0, 0.62, 0.58)
	h_mi.rotation = Vector3(0.85, 0.0, 0.0)
	_smoother_root.add_child(h_mi)


func _build_ladle_mesh() -> void:
	# Traditional Japanese Bamboo Water Ladle (Hishaku) with glistening water inside
	var bamboo := _make_wood_mat(Color(0.80, 0.68, 0.40), Color(0.60, 0.48, 0.25), 11.5, 0.48)
	var rim_dark := _make_wood_mat(Color(0.46, 0.34, 0.20), Color(0.28, 0.19, 0.11), 8.0, 0.60)
	var water_in := StandardMaterial3D.new()
	water_in.albedo_color = Color(0.24, 0.72, 0.82, 0.86)
	water_in.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_in.roughness = 0.06
	water_in.metallic = 0.08

	var cup := CylinderMesh.new()
	cup.top_radius = 0.145; cup.bottom_radius = 0.125; cup.height = 0.185; cup.radial_segments = 20
	var c_mi := MeshInstance3D.new()
	c_mi.mesh = cup
	c_mi.material_override = bamboo
	c_mi.position = Vector3(0.0, 0.22, 0.0)
	_ladle_root.add_child(c_mi)

	var lip := TorusMesh.new()
	lip.inner_radius = 0.125; lip.outer_radius = 0.150; lip.rings = 20; lip.ring_segments = 8
	var l_mi := MeshInstance3D.new()
	l_mi.mesh = lip
	l_mi.material_override = rim_dark
	l_mi.position = Vector3(0.0, 0.312, 0.0)
	_ladle_root.add_child(l_mi)

	var fill := CylinderMesh.new()
	fill.top_radius = 0.128; fill.bottom_radius = 0.128; fill.height = 0.018; fill.radial_segments = 18
	_ladle_water_mi = MeshInstance3D.new()
	_ladle_water_mi.mesh = fill
	_ladle_water_mi.material_override = water_in
	_ladle_water_mi.position = Vector3(0.0, 0.296, 0.0)
	_ladle_root.add_child(_ladle_water_mi)

	var handle := CylinderMesh.new()
	handle.top_radius = 0.014; handle.bottom_radius = 0.017; handle.height = 1.28; handle.radial_segments = 10
	var h_mi := MeshInstance3D.new()
	h_mi.mesh = handle
	h_mi.material_override = bamboo
	h_mi.position = Vector3(0.0, 0.44, 0.62)
	h_mi.rotation = Vector3(1.22, 0.0, 0.0)
	_ladle_root.add_child(h_mi)

	# Bamboo joint rings on ladle shaft
	var ring_m := TorusMesh.new()
	ring_m.inner_radius = 0.013; ring_m.outer_radius = 0.020; ring_m.rings = 10; ring_m.ring_segments = 6
	var ld_dir := Vector3(0.0, cos(1.22), sin(1.22))
	for l_off in [-0.25, 0.18, 0.56]:
		var rn := MeshInstance3D.new()
		rn.mesh = ring_m
		rn.material_override = rim_dark
		rn.position = Vector3(0.0, 0.44, 0.62) + ld_dir * l_off
		rn.rotation = Vector3(1.22, 0.0, 0.0)
		_ladle_root.add_child(rn)


func _build_shears_mesh() -> void:
	# Authentic Japanese Black-Steel Butterfly Bonsai Shears (Hasami) with animated scissor blades!
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.16, 0.17, 0.20)
	steel.roughness = 0.30
	steel.metallic = 0.86
	var edge := StandardMaterial3D.new()
	edge.albedo_color = Color(0.82, 0.84, 0.88)
	edge.roughness = 0.18
	edge.metallic = 0.94
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.88, 0.72, 0.36)
	brass.roughness = 0.28
	brass.metallic = 0.82

	var rivet := CylinderMesh.new()
	rivet.top_radius = 0.023; rivet.bottom_radius = 0.023; rivet.height = 0.040; rivet.radial_segments = 14
	var rv := MeshInstance3D.new()
	rv.mesh = rivet; rv.material_override = brass; rv.position = Vector3(0.0, 0.16, 0.0)
	_shears_root.add_child(rv)

	var blade_m := BoxMesh.new(); blade_m.size = Vector3(0.036, 0.014, 0.35)
	var tip_m := PrismMesh.new(); tip_m.size = Vector3(0.036, 0.095, 0.014)
	var handle_m := BoxMesh.new(); handle_m.size = Vector3(0.024, 0.016, 0.29)
	var loop_m := TorusMesh.new(); loop_m.inner_radius = 0.056; loop_m.outer_radius = 0.076; loop_m.rings = 18; loop_m.ring_segments = 8

	_shear_blade_l = Node3D.new()
	_shear_blade_l.position = Vector3(0.0, 0.166, 0.0)
	_shears_root.add_child(_shear_blade_l)
	var bl_mi := MeshInstance3D.new(); bl_mi.mesh = blade_m; bl_mi.material_override = edge; bl_mi.position = Vector3(-0.01, 0.0, -0.175)
	_shear_blade_l.add_child(bl_mi)
	var tl_mi := MeshInstance3D.new(); tl_mi.mesh = tip_m; tl_mi.material_override = edge; tl_mi.position = Vector3(-0.01, 0.0, -0.39); tl_mi.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	_shear_blade_l.add_child(tl_mi)
	var hl_mi := MeshInstance3D.new(); hl_mi.mesh = handle_m; hl_mi.material_override = steel; hl_mi.position = Vector3(-0.02, 0.0, 0.145)
	_shear_blade_l.add_child(hl_mi)
	var ll_mi := MeshInstance3D.new(); ll_mi.mesh = loop_m; ll_mi.material_override = steel; ll_mi.position = Vector3(-0.082, 0.0, 0.29)
	_shear_blade_l.add_child(ll_mi)

	_shear_blade_r = Node3D.new()
	_shear_blade_r.position = Vector3(0.0, 0.151, 0.0)
	_shears_root.add_child(_shear_blade_r)
	var br_mi := MeshInstance3D.new(); br_mi.mesh = blade_m; br_mi.material_override = edge; br_mi.position = Vector3(0.01, 0.0, -0.175)
	_shear_blade_r.add_child(br_mi)
	var tr_mi := MeshInstance3D.new(); tr_mi.mesh = tip_m; tr_mi.material_override = edge; tr_mi.position = Vector3(0.01, 0.0, -0.39); tr_mi.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	_shear_blade_r.add_child(tr_mi)
	var hr_mi := MeshInstance3D.new(); hr_mi.mesh = handle_m; hr_mi.material_override = steel; hr_mi.position = Vector3(0.02, 0.0, 0.145)
	_shear_blade_r.add_child(hr_mi)
	var lr_mi := MeshInstance3D.new(); lr_mi.mesh = loop_m; lr_mi.material_override = steel; lr_mi.position = Vector3(0.082, 0.0, 0.29)
	_shear_blade_r.add_child(lr_mi)


func trigger_shears_snip() -> void:
	_shear_snip_t = _shear_snip_dur


func _build_clip_pool() -> void:
	_clip_mm = MultiMesh.new()
	_clip_mm.transform_format = MultiMesh.TRANSFORM_3D
	_clip_mm.use_colors = true
	_clip_mm.instance_count = MAX_CLIPS
	var leaf := PrismMesh.new()
	leaf.size = Vector3(0.052, 0.064, 0.012)
	_clip_mm.mesh = leaf

	var cmat := StandardMaterial3D.new()
	cmat.vertex_color_use_as_albedo = true
	cmat.roughness = 0.78

	_clip_mmi = MultiMeshInstance3D.new()
	_clip_mmi.multimesh = _clip_mm
	_clip_mmi.material_override = cmat
	_clip_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_clip_mmi.visible = false
	add_child(_clip_mmi)

	_clip_life.resize(MAX_CLIPS)
	for i_c in range(MAX_CLIPS):
		_clip_pos.append(Vector3(0.0, -25.0, 0.0))
		_clip_vel.append(Vector3.ZERO)
		_clip_life[i_c] = 0.0
		_clip_mm.set_instance_transform(i_c, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -25.0, 0.0)))
		_clip_mm.set_instance_color(i_c, Color(0.32, 0.62, 0.22, 1.0))


func spawn_clippings(world_pos: Vector3, col: Color, count: int = 8) -> void:
	for _k in range(count):
		var i: int = _clip_cursor
		_clip_cursor = (_clip_cursor + 1) % MAX_CLIPS
		if _clip_life[i] <= 0.0:
			_clip_active += 1
		_clip_pos[i] = world_pos + Vector3(randf_range(-0.12, 0.12), randf_range(0.02, 0.16), randf_range(-0.12, 0.12))
		_clip_vel[i] = Vector3(randf_range(-0.85, 0.85), randf_range(0.55, 1.45), randf_range(-0.85, 0.85))
		_clip_life[i] = randf_range(0.80, 1.50)
		var vary: float = randf_range(0.86, 1.16)
		_clip_mm.set_instance_color(i, Color(clampf(col.r * vary, 0.0, 1.0), clampf(col.g * vary, 0.0, 1.0), clampf(col.b * vary, 0.0, 1.0), 1.0))
	if _clip_active > 0:
		_clip_mmi.visible = true


func _build_drop_pool() -> void:
	_drop_mm = MultiMesh.new()
	_drop_mm.transform_format = MultiMesh.TRANSFORM_3D
	_drop_mm.instance_count = MAX_DROPS
	var sp := SphereMesh.new()
	sp.radius = 0.021; sp.height = 0.046; sp.radial_segments = 8; sp.rings = 4
	_drop_mm.mesh = sp

	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.58, 0.88, 0.94, 0.84)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.roughness = 0.06
	dmat.metallic = 0.05
	dmat.emission_enabled = true
	dmat.emission = Color(0.32, 0.64, 0.72)
	dmat.emission_energy_multiplier = 0.35

	_drop_mmi = MultiMeshInstance3D.new()
	_drop_mmi.multimesh = _drop_mm
	_drop_mmi.material_override = dmat
	_drop_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drop_mmi.visible = false
	add_child(_drop_mmi)

	_drop_life.resize(MAX_DROPS)
	for i_d in range(MAX_DROPS):
		_drop_pos.append(Vector3(0.0, -20.0, 0.0))
		_drop_vel.append(Vector3.ZERO)
		_drop_life[i_d] = 0.0
		_drop_mm.set_instance_transform(i_d, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -20.0, 0.0)))


func spawn_water_pour(world_pos: Vector3, count: int = 5) -> void:
	for _k in range(count):
		var i: int = _drop_cursor
		_drop_cursor = (_drop_cursor + 1) % MAX_DROPS
		if _drop_life[i] <= 0.0:
			_drop_active += 1
		_drop_pos[i] = world_pos + Vector3(randf_range(-0.07, 0.07), randf_range(0.34, 0.46), randf_range(-0.07, 0.07))
		_drop_vel[i] = Vector3(randf_range(-0.22, 0.22), randf_range(-1.1, -0.5), randf_range(-0.22, 0.22))
		_drop_life[i] = randf_range(0.28, 0.54)
	if _drop_active > 0:
		_drop_mmi.visible = true


func spawn_water_splash(world_pos: Vector3, count: int = 14, spread: float = 0.22, up_speed: float = 1.6) -> void:
	for _k in range(count):
		var i: int = _drop_cursor
		_drop_cursor = (_drop_cursor + 1) % MAX_DROPS
		if _drop_life[i] <= 0.0:
			_drop_active += 1
		_drop_pos[i] = world_pos + Vector3(randf_range(-spread, spread), randf_range(0.04, 0.14), randf_range(-spread, spread))
		_drop_vel[i] = Vector3(randf_range(-0.95, 0.95), randf_range(up_speed * 0.55, up_speed), randf_range(-0.95, 0.95))
		_drop_life[i] = randf_range(0.34, 0.70)
	if _drop_active > 0:
		_drop_mmi.visible = true


func _build_grain_pool() -> void:
	_grain_mm = MultiMesh.new()
	_grain_mm.transform_format = MultiMesh.TRANSFORM_3D
	_grain_mm.instance_count = MAX_GRAINS
	var pebble := SphereMesh.new()
	pebble.radius = 0.014; pebble.height = 0.024; pebble.radial_segments = 6; pebble.rings = 3
	_grain_mm.mesh = pebble

	_grain_mat = StandardMaterial3D.new()
	_grain_mat.albedo_color = Color(0.93, 0.91, 0.85)
	_grain_mat.roughness = 0.88

	_grain_mmi = MultiMeshInstance3D.new()
	_grain_mmi.multimesh = _grain_mm
	_grain_mmi.material_override = _grain_mat
	_grain_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grain_mmi.visible = false
	add_child(_grain_mmi)

	_grain_life.resize(MAX_GRAINS)
	_grain_max_life.resize(MAX_GRAINS)
	for i_g in range(MAX_GRAINS):
		_grain_pos.append(Vector3(0.0, -20.0, 0.0))
		_grain_vel.append(Vector3.ZERO)
		_grain_life[i_g] = 0.0
		_grain_max_life[i_g] = 0.5
		_grain_mm.set_instance_transform(i_g, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -20.0, 0.0)))


func spawn_sand_burst(world_pos: Vector3, count: int, spread: float = 0.35, up_speed: float = 1.15) -> void:
	for _k in range(count):
		var i: int = _grain_cursor
		_grain_cursor = (_grain_cursor + 1) % MAX_GRAINS
		if _grain_life[i] <= 0.0:
			_grain_active += 1
		_grain_pos[i] = world_pos + Vector3(randf_range(-spread, spread), randf_range(0.02, 0.12), randf_range(-spread, spread))
		_grain_vel[i] = Vector3(randf_range(-0.62, 0.62), randf_range(up_speed * 0.45, up_speed), randf_range(-0.62, 0.62))
		var lt: float = randf_range(0.32, 0.68)
		_grain_life[i] = lt
		_grain_max_life[i] = lt
	if _grain_active > 0:
		_grain_mmi.visible = true


func spawn_pour_stream(world_pos: Vector3, count: int = 6) -> void:
	for _k in range(count):
		var i: int = _grain_cursor
		_grain_cursor = (_grain_cursor + 1) % MAX_GRAINS
		if _grain_life[i] <= 0.0:
			_grain_active += 1
		_grain_pos[i] = world_pos + Vector3(randf_range(-0.10, 0.10), randf_range(0.28, 0.42), randf_range(-0.10, 0.10))
		_grain_vel[i] = Vector3(randf_range(-0.20, 0.20), randf_range(-0.85, -0.35), randf_range(-0.20, 0.20))
		var lt: float = randf_range(0.28, 0.52)
		_grain_life[i] = lt
		_grain_max_life[i] = lt
	if _grain_active > 0:
		_grain_mmi.visible = true


# =============================================================================
# EXACT ANALYTICAL CRITICALLY-DAMPED 2ND-ORDER SPRINGS (C1 SMOOTH, ZERO OVERSHOOT)
# =============================================================================
func _step_spring_f(cur: float, vel: float, target: float, omega: float, dt: float) -> Vector2:
	var e: float = exp(-omega * dt)
	var dx: float = cur - target
	var c2: float = vel + omega * dx
	var next_x: float = target + (dx + c2 * dt) * e
	var next_v: float = (vel - c2 * omega * dt) * e
	return Vector2(next_x, next_v)


func _step_spring_angle(cur: float, vel: float, target: float, omega: float, dt: float) -> Vector2:
	var e: float = exp(-omega * dt)
	var dx: float = wrapf(cur - target, -PI, PI)
	var c2: float = vel + omega * dx
	var next_x: float = wrapf(target + (dx + c2 * dt) * e, -PI, PI)
	var next_v: float = (vel - c2 * omega * dt) * e
	return Vector2(next_x, next_v)


func _step_spring_v3(cur: Vector3, vel: Vector3, target: Vector3, omega: float, dt: float) -> Array:
	var e: float = exp(-omega * dt)
	var dx: Vector3 = cur - target
	var c2: Vector3 = vel + dx * omega
	var next_p: Vector3 = target + (dx + c2 * dt) * e
	var next_v: Vector3 = (vel - c2 * (omega * dt)) * e
	return [next_p, next_v]


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.04)
	_anim_t += dt

	# Smooth fade-in / fade-out envelope so tools gently glide in/out instead of popping
	var vis_target: float = 1.0 if _hover_valid else 0.0
	var vis_rate: float = 9.5 if _hover_valid else 7.5
	_vis_blend = move_toward(_vis_blend, vis_target, dt * vis_rate)
	var vis_ease: float = _vis_blend * _vis_blend * (3.0 - 2.0 * _vis_blend)

	if _switch_pop_t > 0.0:
		_switch_pop_t = maxf(0.0, _switch_pop_t - dt * 4.2)

	var show_tool: bool = vis_ease > 0.005
	_tool_pivot.visible = show_tool

	if show_tool:
		# Tune spring stiffness per tool for distinct physical weight & buttery feel
		var pos_omega: float = 20.0
		var yaw_omega: float = 11.5
		if active_tool == ToolType.SMOOTHER:
			pos_omega = 16.5
			yaw_omega = 9.0
		elif active_tool == ToolType.SHEARS:
			pos_omega = 23.0
			yaw_omega = 13.0

		var sp_p: Array = _step_spring_v3(_pos_cur, _pos_vel, _target_pos, pos_omega, dt)
		_pos_cur = sp_p[0]
		_pos_vel = sp_p[1]

		var sp_y: Vector2 = _step_spring_angle(_cur_yaw, _yaw_vel, _target_yaw, yaw_omega, dt)
		_cur_yaw = sp_y.x
		_yaw_vel = sp_y.y

		# Advance expressive work oscillation phase smoothly while engaged
		if _engaged:
			_work_phase += dt * (7.2 if _pouring else 5.8)

		# Target height lift + serene idle breath
		var idle_breath: float = (1.0 - (1.0 if _engaged else 0.0)) * sin(_anim_t * 2.1) * 0.018
		var target_lift: float = (0.015 if _engaged else 0.19) + idle_breath
		var target_pitch: float = 0.0
		var target_roll: float = clampf(-_yaw_vel * 0.065, -0.22, 0.22)
		var local_offset := Vector3.ZERO

		if active_tool == ToolType.RAKE:
			if _engaged:
				target_lift = 0.008
				target_pitch = 0.095 + clampf(Vector2(_pos_vel.x, _pos_vel.z).length() * 0.018, 0.0, 0.07)
			else:
				target_pitch = -0.04 + sin(_anim_t * 1.6) * 0.018

		elif active_tool == ToolType.SHOVEL:
			if _pouring:
				target_lift = 0.38
				target_pitch = -0.72 + sin(_work_phase * 1.7) * 0.055
				target_roll += sin(_work_phase * 1.9) * 0.11
				local_offset.y += sin(_work_phase * 1.7) * 0.016
			elif _engaged:
				# Rhythmic organic shoveling scoop arc
				var scoop_wave: float = sin(_work_phase)
				target_lift = 0.015 + maxf(0.0, -scoop_wave) * 0.045
				target_pitch = 0.24 + scoop_wave * 0.14
				local_offset.z -= scoop_wave * 0.045
			else:
				target_lift = 0.22 + idle_breath
				target_pitch = -0.06

		elif active_tool == ToolType.SMOOTHER:
			if _engaged:
				target_lift = 0.006
				target_pitch = 0.06
				target_roll *= 0.45  # Heavy flat plane stays level
			else:
				target_lift = 0.20 + idle_breath

		elif active_tool == ToolType.WATER:
			if _pouring:
				target_lift = 0.25
				target_pitch = -0.66 + sin(_work_phase * 1.1) * 0.03
				target_roll += 0.12
			elif _engaged:
				# Draining water: dip lower and perform a gentle siphoning swirl
				target_lift = 0.10
				target_pitch = 0.20
				local_offset.x += cos(_work_phase * 1.3) * 0.035
				local_offset.z += sin(_work_phase * 1.3) * 0.035
			else:
				target_lift = 0.30 + idle_breath
				target_pitch = sin(_anim_t * 1.8) * 0.022
			if _ladle_water_mi != null:
				_ladle_water_mi.position.y = 0.295 + sin(_anim_t * 3.8) * 0.004

		elif active_tool == ToolType.SHEARS:
			target_lift = 0.24 + idle_breath
			target_pitch = 0.08
			if _shear_snip_t > 0.0:
				var u_sn: float = 1.0 - (_shear_snip_t / _shear_snip_dur)
				var lunge: float = sin(u_sn * PI)
				local_offset.z -= lunge * 0.065
				target_pitch += lunge * 0.14
				target_roll += lunge * 0.08

		var sp_l: Vector2 = _step_spring_f(_lift_cur, _lift_vel, target_lift, 14.5, dt)
		_lift_cur = sp_l.x
		_lift_vel = sp_l.y

		var sp_pt: Vector2 = _step_spring_f(_pitch_cur, _pitch_vel, target_pitch, 13.5, dt)
		_pitch_cur = sp_pt.x
		_pitch_vel = sp_pt.y

		var sp_rl: Vector2 = _step_spring_f(_roll_cur, _roll_vel, target_roll, 12.0, dt)
		_roll_cur = sp_rl.x
		_roll_vel = sp_rl.y

		# Smooth entrance elevation + soft scale-in
		var entry_lift: float = (1.0 - vis_ease) * 0.34
		var pop_scale: float = 1.0 - _switch_pop_t * _switch_pop_t * 0.14
		var tool_sc: float = lerpf(0.72, 1.0, vis_ease) * pop_scale

		_tool_pivot.position = Vector3(_pos_cur.x, _pos_cur.y + _lift_cur + entry_lift, _pos_cur.z)
		_tool_pivot.rotation = Vector3(0.0, _cur_yaw, 0.0)

		_anim_rig.position = local_offset
		_anim_rig.rotation = Vector3(_pitch_cur, 0.0, _roll_cur)
		_anim_rig.scale = Vector3.ONE * tool_sc

	# Update subtle ground-projection reticle beneath the active tool
	if _ground_ring != null:
		_ground_ring.visible = show_tool
		if show_tool:
			var target_rad: float = 0.44
			var ring_col := Color(0.95, 0.85, 0.56, 0.30)
			if active_tool == ToolType.RAKE:
				target_rad = rake_width * 0.54
			elif active_tool == ToolType.SHOVEL:
				target_rad = 0.44
				ring_col = Color(0.98, 0.78, 0.44, 0.34) if _pouring else Color(0.92, 0.84, 0.62, 0.30)
			elif active_tool == ToolType.SMOOTHER:
				target_rad = smoother_width * 0.52
			elif active_tool == ToolType.WATER:
				target_rad = 0.46
				ring_col = Color(0.46, 0.86, 0.94, 0.42)
			elif active_tool == ToolType.SHEARS:
				target_rad = 0.56
				ring_col = Color(0.58, 0.88, 0.46, 0.42)

			var engage_tight: float = 0.92 if _engaged else (1.0 + sin(_anim_t * 2.6) * 0.025)
			_ring_radius_cur = lerpf(_ring_radius_cur, target_rad * engage_tight, minf(1.0, dt * 14.0))
			_ground_ring.position = Vector3(_pos_cur.x, _pos_cur.y + 0.022, _pos_cur.z)
			_ground_ring.scale = Vector3(_ring_radius_cur, 1.0, _ring_radius_cur)
			ring_col.a *= vis_ease * (1.28 if _engaged else 0.85)
			_ground_ring_mat.albedo_color = ring_col

	# Live physical sand mound inside the 3D shovel scoop
	if _shovel_sand_pile != null:
		var s: float = clampf(shovel_fill, 0.0, 1.0)
		var target_sc := Vector3(s * 0.96, s * 0.80, s * 1.06) if s > 0.02 else Vector3.ZERO
		_shovel_sand_pile.scale = _shovel_sand_pile.scale.lerp(target_sc, minf(1.0, dt * 10.0))

	# Animate Japanese bonsai shears scissor blades with crisp asymmetric cut + cushioned reopen!
	if _shear_snip_t > 0.0:
		_shear_snip_t = maxf(0.0, _shear_snip_t - dt)
	if _shear_blade_l != null and _shear_blade_r != null:
		var close_u: float = 0.0
		if _shear_snip_t > 0.0:
			var prog: float = 1.0 - (_shear_snip_t / _shear_snip_dur)
			if prog < 0.28:
				# Crisp decisive blade snap shut
				var p1: float = prog / 0.28
				close_u = 1.0 - (1.0 - p1) * (1.0 - p1)
			else:
				# Smooth spring-cushioned release back open
				var p2: float = (prog - 0.28) / 0.72
				close_u = cos(p2 * PI * 0.5) * cos(p2 * PI * 0.5)
		var idle_twitch: float = sin(_anim_t * 2.2) * 0.015
		var open_ang: float = lerpf(0.34 + idle_twitch, 0.015, close_u)
		_shear_blade_l.rotation.y = -open_ang
		_shear_blade_r.rotation.y = open_ang

	# Simulate falling 3D sand grains (skipped completely when idle!)
	if _grain_active > 0:
		for i_g in range(MAX_GRAINS):
			if _grain_life[i_g] <= 0.0:
				continue
			_grain_life[i_g] -= dt
			if _grain_life[i_g] <= 0.0:
				_grain_active = maxi(0, _grain_active - 1)
				_grain_mm.set_instance_transform(i_g, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -20.0, 0.0)))
				continue
			_grain_vel[i_g].y -= 7.8 * dt
			_grain_pos[i_g] += _grain_vel[i_g] * dt
			if _grain_pos[i_g].y < -0.95:
				_grain_pos[i_g].y = -0.95
				_grain_vel[i_g] *= 0.25
			var frac_g: float = clampf(_grain_life[i_g] / maxf(0.01, _grain_max_life[i_g]), 0.0, 1.0)
			var sc_g: float = smoothstep(0.0, 0.35, frac_g) * 1.05
			_grain_mm.set_instance_transform(i_g, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc_g), _grain_pos[i_g]))
		if _grain_active == 0:
			_grain_mmi.visible = false

	# Simulate fluttering trimmed leaf & moss clippings (skipped when idle!)
	if _clip_active > 0:
		for i_c in range(MAX_CLIPS):
			if _clip_life[i_c] <= 0.0:
				continue
			_clip_life[i_c] -= dt
			if _clip_life[i_c] <= 0.0:
				_clip_active = maxi(0, _clip_active - 1)
				_clip_mm.set_instance_transform(i_c, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -25.0, 0.0)))
				continue
			_clip_vel[i_c].y = maxf(-1.05, _clip_vel[i_c].y - 3.4 * dt)
			_clip_vel[i_c].x *= (1.0 - dt * 1.4)
			_clip_vel[i_c].z *= (1.0 - dt * 1.4)
			_clip_pos[i_c] += _clip_vel[i_c] * dt
			var flutter_x: float = sin(_anim_t * 5.2 + float(i_c)) * 0.25 * dt
			_clip_pos[i_c].x += flutter_x
			var tumble := Basis.from_euler(Vector3(_clip_life[i_c] * 6.8 + float(i_c), _clip_life[i_c] * 4.8, float(i_c) * 0.7))
			var sc_c: float = clampf(_clip_life[i_c] * 1.5, 0.08, 1.0)
			_clip_mm.set_instance_transform(i_c, Transform3D(tumble.scaled(Vector3.ONE * sc_c), _clip_pos[i_c]))
		if _clip_active == 0:
			_clip_mmi.visible = false

	# Simulate falling glistening 3D water droplets (skipped when idle!)
	if _drop_active > 0:
		for i_d in range(MAX_DROPS):
			if _drop_life[i_d] <= 0.0:
				continue
			_drop_life[i_d] -= dt
			if _drop_life[i_d] <= 0.0:
				_drop_active = maxi(0, _drop_active - 1)
				_drop_mm.set_instance_transform(i_d, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -20.0, 0.0)))
				continue
			_drop_vel[i_d].y -= 8.5 * dt
			_drop_pos[i_d] += _drop_vel[i_d] * dt
			if _drop_pos[i_d].y < -0.95:
				_drop_life[i_d] = 0.0
				_drop_active = maxi(0, _drop_active - 1)
				_drop_mm.set_instance_transform(i_d, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -20.0, 0.0)))
				continue
			var sc_d: float = clampf(_drop_life[i_d] * 2.5, 0.20, 1.15)
			var stretch_y: float = 1.0 + clampf(absf(_drop_vel[i_d].y) * 0.22, 0.0, 0.75)
			_drop_mm.set_instance_transform(i_d, Transform3D(Basis.IDENTITY.scaled(Vector3(sc_d, sc_d * stretch_y, sc_d)), _drop_pos[i_d]))
		if _drop_active == 0:
			_drop_mmi.visible = false
