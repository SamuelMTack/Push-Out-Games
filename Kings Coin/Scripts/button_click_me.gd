extends Button
## Plays the Chicken & Falling Eggs animation when Start Game is pressed.

@onready var eggs: AnimatedSprite2D = %Eggs
@onready var chicken: AnimatedSprite2D = %Chicken


func _on_button_down() -> void:
	if chicken != null:
		chicken.frame = 1
	if eggs != null:
		eggs.play(&"Falling_eggs")


func _on_button_up() -> void:
	if chicken != null:
		chicken.frame = 0
