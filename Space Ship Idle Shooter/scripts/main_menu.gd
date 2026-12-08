extends Control
## Entry scene for Space Ship Idle Shooter (Starfall Arsenal).
## Features a live animated demo space battle cycling through all 6 bullet types,
## Push-Out-Games studio branding, lifetime telemetry, a 10-image Gallery preview strip,
## and full embedded Gallery + Lightbox + Settings views.

## Optional: assign a duplicated `ShooterPackConfig` `.tres` here to swap branding & gallery images.
@export var custom_pack: ShooterPackConfig

const LOGO_PATH := "res://assets/branding/PushOutGames Logo.png"

var _demo_arena: SpaceArena
var _home_layer: Control
var _gallery_overlay: GalleryOverlay
var _settings_modal: SettingsModal

var _play_btn: Button
var _gallery_btn: Button
var _stat_total_pts: Label
var _stat_best_wave: Label
var _stat_weapons: Label
var _stat_gallery: Label
var _gallery_bar: ProgressBar
var _gallery_bar_lbl: Label
var _strip_slots: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if custom_pack != null:
		GameState.apply_custom_pack(custom_pack)

	_build_ui()
	_refresh_home()

	if GameState.pending_menu_tab == &"gallery":
		GameState.pending_menu_tab = &"home"
		_open_gallery()

	GameState.gallery_viewed.connect(func(_i: int) -> void: _refresh_home())
	GameState.settings_changed.connect(_refresh_home)


func _unhandled_input(event: InputEvent) -> void:
	if _gallery_overlay.visible or _settings_modal.visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		match k.keycode:
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				SfxPlayer.play_ui_click()
				GameState.go_to_game()
				get_viewport().set_input_as_handled()
			KEY_G:
				SfxPlayer.play_ui_click()
				_open_gallery()
				get_viewport().set_input_as_handled()


func _build_ui() -> void:
	# 1) Live animated deep-space demo arena cycling through all 6 bullet types!
	_demo_arena = SpaceArena.new()
	_demo_arena.demo_mode = true
	_demo_arena.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_demo_arena)

	# Atmospheric gradient scrim so menu typography stays razor-sharp
	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.02, 0.04, 0.10, 0.56)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)

	# 2) Home Hero Layer
	_home_layer = MarginContainer.new()
	_home_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_home_layer.add_theme_constant_override("margin_left", 36)
	_home_layer.add_theme_constant_override("margin_right", 36)
	_home_layer.add_theme_constant_override("margin_top", 26)
	_home_layer.add_theme_constant_override("margin_bottom", 26)
	add_child(_home_layer)

	var vroot := VBoxContainer.new()
	vroot.add_theme_constant_override("separation", 18)
	_home_layer.add_child(vroot)

	# Top Brand Bar
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 12)
	vroot.add_child(top_bar)

	var brand_pill := PanelContainer.new()
	brand_pill.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color(0.06, 0.09, 0.18, 0.88), UiThemeFactory.BORDER_SUBTLE, 12, 1, 8, 12, 6)
	)
	top_bar.add_child(brand_pill)

	var bhb := HBoxContainer.new()
	bhb.add_theme_constant_override("separation", 9)
	brand_pill.add_child(bhb)

	if ResourceLoader.exists(LOGO_PATH):
		var logo_bg := PanelContainer.new()
		logo_bg.custom_minimum_size = Vector2(30.0, 30.0)
		logo_bg.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#FFFFFF"), Color("#DCE5F8"), 6, 1, 0, 2, 2))
		var logo_tex := TextureRect.new()
		logo_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		logo_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo_tex.texture = ResourceLoader.load(LOGO_PATH)
		logo_bg.add_child(logo_tex)
		bhb.add_child(logo_bg)

	var studio_lbl := Label.new()
	studio_lbl.text = "PUSH OUT GAMES  •  IDLE ARSENAL"
	studio_lbl.add_theme_font_size_override("font_size", 11)
	studio_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	bhb.add_child(studio_lbl)

	var sp_top := Control.new()
	sp_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(sp_top)

	var demo_badge := UiThemeFactory.make_badge("LIVE WEAPON SHOWCASE", Color(0.08, 0.14, 0.28, 0.88), UiThemeFactory.ACCENT_CYAN, 10, 12, 5)
	top_bar.add_child(demo_badge)

	var settings_top := Button.new()
	settings_top.text = "SETTINGS"
	UiThemeFactory.style_secondary_button(settings_top, 10, 14, 7, 12, UiThemeFactory.BORDER_STRONG, Color(0.08, 0.12, 0.24, 0.90))
	settings_top.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_settings_modal.open_modal()
	)
	top_bar.add_child(settings_top)

	# Centered Hero Card
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vroot.add_child(center)

	var hero := PanelContainer.new()
	hero.custom_minimum_size = Vector2(760.0, 0.0)
	hero.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color(0.05, 0.08, 0.17, 0.88), UiThemeFactory.BORDER_STRONG, 20, 1, 28, 36, 28)
	)
	center.add_child(hero)

	var hvb := VBoxContainer.new()
	hvb.alignment = BoxContainer.ALIGNMENT_CENTER
	hvb.add_theme_constant_override("separation", 16)
	hero.add_child(hvb)

	# Kicker badge
	var kick_row := HBoxContainer.new()
	kick_row.alignment = BoxContainer.ALIGNMENT_CENTER
	kick_row.add_theme_constant_override("separation", 8)
	hvb.add_child(kick_row)
	kick_row.add_child(UiThemeFactory.make_badge("7 UPGRADES", Color("#142646"), UiThemeFactory.ACCENT_CYAN, 10, 10, 3))
	kick_row.add_child(UiThemeFactory.make_badge("6 BULLET TYPES", Color("#1D1B44"), UiThemeFactory.ACCENT_VIOLET, 10, 10, 3))
	kick_row.add_child(UiThemeFactory.make_badge("10 GALLERY IMAGES", Color("#2C2412"), UiThemeFactory.ACCENT_GOLD, 10, 10, 3))

	var title_text: String = GameState.pack.game_title if GameState.pack != null else "Starfall Arsenal"
	var sub_text: String = GameState.pack.game_subtitle if GameState.pack != null else "Space Ship Idle Shooter • 10 Unlockable Gallery Images"

	var title_lbl := Label.new()
	title_lbl.text = title_text.to_upper()
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 46)
	title_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	hvb.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = sub_text
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 15)
	sub_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	hvb.add_child(sub_lbl)

	var pitch_lbl := Label.new()
	pitch_lbl.text = "Blast escalating alien fleets on auto-pilot (or click & drag to steer). Upgrade damage, fire cooldown, overdrive cooldown, multi-shot, drones, and unlock 6 bullet types. Every point earned raises your Total Points to unlock all 10 collector prints."
	pitch_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pitch_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pitch_lbl.add_theme_font_size_override("font_size", 12)
	pitch_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	hvb.add_child(pitch_lbl)

	# 4 Quick Telemetry Tiles
	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", 10)
	hvb.add_child(stats_row)

	var t1 := _make_stat_tile("TOTAL POINTS", UiThemeFactory.ACCENT_GOLD)
	_stat_total_pts = t1["val"]
	stats_row.add_child(t1["node"])

	var t2 := _make_stat_tile("BEST WAVE", UiThemeFactory.ACCENT_CYAN)
	_stat_best_wave = t2["val"]
	stats_row.add_child(t2["node"])

	var t3 := _make_stat_tile("BULLET TYPES", UiThemeFactory.ACCENT_VIOLET)
	_stat_weapons = t3["val"]
	stats_row.add_child(t3["node"])

	var t4 := _make_stat_tile("GALLERY", UiThemeFactory.ACCENT_EMERALD)
	_stat_gallery = t4["val"]
	stats_row.add_child(t4["node"])

	# Primary CTA buttons
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	hvb.add_child(btn_row)

	_play_btn = Button.new()
	_play_btn.custom_minimum_size = Vector2(250.0, 52.0)
	UiThemeFactory.style_primary_button(_play_btn, 13, 28, 12, 18, UiThemeFactory.ACCENT_CYAN, true)
	_play_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.go_to_game()
	)
	btn_row.add_child(_play_btn)

	_gallery_btn = Button.new()
	_gallery_btn.custom_minimum_size = Vector2(220.0, 52.0)
	UiThemeFactory.style_secondary_button(_gallery_btn, 13, 22, 12, 16, UiThemeFactory.ACCENT_GOLD, Color("#201D32"))
	_gallery_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_open_gallery()
	)
	btn_row.add_child(_gallery_btn)

	# 10-Image Gallery Milestone Preview Strip
	var strip_panel := PanelContainer.new()
	strip_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.04, 0.06, 0.13, 0.85), UiThemeFactory.BORDER_SUBTLE, 12, 1, 0, 14, 10))
	hvb.add_child(strip_panel)

	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 7)
	strip_panel.add_child(svb)

	var shb := HBoxContainer.new()
	svb.add_child(shb)

	var slbl := Label.new()
	slbl.text = "GALLERY UNLOCK PROGRESS  (10 IMAGES)"
	slbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slbl.add_theme_font_size_override("font_size", 10)
	slbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	shb.add_child(slbl)

	_gallery_bar_lbl = Label.new()
	_gallery_bar_lbl.add_theme_font_size_override("font_size", 10)
	_gallery_bar_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	shb.add_child(_gallery_bar_lbl)

	_gallery_bar = ProgressBar.new()
	_gallery_bar.custom_minimum_size = Vector2(0.0, 5.0)
	_gallery_bar.max_value = float(GameState.get_gallery_count())
	UiThemeFactory.style_progress_bar(_gallery_bar, UiThemeFactory.ACCENT_GOLD)
	svb.add_child(_gallery_bar)

	var thumb_row := HBoxContainer.new()
	thumb_row.add_theme_constant_override("separation", 6)
	svb.add_child(thumb_row)

	var count: int = GameState.get_gallery_count()
	for i in range(count):
		var slot := PanelContainer.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.custom_minimum_size = Vector2(54.0, 42.0)
		slot.clip_contents = true
		thumb_row.add_child(slot)

		var st := Control.new()
		st.set_anchors_preset(Control.PRESET_FULL_RECT)
		st.clip_contents = true
		slot.add_child(st)

		var tex := TextureRect.new()
		tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex.texture = GameState.get_gallery_texture(i)
		st.add_child(tex)

		var lock := ColorRect.new()
		lock.set_anchors_preset(Control.PRESET_FULL_RECT)
		lock.color = Color(0.04, 0.06, 0.14, 0.94)
		st.add_child(lock)

		var num := Label.new()
		num.set_anchors_preset(Control.PRESET_FULL_RECT)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num.add_theme_font_size_override("font_size", 9)
		num.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
		lock.add_child(num)

		var btn := Button.new()
		btn.set_anchors_preset(Control.PRESET_FULL_RECT)
		btn.flat = true
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var idx_copy: int = i
		btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_open_gallery(idx_copy if GameState.is_gallery_unlocked(idx_copy) else -1)
		)
		st.add_child(btn)

		_strip_slots.append({
			"index": i,
			"slot": slot,
			"lock": lock,
			"num": num,
			"btn": btn,
		})

	# Footer key hint
	var foot := Label.new()
	foot.text = "Hotkeys in battle:  [1-7] Buy Upgrades   •   [B] Buy Mode (x1/x5/MAX)   •   [Q/E] Switch Bullet Type   •   [Space] Overdrive   •   [G] Gallery"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_theme_font_size_override("font_size", 11)
	foot.add_theme_color_override("font_color", Color(0.76, 0.84, 1.0, 0.68))
	vroot.add_child(foot)

	# 3) Embedded Gallery + Lightbox Overlay
	_gallery_overlay = GalleryOverlay.new()
	_gallery_overlay.setup(true, true)
	_gallery_overlay.visible = false
	_gallery_overlay.closed.connect(func() -> void:
		_home_layer.visible = true
		_refresh_home()
	)
	add_child(_gallery_overlay)

	# 4) Settings Modal
	_settings_modal = SettingsModal.new()
	_settings_modal.progress_reset.connect(_refresh_home)
	add_child(_settings_modal)


func _make_stat_tile(caption: String, accent: Color) -> Dictionary:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", UiThemeFactory.make_accent_card(Color(0.08, 0.12, 0.24, 0.90), accent, UiThemeFactory.BORDER_SUBTLE, 10, 3, 12, 8))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	pc.add_child(vb)

	var cap := Label.new()
	cap.text = caption
	cap.add_theme_font_size_override("font_size", 9)
	cap.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	vb.add_child(cap)

	var val := Label.new()
	val.add_theme_font_size_override("font_size", 18)
	val.add_theme_color_override("font_color", accent.lightened(0.22))
	vb.add_child(val)
	return {"node": pc, "val": val}


func _open_gallery(focus_idx: int = -1) -> void:
	_home_layer.visible = false
	_gallery_overlay.open_gallery(focus_idx)


func _refresh_home() -> void:
	var total_gal: int = GameState.get_gallery_count()
	var open_gal: int = GameState.get_unlocked_gallery_count()
	var unseen: int = GameState.get_unseen_gallery_count()

	_play_btn.text = "CONTINUE  (WAVE %d)" % GameState.current_wave if GameState.has_any_progress() else "LAUNCH MISSION"
	_gallery_btn.text = "GALLERY  (%d / %d)%s" % [open_gal, total_gal, "  • NEW" if unseen > 0 else ""]
	if unseen > 0:
		UiThemeFactory.style_primary_button(_gallery_btn, 13, 22, 12, 15, UiThemeFactory.ACCENT_GOLD, true)
	else:
		UiThemeFactory.style_secondary_button(_gallery_btn, 13, 22, 12, 15, UiThemeFactory.ACCENT_GOLD, Color("#201D32"))

	_stat_total_pts.text = NumberFormatter.compact(GameState.lifetime_points)
	_stat_best_wave.text = "Wave %d" % GameState.highest_wave
	_stat_weapons.text = "%d / %d" % [GameState.get_unlocked_bullet_count(), GameState.BULLET_ORDER.size()]
	_stat_gallery.text = "%d / %d" % [open_gal, total_gal]

	_gallery_bar.max_value = float(total_gal)
	_gallery_bar.value = float(open_gal)
	var next_idx: int = GameState.get_next_locked_gallery_index()
	if next_idx == -1:
		_gallery_bar_lbl.text = "ALL %d/%d UNLOCKED!" % [total_gal, total_gal]
	else:
		var req: float = GameState.get_gallery_unlock_points(next_idx)
		_gallery_bar_lbl.text = "Next (#%02d): %s / %s Total Pts" % [
			next_idx + 1,
			NumberFormatter.compact(GameState.lifetime_points),
			NumberFormatter.compact(req),
		]

	for s in _strip_slots:
		var idx: int = int(s["index"])
		var is_open: bool = GameState.is_gallery_unlocked(idx)
		var data: GalleryImageData = GameState.get_gallery_data(idx)
		var req: float = GameState.get_gallery_unlock_points(idx)
		s["lock"].visible = not is_open
		s["num"].text = "#%02d\n%s" % [idx + 1, NumberFormatter.compact(req)]
		var border_c: Color = data.accent_color if is_open else UiThemeFactory.BORDER_SUBTLE
		s["slot"].add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#060A16"), border_c, 6, 1, 0, 0, 0))
		s["btn"].tooltip_text = ("%s — Click to view" % data.image_title) if is_open else ("Locked #%02d — Unlock at %s Total Points" % [idx + 1, NumberFormatter.exact(req)])
