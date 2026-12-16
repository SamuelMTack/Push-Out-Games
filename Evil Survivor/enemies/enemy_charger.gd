extends "res://enemy.gd"

enum State { CHASE, PREPARE, CHARGE, COOLDOWN }
var state: int = State.CHASE

var charge_speed: float = 360.0
var normal_speed: float = 85.0
var charge_direction: Vector2 = Vector2.ZERO
var timer: float = 0.0


func _ready() -> void:
	speed = normal_speed
	max_health = 55.0
	contact_damage = 8.0
	super._ready()


func _physics_process(delta: float) -> void:
	if is_dead or not is_instance_valid(player):
		return

	if tick_freeze(delta):
		return

	match state:
		State.CHASE:
			var direction := (player.global_position - global_position).normalized()
			velocity = direction * normal_speed
			move_and_slide()
			if has_node("Sprite2D") and absf(direction.x) > 0.05:
				$Sprite2D.flip_h = direction.x < 0.0
			check_player_contact(delta, 1.0)

			if global_position.distance_to(player.global_position) < 220.0:
				state = State.PREPARE
				timer = 0.45
				modulate = Color(1.0, 0.35, 0.25, 1.0)
				velocity = Vector2.ZERO

		State.PREPARE:
			timer -= delta
			velocity = Vector2.ZERO
			if timer <= 0.0:
				state = State.CHARGE
				timer = 0.85
				charge_direction = (player.global_position - global_position).normalized()

		State.CHARGE:
			velocity = charge_direction * charge_speed
			move_and_slide()
			check_player_contact(delta, 1.5)

			timer -= delta
			if timer <= 0.0:
				state = State.COOLDOWN
				timer = 1.25
				modulate = default_color

		State.COOLDOWN:
			velocity = Vector2.ZERO
			timer -= delta
			check_player_contact(delta, 1.0)
			if timer <= 0.0:
				state = State.CHASE
