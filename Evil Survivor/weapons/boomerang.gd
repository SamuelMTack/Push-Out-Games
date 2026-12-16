extends Weapon

@export var speed: float = 420.0
@export var range_distance: float = 300.0
@export var return_speed: float = 620.0
@export var projectile_count: int = 1

var boomerang_scene_ref: PackedScene = preload("res://weapons/BoomerangProjectile.tscn")


func attack() -> void:
	super.attack()
	if not boomerang_scene_ref:
		return

	var count := get_effective_amount(projectile_count)
	if is_evolved:
		count += 1
	var nearest := get_nearest_enemy()
	var base_dir := get_player_facing()
	if nearest:
		base_dir = (nearest.global_position - global_position).normalized()

	var area_mult := get_effective_area() * (1.3 if is_evolved else 1.0)
	var spd_mult := get_effective_speed_mult()

	for i in range(count):
		var proj := boomerang_scene_ref.instantiate()
		get_tree().current_scene.add_child(proj)
		proj.global_position = global_position

		var angle_offset := 0.0
		if count > 1:
			angle_offset = (float(i) - float(count - 1) * 0.5) * 0.32
		var dir := base_dir.rotated(angle_offset)
		if is_evolved:
			proj.modulate = Color(1.0, 0.72, 1.0, 1.0)
		proj.setup(
			damage,
			speed * spd_mult,
			range_distance * area_mult,
			return_speed * spd_mult,
			self,
			dir,
			get_crit_chance(),
			get_crit_multiplier(),
			area_mult
		)


func apply_upgrade(upgrade_name: String) -> void:
	match upgrade_name:
		"projectile_speed":
			return_speed += 75.0
		"projectile_count":
			projectile_count += 1
	super.apply_upgrade(upgrade_name)
