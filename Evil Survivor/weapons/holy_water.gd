extends Weapon

@export var projectile_count: int = 1
var projectile_scene: PackedScene = preload("res://weapons/projectiles/HolyWaterProjectile.tscn")


func attack() -> void:
	super.attack()
	if not projectile_scene:
		return

	var count := get_effective_amount(projectile_count)
	var targets := get_all_targets()
	targets.shuffle()
	var area_mult := get_effective_area()

	for i in range(count):
		var target_pos: Vector2
		if i < targets.size():
			target_pos = targets[i].global_position
		else:
			var ang := randf() * TAU
			target_pos = global_position + Vector2(cos(ang), sin(ang)) * randf_range(80.0, 180.0)

		var projectile := projectile_scene.instantiate()
		get_tree().current_scene.add_child(projectile)
		projectile.global_position = global_position
		projectile.setup(target_pos, damage, 3.5, area_mult, get_crit_chance(), get_crit_multiplier())


func apply_upgrade(upgrade_name: String) -> void:
	if upgrade_name == "projectile_count":
		projectile_count += 1
	super.apply_upgrade(upgrade_name)
