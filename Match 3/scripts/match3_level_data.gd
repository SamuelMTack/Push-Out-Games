class_name Match3LevelData
extends Resource
## Configuration for a single Match-3 level with 3 point-unlocked side images.
## Edit these inside `res://config/match3_pack.tres` under `level_configs`.

enum GemKind {
	PASSION = 0,   ## Ruby Heart
	ROMANCE = 1,   ## Rose Blossom
	FLIRT = 2,     ## Sapphire Star
	TALENT = 3,    ## Emerald Clover
	SENTIMENT = 4, ## Amber Sun (boosts Passion multiplier faster)
	JOY = 5,       ## Violet Teardrop
	PRISM = 6,     ## Teal Diamond (appears in 7-gem levels)
}

@export_group("Identity & Styling")
## Character or level display name shown on cards, HUD, and gallery sections.
@export var level_title: String = "Untitled Level"

## Short setting or theme subtitle shown underneath the title.
@export var subtitle: String = "Evening Date"

## Accent color used to tint this level's portrait frame, meter, and particles.
@export var accent_color: Color = Color("#FF6B9E")

## Matching this gem awards +50% bonus points during this level.
@export var favorite_gem: GemKind = GemKind.PASSION

@export_group("Board & Difficulty")
## Total number of moves allowed before the level ends.
@export_range(8, 60, 1) var moves_limit: int = 22

## Number of distinct gem colors on the board (5 = big combos, 7 = trickier).
@export_range(5, 7, 1) var gem_type_count: int = 6

## Number of free board shuffles granted at the start of this level.
@export_range(0, 9, 1) var free_shuffles: int = 2

@export_group("Stage Images (3 Unlockable Tiers)")
## Optional intro portrait shown before Stage 1 points are reached.
## Leave empty to show a frosted mystery preview of Stage 1.
@export var intro_image: Texture2D

## Image unlocked when reaching `stage_1_points`.
@export var stage_1_image: Texture2D

## Image unlocked when reaching `stage_2_points`.
@export var stage_2_image: Texture2D

## Image unlocked when reaching `stage_3_points` (also clears the level).
@export var stage_3_image: Texture2D

@export_group("Point Thresholds")
## Points required in a single run to unlock Image 1.
@export_range(50, 50000, 25) var stage_1_points: int = 300

## Points required in a single run to unlock Image 2.
@export_range(100, 100000, 25) var stage_2_points: int = 750

## Points required in a single run to unlock Image 3 and clear the level.
@export_range(150, 200000, 25) var stage_3_points: int = 1300

@export_group("Stage Captions & Quotes")
@export var stage_1_title: String = "First Spark"
@export var stage_1_caption: String = "Nice to finally spend some quiet time together."

@export var stage_2_title: String = "Warm Glow"
@export var stage_2_caption: String = "You're really good at this—keep going!"

@export var stage_3_title: String = "Full Bloom"
@export var stage_3_caption: String = "An unforgettable evening beneath the lights!"


func get_stage_image(stage_idx: int) -> Texture2D:
	match stage_idx:
		0:
			return stage_1_image
		1:
			return stage_2_image
		2:
			return stage_3_image
		_:
			return stage_1_image


func get_stage_threshold(stage_idx: int) -> int:
	var t1: int = maxi(50, stage_1_points)
	var t2: int = maxi(t1 + 50, stage_2_points)
	var t3: int = maxi(t2 + 50, stage_3_points)
	match stage_idx:
		0:
			return t1
		1:
			return t2
		2:
			return t3
		_:
			return t3


func get_all_thresholds() -> PackedInt32Array:
	return PackedInt32Array([
		get_stage_threshold(0),
		get_stage_threshold(1),
		get_stage_threshold(2),
	])


func get_stage_title(stage_idx: int) -> String:
	var fallback: String = "Stage %d" % (stage_idx + 1)
	var raw: String = ""
	match stage_idx:
		0:
			raw = stage_1_title
		1:
			raw = stage_2_title
		2:
			raw = stage_3_title
	var trimmed: String = raw.strip_edges()
	return trimmed if not trimmed.is_empty() else fallback


func get_stage_caption(stage_idx: int) -> String:
	match stage_idx:
		0:
			return stage_1_caption.strip_edges()
		1:
			return stage_2_caption.strip_edges()
		2:
			return stage_3_caption.strip_edges()
		_:
			return ""


func get_clamped_gem_count() -> int:
	return clampi(gem_type_count, 5, 7)


func get_favorite_gem_index() -> int:
	return clampi(int(favorite_gem), 0, get_clamped_gem_count() - 1)


static func get_gem_display_name(gem_idx: int) -> String:
	match gem_idx:
		0:
			return "Passion"
		1:
			return "Romance"
		2:
			return "Flirt"
		3:
			return "Talent"
		4:
			return "Sentiment"
		5:
			return "Joy"
		6:
			return "Prism"
		_:
			return "Gem"
