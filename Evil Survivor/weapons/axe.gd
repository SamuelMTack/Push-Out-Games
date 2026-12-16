extends Weapon

@export var projectile_scene: PackedScene = preload("res://weapons/projectiles/AxeProjectile.tscn")
@export var projectile_count: int = 1


func attack() -> void:
	super.attack()
	if not projectile_scene:
		return

	var count := get_effective_amount(projectile_count)
	if is_evolved:
		count += 2
	var area_mult := get_effective_area()
	var speed_m := get_effective_speed_mult()

	for i in range(count):
		var proj := projectile_scene.instantiate()
		get_tree().current_scene.add_child(proj)
		proj.global_position = global_position
		var spread_x := randf_range(-160.0, 160.0)
		if count > 1:
			var t := (float(i) / float(count - 1)) * 2.0 - 1.0
			spread_x = t * 180.0 + randf_range(-25.0, 25.0)
		if proj.has_method("setup"):
			proj.setup(
				damage,
				Vector2(spread_x, -520.0 * speed_m),
				area_mult * (1.35 if is_evolved else 1.0),
				get_crit_chance(),
				get_crit_multiplier(),
				is_evolved
			)
		else:
			proj.damage = damage
			proj.scale = Vector2(area_mult, area_mult)


func apply_upgrade(upgrade_name: String) -> void:
	if upgrade_name == "projectile_count":
		projectile_count += 1
	super.apply_upgrade(upgrade_name)
