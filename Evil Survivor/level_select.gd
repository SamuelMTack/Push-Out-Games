extends Control

@onready var stage_panel: PanelContainer = %StagePanel
@onready var level1_button: Button = %Level1Button
@onready var level2_button: Button = %Level2Button
@onready var level3_button: Button = %Level3Button
@onready var level4_button: Button = %Level4Button
@onready var level5_button: Button = %Level5Button
@onready var level6_button: Button = %Level6Button
@onready var level7_button: Button = %Level7Button
@onready var level8_button: Button = %Level8Button
@onready var level9_button: Button = %Level9Button
@onready var level10_button: Button = %Level10Button
@onready var back_button: Button = %BackButton

var _level_buttons: Array[Button] = []
var unlocked_levels: Dictionary = {
	1: true, 2: false, 3: false, 4: false, 5: false,
	6: false, 7: false, 8: false, 9: false, 10: false
}
var completed_levels: Array = []


func _ready() -> void:
	_level_buttons = [
		level1_button, level2_button, level3_button, level4_button, level5_button,
		level6_button, level7_button, level8_button, level9_button, level10_button
	]

	_load_progress()

	for i in range(_level_buttons.size()):
		var stage_num := i + 1
		_level_buttons[i].pressed.connect(_on_level_button_pressed.bind(stage_num))
	back_button.pressed.connect(_on_back_button_pressed)

	_update_button_states()
	_update_panel_size()
	resized.connect(_update_panel_size)
	level1_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu_back") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE):
		_on_back_button_pressed()
		get_viewport().set_input_as_handled()


func _update_panel_size() -> void:
	if stage_panel == null:
		return
	var vp := get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	var max_w := maxf(400.0, vp.x - 48.0)
	var max_h := maxf(360.0, vp.y - 48.0)
	stage_panel.custom_minimum_size = Vector2(
		clampf(vp.x * 0.56, minf(560.0, max_w), minf(740.0, max_w)),
		clampf(vp.y * 0.80, minf(480.0, max_h), minf(600.0, max_h))
	)


func _load_progress() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm == null:
		return
	completed_levels = gm.completed_levels.duplicate()
	for lvl in gm.completed_levels:
		var n := int(lvl)
		if n >= 1 and n <= 10:
			unlocked_levels[n] = true
		if n < 10:
			unlocked_levels[n + 1] = true
	for lvl in gm.unlocked_levels:
		var n := int(lvl)
		if n >= 1 and n <= 10:
			unlocked_levels[n] = true


func _update_button_states() -> void:
	var gm := get_node_or_null("/root/GameManager")
	for i in range(_level_buttons.size()):
		var stage_num := i + 1
		var btn := _level_buttons[i]
		var is_unlocked := bool(unlocked_levels.get(stage_num, false))
		var is_cleared := stage_num in completed_levels
		var stage_name: String = String(gm.get_level_name(stage_num)) if gm != null else ("Stage %d" % stage_num)

		btn.disabled = not is_unlocked
		if not is_unlocked:
			btn.text = "Stage %d: %s\n[LOCKED]" % [stage_num, stage_name]
		elif is_cleared:
			btn.text = "Stage %d: %s\n★ CLEARED ★" % [stage_num, stage_name]
		else:
			btn.text = "Stage %d: %s" % [stage_num, stage_name]


func _on_level_button_pressed(level: int) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("ui_confirm", 0.03, 0.90)
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		gm.current_level = level
	get_tree().change_scene_to_file("res://main.tscn")


func _on_back_button_pressed() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("ui_cancel", 0.04, 0.80)
	get_tree().change_scene_to_file("res://character_select.tscn")


func unlock_next_level(completed_level: int) -> void:
	if completed_level < 10:
		unlocked_levels[completed_level + 1] = true
		_update_button_states()
