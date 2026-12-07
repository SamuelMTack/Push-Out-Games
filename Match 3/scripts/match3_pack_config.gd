class_name Match3PackConfig
extends Resource
## Master configuration resource for a 10-level HuniePop-style Match-3 game.
##
## TO CREATE A NEW THEMED GAME WITH YOUR OWN 30 IMAGES (10 LEVELS x 3 STAGES):
## 1. Open `res://config/match3_pack.tres` in the Godot Inspector.
## 2. Under `Game Branding`, update `game_title`, `game_subtitle`, and `pack_id`
##    (changing `pack_id` keeps saved gallery unlocks separate from other packs).
## 3. Expand `Level Settings -> level_configs` (elements 0..9) and drag your
##    3 stage images into `stage_1_image`, `stage_2_image`, and `stage_3_image`,
##    and optionally tune `stage_1_points`, `stage_2_points`, `stage_3_points`.
##    OR replace the PNG files directly in `res://assets/levels/level_01_stage_1.png`
##    through `level_10_stage_3.png`!

@export_group("Game Branding")
## Main title displayed on the Main Menu.
@export var game_title: String = "Heartbloom Match"

## Short tagline shown beneath the title on the Main Menu.
@export var game_subtitle: String = "10 Dates • 30 Unlockable Gallery Portraits"

## Unique save identifier. Change this when cloning the template so save files stay separate.
@export var pack_id: String = "heartbloom_default"

@export_group("Board Dimensions")
## Number of columns on the Match-3 board (HuniePop uses wide 7-8 column boards).
@export_range(6, 9, 1) var board_columns: int = 8

## Number of rows on the Match-3 board.
@export_range(6, 8, 1) var board_rows: int = 7

@export_group("Gameplay Defaults")
## When true, defaults to HuniePop-style free row/column drag sliding.
## When false, defaults to classic adjacent tile swapping. (Players can also toggle in-game.)
@export var slide_mode_default: bool = true

## When true, all 10 levels can be played in any order.
## When false, players unlock each level by reaching Stage 3 on the previous level.
@export var unlock_all_levels: bool = true

## When true, pulses a gentle valid move hint after a few seconds of inactivity.
@export var auto_hints_default: bool = true

## When false (default), all 3 images per level start locked in the Gallery and must be
## reached with points (`stage_1_points`, `stage_2_points`, `stage_3_points`).
## Before Stage 1 is reached, the side panel shows `intro_image` (or a frosted preview).
@export var start_with_stage_1_revealed: bool = false

## When true, stretches portrait images to fill frames cleanly (`COVER`).
## When false (recommended for mixed aspect ratios), fits entire image without cropping.
@export var portrait_crop_to_fill: bool = false

## Optional developer toggle to unlock all 30 gallery images for quick testing.
@export var debug_unlock_all_gallery: bool = false

@export_group("Level Settings (10 Levels)")
## Array of Match3LevelData resources. Each entry holds 3 stage images & 3 point thresholds.
@export var level_configs: Array[Match3LevelData] = []


func get_level_count() -> int:
	return maxi(1, level_configs.size())


func get_total_image_count() -> int:
	return get_level_count() * 3


func get_level_config(index: int) -> Match3LevelData:
	if index >= 0 and index < level_configs.size() and level_configs[index] != null:
		return level_configs[index]
	var fallback := Match3LevelData.new()
	fallback.level_title = "Level %d" % (index + 1)
	fallback.subtitle = "Stage Showcase"
	fallback.stage_1_points = 300 + index * 75
	fallback.stage_2_points = 700 + index * 175
	fallback.stage_3_points = 1200 + index * 275
	fallback.moves_limit = 22 + mini(index, 6)
	fallback.gem_type_count = 5 if index < 2 else (6 if index < 6 else 7)
	return fallback
