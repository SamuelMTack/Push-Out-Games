extends StaticBody2D

@export var pickup_scene: PackedScene = preload("res://pickups/Pickup.tscn")
var _is_broken: bool = false


func _ready() -> void:
	add_to_group("breakables")


func take_damage(_amount: float, _is_crit: bool = false) -> void:
	die()


func die() -> void:
	if _is_broken:
		return
	_is_broken = true

	var parent_node := get_parent()
	if pickup_scene and parent_node:
		var pickup := pickup_scene.instantiate()
		pickup.type = randi() % 4
		pickup.position = global_position
		if pickup.type == 0: # HEALTH
			pickup.value = 25.0
		elif pickup.type == 1: # COIN
			pickup.value = 15.0
		parent_node.call_deferred("add_child", pickup)

	queue_free()
