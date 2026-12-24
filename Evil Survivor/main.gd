extends Node2D

@onready var ui: CanvasLayer = $UI
@onready var player: CharacterBody2D = $Player
@onready var enemy_spawner: Node2D = $EnemySpawner
@onready var parallax_layer: ParallaxLayer = $ParallaxBackground/ParallaxLayer
@onready var parallax_sprite: Sprite2D = $ParallaxBackground/ParallaxLayer/Sprite2D

# Track run statistics
var enemies_defeated: int = 0
var total_experience_gained: int = 0
var coins_collected: int = 0
var end_screen_shown: bool = false

const END_SCREEN_SCENE := preload("res://end_screen.tscn")
var end_screen_instance: Control


func _ready() -> void:
	get_tree().paused = false
	ui.level_completed.connect(_on_level_completed)

	var current_stage: int = 1
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		current_stage = clampi(int(gm.current_level), 1, gm.MAX_LEVELS)
		if gm.has_method("record_hero_played"):
			gm.record_hero_played(gm.selected_character)
		var sm := get_node_or_null("/root/SteamManager")
		if sm != null:
			sm.set_rich_presence("Stage %d: %s" % [current_stage, gm.get_level_name(current_stage)])

	# Load stage background
	var bg_path := "res://Assets/Backgrounds/battleback%d.png" % current_stage
	if not ResourceLoader.exists(bg_path):
		bg_path = "res://Assets/Backgrounds/battleback1.png"
	if ResourceLoader.exists(bg_path) and parallax_sprite != null:
		parallax_sprite.texture = load(bg_path)
		parallax_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
		parallax_sprite.region_enabled = true
		parallax_sprite.centered = false

	# Dynamically cover viewport up to 4K / ultrawide / any UI scale
	_update_parallax_coverage()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_update_parallax_coverage):
		vp.size_changed.connect(_update_parallax_coverage)
	var ds := get_node_or_null("/root/DisplaySettings")
	if ds != null and not ds.display_changed.is_connected(_update_parallax_coverage):
		ds.display_changed.connect(_update_parallax_coverage)

	# Start stage music
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.play_level_music(current_stage)


func _exit_tree() -> void:
	var ds := get_node_or_null("/root/DisplaySettings")
	if ds != null and ds.display_changed.is_connected(_update_parallax_coverage):
		ds.display_changed.disconnect(_update_parallax_coverage)


func _update_parallax_coverage() -> void:
	if parallax_layer == null or parallax_sprite == null or parallax_sprite.texture == null:
		return
	var tex_size := parallax_sprite.texture.get_size()
	if tex_size.x <= 1.0 or tex_size.y <= 1.0:
		return

	var vp := get_viewport()
	var vis_size := vp.get_visible_rect().size if vp != null else Vector2(1280.0, 720.0)
	var zoom_scale := 1.0
	if is_instance_valid(player) and player.has_node("Camera2D"):
		var cam: Camera2D = player.get_node("Camera2D")
		if cam != null and cam.zoom.x > 0.01 and cam.zoom.y > 0.01:
			zoom_scale = minf(cam.zoom.x, cam.zoom.y)

	var needed_w := (vis_size.x / zoom_scale) + 512.0
	var needed_h := (vis_size.y / zoom_scale) + 512.0

	# Mirror repeat period is 2 * texture size (completely seamless at edges)
	var period_w := tex_size.x * 2.0
	var period_h := tex_size.y * 2.0
	var mult_x := maxi(1, int(ceil(needed_w / period_w)))
	var mult_y := maxi(1, int(ceil(needed_h / period_h)))

	var cover_w := float(mult_x) * period_w
	var cover_h := float(mult_y) * period_h

	parallax_sprite.region_rect = Rect2(0.0, 0.0, cover_w, cover_h)
	parallax_layer.motion_mirroring = Vector2(cover_w, cover_h)


func _on_level_completed() -> void:
	_show_end_screen(true)


func _on_player_died() -> void:
	_show_end_screen(false)


func _show_end_screen(victory: bool) -> void:
	if end_screen_shown:
		return
	end_screen_shown = true

	get_tree().paused = true
	if ui.has_method("close_all_modals"):
		ui.close_all_modals()

	end_screen_instance = END_SCREEN_SCENE.instantiate()
	ui.add_child(end_screen_instance)

	var stage_num := 1
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		stage_num = int(gm.current_level)
		gm.total_enemies_defeated += enemies_defeated
		gm.total_experience_gained += total_experience_gained
		if victory:
			gm.complete_level(stage_num)
		else:
			gm.save_game()

	var stats := {
		"time_survived": ui.game_time,
		"enemies_defeated": enemies_defeated,
		"player_level": player.current_level if is_instance_valid(player) else ui.current_level,
		"experience_gained": total_experience_gained,
		"coins_collected": coins_collected,
		"current_level": stage_num,
		"victory": victory
	}

	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		if victory:
			am.play_victory_music()
		else:
			am.play_game_over_music()

	end_screen_instance.show_stats(stats)


func register_enemy_defeat() -> void:
	enemies_defeated += 1
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_method("record_enemy_kill"):
		gm.record_enemy_kill(enemies_defeated)
	if ui and ui.has_method("update_kills"):
		ui.update_kills(enemies_defeated)


func register_experience_gain(amount: float) -> void:
	total_experience_gained += int(round(amount))


func register_coins_collected(amount: int) -> void:
	coins_collected += amount
