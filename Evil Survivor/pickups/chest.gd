extends Area2D

var is_opened: bool = false
var coins_amount: int = 150


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if not is_opened and is_instance_valid(body) and body.is_in_group("player"):
		open_chest()


func open_chest() -> void:
	is_opened = true
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("level_up", 0.02, 0.95)
	var main := get_tree().current_scene
	if main and main.has_method("register_coins_collected"):
		main.register_coins_collected(coins_amount)
	get_tree().call_group("ui", "show_chest_reward", coins_amount)
	queue_free()
