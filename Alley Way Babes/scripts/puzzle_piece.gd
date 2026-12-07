class_name PuzzlePiece
extends Node2D
## A single tactile, interlocking jigsaw puzzle piece with soft multi-layer drop
## shadow, crisp beveled rim highlight, pixel-exact polygon hit testing, and
## smooth snap-in glow animation.

var grid_coord: Vector2i = Vector2i.ZERO
var is_edge_piece: bool = false
var is_locked: bool = false
var is_dragging: bool = false
var is_hovered: bool = false

## Correct snapped position in parent (PuzzleBoard) local space.
var target_position: Vector2 = Vector2.ZERO

## Closed boundary polygon in piece-local space (for hit-testing & outline).
var outline_points: PackedVector2Array = PackedVector2Array()
var closed_outline: PackedVector2Array = PackedVector2Array()
var local_bounds: Rect2 = Rect2()

var _art_poly: Polygon2D
var _rim_node: _PieceRimDrawer

var _shadow_offset: Vector2 = Vector2(3.5, 5.5)
var _shadow_alpha: float = 0.42
var _outline_alpha: float = 0.72
var _bevel_alpha: float = 0.28
var _snap_flash: float = 0.0
var _active_tween: Tween


func setup(piece_data: Dictionary, texture: Texture2D, board_origin: Vector2) -> void:
	grid_coord = Vector2i(int(piece_data["col"]), int(piece_data["row"]))
	is_edge_piece = bool(piece_data["is_edge"])
	target_position = board_origin + (piece_data["target_local_pos"] as Vector2)
	outline_points = piece_data["polygon"] as PackedVector2Array
	local_bounds = piece_data["bounds"] as Rect2

	closed_outline = PackedVector2Array(outline_points)
	if not outline_points.is_empty():
		closed_outline.append(outline_points[0])

	# Convert normalized [0..1] UVs into Polygon2D pixel coordinates.
	var tex_size := texture.get_size()
	var uv_norm := piece_data["uv_norm"] as PackedVector2Array
	var pixel_uvs := PackedVector2Array()
	pixel_uvs.resize(uv_norm.size())
	for i in range(uv_norm.size()):
		pixel_uvs[i] = Vector2(uv_norm[i].x * tex_size.x, uv_norm[i].y * tex_size.y)

	_art_poly = Polygon2D.new()
	_art_poly.polygon = outline_points
	_art_poly.uv = pixel_uvs
	_art_poly.texture = texture
	_art_poly.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_art_poly)

	_rim_node = _PieceRimDrawer.new()
	_rim_node.owner_piece = self
	add_child(_rim_node)

	_redraw_all()


func update_target_origin(board_origin: Vector2, target_local_pos: Vector2) -> void:
	target_position = board_origin + target_local_pos
	if is_locked:
		position = target_position


func contains_board_point(board_point: Vector2) -> bool:
	if is_zero_approx(scale.x) or is_zero_approx(scale.y):
		return false
	var local_pt := (board_point - position) / scale
	if not local_bounds.grow(2.0).has_point(local_pt):
		return false
	return Geometry2D.is_point_in_polygon(local_pt, outline_points)


func play_spawn_animation(delay: float) -> void:
	_kill_tween()
	scale = Vector2(0.86, 0.86)
	modulate.a = 0.0
	_active_tween = create_tween().set_parallel(true)
	_active_tween.tween_property(self, "scale", Vector2.ONE, 0.22).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(self, "modulate:a", 1.0, 0.18).set_delay(delay)


func set_hovered(hovered: bool) -> void:
	if is_locked:
		hovered = false
	if is_hovered == hovered:
		return
	is_hovered = hovered
	_redraw_all()


func start_drag() -> void:
	if is_locked:
		return
	is_dragging = true
	is_hovered = true
	modulate.a = 1.0
	_kill_tween()
	_active_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(self, "scale", Vector2(1.045, 1.045), 0.10)
	_active_tween.tween_method(_set_shadow_offset, _shadow_offset, Vector2(10.0, 15.0), 0.10)
	_active_tween.tween_method(_set_shadow_alpha, _shadow_alpha, 0.50, 0.10)
	_redraw_all()


func end_drag() -> void:
	is_dragging = false
	if is_locked:
		return
	_kill_tween()
	_active_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(self, "scale", Vector2.ONE, 0.11)
	_active_tween.tween_method(_set_shadow_offset, _shadow_offset, Vector2(3.5, 5.5), 0.11)
	_active_tween.tween_method(_set_shadow_alpha, _shadow_alpha, 0.42, 0.11)
	_redraw_all()


func snap_to_target(on_arrived: Callable = Callable()) -> void:
	is_locked = true
	is_dragging = false
	is_hovered = false
	_kill_tween()

	_snap_flash = 1.0
	_redraw_all()

	_active_tween = create_tween().set_parallel(true)
	_active_tween.tween_property(self, "position", target_position, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_active_tween.tween_method(_set_shadow_alpha, _shadow_alpha, 0.0, 0.12)
	_active_tween.tween_method(_set_outline_alpha, _outline_alpha, 0.18, 0.18)
	_active_tween.tween_method(_set_bevel_alpha, _bevel_alpha, 0.07, 0.18)
	_active_tween.tween_method(_set_snap_flash, 1.0, 0.0, 0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var pop_tween := create_tween()
	pop_tween.tween_property(self, "scale", Vector2(1.065, 1.065), 0.065).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pop_tween.tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if on_arrived.is_valid():
		pop_tween.tween_callback(on_arrived)


func move_smoothly_to(dest: Vector2, duration: float = 0.28) -> void:
	if is_locked or is_dragging:
		return
	_kill_tween()
	_active_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(self, "position", dest, duration)


func fade_seam_for_victory() -> void:
	var t := create_tween().set_parallel(true)
	t.tween_method(_set_outline_alpha, _outline_alpha, 0.0, 0.55)
	t.tween_method(_set_bevel_alpha, _bevel_alpha, 0.0, 0.55)


func _draw() -> void:
	# Soft two-layer drop shadow rendered beneath _art_poly.
	if _shadow_alpha <= 0.005 or outline_points.size() < 3:
		return
	var soft_pts := PackedVector2Array()
	var crisp_pts := PackedVector2Array()
	soft_pts.resize(outline_points.size())
	crisp_pts.resize(outline_points.size())
	var soft_off := _shadow_offset * 1.25 + Vector2(0.0, 1.5)
	for i in range(outline_points.size()):
		soft_pts[i] = outline_points[i] + soft_off
		crisp_pts[i] = outline_points[i] + _shadow_offset * 0.72
	draw_colored_polygon(soft_pts, Color(0.02, 0.03, 0.07, _shadow_alpha * 0.40))
	draw_colored_polygon(crisp_pts, Color(0.02, 0.03, 0.07, _shadow_alpha * 0.58))


func _draw_rim(canvas: CanvasItem) -> void:
	if closed_outline.size() < 4:
		return

	# Subtle top-left bevel sheen to suggest thick die-cut puzzle board.
	if _bevel_alpha > 0.005:
		canvas.draw_set_transform(Vector2(-0.85, -0.85), 0.0, Vector2.ONE)
		canvas.draw_polyline(closed_outline, Color(1.0, 0.99, 0.95, _bevel_alpha), 1.4, true)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Crisp outer die-cut border.
	if _outline_alpha > 0.005:
		var width := 1.0 if is_locked else 1.85
		canvas.draw_polyline(closed_outline, Color(0.05, 0.07, 0.12, _outline_alpha), width, true)

	# Hover / active drag gold rim highlight.
	if is_dragging:
		canvas.draw_polyline(closed_outline, Color(1.0, 0.80, 0.36, 0.92), 2.8, true)
	elif is_hovered and not is_locked:
		canvas.draw_polyline(closed_outline, Color(1.0, 0.84, 0.48, 0.65), 2.3, true)

	# Warm golden flash on snap!
	if _snap_flash > 0.01:
		canvas.draw_colored_polygon(outline_points, Color(1.0, 0.93, 0.72, _snap_flash * 0.24))
		canvas.draw_polyline(closed_outline, Color(1.0, 0.82, 0.32, _snap_flash * 0.95), 2.5 + _snap_flash * 3.5, true)


func _set_shadow_offset(val: Vector2) -> void:
	_shadow_offset = val
	queue_redraw()


func _set_shadow_alpha(val: float) -> void:
	_shadow_alpha = val
	queue_redraw()


func _set_outline_alpha(val: float) -> void:
	_outline_alpha = val
	if _rim_node != null:
		_rim_node.queue_redraw()


func _set_bevel_alpha(val: float) -> void:
	_bevel_alpha = val
	if _rim_node != null:
		_rim_node.queue_redraw()


func _set_snap_flash(val: float) -> void:
	_snap_flash = val
	if _rim_node != null:
		_rim_node.queue_redraw()


func _redraw_all() -> void:
	queue_redraw()
	if _rim_node != null:
		_rim_node.queue_redraw()


func _kill_tween() -> void:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()


class _PieceRimDrawer extends Node2D:
	var owner_piece: PuzzlePiece

	func _draw() -> void:
		if owner_piece != null:
			owner_piece._draw_rim(self)
