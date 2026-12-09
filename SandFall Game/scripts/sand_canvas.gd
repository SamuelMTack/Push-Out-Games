class_name SandCanvas
extends Control
## Interactive SandFall Simulation Canvas.
## Renders SandSim via the GLSL emissive bloom/shockwave/thermal shader, draws crisp
## sub-pixel ballistic overlays (fireworks, trails, meteors, lightning, debris, cursor),
## and handles Brush, Line, Eraser, Wind Gust, Gravity Vortex, Shockwave & Eyedropper input.

enum Tool {
	BRUSH = 0,
	LINE = 1,
	ERASER = 2,
	WIND = 3,
	VORTEX = 4,
	SHOCK = 5,
	PICKER = 6,
}

const CANVAS_SHADER := preload("res://shaders/sandfall_canvas.gdshader")

signal reaction_triggered(reaction_id: String)
signal sfx_triggered(kind: String, intensity: float)
signal hover_changed(gx: int, gy: int, eid: int, temp_b: int, aux_b: int)
signal element_picked(eid: int)
signal brush_radius_changed(new_radius: int)
signal stroke_committed

var sim: SandSim
var demo_mode: bool = false
var paused: bool = false
var sim_speed: float = 1.0 # 0.5, 1.0, 2.0

var selected_element: int = Elements.Id.SAND
var active_tool: int = Tool.BRUSH
var brush_radius: int = 6
var brush_shape: int = SandSim.BrushShape.CIRCLE
var overwrite_mode: bool = false

var bloom_strength: float = 1.15
var show_grid: bool = false
var thermal_mode: bool = false
var show_chunks: bool = false
var screen_shake_enabled: bool = true

# GPU textures
var _albedo_img: Image
var _albedo_tex: ImageTexture
var _glow_img: Image
var _glow_tex: ImageTexture
var _heat_img: Image
var _heat_tex: ImageTexture

var _surface: ColorRect
var _shader_mat: ShaderMaterial
var _overlay: _SandOverlay

# Runtime accumulators
var _time_sec: float = 0.0
var _step_accum: float = 0.0
var _shake_amt: float = 0.0
var _shake_offset: Vector2 = Vector2.ZERO
var _flash_color: Color = Color(1, 0.85, 0.6, 0.0)
var _action_cooldown: float = 0.0
var _demo_firework_timer: float = 1.2

# Pointer interaction state
var _hovering: bool = false
var _hover_grid: Vector2i = Vector2i(-1, -1)
var _hover_local: Vector2 = Vector2.ZERO
var _last_grid: Vector2i = Vector2i(-1, -1)
var _last_local: Vector2 = Vector2.ZERO
var _left_down: bool = false
var _right_down: bool = false
var _line_dragging: bool = false
var _line_start: Vector2i = Vector2i(-1, -1)
var _last_hover_report: Vector3i = Vector3i(-99, -99, -99)


func setup(grid_w: int = 256, grid_h: int = 144, is_demo: bool = false) -> void:
	demo_mode = is_demo
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	sim = SandSim.new(grid_w, grid_h)
	_init_textures()
	_ensure_nodes()
	_sync_shader_params()
	_upload_textures(true)


func _ensure_nodes() -> void:
	if _surface == null:
		_surface = ColorRect.new()
		_surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_shader_mat = ShaderMaterial.new()
		_shader_mat.shader = CANVAS_SHADER
		_surface.material = _shader_mat
		add_child(_surface)
	if _overlay == null:
		_overlay = _SandOverlay.new()
		_overlay.owner_canvas = self
		_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_overlay)


func _init_textures() -> void:
	_albedo_img = Image.create_from_data(sim.width, sim.height, false, Image.FORMAT_RGBA8, sim.albedo_bytes)
	_albedo_tex = ImageTexture.create_from_image(_albedo_img)
	_glow_img = Image.create_from_data(sim.width, sim.height, false, Image.FORMAT_RGBA8, sim.glow_bytes)
	_glow_tex = ImageTexture.create_from_image(_glow_img)
	_heat_img = Image.create_from_data(sim.width, sim.height, false, Image.FORMAT_R8, sim.heat_bytes)
	_heat_tex = ImageTexture.create_from_image(_heat_img)


func resize_simulation(grid_w: int, grid_h: int, reload_preset: String = "") -> void:
	if sim == null:
		setup(grid_w, grid_h, demo_mode)
		return
	var target_preset: String = reload_preset if not reload_preset.is_empty() else sim.current_preset_id
	sim.resize_grid(grid_w, grid_h)
	_init_textures()
	_sync_shader_params()
	sim.load_preset(target_preset, false)
	_upload_textures(true)


func _sync_shader_params() -> void:
	if _shader_mat == null or sim == null:
		return
	_shader_mat.set_shader_parameter("albedo_tex", _albedo_tex)
	_shader_mat.set_shader_parameter("glow_tex", _glow_tex)
	_shader_mat.set_shader_parameter("heat_tex", _heat_tex)
	_shader_mat.set_shader_parameter("grid_size", Vector2(float(sim.width), float(sim.height)))
	_shader_mat.set_shader_parameter("bloom_strength", bloom_strength)
	_shader_mat.set_shader_parameter("show_grid", 1.0 if show_grid else 0.0)
	_shader_mat.set_shader_parameter("thermal_mode", 1.0 if thermal_mode else 0.0)


func step_once() -> void:
	if sim == null:
		return
	sim.step(1.0 / 60.0)
	_drain_sim_events()
	_upload_textures(false)
	if _overlay != null:
		_overlay.queue_redraw()


func _upload_textures(force: bool = false) -> void:
	if sim == null:
		return
	if force or sim.pixels_dirty:
		_albedo_img.set_data(sim.width, sim.height, false, Image.FORMAT_RGBA8, sim.albedo_bytes)
		_albedo_tex.update(_albedo_img)
		_glow_img.set_data(sim.width, sim.height, false, Image.FORMAT_RGBA8, sim.glow_bytes)
		_glow_tex.update(_glow_img)
		sim.pixels_dirty = false
	if thermal_mode:
		sim.sync_heat_bytes()
		_heat_img.set_data(sim.width, sim.height, false, Image.FORMAT_R8, sim.heat_bytes)
		_heat_tex.update(_heat_img)


func _process(delta: float) -> void:
	if sim == null:
		return
	var dt: float = minf(delta, 0.05)
	_time_sec += dt
	_action_cooldown = maxf(0.0, _action_cooldown - dt)

	if demo_mode:
		_demo_firework_timer -= dt
		if _demo_firework_timer <= 0.0:
			_demo_firework_timer = randf_range(1.35, 2.55)
			var fx: float = randf_range(float(sim.width) * 0.22, float(sim.width) * 0.78)
			sim.spawn_firework(fx, float(sim.height) * 0.79)
	else:
		_process_held_input(dt)

	if not paused:
		var target_step: float = 1.0 / 60.0
		_step_accum += dt * sim_speed
		var max_sub: int = 3 if sim_speed >= 2.0 else 2
		var ran: int = 0
		while _step_accum >= target_step and ran < max_sub:
			sim.step(target_step)
			_step_accum -= target_step
			ran += 1
		if ran == 0 and sim_speed < 1.0:
			# Still advance shockwaves/bolts smoothly on slow-mo ticks
			pass
		if _step_accum > target_step * 2.0:
			_step_accum = 0.0
		_drain_sim_events()

	# Decay screen shake & sky flash
	if _shake_amt > 0.05 and screen_shake_enabled and not demo_mode:
		_shake_offset = Vector2(randf_range(-_shake_amt, _shake_amt), randf_range(-_shake_amt, _shake_amt))
		_shake_amt = maxf(0.0, _shake_amt - dt * 26.0)
	else:
		_shake_amt = 0.0
		_shake_offset = Vector2.ZERO
	if _surface != null:
		_surface.position = _shake_offset

	if _flash_color.a > 0.004:
		_flash_color.a = maxf(0.0, _flash_color.a - dt * 2.8)

	_upload_textures(false)
	_update_shader_frame_uniforms()
	if _overlay != null:
		_overlay.queue_redraw()
	if not demo_mode and _hovering:
		_emit_hover_if_needed()


func _drain_sim_events() -> void:
	if sim.pending_shake > 0.0:
		if sim.pending_shake >= 3.0:
			_flash_color = Color(1.0, 0.88, 0.68, clampf(sim.pending_shake * 0.06, 0.0, 0.45))
		_shake_amt = maxf(_shake_amt, sim.pending_shake)
		sim.pending_shake = 0.0
	if not demo_mode:
		for rid in sim.pending_reactions:
			reaction_triggered.emit(rid)
		for sev in sim.pending_sfx:
			sfx_triggered.emit(String(sev["kind"]), float(sev["intensity"]))
	sim.pending_reactions.clear()
	sim.pending_sfx.clear()


func _update_shader_frame_uniforms() -> void:
	if _shader_mat == null:
		return
	_shader_mat.set_shader_parameter("time_sec", _time_sec)
	_shader_mat.set_shader_parameter("bloom_strength", bloom_strength)
	_shader_mat.set_shader_parameter("show_grid", 1.0 if show_grid else 0.0)
	_shader_mat.set_shader_parameter("thermal_mode", 1.0 if thermal_mode else 0.0)
	_shader_mat.set_shader_parameter("flash_tint", _flash_color)

	var sw_names: Array[String] = ["shock0", "shock1", "shock2", "shock3"]
	for i in range(4):
		if i < sim.shockwaves.size():
			var sw: Dictionary = sim.shockwaves[i]
			var prog: float = clampf(float(sw["age"]) / maxf(0.01, float(sw["max_age"])), 0.0, 1.0)
			var ux: float = float(sw["gx"]) / float(sim.width)
			var uy: float = float(sw["gy"]) / float(sim.height)
			var ur: float = float(sw["radius"]) / float(sim.height)
			var st: float = float(sw["strength"]) * (1.0 - prog)
			_shader_mat.set_shader_parameter(sw_names[i], Vector4(ux, uy, ur, st))
		else:
			_shader_mat.set_shader_parameter(sw_names[i], Vector4.ZERO)


func local_to_grid(pos: Vector2) -> Vector2i:
	if sim == null or size.x <= 1.0 or size.y <= 1.0:
		return Vector2i(0, 0)
	var gx: int = clampi(int(floor((pos.x / size.x) * float(sim.width))), 0, sim.width - 1)
	var gy: int = clampi(int(floor((pos.y / size.y) * float(sim.height))), 0, sim.height - 1)
	return Vector2i(gx, gy)


func grid_to_local(gx: float, gy: float) -> Vector2:
	if sim == null:
		return Vector2.ZERO
	return Vector2((gx / float(sim.width)) * size.x, (gy / float(sim.height)) * size.y) + _shake_offset


func _process_held_input(dt: float) -> void:
	if _right_down:
		sim.paint_line(_last_grid.x, _last_grid.y, _hover_grid.x, _hover_grid.y, brush_radius, Elements.Id.EMPTY, SandSim.BrushShape.CIRCLE, true)
		_last_grid = _hover_grid
		return
	if not _left_down or _line_dragging:
		return

	match active_tool:
		Tool.BRUSH:
			var is_action: bool = Elements.states[selected_element] == Elements.MatterState.ACTION
			if is_action:
				if _action_cooldown <= 0.0:
					sim.paint_brush(_hover_grid.x, _hover_grid.y, brush_radius, selected_element, brush_shape, overwrite_mode)
					_action_cooldown = 0.14 if selected_element == Elements.Id.FIREWORK else (0.18 if selected_element == Elements.Id.LIGHTNING else 0.28)
			else:
				sim.paint_line(_last_grid.x, _last_grid.y, _hover_grid.x, _hover_grid.y, brush_radius, selected_element, brush_shape, overwrite_mode)
		Tool.ERASER:
			sim.paint_line(_last_grid.x, _last_grid.y, _hover_grid.x, _hover_grid.y, brush_radius, Elements.Id.EMPTY, SandSim.BrushShape.CIRCLE, true)
		Tool.WIND:
			var d: Vector2 = _hover_local - _last_local
			if d.length() > 0.5:
				var scale_x: float = float(sim.width) / maxf(1.0, size.x)
				var scale_y: float = float(sim.height) / maxf(1.0, size.y)
				sim.apply_wind_gust(float(_hover_grid.x), float(_hover_grid.y), d.x * scale_x * 22.0, d.y * scale_y * 22.0, maxf(14.0, float(brush_radius) * 3.0))
		Tool.VORTEX:
			sim.apply_vortex(float(_hover_grid.x), float(_hover_grid.y), maxf(22.0, float(brush_radius) * 4.2), dt)
		Tool.SHOCK:
			if _action_cooldown <= 0.0:
				sim.trigger_shockwave_pulse(float(_hover_grid.x), float(_hover_grid.y), maxf(18.0, float(brush_radius) * 3.2), 165.0)
				_action_cooldown = 0.28

	_last_grid = _hover_grid
	_last_local = _hover_local


func _gui_input(event: InputEvent) -> void:
	if sim == null:
		return

	if demo_mode:
		if event is InputEventMouseButton:
			var mb_d: InputEventMouseButton = event as InputEventMouseButton
			if mb_d.pressed and mb_d.button_index == MOUSE_BUTTON_LEFT:
				var gp: Vector2i = local_to_grid(mb_d.position)
				sim.spawn_firework(float(gp.x), float(maxi(22, gp.y)))
		return

	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_hovering = true
		_hover_local = mm.position
		_hover_grid = local_to_grid(mm.position)
		if _last_grid.x < 0:
			_last_grid = _hover_grid
			_last_local = _hover_local
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		_hovering = true
		_hover_local = mb.position
		_hover_grid = local_to_grid(mb.position)

		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			brush_radius = clampi(brush_radius + 1, 1, 24)
			brush_radius_changed.emit(brush_radius)
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			brush_radius = clampi(brush_radius - 1, 1, 24)
			brush_radius_changed.emit(brush_radius)
			accept_event()
			return

		if mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				sim.push_undo()
				_right_down = true
				_last_grid = _hover_grid
				sim.paint_brush(_hover_grid.x, _hover_grid.y, brush_radius, Elements.Id.EMPTY, SandSim.BrushShape.CIRCLE, true)
				stroke_committed.emit()
			else:
				_right_down = false
			accept_event()
			return

		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				# Alt+Click quick eyedropper
				if mb.alt_pressed or active_tool == Tool.PICKER:
					var picked: int = sim.get_cell_id(_hover_grid.x, _hover_grid.y)
					if picked != Elements.Id.EMPTY and Elements.PALETTE_ORDER.has(picked):
						selected_element = picked
						element_picked.emit(picked)
					accept_event()
					return

				# Shift+Click or Line Tool draws crisp straight segment
				if active_tool == Tool.LINE or (active_tool == Tool.BRUSH and mb.shift_pressed and Elements.states[selected_element] != Elements.MatterState.ACTION):
					_line_dragging = true
					_line_start = _hover_grid
					_left_down = true
					accept_event()
					return

				sim.push_undo()
				_left_down = true
				_last_grid = _hover_grid
				_last_local = _hover_local
				_action_cooldown = 0.0

				match active_tool:
					Tool.BRUSH:
						sim.paint_brush(_hover_grid.x, _hover_grid.y, brush_radius, selected_element, brush_shape, overwrite_mode)
						if Elements.states[selected_element] == Elements.MatterState.ACTION:
							_action_cooldown = 0.16 if selected_element == Elements.Id.FIREWORK else (0.20 if selected_element == Elements.Id.LIGHTNING else 0.30)
					Tool.ERASER:
						sim.paint_brush(_hover_grid.x, _hover_grid.y, brush_radius, Elements.Id.EMPTY, SandSim.BrushShape.CIRCLE, true)
					Tool.SHOCK:
						sim.trigger_shockwave_pulse(float(_hover_grid.x), float(_hover_grid.y), maxf(18.0, float(brush_radius) * 3.2), 165.0)
						_action_cooldown = 0.28
				stroke_committed.emit()
			else:
				if _line_dragging:
					sim.push_undo()
					sim.paint_line(_line_start.x, _line_start.y, _hover_grid.x, _hover_grid.y, brush_radius, selected_element, brush_shape, true)
					_line_dragging = false
					stroke_committed.emit()
				_left_down = false
			accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hovering = false
		_last_hover_report = Vector3i(-99, -99, -99)
		if not demo_mode:
			hover_changed.emit(-1, -1, Elements.Id.EMPTY, Elements.AMBIENT_TEMP, 0)
	elif what == NOTIFICATION_FOCUS_EXIT:
		_left_down = false
		_right_down = false
		_line_dragging = false


func _emit_hover_if_needed() -> void:
	var eid: int = sim.get_cell_id(_hover_grid.x, _hover_grid.y)
	var key := Vector3i(_hover_grid.x, _hover_grid.y, eid)
	if key != _last_hover_report:
		_last_hover_report = key
		hover_changed.emit(_hover_grid.x, _hover_grid.y, eid, sim.get_cell_temp(_hover_grid.x, _hover_grid.y), sim.get_cell_aux(_hover_grid.x, _hover_grid.y))


func capture_png_image() -> Image:
	var img: Image = Image.create_from_data(sim.width, sim.height, false, Image.FORMAT_RGBA8, sim.albedo_bytes)
	var out: Image = Image.create_empty(sim.width, sim.height, false, Image.FORMAT_RGBA8)
	out.fill(Color("#080C17"))
	out.blend_rect(img, Rect2i(0, 0, sim.width, sim.height), Vector2i.ZERO)
	out.resize(sim.width * 4, sim.height * 4, Image.INTERPOLATE_NEAREST)
	return out


func refresh_after_snapshot() -> void:
	_init_textures()
	_sync_shader_params()
	_upload_textures(true)


# Inner lightweight overlay Control drawing ballistic vector FX & brush cursor on top of shader
class _SandOverlay extends Control:
	var owner_canvas: SandCanvas

	func _draw() -> void:
		if owner_canvas == null or owner_canvas.sim == null:
			return
		var sim: SandSim = owner_canvas.sim
		var sz: Vector2 = size
		if sz.x <= 1.0 or sz.y <= 1.0:
			return
		var sx: float = sz.x / float(sim.width)
		var sy: float = sz.y / float(sim.height)
		var off: Vector2 = owner_canvas._shake_offset

		# 1. Optional active 16x16 chunk debug overlay
		if owner_canvas.show_chunks and not owner_canvas.demo_mode:
			var cw: float = float(SandSim.CHUNK_SIZE) * sx
			var ch: float = float(SandSim.CHUNK_SIZE) * sy
			for cy in range(sim.chunks_h):
				for cx in range(sim.chunks_w):
					if sim.is_chunk_active(cx, cy):
						draw_rect(Rect2(Vector2(float(cx) * cw, float(cy) * ch) + off, Vector2(cw, ch)), Color(0.24, 0.95, 0.56, 0.30), false, 1.0)

		# 2. Free flying ballistic debris pixels
		for fp in sim.free_pixels:
			var p: Vector2 = Vector2(float(fp["x"]) * sx, float(fp["y"]) * sy) + off
			var col: Color = fp["color"] as Color
			draw_rect(Rect2(p, Vector2(maxf(2.0, sx), maxf(2.0, sy))), col, true)

		# 3. High-speed glowing firework & explosion sparks
		var t_now: float = owner_canvas._time_sec
		for sp in sim.fx_sparks:
			var age: float = float(sp["age"])
			var max_a: float = maxf(0.01, float(sp["max_age"]))
			var alpha: float = clampf(1.0 - pow(age / max_a, 1.45), 0.0, 1.0)
			if bool(sp["sparkle"]):
				var tw: float = 0.52 + 0.48 * sin(t_now * 44.0 + float(sp["x"]) * 3.1)
				alpha *= tw
			var p1: Vector2 = Vector2(float(sp["x"]) * sx, float(sp["y"]) * sy) + off
			var p0: Vector2 = Vector2(float(sp["px"]) * sx, float(sp["py"]) * sy) + off
			var tail: Vector2 = p1 + (p0 - p1) * 2.8
			var base_c: Color = sp["color"] as Color
			var r: float = float(sp["size"]) * (0.42 * (sx + sy) * 0.5)
			# Soft outer glow halo
			draw_circle(p1, r * 2.35, Color(base_c.r, base_c.g, base_c.b, alpha * 0.22))
			# Bright velocity streak
			draw_line(tail, p1, Color(base_c.r, base_c.g, base_c.b, alpha * 0.85), maxf(1.2, r * 0.9), true)
			# Hot white-tinted spark core
			var core: Color = base_c.lightened(0.48)
			core.a = alpha
			draw_circle(p1, maxf(1.2, r * 0.68), core)

		# 4. Ascending Firework Rockets
		for rk in sim.rockets:
			var rp: Vector2 = Vector2(float(rk["x"]) * sx, float(rk["y"]) * sy) + off
			var vel := Vector2(float(rk["vx"]) * sx, float(rk["vy"]) * sy)
			var tail_p: Vector2 = rp - vel.normalized() * 16.0 if vel.length() > 1.0 else rp + Vector2(0, 12)
			var hc: Color = SandSim.SPARK_PALETTE[int(rk["hue"]) % SandSim.SPARK_PALETTE.size()]
			draw_circle(rp, 10.0, Color(hc.r, hc.g, hc.b, 0.26))
			draw_line(tail_p, rp, Color(1.0, 0.86, 0.46, 0.92), 2.8, true)
			draw_circle(rp, 3.0, Color("#FFFBEB"))

		# 5. Blazing Meteors
		for mt in sim.meteors:
			var mp: Vector2 = Vector2(float(mt["x"]) * sx, float(mt["y"]) * sy) + off
			var vel := Vector2(float(mt["vx"]), float(mt["vy"])).normalized()
			draw_circle(mp, 24.0, Color(1.0, 0.42, 0.08, 0.24))
			draw_line(mp - vel * 36.0, mp, Color(1.0, 0.58, 0.14, 0.85), 8.0, true)
			draw_circle(mp, 7.5, Color("#FF7B1C"))
			draw_circle(mp, 4.2, Color("#FFF7D6"))

		# 6. Jagged Lightning Bolts
		for bl in sim.bolts:
			var pts_g: PackedVector2Array = bl["points"] as PackedVector2Array
			if pts_g.size() < 2:
				continue
			var alpha: float = clampf(1.0 - float(bl["age"]) / maxf(0.01, float(bl["max_age"])), 0.0, 1.0)
			var pts_s := PackedVector2Array()
			pts_s.resize(pts_g.size())
			for i in range(pts_g.size()):
				pts_s[i] = Vector2(pts_g[i].x * sx, pts_g[i].y * sy) + off
			var w: float = float(bl["width"])
			var bc: Color = bl["color"] as Color
			draw_polyline(pts_s, Color(0.22, 0.82, 1.0, alpha * 0.34), w * 4.2, true)
			draw_polyline(pts_s, Color(bc.r, bc.g, bc.b, alpha * 0.95), w, true)

		# 7. Interactive Brush / Tool Cursor & Shift-Line Preview
		if owner_canvas.demo_mode or not owner_canvas._hovering:
			return
		var cp: Vector2 = Vector2((float(owner_canvas._hover_grid.x) + 0.5) * sx, (float(owner_canvas._hover_grid.y) + 0.5) * sy)
		var r_px: float = maxf(3.0, (float(owner_canvas.brush_radius) + 0.5) * ((sx + sy) * 0.5))
		var tool_id: int = owner_canvas.active_tool
		var eid: int = owner_canvas.selected_element
		var tint: Color = Elements.swatches[eid]
		if tint.a < 0.2:
			tint = Color("#F8FAFC")

		if owner_canvas._right_down or tool_id == Tool.ERASER:
			draw_arc(cp, r_px, 0.0, TAU, 36, Color(1.0, 0.38, 0.44, 0.92), 1.8, true)
			draw_line(cp + Vector2(-4, -4), cp + Vector2(4, 4), Color(1.0, 0.5, 0.55, 0.8), 1.4, true)
			draw_line(cp + Vector2(4, -4), cp + Vector2(-4, 4), Color(1.0, 0.5, 0.55, 0.8), 1.4, true)
		elif tool_id == Tool.WIND:
			var wr: float = maxf(14.0, float(owner_canvas.brush_radius) * 3.0) * sx
			draw_arc(cp, wr, 0.0, TAU, 40, Color(0.42, 0.90, 1.0, 0.55), 1.5, true)
			draw_arc(cp, wr * 0.62, t_now * 3.0, t_now * 3.0 + PI * 1.1, 20, Color(0.62, 0.96, 1.0, 0.72), 1.6, true)
		elif tool_id == Tool.VORTEX:
			var vr: float = maxf(22.0, float(owner_canvas.brush_radius) * 4.2) * sx
			draw_arc(cp, vr, 0.0, TAU, 44, Color(0.75, 0.46, 1.0, 0.65), 1.6, true)
			for k in range(3):
				var a0: float = t_now * 5.2 + float(k) * (TAU / 3.0)
				draw_arc(cp, vr * 0.58, a0, a0 + 1.15, 16, Color(0.86, 0.62, 1.0, 0.85), 2.0, true)
			draw_circle(cp, 4.0, Color(0.15, 0.06, 0.30, 0.95))
			draw_arc(cp, 5.0, 0.0, TAU, 16, Color(0.85, 0.65, 1.0, 0.95), 1.6, true)
		elif tool_id == Tool.SHOCK:
			var sr: float = maxf(18.0, float(owner_canvas.brush_radius) * 3.2) * sx
			var pulse: float = 0.86 + 0.14 * sin(t_now * 8.0)
			draw_arc(cp, sr * pulse, 0.0, TAU, 40, Color(1.0, 0.78, 0.28, 0.78), 1.8, true)
			draw_arc(cp, 5.0, 0.0, TAU, 16, Color(1.0, 0.94, 0.72, 0.95), 1.5, true)
		elif tool_id == Tool.PICKER:
			draw_arc(cp, 9.0, 0.0, TAU, 24, Color("#FFFFFF"), 1.6, true)
			draw_line(cp + Vector2(-13, 0), cp + Vector2(-5, 0), Color("#38BDF8"), 1.6)
			draw_line(cp + Vector2(5, 0), cp + Vector2(13, 0), Color("#38BDF8"), 1.6)
			draw_line(cp + Vector2(0, -13), cp + Vector2(0, -5), Color("#38BDF8"), 1.6)
			draw_line(cp + Vector2(0, 5), cp + Vector2(0, 13), Color("#38BDF8"), 1.6)
		elif Elements.states[eid] == Elements.MatterState.ACTION:
			draw_arc(cp, 12.0, 0.0, TAU, 28, tint, 2.0, true)
			draw_line(cp + Vector2(0, -17), cp + Vector2(0, -7), tint, 1.8)
			draw_line(cp + Vector2(0, 7), cp + Vector2(0, 17), tint, 1.8)
			draw_line(cp + Vector2(-17, 0), cp + Vector2(-7, 0), tint, 1.8)
			draw_line(cp + Vector2(7, 0), cp + Vector2(17, 0), tint, 1.8)
		else:
			if owner_canvas.brush_shape == SandSim.BrushShape.SQUARE:
				draw_rect(Rect2(cp - Vector2(r_px, r_px), Vector2(r_px * 2.0, r_px * 2.0)), Color(tint.r, tint.g, tint.b, 0.92), false, 1.8)
			elif owner_canvas.brush_shape == SandSim.BrushShape.SPRAY:
				for k in range(12):
					var a0: float = float(k) * (TAU / 12.0)
					draw_arc(cp, r_px, a0, a0 + 0.24, 6, Color(tint.r, tint.g, tint.b, 0.92), 1.8, true)
			else:
				draw_arc(cp, r_px, 0.0, TAU, 36, Color(tint.r, tint.g, tint.b, 0.92), 1.8, true)
			draw_circle(cp, 1.5, Color(1, 1, 1, 0.8))

		# Straight line ghost preview
		if owner_canvas._line_dragging:
			var lp0: Vector2 = Vector2((float(owner_canvas._line_start.x) + 0.5) * sx, (float(owner_canvas._line_start.y) + 0.5) * sy)
			draw_line(lp0, cp, Color(tint.r, tint.g, tint.b, 0.52), maxf(2.0, r_px * 2.0), true)
			draw_line(lp0, cp, Color(1.0, 1.0, 1.0, 0.9), 1.5, true)
