extends Area2D

var damage: float = 15.0
var speed: float = 420.0
var max_distance: float = 300.0
var return_speed: float = 620.0
var owner_weapon: Node2D
var crit_chance: float = 0.05
var crit_multiplier: float = 2.0

var direction: Vector2 = Vector2.RIGHT
var returning: bool = false
var distance_traveled: float = 0.0
var _lifetime: float = 6.0
var _hit_cooldowns: Dictionary = {}


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func setup(
	dmg: float,
	spd: float,
	dist: float,
	ret_spd: float,
	owner_ref: Node2D,
	dir: Vector2 = Vector2.RIGHT,
	crit_c: float = 0.05,
	crit_m: float = 2.0,
	area_scale: float = 1.0
) -> void:
	damage = dmg
	speed = spd
	max_distance = dist
	return_speed = ret_spd
	owner_weapon = owner_ref
	direction = dir.normalized() if dir.length_squared() > 0.001 else Vector2.RIGHT
	crit_chance = crit_c
	crit_multiplier = crit_m
	scale = Vector2(area_scale, area_scale)


func _physics_process(delta: float) -> void:
	_lifetime -= delta
	if _lifetime <= 0.0:
		queue_free()
		return

	# Tick per-enemy hit cooldowns so boomerang can hit on outbound and return flight
	for bid in _hit_cooldowns.keys():
		_hit_cooldowns[bid] -= delta
		if _hit_cooldowns[bid] <= 0.0:
			_hit_cooldowns.erase(bid)

	var current_speed := return_speed if returning else speed
	if returning:
		var target_node: Node2D = null
		if is_instance_valid(owner_weapon) and "player" in owner_weapon and is_instance_valid(owner_weapon.player):
			target_node = owner_weapon.player
		elif is_instance_valid(owner_weapon):
			target_node = owner_weapon

		if is_instance_valid(target_node):
			var target := target_node.global_position
			direction = (target - global_position).normalized()
			position += direction * current_speed * delta
			if global_position.distance_to(target) < 36.0:
				queue_free()
				return
		else:
			queue_free()
			return
	else:
		var step := current_speed * delta
		position += direction * step
		distance_traveled += step
		if distance_traveled >= max_distance:
			returning = true
			_hit_cooldowns.clear()

	rotation += 12.0 * delta


func _on_body_entered(body: Node) -> void:
	if not is_instance_valid(body) or body.is_in_group("player"):
		return
	if not (body.is_in_group("enemies") or body.is_in_group("breakables")):
		return
	if not body.has_method("take_damage"):
		return

	var bid := body.get_instance_id()
	if _hit_cooldowns.has(bid):
		return
	_hit_cooldowns[bid] = 0.25

	var is_crit := randf() < crit_chance
	var final_dmg := damage * (crit_multiplier if is_crit else 1.0)
	if body.is_in_group("enemies"):
		body.take_damage(final_dmg, is_crit)
	else:
		body.take_damage(final_dmg)
