extends Weapon

@export var strike_scene: PackedScene = preload("res://weapons/projectiles/LightningStrike.tscn")
@export var strike_base_count: int = 1


func attack() -> void:
	super.attack()
	if not strike_scene:
		return

	var targets := get_all_targets()
	if targets.is_empty():
		return

	var strike_count := get_effective_amount(strike_base_count)
	if is_evolved:
		strike_count += 2

	targets.shuffle()
	var area_mult := get_effective_area() * (1.35 if is_evolved else 1.0)

	for i in range(mini(strike_count, targets.size())):
		var target_node: Node2D = targets[i]
		spawn_strike(target_node.global_position, area_mult)


func spawn_strike(pos: Vector2, area_mult: float) -> void:
	var strike := strike_scene.instantiate()
	get_tree().current_scene.add_child(strike)
	strike.global_position = pos
	if strike.has_method("setup"):
		strike.setup(damage, area_mult, get_crit_chance(), get_crit_multiplier(), is_evolved)
	else:
		strike.damage = damage
		strike.scale = Vector2(area_mult, area_mult)


func apply_upgrade(upgrade_name: String) -> void:
	if upgrade_name == "projectile_count":
		strike_base_count += 1
	super.apply_upgrade(upgrade_name)
