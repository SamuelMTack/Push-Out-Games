class_name PuzzlePackConfig
extends Resource
## Master configuration resource for a 10-level jigsaw puzzle game.
##
## TO CREATE A NEW GAME WITH DIFFERENT IMAGES:
## 1. Open `res://config/puzzle_pack.tres` in the Godot Inspector.
## 2. Drag your 10 new images into the `level_images` array variable below.
## 3. Update `game_title`, `game_subtitle`, and `puzzle_pack_id` (so save data stays separate).
## 4. Optionally rename levels or adjust grid sizes inside `level_configs`.

@export_group("Game Branding")
## Main title displayed on the Main Menu.
@export var game_title: String = "Jigsaw Puzzle"

## Short tagline shown beneath the title on the Main Menu.
@export var game_subtitle: String = "Classic 10-Level Picture Puzzles"

## Unique save identifier. Change this when making a new themed game so
## saved completion status and best times don't mix with another pack.
@export var puzzle_pack_id: String = "default_pack"

@export_group("Quick Image Swap (10 Levels)")
## Primary image variable for all 10 levels (Slot 0 = Level 1 ... Slot 9 = Level 10).
## Supports any aspect ratio (PNG, JPG, WebP, SVG) — pieces auto-fit without stretching.
@export var level_images: Array[Texture2D] = []

@export_group("Gameplay Defaults")
## Snap tolerance as a fraction of the smaller piece dimension.
## Higher values make pieces snap from farther away.
@export_range(0.15, 0.75, 0.01) var default_snap_ratio: float = 0.36

## Minimum snap distance in pixels so higher-level smaller pieces stay easy to snap.
@export_range(16.0, 120.0, 1.0, "suffix:px") var min_snap_distance_px: float = 32.0

## When true, all 10 levels can be played in any order.
## When false, players unlock each level by beating the previous one.
@export var unlock_all_levels: bool = true

## Default visibility of the translucent ghost guide image on the puzzle board.
@export var ghost_guide_default: bool = true

@export_group("Level Settings")
## Titles, grid dimensions (columns x rows), and optional overrides per level.
@export var level_configs: Array[PuzzleLevelData] = []

const DEFAULT_GRIDS: Array[Vector2i] = [
	Vector2i(2, 2), # Level 1  -  4 pieces
	Vector2i(3, 2), # Level 2  -  6 pieces
	Vector2i(3, 3), # Level 3  -  9 pieces
	Vector2i(4, 3), # Level 4  - 12 pieces
	Vector2i(5, 3), # Level 5  - 15 pieces
	Vector2i(4, 4), # Level 6  - 16 pieces
	Vector2i(5, 4), # Level 7  - 20 pieces
	Vector2i(6, 4), # Level 8  - 24 pieces
	Vector2i(6, 5), # Level 9  - 30 pieces
	Vector2i(7, 5), # Level 10 - 35 pieces
]


func get_level_count() -> int:
	var count := maxi(level_configs.size(), level_images.size())
	return maxi(1, count)


func get_level_config(index: int) -> PuzzleLevelData:
	if index >= 0 and index < level_configs.size() and level_configs[index] != null:
		return level_configs[index]
	var fallback := PuzzleLevelData.new()
	fallback.level_title = "Level %d" % (index + 1)
	var grid := DEFAULT_GRIDS[clampi(index, 0, DEFAULT_GRIDS.size() - 1)]
	fallback.columns = grid.x
	fallback.rows = grid.y
	return fallback


func get_level_title(index: int) -> String:
	var cfg := get_level_config(index)
	var trimmed := cfg.level_title.strip_edges()
	return trimmed if not trimmed.is_empty() else "Level %d" % (index + 1)


func get_level_grid(index: int) -> Vector2i:
	var cfg := get_level_config(index)
	return Vector2i(cfg.get_columns(), cfg.get_rows())


func get_level_image(index: int) -> Texture2D:
	if index >= 0 and index < level_configs.size() and level_configs[index] != null:
		if level_configs[index].image_override != null:
			return level_configs[index].image_override
	if index >= 0 and index < level_images.size():
		return level_images[index]
	return null


func get_snap_distance(index: int, piece_size: Vector2) -> float:
	if index >= 0 and index < level_configs.size() and level_configs[index] != null:
		var override_dist := level_configs[index].snap_distance_override
		if override_dist > 0.0:
			return override_dist
	var base_dim := minf(piece_size.x, piece_size.y)
	return maxf(min_snap_distance_px, base_dim * default_snap_ratio)
