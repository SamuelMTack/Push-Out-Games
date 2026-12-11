class_name ImageUploadUtil
extends RefCounted
## Safe runtime image loader, persistent user://custom_enemies/ storage,
## border flood-fill solid background auto-remover (with soft edge feathering),
## and procedural fallback emblem renderer.

const CUSTOM_ENEMY_DIR := "user://custom_enemies"
const MAX_ENEMY_DIM := 896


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
		# Fallback if project opened before asset import completed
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


static func save_uploaded_enemy_image(slot_index: int, source_path: String) -> String:
	var img: Image = load_image_from_path(source_path)
	if img == null or img.is_empty():
		return ""
	return save_uploaded_enemy_from_image(slot_index, img)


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
		if img.load_png_from_buffer(bytes) == OK:
			err = OK
		elif img.load_jpg_from_buffer(bytes) == OK:
			err = OK
		elif img.load_webp_from_buffer(bytes) == OK:
			err = OK
	if err != OK or img.is_empty():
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
	var dst: String = "%s/villain_slot_%02d.png" % [CUSTOM_ENEMY_DIR, slot_index + 1]
	var err: Error = work.save_png(dst)
	if err != OK:
		return ""
	return dst


static func delete_custom_enemy_file(slot_index: int) -> void:
	var dst: String = "%s/villain_slot_%02d.png" % [CUSTOM_ENEMY_DIR, slot_index + 1]
	if FileAccess.file_exists(dst):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dst))


static func build_villain_texture(
	custom_path: String,
	fallback_path: String,
	fallback_tex: Texture2D,
	remove_bg: bool,
	bg_tolerance: float,
	accent_a: Color = Color("#FF4D6D"),
	accent_b: Color = Color("#FFD54F")
) -> ImageTexture:
	var img: Image = null
	if not custom_path.is_empty():
		img = load_image_from_path(custom_path)
	if img == null and fallback_tex != null:
		var fi: Image = fallback_tex.get_image()
		if fi != null and not fi.is_empty():
			img = fi.duplicate() as Image
	if img == null and not fallback_path.is_empty():
		img = load_image_from_path(fallback_path)
	if img == null or img.is_empty():
		return build_procedural_fallback_villain(accent_a, accent_b)

	if img.is_compressed():
		img.decompress()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	_clamp_image_size(img, MAX_ENEMY_DIM)
	if remove_bg:
		remove_solid_border_background(img, bg_tolerance)
	return ImageTexture.create_from_image(img)


static func has_transparent_corners(path: String) -> bool:
	var img: Image = load_image_from_path(path)
	if img == null or img.is_empty():
		return false
	if img.is_compressed():
		img.decompress()
	var w: int = img.get_width()
	var h: int = img.get_height()
	if w < 2 or h < 2:
		return false
	var avg_a: float = (
		img.get_pixel(0, 0).a
		+ img.get_pixel(w - 1, 0).a
		+ img.get_pixel(0, h - 1).a
		+ img.get_pixel(w - 1, h - 1).a
	) * 0.25
	return avg_a < 0.80


static func remove_solid_border_background(img: Image, tolerance: float = 0.22) -> void:
	## Flood-fills outward from all 4 borders matching sampled corner color and feathers 1px edge.
	var w: int = img.get_width()
	var h: int = img.get_height()
	if w < 4 or h < 4:
		return
	var corners: Array[Color] = [
		img.get_pixel(0, 0),
		img.get_pixel(w - 1, 0),
		img.get_pixel(0, h - 1),
		img.get_pixel(w - 1, h - 1),
	]
	var alpha_avg: float = 0.0
	for c in corners:
		alpha_avg += c.a
	if alpha_avg < 0.40:
		return

	var bg := Color(
		(corners[0].r + corners[1].r + corners[2].r + corners[3].r) * 0.25,
		(corners[0].g + corners[1].g + corners[2].g + corners[3].g) * 0.25,
		(corners[0].b + corners[1].b + corners[2].b + corners[3].b) * 0.25,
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


static func build_procedural_fallback_villain(accent_a: Color, accent_b: Color) -> ImageTexture:
	## Emergency stylized dark-armored silhouette fallback if an asset is missing.
	var sz: int = 384
	var img := Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	var cx: float = float(sz) * 0.5
	for y in range(sz):
		var ny: float = float(y) / float(sz)
		for x in range(sz):
			var nx: float = (float(x) - cx) / (float(sz) * 0.5)
			var dx: float = absf(nx)
			# Helmet + broad armored shoulders silhouette
			var in_head: bool = (nx * nx) / 0.055 + pow((ny - 0.28) / 0.14, 2.0) <= 1.0
			var in_horns: bool = ny > 0.08 and ny < 0.25 and absf(dx - (0.14 + (0.25 - ny) * 1.3)) < 0.055
			var in_torso: bool = ny >= 0.36 and ny <= 0.94 and dx <= (0.48 - (ny - 0.52) * 0.22)
			if in_head or in_horns or in_torso:
				var rim: float = clampf(dx * 1.35, 0.0, 1.0)
				var base_col: Color = Color("#121524").lerp(accent_a.darkened(0.45), rim * 0.65)
				if in_head and ny > 0.24 and ny < 0.31 and dx > 0.04 and dx < 0.16:
					base_col = accent_b
				img.set_pixel(x, y, base_col)
	return ImageTexture.create_from_image(img)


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
