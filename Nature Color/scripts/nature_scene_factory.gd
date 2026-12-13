class_name NatureSceneFactory
extends RefCounted

const CH12 := preload("res://scripts/scene_gen_ch1_ch2.gd")
const CH34 := preload("res://scripts/scene_gen_ch3_ch4.gd")
const CH56 := preload("res://scripts/scene_gen_ch5_ch6.gd")

static var _cache: Dictionary = {}


static func get_scene(level_id: int) -> Dictionary:
	var lv := clampi(level_id, 1, 60)
	if _cache.has(lv):
		return _cache[lv]

	var regions: Array = []
	if lv <= 20:
		regions = CH12.build(lv)
	elif lv <= 40:
		regions = CH34.build(lv)
	else:
		regions = CH56.build(lv)

	# Re-index IDs cleanly and compute unobstructed visible hit anchors
	for i in range(regions.size()):
		regions[i]["id"] = i
		regions[i]["bbox"] = _compute_bbox(regions[i]["poly"])

	_compute_visible_anchors(regions)

	var palette: Array[Color] = _extract_palette(regions)
	var info := LevelCatalog.get_level_info(lv)
	var scene_data := {
		"level_id": lv,
		"title": info["title"],
		"subtitle": info["subtitle"],
		"chapter": info["chapter"],
		"regions": regions,
		"region_count": regions.size(),
		"palette": palette,
	}
	_cache[lv] = scene_data
	return scene_data


static func get_region_count(level_id: int) -> int:
	return int(get_scene(level_id)["region_count"])


static func hit_test(regions: Array, pt: Vector2) -> int:
	if pt.x < 0.0 or pt.y < 0.0 or pt.x > 800.0 or pt.y > 600.0:
		return -1
	for i in range(regions.size() - 1, -1, -1):
		var bbox: Rect2 = regions[i]["bbox"]
		if not bbox.has_point(pt):
			continue
		if Geometry2D.is_point_in_polygon(pt, regions[i]["poly"]):
			return i
	return -1


static func _compute_bbox(poly: PackedVector2Array) -> Rect2:
	if poly.is_empty():
		return Rect2()
	var min_p := poly[0]
	var max_p := poly[0]
	for p in poly:
		min_p.x = minf(min_p.x, p.x)
		min_p.y = minf(min_p.y, p.y)
		max_p.x = maxf(max_p.x, p.x)
		max_p.y = maxf(max_p.y, p.y)
	return Rect2(min_p, max_p - min_p)


static func _compute_visible_anchors(regions: Array) -> void:
	var n := regions.size()
	for i in range(n):
		var reg: Dictionary = regions[i]
		var poly: PackedVector2Array = reg["poly"]
		var c: Vector2 = reg["centroid"]
		if _is_visible_at(regions, i, c):
			reg["anchor"] = c
			reg["visible"] = true
			continue

		# Sample grid inside bounding box to find a well-centered unobstructed interior point
		var bbox: Rect2 = reg["bbox"]
		var best_pt := c
		var best_score := -1.0
		var found := false
		var steps := 10
		for gy in range(1, steps):
			for gx in range(1, steps):
				var u := float(gx) / float(steps)
				var v := float(gy) / float(steps)
				var pt := Vector2(bbox.position.x + bbox.size.x * u, bbox.position.y + bbox.size.y * v)
				if not _is_visible_at(regions, i, pt):
					continue
				# Prefer points closer to centroid and farther from edges
				var edge_dist := minf(minf(u, 1.0 - u), minf(v, 1.0 - v))
				var score := edge_dist * 2.0 - pt.distance_to(c) * 0.002
				if score > best_score:
					best_score = score
					best_pt = pt
					found = true

		if not found:
			# Finer fallback search along vertices nudged inward toward centroid
			for p in poly:
				for t in [0.15, 0.30, 0.50, 0.70]:
					var cand := p.lerp(c, t)
					if _is_visible_at(regions, i, cand):
						best_pt = cand
						found = true
						break
				if found:
					break

		reg["anchor"] = best_pt
		reg["visible"] = found


static func _is_visible_at(regions: Array, idx: int, pt: Vector2) -> bool:
	if pt.x < 1.0 or pt.y < 1.0 or pt.x > 799.0 or pt.y > 599.0:
		return false
	if not Geometry2D.is_point_in_polygon(pt, regions[idx]["poly"]):
		return false
	for j in range(idx + 1, regions.size()):
		var bbox: Rect2 = regions[j]["bbox"]
		if bbox.has_point(pt) and Geometry2D.is_point_in_polygon(pt, regions[j]["poly"]):
			return false
	return true


static func _extract_palette(regions: Array) -> Array[Color]:
	var seen: Dictionary = {}
	var cols: Array[Color] = []
	for reg in regions:
		var c: Color = reg["hint_color"]
		var hex := c.to_html(false)
		if not seen.has(hex):
			seen[hex] = true
			cols.append(c)
	# Sort pleasantly by hue / saturation so swatches look like a real watercolor tin!
	cols.sort_custom(func(a: Color, b: Color) -> bool:
		var a_gray := a.s < 0.14
		var b_gray := b.s < 0.14
		if a_gray != b_gray:
			return not a_gray
		if a_gray:
			return a.v > b.v
		if absf(a.h - b.h) > 0.03:
			return a.h < b.h
		return a.v > b.v
	)
	return cols
