extends Weapon

@export var projectile_scene: PackedScene = preload("res://weapons/projectiles/KnifeProjectile.tscn")
@export var projectile_count: int = 1
@export var projectile_speed: float = 620.0


func attack() -> void:
	super.attack()
	if not projectile_scene:
		return

	var direction := get_player_facing()
	var count := get_effective_amount(projectile_count)
	if is_evolved:
		count += 1
	var area_mult := get_effective_area()
	var spd := projectile_speed

	for i in range(count):
		var proj := projectile_scene.instantiate()
		get_tree().current_scene.add_child(proj)

		var spread := 0.0
		var perp := direction.orthogonal()
		var offset_pos := Vector2.ZERO
		if count > 1:
			var idx_off := float(i) - float(count - 1) * 0.5
			spread = idx_off * 0.08
			offset_pos = perp * (idx_off * 10.0)

		var shot_dir := direction.rotated(spread)
		proj.global_position = global_position + offset_pos
		if proj.has_method("setup"):
			proj.setup(
				shot_dir,
				spd,
				damage,
				2 if is_evolved else 0,
				area_mult,
				get_crit_chance(),
				get_crit_multiplier(),
				is_evolved
			)
		else:
			proj.direction = shot_dir
			proj.rotation = shot_dir.angle()
			proj.damage = damage
			proj.scale = Vector2(area_mult, area_mult)


func apply_upgrade(upgrade_name: String) -> void:
	if upgrade_name == "projectile_count":
		projectile_count += 1
	super.apply_upgrade(upgrade_name)
