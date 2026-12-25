class_name PotteryWheel3D
extends Node3D
## Real-Time 3D Spinning Potter's Wheel, Sculptable Lathe Clay Mesh, Ghost Order Silhouette,
## Glowing Brick Kiln Firing Sequence & 360° Procedural Glaze/Pattern Painting Engine
## for "Clay Pottery Art Studio".

signal match_updated(pct: int, height_cur: float, height_tgt: float)
signal firing_finished
signal sculpt_changed

enum Phase { TITLE_SHOWCASE, SCULPT, FIRING, PAINT, APPRAISE, SHELF_VIEW }
enum Tool { SHAPE = 0, PUSH_IN = 1, PULL_OUT = 2, STRETCH = 3, SMOOTH = 4, CARVE = 5 }

const RINGS := PotteryData.PROFILE_RINGS  # 36
const SEGS := 44
const TEX_W := 256
const TEX_H := 128

const MIN_R := 0.12
const MAX_R := 0.96
const MIN_H := 0.56
const MAX_H := 2.30

var phase: int = Phase.TITLE_SHOWCASE
var active_tool: int = Tool.SHAPE
var active_clay_id: String = "terracotta"
var active_glaze_id: String = "cobalt"
var active_pattern_id: String = "solid"
var glossy_glaze: bool = true

# Current Live Pottery State
var radii := PackedFloat32Array()
var clay_height: float = 1.15
var paint_strokes: Array = []   # Saved compact list of glaze band strokes for Shelf reconstruction!
var _undo_stack: Array = []

# Order Target State (when fulfilling an Artisan Order)
var has_order_target: bool = false
var target_radii := PackedFloat32Array()
var target_height: float = 1.50
var show_ghost_guide: bool = true

# 3D Scene Nodes
var camera: Camera3D
var _wheel_pivot: Node3D
var _pot_mesh_inst: MeshInstance3D
var _pot_mat: StandardMaterial3D
var _ghost_mesh_inst: MeshInstance3D
var _ghost_mat: StandardMaterial3D
var _kiln_light: OmniLight3D
var _key_light: DirectionalLight3D

# Procedural 360° Clay & Glaze Texture
var _tex_img: Image
var _tex_live: ImageTexture

# Interaction & Animation
var _dragging: bool = false
var _last_plane_pt := Vector2.ZERO
var _wheel_spin: float = 0.0
var _firing_t: float = 0.0
var _paint_sfx_cd: float = 0.0
var _particles: Array[Dictionary] = []
var _particle_mesh: SphereMesh
var _time: float = 0.0


func _ready() -> void:
	_build_studio_scene()
	_init_pot_nodes()
	_particle_mesh = SphereMesh.new()
	_particle_mesh.radius = 0.022
	_particle_mesh.height = 0.044
	_particle_mesh.radial_segments = 6
	_particle_mesh.rings = 4
	start_title_showcase()


# =============================================================================
# COZY SUNLIT 3D POTTERY STUDIO ENVIRONMENT & SPINNING WOODEN WHEEL
# =============================================================================
func _build_studio_scene() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.18, 0.13, 0.10)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.86, 0.76)
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.35
	we.environment = env
	add_child(we)

	camera = Camera3D.new()
	camera.position = Vector3(0.0, 1.48, 3.85)
	camera.fov = 39.0
	camera.current = true
	add_child(camera)
	camera.look_at(Vector3(0.0, 0.96, 0.0), Vector3.UP)

	# Warm sunlit studio window key light
	_key_light = DirectionalLight3D.new()
	_key_light.rotation = Vector3(-0.68, -0.58, 0.0)
	_key_light.light_color = Color(1.0, 0.94, 0.84)
	_key_light.light_energy = 1.55
	_key_light.shadow_enabled = true
	add_child(_key_light)

	# Cool skylight bounce from opposite window
	var fill_l := OmniLight3D.new()
	fill_l.position = Vector3(-2.6, 2.2, 2.0)
	fill_l.light_color = Color(0.72, 0.84, 1.0)
	fill_l.light_energy = 0.95
	fill_l.omni_range = 9.0
	add_child(fill_l)

	# Warm rim highlight to make spinning silhouettes pop crisply!
	var rim_l := OmniLight3D.new()
	rim_l.position = Vector3(1.8, 2.4, -2.2)
	rim_l.light_color = Color(1.0, 0.84, 0.62)
	rim_l.light_energy = 1.45
	rim_l.omni_range = 9.0
	add_child(rim_l)

	# Glowing brick kiln furnace light (ignites during Firing phase!)
	_kiln_light = OmniLight3D.new()
	_kiln_light.position = Vector3(0.0, 1.1, 1.5)
	_kiln_light.light_color = Color(1.0, 0.42, 0.10)
	_kiln_light.light_energy = 0.0
	_kiln_light.omni_range = 8.0
	add_child(_kiln_light)

	# Sunlit studio back plaster wall + decorative wooden display shelf behind workbench
	var wall_m := StandardMaterial3D.new()
	wall_m.albedo_color = Color(0.32, 0.25, 0.20)
	wall_m.roughness = 0.92
	var wall := MeshInstance3D.new()
	var wb := BoxMesh.new(); wb.size = Vector3(14.0, 7.0, 0.4)
	wall.mesh = wb; wall.material_override = wall_m
	wall.position = Vector3(0.0, 2.2, -2.8)
	add_child(wall)

	var wood_m := StandardMaterial3D.new()
	wood_m.albedo_color = Color(0.38, 0.24, 0.14)
	wood_m.roughness = 0.72
	# Workbench top
	var bench := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(7.0, 0.26, 3.2)
	bench.mesh = bm; bench.material_override = wood_m
	bench.position = Vector3(0.0, -0.42, -0.2)
	add_child(bench)

	# Decorative background studio shelf
	var shelf := MeshInstance3D.new()
	var sm := BoxMesh.new(); sm.size = Vector3(6.8, 0.12, 0.55)
	shelf.mesh = sm; shelf.material_override = wood_m
	shelf.position = Vector3(0.0, 2.05, -2.35)
	add_child(shelf)

	# Metal wheel basin splash pan
	var pan_m := StandardMaterial3D.new()
	pan_m.albedo_color = Color(0.28, 0.30, 0.34)
	pan_m.metallic = 0.45; pan_m.roughness = 0.52
	var pan := MeshInstance3D.new()
	var pc := CylinderMesh.new(); pc.top_radius = 1.24; pc.bottom_radius = 1.15; pc.height = 0.24
	pan.mesh = pc; pan.material_override = pan_m
	pan.position = Vector3(0.0, -0.18, 0.0)
	add_child(pan)

	# Spinning Wooden Potter's Wheel Pivot!
	_wheel_pivot = Node3D.new()
	add_child(_wheel_pivot)

	var wheel_head := MeshInstance3D.new()
	var whc := CylinderMesh.new(); whc.top_radius = 1.06; whc.bottom_radius = 1.06; whc.height = 0.14; whc.radial_segments = 40
	wheel_head.mesh = whc
	wheel_head.material_override = _make_wood_wheel_mat()
	wheel_head.position = Vector3(0.0, -0.07, 0.0)
	_wheel_pivot.add_child(wheel_head)


func _make_wood_wheel_mat() -> StandardMaterial3D:
	## Procedural warm concentric wood-grain + wheel-ring texture so wheel rotation reads clearly!
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(128):
			var dx: float = (float(x) - 64.0) / 64.0
			var dy: float = (float(y) - 64.0) / 64.0
			var rad: float = sqrt(dx * dx + dy * dy)
			var ang: float = atan2(dy, dx)
			var rings_v: float = 0.5 + 0.5 * sin(rad * 38.0 + sin(ang * 3.0) * 0.4)
			var grain: float = 0.5 + 0.5 * sin(ang * 14.0 + rad * 8.0)
			var base := Color(0.58, 0.38, 0.22).lerp(Color(0.46, 0.28, 0.15), rings_v * 0.55 + grain * 0.2)
			# Concentric potter's centering rings scored into the wheel head!
			if absf(fmod(rad * 4.0, 1.0) - 0.5) < 0.04:
				base = base.darkened(0.28)
			img.set_pixel(x, y, base)
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = 0.62
	return m


func _init_pot_nodes() -> void:
	_tex_img = Image.create(TEX_W, TEX_H, false, Image.FORMAT_RGBA8)
	_tex_live = ImageTexture.create_from_image(_tex_img)

	_pot_mat = StandardMaterial3D.new()
	_pot_mat.albedo_texture = _tex_live
	_pot_mat.roughness = 0.45
	_pot_mat.metallic = 0.02

	_pot_mesh_inst = MeshInstance3D.new()
	_pot_mesh_inst.material_override = _pot_mat
	_wheel_pivot.add_child(_pot_mesh_inst)

	# Translucent Golden Ghost Target Silhouette for Artisan Orders!
	_ghost_mat = StandardMaterial3D.new()
	_ghost_mat.albedo_color = Color(1.0, 0.84, 0.34, 0.20)
	_ghost_mat.emission_enabled = true
	_ghost_mat.emission = Color(1.0, 0.80, 0.26)
	_ghost_mat.emission_energy_multiplier = 0.65
	_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ghost_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	_ghost_mesh_inst = MeshInstance3D.new()
	_ghost_mesh_inst.material_override = _ghost_mat
	_ghost_mesh_inst.visible = false
	add_child(_ghost_mesh_inst)


# =============================================================================
# PUBLIC STUDIO SESSION API
# =============================================================================
func start_title_showcase() -> void:
	phase = Phase.TITLE_SHOWCASE
	has_order_target = false
	_ghost_mesh_inst.visible = false
	_kiln_light.light_energy = 0.0
	active_clay_id = "terracotta"
	radii = PotteryData.sample_target_profile("amphora")
	clay_height = 1.85
	_fill_base_clay_texture(true)
	_apply_paint_band_to_image(0.54, 0.14, "cobalt", "greek")
	_apply_paint_band_to_image(0.68, 0.06, "gold", "stripes")
	_apply_paint_band_to_image(0.32, 0.09, "celadon", "dots")
	_tex_live.update(_tex_img)
	_pot_mat.roughness = 0.24
	_pot_mat.metallic = 0.10
	_rebuild_pot_mesh()


func start_new_sculpt(clay_id: String, order_dict: Dictionary = {}) -> void:
	active_clay_id = clay_id
	phase = Phase.SCULPT
	active_tool = Tool.SHAPE
	paint_strokes.clear()
	_undo_stack.clear()
	_kiln_light.light_energy = 0.0
	_pot_mat.emission_enabled = false

	radii = PotteryData.make_raw_blob_profile()
	clay_height = 1.06

	if not order_dict.is_empty():
		has_order_target = true
		target_radii = PotteryData.sample_target_profile(String(order_dict["shape"]))
		target_height = float(order_dict["target_height"])
		_ghost_mesh_inst.mesh = _build_lathe_mesh(target_radii, target_height, false)
		_ghost_mesh_inst.visible = show_ghost_guide
	else:
		has_order_target = false
		_ghost_mesh_inst.visible = false

	var c_info: Dictionary = PotteryData.get_clay(active_clay_id)
	_pot_mat.roughness = float(c_info["rough_wet"])
	_pot_mat.metallic = 0.02
	_fill_base_clay_texture(false)
	_tex_live.update(_tex_img)
	_rebuild_pot_mesh()
	AudioEngine.play("clay_drop", 1.0, 0.95)
	_emit_match()


func set_clay_type(clay_id: String) -> void:
	active_clay_id = clay_id
	var c_info: Dictionary = PotteryData.get_clay(active_clay_id)
	_pot_mat.roughness = float(c_info["rough_wet"]) if phase == Phase.SCULPT else float(c_info["rough_fired"])
	_fill_base_clay_texture(phase != Phase.SCULPT)
	_tex_live.update(_tex_img)


func reset_clay_blob() -> void:
	if phase != Phase.SCULPT:
		return
	_push_undo()
	radii = PotteryData.make_raw_blob_profile()
	clay_height = 1.06
	_rebuild_pot_mesh()
	AudioEngine.play("clay_drop", 1.05, 0.90)
	_emit_match()


func undo_sculpt() -> void:
	if phase != Phase.SCULPT or _undo_stack.is_empty():
		return
	var snap: Dictionary = _undo_stack.pop_back()
	radii = (snap["radii"] as PackedFloat32Array).duplicate()
	clay_height = float(snap["height"])
	_rebuild_pot_mesh()
	AudioEngine.play("ui_click", 0.88, 0.70)
	_emit_match()


func toggle_ghost_guide() -> bool:
	show_ghost_guide = not show_ghost_guide
	if has_order_target and phase == Phase.SCULPT:
		_ghost_mesh_inst.visible = show_ghost_guide
	return show_ghost_guide


func begin_kiln_firing() -> void:
	if phase != Phase.SCULPT:
		return
	phase = Phase.FIRING
	_dragging = false
	_firing_t = 0.0
	_ghost_mesh_inst.visible = false
	AudioEngine.set_sculpt_feedback(false, false)
	AudioEngine.play("kiln_fire", 1.0, 0.95)


func set_glossy_glaze(is_gloss: bool) -> void:
	glossy_glaze = is_gloss
	if phase == Phase.PAINT or phase == Phase.APPRAISE:
		_pot_mat.roughness = 0.18 if glossy_glaze else 0.62


func clear_paint_glaze() -> void:
	if phase != Phase.PAINT:
		return
	paint_strokes.clear()
	_fill_base_clay_texture(true)
	_tex_live.update(_tex_img)
	AudioEngine.play("ui_click", 0.9, 0.72)


func enter_appraise_view() -> void:
	phase = Phase.APPRAISE
	_dragging = false
	_ghost_mesh_inst.visible = false
	_kiln_light.light_energy = 0.0
	_pot_mat.emission_enabled = false


func load_saved_shelf_pot(pot_dict: Dictionary) -> void:
	## Reconstructs any custom sculpted & painted 3D pot from your Studio Shelf!
	phase = Phase.SHELF_VIEW
	has_order_target = false
	_ghost_mesh_inst.visible = false
	_kiln_light.light_energy = 0.0
	_pot_mat.emission_enabled = false

	active_clay_id = String(pot_dict.get("clay_id", "terracotta"))
	clay_height = float(pot_dict.get("height", 1.4))
	glossy_glaze = bool(pot_dict.get("glossy", true))
	var raw_r: Array = pot_dict.get("radii", [])
	radii.resize(RINGS)
	for i in range(RINGS):
		radii[i] = float(raw_r[i]) if i < raw_r.size() else 0.45

	_fill_base_clay_texture(true)
	var strokes: Array = pot_dict.get("strokes", [])
	for st in strokes:
		if st is Dictionary:
			var sd: Dictionary = st as Dictionary
			_apply_paint_band_to_image(float(sd.get("y", 0.5)), float(sd.get("h", 0.12)), String(sd.get("glaze", "cobalt")), String(sd.get("pattern", "solid")))
	_tex_live.update(_tex_img)
	_pot_mat.roughness = 0.18 if glossy_glaze else 0.62
	_pot_mat.metallic = 0.08
	_rebuild_pot_mesh()


func serialize_current_pot(pot_title: String, value_coins: int, match_pct: int) -> Dictionary:
	var r_arr: Array = []
	for i in range(RINGS):
		r_arr.append(snappedf(radii[i], 0.001))
	return {
		"title": pot_title,
		"clay_id": active_clay_id,
		"height": snappedf(clay_height, 0.005),
		"glossy": glossy_glaze,
		"radii": r_arr,
		"strokes": paint_strokes.duplicate(true),
		"value": value_coins,
		"match_pct": match_pct,
	}


func compute_match_percent() -> int:
	if not has_order_target or target_radii.size() != RINGS:
		# Free Studio Elegance score based on smooth silhouette & sculptural variety!
		var min_r: float = 1.0
		var max_r: float = 0.0
		var rough_sum: float = 0.0
		for i in range(RINGS):
			min_r = minf(min_r, radii[i])
			max_r = maxf(max_r, radii[i])
			if i > 0 and i < RINGS - 1:
				var avg: float = 0.5 * (radii[i - 1] + radii[i + 1])
				rough_sum += absf(radii[i] - avg)
		var variety: float = clampf((max_r - min_r) * 2.2, 0.0, 1.0)
		var smoothness: float = clampf(1.0 - rough_sum * 1.4, 0.3, 1.0)
		return clampi(int(round((0.55 + 0.25 * variety + 0.20 * smoothness) * 100.0)), 45, 99)

	var r_err_sum: float = 0.0
	for i in range(RINGS):
		r_err_sum += absf(radii[i] - target_radii[i])
	var avg_r_err: float = r_err_sum / float(RINGS)
	var h_err: float = absf(clay_height - target_height) / maxf(0.5, target_height)
	var combined_err: float = avg_r_err * 2.55 + h_err * 0.72
	var score_f: float = clampf(1.0 - combined_err, 0.0, 1.0)
	# Forgiving curve so hand-sculpted silhouettes feel rewarding & achievable!
	score_f = pow(score_f, 0.82)
	return clampi(int(round(score_f * 100.0)), 0, 100)


func _emit_match() -> void:
	match_updated.emit(compute_match_percent(), clay_height, target_height)


func _push_undo() -> void:
	_undo_stack.append({"radii": radii.duplicate(), "height": clay_height})
	if _undo_stack.size() > 22:
		_undo_stack.pop_front()


# =============================================================================
# REAL-TIME SCULPTING & 360° GLAZE PAINTING INPUT
# =============================================================================
func _ray_to_pot_plane(screen_pos: Vector2) -> Dictionary:
	var orig: Vector3 = camera.project_ray_origin(screen_pos)
	var dir: Vector3 = camera.project_ray_normal(screen_pos)
	if absf(dir.z) < 0.0001:
		return {"ok": false}
	var t: float = -orig.z / dir.z
	if t <= 0.0:
		return {"ok": false}
	var hit: Vector3 = orig + dir * t
	return {"ok": true, "pt": Vector2(hit.x, hit.y)}


func _unhandled_input(event: InputEvent) -> void:
	if phase != Phase.SCULPT and phase != Phase.PAINT:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var res: Dictionary = _ray_to_pot_plane(mb.position)
				if bool(res["ok"]):
					var pt: Vector2 = res["pt"]
					# Check if cursor is near the pottery clay column!
					if absf(pt.x) <= 1.38 and pt.y >= -0.10 and pt.y <= clay_height + 0.45:
						_dragging = true
						_last_plane_pt = pt
						if phase == Phase.SCULPT:
							_push_undo()
						elif phase == Phase.PAINT:
							_paint_at_world_y(pt.y)
			else:
				_dragging = false
	elif event is InputEventMouseMotion and _dragging:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var res2: Dictionary = _ray_to_pot_plane(mm.position)
		if bool(res2["ok"]):
			var pt2: Vector2 = res2["pt"]
			var delta_pt: Vector2 = pt2 - _last_plane_pt
			_last_plane_pt = pt2
			if phase == Phase.SCULPT:
				_apply_sculpt_drag(pt2, delta_pt)
			elif phase == Phase.PAINT:
				_paint_at_world_y(pt2.y)


func _apply_sculpt_drag(pt: Vector2, dpt: Vector2, hold_dt: float = 0.0) -> void:
	var u_center: float = clampf(pt.y / maxf(0.25, clay_height), 0.0, 1.0)
	var side_sign: float = 1.0 if pt.x >= 0.0 else -1.0
	var out_delta: float = dpt.x * side_sign
	var changed: bool = false

	match active_tool:
		Tool.SHAPE:
			# Iconic classic iPod gesture: drag out/in horizontally to shape width, up/down to stretch height!
			var sigma: float = 0.145
			for i in range(RINGS):
				var u: float = float(i) / float(RINGS - 1)
				var w: float = exp(-pow((u - u_center) / sigma, 2.0))
				# Keep bottom foot slightly gentler so pot stays grounded on wheel
				if i == 0:
					w *= 0.65
				radii[i] = clampf(radii[i] + out_delta * w * 0.92, MIN_R, MAX_R)
			if absf(dpt.y) > 0.001:
				clay_height = clampf(clay_height + dpt.y * 0.68, MIN_H, MAX_H)
			changed = true

		Tool.PUSH_IN:
			var amount: float = (hold_dt * 0.34) if hold_dt > 0.0 else maxf(0.006, dpt.length() * 0.58)
			for i in range(RINGS):
				var u2: float = float(i) / float(RINGS - 1)
				var w2: float = exp(-pow((u2 - u_center) / 0.12, 2.0))
				radii[i] = clampf(radii[i] - amount * w2, MIN_R, MAX_R)
			changed = true

		Tool.PULL_OUT:
			var amount2: float = (hold_dt * 0.34) if hold_dt > 0.0 else maxf(0.006, dpt.length() * 0.58)
			for i in range(RINGS):
				var u3: float = float(i) / float(RINGS - 1)
				var w3: float = exp(-pow((u3 - u_center) / 0.12, 2.0))
				radii[i] = clampf(radii[i] + amount2 * w3, MIN_R, MAX_R)
			changed = true

		Tool.STRETCH:
			clay_height = clampf(clay_height + dpt.y * 1.15, MIN_H, MAX_H)
			changed = true

		Tool.SMOOTH:
			var copy_r: PackedFloat32Array = radii.duplicate()
			var sm_str: float = (hold_dt * 5.2) if hold_dt > 0.0 else 0.42
			for i in range(1, RINGS - 1):
				var u4: float = float(i) / float(RINGS - 1)
				var w4: float = clampf(exp(-pow((u4 - u_center) / 0.22, 2.0)) * sm_str, 0.0, 0.8)
				var avg: float = (copy_r[i - 1] + copy_r[i] + copy_r[i + 1]) / 3.0
				radii[i] = lerpf(copy_r[i], avg, w4)
			changed = true

		Tool.CARVE:
			var depth_c: float = (hold_dt * 0.24) if hold_dt > 0.0 else maxf(0.004, dpt.length() * 0.42)
			for i in range(1, RINGS - 1):
				var u5: float = float(i) / float(RINGS - 1)
				var w5: float = exp(-pow((u5 - u_center) / 0.036, 2.0))
				radii[i] = clampf(radii[i] - depth_c * w5, MIN_R, MAX_R)
			changed = true

	if changed:
		_rebuild_pot_mesh()
		_emit_match()
		sculpt_changed.emit()
		# Spawn cute spinning wet-clay / water mist droplets from contact rim!
		if randf() < 0.65:
			var ring_idx: int = clampi(int(round(u_center * float(RINGS - 1))), 0, RINGS - 1)
			var contact_r: float = radii[ring_idx]
			var c_col: Color = PotteryData.get_clay(active_clay_id)["wet_col"]
			if active_tool == Tool.SMOOTH:
				c_col = Color(0.75, 0.92, 1.0)
			_spawn_droplet(Vector3(side_sign * contact_r, clampf(pt.y, 0.05, clay_height), 0.12), c_col, side_sign)


func _paint_at_world_y(world_y: float) -> void:
	var u_y: float = clampf(world_y / maxf(0.25, clay_height), 0.0, 1.0)
	var brush_h: float = 0.085 if active_pattern_id == "solid" else 0.125
	_apply_paint_band_to_image(u_y, brush_h, active_glaze_id, active_pattern_id)
	_tex_live.update(_tex_img)

	# Keep stroke history compact (merge close identical strokes)
	var should_add: bool = true
	if not paint_strokes.is_empty():
		var last: Dictionary = paint_strokes[paint_strokes.size() - 1]
		if String(last["glaze"]) == active_glaze_id and String(last["pattern"]) == active_pattern_id and absf(float(last["y"]) - u_y) < 0.03:
			should_add = false
	if should_add:
		paint_strokes.append({
			"y": snappedf(u_y, 0.005),
			"h": snappedf(brush_h, 0.005),
			"glaze": active_glaze_id,
			"pattern": active_pattern_id,
		})

	var g_info: Dictionary = PotteryData.get_glaze(active_glaze_id)
	_pot_mat.metallic = maxf(_pot_mat.metallic, float(g_info["metallic"]) * 0.7)
	if _paint_sfx_cd <= 0.0:
		_paint_sfx_cd = 0.14
		AudioEngine.play("paint_dab", randf_range(0.92, 1.15), 0.45)


# =============================================================================
# PER-FRAME WHEEL SPIN, KILN FIRING ANIMATION & PARTICLE SIMULATION
# =============================================================================
func _process(delta: float) -> void:
	_time += delta
	if _paint_sfx_cd > 0.0:
		_paint_sfx_cd = maxf(0.0, _paint_sfx_cd - delta)

	# Wheel spin speed adapts naturally per phase!
	var spin_spd: float = 1.0
	match phase:
		Phase.SCULPT:
			spin_spd = 5.6
			AudioEngine.set_sculpt_feedback(_dragging, true)
			if _dragging and (active_tool == Tool.PUSH_IN or active_tool == Tool.PULL_OUT or active_tool == Tool.SMOOTH or active_tool == Tool.CARVE):
				# Smooth frame-rate independent pressure while holding tool against spinning clay!
				_apply_sculpt_drag(_last_plane_pt, Vector2.ZERO, delta)
		Phase.FIRING:
			spin_spd = 1.2
			_process_firing(delta)
		Phase.PAINT:
			spin_spd = 2.6
			AudioEngine.set_sculpt_feedback(false, false)
		Phase.TITLE_SHOWCASE, Phase.APPRAISE, Phase.SHELF_VIEW:
			spin_spd = 0.85
			AudioEngine.set_sculpt_feedback(false, false)

	_wheel_spin += delta * spin_spd
	_wheel_pivot.rotation.y = _wheel_spin

	# Smooth studio camera framing: showcase amphora cleanly beside Title / Appraisal plaques!
	var cam_tgt_x: float = 0.0
	if phase == Phase.TITLE_SHOWCASE:
		cam_tgt_x = -0.62
	elif phase == Phase.APPRAISE:
		cam_tgt_x = 0.56
	camera.position.x = lerpf(camera.position.x, cam_tgt_x, minf(1.0, delta * 5.0))
	camera.look_at(Vector3(camera.position.x, 0.96, 0.0), Vector3.UP)

	if _ghost_mesh_inst.visible:
		_ghost_mat.albedo_color.a = 0.16 + 0.06 * sin(_time * 3.4)

	_update_particles(delta)


func _process_firing(delta: float) -> void:
	_firing_t += delta
	var dur: float = 2.4
	var u: float = clampf(_firing_t / dur, 0.0, 1.0)
	var heat: float = sin(PI * u)

	_kiln_light.light_energy = heat * 7.5
	_pot_mat.emission_enabled = true
	_pot_mat.emission = Color(1.0, 0.38, 0.08)
	_pot_mat.emission_energy_multiplier = heat * 1.45

	if randf() < 0.65:
		var ang: float = randf_range(0.0, TAU)
		var r_em: float = randf_range(0.45, 1.15)
		_spawn_ember(Vector3(cos(ang) * r_em, randf_range(0.0, 0.4), sin(ang) * r_em))

	if u >= 1.0:
		phase = Phase.PAINT
		_kiln_light.light_energy = 0.0
		_pot_mat.emission_enabled = false
		_pot_mat.roughness = 0.18 if glossy_glaze else 0.62
		_fill_base_clay_texture(true)
		_tex_live.update(_tex_img)
		AudioEngine.play("kiln_done", 1.0, 0.95)
		firing_finished.emit()


# =============================================================================
# 3D LATHE MESH BUILDER (SMOOTH OUTER WALL + ROUNDED LIP + HOLLOW INTERIOR!)
# =============================================================================
func _rebuild_pot_mesh() -> void:
	_pot_mesh_inst.mesh = _build_lathe_mesh(radii, clay_height, true)


func _build_lathe_mesh(prof: PackedFloat32Array, h: float, include_interior: bool) -> ArrayMesh:
	var rings_pts: Array[Vector2] = []  # (radius, y)
	var rings_v: Array[float] = []      # V texture coord (0 at top rim -> 1 at bottom base)

	# 1. Outer Wall (bottom y=0 to top y=h)
	for i in range(RINGS):
		var u: float = float(i) / float(RINGS - 1)
		rings_pts.append(Vector2(prof[i], u * h))
		rings_v.append(1.0 - u)

	# 2. Rounded Lip & Hollow Interior Cavity (so bowls & vases look genuinely hollow!)
	if include_interior:
		var top_r: float = prof[RINGS - 1]
		var wall_t: float = minf(0.068, top_r * 0.34)
		rings_pts.append(Vector2(maxf(0.04, top_r - wall_t * 0.5), h + 0.022))
		rings_v.append(0.0)
		var inner_steps: int = 8
		for k in range(inner_steps):
			var iu: float = 1.0 - float(k) / float(inner_steps - 1)  # 1 at rim -> 0 near floor
			var src_i: int = clampi(int(round(iu * float(RINGS - 1))), 2, RINGS - 1)
			var ir: float = maxf(0.03, prof[src_i] - wall_t)
			var iy: float = lerpf(0.10, h, iu)
			rings_pts.append(Vector2(ir, iy))
			rings_v.append(1.0 - iu)
		# Center floor pin inside cavity
		rings_pts.append(Vector2(0.001, 0.10))
		rings_v.append(1.0)

	var n_rings: int = rings_pts.size()
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	for ri in range(n_rings):
		var p_cur: Vector2 = rings_pts[ri]
		var p_prev: Vector2 = rings_pts[maxi(0, ri - 1)]
		var p_next: Vector2 = rings_pts[mini(n_rings - 1, ri + 1)]
		var dr: float = p_next.x - p_prev.x
		var dy: float = p_next.y - p_prev.y
		# Outward normal in (r, y) profile plane is (dy, -dr)
		var nr: float = dy
		var ny: float = -dr
		var nlen: float = sqrt(nr * nr + ny * ny)
		if nlen > 0.0001:
			nr /= nlen; ny /= nlen
		else:
			nr = 1.0; ny = 0.0

		for si in range(SEGS + 1):
			var su: float = float(si) / float(SEGS)
			var ang: float = su * TAU
			var ca: float = cos(ang)
			var sa: float = sin(ang)
			verts.append(Vector3(p_cur.x * ca, p_cur.y, p_cur.x * sa))
			norms.append(Vector3(nr * ca, ny, nr * sa).normalized())
			uvs.append(Vector2(su, rings_v[ri]))

	var stride: int = SEGS + 1
	for ri in range(n_rings - 1):
		for si in range(SEGS):
			var a: int = ri * stride + si
			var b: int = a + 1
			var c: int = (ri + 1) * stride + si
			var d: int = c + 1
			# Clockwise outward front-face winding for Godot 3D (+Z facing camera)
			indices.append(a); indices.append(b); indices.append(c)
			indices.append(b); indices.append(d); indices.append(c)

	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


# =============================================================================
# 360° PROCEDURAL CLAY & CERAMIC GLAZE PATTERN PAINTER
# =============================================================================
func _fill_base_clay_texture(fired: bool) -> void:
	var c_info: Dictionary = PotteryData.get_clay(active_clay_id)
	var base: Color = c_info["fired_col"] if fired else c_info["wet_col"]
	var is_stoneware: bool = (active_clay_id == "stoneware")
	for y in range(TEX_H):
		# Subtle horizontal wheel-thrown striations!
		var rib: float = sin(float(y) * 0.75) * (0.018 if fired else 0.036)
		for x in range(TEX_W):
			var col: Color = base
			col.r = clampf(col.r + rib, 0.0, 1.0)
			col.g = clampf(col.g + rib, 0.0, 1.0)
			col.b = clampf(col.b + rib, 0.0, 1.0)
			if is_stoneware and ((x * 73 + y * 137) % 53 == 0):
				col = col.darkened(0.28)
			_tex_img.set_pixel(x, y, col)


func _apply_paint_band_to_image(u_y_from_bottom: float, band_h: float, glaze_id: String, pattern_id: String) -> void:
	var g_info: Dictionary = PotteryData.get_glaze(glaze_id)
	var g_col: Color = g_info["col"]
	# Remember UV.y = 0 at TOP rim, 1 at BOTTOM base!
	var center_v: float = 1.0 - u_y_from_bottom
	var y_center: float = center_v * float(TEX_H - 1)
	var half_px: float = maxf(4.0, band_h * 0.5 * float(TEX_H))
	var y0: int = clampi(int(y_center - half_px), 0, TEX_H - 1)
	var y1: int = clampi(int(y_center + half_px), 0, TEX_H - 1)

	for y in range(y0, y1 + 1):
		var dy_norm: float = (float(y) - y_center) / maxf(1.0, half_px)  # -1..+1 across band
		for x in range(TEX_W):
			var u_x: float = float(x) / float(TEX_W)
			var paint_w: float = 0.0
			match pattern_id:
				"solid":
					paint_w = clampf((1.0 - absf(dy_norm)) * 2.4, 0.0, 1.0)
				"stripes":
					if absf(absf(dy_norm) - 0.58) < 0.24:
						paint_w = 1.0
				"dots":
					var cell_x: float = fmod(u_x * 16.0, 1.0) - 0.5
					var dist_d: float = sqrt(cell_x * cell_x * 2.2 + dy_norm * dy_norm)
					if dist_d < 0.56:
						paint_w = clampf((0.56 - dist_d) * 5.0, 0.0, 1.0)
				"waves":
					var wy: float = sin(u_x * TAU * 8.0) * 0.45
					if absf(dy_norm - wy) < 0.28:
						paint_w = 1.0
				"diamonds":
					var cx: float = absf(fmod(u_x * 14.0, 1.0) - 0.5) * 2.0
					if cx + absf(dy_norm) < 0.92 and cx + absf(dy_norm) > 0.52:
						paint_w = 1.0
				"greek":
					# Classic Mediterranean Greek Key Meander motif!
					var gx: int = int(floor(fmod(u_x * 16.0, 1.0) * 6.0))
					var gy: int = int(floor(((dy_norm + 1.0) * 0.5) * 5.0))
					var on_key: bool = (gy == 0) or (gy == 4) or (gx == 0 and gy <= 3) or (gx == 5 and gy >= 1) or (gy == 2 and gx >= 1 and gx <= 3) or (gx == 3 and gy == 1)
					if on_key:
						paint_w = 1.0
			if paint_w > 0.01:
				var old_c: Color = _tex_img.get_pixel(x, y)
				_tex_img.set_pixel(x, y, old_c.lerp(g_col, paint_w * 0.92))


# =============================================================================
# WET CLAY DROPLETS & GLOWING KILN EMBERS
# =============================================================================
func _spawn_droplet(pos: Vector3, col: Color, side_sign: float) -> void:
	if _particles.size() > 36:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _particle_mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.35
	mi.material_override = m
	mi.position = pos
	add_child(mi)
	_particles.append({
		"node": mi,
		"vel": Vector3(side_sign * randf_range(0.5, 1.4), randf_range(0.4, 1.2), randf_range(-0.6, 0.8)),
		"grav": 4.2,
		"age": 0.0,
		"life": randf_range(0.32, 0.58),
	})


func _spawn_ember(pos: Vector3) -> void:
	if _particles.size() > 44:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _particle_mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, randf_range(0.48, 0.86), 0.14)
	mi.material_override = m
	mi.position = pos
	add_child(mi)
	_particles.append({
		"node": mi,
		"vel": Vector3(randf_range(-0.35, 0.35), randf_range(1.2, 2.4), randf_range(-0.35, 0.35)),
		"grav": -0.4,
		"age": 0.0,
		"life": randf_range(0.55, 1.15),
	})


func _update_particles(delta: float) -> void:
	var i: int = _particles.size() - 1
	while i >= 0:
		var p: Dictionary = _particles[i]
		p["age"] = float(p["age"]) + delta
		var mi: Node3D = p["node"]
		if float(p["age"]) >= float(p["life"]) or not is_instance_valid(mi):
			if is_instance_valid(mi):
				mi.queue_free()
			_particles.remove_at(i)
		else:
			var vel: Vector3 = p["vel"]
			vel.y -= float(p["grav"]) * delta
			p["vel"] = vel
			mi.position += vel * delta
			var sc: float = 1.0 - float(p["age"]) / float(p["life"])
			mi.scale = Vector3.ONE * maxf(0.1, sc)
		i -= 1
