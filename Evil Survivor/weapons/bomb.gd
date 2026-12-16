extends Weapon

@export var explosion_radius: float = 105.0
@export var fuse_time: float = 1.6
@export var projectile_count: int = 1

var bomb_scene_ref: PackedScene = preload("res://weapons/BombProjectile.tscn")


func attack() -> void:
	super.attack()
	if not bomb_scene_ref:
		return

	var count := get_effective_amount(projectile_count)
	var targets := get_all_targets()
	targets.shuffle()
	var eff_radius := explosion_radius * get_effective_area() * (1.45 if is_evolved else 1.0)

	for i in range(count):
		var bomb := bomb_scene_ref.instantiate()
		get_tree().current_scene.add_child(bomb)
		bomb.global_position = global_position

		var target_pos: Vector2
		if i < targets.size():
			target_pos = targets[i].global_position
		else:
			var ang := randf() * TAU
			target_pos = global_position + Vector2(cos(ang), sin(ang)) * randf_range(90.0, 220.0)

		var tween := bomb.create_tween()
		tween.tween_property(bomb, "global_position", target_pos, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

		bomb.setup(damage, eff_radius, fuse_time, get_crit_chance(), get_crit_multiplier(), is_evolved)


func apply_upgrade(upgrade_name: String) -> void:
	match upgrade_name:
		"projectile_size":
			explosion_radius += 22.0
		"projectile_count":
			projectile_count += 1
	super.apply_upgrade(upgrade_name)
