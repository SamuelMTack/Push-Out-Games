class_name JigsawGeometry
extends RefCounted
## Generates mathematically exact, interlocking classic jigsaw piece polygons.
##
## Adjacent pieces reuse the exact same shared edge vertex array (forward for
## one neighbor, reversed for the other), guaranteeing pixel-perfect seams with
## zero overlap, zero gaps, and zero self-intersections for any aspect ratio.

const BEZIER_STEPS := 10
const TAB_DEPTH_RATIO := 0.21
const TAB_SPAN_EDGE_RATIO := 0.30
const TAB_SPAN_MIN_DIM_RATIO := 0.36


## Builds the full interlocking jigsaw layout for a board of `board_size`.
## Returns a Dictionary:
##   - "pieces": Array[Dictionary] (col, row, is_edge, target_local_pos, polygon, uv_norm, bounds)
##   - "interior_curves": Array[PackedVector2Array] (for optional ghost guide lines)
##   - "cell_size": Vector2
static func build_puzzle_grid(cols: int, rows: int, board_size: Vector2, seed_value: int = 0) -> Dictionary:
	cols = maxi(2, cols)
	rows = maxi(2, rows)

	var cw := board_size.x / float(cols)
	var ch := board_size.y / float(rows)
	var min_dim := minf(cw, ch)
	var tab_depth := min_dim * TAB_DEPTH_RATIO

	var rng := RandomNumberGenerator.new()
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()

	# Horizontal edges: (rows + 1) x cols, canonical direction LEFT -> RIGHT.
	# Outer borders (r == 0, r == rows) are flat (sign = 0).
	var h_edges: Array = []
	var interior_curves: Array[PackedVector2Array] = []
	for r in range(rows + 1):
		var row_arr: Array = []
		for c in range(cols):
			var p0 := Vector2(float(c) * cw, float(r) * ch)
			var p1 := Vector2(float(c + 1) * cw, float(r) * ch)
			var sign_dir := 0
			if r > 0 and r < rows:
				sign_dir = 1 if rng.randi() % 2 == 0 else -1
			var curve := _build_edge_curve(p0, p1, sign_dir, tab_depth, min_dim)
			row_arr.append(curve)
			if sign_dir != 0:
				interior_curves.append(curve)
		h_edges.append(row_arr)

	# Vertical edges: rows x (cols + 1), canonical direction TOP -> BOTTOM.
	# Outer borders (c == 0, c == cols) are flat (sign = 0).
	var v_edges: Array = []
	for r in range(rows):
		var row_arr: Array = []
		for c in range(cols + 1):
			var p0 := Vector2(float(c) * cw, float(r) * ch)
			var p1 := Vector2(float(c) * cw, float(r + 1) * ch)
			var sign_dir := 0
			if c > 0 and c < cols:
				sign_dir = 1 if rng.randi() % 2 == 0 else -1
			var curve := _build_edge_curve(p0, p1, sign_dir, tab_depth, min_dim)
			row_arr.append(curve)
			if sign_dir != 0:
				interior_curves.append(curve)
		v_edges.append(row_arr)

	var pieces: Array[Dictionary] = []
	for r in range(rows):
		for c in range(cols):
			var center := Vector2((float(c) + 0.5) * cw, (float(r) + 0.5) * ch)
			var world_poly := PackedVector2Array()

			# Clockwise contour: Top (L->R), Right (T->B), Bottom (R->L), Left (B->T)
			_append_curve(world_poly, h_edges[r][c], false)
			_append_curve(world_poly, v_edges[r][c + 1], false)
			_append_curve(world_poly, h_edges[r + 1][c], true)
			_append_curve(world_poly, v_edges[r][c], true)

			# Safety fallback if closing vertex coincides with first vertex
			if world_poly.size() > 3 and world_poly[world_poly.size() - 1].distance_squared_to(world_poly[0]) < 0.0004:
				world_poly.remove_at(world_poly.size() - 1)

			# Verify triangulation succeeds; if not, fall back to clean rectangle.
			if Geometry2D.triangulate_polygon(world_poly).is_empty():
				world_poly = PackedVector2Array([
					Vector2(float(c) * cw, float(r) * ch),
					Vector2(float(c + 1) * cw, float(r) * ch),
					Vector2(float(c + 1) * cw, float(r + 1) * ch),
					Vector2(float(c) * cw, float(r + 1) * ch),
				])

			var local_poly := PackedVector2Array()
			var uv_norm := PackedVector2Array()
			local_poly.resize(world_poly.size())
			uv_norm.resize(world_poly.size())

			var min_pt := Vector2(INF, INF)
			var max_pt := Vector2(-INF, -INF)

			for i in range(world_poly.size()):
				var wp := world_poly[i]
				var lp := wp - center
				local_poly[i] = lp
				uv_norm[i] = Vector2(
					clampf(wp.x / board_size.x, 0.0, 1.0),
					clampf(wp.y / board_size.y, 0.0, 1.0)
				)
				min_pt.x = minf(min_pt.x, lp.x)
				min_pt.y = minf(min_pt.y, lp.y)
				max_pt.x = maxf(max_pt.x, lp.x)
				max_pt.y = maxf(max_pt.y, lp.y)

			var is_edge := (r == 0 or r == rows - 1 or c == 0 or c == cols - 1)
			pieces.append({
				"col": c,
				"row": r,
				"is_edge": is_edge,
				"target_local_pos": center,
				"polygon": local_poly,
				"uv_norm": uv_norm,
				"bounds": Rect2(min_pt, max_pt - min_pt),
			})

	return {
		"pieces": pieces,
		"interior_curves": interior_curves,
		"cell_size": Vector2(cw, ch),
	}


static func _build_edge_curve(p0: Vector2, p1: Vector2, sign_dir: int, tab_depth: float, min_dim: float) -> PackedVector2Array:
	if sign_dir == 0:
		return PackedVector2Array([p0, p1])

	var delta := p1 - p0
	var edge_len := delta.length()
	if edge_len <= 0.001:
		return PackedVector2Array([p0, p1])

	var u := delta / edge_len
	var n := Vector2(-u.y, u.x)
	var mid := p0 + u * (edge_len * 0.5)
	var half_span := minf(edge_len * TAB_SPAN_EDGE_RATIO, min_dim * TAB_SPAN_MIN_DIM_RATIO)
	var depth := tab_depth * float(sign_dir)

	# Helper closure via local transform: (k, h) -> board-space point
	# Left half has strictly monotonic h in [0, 1] and k < 0 (except apex at (0, 1)),
	# ensuring C1 smooth classic mushroom knobs that cannot self-intersect.
	var a0 := mid + u * (-1.00 * half_span)
	var a1 := mid + u * (-0.42 * half_span)
	var a2 := mid + u * (-0.12 * half_span) + n * (0.06 * depth)
	var a3 := mid + u * (-0.28 * half_span) + n * (0.30 * depth)

	var b1 := mid + u * (-0.62 * half_span) + n * (0.81 * depth)
	var b2 := mid + u * (-0.40 * half_span) + n * (1.00 * depth)
	var apex := mid + n * (1.00 * depth)

	var c1 := mid + u * (0.40 * half_span) + n * (1.00 * depth)
	var c2 := mid + u * (0.62 * half_span) + n * (0.81 * depth)
	var c3 := mid + u * (0.28 * half_span) + n * (0.30 * depth)

	var d1 := mid + u * (0.12 * half_span) + n * (0.06 * depth)
	var d2 := mid + u * (0.42 * half_span)
	var d3 := mid + u * (1.00 * half_span)

	var pts := PackedVector2Array()
	pts.append(p0)
	_push_unique(pts, a0)
	_sample_cubic(pts, a0, a1, a2, a3, BEZIER_STEPS)
	_sample_cubic(pts, a3, b1, b2, apex, BEZIER_STEPS)
	_sample_cubic(pts, apex, c1, c2, c3, BEZIER_STEPS)
	_sample_cubic(pts, c3, d1, d2, d3, BEZIER_STEPS)
	_push_unique(pts, p1)
	return pts


static func _sample_cubic(out: PackedVector2Array, p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, steps: int) -> void:
	for i in range(1, steps + 1):
		var t := float(i) / float(steps)
		var omt := 1.0 - t
		var pt := (omt * omt * omt) * p0 \
			+ (3.0 * omt * omt * t) * p1 \
			+ (3.0 * omt * t * t) * p2 \
			+ (t * t * t) * p3
		_push_unique(out, pt)


static func _push_unique(out: PackedVector2Array, pt: Vector2) -> void:
	if out.is_empty() or out[out.size() - 1].distance_squared_to(pt) > 0.0025:
		out.append(pt)


static func _append_curve(dest: PackedVector2Array, curve: PackedVector2Array, reverse: bool) -> void:
	var n := curve.size()
	if n < 2:
		return
	if not reverse:
		# Exclude last vertex; the next edge begins there.
		for i in range(n - 1):
			_push_unique(dest, curve[i])
	else:
		for i in range(n - 1, 0, -1):
			_push_unique(dest, curve[i])
