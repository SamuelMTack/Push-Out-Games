class_name WebBug
extends Node2D
## Flying & trapped bug entity rendered with crisp scalable vectors for up to 4K UHD.

signal escaped(bug: WebBug)

const REGULAR_CLICK_RADIUS := 22.0
const BONUS_CLICK_RADIUS := 28.0

var target: Vector2 = Vector2.ZERO
var speed: float = 110.0
var is_alive: bool = true
var is_caught: bool = false
var is_bonus: bool = false
var is_paused: bool = false
var point_value: int = 10

# Web attachment metadata so trapped bugs stay glued to their strand on viewport resize
var caught_strand_id: int = -1
var caught_strand_t: float = 0.5

var _anim_time: float = 0.0
var _base_heading: float = 0.0
var _struggle_timer: float = 0.0
var _catch_pop: float = 0.0


func _ready() -> void:
	_anim_time = randf() * TAU
	_update_heading()
	queue_redraw()


func _process(delta: float) -> void:
	if is_paused or not is_alive:
		return

	_anim_time += delta
	if _catch_pop > 0.0:
		_catch_pop = maxf(0.0, _catch_pop - delta * 3.5)

	if not is_caught:
		var to_target: Vector2 = target - position
		var dist: float = to_target.length()
		if dist > 0.001:
			var direction: Vector2 = to_target / dist
			position += direction * speed * delta
			_base_heading = direction.angle() + PI * 0.5
			rotation = _base_heading

		if dist < 14.0:
			is_alive = false
			escaped.emit(self)
			queue_free()
			return

		if not is_bonus:
			var vp_size: Vector2 = get_viewport_rect().size
			var margin: float = 120.0
			if (
				position.x < -margin
				or position.x > vp_size.x + margin
				or position.y < -margin
				or position.y > vp_size.y + margin
			):
				is_alive = false
				escaped.emit(self)
				queue_free()
				return
	else:
		_struggle_timer += delta
		rotation = _base_heading + sin(_struggle_timer * 13.0) * 0.24

	queue_redraw()


func _update_heading() -> void:
	var to_target: Vector2 = target - position
	if to_target.length_squared() > 0.001:
		_base_heading = to_target.angle() + PI * 0.5
		rotation = _base_heading


func catch_in_web(strand_id: int = -1, strand_t: float = 0.5) -> void:
	if is_caught:
		return
	is_caught = true
	speed = 0.0
	caught_strand_id = strand_id
	caught_strand_t = clampf(strand_t, 0.0, 1.0)
	_catch_pop = 1.0
	queue_redraw()


func is_point_inside(world_pos: Vector2) -> bool:
	var radius: float = BONUS_CLICK_RADIUS if is_bonus else REGULAR_CLICK_RADIUS
	return global_position.distance_to(world_pos) <= radius


func _draw() -> void:
	var pop_scale: float = 1.0 + _catch_pop * 0.28
	if is_bonus:
		_draw_bonus_bug(pop_scale)
	else:
		_draw_regular_bug(pop_scale)


func _draw_regular_bug(s: float) -> void:
	# Caught pulsing target halo so trapped bugs read clearly for clicking
	if is_caught:
		var pulse: float = 0.5 + 0.5 * sin(_struggle_timer * 7.0)
		var ring_r: float = (16.0 + pulse * 3.5) * s
		draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 28, Color(1.0, 0.88, 0.30, 0.35 + pulse * 0.35), 1.8, true)

	# Ground drop shadow
	draw_circle(Vector2(2.0, 3.0), 8.5 * s, Color(0.0, 0.0, 0.0, 0.32))

	# 6 animated legs
	var leg_wiggle: float = sin(_anim_time * (20.0 if is_caught else 14.0)) * 0.18
	for side in [-1.0, 1.0]:
		for idx in range(3):
			var base_y: float = (idx - 1) * 4.5 * s
			var angle_off: float = (idx - 1) * 0.38 + (leg_wiggle if idx % 2 == 0 else -leg_wiggle) * side
			var start_p := Vector2(side * 4.5 * s, base_y)
			var mid_p := start_p + Vector2(side * 6.5 * s, sin(angle_off) * 4.0 * s)
			var end_p := mid_p + Vector2(side * 3.5 * s, (idx - 1) * 3.2 * s)
			draw_line(start_p, mid_p, Color(0.08, 0.10, 0.08, 0.95), 1.8, true)
			draw_line(mid_p, end_p, Color(0.08, 0.10, 0.08, 0.95), 1.5, true)

	# Translucent fluttering wings (active while flying, tucked when trapped)
	var wing_spread: float = 0.18 if is_caught else (0.55 + sin(_anim_time * 38.0) * 0.32)
	var wing_col := Color(0.86, 0.96, 1.0, 0.36 if not is_caught else 0.22)
	for side in [-1.0, 1.0]:
		var wing_tip := Vector2(side * (6.0 + wing_spread * 8.0) * s, (3.0 - wing_spread * 3.0) * s)
		var wing_pts := PackedVector2Array([
			Vector2(side * 2.0 * s, -2.0 * s),
			wing_tip,
			Vector2(side * 4.5 * s, 7.0 * s),
		])
		draw_colored_polygon(wing_pts, wing_col)

	# Carapace body
	var outer_col: Color = Color(0.95, 0.78, 0.18) if is_caught else Color(0.24, 0.84, 0.42)
	var inner_col: Color = Color(0.76, 0.56, 0.08) if is_caught else Color(0.11, 0.48, 0.22)
	draw_circle(Vector2(0.0, 1.5 * s), 8.0 * s, Color(0.05, 0.08, 0.06, 0.95))
	draw_circle(Vector2(0.0, 1.5 * s), 7.0 * s, outer_col)
	draw_circle(Vector2(0.0, 2.2 * s), 5.0 * s, inner_col)

	# Subtle shell highlight
	draw_circle(Vector2(-2.2 * s, -0.5 * s), 2.0 * s, Color(1.0, 1.0, 1.0, 0.42))

	# Head & eyes
	draw_circle(Vector2(0.0, -6.5 * s), 4.2 * s, Color(0.10, 0.16, 0.12))
	draw_circle(Vector2(-1.6 * s, -7.8 * s), 1.3 * s, Color(0.95, 0.98, 1.0))
	draw_circle(Vector2(1.6 * s, -7.8 * s), 1.3 * s, Color(0.95, 0.98, 1.0))

	# Silk cocoon strands wrapped over trapped bug
	if is_caught:
		draw_line(Vector2(-7.0 * s, -2.0 * s), Vector2(7.0 * s, 4.0 * s), Color(1.0, 1.0, 1.0, 0.78), 1.6, true)
		draw_line(Vector2(-6.5 * s, 5.0 * s), Vector2(6.5 * s, -1.5 * s), Color(0.92, 0.96, 1.0, 0.72), 1.5, true)


func _draw_bonus_bug(s: float) -> void:
	var pulse: float = 0.5 + 0.5 * sin(_anim_time * 8.0)

	# Radiant golden aura
	draw_circle(Vector2.ZERO, (20.0 + pulse * 4.0) * s, Color(1.0, 0.84, 0.24, 0.18 + pulse * 0.12))
	if is_caught:
		draw_arc(Vector2.ZERO, (22.0 + pulse * 4.0) * s, 0.0, TAU, 32, Color(1.0, 0.92, 0.40, 0.80), 2.2, true)

	# Rotating star rays
	var spin: float = _anim_time * (1.2 if is_caught else 2.6)
	for i in range(8):
		var angle: float = spin + (float(i) / 8.0) * TAU
		var dir := Vector2(cos(angle), sin(angle))
		var r_in: float = 10.0 * s
		var r_out: float = (17.0 if i % 2 == 0 else 14.0) * s
		draw_line(dir * r_in, dir * r_out, Color(1.0, 0.90, 0.34, 0.92), 2.4, true)

	# Jewel-toned royal beetle shell
	draw_circle(Vector2.ZERO, 12.2 * s, Color(0.32, 0.08, 0.44))
	draw_circle(Vector2.ZERO, 10.4 * s, Color(0.62, 0.22, 0.84))
	draw_circle(Vector2.ZERO, 7.6 * s, Color(1.0, 0.82, 0.22))
	draw_circle(Vector2(-2.6 * s, -2.6 * s), 2.8 * s, Color(1.0, 1.0, 0.88, 0.75))

	# Orbiting sparkle motes
	for k in range(2):
		var sp_angle: float = _anim_time * 4.5 + float(k) * PI
		var sp_pos := Vector2(cos(sp_angle), sin(sp_angle)) * 13.5 * s
		draw_circle(sp_pos, 2.4 * s, Color(1.0, 1.0, 1.0, 0.88))

	# Silk bindings when trapped
	if is_caught:
		draw_line(Vector2(-10.0 * s, -4.0 * s), Vector2(10.0 * s, 5.0 * s), Color(1.0, 1.0, 1.0, 0.82), 1.8, true)
		draw_line(Vector2(-9.5 * s, 6.0 * s), Vector2(9.5 * s, -3.5 * s), Color(0.92, 0.96, 1.0, 0.78), 1.8, true)
