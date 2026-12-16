extends Area2D

const TEX_EVOLVED := preload("res://Assets/Sprites/Weapons/weapon_axe_evolved.png")

var damage: float = 20.0
var velocity: Vector2 = Vector2(100.0, -500.0)
var gravity: float = 820.0
var rotation_speed: float = 10.0
var crit_chance: float = 0.05
var crit_multiplier: float = 2.0

var _elapsed: float = 0.0
var _hit_ids: Dictionary = {}


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func setup(dmg: float, initial_vel: Vector2, area_scale: float = 1.0, crit_c: float = 0.05, crit_m: float = 2.0, evolved: bool = false) -> void:
	damage = dmg
	velocity = initial_vel
	scale = Vector2(area_scale, area_scale)
	crit_chance = crit_c
	crit_multiplier = crit_m
	rotation_speed = 11.0 if velocity.x >= 0.0 else -11.0
	if evolved and has_node("Sprite2D"):
		$Sprite2D.texture = TEX_EVOLVED


func _physics_process(delta: float) -> void:
	velocity.y += gravity * delta
	position += velocity * delta
	rotation += rotation_speed * delta
	_elapsed += delta
	if _elapsed >= 3.0:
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

	var is_crit := randf() < crit_chance
	var final_dmg := damage * (crit_multiplier if is_crit else 1.0)
	if body.is_in_group("enemies"):
		body.take_damage(final_dmg, is_crit)
	else:
		body.take_damage(final_dmg)
