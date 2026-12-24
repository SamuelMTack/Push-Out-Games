class_name OrbitCameraRig
extends Node3D
## Smooth Spring-Damped 3D Courtyard Orbit, Zoom & Pan Camera Rig
## with one-click Perspective, Top-Down Zen, and Low Dramatic photography angles
## that dynamically adapt to Small, Medium, Large, Grand, and Winding Path outlines!

var camera: Camera3D
var target_focus := Vector3(0.0, 0.05, 0.15)
var target_yaw: float = 0.24
var target_pitch: float = -0.74
var target_dist: float = 9.4

var _cur_focus := Vector3(0.0, 0.05, 0.15)
var _cur_yaw: float = 0.24
var _cur_pitch: float = -0.74
var _cur_dist: float = 9.4

const MIN_DIST := 3.2
const MIN_PITCH := -1.48
const MAX_PITCH := -0.24

var _max_dist: float = 16.5
var _pan_min_x: float = -5.2
var _pan_max_x: float = 5.2
var _pan_min_z: float = -4.2
var _pan_max_z: float = 4.2
var _garden_center := Vector3(0.0, 0.05, 0.0)
var _garden_span: float = 10.0


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 44.0
	camera.near = 0.1
	camera.far = 120.0
	camera.current = true
	add_child(camera)
	_apply_transform(true)


func set_garden_bounds(bounds: Rect2, frame_now: bool = false) -> void:
	var c: Vector2 = bounds.get_center()
	_garden_center = Vector3(c.x, 0.05, c.y)
	_garden_span = clampf(maxf(bounds.size.x, bounds.size.y * 1.15), 5.0, 20.0)
	_pan_min_x = minf(-4.6, bounds.position.x - 0.6)
	_pan_max_x = maxf(4.6, bounds.end.x + 0.6)
	_pan_min_z = minf(-3.6, bounds.position.y - 0.6)
	_pan_max_z = maxf(3.6, bounds.end.y + 0.6)
	_max_dist = maxf(15.5, _garden_span * 1.55)
	target_dist = clampf(target_dist, MIN_DIST, _max_dist)
	target_focus.x = clampf(target_focus.x, _pan_min_x, _pan_max_x)
	target_focus.z = clampf(target_focus.z, _pan_min_z, _pan_max_z)
	if frame_now:
		frame_garden()


func frame_garden() -> void:
	target_focus = _garden_center + Vector3(0.0, 0.0, 0.12)
	target_dist = clampf(_garden_span * 0.96, 6.2, _max_dist)


func set_preset(preset_id: String) -> void:
	var sc: float = clampf(_garden_span / 10.0, 0.68, 1.68)
	match preset_id:
		"top":
			target_focus = Vector3(_garden_center.x, 0.0, _garden_center.z)
			target_yaw = 0.0
			target_pitch = -1.46
			target_dist = clampf(11.4 * sc, MIN_DIST, _max_dist)
		"low":
			target_focus = Vector3(_garden_center.x, 0.12, _garden_center.z)
			target_yaw = -0.44
			target_pitch = -0.34
			target_dist = clampf(7.5 * sc, MIN_DIST, _max_dist)
		_:
			target_focus = Vector3(_garden_center.x, 0.05, _garden_center.z + 0.15)
			target_yaw = 0.24
			target_pitch = -0.74
			target_dist = clampf(9.5 * sc, MIN_DIST, _max_dist)


func orbit_by(dx: float, dy: float) -> void:
	var sign_y: float = -1.0 if GameSettings.invert_orbit else 1.0
	target_yaw -= dx * 0.0062
	target_pitch = clampf(target_pitch - dy * 0.0056 * sign_y, MIN_PITCH, MAX_PITCH)


func pan_by(dx: float, dy: float) -> void:
	var right := Vector3(cos(_cur_yaw), 0.0, -sin(_cur_yaw))
	var forward := Vector3(-sin(_cur_yaw), 0.0, -cos(_cur_yaw))
	var scale_p: float = _cur_dist * 0.0014
	target_focus -= right * (dx * scale_p)
	target_focus += forward * (dy * scale_p)
	target_focus.x = clampf(target_focus.x, _pan_min_x, _pan_max_x)
	target_focus.z = clampf(target_focus.z, _pan_min_z, _pan_max_z)


func get_current_dist() -> float:
	return _cur_dist


func export_view() -> Dictionary:
	return {
		"yaw": target_yaw,
		"pitch": target_pitch,
		"dist": target_dist,
		"fx": target_focus.x,
		"fy": target_focus.y,
		"fz": target_focus.z,
	}


func import_view(d: Dictionary) -> void:
	target_yaw = float(d.get("yaw", target_yaw))
	target_pitch = clampf(float(d.get("pitch", target_pitch)), MIN_PITCH, MAX_PITCH)
	target_dist = clampf(float(d.get("dist", target_dist)), MIN_DIST, _max_dist)
	target_focus = Vector3(
		clampf(float(d.get("fx", _garden_center.x)), _pan_min_x, _pan_max_x),
		float(d.get("fy", 0.05)),
		clampf(float(d.get("fz", _garden_center.z)), _pan_min_z, _pan_max_z)
	)


func zoom_by(delta_steps: float) -> void:
	target_dist = clampf(target_dist + delta_steps * 0.78, MIN_DIST, _max_dist)


func _process(delta: float) -> void:
	var pan_spd: float = 4.6 * delta
	var right := Vector3(cos(_cur_yaw), 0.0, -sin(_cur_yaw))
	var forward := Vector3(-sin(_cur_yaw), 0.0, -cos(_cur_yaw))
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		target_focus += forward * pan_spd
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		target_focus -= forward * pan_spd
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		target_focus -= right * pan_spd
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		target_focus += right * pan_spd
	target_focus.x = clampf(target_focus.x, _pan_min_x, _pan_max_x)
	target_focus.z = clampf(target_focus.z, _pan_min_z, _pan_max_z)

	var k: float = 1.0 - exp(-10.5 * minf(delta, 0.05))
	_cur_focus = _cur_focus.lerp(target_focus, k)
	_cur_yaw = lerp_angle(_cur_yaw, target_yaw, k)
	_cur_pitch = lerpf(_cur_pitch, target_pitch, k)
	_cur_dist = lerpf(_cur_dist, target_dist, k)
	_apply_transform(false)


func _apply_transform(snap: bool) -> void:
	if snap:
		_cur_focus = target_focus
		_cur_yaw = target_yaw
		_cur_pitch = target_pitch
		_cur_dist = target_dist
	var offset := Vector3(
		cos(_cur_pitch) * sin(_cur_yaw),
		-sin(_cur_pitch),
		cos(_cur_pitch) * cos(_cur_yaw)
	) * _cur_dist
	camera.position = _cur_focus + offset
	camera.look_at(_cur_focus, Vector3.UP)
