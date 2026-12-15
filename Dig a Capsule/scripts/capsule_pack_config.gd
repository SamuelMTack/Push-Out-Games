class_name CapsulePackConfig
extends Resource
## Master Inspector configuration resource for Dig a Capsule.
##
## HOW TO SWAP IN YOUR OWN 10 GALLERY IMAGES:
## Option 1 — Open `res://config/capsule_pack.tres` in the Godot Inspector and drop
##            textures into `Quick Image Swap -> quick_gallery_images` (slots 0..9)
##            OR expand `Capsule Collection -> gallery_items` to edit titles,
##            captions, strata subtitles, burial depths, bounties, and accent colors.
## Option 2 — Replace `res://assets/gallery/capsule_01.png` .. `capsule_10.png` on disk.

@export_group("Game Branding")
@export var game_title: String = "Dig a Capsule"
@export var game_subtitle: String = "2D Physics Excavation • 10 Buried Gallery Capsules"
## Unique ID used to isolate save files when duplicating this template for new packs.
@export var pack_id: String = "dig_a_capsule_default"

@export_group("Quick Image Swap")
## Optional fast override list: any non-null Texture2D at slot i replaces gallery_items[i].image_texture.
@export var quick_gallery_images: Array[Texture2D] = []

@export_group("Gallery & Creator Tuning")
## When true, Gallery thumbnails & Lightbox default to edge-to-edge crop instead of full-image fit.
@export var crop_to_fill_gallery: bool = false

## Developer helper: temporarily unlock all 10 Capsule Gallery Images for quick inspection.
@export var debug_unlock_all_gallery: bool = false

@export_group("Capsule Collection (10 Buried Capsules)")
@export var gallery_items: Array[GalleryImageData] = []


func get_gallery_count() -> int:
	return maxi(1, gallery_items.size())


func get_gallery_data(index: int) -> GalleryImageData:
	if index >= 0 and index < gallery_items.size() and gallery_items[index] != null:
		return gallery_items[index]
	var fallback := GalleryImageData.new()
	fallback.image_title = "Buried Capsule #%02d" % (index + 1)
	fallback.stratum_subtitle = "Depth Zone %02d" % (index + 1)
	fallback.burial_depth_m = 12.0 + float(index) * 16.0
	fallback.discovery_bounty = 120.0 * pow(2.2, float(index))
	return fallback


func get_gallery_texture(index: int) -> Texture2D:
	var override_tex: Texture2D = null
	if index >= 0 and index < quick_gallery_images.size():
		override_tex = quick_gallery_images[index]
	return get_gallery_data(index).get_resolved_texture(override_tex)
