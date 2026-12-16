extends Area2D

var damage: float = 30.0
var crit_chance: float = 0.05
var crit_multiplier: float = 2.0
var is_evolved: bool = false

var _elapsed: float = 0.0
var _did_damage: bool = false
var _radius: float = 42.0
var _bolt_points: PackedVector2Array = PackedVector2Array()

const STRIKE_DELAY := 0.08
const TOTAL_DURATION := 0.40


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	z_index = 20

	var col := get_node_or_null("CollisionShape2D")
	if col and col.shape is CircleShape2D:
		_radius = col.shape.radius

	# Build a crisp jagged lightning bolt descending from above the strike point
	_bolt_points.append(Vector2(randf_range(-18.0, 18.0), -260.0))
	for i in range(1, 7):
		var y := lerpf(-260.0, 0.0, float(i) / 7.0)
		_bolt_points.append(Vector2(randf_range(-16.0, 16.0), y))
	_bolt_points.append(Vector2.ZERO)

	queue_redraw()


func setup(dmg: float, area_scale: float = 1.0, crit_c: float = 0.05, crit_m: float = 2.0, evolved: bool = false) -> void:
	damage = dmg
	scale = Vector2(area_scale, area_scale)
	crit_chance = crit_c
	crit_multiplier = crit_m
	is_evolved = evolved


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if not _did_damage and _elapsed >= STRIKE_DELAY:
		_did_damage = true
		_apply_strike_damage()

	queue_redraw()
	if _elapsed >= TOTAL_DURATION:
		queue_free()


func _apply_strike_damage() -> void:
	for body in get_overlapping_bodies():
		if not is_instance_valid(body) or body.is_in_group("player"):
			continue
		if not (body.is_in_group("enemies") or body.is_in_group("breakables")):
			continue
		if not body.has_method("take_damage"):
			continue
		var is_crit := randf() < crit_chance
		var dmg := damage * (crit_multiplier if is_crit else 1.0)
		if body.is_in_group("enemies"):
			body.take_damage(dmg, is_crit)
		else:
			body.take_damage(dmg)


func _draw() -> void:
	var alpha := clampf(1.0 - (_elapsed / TOTAL_DURATION), 0.0, 1.0)
	var bolt_col := Color(0.95, 0.88, 1.0, alpha) if is_evolved else Color(0.55, 0.90, 1.0, alpha)
	var glow_col := Color(0.65, 0.45, 1.0, 0.55 * alpha) if is_evolved else Color(0.25, 0.72, 1.0, 0.55 * alpha)

	if _bolt_points.size() >= 2:
		draw_polyline(_bolt_points, glow_col, 10.0, true)
		draw_polyline(_bolt_points, bolt_col, 3.5, true)

	draw_circle(Vector2.ZERO, _radius * (0.7 + 0.3 * (1.0 - alpha)), Color(glow_col.r, glow_col.g, glow_col.b, 0.30 * alpha))
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 32, bolt_col, 2.5, true)
