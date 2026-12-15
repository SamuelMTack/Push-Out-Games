class_name MiniSparkline
extends Control
## Compact sparkline chart displayed inside each Market Board ticker row.

var _points: Array[float] = []
var _is_up: bool = true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(56.0, 22.0)


func set_data(history: Array, open_price: float) -> void:
	_points.clear()
	var start_idx: int = maxi(0, history.size() - 22)
	for i in range(start_idx, history.size()):
		_points.append(float(history[i]))
	if not _points.is_empty():
		_is_up = _points[_points.size() - 1] >= open_price
	queue_redraw()


func _draw() -> void:
	if _points.size() < 2 or size.x < 8.0 or size.y < 8.0:
		return
	var min_v: float = _points[0]
	var max_v: float = _points[0]
	for v in _points:
		min_v = minf(min_v, v)
		max_v = maxf(max_v, v)
	var span: float = maxf(0.01, max_v - min_v)
	var col: Color = UiThemeFactory.ACCENT_BULL if _is_up else UiThemeFactory.ACCENT_BEAR

	var pts := PackedVector2Array()
	var pad: float = 2.5
	var pw: float = size.x - pad * 2.0
	var ph: float = size.y - pad * 2.0
	for i in range(_points.size()):
		var tx: float = float(i) / float(_points.size() - 1)
		var ty: float = 1.0 - (_points[i] - min_v) / span
		pts.append(Vector2(pad + tx * pw, pad + ty * ph))

	draw_polyline(pts, Color(col.r, col.g, col.b, 0.25), 3.6, true)
	draw_polyline(pts, col, 1.6, true)
	draw_circle(pts[pts.size() - 1], 2.2, Color("#FFFFFF"))
