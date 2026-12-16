extends Node

@export var decay: float = 1.4
@export var max_offset: Vector2 = Vector2(28.0, 20.0)
@export var max_roll: float = 0.04

var trauma: float = 0.0
var trauma_power: float = 2.0

@onready var camera: Camera2D = get_parent() as Camera2D


func add_trauma(amount: float) -> void:
	if has_node("/root/DisplaySettings") and get_node("/root/DisplaySettings").reduce_screen_shake:
		return
	trauma = minf(trauma + amount, 1.0)


func _process(delta: float) -> void:
	if camera == null:
		return
	if has_node("/root/DisplaySettings") and get_node("/root/DisplaySettings").reduce_screen_shake:
		if trauma > 0.0:
			trauma = 0.0
			camera.offset = Vector2.ZERO
			camera.rotation = 0.0
		return

	if trauma > 0.0:
		trauma = maxf(trauma - decay * delta, 0.0)
		if trauma <= 0.001:
			trauma = 0.0
			camera.offset = Vector2.ZERO
			camera.rotation = 0.0
		else:
			shake()


func shake() -> void:
	var amount := pow(trauma, trauma_power)
	camera.rotation = max_roll * amount * randf_range(-1.0, 1.0)
	camera.offset.x = max_offset.x * amount * randf_range(-1.0, 1.0)
	camera.offset.y = max_offset.y * amount * randf_range(-1.0, 1.0)
