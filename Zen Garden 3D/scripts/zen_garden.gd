extends Node3D
## Master 3D Zen Garden Scene Controller (Karesansui: 3D Zen Garden).
## Connects SandSimulation granular physics, ZenTools3D, ZenProps, GardenEnvironment,
## OrbitCameraRig, tactile continuous audio, starter presets, and full garden save/load.

var env_rig: GardenEnvironment
var sand_sim: SandSimulation
var water_sim: WaterSimulation
var fire_system: FireSystem
var tools_3d: ZenTools3D
var cam_rig: OrbitCameraRig
var hud: ZenHud
var props_container: Node3D
var garden_outline: GardenOutline
var outline_editor: OutlineEditor3D

# Tool & Interaction State
var active_tool: int = ZenTools3D.ToolType.RAKE
var rake_tines: int = 5
var rake_width: float = 0.82
var ring_assist: bool = false
var shovel_pour_mode: bool = false
var shovel_sand_vol: float = 0.0  # 0.0 .. MAX_SHOVEL_VOL
const MAX_SHOVEL_VOL := 6.0
var _shovel_full_notified: bool = false
var smoother_width: float = 1.15
var water_drain_mode: bool = false
var water_flow_mult: float = 1.0
var growth_speed_mult: float = 1.0  # 1.0 = exact 5 minutes (300s) full growth
var _shears_cooldown: float = 0.0

# Prop placement & hand editing state
var selected_place_id: String = "monolith"
var place_rot_y: float = 0.0
var place_scale: float = 1.0
var _next_place_seed: int = 42
var _ghost_prop: ZenPropInstance = null
var _placed_props: Array[ZenPropInstance] = []
var _selected_placed: ZenPropInstance = null
var _dragging_prop: ZenPropInstance = null

# Pointer / Stroke Tracking
var _lmb_down: bool = false
var _rmb_down: bool = false
var _mmb_down: bool = false
var _has_prev_hit: bool = false
var _prev_hit := Vector3.ZERO
var _last_dir_xz := Vector2(0.0, 1.0)
var _orbit_anchor_prop: ZenPropInstance = null
var _orbit_radius: float = 1.2

# Interactive 3D Outline Handle & Slider Debounce state (Tool 8 · Shape)
var _dragging_handle_idx: int = -1
var _outline_drag_accum: float = 0.0
var _outline_drag_dirty: bool = false
var _slider_outline_dirty: bool = false
var _slider_rebuild_accum: float = 0.0
var _surroundings_settle_timer: float = -1.0


func _ready() -> void:
	env_rig = GardenEnvironment.new()
	add_child(env_rig)

	garden_outline = GardenOutline.new()

	sand_sim = SandSimulation.new()
	add_child(sand_sim)

	water_sim = WaterSimulation.new()
	water_sim.bind_sand(sand_sim)
	add_child(water_sim)

	fire_system = FireSystem.new()
	add_child(fire_system)

	props_container = Node3D.new()
	props_container.name = "PlacedProps"
	add_child(props_container)

	outline_editor = OutlineEditor3D.new()
	add_child(outline_editor)

	tools_3d = ZenTools3D.new()
	add_child(tools_3d)

	cam_rig = OrbitCameraRig.new()
	add_child(cam_rig)

	hud = ZenHud.new()
	add_child(hud)

	_connect_signals()
	_rebuild_ghost()
	_load_garden_preset("kyoto_classic")


func _connect_signals() -> void:
	env_rig.atmosphere_changed.connect(_on_atmosphere_changed)
	hud.tool_selected.connect(_set_tool)
	hud.rake_config_changed.connect(func(t: int, w: float, assist: bool) -> void:
		rake_tines = t
		rake_width = w
		ring_assist = assist
		tools_3d.rebuild_rake_mesh(t, w)
	)
	hud.shovel_mode_changed.connect(func(pour: bool) -> void:
		shovel_pour_mode = pour
	)
	hud.smoother_width_changed.connect(func(w: float) -> void:
		smoother_width = w
		tools_3d.set_smoother_width(w)
	)
	hud.water_mode_changed.connect(func(drain: bool) -> void:
		water_drain_mode = drain
	)
	hud.water_flow_changed.connect(func(mult: float) -> void:
		water_flow_mult = mult
	)
	hud.clear_water_requested.connect(func() -> void:
		SfxPlayer.play("water_drop", 0.0, 0.75)
		water_sim.clear_all_water()
		hud.show_toast("Drained all custom water basins")
	)
	hud.growth_speed_changed.connect(func(mult: float) -> void:
		growth_speed_mult = mult
		hud.show_toast("Moss & Bonsai growth speed: %.0f× (%s cycle)" % [mult, "5m" if mult <= 1.5 else ("30s" if mult <= 12.0 else "10s")])
	)
	hud.grow_all_now_requested.connect(func() -> void:
		var grown_cnt: int = 0
		for p in _placed_props:
			if is_instance_valid(p) and p.is_trimmable():
				p.set_growth_age(ZenPropInstance.FULL_GROWTH_SEC)
				grown_cnt += 1
		if grown_cnt > 0:
			hud.show_toast("Bloomed %d Moss & Bonsai features to full 5m overgrowth — snip with Shears!" % grown_cnt)
		else:
			hud.show_toast("Place a Moss Feature or Bonsai Tree first to watch it grow!")
	)
	hud.prop_selected.connect(func(pid: String) -> void:
		selected_place_id = pid
		place_rot_y = 0.0
		place_scale = 1.0
		_next_place_seed = randi_range(1, 999999)
		_rebuild_ghost()
	)
	hud.prop_transform_requested.connect(func(dr: float, ds: float) -> void:
		place_rot_y += dr
		place_scale = clampf(place_scale + ds, 0.60, 1.70)
	)
	hud.prop_delete_requested.connect(_delete_selected_prop)
	hud.fresh_sand_requested.connect(func() -> void:
		SfxPlayer.play("singing_bowl", 0.0, 0.72)
		water_sim.clear_all_water()
		sand_sim.reset_sand(true)
		_refresh_all_obstacle_masks()
		hud.show_toast("Sand bed planed silky-smooth")
	)
	hud.undo_requested.connect(_perform_undo)
	hud.sand_palette_cycled.connect(_cycle_sand_palette)
	hud.time_preset_selected.connect(func(idx: int) -> void:
		env_rig.apply_preset(idx)
	)
	hud.camera_preset_selected.connect(func(pid: String) -> void:
		cam_rig.set_preset(pid)
	)
	hud.garden_preset_requested.connect(_load_garden_preset)
	hud.save_requested.connect(_save_garden_to_disk)
	hud.load_requested.connect(_load_garden_from_disk)

	# Garden Exterior Outline & Size Shaping Signals (Tool 8 · Shape)
	hud.outline_shape_selected.connect(func(sid: String) -> void:
		garden_outline.set_shape(sid)
		var nudged: int = _apply_outline_change(true, true, true)
		var extra: String = (" · tucked %d feature%s inside" % [nudged, "s" if nudged != 1 else ""]) if nudged > 0 else ""
		hud.show_toast("Garden shaped to %s%s" % [garden_outline.get_shape_label(), extra])
	)
	hud.outline_size_changed.connect(func(sc: float) -> void:
		garden_outline.set_size_scale(sc)
		_queue_interactive_outline_update()
	)
	hud.outline_aspect_changed.connect(func(asp: float) -> void:
		garden_outline.set_aspect(asp)
		_queue_interactive_outline_update()
	)
	hud.outline_rotation_changed.connect(func(rot: float) -> void:
		garden_outline.set_rotation_rad(rot)
		_queue_interactive_outline_update()
	)
	hud.outline_winding_changed.connect(func(w: float, l: float, c: float, wv: float) -> void:
		var keep_custom_bends: bool = (
			garden_outline.is_custom_edited
			and absf(l - garden_outline.path_length) < 0.01
			and absf(c - garden_outline.path_curve) < 0.01
			and absf(wv - garden_outline.path_waves) < 0.01
		)
		garden_outline.set_winding_params(w, l, c, wv, keep_custom_bends)
		_queue_interactive_outline_update()
	)
	hud.outline_handles_toggled.connect(func(on: bool) -> void:
		outline_editor.set_handles_enabled(on)
	)
	hud.outline_delete_handle_requested.connect(_delete_selected_outline_handle)
	hud.outline_reset_requested.connect(func() -> void:
		garden_outline.reset_to_parametric()
		_apply_outline_change(true, true, true)
		hud.show_toast("Reset %s outline to clean symmetry" % garden_outline.get_shape_label())
	)
	hud.outline_fit_camera_requested.connect(func() -> void:
		cam_rig.frame_garden()
	)


func _on_atmosphere_changed(night_factor: float) -> void:
	for p in _placed_props:
		if is_instance_valid(p):
			p.set_night_factor(night_factor)


func _set_tool(t: int) -> void:
	active_tool = t
	tools_3d.set_tool(t)
	hud.set_active_tool(t)
	if _ghost_prop != null:
		_ghost_prop.visible = (t == ZenTools3D.ToolType.PLACE)
	if t != ZenTools3D.ToolType.HAND:
		_select_placed_prop(null)
		_dragging_prop = null
	if outline_editor != null:
		var is_outline: bool = (t == ZenTools3D.ToolType.OUTLINE)
		outline_editor.set_active(is_outline)
		if is_outline:
			outline_editor.sync_outline(garden_outline)
			hud.sync_outline_ui(garden_outline)
		else:
			_dragging_handle_idx = -1
			_outline_drag_dirty = false


func _queue_interactive_outline_update() -> void:
	## Keeps slider dragging silky 60fps: updates glowing 3D outline + HUD immediately,
	## throttles sand/frame mesh updates, and settles temple surroundings once dragging pauses!
	outline_editor.sync_outline(garden_outline)
	hud.sync_outline_ui(garden_outline)
	_slider_outline_dirty = true
	_surroundings_settle_timer = 0.20


func _apply_outline_change(preserve_sand: bool = true, rebuild_surroundings: bool = true, auto_frame_cam: bool = false) -> int:
	if rebuild_surroundings:
		_slider_outline_dirty = false
		_surroundings_settle_timer = -1.0
	# Defer sand mesh upload until obstacle masks are refreshed -> ZERO double GPU rebuilds!
	var old_domain: Dictionary = sand_sim.apply_outline(garden_outline, preserve_sand, true)
	water_sim.on_outline_changed(old_domain, preserve_sand)
	env_rig.rebuild_for_outline(garden_outline, rebuild_surroundings)
	cam_rig.set_garden_bounds(garden_outline.get_bounds(), auto_frame_cam)
	outline_editor.sync_outline(garden_outline)
	hud.sync_outline_ui(garden_outline)

	var nudged_cnt: int = 0
	for p in _placed_props:
		if not is_instance_valid(p):
			continue
		var p_xz := Vector2(p.position.x, p.position.z)
		var wall_margin: float = clampf(maxf(p.get_world_rx(), p.get_world_rz()) * 0.55, 0.25, 0.62)
		if not sand_sim.is_inside_bed(p.position, wall_margin):
			var safe_xz: Vector2 = sand_sim.project_inside_bed(p_xz, wall_margin + 0.08)
			p.position.x = safe_xz.x
			p.position.z = safe_xz.y
			nudged_cnt += 1
		p.snap_to_ground(sand_sim.sample_height_world(p.position))
	_refresh_all_obstacle_masks()
	return nudged_cnt


func _delete_selected_outline_handle() -> void:
	if outline_editor == null or outline_editor.selected_handle_idx < 0:
		hud.show_toast("Select a gold 3D handle orb first, then press Del to remove it")
		return
	var target_idx: int = outline_editor.selected_handle_idx
	if garden_outline.delete_control_handle(target_idx):
		outline_editor.set_selected(-1)
		_apply_outline_change(true, true, false)
		SfxPlayer.play("stone_pick", 0.06, 0.72)
		hud.show_toast("Removed outline node")
	else:
		hud.show_toast("Cannot remove this node (minimum 3 corners/waypoints required)")


func _raycast_horizontal_plane(screen_pos: Vector2, plane_y: float = 0.30) -> Dictionary:
	var cam: Camera3D = cam_rig.camera
	var ro: Vector3 = cam.project_ray_origin(screen_pos)
	var rd: Vector3 = cam.project_ray_normal(screen_pos)
	if absf(rd.y) < 0.001:
		return {"hit": false}
	var t: float = (plane_y - ro.y) / rd.y
	if t <= 0.0 or t > 95.0:
		return {"hit": false}
	return {"hit": true, "pos": ro + rd * t}


func _rebuild_ghost() -> void:
	var prev_pos := Vector3.ZERO
	var had_prev: bool = false
	if _ghost_prop != null and is_instance_valid(_ghost_prop):
		prev_pos = _ghost_prop.position
		had_prev = _ghost_prop.visible
		_ghost_prop.queue_free()
	_ghost_prop = ZenProps.create_prop(selected_place_id, place_scale, true, _next_place_seed)
	_ghost_prop.set_yaw(place_rot_y)
	if had_prev:
		_ghost_prop.position = prev_pos
	_ghost_prop.visible = (active_tool == ZenTools3D.ToolType.PLACE)
	add_child(_ghost_prop)


func _cycle_sand_palette() -> void:
	var nxt: int = (sand_sim.current_palette_idx + 1) % SandSimulation.SAND_PALETTES.size()
	sand_sim.apply_palette(nxt)
	var pal: Dictionary = SandSimulation.SAND_PALETTES[nxt]
	tools_3d.set_sand_grain_color(pal["light"])
	hud.set_sand_palette_label(String(pal["label"]))


func _perform_undo() -> void:
	if sand_sim.pop_undo():
		SfxPlayer.play("undo")
		_refresh_all_obstacle_masks()
		hud.show_toast("Undid last sand stroke")
	else:
		hud.show_toast("Nothing further to undo")


func _raycast_sand_plane(screen_pos: Vector2) -> Dictionary:
	var cam: Camera3D = cam_rig.camera
	var ro: Vector3 = cam.project_ray_origin(screen_pos)
	var rd: Vector3 = cam.project_ray_normal(screen_pos)
	if absf(rd.y) < 0.001:
		return {"hit": false}
	var t: float = -ro.y / rd.y
	if t <= 0.0 or t > 60.0:
		return {"hit": false}
	var pt: Vector3 = ro + rd * t
	var inside: bool = sand_sim.is_inside_bed(pt, 0.06)
	if inside:
		pt.y = sand_sim.sample_height_world(pt)
	return {"hit": inside, "pos": pt}


func _find_prop_at(world_pos: Vector3) -> ZenPropInstance:
	var best: ZenPropInstance = null
	var best_d: float = 999.0
	for p in _placed_props:
		if not is_instance_valid(p):
			continue
		var r: float = maxf(p.get_world_rx(), p.get_world_rz()) + 0.22
		var d: float = Vector2(world_pos.x - p.position.x, world_pos.z - p.position.z).length()
		if d <= r and d < best_d:
			best_d = d
			best = p
	return best


func _find_nearest_prop(world_pos: Vector3) -> ZenPropInstance:
	var best: ZenPropInstance = null
	var best_d: float = 999.0
	for p in _placed_props:
		if not is_instance_valid(p):
			continue
		var d: float = Vector2(world_pos.x - p.position.x, world_pos.z - p.position.z).length()
		if d < best_d:
			best_d = d
			best = p
	return best


func _select_placed_prop(p: ZenPropInstance) -> void:
	if _selected_placed != null and is_instance_valid(_selected_placed):
		_selected_placed.set_highlighted(false)
	_selected_placed = p
	if _selected_placed != null and is_instance_valid(_selected_placed):
		_selected_placed.set_highlighted(true)


func _delete_selected_prop() -> void:
	if _selected_placed == null or not is_instance_valid(_selected_placed):
		return
	var target: ZenPropInstance = _selected_placed
	_select_placed_prop(null)
	_placed_props.erase(target)
	target.queue_free()
	SfxPlayer.play("stone_pick")
	_refresh_all_obstacle_masks()
	hud.show_toast("Removed piece from garden")


func _spawn_prop_at(prop_id: String, world_xz: Vector2, rot_y: float, sc: float, animate_drop: bool, seed_val: int = 0, imprint_sand: bool = true) -> ZenPropInstance:
	var inst: ZenPropInstance = ZenProps.create_prop(prop_id, sc, false, seed_val)
	inst.position = Vector3(world_xz.x, 0.0, world_xz.y)
	inst.set_yaw(rot_y)
	inst.set_night_factor(env_rig.current_night_factor)
	props_container.add_child(inst)
	_placed_props.append(inst)

	var ground_y: float = sand_sim.sample_height_world(inst.position)
	inst.impacted_sand.connect(_on_prop_impacted_sand)
	inst.water_spout_pulse.connect(_on_prop_water_spout)
	inst.fire_emit_pulse.connect(_on_prop_fire_emit)
	if animate_drop:
		inst.drop_from_height(ground_y, 0.65)
	else:
		inst.snap_to_ground(ground_y)
		var blocks_flow: bool = (prop_id != "arch_bridge" and prop_id != "torii_mini")
		if blocks_flow and imprint_sand:
			sand_sim.imprint_stone_impact(world_xz, inst.get_world_rx(), inst.get_world_rz(), inst.base_rot_y, inst.impact_depth * 0.65, true)
	return inst


func _on_prop_fire_emit(world_pos: Vector3, ember_count: int, smoke_count: int, is_steam: bool, spread: float) -> void:
	if ember_count > 0:
		fire_system.spawn_embers(world_pos, ember_count, spread, 1.0)
	if smoke_count > 0:
		fire_system.spawn_smoke(world_pos, smoke_count, is_steam, spread)


func _on_prop_water_spout(spray_pos: Vector3, basin_pos: Vector3, amount: float, spray_count: int) -> void:
	# Living water physics: Waterfalls & Bamboo Fountains emit droplets AND feed any adjacent dug hole!
	tools_3d.spawn_water_splash(spray_pos, spray_count, 0.09, 0.75)
	if sand_sim.is_inside_bed(basin_pos, 0.20):
		var fed: bool = water_sim.feed_basin_emitter(basin_pos, -0.05, amount)
		if fed or (water_sim.has_water() and water_sim.sample_depth_world(basin_pos) > 0.01):
			water_sim.trigger_splash(basin_pos, 0.36, 0.16)


func _on_prop_impacted_sand(prop: ZenPropInstance) -> void:
	if not is_instance_valid(prop):
		return
	var water_d: float = water_sim.sample_depth_world(prop.position)
	var blocks_flow: bool = (prop.prop_id != "arch_bridge" and prop.prop_id != "torii_mini")
	if blocks_flow:
		sand_sim.imprint_stone_impact(
			Vector2(prop.position.x, prop.position.z),
			prop.get_world_rx(),
			prop.get_world_rz(),
			prop.base_rot_y,
			prop.impact_depth,
			true
		)
	if water_d > 0.015:
		# Physical splash wave & glistening droplets when dropping a stone into a custom water pond!
		var splash_p := Vector3(prop.position.x, prop.position.y + water_d, prop.position.z)
		water_sim.trigger_splash(splash_p, maxf(prop.get_world_rx(), prop.get_world_rz()) + 0.45, 0.55)
		water_sim.wake_region(splash_p, 1.4)
		SfxPlayer.play("water_splash", 0.07, 0.92)
		tools_3d.spawn_water_splash(splash_p, 24, maxf(prop.get_world_rx(), prop.get_world_rz()) * 0.85, 1.75)
		if prop.is_fire_feature and prop.is_lit:
			prop.extinguish_by_water()
			hud.show_toast("Water extinguished the flame! Click it with Hand [5] to rekindle.")
	else:
		SfxPlayer.play("stone_drop", 0.08, 0.90)
		tools_3d.spawn_sand_burst(
			Vector3(prop.position.x, prop.position.y + 0.04, prop.position.z),
			22,
			maxf(prop.get_world_rx(), prop.get_world_rz()) * 0.9,
			1.35
		)


func _refresh_all_obstacle_masks() -> void:
	var fps: Array = []
	for p in _placed_props:
		if is_instance_valid(p) and p.prop_id != "arch_bridge" and p.prop_id != "torii_mini":
			fps.append({
				"pos": Vector2(p.position.x, p.position.z),
				"rx": p.get_world_rx(),
				"rz": p.get_world_rz(),
				"rot": p.base_rot_y,
			})
	sand_sim.rebuild_obstacle_masks(fps)


func _unhandled_input(event: InputEvent) -> void:
	if hud.has_open_modal():
		if event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
			hud.close_open_modal()
			get_viewport().set_input_as_handled()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var ke: InputEventKey = event as InputEventKey
		if ke.ctrl_pressed and ke.keycode == KEY_Z:
			_perform_undo()
			get_viewport().set_input_as_handled()
			return
		match ke.keycode:
			KEY_1:
				_set_tool(ZenTools3D.ToolType.RAKE)
			KEY_2:
				_set_tool(ZenTools3D.ToolType.SHOVEL)
			KEY_3:
				_set_tool(ZenTools3D.ToolType.SMOOTHER)
			KEY_4:
				_set_tool(ZenTools3D.ToolType.PLACE)
			KEY_5:
				_set_tool(ZenTools3D.ToolType.HAND)
			KEY_6:
				_set_tool(ZenTools3D.ToolType.WATER)
			KEY_7:
				_set_tool(ZenTools3D.ToolType.SHEARS)
			KEY_8:
				_set_tool(ZenTools3D.ToolType.OUTLINE)
			KEY_F:
				if active_tool == ZenTools3D.ToolType.SHOVEL:
					shovel_pour_mode = not shovel_pour_mode
					hud.set_shovel_pour_mode(shovel_pour_mode)
					SfxPlayer.play("ui_click")
				elif active_tool == ZenTools3D.ToolType.WATER:
					water_drain_mode = not water_drain_mode
					hud.set_water_drain_mode(water_drain_mode)
					SfxPlayer.play("ui_click")
			KEY_Q:
				if active_tool == ZenTools3D.ToolType.PLACE:
					place_rot_y -= 0.35
				elif active_tool == ZenTools3D.ToolType.HAND and _selected_placed != null and is_instance_valid(_selected_placed):
					_selected_placed.set_yaw(_selected_placed.base_rot_y - 0.35)
					_refresh_all_obstacle_masks()
			KEY_E:
				if active_tool == ZenTools3D.ToolType.PLACE:
					place_rot_y += 0.35
				elif active_tool == ZenTools3D.ToolType.HAND and _selected_placed != null and is_instance_valid(_selected_placed):
					_selected_placed.set_yaw(_selected_placed.base_rot_y + 0.35)
					_refresh_all_obstacle_masks()
			KEY_BRACKETLEFT:
				if active_tool == ZenTools3D.ToolType.PLACE:
					place_scale = clampf(place_scale - 0.12, 0.60, 1.70)
			KEY_BRACKETRIGHT:
				if active_tool == ZenTools3D.ToolType.PLACE:
					place_scale = clampf(place_scale + 0.12, 0.60, 1.70)
			KEY_DELETE, KEY_BACKSPACE:
				if active_tool == ZenTools3D.ToolType.HAND:
					_delete_selected_prop()
				elif active_tool == ZenTools3D.ToolType.OUTLINE:
					_delete_selected_outline_handle()
			KEY_H:
				hud.set_ui_hidden(not hud.is_ui_hidden())
			KEY_ESCAPE:
				if hud.is_ui_hidden():
					hud.set_ui_hidden(false)

	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			cam_rig.zoom_by(-1.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			cam_rig.zoom_by(1.0)
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_rmb_down = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			_mmb_down = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_lmb_down = mb.pressed
			if mb.pressed:
				_on_left_press(get_viewport().get_mouse_position())
			else:
				_on_left_release()

	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if _rmb_down:
			cam_rig.orbit_by(mm.relative.x, mm.relative.y)
		elif _mmb_down:
			cam_rig.pan_by(mm.relative.x, mm.relative.y)


func _on_left_press(screen_pos: Vector2) -> void:
	if active_tool == ZenTools3D.ToolType.OUTLINE:
		if not outline_editor.handles_enabled:
			return
		var pr: Dictionary = _raycast_horizontal_plane(screen_pos, 0.32)
		if not bool(pr.get("hit", false)):
			return
		var hit_p: Vector3 = pr["pos"]
		var hit_xz := Vector2(hit_p.x, hit_p.z)
		var pick: Dictionary = outline_editor.pick_handle(hit_xz, 0.72)
		var kind: String = String(pick["kind"])
		var idx: int = int(pick["idx"])
		if kind == "control":
			outline_editor.set_selected(idx)
			if Input.is_key_pressed(KEY_SHIFT):
				_delete_selected_outline_handle()
			else:
				_dragging_handle_idx = idx
				_outline_drag_accum = 0.0
				_outline_drag_dirty = false
				SfxPlayer.play("ui_click", 0.05, 0.70)
		elif kind == "midpoint":
			var new_idx: int = garden_outline.insert_handle_after(idx)
			if new_idx >= 0:
				outline_editor.set_selected(new_idx)
				outline_editor.sync_outline(garden_outline)
				_dragging_handle_idx = new_idx
				_outline_drag_accum = 0.0
				_outline_drag_dirty = true
				SfxPlayer.play("ui_click", 0.05, 0.82)
		else:
			outline_editor.set_selected(-1)
		return

	var rc: Dictionary = _raycast_sand_plane(screen_pos)
	if not bool(rc.get("hit", false)):
		return
	var hit_pos: Vector3 = rc["pos"]

	if active_tool == ZenTools3D.ToolType.RAKE or active_tool == ZenTools3D.ToolType.SHOVEL or active_tool == ZenTools3D.ToolType.SMOOTHER:
		sand_sim.push_undo()
		_prev_hit = hit_pos
		_has_prev_hit = true
		# Immediate tactile stamp on initial press so even a single click visibly sculpts the sand!
		if active_tool == ZenTools3D.ToolType.RAKE:
			sand_sim.apply_rake_stamp(hit_pos, _last_dir_xz, rake_tines, rake_width, 0.088)
		elif active_tool == ZenTools3D.ToolType.SMOOTHER:
			sand_sim.apply_smoothing_stick(hit_pos, hit_pos + Vector3(_last_dir_xz.x * 0.04, 0.0, _last_dir_xz.y * 0.04), smoother_width, 0.65)
		# Stone-ring orbit assist lock when Shift or button is active
		if active_tool == ZenTools3D.ToolType.RAKE and (ring_assist or Input.is_key_pressed(KEY_SHIFT)):
			_orbit_anchor_prop = _find_nearest_prop(hit_pos)
			if _orbit_anchor_prop != null:
				_orbit_radius = clampf(
					Vector2(hit_pos.x - _orbit_anchor_prop.position.x, hit_pos.z - _orbit_anchor_prop.position.z).length(),
					maxf(_orbit_anchor_prop.get_world_rx(), _orbit_anchor_prop.get_world_rz()) + 0.32,
					3.4
				)
		else:
			_orbit_anchor_prop = null

	elif active_tool == ZenTools3D.ToolType.PLACE:
		sand_sim.push_undo()
		_spawn_prop_at(selected_place_id, Vector2(hit_pos.x, hit_pos.z), place_rot_y, place_scale, true, _next_place_seed)
		_next_place_seed = randi_range(1, 999999)
		_rebuild_ghost()
		SfxPlayer.play("ui_click", 0.06, 0.65)

	elif active_tool == ZenTools3D.ToolType.HAND:
		var clicked_prop: ZenPropInstance = _find_prop_at(hit_pos)
		_select_placed_prop(clicked_prop)
		if clicked_prop != null:
			clicked_prop.nudge_interact()
			_dragging_prop = clicked_prop

	elif active_tool == ZenTools3D.ToolType.SHEARS:
		_try_trim_at(hit_pos)


func _try_trim_at(world_pos: Vector3) -> void:
	var trimmed_total: int = 0
	var trimmed_name: String = ""
	for p in _placed_props:
		if not is_instance_valid(p) or not p.is_trimmable():
			continue
		var reach: float = maxf(p.get_world_rx(), p.get_world_rz()) + 0.65
		if Vector2(p.position.x - world_pos.x, p.position.z - world_pos.z).length() > reach:
			continue
		var snips: Array[Vector3] = p.trim_at_world(world_pos, 0.82)
		if not snips.is_empty():
			trimmed_total += snips.size()
			trimmed_name = String(ZenProps.get_spec(p.prop_id)["name"])
			for sp in snips:
				tools_3d.spawn_clippings(sp, p.clipping_color, 5)
	if trimmed_total > 0:
		tools_3d.trigger_shears_snip()
		SfxPlayer.play("shears_snip", 0.08, 0.85)
		_shears_cooldown = 0.14
		if not trimmed_name.is_empty():
			hud.show_toast("Trimmed %s cleanly ✂" % trimmed_name)
	elif _shears_cooldown <= 0.0:
		tools_3d.trigger_shears_snip()
		SfxPlayer.play("shears_snip", 0.08, 0.38)
		_shears_cooldown = 0.24


func _on_left_release() -> void:
	_has_prev_hit = false
	_orbit_anchor_prop = null
	_shovel_full_notified = false
	if _dragging_handle_idx >= 0:
		_dragging_handle_idx = -1
		_outline_drag_dirty = false
		_apply_outline_change(true, true, false)
	if _dragging_prop != null and is_instance_valid(_dragging_prop):
		var p: ZenPropInstance = _dragging_prop
		_dragging_prop = null
		_refresh_all_obstacle_masks()
		p.drop_from_height(sand_sim.sample_height_world(p.position), 0.34)


func _process(delta: float) -> void:
	# Guard against mouse button release occurring over HUD widgets or outside window
	if _lmb_down and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_lmb_down = false
		_on_left_release()
	if _rmb_down and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_rmb_down = false
	if _mmb_down and not Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
		_mmb_down = false

	if hud.has_open_modal():
		return

	env_rig.update_camera_shadow_fit(cam_rig.get_current_dist())

	# Live Courtyard Fire Physics, Wind Coupling & 5-Minute Moss/Bonsai Growth Loop
	if _shears_cooldown > 0.0:
		_shears_cooldown = maxf(0.0, _shears_cooldown - delta)
	var lit_fire_power: float = 0.0
	for p in _placed_props:
		if not is_instance_valid(p):
			continue
		p.set_wind(fire_system.wind_xz)
		if p.is_fire_feature and p.is_lit:
			lit_fire_power += p.fire_strength
		if p.is_trimmable():
			var near_water: float = water_sim.sample_depth_world(p.position)
			var moist_boost: float = 1.35 if near_water > 0.005 else 1.0
			p.update_growth(delta, growth_speed_mult, moist_boost)
	SfxPlayer.set_ambient_fire_level(clampf(lit_fire_power * 0.28, 0.0, 0.90))

	# Throttled outline slider updates + deferred courtyard surroundings settle
	if _slider_outline_dirty:
		_slider_rebuild_accum += delta
		if _slider_rebuild_accum >= 0.06:
			_slider_rebuild_accum = 0.0
			_slider_outline_dirty = false
			_apply_outline_change(true, false, false)
	if _surroundings_settle_timer > 0.0:
		_surroundings_settle_timer -= delta
		if _surroundings_settle_timer <= 0.0:
			_surroundings_settle_timer = -1.0
			if _slider_outline_dirty:
				_slider_outline_dirty = false
				_apply_outline_change(true, true, false)
			else:
				env_rig.rebuild_for_outline(garden_outline, true)

	var mouse_pos: Vector2 = get_viewport().get_mouse_position()

	# Interactive 3D Garden Outline Sculpting Mode (Tool 8 · Shape)
	if active_tool == ZenTools3D.ToolType.OUTLINE:
		tools_3d.update_cursor(Vector3.ZERO, _last_dir_xz, false, false, false)
		var pr_m: Dictionary = _raycast_horizontal_plane(mouse_pos, 0.32)
		if bool(pr_m.get("hit", false)) and outline_editor.handles_enabled:
			var hp3: Vector3 = pr_m["pos"]
			var hp_xz := Vector2(hp3.x, hp3.z)
			if _lmb_down and _dragging_handle_idx >= 0 and not _rmb_down:
				if garden_outline.move_control_handle(_dragging_handle_idx, hp_xz):
					outline_editor.sync_outline(garden_outline)
					hud.sync_outline_ui(garden_outline)
					_outline_drag_dirty = true
				_outline_drag_accum += delta
				if _outline_drag_dirty and _outline_drag_accum >= 0.065:
					_outline_drag_accum = 0.0
					_outline_drag_dirty = false
					_apply_outline_change(true, false, false)
			else:
				var h_pick: Dictionary = outline_editor.pick_handle(hp_xz, 0.72)
				outline_editor.set_hover(String(h_pick["kind"]), int(h_pick["idx"]))
		else:
			outline_editor.set_hover("", -1)
		return

	var rc: Dictionary = _raycast_sand_plane(mouse_pos)
	var hit_valid: bool = bool(rc.get("hit", false))
	var hit_pos: Vector3 = rc.get("pos", _prev_hit)

	# Live growth inspection readout when hovering with Trimming Shears [7]
	if active_tool == ZenTools3D.ToolType.SHEARS and hit_valid:
		var hover_p: ZenPropInstance = _find_prop_at(hit_pos)
		if hover_p != null and hover_p.is_trimmable():
			var pct: int = int(round(hover_p.get_growth_fraction() * 100.0))
			var mins: int = int(hover_p.growth_age) / 60
			var secs: int = int(hover_p.growth_age) % 60
			var nm: String = String(ZenProps.get_spec(hover_p.prop_id)["name"])
			var tag: String = "Overgrown — Click to Trim!" if pct >= 25 else "Neatly Manicured"
			hud.set_shears_status("%s · Growth: %d%% (%d:%02d / 5:00) · %s" % [nm, pct, mins, secs, tag])
		else:
			hud.set_shears_status("Hover Moss or Bonsai to inspect 5m growth · Click/Drag to trim!")

	# Handle ghost preview in Place mode with silky-smooth cursor tracking & hover float
	if _ghost_prop != null and is_instance_valid(_ghost_prop):
		var want_ghost: bool = (active_tool == ZenTools3D.ToolType.PLACE and hit_valid)
		if want_ghost and not _ghost_prop.visible:
			_ghost_prop.position = Vector3(hit_pos.x, hit_pos.y + 0.08, hit_pos.z)
		_ghost_prop.visible = want_ghost
		if _ghost_prop.visible:
			var hover_bob: float = sin(float(Time.get_ticks_msec()) * 0.0038) * 0.018
			var g_dest := Vector3(hit_pos.x, hit_pos.y + 0.04 + hover_bob, hit_pos.z)
			_ghost_prop.position = _ghost_prop.position.lerp(g_dest, minf(1.0, delta * 18.0))
			_ghost_prop.rotation.y = lerp_angle(_ghost_prop.rotation.y, place_rot_y, minf(1.0, delta * 16.0))
			_ghost_prop.scale = _ghost_prop.scale.lerp(Vector3.ONE * place_scale, minf(1.0, delta * 16.0))

	# Handle Hand-tool prop dragging (clamped smoothly inside ANY garden outline shape!)
	if active_tool == ZenTools3D.ToolType.HAND and _lmb_down and _dragging_prop != null and is_instance_valid(_dragging_prop) and hit_valid:
		var safe_drag: Vector2 = sand_sim.project_inside_bed(Vector2(hit_pos.x, hit_pos.z), 0.34)
		_dragging_prop.position.x = lerpf(_dragging_prop.position.x, safe_drag.x, minf(1.0, delta * 18.0))
		_dragging_prop.position.z = lerpf(_dragging_prop.position.z, safe_drag.y, minf(1.0, delta * 18.0))
		_dragging_prop.position.y = lerpf(_dragging_prop.position.y, hit_pos.y + 0.32, minf(1.0, delta * 14.0))

	# Active Sand & Water Sculpting Physics (Rake / Shovel / Smoothing Stick / Water Ladle)
	var is_pouring_sand: bool = (active_tool == ZenTools3D.ToolType.SHOVEL and (shovel_pour_mode or Input.is_key_pressed(KEY_SHIFT)) and _lmb_down and hit_valid)
	var is_pouring_water: bool = (active_tool == ZenTools3D.ToolType.WATER and not (water_drain_mode or Input.is_key_pressed(KEY_SHIFT)) and _lmb_down and hit_valid)
	var is_pouring_now: bool = is_pouring_sand or is_pouring_water
	if _lmb_down and hit_valid and not _rmb_down:
		var target_pos: Vector3 = hit_pos
		# Circular Ripple Orbit constraint around stone if Shift or Ripple Assist enabled
		if active_tool == ZenTools3D.ToolType.RAKE and _orbit_anchor_prop != null and is_instance_valid(_orbit_anchor_prop):
			var center_xz := Vector2(_orbit_anchor_prop.position.x, _orbit_anchor_prop.position.z)
			var rel := Vector2(hit_pos.x - center_xz.x, hit_pos.z - center_xz.y)
			if rel.length_squared() > 0.001:
				var snapped: Vector2 = center_xz + rel.normalized() * _orbit_radius
				target_pos = Vector3(snapped.x, sand_sim.sample_height_world(Vector3(snapped.x, 0.0, snapped.y)), snapped.y)

		if not _has_prev_hit:
			sand_sim.push_undo()
			_prev_hit = target_pos
			_has_prev_hit = true

		var move_v := Vector2(target_pos.x - _prev_hit.x, target_pos.z - _prev_hit.z)
		var move_len: float = move_v.length()
		if move_len > 0.012:
			var raw_dir: Vector2 = move_v / move_len
			_last_dir_xz = _last_dir_xz.lerp(raw_dir, clampf(move_len * 4.5, 0.22, 0.65)).normalized()

		var water_under: float = water_sim.sample_depth_world(target_pos)

		if active_tool == ZenTools3D.ToolType.RAKE and move_len > 0.004:
			var vol: float = sand_sim.apply_rake_stroke(_prev_hit, target_pos, rake_tines, rake_width, 0.088)
			water_sim.wake_region(target_pos, rake_width + 0.5)
			var spd: float = clampf(move_len / maxf(0.008, delta) * 0.25, 0.15, 1.0)
			if water_under > 0.01:
				water_sim.trigger_splash(target_pos, rake_width * 0.55, 0.26)
				tools_3d.spawn_water_splash(Vector3(target_pos.x, target_pos.y + water_under, target_pos.z), 3, rake_width * 0.38, 0.85)
				SfxPlayer.feed_water_flow(spd * 0.72)
			else:
				SfxPlayer.feed_sand_friction(spd, 0.85 + spd * 0.35)
				if vol > 0.02:
					tools_3d.spawn_sand_burst(target_pos, clampi(int(vol * 10.0), 1, 6), rake_width * 0.42, 0.72)
			_prev_hit = target_pos

		elif active_tool == ZenTools3D.ToolType.SHOVEL:
			var do_pour: bool = shovel_pour_mode or Input.is_key_pressed(KEY_SHIFT)
			if do_pour:
				_shovel_full_notified = false
				if shovel_sand_vol > 0.01:
					var pour_req: float = minf(shovel_sand_vol, delta * 3.4)
					var poured: float = sand_sim.apply_shovel_pour(target_pos, pour_req, 0.48)
					water_sim.wake_region(target_pos, 1.1)
					if water_under > 0.01:
						water_sim.trigger_splash(target_pos, 0.48, 0.24)
					shovel_sand_vol = maxf(0.0, shovel_sand_vol - maxf(poured, pour_req * 0.55))
					tools_3d.spawn_pour_stream(target_pos, 5)
					SfxPlayer.feed_sand_friction(0.60, 1.25)
				else:
					hud.show_toast("Shovel empty — Dig & Scoop some sand first (press [F])")
					_lmb_down = false
			else:
				var remaining_cap: float = MAX_SHOVEL_VOL - shovel_sand_vol
				if remaining_cap <= 0.005:
					shovel_sand_vol = MAX_SHOVEL_VOL
					if not _shovel_full_notified:
						_shovel_full_notified = true
						SfxPlayer.play("ui_hover", 0.0, 0.65)
						hud.show_toast("Shovel is full (100%) — press [F] or hold Shift to Pour sand!")
				else:
					var cap_scale: float = clampf(remaining_cap / 0.85, 0.18, 1.0)
					var dug: float = sand_sim.apply_shovel_dig(target_pos, _last_dir_xz, 0.48, delta * 1.55 * cap_scale)
					water_sim.wake_region(target_pos, 1.2)
					if dug > 0.002:
						shovel_sand_vol = minf(MAX_SHOVEL_VOL, shovel_sand_vol + dug * 0.42)
						if water_under > 0.01:
							water_sim.trigger_splash(target_pos, 0.48, 0.28)
							tools_3d.spawn_water_splash(Vector3(target_pos.x, target_pos.y + water_under, target_pos.z), 5, 0.30, 1.05)
							SfxPlayer.feed_water_flow(0.68)
						else:
							tools_3d.spawn_sand_burst(target_pos, 5, 0.32, 1.25)
							SfxPlayer.feed_sand_friction(0.75, 0.78)
			_prev_hit = target_pos

		elif active_tool == ZenTools3D.ToolType.SMOOTHER and move_len > 0.003:
			var sm: float = sand_sim.apply_smoothing_stick(_prev_hit, target_pos, smoother_width, 0.65)
			water_sim.wake_region(target_pos, smoother_width + 0.4)
			var spd_s: float = clampf(move_len / maxf(0.008, delta) * 0.20, 0.12, 0.85)
			SfxPlayer.feed_sand_friction(spd_s * 0.72, 0.72 + spd_s * 0.2)
			if sm > 0.04:
				tools_3d.spawn_sand_burst(target_pos, 2, smoother_width * 0.45, 0.45)
			_prev_hit = target_pos

		elif active_tool == ZenTools3D.ToolType.WATER:
			var do_drain: bool = water_drain_mode or Input.is_key_pressed(KEY_SHIFT)
			if do_drain:
				var drained: float = water_sim.drain_water(target_pos, delta * 1.5 * water_flow_mult, 0.56)
				if drained > 0.001:
					SfxPlayer.feed_water_flow(0.45)
			else:
				var surf_pos := Vector3(target_pos.x, water_sim.sample_surface_y_world(target_pos), target_pos.z)
				water_sim.pour_water(target_pos, delta * 2.2 * water_flow_mult, 0.38)
				tools_3d.spawn_water_pour(surf_pos, 6)
				SfxPlayer.feed_water_flow(0.78)
				# Water ↔ Fire Physics: pouring water onto a lit fire feature extinguishes it with steam!
				for fp in _placed_props:
					if is_instance_valid(fp) and fp.is_fire_feature and fp.is_lit:
						if Vector2(fp.position.x - target_pos.x, fp.position.z - target_pos.z).length() <= maxf(fp.get_world_rx(), fp.get_world_rz()) + 0.38:
							if fp.extinguish_by_water():
								hud.show_toast("Extinguished flame with steam! Click with Hand [5] to rekindle.")
			_prev_hit = target_pos

		elif active_tool == ZenTools3D.ToolType.SHEARS:
			if _shears_cooldown <= 0.0:
				_try_trim_at(target_pos)
			_prev_hit = target_pos

		var engaged_now: bool = not (active_tool == ZenTools3D.ToolType.SHOVEL and not is_pouring_sand and shovel_sand_vol >= MAX_SHOVEL_VOL - 0.005)
		var cursor_y_pos := Vector3(target_pos.x, maxf(target_pos.y, water_sim.sample_surface_y_world(target_pos)), target_pos.z)
		tools_3d.update_cursor(cursor_y_pos, _last_dir_xz, engaged_now, is_pouring_now, hit_valid)
	else:
		var hover_pos := Vector3(hit_pos.x, maxf(hit_pos.y, water_sim.sample_surface_y_world(hit_pos)), hit_pos.z)
		tools_3d.update_cursor(hover_pos, _last_dir_xz, false, false, hit_valid)

	var fill01: float = clampf(shovel_sand_vol / MAX_SHOVEL_VOL, 0.0, 1.0)
	tools_3d.shovel_fill = fill01
	hud.update_shovel_fill(fill01)


# =============================================================================
# STARTER GARDEN PRESETS
# =============================================================================
func _clear_all_props() -> void:
	_select_placed_prop(null)
	_dragging_prop = null
	for p in _placed_props:
		if is_instance_valid(p):
			p.queue_free()
	_placed_props.clear()
	sand_sim.clear_all_obstacles()


func _load_garden_preset(preset_name: String) -> void:
	_clear_all_props()
	water_sim.clear_all_water()
	shovel_sand_vol = 0.0

	# Configure exterior outline shape & size for this preset (Blank Canvas keeps player's active shape!)
	if preset_name == "winding_path_trail":
		garden_outline.size_scale = 1.10
		garden_outline.rotation_rad = 0.0
		garden_outline.aspect = 1.0
		garden_outline.path_width = 3.25
		garden_outline.path_length = 12.2
		garden_outline.path_curve = 2.05
		garden_outline.path_waves = 1.0
		garden_outline.set_shape("winding_path")
		_apply_outline_change(false, true, true)
	elif preset_name == "octagon_pavilion":
		garden_outline.size_scale = 1.18
		garden_outline.aspect = 1.0
		garden_outline.rotation_rad = 0.0
		garden_outline.set_shape("octagon")
		_apply_outline_change(false, true, true)
	elif preset_name == "triangle_peak":
		garden_outline.size_scale = 1.18
		garden_outline.aspect = 1.0
		garden_outline.rotation_rad = 0.0
		garden_outline.set_shape("triangle")
		_apply_outline_change(false, true, true)
	elif preset_name != "blank_canvas":
		garden_outline.size_scale = 1.0
		garden_outline.aspect = 1.0
		garden_outline.rotation_rad = 0.0
		garden_outline.set_shape("rectangle")
		_apply_outline_change(false, true, true)
	else:
		sand_sim.reset_sand(false)

	if preset_name == "kyoto_classic":
		sand_sim.apply_palette(0)
		tools_3d.set_sand_grain_color(sand_sim.get_palette_sand_color())
		hud.set_sand_palette_label("Shirakawa Ivory")
		env_rig.apply_preset(0)
		hud.set_time_preset(0)

		_spawn_prop_at("moss_cluster", Vector2(-2.3, -0.5), 0.3, 1.15, false, 11)
		_spawn_prop_at("monolith", Vector2(-1.6, -1.2), 0.8, 1.05, false, 23)
		_spawn_prop_at("maple_bonsai", Vector2(-3.5, -2.2), 0.4, 1.25, false, 31)
		_spawn_prop_at("lantern", Vector2(2.6, -1.7), -0.3, 1.10, false, 41)
		_spawn_prop_at("river_stone", Vector2(1.9, 1.1), 0.5, 1.15, false, 53)
		_spawn_prop_at("cairn", Vector2(2.7, 1.6), 0.2, 1.05, false, 61)
		_spawn_prop_at("bamboo_fountain", Vector2(3.6, -2.5), -0.6, 1.15, false, 71)
		_spawn_prop_at("moss_mound", Vector2(-2.9, 1.9), -0.4, 1.10, false, 83)

		sand_sim.rake_classic_parallel_lines(5)
		sand_sim.rake_concentric_ripples(Vector2(-2.1, -0.7), 1.08, 1.78, 4)
		sand_sim.rake_concentric_ripples(Vector2(2.0, 1.2), 0.96, 1.54, 3)
		_refresh_all_obstacle_masks()
		hud.show_toast("Loaded Kyoto Courtyard Classic")

	elif preset_name == "firelight_bonsai":
		sand_sim.apply_palette(2)
		tools_3d.set_sand_grain_color(sand_sim.get_palette_sand_color())
		hud.set_sand_palette_label("Volcanic Basalt")
		env_rig.apply_preset(2)
		hud.set_time_preset(2)

		_spawn_prop_at("stone_firepit", Vector2(0.0, 0.2), 0.0, 1.15, false, 14)
		_spawn_prop_at("fire_brazier", Vector2(-2.6, -1.6), 0.4, 1.12, false, 24)
		_spawn_prop_at("fire_brazier", Vector2(2.6, -1.6), -0.4, 1.12, false, 34)
		_spawn_prop_at("bamboo_torch", Vector2(-3.6, 1.6), 0.0, 1.05, false, 44)
		_spawn_prop_at("bamboo_torch", Vector2(3.6, 1.6), 0.0, 1.05, false, 54)
		_spawn_prop_at("fire_bowl", Vector2(0.0, 2.2), 0.0, 1.05, false, 64)

		# Living Zen Bonsai & Moss Carpets pre-grown to 85% so you can admire & trim them right away!
		var b_main: ZenPropInstance = _spawn_prop_at("living_bonsai", Vector2(-2.4, 0.8), 0.35, 1.25, false, 74)
		b_main.set_growth_age(ZenPropInstance.FULL_GROWTH_SEC * 0.88)
		var m_l: ZenPropInstance = _spawn_prop_at("moss_carpet", Vector2(2.5, 0.8), -0.3, 1.22, false, 84)
		m_l.set_growth_age(ZenPropInstance.FULL_GROWTH_SEC * 0.92)
		var m_r: ZenPropInstance = _spawn_prop_at("moss_mound", Vector2(-1.4, -2.1), 0.5, 1.10, false, 94)
		m_r.set_growth_age(ZenPropInstance.FULL_GROWTH_SEC * 0.85)
		_spawn_prop_at("koi_basin", Vector2(1.5, -2.1), 0.0, 1.10, false, 104)

		sand_sim.rake_concentric_ripples(Vector2(0.0, 0.2), 1.05, 2.05, 5)
		sand_sim.rake_concentric_ripples(Vector2(-2.4, 0.8), 0.72, 1.25, 3)
		_refresh_all_obstacle_masks()
		hud.show_toast("Loaded Firelight & Living Bonsai Hearth (Try Tool 7 Shears!)")

	elif preset_name == "emerald_koi":
		sand_sim.apply_palette(1)
		tools_3d.set_sand_grain_color(sand_sim.get_palette_sand_color())
		hud.set_sand_palette_label("Kyoto Warm Gold")
		env_rig.apply_preset(1)
		hud.set_time_preset(1)

		_spawn_prop_at("koi_pond", Vector2(0.0, 0.3), 0.2, 1.15, false, 15)
		_spawn_prop_at("stone_waterfall", Vector2(-1.6, -2.1), 0.35, 1.15, false, 25)
		_spawn_prop_at("bamboo_grove", Vector2(-3.5, -2.3), 0.2, 1.20, false, 35)
		_spawn_prop_at("bamboo_grove", Vector2(3.6, -2.1), -0.4, 1.12, false, 45)
		_spawn_prop_at("moss_carpet", Vector2(-2.9, 1.6), 0.5, 1.25, false, 55)
		_spawn_prop_at("moss_carpet", Vector2(2.8, 1.7), -0.3, 1.18, false, 65)
		_spawn_prop_at("fern_cluster", Vector2(-2.5, -1.3), 0.8, 1.15, false, 75)
		_spawn_prop_at("fern_cluster", Vector2(2.4, -1.6), 1.4, 1.10, false, 85)
		_spawn_prop_at("azalea_bush", Vector2(3.3, 0.2), -0.6, 1.10, false, 95)
		_spawn_prop_at("lantern", Vector2(2.3, 1.9), -0.2, 1.05, false, 105)

		sand_sim.rake_classic_parallel_lines(5)
		sand_sim.rake_concentric_ripples(Vector2(0.0, 0.3), 1.38, 2.15, 4)
		_refresh_all_obstacle_masks()
		hud.show_toast("Loaded Emerald Moss & Koi Oasis")

	elif preset_name == "sakura_dusk":
		sand_sim.apply_palette(0)
		tools_3d.set_sand_grain_color(sand_sim.get_palette_sand_color())
		hud.set_sand_palette_label("Shirakawa Ivory")
		env_rig.apply_preset(2)
		hud.set_time_preset(2)

		_spawn_prop_at("cherry_blossom", Vector2(-3.1, -1.8), 0.3, 1.25, false, 21)
		_spawn_prop_at("cherry_blossom", Vector2(3.2, -1.6), -0.8, 1.18, false, 33)
		_spawn_prop_at("torii_mini", Vector2(0.0, -2.3), 0.0, 1.20, false, 44)
		_spawn_prop_at("moss_stepping_stones", Vector2(0.0, -0.5), PI * 0.5, 1.15, false, 55)
		_spawn_prop_at("moss_stepping_stones", Vector2(0.1, 1.5), PI * 0.5 + 0.12, 1.15, false, 66)
		_spawn_prop_at("lantern", Vector2(-1.6, -1.6), 0.2, 1.10, false, 77)
		_spawn_prop_at("lantern", Vector2(1.7, 1.6), -0.4, 1.10, false, 88)
		_spawn_prop_at("azalea_bush", Vector2(-2.9, 1.5), 0.5, 1.15, false, 99)
		_spawn_prop_at("koi_basin", Vector2(2.7, 0.3), 0.0, 1.15, false, 111)
		_spawn_prop_at("moss_lantern_rock", Vector2(-2.5, 0.2), -0.5, 1.10, false, 122)

		sand_sim.rake_classic_parallel_lines(5)
		sand_sim.rake_concentric_ripples(Vector2(-2.5, 0.2), 0.92, 1.48, 3)
		sand_sim.rake_concentric_ripples(Vector2(2.7, 0.3), 0.84, 1.42, 3)
		_refresh_all_obstacle_masks()
		hud.show_toast("Loaded Sakura Blossoms at Dusk")

	elif preset_name == "mountain_pine":
		sand_sim.apply_palette(0)
		tools_3d.set_sand_grain_color(sand_sim.get_palette_sand_color())
		hud.set_sand_palette_label("Shirakawa Ivory")
		env_rig.apply_preset(0)
		hud.set_time_preset(0)

		# Sculpt two dramatic 3D Zen sand mountains (Kogetsudai / Mount Fuji inspired!)
		for _m1 in range(8):
			sand_sim.apply_shovel_pour(Vector3(-2.6, 0.0, -1.2), 3.4, 1.45)
		for _m2 in range(6):
			sand_sim.apply_shovel_pour(Vector3(2.8, 0.0, 1.1), 2.8, 1.25)

		_spawn_prop_at("black_pine", Vector2(-3.2, -2.0), 0.4, 1.28, false, 17)
		_spawn_prop_at("black_pine", Vector2(3.3, -1.9), -1.8, 1.15, false, 27)
		_spawn_prop_at("monolith", Vector2(-1.4, -0.4), 0.5, 1.22, false, 37)
		_spawn_prop_at("moss_lantern_rock", Vector2(1.4, -0.7), -0.3, 1.15, false, 47)
		_spawn_prop_at("cairn", Vector2(0.0, 1.4), 0.0, 1.15, false, 57)
		_spawn_prop_at("moss_mound", Vector2(-2.8, 2.0), 0.6, 1.15, false, 67)
		_spawn_prop_at("river_stone", Vector2(2.0, 2.1), -0.4, 1.12, false, 77)

		sand_sim.rake_concentric_ripples(Vector2(-2.6, -1.2), 1.45, 2.20, 4)
		sand_sim.rake_concentric_ripples(Vector2(0.0, 1.4), 0.68, 1.38, 4)
		_refresh_all_obstacle_masks()
		hud.show_toast("Loaded Dry Mountain & Pine Monastery")

	elif preset_name == "bamboo_waterfall":
		sand_sim.apply_palette(1)
		tools_3d.set_sand_grain_color(sand_sim.get_palette_sand_color())
		hud.set_sand_palette_label("Kyoto Warm Gold")
		env_rig.apply_preset(1)
		hud.set_time_preset(1)

		# Carve a natural sunken sand lagoon & winding river channel fed directly by the live waterfall physics!
		for c_i in range(22):
			var u: float = float(c_i) / 21.0
			var cz: float = lerpf(-1.6, 2.6, u)
			var cx: float = sin(u * PI * 1.15) * 0.52
			sand_sim.apply_shovel_dig(Vector3(cx, 0.0, cz), Vector2(0.0, 1.0), 0.78, 0.34)
		sand_sim.apply_shovel_dig(Vector3(0.0, 0.0, -1.35), Vector2(0.0, 1.0), 1.05, 0.28)
		sand_sim.apply_shovel_dig(Vector3(0.18, 0.0, 2.35), Vector2(0.0, 1.0), 1.12, 0.26)
		# Fill the carved sand lagoon & stream with live simulated water!
		for w_i in range(14):
			var uw: float = float(w_i) / 13.0
			var wz: float = lerpf(-1.45, 2.45, uw)
			var wx: float = sin(uw * PI * 1.15) * 0.52
			water_sim.pour_water(Vector3(wx, 0.0, wz), 1.65, 0.65)

		_spawn_prop_at("stone_waterfall", Vector2(0.0, -2.4), 0.0, 1.25, false, 13)
		_spawn_prop_at("arch_bridge", Vector2(0.28, 0.45), 0.08, 1.18, false, 43)
		_spawn_prop_at("bamboo_grove", Vector2(-3.2, -2.0), 0.3, 1.25, false, 53)
		_spawn_prop_at("bamboo_grove", Vector2(3.1, -2.0), -0.5, 1.22, false, 63)
		_spawn_prop_at("bamboo_fountain", Vector2(-2.4, 0.8), 0.4, 1.18, false, 73)
		_spawn_prop_at("fern_cluster", Vector2(-1.7, -1.7), 0.2, 1.15, false, 83)
		_spawn_prop_at("fern_cluster", Vector2(1.8, -1.6), 1.2, 1.15, false, 93)
		_spawn_prop_at("moss_carpet", Vector2(2.7, 1.4), 0.3, 1.20, false, 103)
		_spawn_prop_at("moss_carpet", Vector2(-2.9, 1.8), -0.5, 1.18, false, 113)
		_spawn_prop_at("lantern", Vector2(2.3, -0.4), -0.3, 1.05, false, 123)

		# Diagonal zen wave sweeps flanking the live water lagoon
		for row_i in range(-3, 4):
			var z0: float = float(row_i) * 0.95
			sand_sim.apply_rake_stroke(Vector3(-4.5, 0.0, z0 - 0.4), Vector3(-1.5, 0.0, z0 + 0.4), 5, 0.72, 0.068)
			sand_sim.apply_rake_stroke(Vector3(1.5, 0.0, z0 - 0.4), Vector3(4.5, 0.0, z0 + 0.4), 5, 0.72, 0.068)
		_refresh_all_obstacle_masks()
		water_sim.wake_all()
		hud.show_toast("Loaded Bamboo Waterfall Retreat (live flowing water lagoon!)")

	elif preset_name == "moonlit_bridge":
		sand_sim.apply_palette(2)
		tools_3d.set_sand_grain_color(sand_sim.get_palette_sand_color())
		hud.set_sand_palette_label("Volcanic Basalt")
		env_rig.apply_preset(3)
		hud.set_time_preset(3)

		_spawn_prop_at("arch_bridge", Vector2(0.0, 0.2), 0.12, 1.25, false, 19)
		_spawn_prop_at("lantern", Vector2(-2.4, -1.5), 0.4, 1.15, false, 29)
		_spawn_prop_at("lantern", Vector2(2.5, 1.4), -0.5, 1.15, false, 37)
		_spawn_prop_at("koi_basin", Vector2(2.8, -1.4), 0.0, 1.25, false, 47)
		_spawn_prop_at("maple_bonsai", Vector2(-3.3, 1.6), 1.1, 1.20, false, 59)
		_spawn_prop_at("monolith", Vector2(-2.7, -0.3), 0.2, 1.10, false, 67)
		_spawn_prop_at("moss_cluster", Vector2(2.6, 0.1), -0.7, 1.05, false, 79)

		# Rake a graceful S-curve "sand river" beneath the vermilion bridge
		var prev_r := Vector3(-0.3, 0.0, -3.5)
		for s in range(1, 36):
			var u_river: float = float(s) / 35.0
			var rz: float = lerpf(-3.5, 3.5, u_river)
			var rx: float = sin(u_river * PI * 1.5) * 1.15
			var cur_r := Vector3(rx, 0.0, rz)
			sand_sim.apply_rake_stroke(prev_r, cur_r, 5, 1.05, 0.050)
			prev_r = cur_r
		sand_sim.rake_concentric_ripples(Vector2(-2.4, -1.5), 0.72, 1.25, 3)
		sand_sim.rake_concentric_ripples(Vector2(2.5, 1.4), 0.72, 1.25, 3)
		_refresh_all_obstacle_masks()
		hud.show_toast("Loaded Moonlit Lantern Sanctuary")

	elif preset_name == "winding_path_trail":
		sand_sim.apply_palette(0)
		tools_3d.set_sand_grain_color(sand_sim.get_palette_sand_color())
		hud.set_sand_palette_label("Shirakawa Ivory")
		env_rig.apply_preset(1)
		hud.set_time_preset(1)

		var cl: PackedVector2Array = garden_outline.path_centerline
		var n_cl: int = cl.size()
		if n_cl >= 8:
			# Flowing 5-tine sand river waves sweeping cleanly along the entire winding trail!
			sand_sim.rake_along_polyline(cl, 5, 1.15, 0.068)
			var p_start: Vector2 = cl[int(n_cl * 0.10)]
			var p_q1: Vector2 = cl[int(n_cl * 0.27)]
			var p_mid: Vector2 = cl[int(n_cl * 0.50)]
			var p_q3: Vector2 = cl[int(n_cl * 0.73)]
			var p_end: Vector2 = cl[int(n_cl * 0.90)]

			_spawn_prop_at("cherry_blossom", sand_sim.project_inside_bed(p_start + Vector2(-0.2, -0.75), 0.55), 0.3, 1.12, false, 301)
			_spawn_prop_at("lantern", sand_sim.project_inside_bed(p_q1 + Vector2(0.0, 0.80), 0.45), 0.2, 1.05, false, 302)
			_spawn_prop_at("moss_stepping_stones", sand_sim.project_inside_bed(p_mid, 0.40), 0.38, 1.15, false, 303)
			_spawn_prop_at("river_stone", sand_sim.project_inside_bed(p_q1 + Vector2(0.55, -0.65), 0.45), 0.6, 1.05, false, 304)
			_spawn_prop_at("bamboo_fountain", sand_sim.project_inside_bed(p_q3 + Vector2(0.0, -0.82), 0.48), -0.4, 1.10, false, 305)
			_spawn_prop_at("moss_mound", sand_sim.project_inside_bed(p_q3 + Vector2(-0.55, 0.72), 0.45), -0.3, 1.05, false, 306)
			_spawn_prop_at("maple_bonsai", sand_sim.project_inside_bed(p_end + Vector2(0.25, 0.68), 0.52), -0.5, 1.12, false, 307)
			_spawn_prop_at("lantern", sand_sim.project_inside_bed(p_end + Vector2(-0.35, -0.72), 0.45), -0.2, 1.02, false, 308)
		_refresh_all_obstacle_masks()
		hud.show_toast("Loaded Kairo Winding Path Sanctuary (Press [8] to bend & resize!)")

	elif preset_name == "octagon_pavilion":
		sand_sim.apply_palette(1)
		tools_3d.set_sand_grain_color(sand_sim.get_palette_sand_color())
		hud.set_sand_palette_label("Kyoto Warm Gold")
		env_rig.apply_preset(2)
		hud.set_time_preset(2)

		_spawn_prop_at("koi_pond", Vector2(0.0, 0.0), 0.0, 1.22, false, 401)
		_spawn_prop_at("fire_brazier", Vector2(-3.1, -3.1), 0.4, 1.10, false, 402)
		_spawn_prop_at("fire_brazier", Vector2(3.1, -3.1), -0.4, 1.10, false, 403)
		_spawn_prop_at("lantern", Vector2(-3.1, 3.1), 0.5, 1.10, false, 404)
		_spawn_prop_at("lantern", Vector2(3.1, 3.1), -0.5, 1.10, false, 405)
		_spawn_prop_at("maple_bonsai", Vector2(-4.1, 0.0), 0.3, 1.20, false, 406)
		_spawn_prop_at("cherry_blossom", Vector2(4.1, 0.0), -0.6, 1.18, false, 407)
		_spawn_prop_at("stone_waterfall", Vector2(0.0, -4.1), 0.0, 1.15, false, 408)
		_spawn_prop_at("moss_carpet", Vector2(0.0, 3.9), 0.0, 1.20, false, 409)

		sand_sim.rake_concentric_ripples(Vector2(0.0, 0.0), 1.65, 3.45, 6)
		_refresh_all_obstacle_masks()
		hud.show_toast("Loaded Hakkaku Octagon Pavilion (Press [8] to reshape!)")

	elif preset_name == "triangle_peak":
		sand_sim.apply_palette(0)
		tools_3d.set_sand_grain_color(sand_sim.get_palette_sand_color())
		hud.set_sand_palette_label("Shirakawa Ivory")
		env_rig.apply_preset(0)
		hud.set_time_preset(0)

		for _tp in range(7):
			sand_sim.apply_shovel_pour(Vector3(0.0, 0.0, -1.85), 3.2, 1.42)

		_spawn_prop_at("monolith", Vector2(0.0, -3.15), 0.0, 1.15, false, 501)
		_spawn_prop_at("black_pine", Vector2(-2.7, 2.2), 0.4, 1.18, false, 502)
		_spawn_prop_at("black_pine", Vector2(2.7, 2.2), -0.9, 1.15, false, 503)
		_spawn_prop_at("moss_cluster", Vector2(-1.45, 0.85), 0.3, 1.12, false, 504)
		_spawn_prop_at("river_stone", Vector2(1.55, 0.95), -0.4, 1.12, false, 505)
		_spawn_prop_at("cairn", Vector2(0.0, 2.45), 0.0, 1.10, false, 506)
		_spawn_prop_at("lantern", Vector2(-3.8, 2.9), 0.3, 1.05, false, 507)
		_spawn_prop_at("lantern", Vector2(3.8, 2.9), -0.3, 1.05, false, 508)

		sand_sim.rake_classic_parallel_lines(5)
		sand_sim.rake_concentric_ripples(Vector2(0.0, -1.85), 1.48, 2.35, 4)
		_refresh_all_obstacle_masks()
		hud.show_toast("Loaded Sacred Triangle Mountain (Press [8] to reshape!)")

	else:
		sand_sim.apply_palette(0)
		tools_3d.set_sand_grain_color(sand_sim.get_palette_sand_color())
		hud.set_sand_palette_label("Shirakawa Ivory")
		env_rig.apply_preset(1)
		hud.set_time_preset(1)
		hud.show_toast("Pristine Blank Sand Bed ready")


# =============================================================================
# FULL GARDEN SAVE / LOAD (HEIGHTFIELD + PROPS + ATMOSPHERE)
# =============================================================================
func _save_garden_to_disk() -> void:
	var prop_list: Array = []
	for p in _placed_props:
		if is_instance_valid(p):
			prop_list.append({
				"id": p.prop_id,
				"x": p.position.x,
				"z": p.position.z,
				"rot_y": p.base_rot_y,
				"scale": p.scale_factor,
				"seed": p.prop_seed,
				"growth_age": p.growth_age,
				"trim_states": p.export_trim_states(),
				"is_lit": p.is_lit,
			})
	var payload := {
		"outline": garden_outline.to_dict(),
		"camera": cam_rig.export_view(),
		"sand_b64": sand_sim.export_height_base64(),
		"water_b64": water_sim.export_water_base64(),
		"sand_palette": sand_sim.current_palette_idx,
		"time_preset": env_rig.current_preset_idx,
		"props": prop_list,
	}
	var f: FileAccess = FileAccess.open(GameSettings.GARDEN_SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload))
		f.close()
		SfxPlayer.play("save")
		hud.show_toast("Saved Zen Garden (%d pieces + sculpted sand)" % prop_list.size())


func _load_garden_from_disk() -> void:
	if not FileAccess.file_exists(GameSettings.GARDEN_SAVE_PATH):
		hud.show_toast("No saved garden found yet — click Save first!")
		return
	var f: FileAccess = FileAccess.open(GameSettings.GARDEN_SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed as Dictionary
	_clear_all_props()

	if d.has("outline") and d["outline"] is Dictionary:
		garden_outline.from_dict(d["outline"] as Dictionary)
	else:
		garden_outline.size_scale = 1.0
		garden_outline.aspect = 1.0
		garden_outline.rotation_rad = 0.0
		garden_outline.set_shape("rectangle")
	var has_saved_cam: bool = d.has("camera") and d["camera"] is Dictionary
	_apply_outline_change(false, true, not has_saved_cam)
	if has_saved_cam:
		cam_rig.import_view(d["camera"] as Dictionary)

	var pal_idx: int = int(d.get("sand_palette", 0))
	sand_sim.apply_palette(pal_idx)
	tools_3d.set_sand_grain_color(sand_sim.get_palette_sand_color())
	hud.set_sand_palette_label(String(SandSimulation.SAND_PALETTES[sand_sim.current_palette_idx]["label"]))

	var t_idx: int = int(d.get("time_preset", 0))
	env_rig.apply_preset(t_idx)
	hud.set_time_preset(t_idx)

	sand_sim.import_height_base64(String(d.get("sand_b64", "")))
	water_sim.import_water_base64(String(d.get("water_b64", "")))
	for item in d.get("props", []):
		if item is Dictionary:
			var pd: Dictionary = item as Dictionary
			var pid: String = String(pd.get("id", "monolith"))
			var px: float = float(pd.get("x", 0.0))
			var pz: float = float(pd.get("z", 0.0))
			var pyaw: float = float(pd.get("rot_y", 0.0))
			var psc: float = float(pd.get("scale", 1.0))
			var pseed: int = int(pd.get("seed", 0))
			if pseed <= 0:
				# Deterministic fallback for older saves without a stored seed so stones stay consistent across reloads
				pseed = (absi(hash("%s_%.3f_%.3f_%.3f" % [pid, px, pz, pyaw])) % 800000) + 1
			var loaded_p: ZenPropInstance = _spawn_prop_at(pid, Vector2(px, pz), pyaw, psc, false, pseed, false)
			if loaded_p.is_trimmable() and pd.has("growth_age"):
				loaded_p.set_growth_age(float(pd["growth_age"]))
				if pd.has("trim_states") and pd["trim_states"] is Array:
					loaded_p.import_trim_states(pd["trim_states"] as Array)
			if loaded_p.is_fire_feature and pd.has("is_lit"):
				loaded_p.is_lit = bool(pd["is_lit"])
	_refresh_all_obstacle_masks()
	SfxPlayer.play("singing_bowl", 0.0, 0.70)
	hud.show_toast("Loaded your saved Zen Garden")
