class_name GalleryImageData
extends Resource
## Configuration for one unlockable Gallery Image inside ShooterPackConfig.

@export var image_title: String = "Untitled Print"
@export var sector_subtitle: String = "Sector 01 • Deep Space"
@export_multiline var caption: String = "Earn Total Points blasting aliens to unlock this image in the Gallery."
@export var image_texture: Texture2D

@export_group("Unlock Milestone & Styling")
## Lifetime (Total) Points required to permanently unlock this Gallery Image.
## Spending points on upgrades never reduces your Total Points!
@export_range(10.0, 1000000000.0, 10.0) var unlock_points: float = 150.0
@export var rarity_tag: String = "COMMON"
@export var accent_color: Color = Color("#45E3FF")


func get_resolved_texture(override_tex: Texture2D = null) -> Texture2D:
	if override_tex != null:
		return override_tex
	if image_texture != null:
		return image_texture
	return _build_fallback_texture()


func _build_fallback_texture() -> ImageTexture:
	var w: int = 240
	var h: int = 160
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var deep := Color("#080D1C")
	var mid := accent_color.darkened(0.45)
	for y in range(h):
		var ty: float = float(y) / float(h - 1)
		var base: Color = deep.lerp(mid, ty)
		for x in range(w):
			var tx: float = float(x) / float(w - 1)
			var dx: float = tx - 0.5
			var dy: float = ty - 0.45
			var glow: float = clampf(1.0 - sqrt(dx * dx + dy * dy) * 2.1, 0.0, 1.0)
			var col: Color = base.lerp(accent_color, glow * 0.48)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)
