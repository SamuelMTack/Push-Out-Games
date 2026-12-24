class_name OutlineEditor3D
extends Node3D
## Interactive 3D Exterior Outline Overlay & Draggable Corner/Waypoint Handle Rig.
## Shown when Tool 8 (Shape / Outline) is active:
##   - Glowing gold exterior perimeter preview ribbon floating cleanly over the cedar frame
##   - Winding Path centerline curve guide
##   - Draggable gold 3D corner/waypoint/cardinal handles (hover + selected glow)
##   - Emerald midpoint (+) handles to insert new corners or path bends on the fly!

var handles_enabled: bool = true
var active_mode: bool = false

var selected_handle_idx: int = -1
var hovered_kind: String = ""  # "" | "control" | "midpoint"
var hovered_idx: int = -1

var _outline_ribbon: MeshInstance3D
var _centerline_ribbon: MeshInstance3D
var _handles_root: Node3D
var _control_nodes: Array[Node3D] = []
var _mid_nodes: Array[Node3D] = []
var _control_pts := PackedVector2Array()
var _mid_pts := PackedVector2Array()

var _mat_ribbon: StandardMaterial3D
var _mat_centerline: StandardMaterial3D
var _mat_ctrl_norm: StandardMaterial3D
var _mat_ctrl_hover: StandardMaterial3D
var _mat_ctrl_sel: StandardMaterial3D
var _mat_mid_norm: StandardMaterial3D
var _mat_mid_hover: StandardMaterial3D
var _mat_stem: StandardMaterial3D
var _sphere_ctrl: SphereMesh
var _sphere_mid: SphereMesh
var _stem_cyl: CylinderMesh
var _halo_torus: TorusMesh
var _anim_t: float = 0.0


func _ready() -> void:
	_build_shared_assets()

	_outline_ribbon = MeshInstance3D.new()
	_outline_ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_outline_ribbon.material_override = _mat_ribbon
	add_child(_outline_ribbon)

	_centerline_ribbon = MeshInstance3D.new()
	_centerline_ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_centerline_ribbon.material_override = _mat_centerline
	add_child(_centerline_ribbon)

	_handles_root = Node3D.new()
	add_child(_handles_root)
	visible = false


func _build_shared_assets() -> void:
	_mat_ribbon = StandardMaterial3D.new()
	_mat_ribbon.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_ribbon.albedo_color = Color(0.98, 0.84, 0.44, 0.86)
	_mat_ribbon.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_ribbon.cull_mode = BaseMaterial3D.CULL_DISABLED

	_mat_centerline = StandardMaterial3D.new()
	_mat_centerline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_centerline.albedo_color = Color(0.56, 0.88, 0.96, 0.78)
	_mat_centerline.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_centerline.cull_mode = BaseMaterial3D.CULL_DISABLED

	_mat_ctrl_norm = StandardMaterial3D.new()
	_mat_ctrl_norm.albedo_color = Color(0.96, 0.78, 0.36)
	_mat_ctrl_norm.metallic = 0.45
	_mat_ctrl_norm.roughness = 0.25
	_mat_ctrl_norm.emission_enabled = true
	_mat_ctrl_norm.emission = Color(0.95, 0.74, 0.28)
	_mat_ctrl_norm.emission_energy_multiplier = 0.75

	_mat_ctrl_hover = StandardMaterial3D.new()
	_mat_ctrl_hover.albedo_color = Color(1.0, 0.94, 0.62)
	_mat_ctrl_hover.metallic = 0.35
	_mat_ctrl_hover.roughness = 0.18
	_mat_ctrl_hover.emission_enabled = true
	_mat_ctrl_hover.emission = Color(1.0, 0.88, 0.42)
	_mat_ctrl_hover.emission_energy_multiplier = 1.65

	_mat_ctrl_sel = StandardMaterial3D.new()
	_mat_ctrl_sel.albedo_color = Color(1.0, 0.98, 0.85)
	_mat_ctrl_sel.metallic = 0.25
	_mat_ctrl_sel.roughness = 0.16
	_mat_ctrl_sel.emission_enabled = true
	_mat_ctrl_sel.emission = Color(1.0, 0.76, 0.32)
	_mat_ctrl_sel.emission_energy_multiplier = 2.1

	_mat_mid_norm = StandardMaterial3D.new()
	_mat_mid_norm.albedo_color = Color(0.46, 0.86, 0.56)
	_mat_mid_norm.roughness = 0.32
	_mat_mid_norm.emission_enabled = true
	_mat_mid_norm.emission = Color(0.36, 0.80, 0.48)
	_mat_mid_norm.emission_energy_multiplier = 0.85

	_mat_mid_hover = StandardMaterial3D.new()
	_mat_mid_hover.albedo_color = Color(0.76, 1.0, 0.80)
	_mat_mid_hover.roughness = 0.22
	_mat_mid_hover.emission_enabled = true
	_mat_mid_hover.emission = Color(0.55, 1.0, 0.65)
	_mat_mid_hover.emission_energy_multiplier = 1.85

	_mat_stem = StandardMaterial3D.new()
	_mat_stem.albedo_color = Color(0.24, 0.18, 0.13)
	_mat_stem.roughness = 0.65

	_sphere_ctrl = SphereMesh.new()
	_sphere_ctrl.radius = 0.22
	_sphere_ctrl.height = 0.44
	_sphere_ctrl.radial_segments = 16
	_sphere_ctrl.rings = 10

	_sphere_mid = SphereMesh.new()
	_sphere_mid.radius = 0.145
	_sphere_mid.height = 0.29
	_sphere_mid.radial_segments = 12
	_sphere_mid.rings = 8

	_stem_cyl = CylinderMesh.new()
	_stem_cyl.top_radius = 0.032
	_stem_cyl.bottom_radius = 0.044
	_stem_cyl.height = 0.36
	_stem_cyl.radial_segments = 8

	_halo_torus = TorusMesh.new()
	_halo_torus.inner_radius = 0.27
	_halo_torus.outer_radius = 0.33
	_halo_torus.rings = 24
	_halo_torus.ring_segments = 8


func set_active(on: bool) -> void:
	active_mode = on
	visible = on and handles_enabled
	if not on:
		hovered_kind = ""
		hovered_idx = -1


func set_handles_enabled(on: bool) -> void:
	handles_enabled = on
	visible = active_mode and handles_enabled


func sync_outline(outline: GardenOutline) -> void:
	if outline == null or outline.polygon.size() < 3:
		return
	_outline_ribbon.mesh = _build_ribbon_mesh(outline.polygon, true, 0.26, 0.075)
	if outline.is_winding_path() and outline.path_centerline.size() >= 2:
		_centerline_ribbon.mesh = _build_ribbon_mesh(outline.path_centerline, false, 0.14, 0.06)
		_centerline_ribbon.visible = true
	else:
		_centerline_ribbon.visible = false

	_control_pts = outline.get_control_handles()
	_mid_pts = outline.get_midpoint_handles()
	if selected_handle_idx >= _control_pts.size():
		selected_handle_idx = -1

	_rebuild_handle_nodes(outline.is_winding_path())
	_refresh_handle_styles()


var _last_was_path: bool = false


func _rebuild_handle_nodes(is_path: bool) -> void:
	# Fast in-place position update during live 60fps handle dragging when node counts match!
	if _control_nodes.size() == _control_pts.size() and _mid_nodes.size() == _mid_pts.size() and _last_was_path == is_path:
		for i in range(_control_pts.size()):
			var pt_u: Vector2 = _control_pts[i]
			if is_instance_valid(_control_nodes[i]):
				_control_nodes[i].position = Vector3(pt_u.x, 0.0, pt_u.y)
		for j in range(_mid_pts.size()):
			var mpt_u: Vector2 = _mid_pts[j]
			if is_instance_valid(_mid_nodes[j]):
				_mid_nodes[j].position = Vector3(mpt_u.x, 0.0, mpt_u.y)
		return

	_last_was_path = is_path
	for ch in _handles_root.get_children():
		ch.queue_free()
	_control_nodes.clear()
	_mid_nodes.clear()

	var handle_y: float = 0.36 if is_path else 0.42
	for i in range(_control_pts.size()):
		var pt: Vector2 = _control_pts[i]
		var root := Node3D.new()
		root.position = Vector3(pt.x, 0.0, pt.y)

		var stem := MeshInstance3D.new()
		stem.mesh = _stem_cyl
		stem.material_override = _mat_stem
		stem.position = Vector3(0.0, handle_y * 0.5, 0.0)
		stem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(stem)

		var orb := MeshInstance3D.new()
		orb.name = "Orb"
		orb.mesh = _sphere_ctrl
		orb.material_override = _mat_ctrl_norm
		orb.position = Vector3(0.0, handle_y, 0.0)
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(orb)

		var halo := MeshInstance3D.new()
		halo.name = "Halo"
		halo.mesh = _halo_torus
		halo.material_override = _mat_ribbon
		halo.position = Vector3(0.0, 0.25 if not is_path else 0.08, 0.0)
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo.visible = false
		root.add_child(halo)

		_handles_root.add_child(root)
		_control_nodes.append(root)

	for j in range(_mid_pts.size()):
		var mpt: Vector2 = _mid_pts[j]
		var mroot := Node3D.new()
		mroot.position = Vector3(mpt.x, 0.0, mpt.y)

		var morb := MeshInstance3D.new()
		morb.name = "Orb"
		morb.mesh = _sphere_mid
		morb.material_override = _mat_mid_norm
		morb.position = Vector3(0.0, 0.34 if not is_path else 0.26, 0.0)
		morb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mroot.add_child(morb)

		_handles_root.add_child(mroot)
		_mid_nodes.append(mroot)


func pick_handle(world_xz: Vector2, pick_radius: float = 0.56) -> Dictionary:
	## Checks control handles first (priority), then green midpoint (+) insert handles.
	var best_idx: int = -1
	var best_d: float = pick_radius
	for i in range(_control_pts.size()):
		var d: float = world_xz.distance_to(_control_pts[i])
		if d < best_d:
			best_d = d
			best_idx = i
	if best_idx >= 0:
		return {"kind": "control", "idx": best_idx}

	var mid_best: int = -1
	var mid_d: float = pick_radius * 0.82
	for j in range(_mid_pts.size()):
		var dm: float = world_xz.distance_to(_mid_pts[j])
		if dm < mid_d:
			mid_d = dm
			mid_best = j
	if mid_best >= 0:
		return {"kind": "midpoint", "idx": mid_best}

	return {"kind": "", "idx": -1}


func set_hover(kind: String, idx: int) -> void:
	if hovered_kind == kind and hovered_idx == idx:
		return
	hovered_kind = kind
	hovered_idx = idx
	_refresh_handle_styles()


func set_selected(idx: int) -> void:
	selected_handle_idx = idx
	_refresh_handle_styles()


func _refresh_handle_styles() -> void:
	for i in range(_control_nodes.size()):
		var n: Node3D = _control_nodes[i]
		if not is_instance_valid(n):
			continue
		var orb: MeshInstance3D = n.get_node("Orb") as MeshInstance3D
		var halo: MeshInstance3D = n.get_node("Halo") as MeshInstance3D
		var is_sel: bool = (i == selected_handle_idx)
		var is_hov: bool = (hovered_kind == "control" and hovered_idx == i)
		if is_sel:
			orb.material_override = _mat_ctrl_sel
			orb.scale = Vector3.ONE * 1.24
			halo.visible = true
		elif is_hov:
			orb.material_override = _mat_ctrl_hover
			orb.scale = Vector3.ONE * 1.18
			halo.visible = true
		else:
			orb.material_override = _mat_ctrl_norm
			orb.scale = Vector3.ONE
			halo.visible = false

	for j in range(_mid_nodes.size()):
		var mn: Node3D = _mid_nodes[j]
		if not is_instance_valid(mn):
			continue
		var morb: MeshInstance3D = mn.get_node("Orb") as MeshInstance3D
		var is_mhov: bool = (hovered_kind == "midpoint" and hovered_idx == j)
		morb.material_override = _mat_mid_hover if is_mhov else _mat_mid_norm
		morb.scale = Vector3.ONE * (1.28 if is_mhov else 1.0)


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_t += delta
	var pulse: float = 1.0 + 0.06 * sin(_anim_t * 4.2)
	for i in range(_control_nodes.size()):
		if i == selected_handle_idx and is_instance_valid(_control_nodes[i]):
			var halo: Node3D = _control_nodes[i].get_node("Halo")
			halo.scale = Vector3(pulse, 1.0, pulse)


func _build_ribbon_mesh(pts: PackedVector2Array, closed: bool, y_pos: float, half_width: float) -> ArrayMesh:
	var am := ArrayMesh.new()
	var n: int = pts.size()
	if n < 2:
		return am
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var indices := PackedInt32Array()

	var seg_count: int = n if closed else (n - 1)
	for i in range(seg_count):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		var d: Vector2 = b - a
		if d.length_squared() < 1e-6:
			continue
		var perp := Vector2(-d.y, d.x).normalized() * half_width
		var base_v: int = verts.size()
		verts.append(Vector3(a.x - perp.x, y_pos, a.y - perp.y))
		verts.append(Vector3(b.x - perp.x, y_pos, b.y - perp.y))
		verts.append(Vector3(b.x + perp.x, y_pos, b.y + perp.y))
		verts.append(Vector3(a.x + perp.x, y_pos, a.y + perp.y))
		for _k in range(4):
			norms.append(Vector3.UP)
		indices.append(base_v)
		indices.append(base_v + 1)
		indices.append(base_v + 2)
		indices.append(base_v)
		indices.append(base_v + 2)
		indices.append(base_v + 3)

	if indices.is_empty():
		return am
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = indices
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return am
