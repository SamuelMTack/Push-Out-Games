class_name ImageUploadUtil
extends RefCounted
## Safe runtime image loader & persistent user://custom_toilet_skins/ manager.
## Supports PNG, JPG, JPEG, and WEBP from desktop FileDialog, Drag & Drop, or Web HTML5 bytes.

const CUSTOM_SKIN_DIR := "user://custom_toilet_skins"
const MAX_SKIN_DIM := 1024


static func is_supported_image_file(path: String) -> bool:
	var ext: String = path.get_extension().to_lower()
	return ext == "png" or ext == "jpg" or ext == "jpeg" or ext == "webp"


static func load_image_from_path(path: String) -> Image:
	if path.is_empty():
		return null
	if path.begins_with("res://"):
		if ResourceLoader.exists(path):
			var res: Resource = ResourceLoader.load(path)
			if res is Texture2D:
				var tex_img: Image = (res as Texture2D).get_image()
				if tex_img != null and not tex_img.is_empty():
					var dup: Image = tex_img.duplicate() as Image
					if dup.is_compressed():
						dup.decompress()
					return dup
		var abs_path: String = ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			var raw := Image.new()
			if raw.load(abs_path) == OK and not raw.is_empty():
				return raw
		return null

	if not FileAccess.file_exists(path):
		return null
	var img := Image.new()
	var err: Error = img.load(path)
	if err != OK or img.is_empty():
		return null
	return img


static func load_texture_from_path(path: String, max_dim: int = MAX_SKIN_DIM) -> ImageTexture:
	var img: Image = load_image_from_path(path)
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	_clamp_image_size(img, max_dim)
	return ImageTexture.create_from_image(img)


static func save_uploaded_skin_from_path(skin_id: String, source_path: String) -> String:
	var img: Image = load_image_from_path(source_path)
	if img == null or img.is_empty():
		return ""
	return save_uploaded_skin_from_image(skin_id, img)


static func save_uploaded_skin_from_bytes(skin_id: String, bytes: PackedByteArray, ext_hint: String = "png") -> String:
	if bytes.is_empty():
		return ""
	var img := Image.new()
	var ext: String = ext_hint.to_lower().strip_edges()
	var err: Error = ERR_FILE_UNRECOGNIZED
	if ext == "png":
		err = img.load_png_from_buffer(bytes)
	elif ext == "jpg" or ext == "jpeg":
		err = img.load_jpg_from_buffer(bytes)
	elif ext == "webp":
		err = img.load_webp_from_buffer(bytes)
	if err != OK:
		if img.load_png_from_buffer(bytes) == OK:
			err = OK
		elif img.load_jpg_from_buffer(bytes) == OK:
			err = OK
		elif img.load_webp_from_buffer(bytes) == OK:
			err = OK
	if err != OK or img.is_empty():
		return ""
	return save_uploaded_skin_from_image(skin_id, img)


static func save_uploaded_skin_from_image(skin_id: String, img: Image) -> String:
	if img == null or img.is_empty():
		return ""
	var work: Image = img.duplicate() as Image
	if work.is_compressed():
		work.decompress()
	if work.get_format() != Image.FORMAT_RGBA8:
		work.convert(Image.FORMAT_RGBA8)
	_clamp_image_size(work, MAX_SKIN_DIM)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CUSTOM_SKIN_DIR))
	var safe_id: String = skin_id.replace("/", "_").replace("\\", "_").replace(" ", "_")
	var dst: String = "%s/%s.png" % [CUSTOM_SKIN_DIR, safe_id]
	var err: Error = work.save_png(dst)
	if err != OK:
		return ""
	return dst


static func delete_custom_skin_file(skin_path: String) -> void:
	if skin_path.begins_with(CUSTOM_SKIN_DIR) and FileAccess.file_exists(skin_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(skin_path))


static func _clamp_image_size(img: Image, max_dim: int) -> void:
	if img.get_width() > max_dim or img.get_height() > max_dim:
		var scale_factor: float = float(max_dim) / float(maxi(img.get_width(), img.get_height()))
		var nw: int = maxi(1, int(round(float(img.get_width()) * scale_factor)))
		var nh: int = maxi(1, int(round(float(img.get_height()) * scale_factor)))
		img.resize(nw, nh, Image.INTERPOLATE_LANCZOS)
