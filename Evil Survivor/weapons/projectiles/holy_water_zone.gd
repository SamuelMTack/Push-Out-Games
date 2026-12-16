extends Area2D

var damage: float = 12.0
var duration: float = 3.5
var tick_rate: float = 0.45
var crit_chance: float = 0.05
var crit_multiplier: float = 2.0

var current_time: float = 0.0
var tick_timer: float = 0.0
var _radius: float = 44.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	z_index = -5

	# Remove legacy square ColorRect if present so we draw a clean glowing circular puddle
	if has_node("ColorRect"):
		$ColorRect.queue_free()

	var col := get_node_or_null("CollisionShape2D")
	if col and col.shape is CircleShape2D:
		_radius = col.shape.radius
	queue_redraw()


func setup(dmg: float, dur: float, area_scale: float, crit_c: float = 0.05, crit_m: float = 2.0) -> void:
	damage = dmg
	duration = maxf(0.5, dur)
	scale = Vector2(area_scale, area_scale)
	crit_chance = crit_c
	crit_multiplier = crit_m
	tick_timer = tick_rate # Trigger first damage tick quickly upon landing


func _physics_process(delta: float) -> void:
	current_time += delta
	if current_time >= duration:
		queue_free()
		return

	tick_timer += delta
	if tick_timer >= tick_rate:
		tick_timer = 0.0
		_deal_damage()

	queue_redraw()


func _deal_damage() -> void:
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
	var fade := clampf((duration - current_time) / 0.6, 0.0, 1.0)
	var pulse := 0.92 + 0.08 * sin(current_time * 7.0)
	var r := _radius * pulse
	draw_circle(Vector2.ZERO, r, Color(0.18, 0.58, 1.0, 0.32 * fade))
	draw_circle(Vector2.ZERO, r * 0.65, Color(0.45, 0.85, 1.0, 0.25 * fade))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(0.65, 0.92, 1.0, 0.72 * fade), 2.5, true)
