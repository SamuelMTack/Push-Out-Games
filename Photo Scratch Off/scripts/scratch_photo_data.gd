class_name ScratchPhotoData
extends Resource
## Configuration for a single scratch-off photo card inside ScratchPackConfig.

@export var photo_title: String = "Untitled Photo"
@export var location_subtitle: String = "Collector's Edition"
@export_multiline var caption: String = "Scratch away the metallic foil to add this photo to your Gallery."
@export var photo_texture: Texture2D

@export_group("Metallic Foil Coating")
@export var foil_name: String = "Brushed Silver"
@export var foil_color_a: Color = Color("#CFD6E4")
@export var foil_color_b: Color = Color("#7A8499")
@export var foil_accent: Color = Color("#FFFFFF")
@export_enum("Guilloche Stripes", "Diamond Lattice", "Sunburst Ripples", "Hexagon Mesh", "Chevron Ribbons", "Celestial Rings")
var foil_pattern: int = 0

@export_group("Incremental Balance")
## Foil thickness/toughness multiplier. Higher values require more passes or stronger Foil Pressure upgrades.
@export_range(0.5, 50.0, 0.05) var foil_hardness: float = 1.0

## Total base Shimmer Points distributed evenly across 100% of this photo's foil.
@export_range(50.0, 50000000.0, 10.0) var total_foil_points: float = 360.0

## Bonus base Shimmer Points granted upon completing (auto-peeling) this photo.
@export_range(25.0, 50000000.0, 10.0) var completion_bonus: float = 200.0

## Optional point cost to unlock this photo early before clearing the previous photo (0 = sequential only unless unlock_all_photos is enabled).
@export_range(0.0, 50000000.0, 10.0) var early_unlock_cost: float = 0.0

## Number of shimmering Lucky Glint bonus hotspots hidden in the foil.
@export_range(1, 10, 1) var lucky_glint_count: int = 4


func get_resolved_texture(override_tex: Texture2D = null) -> Texture2D:
	if override_tex != null:
		return override_tex
	if photo_texture != null:
		return photo_texture
	return _build_fallback_texture()


func _build_fallback_texture() -> ImageTexture:
	var w: int = 240
	var h: int = 160
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var top_col: Color = foil_color_b.darkened(0.25)
	var bot_col: Color = foil_accent.lerp(foil_color_a, 0.45)
	for y in range(h):
		var ty: float = float(y) / float(h - 1)
		var row_col: Color = top_col.lerp(bot_col, ty)
		for x in range(w):
			var tx: float = float(x) / float(w - 1)
			var wave: float = 0.06 * sin(tx * TAU * 3.0 + ty * 4.0)
			img.set_pixel(x, y, row_col.lightened(wave) if wave >= 0.0 else row_col.darkened(-wave))
	return ImageTexture.create_from_image(img)
