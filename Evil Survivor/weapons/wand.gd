extends Weapon

@export var projectile_scene: PackedScene = preload("res://Projectile.tscn")
@export var projectile_speed: float = 340.0
@export var projectile_count: int = 1


func attack() -> void:
	super.attack()
	if not projectile_scene:
		return

	var targets := get_all_targets()
	if targets.is_empty():
		return

	targets.sort_custom(func(a, b):
		return global_position.distance_squared_to(a.global_position) < global_position.distance_squared_to(b.global_position)
	)

	var total_shots := get_effective_amount(projectile_count)
	if is_evolved:
		total_shots += 1
	var eff_speed := projectile_speed
	var area_mult := get_effective_area()

	for i in range(total_shots):
		var target_node: Node2D = targets[i % targets.size()]
		var proj := projectile_scene.instantiate()
		get_tree().current_scene.add_child(proj)
		proj.global_position = global_position

		var dir := (target_node.global_position - global_position).normalized()
		if i >= targets.size():
			dir = dir.rotated(randf_range(-0.18, 0.18))
		proj.rotation = dir.angle()
		if is_evolved:
			proj.modulate = Color(1.0, 0.92, 0.45, 1.0)
			proj.pierce_count = 3
			proj.hits_remaining = 3
		if proj.has_method("setup"):
			proj.setup(dir, eff_speed, damage, get_crit_chance(), get_crit_multiplier(), area_mult)


func apply_upgrade(upgrade_name: String) -> void:
	match upgrade_name:
		"projectile_count":
			projectile_count += 1
	super.apply_upgrade(upgrade_name)
