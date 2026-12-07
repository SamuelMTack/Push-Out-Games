class_name PuzzleLevelData
extends Resource
## Configuration for a single jigsaw puzzle level.
## Edit these inside `res://config/puzzle_pack.tres` under `level_configs`.

## Display name shown on the Level Select card, HUD, and Victory popup.
@export var level_title: String = "Untitled Puzzle"

## Number of horizontal puzzle columns.
@export_range(2, 12, 1) var columns: int = 3

## Number of vertical puzzle rows.
@export_range(2, 12, 1) var rows: int = 3

@export_group("Optional Overrides")
## Optional per-level image override. Leave empty to automatically use
## the corresponding entry in `PuzzlePackConfig.level_images[index]`.
@export var image_override: Texture2D

## Optional snap distance in pixels. Keep at 0.0 to use the pack's
## automatic piece-size-proportional snap radius.
@export_range(0.0, 200.0, 1.0, "suffix:px") var snap_distance_override: float = 0.0


func get_columns() -> int:
	return maxi(2, columns)


func get_rows() -> int:
	return maxi(2, rows)


func get_piece_count() -> int:
	return get_columns() * get_rows()
