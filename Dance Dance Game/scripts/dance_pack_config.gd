class_name DancePackConfig
extends Resource
## Master Inspector configuration resource for a 10-level Dance Dance Game pack.
##
## HOW TO SWAP CUSTOM BACKGROUND IMAGES & CUSTOM MUSIC PER LEVEL:
## Option 1 — Open `res://config/dance_pack.tres` in the Godot Inspector and drag:
##            - textures into `Quick Swap Overrides -> quick_background_images` (slots 0..9)
##            - audio streams into `Quick Swap Overrides -> quick_music_tracks` (slots 0..9)
##            OR expand `Level Settings (10 Levels) -> level_configs` to edit titles,
##            BPM, sync offset, background dim, accent colors, difficulty, or custom charts.
## Option 2 — Replace files directly on disk:
##            - `res://assets/backgrounds/level_01_bg.png` .. `level_10_bg.png`
##            - `res://assets/music/level_01.wav` .. `level_10.wav`
## Option 3 — Click the "Customize" button on any stage inside the running game!

@export_group("Game Branding")
@export var game_title: String = "NEON STEP"
@export var game_subtitle: String = "10-Level Arrow-Key Dance Game • Custom Backgrounds & Music"
## Unique save ID. Change this when duplicating `dance_pack.tres` for a new themed pack.
@export var pack_id: String = "neon_step_default"

@export_group("Quick Swap Overrides")
## Optional fast override list: any non-null Texture2D at slot i replaces level i's background.
@export var quick_background_images: Array[Texture2D] = []
## Optional fast override list: any non-null AudioStream at slot i replaces level i's music.
@export var quick_music_tracks: Array[AudioStream] = []

@export_group("Gameplay Defaults")
## True = all 10 levels unlocked immediately so players can jump to any stage/song.
## False = unlock levels sequentially by clearing the previous level.
@export var unlock_all_levels: bool = true
## True = classic DDR Up-Scroll (arrows rise to top receptors). False = Down-Scroll.
@export var up_scroll_default: bool = true
## Global starting background dim override offset (0.0 uses each level's tuned dim).
@export_range(-0.25, 0.35, 0.02) var global_dim_bias: float = 0.0

@export_group("Level Settings (10 Levels)")
@export var level_configs: Array[DanceLevelData] = []


func get_level_count() -> int:
	return maxi(1, level_configs.size())


func get_level_data(index: int) -> DanceLevelData:
	if index >= 0 and index < level_configs.size() and level_configs[index] != null:
		return level_configs[index]
	var fallback := DanceLevelData.new()
	fallback.level_title = "Stage %02d" % (index + 1)
	fallback.bpm = 106.0 + float(index) * 7.5
	fallback.star_rating = clampi(index + 1, 1, 10)
	fallback.chart_complexity = clampi(index + 1, 1, 10)
	fallback.chart_seed = 1001 + index * 137
	return fallback


func get_pack_background(index: int) -> Texture2D:
	var override_tex: Texture2D = null
	if index >= 0 and index < quick_background_images.size():
		override_tex = quick_background_images[index]
	return get_level_data(index).get_resolved_background(override_tex)


func get_pack_music(index: int) -> AudioStream:
	var override_stream: AudioStream = null
	if index >= 0 and index < quick_music_tracks.size():
		override_stream = quick_music_tracks[index]
	return get_level_data(index).get_resolved_music(override_stream)
