class_name TextureLoader
extends RefCounted
## Cached PNG texture loader with safe Image.load_from_file fallback
## so freshly generated Gallery CGs & sprites load reliably in Godot 4.8.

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
