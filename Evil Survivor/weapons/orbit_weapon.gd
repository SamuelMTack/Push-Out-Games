extends Weapon

@export var orbit_radius: float = 100.0
@export var orbit_speed: float = 2.6
@export var projectile_count: int = 2

var projectiles: Array = []
var projectile_scene_ref: PackedScene = preload("res://weapons/OrbitProjectile.tscn")
var _orbit_angle: float = 0.0


func _ready() -> void:
	super._ready()
	if is_evolved and projectile_count < 4:
		projectile_count = 4
	update_projectiles()


func attack() -> void:
	# Passive orbiting weapon; always active
	pass


func _process(delta: float) -> void:
	var eff_speed := orbit_speed * get_effective_speed_mult() * (1.35 if is_evolved else 1.0)
	_orbit_angle = fmod(_orbit_angle + eff_speed * delta, TAU)

	var count := projectiles.size()
	if count == 0:
		return
	var eff_radius := orbit_radius * (1.15 if is_evolved else 1.0)
	for i in range(count):
		var proj: Node2D = projectiles[i]
		if is_instance_valid(proj):
			var angle := _orbit_angle + (float(i) * TAU / float(count))
			proj.position = Vector2(cos(angle), sin(angle)) * eff_radius


func update_stats(player_ref) -> void:
	super.update_stats(player_ref)
	update_projectiles()


func update_projectiles() -> void:
	for p in projectiles:
		if is_instance_valid(p):
			p.queue_free()
	projectiles.clear()

	var total := get_effective_amount(projectile_count)
	for i in range(total):
		var proj := projectile_scene_ref.instantiate()
		add_child(proj)
		if is_evolved:
			proj.modulate = Color(1.0, 0.88, 0.35, 1.0)
		proj.setup(damage, get_crit_chance(), get_crit_multiplier())
		projectiles.append(proj)


func apply_upgrade(upgrade_name: String) -> void:
	match upgrade_name:
		"projectile_count":
			projectile_count += 1
		"projectile_speed":
			orbit_speed += 0.5
		"projectile_size":
			orbit_radius += 12.0
	super.apply_upgrade(upgrade_name)
	update_projectiles()


func upgrade() -> void:
	projectile_count += 1
	orbit_speed += 0.4
	super.upgrade()
	update_projectiles()
