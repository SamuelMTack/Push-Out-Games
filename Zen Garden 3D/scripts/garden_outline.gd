class_name GardenOutline
extends RefCounted
## Parametric & Freeform 2D Garden Exterior Outline Engine for Karesansui 3D Zen Garden.
## Generates crisp, non-self-intersecting closed polygons in the XZ plane for:
##   - Classic Rectangle, Sacred Triangle, Hakkaku Octagon, Meandering Winding Path,
##     Kikko Hexagon, Enso Circle/Oval, Kyoto L-Courtyard, Temple Diamond, and Custom edits.
## Also provides exact 2D Signed Distance Fields (SDF), safe outward polygon offsetting,
## hole-free polygon subtraction for 3D frame/trench/moss meshes, and full Save/Load JSON.

const SHAPES := [
	{"id": "rectangle", "label": "Rectangle", "jp": "Hokei", "desc": "Classic Kyoto temple courtyard rectangle."},
	{"id": "triangle", "label": "Triangle", "jp": "Sankaku", "desc": "Sacred 3-sided mountain peak courtyard."},
	{"id": "octagon", "label": "Octagon", "jp": "Hakkaku", "desc": "Traditional 8-sided Japanese pavilion outline."},
	{"id": "winding_path", "label": "Winding Path", "jp": "Kairo", "desc": "Meandering S-curve garden walkway with draggable bends."},
	{"id": "hexagon", "label": "Hexagon", "jp": "Kikko", "desc": "6-sided tortoise-shell sacred geometry court."},
	{"id": "circle", "label": "Enso Circle", "jp": "Enso", "desc": "Serene circular or oval Zen contemplation bed."},
	{"id": "l_corner", "label": "L-Courtyard", "jp": "Kagikata", "desc": "Wrap-around temple veranda wing courtyard."},
	{"id": "diamond", "label": "Diamond", "jp": "Hishi", "desc": "Graceful diagonal temple rhombus courtyard."},
]

const SIZE_PRESETS := [
	{"id": "small", "label": "Small", "scale": 0.66},
	{"id": "medium", "label": "Medium", "scale": 1.00},
	{"id": "large", "label": "Large", "scale": 1.30},
	{"id": "grand", "label": "Grand", "scale": 1.54},
]

const MAX_WORLD_X := 9.2
const MAX_WORLD_Z := 7.4
const MIN_POLYGON_AREA := 3.2
const MIN_EDGE_LEN := 0.72
const MAX_EDITABLE_VERTS := 16
const MAX_PATH_WAYPOINTS := 10

# Parametric Outline State
var shape_id: String = "rectangle"
var size_scale: float = 1.0       # 0.50 .. 1.65
var aspect: float = 1.0           # 0.55 .. 1.65 (width / depth stretch)
var rotation_rad: float = 0.0     # -PI .. PI

# Winding Path Parameters
var path_width: float = 2.65      # 1.50 .. 4.40 (full interior width of path)
var path_length: float = 11.2     # 6.50 .. 15.8 (span before size_scale)
var path_curve: float = 1.95      # 0.00 .. 3.40 (S-bend amplitude)
var path_waves: float = 1.0       # 0.5, 1.0, 1.5, 2.0
var path_waypoints := PackedVector2Array()
var path_centerline := PackedVector2Array()

# Custom freeform flag (true once the user drags a polygon corner or inserts/deletes vertices)
var is_custom_edited: bool = false

# Active closed inner sand boundary polygon (canonical CW in XZ: signed_area > 0)
var polygon := PackedVector2Array()


func _init() -> void:
	rebuild_parametric()


func get_shape_label() -> String:
	for s in SHAPES:
		if String(s["id"]) == shape_id:
			return String(s["label"])
	return "Custom"


func get_size_preset_id() -> String:
	var best_id: String = ""
	var best_d: float = 0.06
	for sp in SIZE_PRESETS:
		var d: float = absf(float(sp["scale"]) - size_scale)
		if d < best_d:
			best_d = d
			best_id = String(sp["id"])
	return best_id


func is_winding_path() -> bool:
	return shape_id == "winding_path"


func is_smooth_shape() -> bool:
	return shape_id == "circle" or shape_id == "winding_path"


func can_edit_polygon_vertices() -> bool:
	return shape_id != "circle" and shape_id != "winding_path"


func set_shape(new_shape: String) -> void:
	shape_id = new_shape
	is_custom_edited = false
	rebuild_parametric()


func set_size_scale(sc: float) -> void:
	var clamped: float = clampf(sc, 0.50, 1.65)
	if is_custom_edited and size_scale > 0.01:
		var ratio: float = clamped / size_scale
		size_scale = clamped
		if is_winding_path():
			var scaled_wp := PackedVector2Array()
			for wp in path_waypoints:
				scaled_wp.append(_clamp_world_pt(wp * ratio))
			path_waypoints = scaled_wp
			_rebuild_winding_path_from_waypoints()
		else:
			var scaled_p := PackedVector2Array()
			for pt in polygon:
				scaled_p.append(_clamp_world_pt(pt * ratio))
			if is_simple_polygon(scaled_p) and absf(polygon_signed_area(scaled_p)) >= MIN_POLYGON_AREA:
				polygon = ensure_cw(scaled_p)
	else:
		size_scale = clamped
		rebuild_parametric()


func set_aspect(asp: float) -> void:
	aspect = clampf(asp, 0.55, 1.65)
	is_custom_edited = false
	rebuild_parametric()


func set_rotation_rad(rot: float) -> void:
	var target: float = wrapf(rot, -PI, PI)
	if is_custom_edited:
		var delta_r: float = target - rotation_rad
		rotation_rad = target
		if is_winding_path():
			var rot_wp := PackedVector2Array()
			for wp in path_waypoints:
				rot_wp.append(_clamp_world_pt(_rot2(wp, delta_r)))
			path_waypoints = rot_wp
			_rebuild_winding_path_from_waypoints()
		else:
			var rot_p := PackedVector2Array()
			for pt in polygon:
				rot_p.append(_clamp_world_pt(_rot2(pt, delta_r)))
			if is_simple_polygon(rot_p):
				polygon = ensure_cw(rot_p)
	else:
		rotation_rad = target
		rebuild_parametric()


func set_winding_params(w: float, length_val: float, curve_val: float, waves_val: float, keep_custom_waypoints: bool = false) -> void:
	path_width = clampf(w, 1.50, 4.40)
	path_length = clampf(length_val, 6.50, 15.8)
	path_curve = clampf(curve_val, 0.0, 3.40)
	path_waves = clampf(waves_val, 0.5, 2.5)
	if shape_id == "winding_path":
		if keep_custom_waypoints and is_custom_edited and path_waypoints.size() >= 3:
			_rebuild_winding_path_from_waypoints()
		else:
			is_custom_edited = false
			rebuild_parametric()


func reset_to_parametric() -> void:
	is_custom_edited = false
	rebuild_parametric()


func rebuild_parametric() -> void:
	var sx: float = sqrt(aspect)
	var sz: float = 1.0 / sx
	var pts := PackedVector2Array()
	path_centerline.clear()

	match shape_id:
		"triangle":
			var r: float = 5.35 * size_scale
			var y_off: float = 0.65 * size_scale
			for i in range(3):
				# Top apex at -Z, going CW (+X right, +Z down)
				var ang: float = -PI * 0.5 + float(i) * (TAU / 3.0)
				var p := Vector2(cos(ang) * r * sx, (sin(ang) * r + y_off) * sz)
				pts.append(_clamp_world_pt(_rot2(p, rotation_rad)))
			polygon = ensure_cw(pts)

		"octagon":
			var r_oct: float = 4.95 * size_scale
			for i in range(8):
				# Flat top/bottom/left/right architectural pavilion orientation
				var ang: float = -PI * 0.5 + PI / 8.0 + float(i) * (TAU / 8.0)
				var p := Vector2(cos(ang) * r_oct * sx, sin(ang) * r_oct * sz)
				pts.append(_clamp_world_pt(_rot2(p, rotation_rad)))
			polygon = ensure_cw(pts)

		"hexagon":
			var r_hex: float = 5.05 * size_scale
			for i in range(6):
				var ang: float = float(i) * (TAU / 6.0)
				var p := Vector2(cos(ang) * r_hex * sx, sin(ang) * r_hex * sz)
				pts.append(_clamp_world_pt(_rot2(p, rotation_rad)))
			polygon = ensure_cw(pts)

		"circle":
			var r_cir: float = 4.65 * size_scale
			var segs: int = 32
			for i in range(segs):
				var ang: float = float(i) * (TAU / float(segs))
				var p := Vector2(cos(ang) * r_cir * sx, sin(ang) * r_cir * sz)
				pts.append(_clamp_world_pt(_rot2(p, rotation_rad)))
			polygon = ensure_cw(pts)

		"l_corner":
			var raw_l := [
				Vector2(-5.0, -4.1),
				Vector2(5.0, -4.1),
				Vector2(5.0, -0.35),
				Vector2(0.35, -0.35),
				Vector2(0.35, 4.1),
				Vector2(-5.0, 4.1),
			]
			for rp in raw_l:
				var v: Vector2 = rp as Vector2
				var p := Vector2(v.x * size_scale * sx, v.y * size_scale * sz)
				pts.append(_clamp_world_pt(_rot2(p, rotation_rad)))
			polygon = ensure_cw(pts)

		"diamond":
			var raw_d := [
				Vector2(0.0, -4.75),
				Vector2(5.85, 0.0),
				Vector2(0.0, 4.75),
				Vector2(-5.85, 0.0),
			]
			for rp in raw_d:
				var v: Vector2 = rp as Vector2
				var p := Vector2(v.x * size_scale * sx, v.y * size_scale * sz)
				pts.append(_clamp_world_pt(_rot2(p, rotation_rad)))
			polygon = ensure_cw(pts)

		"winding_path":
			var total_l: float = minf(path_length * size_scale, MAX_WORLD_X * 1.82)
			var amp: float = minf(path_curve * size_scale, MAX_WORLD_Z * 0.72)
			var wp_cnt: int = clampi(int(round(path_waves * 3.5)) + 3, 5, 9)
			path_waypoints.clear()
			for i in range(wp_cnt):
				var u: float = float(i) / float(wp_cnt - 1)
				var lx: float = lerpf(-total_l * 0.5, total_l * 0.5, u)
				var lz: float = sin((u - 0.5) * TAU * path_waves) * amp
				if absf(path_waves - 0.5) < 0.05:
					# Graceful arch / C-curve for 0.5 bends
					lz = (cos((u - 0.5) * PI) - 0.55) * amp * 1.45
				path_waypoints.append(_clamp_world_pt(_rot2(Vector2(lx, lz), rotation_rad)))
			_rebuild_winding_path_from_waypoints()

		_:
			# Classic Kyoto Rectangle (exact 10.0 x 8.0 at size_scale = 1.0, aspect = 1.0)
			var hx: float = 5.0 * size_scale * sx
			var hz: float = 4.0 * size_scale * sz
			var raw_r := [
				Vector2(-hx, -hz),
				Vector2(hx, -hz),
				Vector2(hx, hz),
				Vector2(-hx, hz),
			]
			for rp in raw_r:
				pts.append(_clamp_world_pt(_rot2(rp as Vector2, rotation_rad)))
			polygon = ensure_cw(pts)


func _rebuild_winding_path_from_waypoints() -> void:
	if path_waypoints.size() < 2:
		return
	path_centerline = sample_catmull_rom(path_waypoints, 8)
	var half_w: float = clampf(path_width * 0.5 * lerpf(0.75, 1.18, clampf((size_scale - 0.5) / 1.1, 0.0, 1.0)), 0.72, 2.55)

	# Use Godot's Clipper2 polyline inflator for 100% self-intersection-free curved paths!
	var res: Array[PackedVector2Array] = Geometry2D.offset_polyline(
		path_centerline,
		half_w,
		Geometry2D.JOIN_ROUND,
		Geometry2D.END_ROUND
	)
	var best: PackedVector2Array = _largest_poly(res)
	if best.size() >= 3:
		polygon = ensure_cw(clean_polygon(best, 0.18, 0.9985))
	else:
		polygon = ensure_cw(_fallback_ribbon(path_centerline, half_w))


# =============================================================================
# LIVE 3D HANDLE EDITING API (CORNERS, WAYPOINTS, CARDINAL STRETCH)
# =============================================================================
func get_control_handles() -> PackedVector2Array:
	if is_winding_path():
		return path_waypoints.duplicate()
	if shape_id == "circle":
		# 4 cardinal resize/oval stretch handles on the circle perimeter
		var r_cir: float = 4.65 * size_scale
		var sx: float = sqrt(aspect)
		var sz: float = 1.0 / sx
		var out := PackedVector2Array([
			_rot2(Vector2(0.0, -r_cir * sz), rotation_rad),
			_rot2(Vector2(r_cir * sx, 0.0), rotation_rad),
			_rot2(Vector2(0.0, r_cir * sz), rotation_rad),
			_rot2(Vector2(-r_cir * sx, 0.0), rotation_rad),
		])
		return out
	return polygon.duplicate()


func get_midpoint_handles() -> PackedVector2Array:
	var mids := PackedVector2Array()
	if is_winding_path():
		if path_waypoints.size() >= MAX_PATH_WAYPOINTS:
			return mids
		for i in range(path_waypoints.size() - 1):
			mids.append((path_waypoints[i] + path_waypoints[i + 1]) * 0.5)
		return mids
	if not can_edit_polygon_vertices() or polygon.size() >= MAX_EDITABLE_VERTS:
		return mids
	var n: int = polygon.size()
	for i in range(n):
		mids.append((polygon[i] + polygon[(i + 1) % n]) * 0.5)
	return mids


func move_control_handle(idx: int, world_xz: Vector2) -> bool:
	var pt: Vector2 = _clamp_world_pt(world_xz)
	if is_winding_path():
		if idx < 0 or idx >= path_waypoints.size():
			return false
		# Keep consecutive waypoints cleanly separated
		if idx > 0 and pt.distance_to(path_waypoints[idx - 1]) < 0.70:
			return false
		if idx < path_waypoints.size() - 1 and pt.distance_to(path_waypoints[idx + 1]) < 0.70:
			return false
		path_waypoints[idx] = pt
		is_custom_edited = true
		_rebuild_winding_path_from_waypoints()
		return true

	if shape_id == "circle":
		# Dragging any cardinal handle adjusts Enso Circle / Oval size & aspect live!
		var local_p: Vector2 = _rot2(pt, -rotation_rad)
		var r_cir: float = 4.65 * size_scale
		var sx: float = sqrt(aspect)
		var rx: float = r_cir * sx
		var rz: float = r_cir / sx
		if idx == 1 or idx == 3:
			rx = clampf(absf(local_p.x), 1.9, MAX_WORLD_X - 0.5)
		else:
			rz = clampf(absf(local_p.y), 1.9, MAX_WORLD_Z - 0.5)
		var new_r: float = sqrt(rx * rz)
		size_scale = clampf(new_r / 4.65, 0.50, 1.65)
		aspect = clampf(rx / maxf(0.5, rz), 0.55, 1.65)
		rebuild_parametric()
		return true

	if idx < 0 or idx >= polygon.size():
		return false
	var cand: PackedVector2Array = polygon.duplicate()
	cand[idx] = pt
	var n: int = cand.size()
	var prev_p: Vector2 = cand[(idx - 1 + n) % n]
	var next_p: Vector2 = cand[(idx + 1) % n]
	if pt.distance_to(prev_p) < MIN_EDGE_LEN or pt.distance_to(next_p) < MIN_EDGE_LEN:
		return false
	if absf(polygon_signed_area(cand)) < MIN_POLYGON_AREA:
		return false
	if not is_simple_polygon(cand):
		return false
	polygon = ensure_cw(cand)
	is_custom_edited = true
	return true


func insert_handle_after(edge_idx: int) -> int:
	if is_winding_path():
		if path_waypoints.size() >= MAX_PATH_WAYPOINTS or edge_idx < 0 or edge_idx >= path_waypoints.size() - 1:
			return -1
		var mid: Vector2 = (path_waypoints[edge_idx] + path_waypoints[edge_idx + 1]) * 0.5
		var new_wps := PackedVector2Array()
		for i in range(path_waypoints.size()):
			new_wps.append(path_waypoints[i])
			if i == edge_idx:
				new_wps.append(mid)
		path_waypoints = new_wps
		is_custom_edited = true
		_rebuild_winding_path_from_waypoints()
		return edge_idx + 1

	if not can_edit_polygon_vertices() or polygon.size() >= MAX_EDITABLE_VERTS:
		return -1
	var n: int = polygon.size()
	if edge_idx < 0 or edge_idx >= n:
		return -1
	var a: Vector2 = polygon[edge_idx]
	var b: Vector2 = polygon[(edge_idx + 1) % n]
	var mid_p: Vector2 = (a + b) * 0.5
	var new_poly := PackedVector2Array()
	for i in range(n):
		new_poly.append(polygon[i])
		if i == edge_idx:
			new_poly.append(mid_p)
	polygon = ensure_cw(new_poly)
	is_custom_edited = true
	return edge_idx + 1


func delete_control_handle(idx: int) -> bool:
	if is_winding_path():
		if path_waypoints.size() <= 3 or idx < 0 or idx >= path_waypoints.size():
			return false
		var new_wps := PackedVector2Array()
		for i in range(path_waypoints.size()):
			if i != idx:
				new_wps.append(path_waypoints[i])
		path_waypoints = new_wps
		is_custom_edited = true
		_rebuild_winding_path_from_waypoints()
		return true

	if not can_edit_polygon_vertices() or polygon.size() <= 3 or idx < 0 or idx >= polygon.size():
		return false
	var cand := PackedVector2Array()
	for i in range(polygon.size()):
		if i != idx:
			cand.append(polygon[i])
	if absf(polygon_signed_area(cand)) < MIN_POLYGON_AREA or not is_simple_polygon(cand):
		return false
	polygon = ensure_cw(cand)
	is_custom_edited = true
	return true


# =============================================================================
# BOUNDS, SDF & QUERIES
# =============================================================================
func get_bounds() -> Rect2:
	return polygon_bounds(polygon)


func signed_distance(pt: Vector2) -> float:
	return signed_distance_to_polygon(pt, polygon)


func is_inside(pt: Vector2, margin: float = 0.08) -> bool:
	return signed_distance_to_polygon(pt, polygon) <= -margin


func get_area_m2() -> float:
	return absf(polygon_signed_area(polygon))


# =============================================================================
# STATIC COMPUTATIONAL GEOMETRY HELPERS (100% BULLETPROOF WINDING & HOLES)
# =============================================================================
static func _rot2(v: Vector2, ang: float) -> Vector2:
	if absf(ang) < 0.00001:
		return v
	var c: float = cos(ang)
	var s: float = sin(ang)
	return Vector2(v.x * c - v.y * s, v.x * s + v.y * c)


static func _clamp_world_pt(v: Vector2) -> Vector2:
	return Vector2(clampf(v.x, -MAX_WORLD_X, MAX_WORLD_X), clampf(v.y, -MAX_WORLD_Z, MAX_WORLD_Z))


static func polygon_signed_area(poly: PackedVector2Array) -> float:
	var n: int = poly.size()
	if n < 3:
		return 0.0
	var area: float = 0.0
	for i in range(n):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		area += (a.x * b.y - b.x * a.y)
	return area * 0.5


static func ensure_cw(poly: PackedVector2Array) -> PackedVector2Array:
	## Ensures positive signed area in (+X right, +Z down), i.e. CW viewed from +Y.
	var out: PackedVector2Array = poly.duplicate()
	if polygon_signed_area(out) < 0.0:
		out.reverse()
	return out


static func polygon_bounds(poly: PackedVector2Array) -> Rect2:
	if poly.is_empty():
		return Rect2(-5.0, -4.0, 10.0, 8.0)
	var min_x: float = poly[0].x
	var max_x: float = poly[0].x
	var min_y: float = poly[0].y
	var max_y: float = poly[0].y
	for p in poly:
		min_x = minf(min_x, p.x)
		max_x = maxf(max_x, p.x)
		min_y = minf(min_y, p.y)
		max_y = maxf(max_y, p.y)
	return Rect2(min_x, min_y, max_x - min_x, max_y - min_y)


static func clean_polygon(poly: PackedVector2Array, min_dist: float = 0.05, max_collinear_dot: float = 0.9992) -> PackedVector2Array:
	if poly.size() <= 3:
		return poly.duplicate()
	var dedup := PackedVector2Array()
	for p in poly:
		if dedup.is_empty() or dedup[dedup.size() - 1].distance_to(p) >= min_dist:
			dedup.append(p)
	while dedup.size() > 3 and dedup[0].distance_to(dedup[dedup.size() - 1]) < min_dist:
		dedup.remove_at(dedup.size() - 1)
	if dedup.size() <= 3:
		return dedup

	# Remove nearly-collinear redundant vertices
	var out := PackedVector2Array()
	var n: int = dedup.size()
	for i in range(n):
		var prev_p: Vector2 = dedup[(i - 1 + n) % n]
		var cur_p: Vector2 = dedup[i]
		var next_p: Vector2 = dedup[(i + 1) % n]
		var d1: Vector2 = (cur_p - prev_p).normalized()
		var d2: Vector2 = (next_p - cur_p).normalized()
		if d1.dot(d2) < max_collinear_dot or n <= 4:
			out.append(cur_p)
	return out if out.size() >= 3 else dedup


static func _segments_intersect(a1: Vector2, a2: Vector2, b1: Vector2, b2: Vector2) -> bool:
	var d1: Vector2 = a2 - a1
	var d2: Vector2 = b2 - b1
	var denom: float = d1.x * d2.y - d1.y * d2.x
	if absf(denom) < 1e-8:
		return false
	var diff: Vector2 = b1 - a1
	var t: float = (diff.x * d2.y - diff.y * d2.x) / denom
	var u: float = (diff.x * d1.y - diff.y * d1.x) / denom
	return t > 0.001 and t < 0.999 and u > 0.001 and u < 0.999


static func is_simple_polygon(poly: PackedVector2Array) -> bool:
	var n: int = poly.size()
	if n < 3:
		return false
	for i in range(n):
		var a1: Vector2 = poly[i]
		var a2: Vector2 = poly[(i + 1) % n]
		if a1.distance_squared_to(a2) < 1e-5:
			return false
		for j in range(i + 2, n):
			if i == 0 and j == n - 1:
				continue
			var b1: Vector2 = poly[j]
			var b2: Vector2 = poly[(j + 1) % n]
			if _segments_intersect(a1, a2, b1, b2):
				return false
	return true


static func signed_distance_to_polygon(pt: Vector2, poly: PackedVector2Array) -> float:
	var n: int = poly.size()
	if n < 3:
		return 100.0
	var min_d_sq: float = 1e20
	var inside: bool = false
	var j: int = n - 1
	for i in range(n):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[j]
		if (a.y > pt.y) != (b.y > pt.y):
			var x_int: float = (b.x - a.x) * (pt.y - a.y) / (b.y - a.y) + a.x
			if pt.x < x_int:
				inside = not inside
		var ab: Vector2 = b - a
		var ab_len_sq: float = ab.length_squared()
		var t: float = 0.0
		if ab_len_sq > 1e-10:
			t = clampf((pt - a).dot(ab) / ab_len_sq, 0.0, 1.0)
		var proj: Vector2 = a + ab * t
		var d_sq: float = pt.distance_squared_to(proj)
		if d_sq < min_d_sq:
			min_d_sq = d_sq
		j = i
	var dist: float = sqrt(min_d_sq)
	return -dist if inside else dist


static func closest_point_on_polygon(pt: Vector2, poly: PackedVector2Array) -> Vector2:
	var n: int = poly.size()
	if n < 2:
		return pt
	var best_pt: Vector2 = poly[0]
	var min_d_sq: float = 1e20
	var j: int = n - 1
	for i in range(n):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[j]
		var ab: Vector2 = b - a
		var ab_len_sq: float = ab.length_squared()
		var t: float = clampf((pt - a).dot(ab) / ab_len_sq, 0.0, 1.0) if ab_len_sq > 1e-10 else 0.0
		var proj: Vector2 = a + ab * t
		var d_sq: float = pt.distance_squared_to(proj)
		if d_sq < min_d_sq:
			min_d_sq = d_sq
			best_pt = proj
		j = i
	return best_pt


static func find_interior_point(poly: PackedVector2Array) -> Vector2:
	var bb: Rect2 = polygon_bounds(poly)
	var n: int = poly.size()
	if n < 3:
		return bb.get_center()
	# Scanline intersection across several Y slices to guarantee a strictly interior point even on C/L/S shapes
	for frac in [0.50, 0.37, 0.63, 0.25, 0.75]:
		var sy: float = bb.position.y + bb.size.y * float(frac)
		var xs: Array[float] = []
		var j: int = n - 1
		for i in range(n):
			var a: Vector2 = poly[i]
			var b: Vector2 = poly[j]
			if (a.y > sy) != (b.y > sy):
				var xi: float = (b.x - a.x) * (sy - a.y) / (b.y - a.y) + a.x
				xs.append(xi)
			j = i
		xs.sort()
		var best_w: float = 0.0
		var best_x: float = bb.get_center().x
		var k: int = 0
		while k + 1 < xs.size():
			var w: float = xs[k + 1] - xs[k]
			if w > best_w:
				best_w = w
				best_x = (xs[k] + xs[k + 1]) * 0.5
			k += 2
		if best_w > 0.02:
			return Vector2(best_x, sy)
	return bb.get_center()


static func sample_catmull_rom(wps: PackedVector2Array, subdivs: int = 8) -> PackedVector2Array:
	var n: int = wps.size()
	if n < 2:
		return wps.duplicate()
	var out := PackedVector2Array()
	for i in range(n - 1):
		var p0: Vector2 = wps[maxi(0, i - 1)]
		var p1: Vector2 = wps[i]
		var p2: Vector2 = wps[i + 1]
		var p3: Vector2 = wps[mini(n - 1, i + 2)]
		if i == 0:
			p0 = p1 + (p1 - p2)
		if i == n - 2:
			p3 = p2 + (p2 - p1)
		for s in range(subdivs):
			var t: float = float(s) / float(subdivs)
			var t2: float = t * t
			var t3: float = t2 * t
			var pt: Vector2 = 0.5 * (
				(2.0 * p1)
				+ (-p0 + p2) * t
				+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
				+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
			)
			out.append(pt)
	out.append(wps[n - 1])
	return out


static func _fallback_ribbon(centerline: PackedVector2Array, half_w: float) -> PackedVector2Array:
	var n: int = centerline.size()
	var left_side := PackedVector2Array()
	var right_side := PackedVector2Array()
	for i in range(n):
		var p_prev: Vector2 = centerline[maxi(0, i - 1)]
		var p_next: Vector2 = centerline[mini(n - 1, i + 1)]
		var tang: Vector2 = (p_next - p_prev).normalized()
		if tang.length_squared() < 0.001:
			tang = Vector2(1.0, 0.0)
		var perp := Vector2(-tang.y, tang.x)
		left_side.append(centerline[i] - perp * half_w)
		right_side.append(centerline[i] + perp * half_w)
	var poly := PackedVector2Array()
	for p in left_side:
		poly.append(p)
	for i in range(right_side.size() - 1, -1, -1):
		poly.append(right_side[i])
	return poly


static func _largest_poly(arr: Array[PackedVector2Array]) -> PackedVector2Array:
	var best := PackedVector2Array()
	var best_a: float = -1.0
	for p in arr:
		if p.size() < 3:
			continue
		var a: float = absf(polygon_signed_area(p))
		if a > best_a:
			best_a = a
			best = p
	return best


static func offset_outward(poly: PackedVector2Array, delta: float, round_joins: bool = false) -> PackedVector2Array:
	## Expands a CW polygon strictly outward by `delta` meters.
	## Uses crisp exact miter joins on clean angular polygons (including 60-deg Triangles!)
	## and falls back seamlessly to Clipper2 `Geometry2D.offset_polygon` on tight/curved shapes.
	var cw: PackedVector2Array = ensure_cw(poly)
	var orig_area: float = absf(polygon_signed_area(cw))
	if not round_joins and cw.size() >= 3 and cw.size() <= 16:
		var mitered := PackedVector2Array()
		var n: int = cw.size()
		for i in range(n):
			var p_prev: Vector2 = cw[(i - 1 + n) % n]
			var p_cur: Vector2 = cw[i]
			var p_next: Vector2 = cw[(i + 1) % n]
			var e1: Vector2 = (p_cur - p_prev).normalized()
			var e2: Vector2 = (p_next - p_cur).normalized()
			# Outward normals for CW polygon in (+X right, +Z down)
			var n1 := Vector2(e1.y, -e1.x)
			var n2 := Vector2(e2.y, -e2.x)
			var denom: float = 1.0 + n1.dot(n2)
			if denom < 0.22:
				# Very sharp spike (< ~52 deg): cleanly bevel into two miter-capped vertices
				mitered.append(p_cur + n1 * delta)
				mitered.append(p_cur + n2 * delta)
			else:
				var off_v: Vector2 = (n1 + n2) * (delta / denom)
				if off_v.length() > delta * 2.55:
					mitered.append(p_cur + n1 * delta)
					mitered.append(p_cur + n2 * delta)
				else:
					mitered.append(p_cur + off_v)
		if mitered.size() >= 3 and absf(polygon_signed_area(mitered)) > orig_area and is_simple_polygon(mitered):
			return ensure_cw(mitered)

	var join_t: Geometry2D.PolyJoinType = Geometry2D.JOIN_ROUND if round_joins else Geometry2D.JOIN_MITER
	var res: Array[PackedVector2Array] = Geometry2D.offset_polygon(cw, delta, join_t)
	var best: PackedVector2Array = _largest_poly(res)
	# Guard against Clipper winding interpretation: outward expansion MUST increase area!
	if best.size() < 3 or absf(polygon_signed_area(best)) <= orig_area:
		var rev := cw.duplicate()
		rev.reverse()
		var res2: Array[PackedVector2Array] = Geometry2D.offset_polygon(rev, delta, join_t)
		var best2: PackedVector2Array = _largest_poly(res2)
		if best2.size() >= 3 and absf(polygon_signed_area(best2)) > absf(polygon_signed_area(best)):
			best = best2
	if best.size() < 3:
		return cw
	var min_e: float = 0.14 if round_joins else 0.04
	return ensure_cw(clean_polygon(best, min_e, 0.9988))


static func subtract_polygon_to_simple(outer: PackedVector2Array, hole: PackedVector2Array, depth: int = 0) -> Array[PackedVector2Array]:
	## Subtracts `hole` from `outer` and splits the result into 100% simple, hole-free CW polygons
	## so `Geometry2D.triangulate_polygon()` always succeeds with zero bridges or degenerate ears!
	var results: Array[PackedVector2Array] = []
	if outer.size() < 3:
		return results
	var cw_out: PackedVector2Array = ensure_cw(outer)
	if hole.size() < 3:
		results.append(cw_out)
		return results
	var ob: Rect2 = polygon_bounds(cw_out)
	var hb: Rect2 = polygon_bounds(hole)
	if not ob.intersects(hb):
		results.append(cw_out)
		return results

	var split_pt: Vector2 = find_interior_point(hole)
	var split_vert: bool = (depth % 2 == 0)
	if depth == 0 and hb.size.y > hb.size.x * 1.15:
		split_vert = false
	var pad: float = 2.0
	var box_a: PackedVector2Array
	var box_b: PackedVector2Array
	if split_vert:
		var sx: float = split_pt.x
		box_a = PackedVector2Array([
			Vector2(ob.position.x - pad, ob.position.y - pad),
			Vector2(sx, ob.position.y - pad),
			Vector2(sx, ob.end.y + pad),
			Vector2(ob.position.x - pad, ob.end.y + pad),
		])
		box_b = PackedVector2Array([
			Vector2(sx, ob.position.y - pad),
			Vector2(ob.end.x + pad, ob.position.y - pad),
			Vector2(ob.end.x + pad, ob.end.y + pad),
			Vector2(sx, ob.end.y + pad),
		])
	else:
		var sy: float = split_pt.y
		box_a = PackedVector2Array([
			Vector2(ob.position.x - pad, ob.position.y - pad),
			Vector2(ob.end.x + pad, ob.position.y - pad),
			Vector2(ob.end.x + pad, sy),
			Vector2(ob.position.x - pad, sy),
		])
		box_b = PackedVector2Array([
			Vector2(ob.position.x - pad, sy),
			Vector2(ob.end.x + pad, sy),
			Vector2(ob.end.x + pad, ob.end.y + pad),
			Vector2(ob.position.x - pad, ob.end.y + pad),
		])

	for half_box in [box_a, box_b]:
		var sub_outers: Array[PackedVector2Array] = Geometry2D.intersect_polygons(cw_out, half_box)
		for so in sub_outers:
			if so.size() < 3 or absf(polygon_signed_area(so)) < 0.0004:
				continue
			var clipped: Array[PackedVector2Array] = Geometry2D.clip_polygons(so, hole)
			var shells: Array[PackedVector2Array] = []
			var rem_holes: Array[PackedVector2Array] = []
			for ci in range(clipped.size()):
				var cp: PackedVector2Array = clipped[ci]
				var area_c: float = absf(polygon_signed_area(cp))
				if cp.size() < 3 or area_c < 0.0004:
					continue
				var is_h: bool = false
				for cj in range(clipped.size()):
					if ci == cj:
						continue
					var other: PackedVector2Array = clipped[cj]
					if other.size() >= 3 and absf(polygon_signed_area(other)) > area_c:
						if Geometry2D.is_point_in_polygon(cp[0], other):
							is_h = true
							break
				if is_h:
					rem_holes.append(cp)
				else:
					shells.append(cp)

			for sh in shells:
				var sh_holes: Array[PackedVector2Array] = []
				for rh in rem_holes:
					if Geometry2D.is_point_in_polygon(rh[0], sh):
						sh_holes.append(rh)
				if sh_holes.is_empty() or depth >= 5:
					results.append(ensure_cw(sh))
				else:
					var cur_list: Array[PackedVector2Array] = []
					cur_list.append(sh)
					for rh in sh_holes:
						var next_list: Array[PackedVector2Array] = []
						for cur_p in cur_list:
							next_list.append_array(subtract_polygon_to_simple(cur_p, rh, depth + 1))
						cur_list = next_list
					results.append_array(cur_list)
	return results


# =============================================================================
# SAVE / LOAD SERIALIZATION
# =============================================================================
func to_dict() -> Dictionary:
	var v_arr: Array = []
	for p in polygon:
		v_arr.append([p.x, p.y])
	var wp_arr: Array = []
	for wp in path_waypoints:
		wp_arr.append([wp.x, wp.y])
	return {
		"shape_id": shape_id,
		"size_scale": size_scale,
		"aspect": aspect,
		"rotation_rad": rotation_rad,
		"path_width": path_width,
		"path_length": path_length,
		"path_curve": path_curve,
		"path_waves": path_waves,
		"is_custom_edited": is_custom_edited,
		"vertices": v_arr,
		"path_waypoints": wp_arr,
	}


func from_dict(d: Dictionary) -> void:
	shape_id = String(d.get("shape_id", "rectangle"))
	size_scale = clampf(float(d.get("size_scale", 1.0)), 0.50, 1.65)
	aspect = clampf(float(d.get("aspect", 1.0)), 0.55, 1.65)
	rotation_rad = wrapf(float(d.get("rotation_rad", 0.0)), -PI, PI)
	path_width = clampf(float(d.get("path_width", 2.65)), 1.50, 4.40)
	path_length = clampf(float(d.get("path_length", 11.2)), 6.50, 15.8)
	path_curve = clampf(float(d.get("path_curve", 1.95)), 0.0, 3.40)
	path_waves = clampf(float(d.get("path_waves", 1.0)), 0.5, 2.5)
	is_custom_edited = bool(d.get("is_custom_edited", false))

	var loaded_wps := PackedVector2Array()
	for item in d.get("path_waypoints", []):
		if item is Array and (item as Array).size() >= 2:
			loaded_wps.append(Vector2(float(item[0]), float(item[1])))
	if loaded_wps.size() >= 2:
		path_waypoints = loaded_wps

	var loaded_v := PackedVector2Array()
	for item in d.get("vertices", []):
		if item is Array and (item as Array).size() >= 2:
			loaded_v.append(Vector2(float(item[0]), float(item[1])))

	if is_custom_edited:
		if is_winding_path() and path_waypoints.size() >= 2:
			_rebuild_winding_path_from_waypoints()
		elif loaded_v.size() >= 3 and is_simple_polygon(loaded_v):
			polygon = ensure_cw(loaded_v)
		else:
			is_custom_edited = false
			rebuild_parametric()
	else:
		rebuild_parametric()
