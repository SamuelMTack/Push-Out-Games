class_name GalleryOverlay
extends Control
## Reusable 10-Image Collector's Gallery + Full-Screen Lightbox Viewer.
## Can be embedded in the Main Menu OR opened live over Gameplay while your ship keeps fighting!

signal closed()

enum FilterMode { ALL, UNLOCKED, LOCKED }

var _filter: int = FilterMode.ALL
var _cards: Array[Dictionary] = []

var _header_count_lbl: Label
var _header_pts_lbl: Label
var _header_bar: ProgressBar
var _btn_filter_all: Button
var _btn_filter_unlocked: Button
var _btn_filter_locked: Button
var _btn_crop_toggle: Button
var _grid: GridContainer
var _empty_lbl: Label

# Full-Screen Lightbox state
var _lightbox: ColorRect
var _lb_index: int = -1
var _lb_zoom: float = 1.0
var _lb_pan: Vector2 = Vector2.ZERO
var _lb_dragging: bool = false
var _lb_drag_start: Vector2 = Vector2.ZERO
var _lb_pan_start: Vector2 = Vector2.ZERO
var _lb_viewport: Control
var _lb_tex_rect: TextureRect
var _lb_title_lbl: Label
var _lb_meta_lbl: Label
var _lb_caption_lbl: Label
var _lb_unlock_badge_lbl: Label
var _lb_counter_lbl: Label
var _lb_btn_prev: Button
var _lb_btn_next: Button
var _lb_btn_fit: Button
var _lb_btn_zoom_1: Button
var _lb_btn_zoom_15: Button
var _lb_btn_zoom_2: Button

var _show_close_button: bool = true
var _embedded_transparent_bg: bool = false


func setup(show_close: bool = true, embedded: bool = false) -> void:
	_show_close_button = show_close
	_embedded_transparent_bg = embedded


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	_build_lightbox()
	refresh_all()

	GameState.points_changed.connect(_on_points_changed)
	GameState.gallery_unlocked.connect(_on_gallery_changed)
	GameState.gallery_viewed.connect(_on_gallery_changed)
	GameState.settings_changed.connect(_on_settings_changed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _grid != null:
		_update_grid_columns()
		if _lightbox != null and _lightbox.visible:
			_apply_lightbox_transform()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		if _lightbox != null and _lightbox.visible:
			match k.keycode:
				KEY_ESCAPE:
					close_lightbox()
					get_viewport().set_input_as_handled()
				KEY_LEFT, KEY_A:
					_step_lightbox(-1)
					get_viewport().set_input_as_handled()
				KEY_RIGHT, KEY_D:
					_step_lightbox(1)
					get_viewport().set_input_as_handled()
				KEY_F:
					_toggle_crop_mode()
					get_viewport().set_input_as_handled()
			return
		if _show_close_button and k.keycode in [KEY_ESCAPE, KEY_G]:
			close_gallery()
			get_viewport().set_input_as_handled()


func open_gallery(focus_image_index: int = -1) -> void:
	visible = true
	refresh_all()
	if focus_image_index >= 0 and GameState.is_gallery_unlocked(focus_image_index):
		open_lightbox(focus_image_index)


func close_gallery() -> void:
	close_lightbox()
	visible = false
	closed.emit()


func is_lightbox_open() -> bool:
	return _lightbox != null and _lightbox.visible


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.04, 0.09, 0.78 if _embedded_transparent_bg else 0.88)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var outer := MarginContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	var pad: int = 20 if not _embedded_transparent_bg else 18
	outer.add_theme_constant_override("margin_left", pad)
	outer.add_theme_constant_override("margin_right", pad)
	outer.add_theme_constant_override("margin_top", pad)
	outer.add_theme_constant_override("margin_bottom", pad)
	add_child(outer)

	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color(0.06, 0.09, 0.18, 0.96), UiThemeFactory.BORDER_STRONG, 16, 1, 24, 22, 18)
	)
	outer.add_child(frame)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 12)
	frame.add_child(vbox)

	# Header Row
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	vbox.add_child(header)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	header.add_child(title_box)

	var heading := Label.new()
	heading.text = "STARLIGHT GALLERY  •  10 COLLECTOR IMAGES"
	heading.add_theme_font_size_override("font_size", 21)
	heading.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	title_box.add_child(heading)

	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 14)
	title_box.add_child(sub_row)

	_header_count_lbl = Label.new()
	_header_count_lbl.add_theme_font_size_override("font_size", 13)
	_header_count_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	sub_row.add_child(_header_count_lbl)

	_header_pts_lbl = Label.new()
	_header_pts_lbl.add_theme_font_size_override("font_size", 13)
	_header_pts_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	sub_row.add_child(_header_pts_lbl)

	var hint_lbl := Label.new()
	hint_lbl.text = "(Spending points on upgrades never lowers Total Points!)"
	hint_lbl.add_theme_font_size_override("font_size", 12)
	hint_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	sub_row.add_child(hint_lbl)

	if _show_close_button:
		var close_btn := Button.new()
		close_btn.text = "BACK TO BATTLE [Esc]"
		UiThemeFactory.style_primary_button(close_btn, 10, 16, 8, 13, UiThemeFactory.ACCENT_CYAN, true)
		close_btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			close_gallery()
		)
		header.add_child(close_btn)

	# Progress Bar across all 10 images
	_header_bar = ProgressBar.new()
	_header_bar.custom_minimum_size = Vector2(0.0, 9.0)
	_header_bar.min_value = 0.0
	_header_bar.max_value = float(GameState.get_gallery_count())
	UiThemeFactory.style_progress_bar(_header_bar, UiThemeFactory.ACCENT_GOLD, Color("#080D1B"), 999, UiThemeFactory.BORDER_SUBTLE)
	vbox.add_child(_header_bar)

	# Filter & Fit/Fill toolbar
	var bar_row := HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", 8)
	vbox.add_child(bar_row)

	_btn_filter_all = Button.new()
	_btn_filter_all.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_filter = FilterMode.ALL
		_refresh_filter_styles()
		_refresh_card_visibility()
	)
	bar_row.add_child(_btn_filter_all)

	_btn_filter_unlocked = Button.new()
	_btn_filter_unlocked.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_filter = FilterMode.UNLOCKED
		_refresh_filter_styles()
		_refresh_card_visibility()
	)
	bar_row.add_child(_btn_filter_unlocked)

	_btn_filter_locked = Button.new()
	_btn_filter_locked.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_filter = FilterMode.LOCKED
		_refresh_filter_styles()
		_refresh_card_visibility()
	)
	bar_row.add_child(_btn_filter_locked)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_row.add_child(spacer)

	var live_note := Label.new()
	live_note.text = "Click any unlocked print to open Lightbox"
	live_note.add_theme_font_size_override("font_size", 12)
	live_note.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	bar_row.add_child(live_note)

	_btn_crop_toggle = Button.new()
	_btn_crop_toggle.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_toggle_crop_mode()
	)
	bar_row.add_child(_btn_crop_toggle)

	# Scrollable 10-Card Grid
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var grid_wrap := VBoxContainer.new()
	grid_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid_wrap)

	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	grid_wrap.add_child(_grid)

	_empty_lbl = Label.new()
	_empty_lbl.text = "No images match this filter yet — keep blasting aliens to earn Total Points!"
	_empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_empty_lbl.custom_minimum_size = Vector2(0.0, 140.0)
	_empty_lbl.add_theme_font_size_override("font_size", 15)
	_empty_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	_empty_lbl.visible = false
	grid_wrap.add_child(_empty_lbl)

	_build_cards()
	_update_grid_columns()


func _build_cards() -> void:
	for child in _grid.get_children():
		child.queue_free()
	_cards.clear()

	var count: int = GameState.get_gallery_count()
	for i in range(count):
		var data: GalleryImageData = GameState.get_gallery_data(i)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(195.0, 224.0)
		_grid.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 8)
		card.add_child(cv)

		# Artwork Frame (3:2 preview)
		var art_frame := PanelContainer.new()
		art_frame.custom_minimum_size = Vector2(0.0, 134.0)
		art_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		art_frame.clip_contents = true
		art_frame.add_theme_stylebox_override(
			"panel",
			UiThemeFactory.make_panel(Color("#070B17"), UiThemeFactory.BORDER_SUBTLE, 9, 1, 0, 0, 0)
		)
		cv.add_child(art_frame)

		var art_stack := Control.new()
		art_stack.set_anchors_preset(Control.PRESET_FULL_RECT)
		art_stack.clip_contents = true
		art_frame.add_child(art_stack)

		var tex_rect := TextureRect.new()
		tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.texture = GameState.get_gallery_texture(i)
		art_stack.add_child(tex_rect)

		# Mystery locked vault overlay (keeps art genuinely exciting to unlock!)
		var lock_overlay := ColorRect.new()
		lock_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		lock_overlay.color = Color(0.03, 0.05, 0.12, 0.94)
		art_stack.add_child(lock_overlay)

		var lock_center := CenterContainer.new()
		lock_center.set_anchors_preset(Control.PRESET_FULL_RECT)
		lock_overlay.add_child(lock_center)

		var lock_vb := VBoxContainer.new()
		lock_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		lock_vb.add_theme_constant_override("separation", 5)
		lock_center.add_child(lock_vb)

		var lock_tag := UiThemeFactory.make_badge("LOCKED #%02d" % (i + 1), Color("#1A2544"), data.accent_color, 10, 10, 3)
		lock_vb.add_child(lock_tag)

		var lock_req_lbl := Label.new()
		lock_req_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lock_req_lbl.add_theme_font_size_override("font_size", 14)
		lock_req_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
		lock_vb.add_child(lock_req_lbl)

		var lock_sub_lbl := Label.new()
		lock_sub_lbl.text = "Total Points"
		lock_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lock_sub_lbl.add_theme_font_size_override("font_size", 10)
		lock_sub_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
		lock_vb.add_child(lock_sub_lbl)

		# Top-left index badge
		var top_bar := HBoxContainer.new()
		top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
		top_bar.offset_left = 6.0
		top_bar.offset_right = -6.0
		top_bar.offset_top = 6.0
		top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art_stack.add_child(top_bar)

		var num_badge := UiThemeFactory.make_badge("#%02d  •  %s" % [i + 1, data.rarity_tag], Color(0.05, 0.08, 0.17, 0.86), data.accent_color, 9, 7, 2)
		num_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_bar.add_child(num_badge)

		var tb_sp := Control.new()
		tb_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_bar.add_child(tb_sp)

		var new_badge := UiThemeFactory.make_badge("NEW", UiThemeFactory.ACCENT_GOLD, UiThemeFactory.TEXT_DARK, 9, 7, 2)
		new_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		new_badge.visible = false
		top_bar.add_child(new_badge)

		# Invisible click button over image when unlocked
		var click_btn := Button.new()
		click_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
		click_btn.flat = true
		click_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var idx_copy: int = i
		click_btn.pressed.connect(func() -> void:
			if GameState.is_gallery_unlocked(idx_copy):
				SfxPlayer.play_ui_click()
				open_lightbox(idx_copy)
			else:
				SfxPlayer.play_cant_afford()
		)
		art_stack.add_child(click_btn)

		# Metadata row below art
		var title_lbl := Label.new()
		title_lbl.add_theme_font_size_override("font_size", 14)
		title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cv.add_child(title_lbl)

		var sub_lbl := Label.new()
		sub_lbl.add_theme_font_size_override("font_size", 11)
		sub_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
		sub_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cv.add_child(sub_lbl)

		var prog_bar := ProgressBar.new()
		prog_bar.custom_minimum_size = Vector2(0.0, 6.0)
		prog_bar.min_value = 0.0
		prog_bar.max_value = 1.0
		UiThemeFactory.style_progress_bar(prog_bar, data.accent_color, Color("#080D1B"), 999, UiThemeFactory.BORDER_SUBTLE)
		cv.add_child(prog_bar)

		var foot_row := HBoxContainer.new()
		cv.add_child(foot_row)

		var status_lbl := Label.new()
		status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		status_lbl.add_theme_font_size_override("font_size", 10)
		foot_row.add_child(status_lbl)

		var view_btn := Button.new()
		view_btn.text = "VIEW"
		UiThemeFactory.style_secondary_button(view_btn, 7, 10, 2, 10, data.accent_color, Color("#15203E"))
		view_btn.pressed.connect(func() -> void:
			if GameState.is_gallery_unlocked(idx_copy):
				SfxPlayer.play_ui_click()
				open_lightbox(idx_copy)
		)
		foot_row.add_child(view_btn)

		_cards.append({
			"index": i,
			"card": card,
			"art_frame": art_frame,
			"tex_rect": tex_rect,
			"lock_overlay": lock_overlay,
			"lock_req_lbl": lock_req_lbl,
			"new_badge": new_badge,
			"title_lbl": title_lbl,
			"sub_lbl": sub_lbl,
			"prog_bar": prog_bar,
			"status_lbl": status_lbl,
			"view_btn": view_btn,
			"click_btn": click_btn,
			"accent": data.accent_color,
		})


func _update_grid_columns() -> void:
	if _grid == null:
		return
	var w: float = size.x
	if w < 640.0:
		_grid.columns = 2
	elif w < 940.0:
		_grid.columns = 3
	elif w < 1180.0:
		_grid.columns = 4
	else:
		_grid.columns = 5


func refresh_all() -> void:
	if _cards.is_empty():
		return
	var total: int = GameState.get_gallery_count()
	var unlocked: int = GameState.get_unlocked_gallery_count()
	_header_count_lbl.text = "%d / %d Unlocked" % [unlocked, total]
	_header_pts_lbl.text = "Total Points: %s" % NumberFormatter.exact(GameState.lifetime_points)
	_header_bar.max_value = float(total)
	_header_bar.value = float(unlocked)

	_btn_crop_toggle.text = "Fill Frame [F]" if GameState.crop_to_fill_gallery else "Fit Image [F]"
	UiThemeFactory.style_pill_toggle(_btn_crop_toggle, GameState.crop_to_fill_gallery, UiThemeFactory.ACCENT_VIOLET, 12, 13, 5)
	_refresh_filter_styles()

	var stretch: int = TextureRect.STRETCH_KEEP_ASPECT_COVERED if GameState.crop_to_fill_gallery else TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	for c in _cards:
		var idx: int = int(c["index"])
		var data: GalleryImageData = GameState.get_gallery_data(idx)
		var req: float = GameState.get_gallery_unlock_points(idx)
		var is_open: bool = GameState.is_gallery_unlocked(idx)
		var is_new: bool = GameState.is_gallery_unseen(idx)
		var ratio: float = GameState.get_gallery_progress_ratio(idx)
		var accent: Color = c["accent"]

		var card: PanelContainer = c["card"]
		var tex_rect: TextureRect = c["tex_rect"]
		var lock_overlay: ColorRect = c["lock_overlay"]
		var lock_req_lbl: Label = c["lock_req_lbl"]
		var new_badge: Control = c["new_badge"]
		var title_lbl: Label = c["title_lbl"]
		var sub_lbl: Label = c["sub_lbl"]
		var prog_bar: ProgressBar = c["prog_bar"]
		var status_lbl: Label = c["status_lbl"]
		var view_btn: Button = c["view_btn"]
		var click_btn: Button = c["click_btn"]

		tex_rect.stretch_mode = stretch
		lock_overlay.visible = not is_open
		new_badge.visible = is_new
		prog_bar.value = ratio
		view_btn.visible = is_open
		click_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if is_open else Control.CURSOR_ARROW

		if is_open:
			var border_c: Color = UiThemeFactory.ACCENT_GOLD if is_new else accent.lerp(UiThemeFactory.BORDER_STRONG, 0.45)
			card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, border_c, 12, 2 if is_new else 1, 8, 10, 10))
			title_lbl.text = data.image_title
			title_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
			sub_lbl.text = data.sector_subtitle
			status_lbl.text = "Unlocked at %s pts" % NumberFormatter.compact(req)
			status_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_EMERALD)
		else:
			card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#0E1529"), UiThemeFactory.BORDER_SUBTLE, 12, 1, 4, 10, 10))
			lock_req_lbl.text = "%s PTS" % NumberFormatter.compact(req)
			title_lbl.text = "Classified Print #%02d" % (idx + 1)
			title_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
			sub_lbl.text = data.sector_subtitle
			var pct: int = int(floor(ratio * 100.0))
			status_lbl.text = "%s / %s (%d%%)" % [NumberFormatter.compact(GameState.lifetime_points), NumberFormatter.compact(req), pct]
			status_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)

	_refresh_card_visibility()


func _refresh_filter_styles() -> void:
	var total: int = GameState.get_gallery_count()
	var unlocked: int = GameState.get_unlocked_gallery_count()
	var locked: int = total - unlocked
	_btn_filter_all.text = "All (%d)" % total
	_btn_filter_unlocked.text = "Unlocked (%d)" % unlocked
	_btn_filter_locked.text = "Locked (%d)" % locked
	UiThemeFactory.style_pill_toggle(_btn_filter_all, _filter == FilterMode.ALL, UiThemeFactory.ACCENT_CYAN, 12, 13, 5)
	UiThemeFactory.style_pill_toggle(_btn_filter_unlocked, _filter == FilterMode.UNLOCKED, UiThemeFactory.ACCENT_EMERALD, 12, 13, 5)
	UiThemeFactory.style_pill_toggle(_btn_filter_locked, _filter == FilterMode.LOCKED, UiThemeFactory.ACCENT_GOLD, 12, 13, 5)


func _refresh_card_visibility() -> void:
	var shown: int = 0
	for c in _cards:
		var is_open: bool = GameState.is_gallery_unlocked(int(c["index"]))
		var keep: bool = true
		if _filter == FilterMode.UNLOCKED:
			keep = is_open
		elif _filter == FilterMode.LOCKED:
			keep = not is_open
		c["card"].visible = keep
		if keep:
			shown += 1
	_empty_lbl.visible = (shown == 0)


func _toggle_crop_mode() -> void:
	GameState.toggle_setting(&"crop_gallery")
	if _lightbox != null and _lightbox.visible:
		_update_lightbox_image()


func _on_points_changed(_cur: float, _tot: float) -> void:
	if not visible:
		return
	_header_pts_lbl.text = "Total Points: %s" % NumberFormatter.exact(GameState.lifetime_points)
	for c in _cards:
		var idx: int = int(c["index"])
		if not GameState.is_gallery_unlocked(idx):
			var req: float = GameState.get_gallery_unlock_points(idx)
			var ratio: float = GameState.get_gallery_progress_ratio(idx)
			c["prog_bar"].value = ratio
			c["status_lbl"].text = "%s / %s (%d%%)" % [
				NumberFormatter.compact(GameState.lifetime_points),
				NumberFormatter.compact(req),
				int(floor(ratio * 100.0)),
			]


func _on_gallery_changed(_idx: int) -> void:
	if visible:
		refresh_all()


func _on_settings_changed() -> void:
	if visible:
		refresh_all()


# ===========================================================================
# Full-Screen Lightbox Viewer (Zoom, Drag-to-Pan, Fit/Fill, Prev/Next)
# ===========================================================================

func _build_lightbox() -> void:
	_lightbox = ColorRect.new()
	_lightbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lightbox.color = Color(0.015, 0.025, 0.06, 0.96)
	_lightbox.visible = false
	_lightbox.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_lightbox)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	_lightbox.add_child(margin)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 12)
	margin.add_child(root_vb)

	# Lightbox top bar
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	root_vb.add_child(top)

	_lb_counter_lbl = Label.new()
	_lb_counter_lbl.add_theme_font_size_override("font_size", 13)
	_lb_counter_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	top.add_child(_lb_counter_lbl)

	var unlock_pill := PanelContainer.new()
	unlock_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#132A24"), UiThemeFactory.ACCENT_EMERALD, 999, 1, 0, 10, 3))
	_lb_unlock_badge_lbl = Label.new()
	_lb_unlock_badge_lbl.add_theme_font_size_override("font_size", 11)
	_lb_unlock_badge_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_EMERALD)
	unlock_pill.add_child(_lb_unlock_badge_lbl)
	top.add_child(unlock_pill)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)

	_lb_btn_zoom_1 = Button.new()
	_lb_btn_zoom_1.text = "1.0x"
	_lb_btn_zoom_1.pressed.connect(func() -> void: _set_lightbox_zoom(1.0))
	top.add_child(_lb_btn_zoom_1)

	_lb_btn_zoom_15 = Button.new()
	_lb_btn_zoom_15.text = "1.5x"
	_lb_btn_zoom_15.pressed.connect(func() -> void: _set_lightbox_zoom(1.5))
	top.add_child(_lb_btn_zoom_15)

	_lb_btn_zoom_2 = Button.new()
	_lb_btn_zoom_2.text = "2.0x"
	_lb_btn_zoom_2.pressed.connect(func() -> void: _set_lightbox_zoom(2.0))
	top.add_child(_lb_btn_zoom_2)

	_lb_btn_fit = Button.new()
	_lb_btn_fit.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_toggle_crop_mode()
	)
	top.add_child(_lb_btn_fit)

	var lb_close := Button.new()
	lb_close.text = "CLOSE [Esc]"
	UiThemeFactory.style_secondary_button(lb_close, 9, 14, 6, 12, UiThemeFactory.ACCENT_CORAL, Color("#2A1624"))
	lb_close.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_lightbox()
	)
	top.add_child(lb_close)

	# Image Stage with Prev / Next buttons
	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 12)
	root_vb.add_child(mid)

	_lb_btn_prev = Button.new()
	_lb_btn_prev.text = "<"
	_lb_btn_prev.custom_minimum_size = Vector2(46.0, 92.0)
	_lb_btn_prev.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiThemeFactory.style_secondary_button(_lb_btn_prev, 12, 10, 10, 22, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_PANEL)
	_lb_btn_prev.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_step_lightbox(-1)
	)
	mid.add_child(_lb_btn_prev)

	var stage_panel := PanelContainer.new()
	stage_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_panel.clip_contents = true
	stage_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#050811"), UiThemeFactory.BORDER_STRONG, 14, 1, 20, 4, 4))
	mid.add_child(stage_panel)

	_lb_viewport = Control.new()
	_lb_viewport.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lb_viewport.clip_contents = true
	_lb_viewport.gui_input.connect(_on_lightbox_viewport_input)
	_lb_viewport.resized.connect(_apply_lightbox_transform)
	stage_panel.add_child(_lb_viewport)

	_lb_tex_rect = TextureRect.new()
	_lb_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lb_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_lb_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lb_viewport.add_child(_lb_tex_rect)

	_lb_btn_next = Button.new()
	_lb_btn_next.text = ">"
	_lb_btn_next.custom_minimum_size = Vector2(46.0, 92.0)
	_lb_btn_next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiThemeFactory.style_secondary_button(_lb_btn_next, 12, 10, 10, 22, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_PANEL)
	_lb_btn_next.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_step_lightbox(1)
	)
	mid.add_child(_lb_btn_next)

	# Caption footer card
	var footer := PanelContainer.new()
	footer.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_SUBTLE, 12, 1, 8, 18, 12))
	root_vb.add_child(footer)

	var fvb := VBoxContainer.new()
	fvb.add_theme_constant_override("separation", 3)
	footer.add_child(fvb)

	var ftop := HBoxContainer.new()
	ftop.add_theme_constant_override("separation", 12)
	fvb.add_child(ftop)

	_lb_title_lbl = Label.new()
	_lb_title_lbl.add_theme_font_size_override("font_size", 18)
	_lb_title_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	ftop.add_child(_lb_title_lbl)

	_lb_meta_lbl = Label.new()
	_lb_meta_lbl.add_theme_font_size_override("font_size", 13)
	_lb_meta_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	_lb_meta_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ftop.add_child(_lb_meta_lbl)

	var nav_hint := Label.new()
	nav_hint.text = "Scroll to zoom  •  Drag to pan  •  Left/Right arrows to browse"
	nav_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	nav_hint.add_theme_font_size_override("font_size", 11)
	nav_hint.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	ftop.add_child(nav_hint)

	_lb_caption_lbl = Label.new()
	_lb_caption_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lb_caption_lbl.add_theme_font_size_override("font_size", 13)
	_lb_caption_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	fvb.add_child(_lb_caption_lbl)


func open_lightbox(image_index: int) -> void:
	if not GameState.is_gallery_unlocked(image_index):
		return
	_lb_index = image_index
	_lb_zoom = 1.0
	_lb_pan = Vector2.ZERO
	_lb_dragging = false
	GameState.mark_gallery_viewed(image_index)
	_lightbox.visible = true
	_update_lightbox_image()
	call_deferred("_apply_lightbox_transform")


func close_lightbox() -> void:
	if _lightbox != null:
		_lightbox.visible = false
	_lb_dragging = false


func _get_unlocked_indices() -> Array[int]:
	var out: Array[int] = []
	for i in range(GameState.get_gallery_count()):
		if GameState.is_gallery_unlocked(i):
			out.append(i)
	return out


func _step_lightbox(dir: int) -> void:
	var unlocked: Array[int] = _get_unlocked_indices()
	if unlocked.size() <= 1:
		return
	var pos: int = unlocked.find(_lb_index)
	if pos == -1:
		pos = 0
	var next_pos: int = posmod(pos + dir, unlocked.size())
	open_lightbox(unlocked[next_pos])


func _set_lightbox_zoom(z: float) -> void:
	_lb_zoom = clampf(z, 1.0, 2.5)
	if _lb_zoom <= 1.01:
		_lb_pan = Vector2.ZERO
	_refresh_zoom_buttons()
	_apply_lightbox_transform()


func _refresh_zoom_buttons() -> void:
	UiThemeFactory.style_pill_toggle(_lb_btn_zoom_1, is_equal_approx(_lb_zoom, 1.0), UiThemeFactory.ACCENT_CYAN, 11, 10, 4)
	UiThemeFactory.style_pill_toggle(_lb_btn_zoom_15, is_equal_approx(_lb_zoom, 1.5), UiThemeFactory.ACCENT_CYAN, 11, 10, 4)
	UiThemeFactory.style_pill_toggle(_lb_btn_zoom_2, is_equal_approx(_lb_zoom, 2.0), UiThemeFactory.ACCENT_CYAN, 11, 10, 4)


func _update_lightbox_image() -> void:
	if _lb_index < 0:
		return
	var data: GalleryImageData = GameState.get_gallery_data(_lb_index)
	var req: float = GameState.get_gallery_unlock_points(_lb_index)
	var unlocked: Array[int] = _get_unlocked_indices()

	_lb_tex_rect.texture = GameState.get_gallery_texture(_lb_index)
	_lb_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if GameState.crop_to_fill_gallery else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_lb_counter_lbl.text = "PRINT #%02d OF %02d  (%d UNLOCKED)" % [_lb_index + 1, GameState.get_gallery_count(), unlocked.size()]
	_lb_unlock_badge_lbl.text = "Unlocked at %s Total Points" % NumberFormatter.exact(req)
	_lb_title_lbl.text = data.image_title
	_lb_meta_lbl.text = "%s  •  %s" % [data.sector_subtitle, data.rarity_tag]
	_lb_caption_lbl.text = data.caption

	var multi: bool = unlocked.size() > 1
	_lb_btn_prev.disabled = not multi
	_lb_btn_next.disabled = not multi

	_lb_btn_fit.text = "Fill Frame [F]" if GameState.crop_to_fill_gallery else "Fit Screen [F]"
	UiThemeFactory.style_pill_toggle(_lb_btn_fit, GameState.crop_to_fill_gallery, UiThemeFactory.ACCENT_VIOLET, 11, 12, 4)
	_refresh_zoom_buttons()
	_apply_lightbox_transform()


func _apply_lightbox_transform() -> void:
	if _lb_viewport == null or _lb_tex_rect == null:
		return
	var vp_size: Vector2 = _lb_viewport.size
	if vp_size.x < 10.0 or vp_size.y < 10.0:
		return
	var target_size: Vector2 = vp_size * _lb_zoom
	var max_pan: Vector2 = (target_size - vp_size) * 0.5
	_lb_pan.x = clampf(_lb_pan.x, -max_pan.x, max_pan.x)
	_lb_pan.y = clampf(_lb_pan.y, -max_pan.y, max_pan.y)
	_lb_tex_rect.size = target_size
	_lb_tex_rect.position = (vp_size - target_size) * 0.5 + _lb_pan
	_lb_viewport.mouse_default_cursor_shape = Control.CURSOR_DRAG if _lb_zoom > 1.02 else Control.CURSOR_ARROW


func _on_lightbox_viewport_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_set_lightbox_zoom(_lb_zoom + 0.25)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_set_lightbox_zoom(_lb_zoom - 0.25)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.double_click:
				_set_lightbox_zoom(1.5 if _lb_zoom < 1.25 else 1.0)
			elif mb.pressed and _lb_zoom > 1.02:
				_lb_dragging = true
				_lb_drag_start = mb.position
				_lb_pan_start = _lb_pan
			else:
				_lb_dragging = false
	elif event is InputEventMouseMotion and _lb_dragging:
		var mm := event as InputEventMouseMotion
		_lb_pan = _lb_pan_start + (mm.position - _lb_drag_start)
		_apply_lightbox_transform()
