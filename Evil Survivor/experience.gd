extends Area2D

@export var experience_value: float = 20.0
@export var pickup_range: float = 65.0

var player: CharacterBody2D
var is_magnetized: bool = false
var _collected: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	add_to_group("experience")
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is CharacterBody2D:
		player = players[0]


func _physics_process(delta: float) -> void:
	if _collected or not is_instance_valid(player):
		return

	var current_pickup_range := float(player.pickup_range) if "pickup_range" in player else pickup_range
	var to_player := player.global_position - global_position
	var distance := to_player.length()

	if is_magnetized or distance < current_pickup_range:
		var spd := 820.0 if is_magnetized else 420.0
		if distance > 1.0:
			global_position += (to_player / distance) * spd * delta


func magnetize(target: CharacterBody2D) -> void:
	is_magnetized = true
	player = target


func _on_body_entered(body: Node) -> void:
	if _collected or not is_instance_valid(body):
		return
	if body.is_in_group("player"):
		_collected = true
		body.add_experience(experience_value)
		queue_free()
