extends Control
## Main Menu (with live interactive scratch-off Polaroid teaser), Photo Select grid,
## Unlockable Collector's Gallery with filters & Full-Screen Lightbox Viewer, and Settings modal.

@export var custom_pack: ScratchPackConfig

const LOGO_PATH := "res://assets/branding/PushOutGames Logo.png"
const FOIL_SHADER_PATH := "res://shaders/scratch_foil.gdshader"

var _current_tab: StringName = &"home" # &"home", &"photos", &"gallery"
var _gallery_filter: StringName = &"all" # &"all", &"unlocked", &"in_progress", &"locked"
var _gallery_fill_crop: bool = false

var _backdrop: _MenuBackdrop
var _top_nav: PanelContainer
var _nav_tab_buttons: Dictionary = {}
var _lbl_nav_points: Label

var _view_home: Control
var _view_photos: Control
var _view_gallery: Control

# Live teaser scratch card on home tab
var _teaser_canvas: ScratchCanvas
var _teaser_index: int = 0
var _lbl_teaser_title: Label

# Cached dynamic containers
var _photos_grid: GridContainer
var _gallery_grid: GridContainer
var _gallery_filter_buttons: Dictionary = {}
var _gallery_progress_bar: ProgressBar
var _lbl_gallery_progress: Label
var _btn_gallery_crop: Button
var _home_stats_host: VBoxContainer

# Shared Shader reference for live masked thumbnails
var _foil_shader: Shader
var _thumb_materials: Array[ShaderMaterial] = []
var _shimmer_clock: float = 0.0

# Modal / Lightbox overlay
var _overlay_bg: ColorRect
var _overlay_host: Control
var _active_overlay: StringName = &"" # &"", &"lightbox", &"settings"
var _lightbox_indices: Array[int] = []
var _lightbox_pos: int = 0
var _lightbox_fill_mode: bool = false
var _lightbox_zoom: float = 1.0
var _reset_confirm_armed: bool = false


func _ready() -> void:
	if custom_pack != null and GameState.pack != custom_pack:
		GameState.load_pack(custom_pack)

	_foil_shader = load(FOIL_SHADER_PATH) as Shader
	_gallery_fill_crop = GameState.pack.crop_to_fill_gallery if GameState.pack != null else false
	_lightbox_fill_mode = _gallery_fill_crop
	_teaser_index = GameState.get_recommended_photo_index()

	_build_ui()

	GameState.points_changed.connect(_on_points_changed_menu)
	GameState.photo_state_changed.connect(_on_photo_changed_menu)
	GameState.settings_changed.connect(_on_state_updated)

	var start_tab: StringName = GameState.pending_menu_tab
	GameState.pending_menu_tab = &"home"
	_switch_tab(start_tab if start_tab in [&"home", &"photos", &"gallery"] else &"home")


func _exit_tree() -> void:
	if GameState.points_changed.is_connected(_on_points_changed_menu):
		GameState.points_changed.disconnect(_on_points_changed_menu)
	if GameState.photo_state_changed.is_connected(_on_photo_changed_menu):
		GameState.photo_state_changed.disconnect(_on_photo_changed_menu)
	if GameState.settings_changed.is_connected(_on_state_updated):
		GameState.settings_changed.disconnect(_on_state_updated)


func _process(delta: float) -> void:
	_shimmer_clock += minf(delta, 0.05)
	if not _thumb_materials.is_empty():
		for m in _thumb_materials:
			if m != null:
				m.set_shader_parameter("shimmer_time", _shimmer_clock)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	if not ke.pressed or ke.echo:
		return

	if _active_overlay == &"lightbox":
		match ke.keycode:
			KEY_ESCAPE:
				SfxPlayer.play_ui_click()
				_close_overlay()
				get_viewport().set_input_as_handled()
			KEY_LEFT:
				_step_lightbox(-1)
				get_viewport().set_input_as_handled()
			KEY_RIGHT:
				_step_lightbox(1)
				get_viewport().set_input_as_handled()
			KEY_F:
				_lightbox_fill_mode = not _lightbox_fill_mode
				_render_lightbox()
				get_viewport().set_input_as_handled()
		return

	if _active_overlay == &"settings":
		if ke.keycode == KEY_ESCAPE:
			SfxPlayer.play_ui_click()
			_close_overlay()
			get_viewport().set_input_as_handled()
		return

	if ke.keycode == KEY_ESCAPE and _current_tab != &"home":
		SfxPlayer.play_ui_click()
		_switch_tab(&"home")
		get_viewport().set_input_as_handled()


func _build_ui() -> void:
	_backdrop = _MenuBackdrop.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)

	var root_margin := MarginContainer.new()
	root_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_margin.add_theme_constant_override("margin_left", 24)
	root_margin.add_theme_constant_override("margin_right", 24)
	root_margin.add_theme_constant_override("margin_top", 16)
	root_margin.add_theme_constant_override("margin_bottom", 16)
	add_child(root_margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_theme_constant_override("separation", 16)
	root_margin.add_child(root_vbox)

	# Persistent sleek top navigation bar
	_top_nav = _build_top_nav()
	root_vbox.add_child(_top_nav)

	# View stack host
	var content_host := Control.new()
	content_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(content_host)

	_view_home = _build_home_view()
	_view_home.set_anchors_preset(Control.PRESET_FULL_RECT)
	content_host.add_child(_view_home)

	_view_photos = _build_photos_view()
	_view_photos.set_anchors_preset(Control.PRESET_FULL_RECT)
	content_host.add_child(_view_photos)

	_view_gallery = _build_gallery_view()
	_view_gallery.set_anchors_preset(Control.PRESET_FULL_RECT)
	content_host.add_child(_view_gallery)

	# Modal / Lightbox layer
	_overlay_bg = ColorRect.new()
	_overlay_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_bg.color = Color(0.02, 0.03, 0.06, 0.88)
	_overlay_bg.visible = false
	_overlay_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay_bg.gui_input.connect(_on_overlay_bg_input)
	add_child(_overlay_bg)

	_overlay_host = CenterContainer.new()
	_overlay_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_bg.add_child(_overlay_host)


func _build_top_nav() -> PanelContainer:
	var bar := PanelContainer.new()
	bar.custom_minimum_size = Vector2(0.0, 56.0)
	bar.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.10, 0.12, 0.19, 0.92), UiThemeFactory.BORDER_SUBTLE, 15, 1, 10, 14, 7))

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(hbox)

	# Studio branding chip
	if ResourceLoader.exists(LOGO_PATH):
		var logo_wrap := PanelContainer.new()
		logo_wrap.custom_minimum_size = Vector2(36.0, 36.0)
		logo_wrap.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#FFFFFF"), UiThemeFactory.ACCENT_GOLD, 9, 1, 0, 2, 2))
		var logo := TextureRect.new()
		logo.texture = load(LOGO_PATH) as Texture2D
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo_wrap.add_child(logo)
		hbox.add_child(logo_wrap)

	var brand_col := VBoxContainer.new()
	brand_col.add_theme_constant_override("separation", -2)
	var b_title := Label.new()
	b_title.text = GameState.pack.game_title if GameState.pack != null else "Gilded Foil"
	b_title.add_theme_font_size_override("font_size", 15)
	b_title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	brand_col.add_child(b_title)
	var b_sub := Label.new()
	b_sub.text = "PUSH OUT GAMES"
	b_sub.add_theme_font_size_override("font_size", 9)
	b_sub.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	brand_col.add_child(b_sub)
	hbox.add_child(brand_col)

	var sp1 := Control.new()
	sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(sp1)

	for item in [[&"home", "Main Menu"], [&"photos", "Choose Photo"], [&"gallery", "Gallery"]]:
		var tab_id: StringName = item[0] as StringName
		var tab_label: String = String(item[1])
		var btn := Button.new()
		btn.text = tab_label
		btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_switch_tab(tab_id)
		)
		hbox.add_child(btn)
		_nav_tab_buttons[tab_id] = btn

	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(sp2)

	var pts_pill := PanelContainer.new()
	pts_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#2D2514"), UiThemeFactory.ACCENT_GOLD, 999, 1, 4, 14, 5))
	_lbl_nav_points = Label.new()
	_lbl_nav_points.text = "✦ 0 PTS"
	_lbl_nav_points.add_theme_font_size_override("font_size", 13)
	_lbl_nav_points.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	pts_pill.add_child(_lbl_nav_points)
	hbox.add_child(pts_pill)

	var btn_set := Button.new()
	btn_set.text = "⚙ Settings"
	UiThemeFactory.style_secondary_button(btn_set, 999, 13, 6, 13)
	btn_set.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_open_settings_overlay()
	)
	hbox.add_child(btn_set)

	return bar


func _build_home_view() -> Control:
	var center := CenterContainer.new()

	var hbox := HBoxContainer.new()
	hbox.custom_minimum_size = Vector2(1160.0, 560.0)
	hbox.add_theme_constant_override("separation", 42)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(hbox)

	# Left Hero Column (Title, Stats, Primary CTAs)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(510.0, 0.0)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 16)
	hbox.add_child(left)

	var tag_row := HBoxContainer.new()
	tag_row.add_child(UiThemeFactory.make_badge("✦ PHOTO SCRATCH-OFF INCREMENTAL", Color("#2D2514"), UiThemeFactory.ACCENT_GOLD, 11, 12, 4))
	left.add_child(tag_row)

	var title := Label.new()
	title.text = GameState.pack.game_title if GameState.pack != null else "Gilded Foil"
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	left.add_child(title)

	var subtitle := Label.new()
	subtitle.text = GameState.pack.game_subtitle if GameState.pack != null else "Photo Scratch-Off Incremental • 12 Collector Prints"
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(subtitle)

	var blurb := Label.new()
	blurb.text = "Slowly drag your brass coin across embossed metallic foil to uncover hidden prints. Earn Shimmer Points from every flake and Lucky Glint to upgrade scratch speed, radius, foil pressure, capacity, value, and autonomous buffer orbs."
	blurb.add_theme_font_size_override("font_size", 13)
	blurb.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(blurb)

	# Dynamic progress card + buttons rebuilt cleanly on tab refresh
	_home_stats_host = VBoxContainer.new()
	_home_stats_host.add_theme_constant_override("separation", 14)
	left.add_child(_home_stats_host)

	# Right Hero Column — Stacked Scrapbook + Live Interactive Scratch Teaser!
	var right_col := VBoxContainer.new()
	right_col.custom_minimum_size = Vector2(560.0, 0.0)
	right_col.alignment = BoxContainer.ALIGNMENT_CENTER
	right_col.add_theme_constant_override("separation", 10)
	hbox.add_child(right_col)

	var stack_wrap := Control.new()
	stack_wrap.custom_minimum_size = Vector2(552.0, 408.0)
	right_col.add_child(stack_wrap)

	# Decorative tilted back Polaroid sheets
	var back_a := PanelContainer.new()
	back_a.position = Vector2(22.0, 14.0)
	back_a.size = Vector2(506.0, 376.0)
	back_a.pivot_offset = back_a.size * 0.5
	back_a.rotation = deg_to_rad(-3.6)
	back_a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_a.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#E5DDD0"), Color("#FFFFFF"), 10, 1, 18, 0, 0))
	stack_wrap.add_child(back_a)

	var back_b := PanelContainer.new()
	back_b.position = Vector2(24.0, 16.0)
	back_b.size = Vector2(506.0, 376.0)
	back_b.pivot_offset = back_b.size * 0.5
	back_b.rotation = deg_to_rad(2.9)
	back_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_b.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#EFE8DC"), Color("#FFFFFF"), 10, 1, 18, 0, 0))
	stack_wrap.add_child(back_b)

	# Front live-scratchable Polaroid (axis-aligned for razor-exact cursor feel!)
	var front := PanelContainer.new()
	front.position = Vector2(20.0, 10.0)
	front.size = Vector2(512.0, 386.0)
	front.add_theme_stylebox_override("panel", UiThemeFactory.make_polaroid_frame(10, 28, 14, 14, 10))
	stack_wrap.add_child(front)

	var fv := VBoxContainer.new()
	fv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fv.add_theme_constant_override("separation", 8)
	front.add_child(fv)

	_teaser_canvas = ScratchCanvas.new()
	_teaser_canvas.teaser_mode = true
	_teaser_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_teaser_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fv.add_child(_teaser_canvas)

	var f_foot := HBoxContainer.new()
	f_foot.custom_minimum_size = Vector2(0.0, 24.0)
	fv.add_child(f_foot)

	_lbl_teaser_title = Label.new()
	_lbl_teaser_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_teaser_title.add_theme_font_size_override("font_size", 13)
	_lbl_teaser_title.add_theme_color_override("font_color", Color("#4B4740"))
	f_foot.add_child(_lbl_teaser_title)

	var try_lbl := Label.new()
	try_lbl.text = "✦ Drag foil to try!"
	try_lbl.add_theme_font_size_override("font_size", 12)
	try_lbl.add_theme_color_override("font_color", Color("#A06E12"))
	f_foot.add_child(try_lbl)

	# Small preview utility bar under the Polaroid stack
	var t_bar := HBoxContainer.new()
	t_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	t_bar.add_theme_constant_override("separation", 8)
	right_col.add_child(t_bar)

	var btn_recoat := Button.new()
	btn_recoat.text = "↺ Re-Coat Teaser"
	UiThemeFactory.style_secondary_button(btn_recoat, 999, 12, 5, 11)
	btn_recoat.pressed.connect(func() -> void:
		SfxPlayer.play_refoil()
		_load_teaser(_teaser_index)
	)
	t_bar.add_child(btn_recoat)

	var btn_next_t := Button.new()
	btn_next_t.text = "Swap Foil Preview ›"
	UiThemeFactory.style_secondary_button(btn_next_t, 999, 12, 5, 11)
	btn_next_t.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_teaser_index = (_teaser_index + 1) % GameState.get_photo_count()
		_load_teaser(_teaser_index)
	)
	t_bar.add_child(btn_next_t)

	return center


func _refresh_home_view() -> void:
	for c in _home_stats_host.get_children():
		c.queue_free()

	var completed: int = GameState.get_completed_count()
	var total: int = GameState.get_photo_count()
	var overall: float = GameState.get_overall_progress_ratio() * 100.0
	var upgrade_sum: int = 0
	for uid in GameState.UPGRADE_ORDER:
		upgrade_sum += GameState.get_upgrade_level(uid)

	var stats_card := PanelContainer.new()
	stats_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.11, 0.13, 0.21, 0.94), UiThemeFactory.BORDER_SUBTLE, 15, 1, 10, 18, 14))
	_home_stats_host.add_child(stats_card)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 10)
	stats_card.add_child(sv)

	var top_r := HBoxContainer.new()
	sv.add_child(top_r)
	var lbl_g := Label.new()
	lbl_g.text = "Collection Progress:  %d / %d Prints" % [completed, total]
	lbl_g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_g.add_theme_font_size_override("font_size", 14)
	lbl_g.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	top_r.add_child(lbl_g)

	var lbl_p := Label.new()
	lbl_p.text = "%.1f%%" % overall
	lbl_p.add_theme_font_size_override("font_size", 14)
	lbl_p.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	top_r.add_child(lbl_p)

	var pb := ProgressBar.new()
	pb.custom_minimum_size = Vector2(0.0, 11.0)
	pb.value = overall
	UiThemeFactory.style_progress_bar(pb, UiThemeFactory.ACCENT_GOLD)
	sv.add_child(pb)

	var mini_row := HBoxContainer.new()
	mini_row.add_theme_constant_override("separation", 10)
	sv.add_child(mini_row)
	mini_row.add_child(_make_stat_tile("BANKED POINTS", "✦ " + NumberFormatter.compact(GameState.points), UiThemeFactory.ACCENT_GOLD_HOVER))
	mini_row.add_child(_make_stat_tile("GLINTS FOUND", str(GameState.total_glints_found), UiThemeFactory.ACCENT_TEAL))
	mini_row.add_child(_make_stat_tile("COIN RANK", "Lv %d" % upgrade_sum, UiThemeFactory.ACCENT_EMERALD))

	# Primary Action Buttons
	var rec_idx: int = GameState.get_recommended_photo_index()
	var rec_data: ScratchPhotoData = GameState.get_photo_data(rec_idx)
	var has_started: bool = GameState.lifetime_points > 0.0 or GameState.photo_progress[0] > 0.005

	var btn_play := Button.new()
	if has_started:
		var pct: int = int(roundf(GameState.photo_progress[rec_idx] * 100.0))
		if pct > 0 and pct < 100:
			btn_play.text = "▶  Continue #%02d: %s (%d%%)" % [rec_idx + 1, rec_data.photo_title, pct]
		else:
			btn_play.text = "▶  Scratch #%02d: %s" % [rec_idx + 1, rec_data.photo_title]
	else:
		btn_play.text = "▶  Start Scratching"
	btn_play.custom_minimum_size = Vector2(0.0, 52.0)
	UiThemeFactory.style_primary_button(btn_play, 14, 24, 13, 18, UiThemeFactory.ACCENT_GOLD, true)
	btn_play.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.go_to_photo(rec_idx)
	)
	_home_stats_host.add_child(btn_play)

	var sub_btns := HBoxContainer.new()
	sub_btns.add_theme_constant_override("separation", 10)
	_home_stats_host.add_child(sub_btns)

	var btn_select := Button.new()
	btn_select.text = "Choose Photo (%d)" % total
	btn_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_secondary_button(btn_select, 12, 16, 11, 14)
	btn_select.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_switch_tab(&"photos")
	)
	sub_btns.add_child(btn_select)

	var btn_gal := Button.new()
	btn_gal.text = "Gallery (%d / %d)" % [completed, total]
	btn_gal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_secondary_button(btn_gal, 12, 16, 11, 14, UiThemeFactory.ACCENT_GOLD.darkened(0.2))
	btn_gal.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_switch_tab(&"gallery")
	)
	sub_btns.add_child(btn_gal)

	if _teaser_canvas != null and _teaser_canvas.photo_data == null:
		_load_teaser(_teaser_index)


func _load_teaser(idx: int) -> void:
	var data: ScratchPhotoData = GameState.get_photo_data(idx)
	_teaser_canvas.load_photo(idx, true)
	_lbl_teaser_title.text = "Interactive Preview • %s Foil" % data.foil_name


func _make_stat_tile(k: String, v: String, v_col: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#151926"), UiThemeFactory.BORDER_SUBTLE, 10, 1, 0, 10, 7))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	pc.add_child(vb)
	var lk := Label.new()
	lk.text = k
	lk.add_theme_font_size_override("font_size", 9)
	lk.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	vb.add_child(lk)
	var lv := Label.new()
	lv.text = v
	lv.add_theme_font_size_override("font_size", 15)
	lv.add_theme_color_override("font_color", v_col)
	vb.add_child(lv)
	return pc


# --- View 2: Photo Select Grid ---

func _build_photos_view() -> Control:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	vbox.add_child(hdr)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	var t := Label.new()
	t.text = "Select a Photo Card to Scratch"
	t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	title_box.add_child(t)
	var s := Label.new()
	s.text = "Higher-tier prints feature thicker metallic foil coatings and dramatically bigger Shimmer Point payouts."
	s.add_theme_font_size_override("font_size", 13)
	s.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	title_box.add_child(s)
	hdr.add_child(title_box)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_photos_grid = GridContainer.new()
	_photos_grid.columns = 4
	_photos_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_photos_grid.add_theme_constant_override("h_separation", 14)
	_photos_grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(_photos_grid)

	return vbox


func _refresh_photos_view() -> void:
	for c in _photos_grid.get_children():
		c.queue_free()
	_thumb_materials.clear()

	var count: int = GameState.get_photo_count()
	for i in range(count):
		var data: ScratchPhotoData = GameState.get_photo_data(i)
		var playable: bool = GameState.is_photo_playable(i)
		var completed: bool = GameState.photo_completed[i]
		var prog: float = GameState.photo_progress[i]
		var clears: int = GameState.photo_times_cleared[i]

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var border_col: Color = UiThemeFactory.ACCENT_EMERALD if completed else (UiThemeFactory.ACCENT_GOLD if (playable and prog > 0.01) else UiThemeFactory.BORDER_SUBTLE)
		card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, border_col, 14, 1, 10, 12, 12))
		_photos_grid.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 8)
		card.add_child(cv)

		# Live GPU metallic foil preview (reflects actual saved scratch mask if partially scratched!)
		var thumb: Control = _build_live_foil_thumbnail(i, 152.0, completed and prog >= 0.999, not playable)
		cv.add_child(thumb)

		var top_row := HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 6)
		cv.add_child(top_row)

		var lbl_t := Label.new()
		lbl_t.text = "#%02d  %s" % [i + 1, data.photo_title if (playable or completed) else "Locked Print"]
		lbl_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_t.add_theme_font_size_override("font_size", 14)
		lbl_t.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
		lbl_t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		top_row.add_child(lbl_t)

		if clears > 0:
			top_row.add_child(UiThemeFactory.make_badge("✓ ×%d" % clears, Color("#173B2E"), UiThemeFactory.ACCENT_EMERALD, 10, 7, 2))

		var meta := Label.new()
		var est_pts: float = (data.total_foil_points + data.completion_bonus) * GameState.get_value_multiplier() * GameState.get_photo_replay_multiplier(i)
		meta.text = "%s (%.1f×)  •  ~✦ %s" % [data.foil_name, data.foil_hardness, NumberFormatter.compact(est_pts)]
		meta.add_theme_font_size_override("font_size", 11)
		meta.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
		meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cv.add_child(meta)

		var pb := ProgressBar.new()
		pb.custom_minimum_size = Vector2(0.0, 7.0)
		pb.value = 100.0 if (completed and prog >= 0.999) else prog * 100.0
		UiThemeFactory.style_progress_bar(pb, UiThemeFactory.ACCENT_EMERALD if completed else UiThemeFactory.ACCENT_GOLD)
		cv.add_child(pb)

		var btn_row := HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 6)
		cv.add_child(btn_row)

		var target_i: int = i
		if playable:
			if completed and prog >= 0.999:
				var btn_view := Button.new()
				btn_view.text = "Inspect"
				btn_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				UiThemeFactory.style_secondary_button(btn_view, 9, 8, 7, 12)
				btn_view.pressed.connect(func() -> void:
					SfxPlayer.play_ui_click()
					_open_lightbox_for_photo(target_i)
				)
				btn_row.add_child(btn_view)

				var btn_replay := Button.new()
				btn_replay.text = "↻ Re-Foil"
				btn_replay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				UiThemeFactory.style_primary_button(btn_replay, 9, 8, 7, 12, UiThemeFactory.ACCENT_EMERALD, true)
				btn_replay.pressed.connect(func() -> void:
					SfxPlayer.play_refoil()
					GameState.refoil_photo(target_i)
					GameState.go_to_photo(target_i)
				)
				btn_row.add_child(btn_replay)
			else:
				var btn_go := Button.new()
				btn_go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				btn_go.text = "Resume (%d%%)" % int(roundf(prog * 100.0)) if prog > 0.01 else "Scratch Now"
				UiThemeFactory.style_primary_button(btn_go, 9, 10, 7, 13, UiThemeFactory.ACCENT_GOLD, true)
				btn_go.pressed.connect(func() -> void:
					SfxPlayer.play_ui_click()
					GameState.go_to_photo(target_i)
				)
				btn_row.add_child(btn_go)
		elif data.early_unlock_cost > 0.0:
			var can_afford: bool = GameState.points >= data.early_unlock_cost
			var btn_u := Button.new()
			btn_u.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_u.text = "Unlock Early • ✦ %s" % NumberFormatter.compact(data.early_unlock_cost)
			btn_u.disabled = not can_afford
			if can_afford:
				UiThemeFactory.style_primary_button(btn_u, 9, 10, 7, 12, UiThemeFactory.ACCENT_VIOLET, false)
			else:
				UiThemeFactory.style_secondary_button(btn_u, 9, 10, 7, 12)
			btn_u.pressed.connect(func() -> void:
				if GameState.try_early_unlock_photo(target_i):
					SfxPlayer.play_upgrade()
					GameState.go_to_photo(target_i)
			)
			btn_row.add_child(btn_u)
		else:
			var btn_l := Button.new()
			btn_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_l.text = "Clear Print #%02d" % i
			btn_l.disabled = true
			UiThemeFactory.style_secondary_button(btn_l, 9, 10, 7, 12)
			btn_row.add_child(btn_l)


# --- View 3: Unlockable Collector's Gallery ---

func _build_gallery_view() -> Control:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)

	var hdr_card := PanelContainer.new()
	hdr_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.11, 0.13, 0.21, 0.92), UiThemeFactory.BORDER_SUBTLE, 14, 1, 8, 16, 12))
	vbox.add_child(hdr_card)

	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 10)
	hdr_card.add_child(hv)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 12)
	hv.add_child(row1)

	var title := Label.new()
	title.text = "Collector's Gallery"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	row1.add_child(title)

	_lbl_gallery_progress = Label.new()
	_lbl_gallery_progress.add_theme_font_size_override("font_size", 14)
	_lbl_gallery_progress.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	row1.add_child(_lbl_gallery_progress)

	_gallery_progress_bar = ProgressBar.new()
	_gallery_progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gallery_progress_bar.custom_minimum_size = Vector2(0.0, 11.0)
	UiThemeFactory.style_progress_bar(_gallery_progress_bar, UiThemeFactory.ACCENT_GOLD)
	row1.add_child(_gallery_progress_bar)

	_btn_gallery_crop = Button.new()
	UiThemeFactory.style_secondary_button(_btn_gallery_crop, 999, 12, 5, 12)
	_btn_gallery_crop.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_gallery_fill_crop = not _gallery_fill_crop
		_refresh_gallery_view()
	)
	row1.add_child(_btn_gallery_crop)

	# Filter Pills
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	hv.add_child(row2)
	for f_id in [&"all", &"unlocked", &"in_progress", &"locked"]:
		var btn := Button.new()
		var fid: StringName = f_id
		btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_gallery_filter = fid
			_refresh_gallery_view()
		)
		row2.add_child(btn)
		_gallery_filter_buttons[fid] = btn

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(sp)

	var hint := Label.new()
	hint.text = "Click any unlocked print to open the Full-Screen Lightbox Viewer"
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	row2.add_child(hint)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_gallery_grid = GridContainer.new()
	_gallery_grid.columns = 3
	_gallery_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gallery_grid.add_theme_constant_override("h_separation", 18)
	_gallery_grid.add_theme_constant_override("v_separation", 18)
	scroll.add_child(_gallery_grid)

	return vbox


func _refresh_gallery_view() -> void:
	for c in _gallery_grid.get_children():
		c.queue_free()
	_thumb_materials.clear()

	var total: int = GameState.get_photo_count()
	var n_unlocked: int = 0
	var n_in_prog: int = 0
	var n_locked: int = 0
	for i in range(total):
		if GameState.is_photo_in_gallery(i):
			n_unlocked += 1
		elif GameState.is_photo_playable(i) and GameState.photo_progress[i] > 0.005:
			n_in_prog += 1
		else:
			n_locked += 1

	_lbl_gallery_progress.text = "%d / %d Collected" % [n_unlocked, total]
	_gallery_progress_bar.value = (float(n_unlocked) / float(maxi(1, total))) * 100.0
	_btn_gallery_crop.text = "Thumb: Fill" if _gallery_fill_crop else "Thumb: Fit"

	var filter_labels: Dictionary = {
		&"all": "All (%d)" % total,
		&"unlocked": "Unlocked (%d)" % n_unlocked,
		&"in_progress": "In Progress (%d)" % n_in_prog,
		&"locked": "Locked (%d)" % n_locked,
	}
	for fid in [&"all", &"unlocked", &"in_progress", &"locked"]:
		var b: Button = _gallery_filter_buttons[fid] as Button
		b.text = String(filter_labels[fid])
		UiThemeFactory.style_pill_toggle(b, _gallery_filter == fid, UiThemeFactory.ACCENT_GOLD, 12, 13, 5)

	var shown: int = 0
	for i in range(total):
		var unlocked: bool = GameState.is_photo_in_gallery(i)
		var playable: bool = GameState.is_photo_playable(i)
		var prog: float = GameState.photo_progress[i]
		var in_prog: bool = (not unlocked) and playable and prog > 0.005

		if _gallery_filter == &"unlocked" and not unlocked:
			continue
		if _gallery_filter == &"in_progress" and not in_prog:
			continue
		if _gallery_filter == &"locked" and (unlocked or in_prog):
			continue

		shown += 1
		var data: ScratchPhotoData = GameState.get_photo_data(i)
		var target_i: int = i

		if unlocked:
			# Museum Polaroid frame for collected photos!
			var pol := PanelContainer.new()
			pol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pol.add_theme_stylebox_override("panel", UiThemeFactory.make_polaroid_frame(10, 18, 12, 12, 12))
			pol.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			pol.gui_input.connect(func(ev: InputEvent) -> void:
				if ev is InputEventMouseButton:
					var mb: InputEventMouseButton = ev as InputEventMouseButton
					if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
						SfxPlayer.play_ui_click()
						_open_lightbox_for_photo(target_i)
			)
			_gallery_grid.add_child(pol)

			var pv := VBoxContainer.new()
			pv.add_theme_constant_override("separation", 8)
			pol.add_child(pv)

			var frame := PanelContainer.new()
			frame.custom_minimum_size = Vector2(0.0, 212.0)
			frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
			frame.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#12141E"), Color("#D6CEBF"), 5, 1, 0, 0, 0))
			frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pv.add_child(frame)

			var tr := TextureRect.new()
			tr.texture = GameState.get_photo_texture(i)
			tr.set_anchors_preset(Control.PRESET_FULL_RECT)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if _gallery_fill_crop else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			frame.add_child(tr)

			var foot := HBoxContainer.new()
			foot.add_theme_constant_override("separation", 8)
			foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pv.add_child(foot)

			var text_col := VBoxContainer.new()
			text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			text_col.add_theme_constant_override("separation", 1)
			text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var lt := Label.new()
			lt.text = "#%02d  %s" % [i + 1, data.photo_title]
			lt.add_theme_font_size_override("font_size", 14)
			lt.add_theme_color_override("font_color", Color("#221F1A"))
			lt.mouse_filter = Control.MOUSE_FILTER_IGNORE
			text_col.add_child(lt)
			var ls := Label.new()
			ls.text = "%s • %s Foil" % [data.location_subtitle, data.foil_name]
			ls.add_theme_font_size_override("font_size", 11)
			ls.add_theme_color_override("font_color", Color("#6B6458"))
			ls.mouse_filter = Control.MOUSE_FILTER_IGNORE
			text_col.add_child(ls)
			foot.add_child(text_col)

			var btn_zoom := Button.new()
			btn_zoom.text = "View"
			UiThemeFactory.style_primary_button(btn_zoom, 999, 12, 5, 11, UiThemeFactory.ACCENT_GOLD, true)
			btn_zoom.pressed.connect(func() -> void:
				SfxPlayer.play_ui_click()
				_open_lightbox_for_photo(target_i)
			)
			foot.add_child(btn_zoom)
		else:
			# Partially scratched or locked foil frame
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var bc: Color = UiThemeFactory.ACCENT_GOLD if in_prog else UiThemeFactory.BORDER_SUBTLE
			card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, bc, 14, 1, 10, 12, 12))
			_gallery_grid.add_child(card)

			var cv := VBoxContainer.new()
			cv.add_theme_constant_override("separation", 8)
			card.add_child(cv)

			cv.add_child(_build_live_foil_thumbnail(i, 212.0, false, not playable))

			var foot := HBoxContainer.new()
			foot.add_theme_constant_override("separation", 8)
			cv.add_child(foot)

			var tc := VBoxContainer.new()
			tc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var lt := Label.new()
			lt.text = "#%02d  %s" % [i + 1, data.photo_title if playable else "Unrevealed Print"]
			lt.add_theme_font_size_override("font_size", 14)
			lt.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
			tc.add_child(lt)
			var ls := Label.new()
			if in_prog:
				ls.text = "%.1f%% scratched • Finish to add to Gallery" % (prog * 100.0)
			elif playable:
				ls.text = "Ready to scratch • %s Foil (%.1f×)" % [data.foil_name, data.foil_hardness]
			else:
				ls.text = "Locked • Clear Print #%02d to unlock" % i
			ls.add_theme_font_size_override("font_size", 11)
			ls.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
			tc.add_child(ls)
			foot.add_child(tc)

			var btn_act := Button.new()
			if playable:
				btn_act.text = "Scratch →"
				UiThemeFactory.style_primary_button(btn_act, 999, 12, 6, 11, UiThemeFactory.ACCENT_GOLD, true)
				btn_act.pressed.connect(func() -> void:
					SfxPlayer.play_ui_click()
					GameState.go_to_photo(target_i)
				)
			else:
				btn_act.text = "Locked"
				btn_act.disabled = true
				UiThemeFactory.style_secondary_button(btn_act, 999, 12, 6, 11)
			foot.add_child(btn_act)

	if shown == 0:
		var empty := Label.new()
		empty.text = "No prints match this filter yet — keep scratching!"
		empty.add_theme_font_size_override("font_size", 16)
		empty.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
		_gallery_grid.add_child(empty)


func _build_live_foil_thumbnail(index: int, height_px: float, show_clean: bool, is_locked: bool) -> Control:
	var data: ScratchPhotoData = GameState.get_photo_data(index)
	var tex: Texture2D = GameState.get_photo_texture(index)

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(0.0, height_px)
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	frame.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#121520"), data.foil_color_a.darkened(0.2), 9, 1, 0, 0, 0))

	var tr := TextureRect.new()
	tr.texture = tex
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(tr)

	if not show_clean and _foil_shader != null:
		var mask_img: Image = GameState.load_mask_image(index, 120, 80)
		if mask_img == null:
			var bytes := PackedByteArray()
			bytes.resize(16 * 16)
			bytes.fill(255)
			mask_img = Image.create_from_data(16, 16, false, Image.FORMAT_R8, bytes)
		var mask_tex: ImageTexture = ImageTexture.create_from_image(mask_img)

		var foil := ColorRect.new()
		foil.set_anchors_preset(Control.PRESET_FULL_RECT)
		foil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = _foil_shader
		mat.set_shader_parameter("mask_tex", mask_tex)
		mat.set_shader_parameter("mask_texel_size", Vector2(1.0 / float(mask_img.get_width()), 1.0 / float(mask_img.get_height())))
		mat.set_shader_parameter("foil_color_a", data.foil_color_a.darkened(0.35 if is_locked else 0.0))
		mat.set_shader_parameter("foil_color_b", data.foil_color_b.darkened(0.35 if is_locked else 0.0))
		mat.set_shader_parameter("foil_accent", data.foil_accent)
		mat.set_shader_parameter("pattern_type", data.foil_pattern)
		mat.set_shader_parameter("holo_strength", 0.05 if is_locked else clampf(0.08 + (data.foil_hardness - 1.0) * 0.014, 0.08, 0.30))
		mat.set_shader_parameter("aspect_ratio", 1.5)
		foil.material = mat
		frame.add_child(foil)
		_thumb_materials.append(mat)

		if is_locked:
			var lock_badge := CenterContainer.new()
			lock_badge.set_anchors_preset(Control.PRESET_FULL_RECT)
			lock_badge.add_child(UiThemeFactory.make_badge("LOCKED • %.1f×" % data.foil_hardness, Color(0.08, 0.10, 0.16, 0.85), UiThemeFactory.TEXT_SECONDARY, 11, 11, 5))
			frame.add_child(lock_badge)
		elif GameState.photo_progress[index] > 0.005:
			var pct_corner := MarginContainer.new()
			pct_corner.size_flags_horizontal = Control.SIZE_SHRINK_END
			pct_corner.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			pct_corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pct_corner.add_theme_constant_override("margin_top", 8)
			pct_corner.add_theme_constant_override("margin_right", 8)
			pct_corner.add_child(UiThemeFactory.make_badge("%d%%" % int(roundf(GameState.photo_progress[index] * 100.0)), Color(0.08, 0.10, 0.16, 0.84), UiThemeFactory.ACCENT_GOLD_HOVER, 11, 8, 3))
			frame.add_child(pct_corner)

	return frame


# --- Full-Screen Gallery Lightbox ---

func _open_lightbox_for_photo(photo_idx: int) -> void:
	_lightbox_indices.clear()
	for i in range(GameState.get_photo_count()):
		if GameState.is_photo_in_gallery(i):
			_lightbox_indices.append(i)
	if _lightbox_indices.is_empty():
		return
	var found: int = _lightbox_indices.find(photo_idx)
	_lightbox_pos = found if found >= 0 else 0
	_lightbox_zoom = 1.0
	_active_overlay = &"lightbox"
	_overlay_bg.visible = true
	_render_lightbox()


func _step_lightbox(dir: int) -> void:
	if _lightbox_indices.size() <= 1:
		return
	SfxPlayer.play_ui_click()
	_lightbox_pos = (_lightbox_pos + dir + _lightbox_indices.size()) % _lightbox_indices.size()
	_lightbox_zoom = 1.0
	_render_lightbox()


func _render_lightbox() -> void:
	for c in _overlay_host.get_children():
		c.queue_free()
	if _lightbox_indices.is_empty():
		_close_overlay()
		return

	var photo_idx: int = _lightbox_indices[_lightbox_pos]
	var data: ScratchPhotoData = GameState.get_photo_data(photo_idx)
	var vp: Vector2 = get_viewport_rect().size
	var img_w: float = clampf(vp.x - 190.0, 540.0, 980.0)
	var img_h: float = clampf(vp.y - 210.0, 340.0, 560.0)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	_overlay_host.add_child(vbox)

	# Top toolbar
	var top_bar := HBoxContainer.new()
	top_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	top_bar.add_theme_constant_override("separation", 8)
	vbox.add_child(top_bar)

	top_bar.add_child(UiThemeFactory.make_badge("Print #%02d / %d  (%d of %d unlocked)" % [photo_idx + 1, GameState.get_photo_count(), _lightbox_pos + 1, _lightbox_indices.size()], Color("#22273A"), UiThemeFactory.ACCENT_GOLD_HOVER, 12, 12, 5))

	var btn_fit := Button.new()
	btn_fit.text = "Fill Frame [F]" if not _lightbox_fill_mode else "Fit Screen [F]"
	UiThemeFactory.style_secondary_button(btn_fit, 999, 13, 5, 12)
	btn_fit.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_lightbox_fill_mode = not _lightbox_fill_mode
		_render_lightbox()
	)
	top_bar.add_child(btn_fit)

	var btn_zoom := Button.new()
	btn_zoom.text = "Zoom: %.1f×" % _lightbox_zoom
	UiThemeFactory.style_secondary_button(btn_zoom, 999, 13, 5, 12)
	btn_zoom.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_lightbox_zoom = 1.5 if _lightbox_zoom < 1.25 else (2.0 if _lightbox_zoom < 1.75 else 1.0)
		_render_lightbox()
	)
	top_bar.add_child(btn_zoom)

	var btn_refoil := Button.new()
	btn_refoil.text = "↻ Re-Foil & Scratch"
	UiThemeFactory.style_secondary_button(btn_refoil, 999, 13, 5, 12, UiThemeFactory.ACCENT_EMERALD)
	btn_refoil.pressed.connect(func() -> void:
		SfxPlayer.play_refoil()
		GameState.refoil_photo(photo_idx)
		GameState.go_to_photo(photo_idx)
	)
	top_bar.add_child(btn_refoil)

	var btn_close := Button.new()
	btn_close.text = "✕ Close [Esc]"
	UiThemeFactory.style_secondary_button(btn_close, 999, 13, 5, 12)
	btn_close.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_close_overlay()
	)
	top_bar.add_child(btn_close)

	# Middle row: Prev arrow + Framed Artwork + Next arrow
	var mid := HBoxContainer.new()
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 14)
	vbox.add_child(mid)

	var btn_prev := Button.new()
	btn_prev.text = "‹"
	btn_prev.custom_minimum_size = Vector2(46.0, 68.0)
	btn_prev.disabled = _lightbox_indices.size() <= 1
	UiThemeFactory.style_secondary_button(btn_prev, 14, 10, 10, 30)
	btn_prev.pressed.connect(func() -> void: _step_lightbox(-1))
	mid.add_child(btn_prev)

	var pol := PanelContainer.new()
	pol.add_theme_stylebox_override("panel", UiThemeFactory.make_polaroid_frame(10, 34, 14, 14, 14))
	mid.add_child(pol)

	var scroll_zoom := ScrollContainer.new()
	scroll_zoom.custom_minimum_size = Vector2(img_w, img_h)
	pol.add_child(scroll_zoom)

	var tr := TextureRect.new()
	tr.texture = GameState.get_photo_texture(photo_idx)
	tr.custom_minimum_size = Vector2(img_w * _lightbox_zoom, img_h * _lightbox_zoom)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if _lightbox_fill_mode else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	scroll_zoom.add_child(tr)

	var btn_next := Button.new()
	btn_next.text = "›"
	btn_next.custom_minimum_size = Vector2(46.0, 68.0)
	btn_next.disabled = _lightbox_indices.size() <= 1
	UiThemeFactory.style_secondary_button(btn_next, 14, 10, 10, 30)
	btn_next.pressed.connect(func() -> void: _step_lightbox(1))
	mid.add_child(btn_next)

	# Bottom museum placard
	var placard := PanelContainer.new()
	placard.custom_minimum_size = Vector2(minf(780.0, img_w), 0.0)
	placard.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_SUBTLE, 14, 1, 14, 20, 10))
	var pc_wrap := CenterContainer.new()
	pc_wrap.add_child(placard)
	vbox.add_child(pc_wrap)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 3)
	placard.add_child(pv)

	var clears: int = GameState.photo_times_cleared[photo_idx]
	var head := Label.new()
	head.text = "%s  —  %s   (%s Foil • %.1f× • Cleared %d×)" % [data.photo_title, data.location_subtitle, data.foil_name, data.foil_hardness, maxi(1, clears)]
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 15)
	head.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	pv.add_child(head)

	var cap := Label.new()
	cap.text = "\"%s\"" % data.caption
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cap.add_theme_font_size_override("font_size", 13)
	cap.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	pv.add_child(cap)


# --- Settings Modal ---

func _open_settings_overlay() -> void:
	_reset_confirm_armed = false
	_active_overlay = &"settings"
	_overlay_bg.visible = true
	for c in _overlay_host.get_children():
		c.queue_free()

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(480.0, 0.0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_STRONG, 18, 1, 28, 26, 22))
	_overlay_host.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "Studio Settings & Stats"
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	vbox.add_child(title)

	var thresh_pct: int = int(roundf((GameState.pack.completion_threshold if GameState.pack != null else 0.92) * 100.0))
	vbox.add_child(_make_toggle_row("Sound Effects (Procedural Foil SFX)", GameState.sound_enabled, GameState.set_sound_enabled))
	vbox.add_child(_make_toggle_row("Foil Shavings & Confetti Particles", GameState.particles_enabled, GameState.set_particles_enabled))
	vbox.add_child(_make_toggle_row("Auto-Peel Remaining Foil at %d%%" % thresh_pct, GameState.auto_peel_enabled, GameState.set_auto_peel_enabled))
	vbox.add_child(_make_toggle_row("Show Coin Drag Speed Tether", GameState.show_cursor_tether, GameState.set_show_cursor_tether))
	vbox.add_child(_make_toggle_row("Unlock All Photos Immediately", GameState.unlock_all_photos, GameState.set_unlock_all_photos))

	var stats_box := PanelContainer.new()
	stats_box.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#141824"), UiThemeFactory.BORDER_SUBTLE, 12, 1, 0, 14, 10))
	vbox.add_child(stats_box)

	var st_lbl := Label.new()
	st_lbl.text = "Lifetime Points: ✦ %s   •   Prints Collected: %d / %d\nLucky Glints Found: %d   •   Foil Cleared: %.1f cards" % [
		NumberFormatter.exact(GameState.lifetime_points),
		GameState.get_completed_count(),
		GameState.get_photo_count(),
		GameState.total_glints_found,
		GameState.total_foil_units_scratched / 100.0,
	]
	st_lbl.add_theme_font_size_override("font_size", 12)
	st_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	stats_box.add_child(st_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	vbox.add_child(btn_row)

	var btn_reset := Button.new()
	btn_reset.text = "Reset Save Data"
	UiThemeFactory.style_secondary_button(btn_reset, 10, 14, 8, 12, UiThemeFactory.ACCENT_COPPER, Color("#2E191B"))
	btn_reset.pressed.connect(func() -> void:
		if not _reset_confirm_armed:
			_reset_confirm_armed = true
			btn_reset.text = "Click Again to Confirm Reset!"
			SfxPlayer.play_cant_afford()
		else:
			SfxPlayer.play_refoil()
			GameState.reset_all_progress()
			_close_overlay()
			_switch_tab(_current_tab)
	)
	btn_row.add_child(btn_reset)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_row.add_child(sp)

	var btn_done := Button.new()
	btn_done.text = "Done"
	UiThemeFactory.style_primary_button(btn_done, 10, 22, 8, 14, UiThemeFactory.ACCENT_GOLD, true)
	btn_done.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_close_overlay()
	)
	btn_row.add_child(btn_done)


func _make_toggle_row(label_text: String, initial: bool, setter: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	row.add_child(lbl)

	var cb := CheckButton.new()
	cb.button_pressed = initial
	cb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cb.toggled.connect(func(v: bool) -> void:
		setter.call(v)
		SfxPlayer.play_ui_click()
	)
	row.add_child(cb)
	return row


func _close_overlay() -> void:
	_active_overlay = &""
	_overlay_bg.visible = false
	for c in _overlay_host.get_children():
		c.queue_free()


func _on_overlay_bg_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if _overlay_host.get_child_count() > 0:
				var child: Control = _overlay_host.get_child(0) as Control
				if child != null and not child.get_global_rect().has_point(mb.global_position):
					SfxPlayer.play_ui_click()
					_close_overlay()


# --- Tab Switching & Sync ---

func _switch_tab(tab_id: StringName) -> void:
	_current_tab = tab_id
	_view_home.visible = tab_id == &"home"
	_view_photos.visible = tab_id == &"photos"
	_view_gallery.visible = tab_id == &"gallery"
	_refresh_nav()
	match tab_id:
		&"home":
			_thumb_materials.clear()
			_refresh_home_view()
		&"photos":
			_refresh_photos_view()
		&"gallery":
			_refresh_gallery_view()


func _refresh_nav() -> void:
	_lbl_nav_points.text = "✦ %s PTS" % NumberFormatter.compact(GameState.points)
	var gal_btn: Button = _nav_tab_buttons[&"gallery"] as Button
	gal_btn.text = "Gallery (%d/%d)" % [GameState.get_completed_count(), GameState.get_photo_count()]
	for tid in _nav_tab_buttons.keys():
		var b: Button = _nav_tab_buttons[tid] as Button
		UiThemeFactory.style_pill_toggle(b, tid == _current_tab, UiThemeFactory.ACCENT_GOLD, 13, 16, 6)


func _on_points_changed_menu(_pts: float, _life: float) -> void:
	_on_state_updated()


func _on_photo_changed_menu(_idx: int) -> void:
	_on_state_updated()


func _on_state_updated() -> void:
	_refresh_nav()
	if _current_tab == &"home":
		_refresh_home_view()
	elif _current_tab == &"photos":
		_refresh_photos_view()
	elif _current_tab == &"gallery":
		_refresh_gallery_view()


class _MenuBackdrop extends Control:
	var _t: float = 0.0
	var _specks: Array[Dictionary] = []

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 2026
		for _i in range(36):
			_specks.append({
				"x": rng.randf(),
				"y": rng.randf(),
				"spd": rng.randf_range(0.008, 0.022),
				"sz": rng.randf_range(2.2, 6.2),
				"phase": rng.randf_range(0.0, TAU),
				"gold": rng.randf() < 0.65,
			})

	func _process(delta: float) -> void:
		_t += minf(delta, 0.05)
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), UiThemeFactory.BG_DARK)
		# Soft studio glow circles (gold right, teal left)
		var c_gold := Vector2(size.x * 0.74, size.y * 0.50)
		var c_teal := Vector2(size.x * 0.18, size.y * 0.72)
		for i in range(6, 0, -1):
			var f: float = float(i) / 6.0
			draw_circle(c_gold, size.x * 0.36 * f, Color(0.96, 0.77, 0.32, 0.018 * (1.15 - f)))
			draw_circle(c_teal, size.x * 0.30 * f, Color(0.23, 0.82, 0.77, 0.013 * (1.15 - f)))

		# Subtle drifting metallic foil diamonds
		for sp in _specks:
			var ux: float = float(sp["x"]) + sin(_t * 0.4 + float(sp["phase"])) * 0.014
			var uy: float = fposmod(float(sp["y"]) - _t * float(sp["spd"]), 1.08) - 0.04
			var pt := Vector2(ux * size.x, uy * size.y)
			var sz: float = float(sp["sz"])
			var pulse: float = 0.4 + 0.6 * absf(sin(_t * 1.4 + float(sp["phase"])))
			var col: Color = Color(0.98, 0.82, 0.42, 0.16 * pulse) if bool(sp["gold"]) else Color(0.75, 0.86, 0.98, 0.12 * pulse)
			var pts := PackedVector2Array([
				pt + Vector2(0, -sz),
				pt + Vector2(sz * 0.72, 0),
				pt + Vector2(0, sz),
				pt + Vector2(-sz * 0.72, 0),
			])
			draw_colored_polygon(pts, col)
