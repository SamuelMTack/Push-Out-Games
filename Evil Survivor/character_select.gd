extends Control

@onready var char_list: HBoxContainer = %CharacterList
@onready var hero_preview: TextureRect = %HeroPreview
@onready var description_label: Label = %DescriptionLabel
@onready var start_button: Button = %StartButton

var selected_char_id: String = "knight"
var _char_buttons: Dictionary = {}


func _ready() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.characters.has(gm.selected_character):
		selected_char_id = gm.selected_character

	_populate_list()
	_update_selection()
	start_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu_back") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE):
		_on_back_button_pressed()
		get_viewport().set_input_as_handled()


func _populate_list() -> void:
	for child in char_list.get_children():
		child.queue_free()
	_char_buttons.clear()

	var gm := get_node_or_null("/root/GameManager")
	if gm == null:
		return

	for char_id in gm.characters.keys():
		var char_data: Dictionary = gm.characters[char_id]
		var btn := Button.new()
		btn.text = String(char_data["name"])
		btn.custom_minimum_size = Vector2(145, 48)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_on_char_selected.bind(char_id))
		char_list.add_child(btn)
		_char_buttons[char_id] = btn


func _on_char_selected(char_id: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("ui_click", 0.04, 0.85)
	selected_char_id = char_id
	_update_selection()


func _update_selection() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm == null or not gm.characters.has(selected_char_id):
		return

	gm.selected_character = selected_char_id
	gm.save_game()

	var data: Dictionary = gm.characters[selected_char_id]
	var stats: Dictionary = data["stats"]

	var sprite_path := String(data.get("sprite", ""))
	if hero_preview and sprite_path != "" and ResourceLoader.exists(sprite_path):
		hero_preview.texture = load(sprite_path)

	var might_pct := int(round(float(stats["might"]) * 100.0))
	var cd_pct := int(round(float(stats["cooldown_mult"]) * 100.0))
	description_label.text = "%s\n%s\n\nHP: %d  •  Speed: %d\nMight: %d%%  •  Cooldown: %d%%" % [
		String(data["name"]).to_upper(),
		String(data["description"]),
		int(stats["max_health"]),
		int(stats["speed"]),
		might_pct,
		cd_pct
	]

	for cid in _char_buttons.keys():
		var b: Button = _char_buttons[cid]
		if cid == selected_char_id:
			b.modulate = Color(1.0, 0.90, 0.42, 1.0)
		else:
			b.modulate = Color.WHITE

	start_button.disabled = false


func _on_start_button_pressed() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("ui_confirm", 0.03, 0.90)
	get_tree().change_scene_to_file("res://level_select.tscn")


func _on_back_button_pressed() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("ui_cancel", 0.04, 0.80)
	get_tree().change_scene_to_file("res://title_screen.tscn")
