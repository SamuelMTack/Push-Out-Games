extends Node2D

var damage: float = 40.0
var radius: float = 100.0
var fuse: float = 1.6
var crit_chance: float = 0.05
var crit_multiplier: float = 2.0
var is_evolved: bool = false
var exploded: bool = false

var _pulse_time: float = 0.0
var _explosion_elapsed: float = 0.0
const EXPLOSION_DURATION := 0.30

@onready var sprite: Sprite2D = $Sprite2D
@onready var area: Area2D = $Area2D
@onready var collision: CollisionShape2D = $Area2D/CollisionShape2D


func _ready() -> void:
	if area:
		area.collision_layer = 0
		area.collision_mask = 2


func setup(dmg: float, rad: float, time: float, crit_c: float = 0.05, crit_m: float = 2.0, evolved: bool = false) -> void:
	damage = dmg
	radius = maxf(24.0, rad)
	fuse = maxf(0.15, time)
	crit_chance = crit_c
	crit_multiplier = crit_m
	is_evolved = evolved

	if is_evolved and sprite:
		sprite.modulate = Color(1.0, 0.45, 0.25, 1.0)

	# Duplicate shape so changing radius never mutates other bomb instances
	if collision and collision.shape is CircleShape2D:
		var unique_shape: CircleShape2D = collision.shape.duplicate()
		unique_shape.radius = radius
		collision.shape = unique_shape


func _process(delta: float) -> void:
	if exploded:
		_explosion_elapsed += delta
		queue_redraw()
		if _explosion_elapsed >= EXPLOSION_DURATION:
			queue_free()
		return

	_pulse_time += delta
	fuse -= delta
	if fuse <= 0.0:
		explode()
	else:
		var pulse_speed := 16.0 if fuse < 0.5 else 8.0
		var s := 1.0 + sin(_pulse_time * pulse_speed) * 0.14
		if sprite:
			sprite.scale = Vector2(0.045, 0.045) * s
			sprite.modulate = Color(1.0, 0.4, 0.3, 1.0) if (fuse < 0.45 and int(_pulse_time * 16.0) % 2 == 0) else (Color(1.0, 0.55, 0.25, 1.0) if is_evolved else Color.WHITE)


func explode() -> void:
	if exploded:
		return
	exploded = true
	_explosion_elapsed = 0.0
	if sprite:
		sprite.hide()

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("explosion", 0.12, 0.85)

	if area:
		for body in area.get_overlapping_bodies():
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

	queue_redraw()


func _draw() -> void:
	if not exploded:
		return
	var t := clampf(_explosion_elapsed / EXPLOSION_DURATION, 0.0, 1.0)
	var cur_r := radius * (0.45 + 0.55 * ease(t, 0.35))
	var alpha := 1.0 - t
	var fill_col := Color(1.0, 0.32, 0.12, 0.42 * alpha) if is_evolved else Color(1.0, 0.55, 0.12, 0.38 * alpha)
	var ring_col := Color(1.0, 0.90, 0.35, 0.90 * alpha)
	draw_circle(Vector2.ZERO, cur_r, fill_col)
	draw_arc(Vector2.ZERO, cur_r, 0.0, TAU, 48, ring_col, 4.0 * alpha + 1.0, true)
