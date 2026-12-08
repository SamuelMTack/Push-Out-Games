class_name ProjectileEntity
extends Node3D
## High-speed swept-raycast 3D projectile for both player weapons (Plasma Rifle,
## Nova Launcher rockets) and enemy attacks (bolts, frost shards, magma fireballs, boss orbs).

signal hit_enemy(enemy: Node, damage: float, is_crit: bool, hit_pos: Vector3, knockback_dir: Vector3, knockback_force: float)
signal exploded(pos: Vector3, radius: float, damage: float, from_player: bool, color: Color, knockback: float)
signal hit_player(damage: float, source_pos: Vector3, apply_chill: bool)
signal hit_wall(pos: Vector3, normal: Vector3, color: Color)

var from_player: bool = true
var velocity: Vector3 = Vector3.ZERO
var damage: float = 25.0
var splash_radius: float = 0.0
var knockback: float = 4.0
var apply_chill: bool = false
var is_rocket: bool = false
var color: Color = Color("#3CE8FF")
var lifetime: float = 4.5
var _alive: bool = true
var _visual: MeshInstance3D


func setup(
	start_pos: Vector3,
	dir: Vector3,
	speed: float,
	dmg: float,
	p_from_player: bool,
	p_color: Color,
	p_splash: float = 0.0,
	p_knockback: float = 4.0,
	p_is_rocket: bool = false,
	p_chill: bool = false,
	p_scale: float = 1.0
) -> void:
	position = start_pos
	velocity = dir.normalized() * speed
	damage = dmg
	from_player = p_from_player
	color = p_color
	splash_radius = p_splash
	knockback = p_knockback
	is_rocket = p_is_rocket
	apply_chill = p_chill
	if dir.length_squared() > 0.0001:
		look_at_from_position(start_pos, start_pos + dir.normalized(), Vector3.UP)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = p_color.lightened(0.32)

	_visual = MeshInstance3D.new()
	if is_rocket:
		var body := CylinderMesh.new()
		body.top_radius = 0.08 * p_scale
		body.bottom_radius = 0.11 * p_scale
		body.height = 0.56 * p_scale
		_visual.mesh = body
		_visual.rotation.x = PI * 0.5
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color("#2C3240")
		rmat.emission_enabled = true
		rmat.emission = p_color
		rmat.emission_energy_multiplier = 1.4
		_visual.material_override = rmat
		add_child(_visual)

		var tail := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.16 * p_scale
		sm.height = 0.32 * p_scale
		tail.mesh = sm
		tail.material_override = mat
		tail.position = Vector3(0.0, 0.0, 0.28 * p_scale)
		add_child(tail)
	else:
		var sm := SphereMesh.new()
		sm.radius = (0.14 if from_player else 0.17) * p_scale
		sm.height = sm.radius * 2.0
		sm.radial_segments = 8
		sm.rings = 4
		_visual.mesh = sm
		_visual.material_override = mat
		if from_player:
			_visual.scale = Vector3(0.85, 0.85, 2.3)
		add_child(_visual)

		# Soft glowing outer halo shell
		var halo := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = sm.radius * 1.65
		hm.height = hm.radius * 2.0
		hm.radial_segments = 8
		hm.rings = 4
		halo.mesh = hm
		var hmat := StandardMaterial3D.new()
		hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		hmat.albedo_color = Color(p_color.r, p_color.g, p_color.b, 0.36)
		halo.material_override = hmat
		add_child(halo)


func _physics_process(delta: float) -> void:
	if not _alive:
		return
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return

	var prev_pos: Vector3 = global_position
	var next_pos: Vector3 = prev_pos + velocity * delta
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var mask: int = (1 | 4) if from_player else (1 | 2)
	var q := PhysicsRayQueryParameters3D.create(prev_pos, next_pos, mask)
	q.collide_with_areas = false
	var hit: Dictionary = space.intersect_ray(q)

	if not hit.is_empty():
		var hp: Vector3 = hit["position"] as Vector3
		var hn: Vector3 = hit["normal"] as Vector3
		var collider: Object = hit["collider"]
		_alive = false
		if splash_radius > 0.05:
			exploded.emit(hp + hn * 0.15, splash_radius, damage, from_player, color, knockback)
		else:
			if from_player and collider != null and collider.has_method("take_damage"):
				var is_crit: bool = collider.has_method("is_headshot_point") and bool(collider.call("is_headshot_point", hp))
				hit_enemy.emit(collider as Node, damage, is_crit, hp, velocity.normalized(), knockback)
			elif not from_player and collider != null and collider.has_method("apply_damage"):
				hit_player.emit(damage, prev_pos, apply_chill)
			else:
				hit_wall.emit(hp, hn, color)
		queue_free()
		return

	# Gentle proximity check for enemy shots against player torso so grazing feels fair & crisp
	if not from_player:
		var players: Array[Node] = get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			var pl: Node3D = players[0] as Node3D
			var torso: Vector3 = pl.global_position + Vector3(0.0, 1.0, 0.0)
			if next_pos.distance_squared_to(torso) <= 0.42 * 0.42:
				_alive = false
				if splash_radius > 0.05:
					exploded.emit(next_pos, splash_radius, damage, false, color, knockback)
				else:
					hit_player.emit(damage, prev_pos, apply_chill)
				queue_free()
				return

	global_position = next_pos
	if _visual != null and not is_rocket:
		_visual.rotate_z(delta * 9.0)
