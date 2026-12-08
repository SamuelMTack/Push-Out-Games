class_name ImageUploadUtil
extends RefCounted
## Safe runtime image loader, persistent user:// enemy image copier,
## optional solid-background auto-cutout (flood-fill from borders with soft edge feather),
## and HTML5 Web export file-upload bridge via JavaScriptBridge.

const CUSTOM_ENEMY_DIR := "user://custom_enemies"
const MAX_ENEMY_DIM := 768
const MAX_TEX_DIM := 1024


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
		# Fallback if project opened before PNG was imported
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


static func load_texture_from_path(path: String, max_dim: int = MAX_TEX_DIM) -> Texture2D:
	if path.is_empty():
		return null
	if path.begins_with("res://") and ResourceLoader.exists(path):
		var res: Resource = ResourceLoader.load(path)
		if res is Texture2D:
			return res as Texture2D
	var img: Image = load_image_from_path(path)
	if img == null or img.is_empty():
		return null
	_clamp_image_size(img, max_dim)
	return ImageTexture.create_from_image(img)


static func save_uploaded_enemy_image(slot_index: int, source_path: String) -> String:
	## Loads an uploaded PNG/JPG/WEBP from disk, caps resolution safely, and saves a persistent
	## PNG copy under user://custom_enemies/slot_XX.png so deleting the original never breaks saves.
	var img: Image = load_image_from_path(source_path)
	if img == null or img.is_empty():
		return ""
	return save_uploaded_enemy_from_image(slot_index, img)


static func save_uploaded_enemy_from_image(slot_index: int, img: Image) -> String:
	if img == null or img.is_empty():
		return ""
	var work: Image = img.duplicate() as Image
	if work.is_compressed():
		work.decompress()
	if work.get_format() != Image.FORMAT_RGBA8:
		work.convert(Image.FORMAT_RGBA8)
	_clamp_image_size(work, MAX_ENEMY_DIM)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CUSTOM_ENEMY_DIR))
	var dst: String = "%s/enemy_slot_%02d.png" % [CUSTOM_ENEMY_DIR, slot_index + 1]
	var err: Error = work.save_png(dst)
	if err != OK:
		return ""
	return dst


static func save_uploaded_enemy_from_bytes(slot_index: int, bytes: PackedByteArray, ext_hint: String = "png") -> String:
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
		# Auto-detect fallback order
		if img.load_png_from_buffer(bytes) == OK:
			err = OK
		elif img.load_jpg_from_buffer(bytes) == OK:
			err = OK
		elif img.load_webp_from_buffer(bytes) == OK:
			err = OK
	if err != OK or img.is_empty():
		return ""
	return save_uploaded_enemy_from_image(slot_index, img)


static func build_enemy_texture(path: String, fallback_tex: Texture2D, remove_bg: bool, bg_tolerance: float) -> ImageTexture:
	var img: Image = null
	if not path.is_empty():
		img = load_image_from_path(path)
	if img == null and fallback_tex != null:
		var fi: Image = fallback_tex.get_image()
		if fi != null and not fi.is_empty():
			img = fi.duplicate() as Image
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	_clamp_image_size(img, MAX_ENEMY_DIM)
	if remove_bg:
		remove_solid_border_background(img, bg_tolerance)
	return ImageTexture.create_from_image(img)


static func remove_solid_border_background(img: Image, tolerance: float = 0.22) -> void:
	## Flood-fills outward from all 4 image edges matching the sampled corner color,
	## plus softens 1px perimeter edges. Keeps interior highlights & eyes completely intact!
	var w: int = img.get_width()
	var h: int = img.get_height()
	if w < 4 or h < 4:
		return
	var bg_samples: Array[Color] = [
		img.get_pixel(0, 0),
		img.get_pixel(w - 1, 0),
		img.get_pixel(0, h - 1),
		img.get_pixel(w - 1, h - 1),
	]
	# Already transparent corners -> skip destructive removal
	var alpha_avg: float = 0.0
	for c in bg_samples:
		alpha_avg += c.a
	if alpha_avg < 0.4:
		return

	var bg := Color(
		(bg_samples[0].r + bg_samples[1].r + bg_samples[2].r + bg_samples[3].r) * 0.25,
		(bg_samples[0].g + bg_samples[1].g + bg_samples[2].g + bg_samples[3].g) * 0.25,
		(bg_samples[0].b + bg_samples[1].b + bg_samples[2].b + bg_samples[3].b) * 0.25,
		1.0
	)
	var data: PackedByteArray = img.get_data()
	var total: int = w * h
	var visited := PackedByteArray()
	visited.resize(total)
	var queue := PackedInt32Array()
	queue.resize(total)
	var head: int = 0
	var tail: int = 0

	var br: float = bg.r * 255.0
	var bg_g: float = bg.g * 255.0
	var bb: float = bg.b * 255.0
	var thresh_sq: float = pow(clampf(tolerance, 0.04, 0.65) * 441.67, 2.0)

	# Seed edges
	for x in range(w):
		var ti: int = x
		if _dist_sq(data, ti, br, bg_g, bb) <= thresh_sq and visited[ti] == 0:
			visited[ti] = 1
			queue[tail] = ti
			tail += 1
		var bi: int = (h - 1) * w + x
		if _dist_sq(data, bi, br, bg_g, bb) <= thresh_sq and visited[bi] == 0:
			visited[bi] = 1
			queue[tail] = bi
			tail += 1
	for y in range(1, h - 1):
		var li: int = y * w
		if _dist_sq(data, li, br, bg_g, bb) <= thresh_sq and visited[li] == 0:
			visited[li] = 1
			queue[tail] = li
			tail += 1
		var ri: int = y * w + (w - 1)
		if _dist_sq(data, ri, br, bg_g, bb) <= thresh_sq and visited[ri] == 0:
			visited[ri] = 1
			queue[tail] = ri
			tail += 1

	while head < tail:
		var cur: int = queue[head]
		head += 1
		data[cur * 4 + 3] = 0
		var cx: int = cur % w
		var cy: int = cur / w
		if cx > 0:
			var n0: int = cur - 1
			if visited[n0] == 0 and _dist_sq(data, n0, br, bg_g, bb) <= thresh_sq:
				visited[n0] = 1
				queue[tail] = n0
				tail += 1
		if cx + 1 < w:
			var n1: int = cur + 1
			if visited[n1] == 0 and _dist_sq(data, n1, br, bg_g, bb) <= thresh_sq:
				visited[n1] = 1
				queue[tail] = n1
				tail += 1
		if cy > 0:
			var n2: int = cur - w
			if visited[n2] == 0 and _dist_sq(data, n2, br, bg_g, bb) <= thresh_sq:
				visited[n2] = 1
				queue[tail] = n2
				tail += 1
		if cy + 1 < h:
			var n3: int = cur + w
			if visited[n3] == 0 and _dist_sq(data, n3, br, bg_g, bb) <= thresh_sq:
				visited[n3] = 1
				queue[tail] = n3
				tail += 1

	# Soften immediate 1px fringe bordering cleared background
	var soft_thresh: float = sqrt(thresh_sq) * 1.48
	var hard_thresh: float = sqrt(thresh_sq) * 0.72
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var idx: int = y * w + x
			if visited[idx] != 0:
				continue
			if visited[idx - 1] != 0 or visited[idx + 1] != 0 or visited[idx - w] != 0 or visited[idx + w] != 0:
				var d: float = sqrt(_dist_sq(data, idx, br, bg_g, bb))
				if d < soft_thresh:
					var f: float = clampf((d - hard_thresh) / maxf(1.0, soft_thresh - hard_thresh), 0.0, 1.0)
					data[idx * 4 + 3] = int(round(float(data[idx * 4 + 3]) * f))

	img.set_data(w, h, false, Image.FORMAT_RGBA8, data)


static func _dist_sq(data: PackedByteArray, idx: int, br: float, bg: float, bb: float) -> float:
	var o: int = idx * 4
	var dr: float = float(data[o]) - br
	var dg: float = float(data[o + 1]) - bg
	var db: float = float(data[o + 2]) - bb
	return dr * dr + dg * dg + db * db


static func _clamp_image_size(img: Image, max_dim: int) -> void:
	if img.get_width() > max_dim or img.get_height() > max_dim:
		var s: float = float(max_dim) / float(maxi(img.get_width(), img.get_height()))
		var nw: int = maxi(1, int(round(float(img.get_width()) * s)))
		var nh: int = maxi(1, int(round(float(img.get_height()) * s)))
		img.resize(nw, nh, Image.INTERPOLATE_LANCZOS)


static func is_supported_image_file(path: String) -> bool:
	var ext: String = path.get_extension().to_lower()
	return ext == "png" or ext == "jpg" or ext == "jpeg" or ext == "webp"


static func delete_custom_enemy_file(slot_index: int) -> void:
	var dst: String = "%s/enemy_slot_%02d.png" % [CUSTOM_ENEMY_DIR, slot_index + 1]
	if FileAccess.file_exists(dst):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dst))
