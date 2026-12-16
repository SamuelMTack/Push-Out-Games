extends Area2D

var damage: float = 10.0
var crit_chance: float = 0.05
var crit_multiplier: float = 2.0
var _hit_cooldowns: Dictionary = {}


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func setup(dmg: float, crit_c: float = 0.05, crit_m: float = 2.0) -> void:
	damage = dmg
	crit_chance = crit_c
	crit_multiplier = crit_m


func _physics_process(delta: float) -> void:
	for bid in _hit_cooldowns.keys():
		_hit_cooldowns[bid] -= delta
		if _hit_cooldowns[bid] <= 0.0:
			_hit_cooldowns.erase(bid)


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
	_hit_cooldowns[bid] = 0.30

	var is_crit := randf() < crit_chance
	var final_dmg := damage * (crit_multiplier if is_crit else 1.0)
	if body.is_in_group("enemies"):
		body.take_damage(final_dmg, is_crit)
	else:
		body.take_damage(final_dmg)
