extends "res://enemy.gd"

@export var shooting_range: float = 280.0
@export var shoot_cooldown: float = 2.2
@export var projectile_scene: PackedScene = preload("res://enemies/EnemyProjectile.tscn")

var current_shoot_cooldown: float = 0.8


func _ready() -> void:
	max_health = 35.0
	speed = 70.0
	contact_damage = 5.0
	super._ready()


func _physics_process(delta: float) -> void:
	if is_dead or not is_instance_valid(player):
		return

	if tick_freeze(delta):
		return

	var to_player := player.global_position - global_position
	var dist := to_player.length()
	var direction := to_player / maxf(dist, 0.001)

	if has_node("Sprite2D") and absf(direction.x) > 0.05:
		$Sprite2D.flip_h = direction.x < 0.0

	if dist > shooting_range:
		velocity = direction * speed
		move_and_slide()
	else:
		velocity = Vector2.ZERO
		current_shoot_cooldown -= delta
		if current_shoot_cooldown <= 0.0:
			shoot(direction)
			current_shoot_cooldown = shoot_cooldown

	check_player_contact(delta, 1.0)


func shoot(direction: Vector2) -> void:
	if not projectile_scene or not is_inside_tree():
		return

	var proj := projectile_scene.instantiate()
	var parent_node := get_parent()
	if parent_node == null:
		proj.queue_free()
		return
	parent_node.add_child(proj)
	proj.global_position = global_position
	if "damage" in proj:
		proj.damage = maxf(6.0, contact_damage * 1.2)
	if proj.has_method("set_direction"):
		proj.set_direction(direction)
	else:
		proj.rotation = direction.angle()
	proj.add_to_group("enemy_projectile")
