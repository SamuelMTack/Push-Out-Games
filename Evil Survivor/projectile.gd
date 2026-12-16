extends Area2D

var direction: Vector2 = Vector2.RIGHT
var speed: float = 340.0
var damage: float = 15.0
var lifetime: float = 3.5
var pierce_count: int = 1
var hits_remaining: int = 1
var crit_chance: float = 0.05
var crit_multiplier: float = 2.0

var _elapsed: float = 0.0
var _hit_ids: Dictionary = {}


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)


func setup(dir: Vector2, spd: float, dmg: float, crit_c: float = 0.05, crit_m: float = 2.0, area_scale: float = 1.0) -> void:
	direction = dir.normalized() if dir.length_squared() > 0.001 else Vector2.RIGHT
	speed = spd
	damage = dmg
	crit_chance = crit_c
	crit_multiplier = crit_m
	hits_remaining = maxi(1, pierce_count)
	scale = Vector2(area_scale, area_scale)
	rotation = direction.angle()


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	_elapsed += delta
	if _elapsed >= lifetime:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if not is_instance_valid(body) or body.is_in_group("player"):
		return
	if not (body.is_in_group("enemies") or body.is_in_group("breakables")):
		return
	if not body.has_method("take_damage"):
		return

	var bid := body.get_instance_id()
	if _hit_ids.has(bid):
		return
	_hit_ids[bid] = true

	var final_damage := damage
	var is_crit := false
	if randf() < crit_chance:
		final_damage *= crit_multiplier
		is_crit = true

	if body.is_in_group("enemies"):
		body.take_damage(final_damage, is_crit)
	else:
		body.take_damage(final_damage)

	hits_remaining -= 1
	if hits_remaining <= 0:
		queue_free()
