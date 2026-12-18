class_name GemIcon
extends Control
## Lightweight reusable Control that renders any Gem Dictionary using GemRenderer
## with smooth ambient sparkle and optional interactive mouse-tilt facet lighting.

var gem_data: Dictionary = {}
var interactive_light: bool = false
var show_aura: bool = true
var pad_fraction: float = 0.80
var silhouette_locked: bool = false

var _time: float = 0.0
var _light_dir: Vector2 = Vector2(-0.55, -0.78)
var _hovering: bool = false


func _ready() -> void:
	mouse_entered.connect(func() -> void: _hovering = true)
	mouse_exited.connect(func() -> void: _hovering = false)


func set_gem(data: Dictionary) -> void:
	gem_data = data
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if interactive_light and _hovering and size.x > 4.0 and size.y > 4.0:
		var local_m := get_local_mouse_position()
		var rel := (local_m - size * 0.5) / maxf(12.0, minf(size.x, size.y) * 0.5)
		var target := Vector2(clampf(rel.x, -1.0, 1.0), clampf(rel.y, -1.0, 1.0))
		if target.length() < 0.15:
			target = Vector2(-0.35, -0.65)
		_light_dir = _light_dir.lerp(target.normalized(), minf(1.0, delta * 12.0))
	else:
		var auto_dir := Vector2(cos(_time * 0.85) * 0.62 - 0.25, sin(_time * 0.65) * 0.48 - 0.62).normalized()
		_light_dir = _light_dir.lerp(auto_dir, minf(1.0, delta * 4.0))
	if is_visible_in_tree() and not gem_data.is_empty():
		queue_redraw()


func _draw() -> void:
	if gem_data.is_empty():
		return
	var r: float = minf(size.x, size.y) * 0.5 * pad_fraction
	var center: Vector2 = size * 0.5
	if silhouette_locked:
		var locked_gem := gem_data.duplicate()
		locked_gem["mineral_id"] = "quartz"
		locked_gem["luster_id"] = "raw"
		GemRenderer.draw_gem(self, center, r, locked_gem, _time, _light_dir, 0.22, false)
	else:
		GemRenderer.draw_gem(self, center, r, gem_data, _time, _light_dir, 1.0, show_aura)
