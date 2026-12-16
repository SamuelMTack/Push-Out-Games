extends Node2D

@onready var label: Label = $Label

var speed: float = 42.0
var friction: float = 22.0
var shift_direction: Vector2 = Vector2.UP


func _ready() -> void:
	shift_direction = Vector2(randf_range(-0.55, 0.55), -1.0).normalized()
	z_index = 50


func setup(amount: float, start_pos: Vector2, is_crit: bool = false) -> void:
	global_position = start_pos + Vector2(randf_range(-8.0, 8.0), -10.0)
	if label:
		var val := maxi(1, int(round(amount)))
		label.text = "%d!" % val if is_crit else str(val)
		if is_crit:
			label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.25, 1.0))
			label.add_theme_font_size_override("font_size", 20)
			scale = Vector2(1.25, 1.25)
		else:
			label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
			label.add_theme_font_size_override("font_size", 15)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, 0.55).set_delay(0.35)
	if is_crit:
		tween.tween_property(self, "scale", Vector2.ONE, 0.25).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(queue_free)


func _process(delta: float) -> void:
	global_position += shift_direction * speed * delta
	speed = maxf(0.0, speed - friction * delta)
