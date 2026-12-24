class_name FireSystem
extends Node3D
## Real-Time 3D Fire Physics System for Karesansui 3D Zen Garden.
## - Dynamic oscillating courtyard wind field that physically bends all 3D flames,
##   drifts rising glowing spark embers, and carries soft translucent woodsmoke wisps
## - Dedicated pooled 3D Embers, Smoke Wisps & Steam Puffs (when extinguished by water!)
## - Coordinates water-extinguishing physics, rekindling bursts, and hearth crackle audio

const MAX_EMBERS := 150
const MAX_SMOKE := 84

var wind_xz := Vector2(0.22, 0.08)
var _time: float = 0.0

# Rising glowing spark embers pool
var _ember_mm: MultiMesh
var _ember_mmi: MultiMeshInstance3D
var _ember_pos: Array[Vector3] = []
var _ember_vel: Array[Vector3] = []
var _ember_life: PackedFloat32Array = PackedFloat32Array()
var _ember_max: PackedFloat32Array = PackedFloat32Array()
var _ember_cursor: int = 0
var _ember_active: int = 0

# Rising soft translucent smoke & water-steam puffs pool
var _smoke_mm: MultiMesh
var _smoke_mmi: MultiMeshInstance3D
var _smoke_pos: Array[Vector3] = []
var _smoke_vel: Array[Vector3] = []
var _smoke_life: PackedFloat32Array = PackedFloat32Array()
var _smoke_max: PackedFloat32Array = PackedFloat32Array()
var _smoke_is_steam: PackedByteArray = PackedByteArray()
var _smoke_cursor: int = 0
var _smoke_active: int = 0


func _ready() -> void:
	_build_ember_pool()
	_build_smoke_pool()


func _build_ember_pool() -> void:
	_ember_mm = MultiMesh.new()
	_ember_mm.transform_format = MultiMesh.TRANSFORM_3D
	_ember_mm.use_colors = true
	_ember_mm.instance_count = MAX_EMBERS

	var sp := SphereMesh.new()
	sp.radius = 0.017; sp.height = 0.034; sp.radial_segments = 6; sp.rings = 4
	_ember_mm.mesh = sp

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(1.0, 0.85, 0.45)

	_ember_mmi = MultiMeshInstance3D.new()
	_ember_mmi.multimesh = _ember_mm
	_ember_mmi.material_override = mat
	_ember_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ember_mmi.visible = false
	add_child(_ember_mmi)

	_ember_life.resize(MAX_EMBERS)
	_ember_max.resize(MAX_EMBERS)
	for i in range(MAX_EMBERS):
		_ember_pos.append(Vector3(0.0, -25.0, 0.0))
		_ember_vel.append(Vector3.ZERO)
		_ember_life[i] = 0.0
		_ember_max[i] = 1.0
		_ember_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -25.0, 0.0)))
		_ember_mm.set_instance_color(i, Color(1.0, 0.7, 0.2, 1.0))


func _build_smoke_pool() -> void:
	_smoke_mm = MultiMesh.new()
	_smoke_mm.transform_format = MultiMesh.TRANSFORM_3D
	_smoke_mm.use_colors = true
	_smoke_mm.instance_count = MAX_SMOKE

	var sp := SphereMesh.new()
	sp.radius = 0.095; sp.height = 0.17; sp.radial_segments = 8; sp.rings = 5
	_smoke_mm.mesh = sp

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	_smoke_mmi = MultiMeshInstance3D.new()
	_smoke_mmi.multimesh = _smoke_mm
	_smoke_mmi.material_override = mat
	_smoke_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_smoke_mmi.visible = false
	add_child(_smoke_mmi)

	_smoke_life.resize(MAX_SMOKE)
	_smoke_max.resize(MAX_SMOKE)
	_smoke_is_steam.resize(MAX_SMOKE)
	for i in range(MAX_SMOKE):
		_smoke_pos.append(Vector3(0.0, -25.0, 0.0))
		_smoke_vel.append(Vector3.ZERO)
		_smoke_life[i] = 0.0
		_smoke_max[i] = 1.0
		_smoke_is_steam[i] = 0
		_smoke_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -25.0, 0.0)))
		_smoke_mm.set_instance_color(i, Color(0.55, 0.54, 0.56, 0.0))


func spawn_embers(world_pos: Vector3, count: int = 3, spread: float = 0.14, boost_y: float = 1.0) -> void:
	for _k in range(count):
		var i: int = _ember_cursor
		_ember_cursor = (_ember_cursor + 1) % MAX_EMBERS
		if _ember_life[i] <= 0.0:
			_ember_active += 1
		_ember_pos[i] = world_pos + Vector3(randf_range(-spread, spread), randf_range(0.0, 0.10), randf_range(-spread, spread))
		_ember_vel[i] = Vector3(randf_range(-0.35, 0.35), randf_range(0.85, 1.85) * boost_y, randf_range(-0.35, 0.35))
		var lf: float = randf_range(0.85, 1.95)
		_ember_life[i] = lf
		_ember_max[i] = lf
	if _ember_active > 0:
		_ember_mmi.visible = true


func spawn_smoke(world_pos: Vector3, count: int = 1, is_steam: bool = false, spread: float = 0.12) -> void:
	for _k in range(count):
		var i: int = _smoke_cursor
		_smoke_cursor = (_smoke_cursor + 1) % MAX_SMOKE
		if _smoke_life[i] <= 0.0:
			_smoke_active += 1
		_smoke_pos[i] = world_pos + Vector3(randf_range(-spread, spread), randf_range(0.02, 0.12), randf_range(-spread, spread))
		var vy: float = randf_range(0.75, 1.35) if is_steam else randf_range(0.45, 0.85)
		_smoke_vel[i] = Vector3(randf_range(-0.22, 0.22), vy, randf_range(-0.22, 0.22))
		var lf: float = randf_range(1.1, 1.9) if is_steam else randf_range(1.4, 2.5)
		_smoke_life[i] = lf
		_smoke_max[i] = lf
		_smoke_is_steam[i] = 1 if is_steam else 0
	if _smoke_active > 0:
		_smoke_mmi.visible = true


func _process(delta: float) -> void:
	_time += delta
	# Organic gently gusting Japanese courtyard wind vector
	var gust: float = 0.72 + 0.55 * sin(_time * 0.48) + 0.25 * cos(_time * 1.25)
	var angle: float = 0.42 + 0.55 * sin(_time * 0.21)
	wind_xz = Vector2(cos(angle), sin(angle)) * (0.34 * gust)

	# 1. Simulate buoyant spark embers (skipped completely when idle!)
	if _ember_active > 0:
		for i in range(MAX_EMBERS):
			if _ember_life[i] <= 0.0:
				continue
			_ember_life[i] -= delta
			if _ember_life[i] <= 0.0:
				_ember_active = maxi(0, _ember_active - 1)
				_ember_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -25.0, 0.0)))
				continue
			var frac: float = clampf(_ember_life[i] / _ember_max[i], 0.0, 1.0)
			var swirl_x: float = sin(_time * 6.5 + float(i) * 1.7) * 0.9
			var swirl_z: float = cos(_time * 5.8 + float(i) * 2.3) * 0.9
			_ember_vel[i].x = lerpf(_ember_vel[i].x, wind_xz.x * 1.8 + swirl_x * 0.35, minf(1.0, delta * 3.0))
			_ember_vel[i].z = lerpf(_ember_vel[i].z, wind_xz.y * 1.8 + swirl_z * 0.35, minf(1.0, delta * 3.0))
			_ember_vel[i].y = lerpf(_ember_vel[i].y, 0.65 * frac, minf(1.0, delta * 1.4))
			_ember_pos[i] += _ember_vel[i] * delta

			var sc: float = (0.45 + 0.85 * frac)
			_ember_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), _ember_pos[i]))
			var col := Color(1.0, 0.32 + frac * 0.65, 0.06 + frac * frac * 0.55, 1.0)
			_ember_mm.set_instance_color(i, col)
		if _ember_active == 0:
			_ember_mmi.visible = false

	# 2. Simulate expanding rising smoke wisps & white steam puffs (skipped when idle!)
	if _smoke_active > 0:
		for j in range(MAX_SMOKE):
			if _smoke_life[j] <= 0.0:
				continue
			_smoke_life[j] -= delta
			if _smoke_life[j] <= 0.0:
				_smoke_active = maxi(0, _smoke_active - 1)
				_smoke_mm.set_instance_transform(j, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -25.0, 0.0)))
				continue
			var rem: float = clampf(_smoke_life[j] / _smoke_max[j], 0.0, 1.0)
			var age01: float = 1.0 - rem
			_smoke_vel[j].x = lerpf(_smoke_vel[j].x, wind_xz.x * 1.4, minf(1.0, delta * 2.2))
			_smoke_vel[j].z = lerpf(_smoke_vel[j].z, wind_xz.y * 1.4, minf(1.0, delta * 2.2))
			_smoke_pos[j] += _smoke_vel[j] * delta

			var sc_s: float = 0.55 + age01 * 1.85
			_smoke_mm.set_instance_transform(j, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc_s), _smoke_pos[j]))
			var fade_a: float = sin(rem * PI) * (0.36 if _smoke_is_steam[j] != 0 else 0.20)
			var c_s: Color = Color(0.92, 0.96, 0.98, fade_a) if _smoke_is_steam[j] != 0 else Color(0.45, 0.43, 0.46, fade_a)
			_smoke_mm.set_instance_color(j, c_s)
		if _smoke_active == 0:
			_smoke_mmi.visible = false
