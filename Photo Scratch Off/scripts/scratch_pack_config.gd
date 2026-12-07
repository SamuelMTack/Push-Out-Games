class_name ScratchPackConfig
extends Resource
## Master Inspector configuration resource for Photo Scratch Off.
##
## HOW TO SWAP IN YOUR OWN PHOTOS:
## Option 1 — Open `res://config/scratch_pack.tres` in the Godot Inspector and drop
##            textures into `Quick Image Swap -> quick_photo_images` (slots 0..11)
##            OR expand `Photo Collection -> photo_configs` to customize titles,
##            captions, foil colors, hardness, and point values.
## Option 2 — Replace `res://assets/photos/photo_01.png` .. `photo_12.png` on disk.

@export_group("Game Branding")
@export var game_title: String = "Gilded Foil"
@export var game_subtitle: String = "Photo Scratch-Off Incremental • 12 Collector Prints"
## Unique ID used for save files & cached scratch masks. Change when cloning this template!
@export var pack_id: String = "gilded_foil_default"

@export_group("Quick Image Swap")
## Optional fast override list: any non-null Texture2D at slot i replaces photo_configs[i].photo_texture.
@export var quick_photo_images: Array[Texture2D] = []

@export_group("Gameplay & Gallery Tuning")
## Fraction of total foil removed required to trigger the celebratory auto-peel completion wave (0.85..0.99).
@export_range(0.80, 0.99, 0.01) var completion_threshold: float = 0.92

## Internal resolution of the longest side of the per-photo scratch mask. Higher = finer strokes, slightly more CPU.
@export_range(160, 320, 16) var mask_max_dimension: int = 240

## When true, all photos can be scratched in any order right from the start.
@export var unlock_all_photos: bool = false

## Extra payout multiplier awarded when re-foiling & scratching a previously completed photo.
@export_range(1.0, 3.0, 0.05) var replay_bonus_multiplier: float = 1.25

## When true, Gallery thumbnails & Lightbox default to edge-to-edge crop instead of full-image fit.
@export var crop_to_fill_gallery: bool = false

## Developer helper: temporarily unlock every photo in the Gallery for quick previewing.
@export var debug_unlock_all_gallery: bool = false

@export_group("Photo Collection")
@export var photo_configs: Array[ScratchPhotoData] = []


func get_photo_count() -> int:
	return maxi(1, photo_configs.size())


func get_photo_data(index: int) -> ScratchPhotoData:
	if index >= 0 and index < photo_configs.size() and photo_configs[index] != null:
		return photo_configs[index]
	var fallback := ScratchPhotoData.new()
	fallback.photo_title = "Print #%02d" % (index + 1)
	fallback.location_subtitle = "Studio Archive"
	fallback.foil_hardness = 1.0 + float(index) * 0.65
	fallback.total_foil_points = 360.0 * pow(1.85, float(index))
	fallback.completion_bonus = 200.0 * pow(1.85, float(index))
	return fallback


func get_photo_texture(index: int) -> Texture2D:
	var override_tex: Texture2D = null
	if index >= 0 and index < quick_photo_images.size():
		override_tex = quick_photo_images[index]
	return get_photo_data(index).get_resolved_texture(override_tex)
