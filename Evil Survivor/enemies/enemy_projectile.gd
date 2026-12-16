extends Area2D

@export var speed: float = 260.0
@export var damage: float = 8.0
@export var lifetime: float = 4.5

var direction: Vector2 = Vector2.RIGHT
var _elapsed: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	add_to_group("enemy_projectile")
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	queue_redraw()


func set_direction(dir: Vector2) -> void:
	direction = dir.normalized() if dir.length_squared() > 0.001 else Vector2.RIGHT
	rotation = direction.angle()


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	_elapsed += delta
	if _elapsed >= lifetime:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if not is_instance_valid(body):
		return
	if body.is_in_group("player"):
		if body.has_method("take_damage"):
			body.take_damage(damage)
		queue_free()
	elif body.is_in_group("walls"):
		queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 9.0, Color(0.95, 0.18, 0.35, 0.45))
	draw_circle(Vector2.ZERO, 5.5, Color(1.0, 0.45, 0.55, 0.95))
	draw_circle(Vector2.ZERO, 2.5, Color(1.0, 0.92, 0.95, 1.0))
