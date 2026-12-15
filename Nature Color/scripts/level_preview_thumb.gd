class_name LevelPreviewThumb
extends Control

const ART_W := 800.0
const ART_H := 600.0
const INK_COLOR := Color(0.15, 0.18, 0.16, 1.0)

var level_id: int = 1
var reference_mode: bool = false
var _regions: Array = []
var _fills: Dictionary = {}


func setup(lv: int, use_reference: bool = false) -> void:
	level_id = clampi(lv, 1, 60)
	reference_mode = use_reference
	var data := NatureSceneFactory.get_scene(level_id)
	_regions = data["regions"]
	refresh_fills()


func refresh_fills() -> void:
	_fills.clear()
	if not reference_mode:
		var saved := GameState.get_level_fills(level_id)
		for k in saved.keys():
			_fills[int(k)] = Color(str(saved[k]))
	queue_redraw()


func _draw() -> void:
	if _regions.is_empty() or size.x < 4.0 or size.y < 4.0:
		return
	var sc := minf(size.x / ART_W, size.y / ART_H)
	var draw_sz := Vector2(ART_W * sc, ART_H * sc)
	var org := (size - draw_sz) * 0.5
	var paper := GameState.get_paper_color()

	draw_set_transform(org, 0.0, Vector2(sc, sc))
	draw_rect(Rect2(0.0, 0.0, ART_W, ART_H), paper, true)

	var line_w := clampf(2.0 / maxf(sc, 0.15), 2.5, 6.5)
	for i in range(_regions.size()):
		var reg: Dictionary = _regions[i]
		var poly: PackedVector2Array = reg["poly"]
		var col: Color
		if reference_mode:
			col = reg["hint_color"]
		elif _fills.has(i):
			col = _fills[i]
		else:
			col = paper
		draw_colored_polygon(poly, col)
		var outline := PackedVector2Array(poly)
		outline.append(poly[0])
		draw_polyline(outline, INK_COLOR, line_w, true)

	draw_rect(Rect2(0.0, 0.0, ART_W, ART_H), INK_COLOR, false, line_w + 1.5, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
