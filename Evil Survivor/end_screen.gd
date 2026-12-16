extends Control

@onready var title_label: Label = %TitleLabel
@onready var stage_name_label: Label = %StageNameLabel
@onready var time_label: Label = %TimeLabel
@onready var enemies_label: Label = %EnemiesLabel
@onready var level_label: Label = %LevelLabel
@onready var exp_label: Label = %ExpLabel
@onready var coins_label: Label = %CoinsLabel
@onready var next_level_button: Button = %NextLevelButton
@onready var retry_button: Button = %RetryButton
@onready var level_select_button: Button = %LevelSelectButton
@onready var main_menu_button: Button = %MainMenuButton

var stats: Dictionary = {
	"time_survived": 0.0,
	"enemies_defeated": 0,
	"player_level": 1,
	"experience_gained": 0,
	"coins_collected": 0,
	"current_level": 1,
	"victory": true
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	next_level_button.pressed.connect(_on_next_level_pressed)
	retry_button.pressed.connect(_on_retry_pressed)
	level_select_button.pressed.connect(_on_level_select_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)


func show_stats(game_stats: Dictionary) -> void:
	stats = game_stats

	var stage_num := int(stats.get("current_level", 1))
	var max_stages := 10
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		max_stages = gm.MAX_LEVELS
		stage_name_label.text = "Stage %d: %s" % [stage_num, gm.get_level_name(stage_num)]
	else:
		stage_name_label.text = "Stage %d" % stage_num

	var victory := bool(stats.get("victory", true))
	if victory:
		title_label.text = "STAGE COMPLETE!"
		title_label.modulate = Color(0.45, 0.98, 0.55, 1.0)
		next_level_button.visible = stage_num < max_stages
		retry_button.text = "Replay Stage"
	else:
		title_label.text = "GAME OVER"
		title_label.modulate = Color(1.0, 0.35, 0.35, 1.0)
		next_level_button.visible = false
		retry_button.text = "Retry Stage"

	var time_val := float(stats.get("time_survived", 0.0))
	var minutes := int(time_val) / 60
	var seconds := int(time_val) % 60
	time_label.text = "Time Survived: %02d:%02d" % [minutes, seconds]
	enemies_label.text = "Enemies Defeated: %d" % int(stats.get("enemies_defeated", 0))
	level_label.text = "Hero Level: %d" % int(stats.get("player_level", 1))
	exp_label.text = "Experience Gained: %d" % int(stats.get("experience_gained", 0))
	coins_label.text = "Coins Collected: %d" % int(stats.get("coins_collected", 0))

	if next_level_button.visible:
		next_level_button.grab_focus()
	else:
		retry_button.grab_focus()


func _play_click() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("ui_click", 0.04, 0.85)


func _on_next_level_pressed() -> void:
	_play_click()
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		gm.current_level = mini(gm.MAX_LEVELS, int(stats.get("current_level", 1)) + 1)
	get_tree().paused = false
	get_tree().change_scene_to_file("res://main.tscn")


func _on_retry_pressed() -> void:
	_play_click()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://main.tscn")


func _on_level_select_pressed() -> void:
	_play_click()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://level_select.tscn")


func _on_main_menu_pressed() -> void:
	_play_click()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://title_screen.tscn")
