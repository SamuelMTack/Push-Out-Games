extends CharacterBody2D

@export var speed: float = 80.0
@export var max_health: float = 30.0
@export var contact_damage: float = 5.0
@export var exp_drop_chance: float = 1.0
@export var experience_scene: PackedScene = preload("res://Experience.tscn")
@export var damage_indicator_scene: PackedScene = preload("res://DamageIndicator.tscn")
@export var death_particles_scene: PackedScene = preload("res://utils/DeathParticles.tscn")

const PICKUP_SCENE := preload("res://pickups/Pickup.tscn")

var health: float = 30.0
var player: CharacterBody2D
var damage_cooldown: float = 0.0
var default_color: Color = Color.WHITE
var is_dead: bool = false
var freeze_timer: float = 0.0
var _hit_tween: Tween


func _ready() -> void:
	health = max_health
	default_color = modulate
	add_to_group("enemies")

	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is CharacterBody2D:
		player = players[0]


func _physics_process(delta: float) -> void:
	if is_dead or not is_instance_valid(player):
		return

	if tick_freeze(delta):
		return

	var direction := (player.global_position - global_position).normalized()
	velocity = direction * speed
	move_and_slide()

	if has_node("Sprite2D") and absf(direction.x) > 0.05:
		$Sprite2D.flip_h = direction.x < 0.0

	check_player_contact(delta)


func tick_freeze(delta: float) -> bool:
	if freeze_timer > 0.0:
		freeze_timer = maxf(0.0, freeze_timer - delta)
		velocity = Vector2.ZERO
		if freeze_timer <= 0.0:
			modulate = default_color
		return true
	return false


func check_player_contact(delta: float, damage_mult: float = 1.0) -> void:
	if damage_cooldown > 0.0:
		damage_cooldown = maxf(0.0, damage_cooldown - delta)

	for i in range(get_slide_collision_count()):
		var collision := get_slide_collision(i)
		var collider := collision.get_collider()
		if is_instance_valid(collider) and collider.is_in_group("player"):
			if damage_cooldown <= 0.0:
				collider.take_damage(contact_damage * damage_mult)
				damage_cooldown = 0.5
			break


func freeze(duration: float = 5.0) -> void:
	if is_dead:
		return
	freeze_timer = maxf(freeze_timer, duration)
	if _hit_tween and _hit_tween.is_valid():
		_hit_tween.kill()
	modulate = Color(0.45, 0.85, 1.0, 1.0)


func take_damage(amount: float, is_crit: bool = false) -> void:
	if is_dead:
		return

	health -= amount

	if damage_indicator_scene and is_inside_tree():
		var indicator := damage_indicator_scene.instantiate()
		var parent_node := get_tree().current_scene
		if parent_node:
			parent_node.add_child(indicator)
			indicator.setup(amount, global_position, is_crit)

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("hit", 0.14, 0.55)

	if health <= 0.0:
		die()
		return

	# Safe hit flash without awaiting after fatal damage
	if _hit_tween and _hit_tween.is_valid():
		_hit_tween.kill()
	modulate = Color(1.0, 0.3, 0.3, 1.0)
	var restore_col := Color(0.45, 0.85, 1.0, 1.0) if freeze_timer > 0.0 else default_color
	_hit_tween = create_tween()
	_hit_tween.tween_property(self, "modulate", restore_col, 0.12)


func die() -> void:
	if is_dead:
		return
	is_dead = true

	var main: Node = get_tree().current_scene if is_inside_tree() else null
	if main and main.has_method("register_enemy_defeat"):
		main.register_enemy_defeat()

	var parent_node := get_parent()
	if parent_node:
		if death_particles_scene:
			var particles := death_particles_scene.instantiate()
			particles.position = global_position
			parent_node.call_deferred("add_child", particles)

		if randf() < exp_drop_chance and experience_scene:
			var exp_orb := experience_scene.instantiate()
			exp_orb.position = global_position
			parent_node.call_deferred("add_child", exp_orb)

		var luck_mult := 1.0
		if is_instance_valid(player) and player.has_method("get_luck"):
			luck_mult = player.get_luck()
		if randf() < minf(0.35, 0.12 * luck_mult):
			var coin := PICKUP_SCENE.instantiate()
			coin.type = 1 # PickupType.COIN
			coin.value = 10.0
			coin.position = global_position + Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0))
			parent_node.call_deferred("add_child", coin)

	queue_free()
