class_name ShooterPackConfig
extends Resource
## Master Inspector configuration resource for Space Ship Idle Shooter.
##
## HOW TO SWAP IN YOUR OWN 10 GALLERY IMAGES:
## Option 1 — Open `res://config/shooter_pack.tres` in the Godot Inspector and drop
##            textures into `Quick Image Swap -> quick_gallery_images` (slots 0..9)
##            OR expand `Gallery Collection -> gallery_items` to edit titles,
##            captions, sector labels, accent colors, and Total Point unlock milestones.
## Option 2 — Replace `res://assets/gallery/gallery_01.png` .. `gallery_10.png` on disk.

@export_group("Game Branding")
@export var game_title: String = "Starfall Arsenal"
@export var game_subtitle: String = "Space Ship Idle Shooter • 10 Unlockable Gallery Images"
## Unique ID used to isolate save files when duplicating this template for new games.
@export var pack_id: String = "starfall_arsenal_default"

@export_group("Quick Image Swap")
## Optional fast override list: any non-null Texture2D at slot i replaces gallery_items[i].image_texture.
@export var quick_gallery_images: Array[Texture2D] = []

@export_group("Gallery & Creator Tuning")
## When true, Gallery thumbnails & Lightbox default to edge-to-edge crop instead of full-image fit.
@export var crop_to_fill_gallery: bool = false

## Global multiplier applied to every gallery image's unlock_points threshold (e.g. 0.5 for faster unlocks).
@export_range(0.1, 10.0, 0.05) var unlock_threshold_scale: float = 1.0

## Developer helper: temporarily unlock all 10 Gallery Images for quick inspection (uncheck before exporting).
@export var debug_unlock_all_gallery: bool = false

@export_group("Gallery Collection (10 Images)")
@export var gallery_items: Array[GalleryImageData] = []


func get_gallery_count() -> int:
	return maxi(1, gallery_items.size())


func get_gallery_data(index: int) -> GalleryImageData:
	if index >= 0 and index < gallery_items.size() and gallery_items[index] != null:
		return gallery_items[index]
	var fallback := GalleryImageData.new()
	fallback.image_title = "Archive #%02d" % (index + 1)
	fallback.sector_subtitle = "Sector %02d" % (index + 1)
	fallback.unlock_points = 150.0 * pow(3.2, float(index))
	return fallback


func get_unlock_points(index: int) -> float:
	var raw: float = get_gallery_data(index).unlock_points
	return maxf(1.0, round(raw * unlock_threshold_scale))


func get_gallery_texture(index: int) -> Texture2D:
	var override_tex: Texture2D = null
	if index >= 0 and index < quick_gallery_images.size():
		override_tex = quick_gallery_images[index]
	return get_gallery_data(index).get_resolved_texture(override_tex)
