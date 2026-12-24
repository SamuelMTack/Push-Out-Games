class_name SpriteLoader
extends RefCounted
## Cached nearest-neighbor PNG texture loader for Black Powder Behemoths.
## Works cleanly with Godot's importer and falls back to Image.load_from_file if needed.

static var _cache: Dictionary = {}


static func tex(res_path: String) -> Texture2D:
	if _cache.has(res_path):
		return _cache[res_path]
	var t: Texture2D = null
	if ResourceLoader.exists(res_path):
		var loaded: Resource = load(res_path)
		if loaded is Texture2D:
			t = loaded as Texture2D
	if t == null:
		var abs_p: String = ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_p):
			var img := Image.new()
			if img.load(abs_p) == OK:
				t = ImageTexture.create_from_image(img)
	if t != null:
		_cache[res_path] = t
	return t


static func make_retro_mat(res_path: String, uv_scale: Vector3 = Vector3.ONE, alpha: bool = false, emissive: float = 0.0, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(res_path)
	m.albedo_color = tint
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_scale = uv_scale
	m.roughness = 0.88
	m.metallic = 0.06
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if emissive > 0.0:
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission = tint
		m.emission_energy_multiplier = emissive
	return m


static func make_billboard_sprite(res_path: String, pixel_size: float = 0.036, unshaded: bool = false, y_billboard: bool = true) -> Sprite3D:
	var sp := Sprite3D.new()
	sp.texture = tex(res_path)
	sp.pixel_size = pixel_size
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y if y_billboard else BaseMaterial3D.BILLBOARD_ENABLED
	sp.shaded = not unshaded
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	return sp
