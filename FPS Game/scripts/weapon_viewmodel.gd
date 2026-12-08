class_name WeaponViewmodel
extends Node3D
## Multi-part procedural 3D first-person weapon viewmodel rig for all 7 guns.
## Sized compactly inside the player's collision radius so it never clips into walls.

var _pivot: Node3D
var _models: Dictionary = {} # weapon_id -> Node3D
var _minigun_barrel: Node3D
var _muzzle_anchor: Node3D
var _muzzle_flash: MeshInstance3D
var _muzzle_mat: StandardMaterial3D
var _muzzle_light: OmniLight3D
var _accent_mats: Dictionary = {} # weapon_id -> StandardMaterial3D

var _current_id: String = "pistol"
var _base_pos := Vector3(0.19, -0.165, -0.29)
var _ads_pos := Vector3(0.0, -0.125, -0.23)

var _recoil_z: float = 0.0
var _recoil_pitch: float = 0.0
var _sway := Vector2.ZERO
var _bob_phase: float = 0.0
var _flash_timer: float = 0.0
var _swap_timer: float = 0.0
var _spin_speed: float = 0.0
var _reload_ratio: float = 0.0
var _is_reloading: bool = false
var _ads_alpha: float = 0.0
var _quad_active: bool = false


func _ready() -> void:
	_pivot = Node3D.new()
	_pivot.name = "GunPivot"
	_pivot.position = _base_pos
	add_child(_pivot)

	for wid in WeaponDatabase.ORDER:
		var node: Node3D = _build_gun_mesh(wid)
		node.visible = (wid == _current_id)
		_pivot.add_child(node)
		_models[wid] = node

	_muzzle_anchor = Node3D.new()
	_muzzle_anchor.position = Vector3(0.0, 0.025, -0.26)
	_pivot.add_child(_muzzle_anchor)

	_muzzle_mat = StandardMaterial3D.new()
	_muzzle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_muzzle_mat.albedo_color = Color(1.0, 0.92, 0.55, 0.95)
	_muzzle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_muzzle_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_muzzle_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	_muzzle_flash = MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.065
	fm.height = 0.13
	fm.radial_segments = 6
	fm.rings = 3
	_muzzle_flash.mesh = fm
	_muzzle_flash.material_override = _muzzle_mat
	_muzzle_flash.visible = false
	_muzzle_anchor.add_child(_muzzle_flash)

	_muzzle_light = OmniLight3D.new()
	_muzzle_light.light_energy = 0.0
	_muzzle_light.omni_range = 8.5
	_muzzle_light.omni_attenuation = 1.4
	_muzzle_light.visible = false
	_muzzle_anchor.add_child(_muzzle_light)

	equip("pistol", true)


func equip(weapon_id: String, instant: bool = false) -> void:
	if not _models.has(weapon_id):
		weapon_id = "pistol"
	_current_id = weapon_id
	for wid in _models.keys():
		(_models[wid] as Node3D).visible = (wid == weapon_id)
	var data: Dictionary = WeaponDatabase.get_weapon(weapon_id)
	var col: Color = data["color"] as Color
	_muzzle_mat.albedo_color = col.lightened(0.45)
	_muzzle_light.light_color = col.lightened(0.35)
	_swap_timer = 0.0 if instant else 1.0
	_recoil_z = 0.0
	_recoil_pitch = 0.0
	match weapon_id:
		"pistol":
			_muzzle_anchor.position = Vector3(0.0, 0.028, -0.18)
		"shotgun":
			_muzzle_anchor.position = Vector3(0.0, 0.030, -0.32)
		"smg":
			_muzzle_anchor.position = Vector3(0.0, 0.025, -0.22)
		"plasma":
			_muzzle_anchor.position = Vector3(0.0, 0.028, -0.28)
		"rail":
			_muzzle_anchor.position = Vector3(0.0, 0.032, -0.36)
		"minigun":
			_muzzle_anchor.position = Vector3(0.0, -0.015, -0.34)
		"rocket":
			_muzzle_anchor.position = Vector3(0.0, 0.038, -0.30)


func get_muzzle_world_pos() -> Vector3:
	return _muzzle_anchor.global_position


func add_mouse_sway(rel: Vector2) -> void:
	_sway.x = clampf(_sway.x - rel.x * 0.00018, -0.028, 0.028)
	_sway.y = clampf(_sway.y + rel.y * 0.00018, -0.022, 0.022)


func trigger_fire(kick: float, quad: bool = false) -> void:
	_recoil_z = minf(_recoil_z + kick * 0.72, 0.14)
	_recoil_pitch = minf(_recoil_pitch + kick * 2.4, 0.34)
	_flash_timer = 0.052
	_muzzle_flash.visible = true
	var s: float = randf_range(0.85, 1.38) * (1.35 if quad else 1.0)
	_muzzle_flash.scale = Vector3(s, s, s * 1.65)
	_muzzle_flash.rotation.z = randf_range(0.0, TAU)
	var base_col: Color = (WeaponDatabase.get_weapon(_current_id)["color"] as Color)
	var fc: Color = Color("#FF45A8") if quad else base_col.lightened(0.42)
	_muzzle_mat.albedo_color = fc
	_muzzle_light.light_color = fc
	_muzzle_light.light_energy = 4.2 if quad else 2.8
	_muzzle_light.visible = true


func update_state(delta: float, move_speed_ratio: float, on_floor: bool, sprinting: bool, reloading: bool, reload_ratio: float, ads_alpha: float, minigun_spinning: bool, quad_active: bool, hide_for_scope: bool) -> void:
	_is_reloading = reloading
	_reload_ratio = reload_ratio
	_ads_alpha = ads_alpha
	_quad_active = quad_active

	visible = not hide_for_scope

	# Recoil & sway spring recovery
	_recoil_z = lerpf(_recoil_z, 0.0, minf(1.0, delta * 15.0))
	_recoil_pitch = lerpf(_recoil_pitch, 0.0, minf(1.0, delta * 13.5))
	_sway = _sway.lerp(Vector2.ZERO, minf(1.0, delta * 11.0))
	_swap_timer = maxf(0.0, _swap_timer - delta * 4.8)

	# Muzzle flash decay
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_muzzle_flash.visible = false
			_muzzle_light.visible = false
			_muzzle_light.light_energy = 0.0
		else:
			_muzzle_light.light_energy = lerpf(0.0, 2.8, _flash_timer / 0.052)

	# Minigun barrel spin
	if _minigun_barrel != null:
		var target_spin: float = 22.0 if (minigun_spinning and _current_id == "minigun") else 0.0
		_spin_speed = lerpf(_spin_speed, target_spin, minf(1.0, delta * 8.0))
		_minigun_barrel.rotate_z(_spin_speed * delta)

	# Quad-damage pulsing emissive shift on active gun accents
	if _accent_mats.has(_current_id):
		var am: StandardMaterial3D = _accent_mats[_current_id] as StandardMaterial3D
		var base_c: Color = WeaponDatabase.get_weapon(_current_id)["color"] as Color
		if quad_active:
			am.emission = Color("#FF3B9A")
			am.emission_energy_multiplier = 2.6 + 0.7 * sin(Time.get_ticks_msec() * 0.015)
		else:
			am.emission = base_c
			am.emission_energy_multiplier = 1.65

	# Smooth walk bob
	var bob_off := Vector3.ZERO
	if on_floor and move_speed_ratio > 0.05 and GameState.head_bob_enabled:
		var freq: float = 11.2 if sprinting else 8.4
		_bob_phase += delta * freq * clampf(move_speed_ratio, 0.3, 1.5)
		var amp: float = (0.013 if sprinting else 0.008) * (1.0 - _ads_alpha * 0.75) * clampf(move_speed_ratio, 0.0, 1.2)
		bob_off.x = cos(_bob_phase) * amp
		bob_off.y = absf(sin(_bob_phase)) * amp * 1.15
	else:
		_bob_phase = lerpf(_bob_phase, 0.0, minf(1.0, delta * 4.0))

	var target_pos: Vector3 = _base_pos.lerp(_ads_pos, _ads_alpha)
	if _current_id == "minigun":
		target_pos.y -= 0.025
		target_pos.x += 0.015

	var swap_dip: float = sin(_swap_timer * PI * 0.5) * 0.16
	var reload_dip: float = 0.0
	var reload_roll: float = 0.0
	var reload_pitch: float = 0.0
	if _is_reloading:
		var wave: float = sin(clampf(_reload_ratio, 0.0, 1.0) * PI)
		reload_dip = wave * 0.11
		reload_roll = wave * 0.52
		reload_pitch = -wave * 0.28

	var sprint_yaw: float = 0.16 if (sprinting and _ads_alpha < 0.1 and not _is_reloading) else 0.0
	var sprint_pitch: float = -0.10 if (sprinting and _ads_alpha < 0.1 and not _is_reloading) else 0.0

	_pivot.position = target_pos + bob_off + Vector3(_sway.x, _sway.y - swap_dip - reload_dip, _recoil_z)
	_pivot.rotation.x = lerpf(_pivot.rotation.x, _recoil_pitch + reload_pitch + sprint_pitch, minf(1.0, delta * 18.0))
	_pivot.rotation.y = lerpf(_pivot.rotation.y, sprint_yaw - _sway.x * 1.5, minf(1.0, delta * 12.0))
	_pivot.rotation.z = lerpf(_pivot.rotation.z, reload_roll + _sway.x * 2.2, minf(1.0, delta * 14.0))


func _make_mat(col: Color, rough: float = 0.38, metal: float = 0.68, em_col: Color = Color.BLACK, em_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if em_energy > 0.01:
		m.emission_enabled = true
		m.emission = em_col
		m.emission_energy_multiplier = em_energy
	return m


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func _add_cyl(parent: Node3D, radius: float, length: float, pos: Vector3, mat: Material, rot_x: float = PI * 0.5) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = length
	cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation.x = rot_x
	parent.add_child(mi)
	return mi


func _build_gun_mesh(wid: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Model_" + wid
	var data: Dictionary = WeaponDatabase.get_weapon(wid)
	var acc_col: Color = data["color"] as Color
	var body_col: Color = data["body_color"] as Color

	var mat_body := _make_mat(body_col, 0.36, 0.72)
	var mat_dark := _make_mat(Color("#131822"), 0.48, 0.55)
	var mat_steel := _make_mat(Color("#7C889C"), 0.25, 0.88)
	var mat_grip := _make_mat(Color("#1A1F28"), 0.85, 0.10)
	var mat_acc := _make_mat(acc_col, 0.20, 0.25, acc_col, 1.65)
	_accent_mats[wid] = mat_acc

	match wid:
		"pistol":
			_add_box(root, Vector3(0.044, 0.046, 0.19), Vector3(0, 0.025, -0.05), mat_body) # slide
			_add_box(root, Vector3(0.036, 0.026, 0.16), Vector3(0, -0.008, -0.04), mat_dark) # frame
			_add_box(root, Vector3(0.032, 0.095, 0.052), Vector3(0, -0.055, 0.025), mat_grip, Vector3(16, 0, 0)) # grip
			_add_cyl(root, 0.011, 0.04, Vector3(0, 0.028, -0.155), mat_steel) # muzzle
			_add_box(root, Vector3(0.048, 0.010, 0.13), Vector3(0, 0.026, -0.055), mat_acc) # side pulse rail
			_add_box(root, Vector3(0.008, 0.012, 0.014), Vector3(0, 0.052, -0.13), mat_acc) # front sight
			_add_box(root, Vector3(0.010, 0.011, 0.010), Vector3(-0.013, 0.051, 0.035), mat_acc)
			_add_box(root, Vector3(0.010, 0.011, 0.010), Vector3(0.013, 0.051, 0.035), mat_acc)

		"shotgun":
			var mat_wood := _make_mat(Color("#693E23"), 0.72, 0.08)
			_add_box(root, Vector3(0.062, 0.064, 0.19), Vector3(0, 0.012, 0.0), mat_body) # receiver
			_add_cyl(root, 0.016, 0.25, Vector3(-0.015, 0.032, -0.18), mat_steel) # twin barrel L
			_add_cyl(root, 0.016, 0.25, Vector3(0.015, 0.032, -0.18), mat_steel) # twin barrel R
			_add_cyl(root, 0.014, 0.21, Vector3(0, 0.005, -0.16), mat_dark) # mag tube
			_add_box(root, Vector3(0.054, 0.038, 0.11), Vector3(0, -0.002, -0.15), mat_wood) # pump
			_add_box(root, Vector3(0.048, 0.062, 0.12), Vector3(0, -0.025, 0.12), mat_wood, Vector3(-12, 0, 0)) # stock
			_add_box(root, Vector3(0.066, 0.011, 0.12), Vector3(0, 0.028, -0.02), mat_acc) # amber strip
			_add_box(root, Vector3(0.010, 0.012, 0.012), Vector3(0, 0.050, -0.29), mat_acc) # bead sight

		"smg":
			_add_box(root, Vector3(0.054, 0.068, 0.20), Vector3(0, 0.016, -0.02), mat_body) # upper body
			_add_box(root, Vector3(0.046, 0.075, 0.065), Vector3(0, -0.028, -0.07), mat_dark, Vector3(-10, 0, 0)) # angled mag well
			_add_box(root, Vector3(0.026, 0.115, 0.034), Vector3(0, -0.092, -0.085), mat_steel, Vector3(-12, 0, 0)) # extended stick mag
			_add_box(root, Vector3(0.036, 0.082, 0.048), Vector3(0, -0.052, 0.05), mat_grip, Vector3(14, 0, 0))
			_add_cyl(root, 0.014, 0.095, Vector3(0, 0.026, -0.16), mat_dark) # suppressor shroud
			_add_box(root, Vector3(0.058, 0.012, 0.15), Vector3(0, 0.028, -0.03), mat_acc)
			# Mini holo reflex sight
			_add_box(root, Vector3(0.034, 0.026, 0.042), Vector3(0, 0.062, 0.0), mat_dark)
			_add_box(root, Vector3(0.016, 0.010, 0.006), Vector3(0, 0.065, -0.012), mat_acc)

		"plasma":
			_add_box(root, Vector3(0.068, 0.076, 0.26), Vector3(0, 0.014, -0.04), mat_body) # main hull
			_add_box(root, Vector3(0.052, 0.028, 0.24), Vector3(0, 0.056, -0.08), mat_dark) # top shroud
			# Glowing triple plasma coils
			for ci in range(3):
				_add_cyl(root, 0.028, 0.024, Vector3(0, 0.022, -0.08 - float(ci) * 0.056), mat_acc)
			_add_box(root, Vector3(0.022, 0.018, 0.16), Vector3(-0.034, 0.022, -0.16), mat_steel)
			_add_box(root, Vector3(0.022, 0.018, 0.16), Vector3(0.034, 0.022, -0.16), mat_steel)
			_add_box(root, Vector3(0.040, 0.085, 0.052), Vector3(0, -0.055, 0.05), mat_grip, Vector3(14, 0, 0))

		"rail":
			_add_box(root, Vector3(0.056, 0.068, 0.24), Vector3(0, 0.012, 0.01), mat_body) # chassis
			# Twin elongated electromagnetic rail forks
			_add_box(root, Vector3(0.016, 0.028, 0.30), Vector3(-0.022, 0.028, -0.20), mat_steel)
			_add_box(root, Vector3(0.016, 0.028, 0.30), Vector3(0.022, 0.028, -0.20), mat_steel)
			_add_box(root, Vector3(0.014, 0.014, 0.29), Vector3(0, 0.028, -0.19), mat_acc) # glowing core channel
			# High-power tactical optic scope
			_add_cyl(root, 0.020, 0.15, Vector3(0, 0.072, -0.01), mat_dark)
			_add_cyl(root, 0.015, 0.014, Vector3(0, 0.072, 0.065), mat_acc)
			_add_box(root, Vector3(0.038, 0.078, 0.052), Vector3(0, -0.050, 0.07), mat_grip, Vector3(15, 0, 0))

		"minigun":
			_add_cyl(root, 0.058, 0.16, Vector3(0, -0.012, 0.02), mat_body) # motor housing
			_add_cyl(root, 0.048, 0.09, Vector3(0.035, -0.075, 0.02), mat_dark, 0.0) # ammo drum
			_add_box(root, Vector3(0.075, 0.014, 0.09), Vector3(0, 0.058, -0.01), mat_dark) # top carry bar
			_add_box(root, Vector3(0.088, 0.014, 0.02), Vector3(0, 0.012, -0.05), mat_acc)
			var cluster := Node3D.new()
			cluster.name = "BarrelCluster"
			cluster.position = Vector3(0, -0.015, -0.19)
			root.add_child(cluster)
			_minigun_barrel = cluster
			for bi in range(6):
				var ang: float = float(bi) * TAU / 6.0
				_add_cyl(cluster, 0.010, 0.27, Vector3(cos(ang) * 0.030, sin(ang) * 0.030, 0.0), mat_steel)
			_add_cyl(cluster, 0.044, 0.016, Vector3(0, 0, -0.09), mat_dark) # clamp ring front
			_add_cyl(cluster, 0.044, 0.016, Vector3(0, 0, 0.04), mat_acc) # glowing stabilizer ring

		"rocket":
			_add_cyl(root, 0.062, 0.34, Vector3(0, 0.034, -0.07), mat_body) # launcher tube
			_add_cyl(root, 0.070, 0.045, Vector3(0, 0.034, -0.24), mat_dark) # flared muzzle rim
			_add_cyl(root, 0.068, 0.035, Vector3(0, 0.034, 0.09), mat_dark) # rear exhaust collar
			_add_cyl(root, 0.042, 0.035, Vector3(0, 0.034, -0.235), mat_acc) # glowing warhead tip
			_add_box(root, Vector3(0.032, 0.032, 0.12), Vector3(-0.065, 0.056, -0.08), mat_dark) # side targeting pod
			_add_box(root, Vector3(0.016, 0.016, 0.014), Vector3(-0.065, 0.056, -0.018), mat_acc)
			_add_box(root, Vector3(0.040, 0.085, 0.055), Vector3(0, -0.042, -0.02), mat_grip, Vector3(12, 0, 0))

	return root
