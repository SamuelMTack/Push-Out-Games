extends Control
## Main Menu controller for Kings Coin with responsive layout & 4K Options modal.

const OptionsModal := preload("res://Scripts/options_modal.gd")

@onready var timer: Timer = $Timer
@onready var start_button: Button = %Button_Start
@onready var menu_vbox: VBoxContainer = %MenuVBox
@onready var chicken: AnimatedSprite2D = %Chicken
@onready var eggs: AnimatedSprite2D = %Eggs

var _options_modal: Control = null


func _ready() -> void:
	resized.connect(_update_responsive_layout)
	_update_responsive_layout()


func _update_responsive_layout() -> void:
	var vp := get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return

	var s := clampf(minf(vp.x / 1280.0, vp.y / 720.0), 0.72, 1.75)
	if menu_vbox != null:
		var menu_w := clampf(420.0 * s, minf(340.0, vp.x - 48.0), minf(520.0, vp.x - 48.0))
		menu_vbox.custom_minimum_size = Vector2(menu_w, 0.0)

	if chicken != null and eggs != null:
		var sprite_scale := 2.4 * s
		var chicken_pos := Vector2(
			minf(vp.x * 0.82, vp.x * 0.5 + 370.0 * s),
			vp.y * 0.68
		)
		# Keep Chicken & Eggs cleanly framed inside viewport bounds
		chicken_pos.x = minf(chicken_pos.x, vp.x - 90.0 * s)
		chicken.position = chicken_pos
		chicken.scale = Vector2(sprite_scale, sprite_scale)
		# Preserve original relative offset between Chicken and Falling Eggs
		eggs.position = chicken_pos + Vector2(3.30, 14.22) * sprite_scale
		eggs.scale = Vector2(sprite_scale, sprite_scale)


func _on_button_start_pressed() -> void:
	if not timer.is_stopped():
		return
	start_button.disabled = true
	timer.start()


func _on_timer_timeout() -> void:
	get_tree().change_scene_to_file("res://node_2d.tscn")


func _on_button_options_pressed() -> void:
	if _options_modal != null and is_instance_valid(_options_modal):
		return
	_options_modal = OptionsModal.new()
	_options_modal.closed.connect(func() -> void:
		_options_modal = null
	)
	add_child(_options_modal)


func _on_button_exit_pressed() -> void:
	get_tree().quit()
