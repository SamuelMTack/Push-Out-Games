extends Control

@onready var start_button: Button = %StartButton
@onready var shop_button: Button = %ShopButton
@onready var options_button: Button = %OptionsButton
@onready var exit_button: Button = %ExitButton
@onready var display_info_label: Label = %DisplayInfoLabel


func _ready() -> void:
	get_tree().paused = false
	start_button.pressed.connect(_on_start_button_pressed)
	shop_button.pressed.connect(_on_shop_button_pressed)
	options_button.pressed.connect(_on_options_button_pressed)
	exit_button.pressed.connect(_on_exit_button_pressed)
	exit_button.visible = not OS.has_feature("web")

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_menu_music()

	var ds := get_node_or_null("/root/DisplaySettings")
	if ds and not ds.display_changed.is_connected(_refresh_display_badge):
		ds.display_changed.connect(_refresh_display_badge)
	resized.connect(_refresh_display_badge)
	_refresh_display_badge()

	start_button.grab_focus()


func _exit_tree() -> void:
	var ds := get_node_or_null("/root/DisplaySettings")
	if ds and ds.display_changed.is_connected(_refresh_display_badge):
		ds.display_changed.disconnect(_refresh_display_badge)


func _refresh_display_badge() -> void:
	if display_info_label == null:
		return
	var ds := get_node_or_null("/root/DisplaySettings")
	if ds:
		var phys: Vector2i = ds.get_active_render_resolution()
		display_info_label.text = "%d × %d  •  F11 / Alt+Enter: Fullscreen" % [phys.x, phys.y]


func _play_click() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("ui_click", 0.04, 0.85)


func _on_start_button_pressed() -> void:
	_play_click()
	get_tree().change_scene_to_file("res://character_select.tscn")


func _on_shop_button_pressed() -> void:
	_play_click()
	get_tree().change_scene_to_file("res://shop_menu.tscn")


func _on_options_button_pressed() -> void:
	_play_click()
	get_tree().change_scene_to_file("res://options_menu.tscn")


func _on_exit_button_pressed() -> void:
	_play_click()
	get_tree().quit()
