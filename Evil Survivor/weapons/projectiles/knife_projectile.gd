extends Area2D

const TEX_EVOLVED := preload("res://Assets/Sprites/Weapons/weapon_knife_evolved.png")

var speed: float = 620.0
var damage: float = 10.0
var direction: Vector2 = Vector2.RIGHT
var pierce: int = 0
var crit_chance: float = 0.05
var crit_multiplier: float = 2.0

var _elapsed: float = 0.0
var _hit_ids: Dictionary = {}


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func setup(
	dir: Vector2,
	spd: float,
	dmg: float,
	pierce_val: int = 0,
	area_scale: float = 1.0,
	crit_c: float = 0.05,
	crit_m: float = 2.0,
	evolved: bool = false
) -> void:
	direction = dir.normalized() if dir.length_squared() > 0.001 else Vector2.RIGHT
	speed = spd
	damage = dmg
	pierce = pierce_val
	scale = Vector2(area_scale, area_scale)
	rotation = direction.angle()
	crit_chance = crit_c
	crit_multiplier = crit_m
	if evolved and has_node("Sprite2D"):
		$Sprite2D.texture = TEX_EVOLVED


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	_elapsed += delta
	if _elapsed >= 2.5:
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

	if pierce > 0:
		pierce -= 1
	else:
		queue_free()
