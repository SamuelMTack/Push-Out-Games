class_name DungeonWorld
extends Node3D
## Handcrafted 3-Wing Gothic Dungeon for Black Powder Behemoths:
##   - Wing 1: Damp Stone Crypt (Torch Sconces, Moonlight Shafts, Floor Spikes, Fire Brazier,
##             Cracked Masonry Secret Wall -> Armory Relic Alcove)
##   - Hall 1→2: Cobweb-Choked Archway (burn away with Dragon's Breath Pitch!)
##   - Wing 2: Flooded Sewer & Tar Cistern (Sewer Water Channels, Ignitable Crypt Tar Pools,
##             Overhead Chain + Hanging Chandelier trap, Leaping Hounds, Spectral Wraith, Shield Knight, Cultist)
##   - Wing 3: Towering Gothic Keep & Iron Belfry Boss Arena (Moonlight Pillars, 2 Snappable Chandeliers,
##             2 Tar Pools, Flank Spikes & Braziers, Hovering Cultists, & THE IRON BELFRY BEHEMOTH!)

signal boss_awakened(boss: EnemyBillboard)
signal boss_defeated
signal zone_changed(zone_name: String)

var player_ref: PlayerController
var vfx_ref: VfxManager

var _enemies: Array[EnemyBillboard] = []
var _torches: Array[Dictionary] = []
var _hazards_spikes: Array[Vector3] = []
var _hazards_braziers: Array[Vector3] = []
var _tar_pools: Array[Dictionary] = []
var _cobwebs: Array[Dictionary] = []
var _chains: Array[Dictionary] = []
var _pickups: Array[Dictionary] = []
var _hex_orbs: Array[Dictionary] = []

var _boss: EnemyBillboard = null
var _boss_triggered: bool = false
var _last_zone: String = ""
var _hazard_tick: float = 0.0
var _anim_t: float = 0.0

# Shared retro pixel-art materials
var _mat_crypt_wall: StandardMaterial3D
var _mat_crypt_floor: StandardMaterial3D
var _mat_sewer_wall: StandardMaterial3D
var _mat_keep_wall: StandardMaterial3D
var _mat_keep_floor: StandardMaterial3D
var _mat_ceiling: StandardMaterial3D
var _mat_sewer_water: StandardMaterial3D


# =============================================================================
# HELPER CLASS FOR DESTRUCTIBLE CRACKED MASONRY SECRET WALLS
# =============================================================================
class CrackedWallBody:
	extends StaticBody3D
	var world_ref: DungeonWorld
	var broken: bool = false
	var wall_center: Vector3

	func on_shot_hit(dmg_type: String, hit_pos: Vector3) -> void:
		if broken:
			return
		if dmg_type == "buckshot" or dmg_type == "cannon_slug":
			broken = true
			AudioEngine.play("stone_crumble", 0.92, 1.0)
			if world_ref.vfx_ref != null:
				world_ref.vfx_ref.spawn_splinters(wall_center, 28, Color(0.45, 0.42, 0.40))
				world_ref.vfx_ref.spawn_gunsmoke(wall_center, Vector3.LEFT, 10, Color(0.75, 0.72, 0.68, 0.85))
			if world_ref.player_ref != null:
				world_ref.player_ref.combat_callout.emit("💥 SECRET CRYPT MASONRY SHATTERED!", Color(1.0, 0.82, 0.36))
			queue_free()
		else:
			if world_ref.vfx_ref != null:
				world_ref.vfx_ref.spawn_sparks(hit_pos, 10, Color(1.0, 0.68, 0.24), 4.5)
			if world_ref.player_ref != null:
				world_ref.player_ref.combat_callout.emit("CRACKED MASONRY — BLAST WITH IRON BUCKSHOT [1]!", Color(1.0, 0.78, 0.36))


class CobwebWallBody:
	extends StaticBody3D
	var world_ref: DungeonWorld

	func on_shot_hit(dmg_type: String, _hit_pos: Vector3) -> void:
		if dmg_type != "dragon_breath" and world_ref != null and world_ref.player_ref != null:
			world_ref.player_ref.combat_callout.emit("THICK CRYPT COBWEBS — BURN WITH DRAGON'S BREATH PITCH [3]!", Color(1.0, 0.56, 0.20))


func build_dungeon(player: PlayerController, vfx: VfxManager) -> void:
	player_ref = player
	vfx_ref = vfx
	_clear_dungeon()
	_setup_environment()
	_init_materials()

	_build_wing1_crypt()
	_build_hall12_cobweb()
	_build_wing2_sewer()
	_build_hall23_keep_entry()
	_build_wing3_gothic_keep()

	_spawn_all_enemies()
	_spawn_all_pickups()


func _clear_dungeon() -> void:
	for ch in get_children():
		ch.queue_free()
	_enemies.clear()
	_torches.clear()
	_hazards_spikes.clear()
	_hazards_braziers.clear()
	_tar_pools.clear()
	_cobwebs.clear()
	_chains.clear()
	_pickups.clear()
	_hex_orbs.clear()
	_boss = null
	_boss_triggered = false
	_last_zone = ""


func _setup_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025, 0.028, 0.042)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.24, 0.27, 0.38)  # Cool Gothic moonlight fill
	env.ambient_light_energy = 0.58
	env.fog_enabled = true
	env.fog_light_color = Color(0.055, 0.062, 0.088)
	env.fog_density = 0.032
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.14
	we.environment = env
	add_child(we)

	# Subtle silvery moonlight directional wash filtering through Gothic crypt grates & windows
	var moon := DirectionalLight3D.new()
	moon.rotation = Vector3(-0.92, 0.42, 0.0)
	moon.light_color = Color(0.64, 0.76, 1.0)
	moon.light_energy = 0.42
	moon.shadow_enabled = false
	add_child(moon)


func _init_materials() -> void:
	_mat_crypt_wall = SpriteLoader.make_retro_mat("res://assets/textures/crypt_wall.png")
	_mat_crypt_floor = SpriteLoader.make_retro_mat("res://assets/textures/crypt_floor.png")
	_mat_sewer_wall = SpriteLoader.make_retro_mat("res://assets/textures/sewer_wall.png")
	_mat_keep_wall = SpriteLoader.make_retro_mat("res://assets/textures/keep_wall.png")
	_mat_keep_floor = SpriteLoader.make_retro_mat("res://assets/textures/keep_floor.png")
	_mat_ceiling = SpriteLoader.make_retro_mat("res://assets/textures/ceiling_stone.png")
	_mat_sewer_water = SpriteLoader.make_retro_mat("res://assets/textures/sewer_water.png", Vector3(3.0, 6.0, 1.0), true, 0.18, Color(0.55, 0.85, 0.78, 0.84))


func _add_solid_box(center: Vector3, size: Vector3, mat: StandardMaterial3D, tile_size: float = 2.4) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = center

	var cs := CollisionShape3D.new()
	var bsh := BoxShape3D.new()
	bsh.size = size
	cs.shape = bsh
	body.add_child(cs)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m_inst: StandardMaterial3D = mat.duplicate() as StandardMaterial3D
	var u_rep: float = maxf(1.0, maxf(size.x, size.z) / tile_size)
	var v_rep: float = maxf(1.0, (size.y if size.y > 0.6 else minf(size.x, size.z)) / tile_size)
	m_inst.uv1_scale = Vector3(u_rep, v_rep, 1.0)
	mi.material_override = m_inst
	body.add_child(mi)

	add_child(body)
	return body


func _add_torch(pos: Vector3, light_col: Color = Color(1.0, 0.58, 0.22), energy: float = 3.4, rng: float = 11.0) -> void:
	var sp: Sprite3D = SpriteLoader.make_billboard_sprite("res://assets/sprites/torch_sconce.png", 0.026, true, true)
	sp.position = pos
	add_child(sp)

	var lt := OmniLight3D.new()
	lt.position = pos + Vector3(0.0, 0.22, 0.0)
	lt.light_color = light_col
	lt.light_energy = energy
	lt.omni_range = rng
	lt.omni_attenuation = 1.35
	lt.shadow_enabled = false
	add_child(lt)
	_torches.append({"light": lt, "base": energy, "phase": randf_range(0.0, TAU)})


func _add_moonbeam(pos: Vector3, height: float = 5.5, rad_top: float = 0.85, rad_bot: float = 1.95) -> void:
	## Iconic diagonal translucent Gothic moonlight shaft illuminating drifting gunsmoke!
	var cyl := CylinderMesh.new()
	cyl.top_radius = rad_top
	cyl.bottom_radius = rad_bot
	cyl.height = height
	cyl.radial_segments = 12
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_color = Color(0.45, 0.64, 0.96, 0.085)
	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = pos + Vector3(0.0, height * 0.5, 0.0)
	mi.rotation = Vector3(0.16, 0.0, -0.18)
	add_child(mi)

	var pool_l := OmniLight3D.new()
	pool_l.position = pos + Vector3(0.0, 1.4, 0.0)
	pool_l.light_color = Color(0.62, 0.78, 1.0)
	pool_l.light_energy = 1.65
	pool_l.omni_range = 7.5
	pool_l.shadow_enabled = false
	add_child(pool_l)


func _add_spike_trap(pos: Vector3) -> void:
	for ox in [-0.55, 0.55]:
		for oz in [-0.45, 0.45]:
			var sp: Sprite3D = SpriteLoader.make_billboard_sprite("res://assets/sprites/spikes.png", 0.025, false, true)
			sp.position = pos + Vector3(ox, 0.36, oz)
			add_child(sp)
	_hazards_spikes.append(pos)


func _add_fire_brazier(pos: Vector3) -> void:
	var sp: Sprite3D = SpriteLoader.make_billboard_sprite("res://assets/sprites/brazier.png", 0.030, true, true)
	sp.position = pos + Vector3(0.0, 0.72, 0.0)
	add_child(sp)
	var lt := OmniLight3D.new()
	lt.position = pos + Vector3(0.0, 1.25, 0.0)
	lt.light_color = Color(1.0, 0.52, 0.16)
	lt.light_energy = 3.8
	lt.omni_range = 9.5
	lt.shadow_enabled = false
	add_child(lt)
	_torches.append({"light": lt, "base": 3.8, "phase": randf_range(0.0, TAU)})
	_hazards_braziers.append(pos)


func _add_tar_pool(pos: Vector3, radius: float = 2.15) -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2(radius * 2.1, radius * 2.1)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = SpriteLoader.make_retro_mat("res://assets/textures/tar_pool.png", Vector3.ONE, true, 0.0, Color.WHITE)
	mi.position = pos + Vector3(0.0, 0.03, 0.0)
	add_child(mi)
	_tar_pools.append({
		"pos": pos,
		"radius": radius,
		"ignited": false,
		"burn_left": 0.0,
		"light": null,
		"flames": [],
	})


func _add_cobweb_barrier(center: Vector3, width: float, height: float) -> void:
	var body := CobwebWallBody.new()
	body.world_ref = self
	body.collision_layer = 1 | 8
	body.collision_mask = 0
	body.position = center

	var cs := CollisionShape3D.new()
	var bsh := BoxShape3D.new()
	bsh.size = Vector3(width, height, 0.45)
	cs.shape = bsh
	body.add_child(cs)

	var quad := QuadMesh.new()
	quad.size = Vector2(width, height)
	var mat: StandardMaterial3D = SpriteLoader.make_retro_mat("res://assets/textures/cobweb_wall.png", Vector3(2.0, 1.5, 1.0), true, 0.12, Color(0.95, 0.94, 0.90, 0.92))
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = mat
	body.add_child(mi)
	add_child(body)

	_cobwebs.append({"node": body, "pos": center, "burned": false})


func _add_cracked_secret_wall(center: Vector3, size: Vector3) -> void:
	var cw := CrackedWallBody.new()
	cw.world_ref = self
	cw.wall_center = center
	cw.collision_layer = 1 | 8
	cw.collision_mask = 0
	cw.position = center

	var cs := CollisionShape3D.new()
	var bsh := BoxShape3D.new()
	bsh.size = size
	cs.shape = bsh
	cw.add_child(cs)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = SpriteLoader.make_retro_mat("res://assets/textures/cracked_wall.png", Vector3(1.5, 1.5, 1.0), false, 0.25, Color(1.0, 0.95, 0.88))
	cw.add_child(mi)
	add_child(cw)


func _add_hanging_chandelier(xz: Vector2, ceiling_y: float, is_portcullis: bool = false) -> void:
	var hang_y: float = ceiling_y - 1.75
	var chain_y: float = ceiling_y - 0.72

	var chain_sp: Sprite3D = SpriteLoader.make_billboard_sprite("res://assets/sprites/chain_link.png", 0.032, true, true)
	chain_sp.position = Vector3(xz.x, chain_y, xz.y)
	add_child(chain_sp)

	var obj_node := Node3D.new()
	obj_node.position = Vector3(xz.x, hang_y, xz.y)
	add_child(obj_node)

	if is_portcullis:
		var qm := QuadMesh.new(); qm.size = Vector2(3.6, 2.4)
		var pmi := MeshInstance3D.new()
		pmi.mesh = qm
		pmi.material_override = SpriteLoader.make_retro_mat("res://assets/textures/iron_bars.png", Vector3(2.0, 1.0, 1.0), true)
		obj_node.add_child(pmi)
	else:
		var ch_sp: Sprite3D = SpriteLoader.make_billboard_sprite("res://assets/sprites/chandelier.png", 0.044, true, true)
		obj_node.add_child(ch_sp)
		var clt := OmniLight3D.new()
		clt.position = Vector3(0.0, -0.35, 0.0)
		clt.light_color = Color(1.0, 0.72, 0.34)
		clt.light_energy = 3.2
		clt.omni_range = 10.5
		clt.shadow_enabled = false
		obj_node.add_child(clt)
		_torches.append({"light": clt, "base": 3.2, "phase": randf_range(0.0, TAU)})

	_chains.append({
		"chain_node": chain_sp,
		"obj_node": obj_node,
		"chain_pos": Vector3(xz.x, chain_y, xz.y),
		"xz": xz,
		"snapped": false,
		"falling": false,
		"vel_y": 0.0,
		"is_portcullis": is_portcullis,
	})


# =============================================================================
# WING 1: DAMP STONE CRYPT (x: -6..+6, z: -18..+4, h: 4.6m) + SECRET ALCOVE
# =============================================================================
func _build_wing1_crypt() -> void:
	# Floor & vaulted ceiling
	_add_solid_box(Vector3(0.0, -0.25, -7.0), Vector3(12.4, 0.5, 22.4), _mat_crypt_floor, 2.2)
	_add_solid_box(Vector3(0.0, 4.85, -7.0), Vector3(12.4, 0.5, 22.4), _mat_ceiling, 2.5)
	# South wall behind spawn
	_add_solid_box(Vector3(0.0, 2.3, 4.25), Vector3(12.6, 4.8, 0.5), _mat_crypt_wall)
	# West wall
	_add_solid_box(Vector3(-6.25, 2.3, -7.0), Vector3(0.5, 4.8, 22.4), _mat_crypt_wall)
	# East wall split around Secret Cracked Masonry doorway (z = -12.5 .. -8.5)
	_add_solid_box(Vector3(6.25, 2.3, -2.25), Vector3(0.5, 4.8, 12.5), _mat_crypt_wall)
	_add_solid_box(Vector3(6.25, 2.3, -15.25), Vector3(0.5, 4.8, 5.5), _mat_crypt_wall)
	_add_solid_box(Vector3(6.25, 4.15, -10.5), Vector3(0.5, 1.3, 4.0), _mat_crypt_wall)
	# Destructible Cracked Masonry Wall hiding Secret Armory Alcove!
	_add_cracked_secret_wall(Vector3(6.15, 1.75, -10.5), Vector3(0.45, 3.5, 4.0))

	# Secret Armory Alcove (x: +6.0 .. +11.5, z: -13.0 .. -8.0)
	_add_solid_box(Vector3(8.75, -0.25, -10.5), Vector3(5.6, 0.5, 5.4), _mat_crypt_floor)
	_add_solid_box(Vector3(8.75, 4.0, -10.5), Vector3(5.6, 0.5, 5.4), _mat_ceiling)
	_add_solid_box(Vector3(11.65, 1.9, -10.5), Vector3(0.5, 4.2, 5.4), _mat_crypt_wall)
	_add_solid_box(Vector3(8.75, 1.9, -13.15), Vector3(5.8, 4.2, 0.5), _mat_crypt_wall)
	_add_solid_box(Vector3(8.75, 1.9, -7.85), Vector3(5.8, 4.2, 0.5), _mat_crypt_wall)
	_add_torch(Vector3(11.1, 2.3, -10.5), Color(1.0, 0.78, 0.34), 2.8, 8.0)

	# North wall split around Hallway 1→2 entrance (x: -2.5 .. +2.5)
	_add_solid_box(Vector3(-4.25, 2.3, -18.0), Vector3(3.5, 4.8, 0.5), _mat_crypt_wall)
	_add_solid_box(Vector3(4.25, 2.3, -18.0), Vector3(3.5, 4.8, 0.5), _mat_crypt_wall)
	_add_solid_box(Vector3(0.0, 4.35, -18.0), Vector3(5.0, 0.8, 0.5), _mat_crypt_wall)

	# Gothic stone pillars, torches, moonlight shafts & combat traps
	for px in [-3.4, 3.4]:
		for pz in [-2.5, -13.0]:
			_add_solid_box(Vector3(px, 2.3, pz), Vector3(0.95, 4.6, 0.95), _mat_crypt_wall, 1.8)
	_add_torch(Vector3(-5.7, 2.4, -1.0))
	_add_torch(Vector3(5.7, 2.4, -1.0))
	_add_torch(Vector3(-5.7, 2.4, -10.5))
	_add_torch(Vector3(-5.7, 2.4, -16.5))
	_add_torch(Vector3(5.7, 2.4, -16.5))
	_add_moonbeam(Vector3(0.0, 0.0, -4.2), 4.6)
	_add_moonbeam(Vector3(0.0, 0.0, -14.2), 4.6)
	_add_spike_trap(Vector3(-2.6, 0.0, -7.5))
	_add_fire_brazier(Vector3(2.8, 0.0, -7.5))


# =============================================================================
# HALLWAY 1→2: COBWEB-CHOKED ARCHWAY (x: -2.5..+2.5, z: -24..-18)
# =============================================================================
func _build_hall12_cobweb() -> void:
	_add_solid_box(Vector3(0.0, -0.25, -21.0), Vector3(5.4, 0.5, 6.2), _mat_crypt_floor)
	_add_solid_box(Vector3(0.0, 4.2, -21.0), Vector3(5.4, 0.5, 6.2), _mat_ceiling)
	_add_solid_box(Vector3(-2.75, 2.0, -21.0), Vector3(0.5, 4.2, 6.2), _mat_sewer_wall)
	_add_solid_box(Vector3(2.75, 2.0, -21.0), Vector3(0.5, 4.2, 6.2), _mat_sewer_wall)
	_add_cobweb_barrier(Vector3(0.0, 2.0, -20.8), 5.0, 4.0)


# =============================================================================
# WING 2: FLOODED SEWER & TAR CISTERN (x: -7..+7, z: -44..-24, h: 5.2m)
# =============================================================================
func _build_wing2_sewer() -> void:
	_add_solid_box(Vector3(0.0, -0.25, -34.0), Vector3(14.4, 0.5, 20.4), _mat_crypt_floor)
	_add_solid_box(Vector3(0.0, 5.45, -34.0), Vector3(14.4, 0.5, 20.4), _mat_ceiling)
	# South wall around entrance (x: -2.5 .. +2.5)
	_add_solid_box(Vector3(-4.75, 2.6, -24.0), Vector3(4.5, 5.4, 0.5), _mat_sewer_wall)
	_add_solid_box(Vector3(4.75, 2.6, -24.0), Vector3(4.5, 5.4, 0.5), _mat_sewer_wall)
	_add_solid_box(Vector3(0.0, 4.65, -24.0), Vector3(5.0, 1.3, 0.5), _mat_sewer_wall)
	# East & West slimy sewer walls
	_add_solid_box(Vector3(-7.25, 2.6, -34.0), Vector3(0.5, 5.4, 20.4), _mat_sewer_wall)
	_add_solid_box(Vector3(7.25, 2.6, -34.0), Vector3(0.5, 5.4, 20.4), _mat_sewer_wall)
	# North wall around Hall 2→3 exit (x: -2.5 .. +2.5)
	_add_solid_box(Vector3(-4.75, 2.6, -44.0), Vector3(4.5, 5.4, 0.5), _mat_sewer_wall)
	_add_solid_box(Vector3(4.75, 2.6, -44.0), Vector3(4.5, 5.4, 0.5), _mat_sewer_wall)
	_add_solid_box(Vector3(0.0, 4.65, -44.0), Vector3(5.0, 1.3, 0.5), _mat_sewer_wall)

	# Shimmering ankle-deep flooded sewer water along flanking channels!
	for wx in [-4.9, 4.9]:
		var wp := PlaneMesh.new(); wp.size = Vector2(4.0, 19.6)
		var wmi := MeshInstance3D.new()
		wmi.mesh = wp
		wmi.material_override = _mat_sewer_water
		wmi.position = Vector3(wx, 0.06, -34.0)
		add_child(wmi)

	# Sewer arches, flickering torches, ignitable Tar Pools & Snappable Hanging Chandelier!
	for px in [-3.4, 3.4]:
		for pz in [-28.5, -39.5]:
			_add_solid_box(Vector3(px, 2.6, pz), Vector3(0.9, 5.2, 0.9), _mat_sewer_wall, 1.8)
	_add_torch(Vector3(-6.7, 2.5, -27.5), Color(0.96, 0.62, 0.24), 3.0, 10.5)
	_add_torch(Vector3(6.7, 2.5, -27.5), Color(0.96, 0.62, 0.24), 3.0, 10.5)
	_add_torch(Vector3(-6.7, 2.5, -39.5), Color(0.96, 0.62, 0.24), 3.0, 10.5)
	_add_torch(Vector3(6.7, 2.5, -39.5), Color(0.96, 0.62, 0.24), 3.0, 10.5)
	_add_moonbeam(Vector3(0.0, 0.0, -34.0), 5.2, 1.0, 2.2)

	_add_tar_pool(Vector3(-1.4, 0.0, -30.5), 2.2)
	_add_tar_pool(Vector3(1.6, 0.0, -38.0), 2.1)
	_add_hanging_chandelier(Vector2(0.0, -34.5), 5.2, false)
	_add_spike_trap(Vector3(-4.5, 0.0, -34.5))


# =============================================================================
# HALLWAY 2→3: PORTCULLIS GATEWAY TO THE GOTHIC KEEP (x: -2.5..+2.5, z: -50..-44)
# =============================================================================
func _build_hall23_keep_entry() -> void:
	_add_solid_box(Vector3(0.0, -0.25, -47.0), Vector3(5.4, 0.5, 6.2), _mat_keep_floor)
	_add_solid_box(Vector3(0.0, 4.7, -47.0), Vector3(5.4, 0.5, 6.2), _mat_ceiling)
	_add_solid_box(Vector3(-2.75, 2.25, -47.0), Vector3(0.5, 4.6, 6.2), _mat_keep_wall)
	_add_solid_box(Vector3(2.75, 2.25, -47.0), Vector3(0.5, 4.6, 6.2), _mat_keep_wall)
	_add_torch(Vector3(-2.2, 2.4, -46.8))
	_add_torch(Vector3(2.2, 2.4, -46.8))


# =============================================================================
# WING 3: TOWERING GOTHIC KEEP & IRON BELFRY BOSS ARENA (x: -11..+11, z: -74..-50, h: 8.5m)
# =============================================================================
func _build_wing3_gothic_keep() -> void:
	_add_solid_box(Vector3(0.0, -0.25, -62.0), Vector3(22.4, 0.5, 24.4), _mat_keep_floor, 2.6)
	_add_solid_box(Vector3(0.0, 8.75, -62.0), Vector3(22.4, 0.5, 24.4), _mat_ceiling, 3.0)
	# South wall around entrance
	_add_solid_box(Vector3(-6.75, 4.25, -50.0), Vector3(8.5, 8.6, 0.5), _mat_keep_wall)
	_add_solid_box(Vector3(6.75, 4.25, -50.0), Vector3(8.5, 8.6, 0.5), _mat_keep_wall)
	_add_solid_box(Vector3(0.0, 6.5, -50.0), Vector3(5.0, 4.2, 0.5), _mat_keep_wall)
	# North, East & West cathedral walls
	_add_solid_box(Vector3(0.0, 4.25, -74.25), Vector3(22.6, 8.6, 0.5), _mat_keep_wall)
	_add_solid_box(Vector3(-11.25, 4.25, -62.0), Vector3(0.5, 8.6, 24.4), _mat_keep_wall)
	_add_solid_box(Vector3(11.25, 4.25, -62.0), Vector3(0.5, 8.6, 24.4), _mat_keep_wall)

	# 6 Soaring Gothic Cathedral Pillars
	for px in [-6.8, 6.8]:
		for pz in [-55.0, -62.0, -69.0]:
			_add_solid_box(Vector3(px, 4.25, pz), Vector3(1.2, 8.5, 1.2), _mat_keep_wall, 2.2)

	# Flickering Wall Sconces & Dramatic Cathedral Moonlight Beams
	for tz in [-53.0, -62.0, -71.0]:
		_add_torch(Vector3(-10.6, 3.1, tz), Color(1.0, 0.54, 0.18), 4.0, 14.0)
		_add_torch(Vector3(10.6, 3.1, tz), Color(1.0, 0.54, 0.18), 4.0, 14.0)
	_add_moonbeam(Vector3(0.0, 0.0, -62.0), 8.5, 1.4, 3.2)
	_add_moonbeam(Vector3(-5.2, 0.0, -66.5), 8.5, 0.9, 2.2)
	_add_moonbeam(Vector3(5.2, 0.0, -66.5), 8.5, 0.9, 2.2)

	# Environmental Boss Arena Chaos: 2 Snappable Chandeliers, 1 Portcullis Trap, 2 Tar Pools, Braziers & Spikes!
	_add_hanging_chandelier(Vector2(-4.2, -62.0), 7.6, false)
	_add_hanging_chandelier(Vector2(4.2, -62.0), 7.6, false)
	_add_hanging_chandelier(Vector2(0.0, -54.5), 7.2, true)
	_add_tar_pool(Vector3(-3.2, 0.0, -58.5), 2.3)
	_add_tar_pool(Vector3(3.2, 0.0, -66.0), 2.3)
	_add_fire_brazier(Vector3(-8.2, 0.0, -58.5))
	_add_fire_brazier(Vector3(8.2, 0.0, -58.5))
	_add_spike_trap(Vector3(-8.2, 0.0, -65.5))
	_add_spike_trap(Vector3(8.2, 0.0, -65.5))


# =============================================================================
# ENEMY & PICKUP SPAWNING
# =============================================================================
func _spawn_enemy(kind: String, pos: Vector3) -> EnemyBillboard:
	var e := EnemyBillboard.new()
	add_child(e)
	e.setup(kind, pos, player_ref, vfx_ref, self)
	e.enemy_killed.connect(_on_enemy_killed)
	e.spawn_minion_requested.connect(func(mk: String, mp: Vector3) -> void:
		var clamped := Vector3(clampf(mp.x, -8.5, 8.5), mp.y, clampf(mp.z, -72.0, -52.5))
		var m_e: EnemyBillboard = _spawn_enemy(mk, clamped)
		m_e._awake = true
		m_e.state = EnemyBillboard.State.CHASE
	)
	_enemies.append(e)
	return e


func _spawn_all_enemies() -> void:
	# Wing 1: Damp Stone Crypt (2 Ghouls + 1 Tower-Shield Skeleton Knight)
	_spawn_enemy("ghoul", Vector3(-1.8, 0.0, -6.2))
	_spawn_enemy("ghoul", Vector3(2.2, 0.0, -8.6))
	_spawn_enemy("skeleton", Vector3(0.0, 0.0, -14.2))

	# Wing 2: Flooded Sewer (2 Leaping Crypt-Hounds + Spectral Wraith + Shield Knight + Hovering Cultist)
	_spawn_enemy("hound", Vector3(-1.8, 0.0, -29.6))
	_spawn_enemy("hound", Vector3(2.4, 0.0, -32.2))
	_spawn_enemy("wraith", Vector3(-3.2, 1.2, -36.0))
	_spawn_enemy("skeleton", Vector3(0.4, 0.0, -35.2))
	_spawn_enemy("cultist", Vector3(3.4, 2.7, -40.5))

	# Wing 3: Gothic Keep Nave + THE IRON BELFRY BEHEMOTH!
	_spawn_enemy("cultist", Vector3(-5.0, 3.0, -56.5))
	_spawn_enemy("cultist", Vector3(5.0, 3.0, -56.5))
	_boss = _spawn_enemy("boss", Vector3(0.0, 0.0, -68.5))


func _add_pickup(kind: String, pos: Vector3) -> void:
	var path: String = "res://assets/sprites/pickup_ammo.png"
	if kind == "health":
		path = "res://assets/sprites/pickup_health.png"
	elif kind == "relic":
		path = "res://assets/sprites/pickup_relic.png"
	var sp: Sprite3D = SpriteLoader.make_billboard_sprite(path, 0.026, true, true)
	sp.position = pos + Vector3(0.0, 0.55, 0.0)
	add_child(sp)
	_pickups.append({"kind": kind, "node": sp, "pos": pos, "collected": false})


func _spawn_all_pickups() -> void:
	# Wing 1 & Secret Alcove
	_add_pickup("ammo", Vector3(-4.2, 0.0, -16.2))
	_add_pickup("relic", Vector3(9.4, 0.0, -10.5))
	_add_pickup("ammo", Vector3(8.0, 0.0, -9.2))
	# Wing 2 Sewer
	_add_pickup("health", Vector3(-5.2, 0.0, -26.0))
	_add_pickup("ammo", Vector3(5.2, 0.0, -41.5))
	# Pre-Boss Shrine (Hall 2→3)
	_add_pickup("health", Vector3(-1.4, 0.0, -47.2))
	_add_pickup("ammo", Vector3(1.4, 0.0, -47.2))
	# Wing 3 Boss Arena Corner Resupplies
	_add_pickup("ammo", Vector3(-9.2, 0.0, -53.5))
	_add_pickup("health", Vector3(9.2, 0.0, -53.5))
	_add_pickup("ammo", Vector3(-9.2, 0.0, -70.5))
	_add_pickup("health", Vector3(9.2, 0.0, -70.5))


func get_active_enemies() -> Array[EnemyBillboard]:
	return _enemies


func _on_enemy_killed(e: EnemyBillboard) -> void:
	_enemies.erase(e)
	if e == _boss:
		boss_defeated.emit()


# =============================================================================
# INTERACTIVE AMMO PUZZLES (DRAGON'S BREATH, CANNON SLUG CHAINS, HEX ORBS)
# =============================================================================
func apply_dragons_breath_cone(origin: Vector3, fwd: Vector3, max_dist: float) -> void:
	# 1. Burn away Cobweb Walls!
	for cw in _cobwebs:
		if bool(cw["burned"]):
			continue
		var to_w: Vector3 = (cw["pos"] as Vector3) - origin
		if to_w.length() <= max_dist and fwd.dot(to_w.normalized()) > 0.65:
			cw["burned"] = true
			AudioEngine.play("web_burn", 1.0, 1.0)
			if vfx_ref != null:
				vfx_ref.spawn_flame_cone(cw["pos"], Vector3.UP, 18)
				vfx_ref.spawn_light_flash(cw["pos"], Color(1.0, 0.56, 0.16), 6.0, 11.0, 0.65)
			if is_instance_valid(cw["node"]):
				(cw["node"] as Node).queue_free()
			if player_ref != null:
				player_ref.combat_callout.emit("🔥 COBWEB WALL BURNED AWAY — PASSAGE OPEN!", Color(1.0, 0.62, 0.22))

	# 2. Ignite Crypt Tar Pools into blazing floor infernos!
	for tp in _tar_pools:
		if bool(tp["ignited"]):
			continue
		var p_pos: Vector3 = tp["pos"]
		var to_t: Vector3 = (p_pos + Vector3(0.0, 0.3, 0.0)) - origin
		if to_t.length() <= max_dist + 1.5 and fwd.dot(to_t.normalized()) > 0.58:
			_ignite_tar_pool(tp)


func _ignite_tar_pool(tp: Dictionary) -> void:
	tp["ignited"] = true
	tp["burn_left"] = 12.0
	AudioEngine.play("web_burn", 0.86, 1.0)
	var pos: Vector3 = tp["pos"]
	var lt := OmniLight3D.new()
	lt.position = pos + Vector3(0.0, 1.1, 0.0)
	lt.light_color = Color(1.0, 0.48, 0.12)
	lt.light_energy = 5.4
	lt.omni_range = 12.0
	lt.shadow_enabled = false
	add_child(lt)
	tp["light"] = lt
	var fls: Array = []
	for k in range(5):
		var a: float = float(k) * TAU / 5.0
		var r: float = 0.0 if k == 0 else float(tp["radius"]) * 0.55
		var fsp: Sprite3D = SpriteLoader.make_billboard_sprite("res://assets/sprites/fire_puff.png", 0.048, true, true)
		fsp.position = pos + Vector3(cos(a) * r, 0.65, sin(a) * r)
		add_child(fsp)
		fls.append(fsp)
	tp["flames"] = fls
	if player_ref != null:
		player_ref.combat_callout.emit("🔥 CRYPT TAR POOL IGNITED!", Color(1.0, 0.54, 0.18))


func try_snap_chains_in_ray(origin: Vector3, dir: Vector3, max_dist: float) -> void:
	## Snaps overhead iron chains with Heavy Cannon Slugs, dropping heavy chandeliers/portcullis onto enemies!
	for ch in _chains:
		if bool(ch["snapped"]):
			continue
		var cpos: Vector3 = ch["chain_pos"]
		var oc: Vector3 = cpos - origin
		var proj: float = oc.dot(dir)
		if proj < 0.5 or proj > max_dist:
			continue
		var perp_d: float = sqrt(maxf(0.0, oc.length_squared() - proj * proj))
		if perp_d <= 1.25:
			ch["snapped"] = true
			ch["falling"] = true
			ch["vel_y"] = -1.5
			AudioEngine.play("chain_snap", randf_range(0.95, 1.08), 1.0)
			if vfx_ref != null:
				vfx_ref.spawn_sparks(cpos, 24, Color(1.0, 0.82, 0.34), 7.5)
			if is_instance_valid(ch["chain_node"]):
				(ch["chain_node"] as Node).queue_free()
			if player_ref != null:
				var lbl: String = "PORTCULLIS" if bool(ch["is_portcullis"]) else "CHANDELIER"
				player_ref.combat_callout.emit("⛓ IRON CHAIN SNAPPED — %s DROPPING!" % lbl, Color(1.0, 0.84, 0.36))


func spawn_hex_orb(pos: Vector3, dir: Vector3, speed: float, dmg: int, owner_e: EnemyBillboard) -> void:
	var sp: Sprite3D = SpriteLoader.make_billboard_sprite("res://assets/sprites/hex_orb.png", 0.032, true, false)
	sp.position = pos
	add_child(sp)
	_hex_orbs.append({
		"node": sp,
		"vel": dir * speed,
		"dmg": dmg,
		"owner": owner_e,
		"reflected": false,
		"age": 0.0,
	})


# =============================================================================
# LIVE DUNGEON SIMULATION (TORCHES, FALLING CHANDELIERS, TRAPS, ORBS & PICKUPS)
# =============================================================================
func _process(delta: float) -> void:
	_anim_t += delta

	# 1. Flickering Gothic Wall Sconces & Fire Braziers
	for t in _torches:
		var lt: OmniLight3D = t["light"]
		if is_instance_valid(lt):
			var ph: float = float(t["phase"])
			var fl: float = 0.88 + 0.12 * sin(_anim_t * 9.5 + ph) * cos(_anim_t * 5.2 + ph * 1.7)
			lt.light_energy = float(t["base"]) * fl

	# 2. Zone detection & Iron Belfry Behemoth awakening
	if player_ref != null and is_instance_valid(player_ref):
		var pz: float = player_ref.global_position.z
		var z_name: String = "WING I · THE DAMP STONE CRYPT"
		if pz < -49.0:
			z_name = "WING III · THE IRON BELFRY KEEP"
			if not _boss_triggered and pz < -53.0 and _boss != null and is_instance_valid(_boss) and not _boss.is_dead:
				_boss_triggered = true
				_boss.wake_boss()
				boss_awakened.emit(_boss)
		elif pz < -23.0:
			z_name = "WING II · THE FLOODED SEWER & TAR CISTERN"
		if z_name != _last_zone:
			_last_zone = z_name
			zone_changed.emit(z_name)

		# Collect floating 2D pickups
		for pk in _pickups:
			if bool(pk["collected"]):
				continue
			var sp_p: Sprite3D = pk["node"]
			if not is_instance_valid(sp_p):
				continue
			sp_p.position.y = 0.55 + sin(_anim_t * 3.2 + float(sp_p.position.x)) * 0.12
			if player_ref.global_position.distance_to(pk["pos"]) <= 1.55:
				pk["collected"] = true
				sp_p.queue_free()
				var k_str: String = String(pk["kind"])
				if k_str == "health":
					player_ref.add_health(35)
				elif k_str == "relic":
					player_ref.collect_secret_relic()
				else:
					player_ref.add_ammo_crate()

	# 3. Falling Chandeliers & Portcullis Traps (crushes patrols & stuns Boss!)
	for ch in _chains:
		if not bool(ch["falling"]):
			continue
		var onode: Node3D = ch["obj_node"]
		if not is_instance_valid(onode):
			ch["falling"] = false
			continue
		ch["vel_y"] = float(ch["vel_y"]) - 24.0 * delta
		onode.position.y += float(ch["vel_y"]) * delta
		if onode.position.y <= 0.75:
			ch["falling"] = false
			var impact_p := Vector3(onode.position.x, 0.6, onode.position.z)
			AudioEngine.play("chandelier_crash", 0.92, 1.0)
			if vfx_ref != null:
				vfx_ref.spawn_sparks(impact_p, 34, Color(1.0, 0.72, 0.24), 8.5)
				vfx_ref.spawn_gunsmoke(impact_p, Vector3.UP, 14, Color(0.88, 0.86, 0.82, 0.84))
				vfx_ref.spawn_light_flash(impact_p, Color(1.0, 0.66, 0.22), 7.5, 13.0, 0.45)
			# Massive AoE crush + stagger on enemies underneath!
			var hit_cnt: int = 0
			for e in _enemies.duplicate():
				if is_instance_valid(e) and not e.is_dead:
					var d2: float = Vector2(e.global_position.x - impact_p.x, e.global_position.z - impact_p.z).length()
					if d2 <= 4.5:
						var res: Dictionary = e.take_hit(190, "hazard", Vector3.ZERO, e.get_hit_center())
						e.apply_parry_stagger(3.2)
						hit_cnt += 1
						if bool(res.get("killed", false)) and player_ref != null:
							player_ref.stat_kills += 1
			if hit_cnt > 0 and player_ref != null:
				player_ref.combat_callout.emit("💥 CRUSHED %d FOE%s UNDER FALLING IRON!" % [hit_cnt, "S" if hit_cnt != 1 else ""], Color(1.0, 0.84, 0.34))
			onode.queue_free()

	# 4. Ignited Crypt Tar Pools (flicker & burn out after 12s)
	for tp in _tar_pools:
		if not bool(tp["ignited"]):
			continue
		tp["burn_left"] = float(tp["burn_left"]) - delta
		var fls: Array = tp["flames"]
		for k in range(fls.size()):
			var fsp: Sprite3D = fls[k]
			if is_instance_valid(fsp):
				var sc: float = 0.88 + 0.24 * sin(_anim_t * 14.0 + float(k) * 1.4)
				fsp.scale = Vector3(sc, sc * 1.15, 1.0)
		if float(tp["burn_left"]) <= 0.0:
			tp["ignited"] = false
			if is_instance_valid(tp["light"]):
				(tp["light"] as Node).queue_free()
			for fsp2 in fls:
				if is_instance_valid(fsp2):
					(fsp2 as Node).queue_free()
			fls.clear()

	# 5. Periodic Hazard Damage (Enemies blasted into Floor Spikes, Fire Braziers, or Ignited Tar!)
	_hazard_tick += delta
	if _hazard_tick >= 0.35:
		_hazard_tick = 0.0
		for e in _enemies.duplicate():
			if not is_instance_valid(e) or e.is_dead or e.is_flying:
				continue
			var ep: Vector3 = e.global_position
			for sp_p in _hazards_spikes:
				if Vector2(ep.x - sp_p.x, ep.z - sp_p.z).length() <= 1.35:
					var r1: Dictionary = e.take_hit(24, "hazard", Vector3.ZERO, e.get_hit_center())
					if vfx_ref != null:
						vfx_ref.spawn_sparks(e.get_hit_center(), 8, Color(0.95, 0.24, 0.22), 4.5)
					if bool(r1.get("killed", false)) and player_ref != null:
						player_ref.stat_kills += 1
						player_ref.combat_callout.emit("🩸 IMPALED ON CRYPT SPIKES!", Color(0.98, 0.38, 0.34))
			if e.is_dead:
				continue
			for br_p in _hazards_braziers:
				if Vector2(ep.x - br_p.x, ep.z - br_p.z).length() <= 1.35:
					e.ignite_burn(4.0)
					var r2: Dictionary = e.take_hit(18, "hazard", Vector3.ZERO, e.get_hit_center())
					if bool(r2.get("killed", false)) and player_ref != null:
						player_ref.stat_kills += 1
						player_ref.combat_callout.emit("🔥 ROASTED IN FIRE BRAZIER!", Color(1.0, 0.56, 0.18))
			if e.is_dead:
				continue
			for tp2 in _tar_pools:
				if bool(tp2["ignited"]):
					var tpos: Vector3 = tp2["pos"]
					if Vector2(ep.x - tpos.x, ep.z - tpos.z).length() <= float(tp2["radius"]) + 0.35:
						e.ignite_burn(3.5)
						var r3: Dictionary = e.take_hit(20, "hazard", Vector3.ZERO, e.get_hit_center())
						if bool(r3.get("killed", false)) and player_ref != null:
							player_ref.stat_kills += 1

	# 6. Cultist & Boss Hex Orbs (deflectable via Timed Steel Sword Parry!)
	var oi: int = _hex_orbs.size() - 1
	while oi >= 0:
		var orb: Dictionary = _hex_orbs[oi]
		orb["age"] = float(orb["age"]) + delta
		var osp: Sprite3D = orb["node"]
		if not is_instance_valid(osp) or float(orb["age"]) > 4.5:
			if is_instance_valid(osp):
				osp.queue_free()
			_hex_orbs.remove_at(oi)
			oi -= 1
			continue

		osp.position += (orb["vel"] as Vector3) * delta
		var hit_done: bool = false

		if not bool(orb["reflected"]) and player_ref != null and not player_ref.is_dead:
			var p_dist: float = osp.position.distance_to(player_ref.camera.global_position)
			if p_dist <= 1.05:
				if player_ref.is_parry_window_open():
					# Reflect hex orb right back at the Cultist / Boss!
					orb["reflected"] = true
					orb["vel"] = -player_ref.camera.global_transform.basis.z * 22.0
					osp.modulate = Color(1.0, 0.90, 0.42)
					player_ref.trigger_successful_parry(null)
				else:
					player_ref.receive_attack(int(orb["dmg"]), null, false)
					hit_done = true
		elif bool(orb["reflected"]):
			for e2 in _enemies.duplicate():
				if is_instance_valid(e2) and not e2.is_dead and osp.position.distance_to(e2.get_hit_center()) <= e2.hit_radius + 0.45:
					var r_def: Dictionary = e2.take_hit(75, "silver_salt", (orb["vel"] as Vector3).normalized() * 6.0, osp.position)
					if bool(r_def.get("killed", false)) and player_ref != null:
						player_ref.stat_kills += 1
					hit_done = true
					break

		if hit_done:
			if vfx_ref != null:
				vfx_ref.spawn_sparks(osp.position, 14, Color(1.0, 0.35, 0.48), 5.0)
			osp.queue_free()
			_hex_orbs.remove_at(oi)
		oi -= 1
