class_name GalleryImageData
extends Resource
## Configuration for one buried Treasure Capsule and its unlockable Gallery Image.

@export var image_title: String = "Untitled Relic"
@export var stratum_subtitle: String = "Stratum 01 • Sunlit Topsoil"
@export_multiline var caption: String = "Excavate this buried capsule from the earth to reveal its collector illustration."
@export var image_texture: Texture2D

@export_group("Burial Depth & Capsule Styling")
## Target burial depth in meters (1m = 14px in world space, max ~175m).
@export_range(6.0, 175.0, 1.0) var burial_depth_m: float = 11.0
## Bonus points granted upon cracking open this capsule.
@export_range(25.0, 5000000.0, 25.0) var discovery_bounty: float = 120.0
@export var rarity_tag: String = "COMMON"
@export var accent_color: Color = Color("#52E09B")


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
	var deep := Color("#16110D")
	var mid := accent_color.darkened(0.45)
	for y in range(h):
		var ty: float = float(y) / float(h - 1)
		var base: Color = deep.lerp(mid, ty)
		for x in range(w):
			var tx: float = float(x) / float(w - 1)
			var dx: float = tx - 0.5
			var dy: float = ty - 0.45
			var glow: float = clampf(1.0 - sqrt(dx * dx + dy * dy) * 2.1, 0.0, 1.0)
			var col: Color = base.lerp(accent_color, glow * 0.50)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)
