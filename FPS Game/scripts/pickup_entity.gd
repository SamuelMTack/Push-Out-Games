class_name PickupEntity
extends Node3D
## Floating, bobbing, rotating 3D pickup for both Weapon Crates and the 8 Power-Ups.
## Supports smooth magnetic pull toward the player when Nano-Radar is active.

signal collected(pickup: PickupEntity)

var kind: String = "powerup" # "weapon" or "powerup"
var item_id: String = "medkit"
var accent_color: Color = Color("#36F288")
var label_text: String = "+35 HP"
var _spin_node: Node3D
var _ring_node: MeshInstance3D
var _label: Label3D
var _phase: float = 0.0
var _collected: bool = false
var is_timed_powerup: bool = false


func setup_weapon(world_pos: Vector3, weapon_id: String) -> void:
	kind = "weapon"
	item_id = weapon_id
	position = Vector3(world_pos.x, 0.0, world_pos.z)
	var data: Dictionary = WeaponDatabase.get_weapon(weapon_id)
	accent_color = data["color"] as Color
	label_text = "[%d] %s" % [int(data["slot"]), String(data["short"])]
	is_timed_powerup = false
	_phase = randf_range(0.0, TAU)
	_build_visual()


func setup_powerup(world_pos: Vector3, powerup_id: String) -> void:
	kind = "powerup"
	item_id = powerup_id
	position = Vector3(world_pos.x, 0.0, world_pos.z)
	var data: Dictionary = PowerupDatabase.get_powerup(powerup_id)
	accent_color = data["color"] as Color
	label_text = String(data["short"])
	is_timed_powerup = bool(data["timed"])
	_phase = randf_range(0.0, TAU)
	_build_visual()


func _build_visual() -> void:
	# Glowing floor pedestal ring
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.72)
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ring_node = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.44 if kind == "weapon" else 0.34
	tm.outer_radius = 0.56 if kind == "weapon" else 0.44
	_ring_node.mesh = tm
	_ring_node.material_override = rmat
	_ring_node.position = Vector3(0.0, 0.07, 0.0)
	add_child(_ring_node)

	# Subtle vertical beacon shaft for weapon crates & timed super power-ups
	if kind == "weapon" or is_timed_powerup:
		var bmat := StandardMaterial3D.new()
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bmat.albedo_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.14 if kind == "weapon" else 0.10)
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var beam := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.16
		cm.bottom_radius = 0.46
		cm.height = 2.8 if kind == "weapon" else 2.2
		beam.mesh = cm
		beam.material_override = bmat
		beam.position = Vector3(0.0, cm.height * 0.5, 0.0)
		add_child(beam)

	_spin_node = Node3D.new()
	_spin_node.position = Vector3(0.0, 0.85, 0.0)
	add_child(_spin_node)

	var mat_glow := StandardMaterial3D.new()
	mat_glow.albedo_color = accent_color
	mat_glow.emission_enabled = true
	mat_glow.emission = accent_color
	mat_glow.emission_energy_multiplier = 1.9
	mat_glow.roughness = 0.22
	mat_glow.metallic = 0.35

	var mat_dark := StandardMaterial3D.new()
	mat_dark.albedo_color = Color("#1B2233")
	mat_dark.metallic = 0.72
	mat_dark.roughness = 0.32

	if kind == "weapon":
		# Stylized floating 3D weapon silhouette inside glowing energy bracket
		var rec := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.18, 0.22, 0.86)
		rec.mesh = bm
		rec.material_override = mat_dark
		_spin_node.add_child(rec)

		var rail := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(0.22, 0.08, 0.92)
		rail.mesh = rm
		rail.material_override = mat_glow
		rail.position = Vector3(0.0, 0.06, -0.02)
		_spin_node.add_child(rail)

		var grip := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(0.14, 0.26, 0.16)
		grip.mesh = gm
		grip.material_override = mat_dark
		grip.position = Vector3(0.0, -0.18, 0.18)
		grip.rotation_degrees.x = 18.0
		_spin_node.add_child(grip)

		var halo := MeshInstance3D.new()
		var hm := TorusMesh.new()
		hm.inner_radius = 0.48
		hm.outer_radius = 0.53
		halo.mesh = hm
		halo.material_override = mat_glow
		halo.rotation_degrees = Vector3(32.0, 0.0, 22.0)
		_spin_node.add_child(halo)
	else:
		var shape: String = String(PowerupDatabase.get_powerup(item_id).get("shape", "box"))
		match shape:
			"cross":
				var hbar := MeshInstance3D.new()
				var hb := BoxMesh.new(); hb.size = Vector3(0.56, 0.19, 0.19)
				hbar.mesh = hb; hbar.material_override = mat_glow
				_spin_node.add_child(hbar)
				var vbar := MeshInstance3D.new()
				var vb := BoxMesh.new(); vb.size = Vector3(0.19, 0.56, 0.19)
				vbar.mesh = vb; vbar.material_override = mat_glow
				_spin_node.add_child(vbar)
			"shield":
				var sh := MeshInstance3D.new()
				var sm := CylinderMesh.new()
				sm.top_radius = 0.34; sm.bottom_radius = 0.20; sm.height = 0.14; sm.radial_segments = 6
				sh.mesh = sm; sh.material_override = mat_glow; sh.rotation.x = PI * 0.5
				_spin_node.add_child(sh)
			"box":
				var bx := MeshInstance3D.new()
				var bm := BoxMesh.new(); bm.size = Vector3(0.46, 0.32, 0.34)
				bx.mesh = bm; bx.material_override = mat_dark
				_spin_node.add_child(bx)
				var st := MeshInstance3D.new()
				var stm := BoxMesh.new(); stm.size = Vector3(0.49, 0.11, 0.37)
				st.mesh = stm; st.material_override = mat_glow
				_spin_node.add_child(st)
			"octa":
				var py1 := MeshInstance3D.new()
				var pm := CylinderMesh.new(); pm.top_radius = 0.01; pm.bottom_radius = 0.32; pm.height = 0.36; pm.radial_segments = 4
				py1.mesh = pm; py1.material_override = mat_glow; py1.position.y = 0.18
				_spin_node.add_child(py1)
				var py2 := MeshInstance3D.new()
				py2.mesh = pm; py2.material_override = mat_glow; py2.position.y = -0.18; py2.rotation.x = PI
				_spin_node.add_child(py2)
			"prism":
				var pr := MeshInstance3D.new()
				var pm := PrismMesh.new(); pm.size = Vector3(0.48, 0.56, 0.42)
				pr.mesh = pm; pr.material_override = mat_glow
				_spin_node.add_child(pr)
			"torus":
				var t1 := MeshInstance3D.new()
				var tm1 := TorusMesh.new(); tm1.inner_radius = 0.22; tm1.outer_radius = 0.32
				t1.mesh = tm1; t1.material_override = mat_glow; t1.rotation_degrees = Vector3(60, 0, 20)
				_spin_node.add_child(t1)
				var t2 := MeshInstance3D.new()
				t2.mesh = tm1; t2.material_override = mat_glow; t2.rotation_degrees = Vector3(-60, 45, 0)
				_spin_node.add_child(t2)
			"sphere":
				var sp := MeshInstance3D.new()
				var sm := SphereMesh.new(); sm.radius = 0.26; sm.height = 0.52
				sp.mesh = sm; sp.material_override = mat_glow
				_spin_node.add_child(sp)
				var ring := MeshInstance3D.new()
				var rm := TorusMesh.new(); rm.inner_radius = 0.35; rm.outer_radius = 0.40
				ring.mesh = rm; ring.material_override = mat_glow; ring.rotation_degrees.x = 70
				_spin_node.add_child(ring)
			_:
				var bc := MeshInstance3D.new()
				var bcm := CylinderMesh.new(); bcm.top_radius = 0.12; bcm.bottom_radius = 0.28; bcm.height = 0.50; bcm.radial_segments = 8
				bc.mesh = bcm; bc.material_override = mat_glow
				_spin_node.add_child(bc)

	_label = Label3D.new()
	_label.text = label_text
	_label.font_size = 38 if kind == "weapon" else 30
	_label.outline_size = 10
	_label.modulate = accent_color.lightened(0.28)
	_label.outline_modulate = Color(0.02, 0.03, 0.07, 0.92)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = false
	_label.pixel_size = 0.0085
	_label.position = Vector3(0.0, 1.56 if kind == "weapon" else 1.40, 0.0)
	add_child(_label)


func tick_pickup(delta: float, player_pos: Vector3, magnet_active: bool) -> bool:
	if _collected:
		return false
	_phase += delta * 2.8
	if _spin_node != null:
		_spin_node.position.y = (0.94 if kind == "weapon" else 0.80) + sin(_phase) * 0.14
		_spin_node.rotate_y(delta * (1.8 if kind == "weapon" else 2.2))
	if _ring_node != null:
		var pulse: float = 0.94 + 0.12 * sin(_phase * 1.4)
		_ring_node.scale = Vector3(pulse, 1.0, pulse)

	var flat_p := Vector3(player_pos.x, 0.0, player_pos.z)
	var flat_me := Vector3(global_position.x, 0.0, global_position.z)
	var dist: float = flat_me.distance_to(flat_p)
	if _label != null:
		_label.visible = dist < (16.0 if kind == "weapon" else 12.0)

	# Smooth magnet pull when Nano-Radar power-up is active
	if magnet_active and dist < 8.5 and dist > 0.2:
		var pull_dir: Vector3 = (flat_p - flat_me).normalized()
		global_position += pull_dir * minf(dist, delta * 9.5)
		dist = Vector3(global_position.x, 0.0, global_position.z).distance_to(flat_p)

	if dist < 1.25 and absf(player_pos.y - global_position.y) < 1.9:
		return true
	return false


func consume() -> void:
	if _collected:
		return
	_collected = true
	collected.emit(self)
	queue_free()
