extends Control
## Entry scene for Dig a Capsule.
## Features a live animated 2D cross-section digging demo behind the hero card,
## Push-Out-Games studio branding, expedition stats, a 10-Capsule Gallery preview strip,
## and full embedded Collector's Gallery + Lightbox + Settings views.

## Optional: assign a duplicated `CapsulePackConfig` `.tres` here to swap branding & gallery images.
@export var custom_pack: CapsulePackConfig

const LOGO_PATH := "res://assets/branding/PushOutGames Logo.png"

var _demo_arena: DigArena
var _home_layer: Control
var _gallery_overlay: GalleryOverlay
var _settings_modal: SettingsModal

var _play_btn: Button
var _gallery_btn: Button
var _stat_total_pts: Label
var _stat_depth: Label
var _stat_shovel: Label
var _stat_capsules: Label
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

	GameState.capsule_viewed.connect(func(_i: int) -> void: _refresh_home())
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
	# 1) Live animated 2D cross-section digging physics showcase!
	_demo_arena = DigArena.new()
	_demo_arena.demo_mode = true
	_demo_arena.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_demo_arena)

	# Warm earth scrim so hero typography stays razor-sharp while live digging shines through
	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.06, 0.045, 0.035, 0.40)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)

	# 2) Home Hero Layer
	_home_layer = MarginContainer.new()
	_home_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_home_layer.add_theme_constant_override("margin_left", 36)
	_home_layer.add_theme_constant_override("margin_right", 36)
	_home_layer.add_theme_constant_override("margin_top", 24)
	_home_layer.add_theme_constant_override("margin_bottom", 24)
	add_child(_home_layer)

	var vroot := VBoxContainer.new()
	vroot.add_theme_constant_override("separation", 16)
	_home_layer.add_child(vroot)

	# Top Brand Bar
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 12)
	vroot.add_child(top_bar)

	var brand_pill := PanelContainer.new()
	brand_pill.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color(0.11, 0.085, 0.07, 0.90), UiThemeFactory.BORDER_SUBTLE, 12, 1, 8, 12, 6)
	)
	top_bar.add_child(brand_pill)

	var bhb := HBoxContainer.new()
	bhb.add_theme_constant_override("separation", 9)
	brand_pill.add_child(bhb)

	if ResourceLoader.exists(LOGO_PATH):
		var logo_bg := PanelContainer.new()
		logo_bg.custom_minimum_size = Vector2(30.0, 30.0)
		logo_bg.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#FFFFFF"), Color("#E6DCCF"), 6, 1, 0, 2, 2))
		var logo_tex := TextureRect.new()
		logo_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		logo_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo_tex.texture = ResourceLoader.load(LOGO_PATH)
		logo_bg.add_child(logo_tex)
		bhb.add_child(logo_bg)

	var studio_lbl := Label.new()
	studio_lbl.text = "PUSH OUT GAMES  •  PHYSICS EXCAVATION"
	studio_lbl.add_theme_font_size_override("font_size", 11)
	studio_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	bhb.add_child(studio_lbl)

	var sp_top := Control.new()
	sp_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(sp_top)

	var demo_badge := UiThemeFactory.make_badge("LIVE 2D DIG PHYSICS", Color(0.16, 0.12, 0.09, 0.90), UiThemeFactory.ACCENT_GOLD, 10, 12, 5)
	top_bar.add_child(demo_badge)

	var settings_top := Button.new()
	settings_top.text = "SETTINGS"
	UiThemeFactory.style_secondary_button(settings_top, 10, 14, 7, 12, UiThemeFactory.BORDER_STRONG, Color(0.14, 0.11, 0.09, 0.92))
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
	hero.custom_minimum_size = Vector2(780.0, 0.0)
	hero.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color(0.10, 0.08, 0.07, 0.90), UiThemeFactory.BORDER_STRONG, 20, 1, 28, 34, 24)
	)
	center.add_child(hero)

	var hvb := VBoxContainer.new()
	hvb.alignment = BoxContainer.ALIGNMENT_CENTER
	hvb.add_theme_constant_override("separation", 15)
	hero.add_child(hvb)

	# Feature badges row
	var kick_row := HBoxContainer.new()
	kick_row.alignment = BoxContainer.ALIGNMENT_CENTER
	kick_row.add_theme_constant_override("separation", 8)
	hvb.add_child(kick_row)
	kick_row.add_child(UiThemeFactory.make_badge("6 GEOLOGICAL STRATA", Color("#2B1F17"), UiThemeFactory.ACCENT_COPPER, 10, 10, 3))
	kick_row.add_child(UiThemeFactory.make_badge("6 COIN LEVELS", Color("#2E2613"), UiThemeFactory.ACCENT_GOLD, 10, 10, 3))
	kick_row.add_child(UiThemeFactory.make_badge("8 SHOVEL TIERS", Color("#172B23"), UiThemeFactory.ACCENT_EMERALD, 10, 10, 3))
	kick_row.add_child(UiThemeFactory.make_badge("10 GALLERY CAPSULES", Color("#271C36"), UiThemeFactory.ACCENT_VIOLET, 10, 10, 3))

	var title_text: String = GameState.pack.game_title if GameState.pack != null else "Dig a Capsule"
	var sub_text: String = GameState.pack.game_subtitle if GameState.pack != null else "2D Physics Excavation • 10 Buried Gallery Capsules"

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
	pitch_lbl.text = "Carve down through shifting sand, tumbling boulders, and glowing strata with a physics shovel.\nCollect 6 levels of bouncing coins to upgrade your shovel and dig up 10 buried Gallery Capsules!"
	pitch_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pitch_lbl.add_theme_font_size_override("font_size", 13)
	pitch_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	hvb.add_child(pitch_lbl)

	# CTA Buttons Row
	var cta_row := HBoxContainer.new()
	cta_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cta_row.add_theme_constant_override("separation", 14)
	hvb.add_child(cta_row)

	_play_btn = Button.new()
	_play_btn.custom_minimum_size = Vector2(250.0, 48.0)
	_play_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.go_to_game()
	)
	cta_row.add_child(_play_btn)

	_gallery_btn = Button.new()
	_gallery_btn.custom_minimum_size = Vector2(230.0, 48.0)
	_gallery_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_open_gallery()
	)
	cta_row.add_child(_gallery_btn)

	# 4 Lifetime Telemetry Stat Cards
	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", 10)
	hvb.add_child(stats_row)

	_stat_total_pts = _make_stat_tile(stats_row, "TOTAL POINTS", UiThemeFactory.ACCENT_GOLD)
	_stat_depth = _make_stat_tile(stats_row, "DEEPEST SHAFT", UiThemeFactory.ACCENT_COPPER)
	_stat_shovel = _make_stat_tile(stats_row, "SHOVEL TIER", UiThemeFactory.ACCENT_EMERALD)
	_stat_capsules = _make_stat_tile(stats_row, "CAPSULES FOUND", UiThemeFactory.ACCENT_VIOLET)

	# 10-Capsule Gallery Preview Strip
	var strip_box := VBoxContainer.new()
	strip_box.add_theme_constant_override("separation", 7)
	hvb.add_child(strip_box)

	var strip_head := HBoxContainer.new()
	strip_box.add_child(strip_head)

	var strip_title := Label.new()
	strip_title.text = "BURIED CAPSULE COLLECTION"
	strip_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip_title.add_theme_font_size_override("font_size", 11)
	strip_title.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	strip_head.add_child(strip_title)

	_gallery_bar_lbl = Label.new()
	_gallery_bar_lbl.add_theme_font_size_override("font_size", 11)
	_gallery_bar_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	strip_head.add_child(_gallery_bar_lbl)

	_gallery_bar = ProgressBar.new()
	_gallery_bar.custom_minimum_size = Vector2(0.0, 7.0)
	_gallery_bar.min_value = 0.0
	_gallery_bar.max_value = float(GameState.get_gallery_count())
	UiThemeFactory.style_progress_bar(_gallery_bar, UiThemeFactory.ACCENT_GOLD, Color("#120E0C"), 999, UiThemeFactory.BORDER_SUBTLE)
	strip_box.add_child(_gallery_bar)

	var strip_row := HBoxContainer.new()
	strip_row.add_theme_constant_override("separation", 6)
	strip_box.add_child(strip_row)

	_strip_slots.clear()
	for i in range(GameState.get_gallery_count()):
		var data: GalleryImageData = GameState.get_gallery_data(i)
		var slot := PanelContainer.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.custom_minimum_size = Vector2(0.0, 52.0)
		slot.clip_contents = true
		strip_row.add_child(slot)

		var stack := Control.new()
		stack.set_anchors_preset(Control.PRESET_FULL_RECT)
		stack.clip_contents = true
		slot.add_child(stack)

		var tex := TextureRect.new()
		tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex.texture = GameState.get_gallery_texture(i)
		stack.add_child(tex)

		var lock_bg := ColorRect.new()
		lock_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		lock_bg.color = Color(0.08, 0.06, 0.05, 0.92)
		stack.add_child(lock_bg)

		var lock_lbl := Label.new()
		lock_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		lock_lbl.text = "#%02d\n%dm" % [i + 1, int(round(data.burial_depth_m))]
		lock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lock_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lock_lbl.add_theme_font_size_override("font_size", 10)
		lock_lbl.add_theme_color_override("font_color", data.accent_color)
		lock_bg.add_child(lock_lbl)

		var btn := Button.new()
		btn.set_anchors_preset(Control.PRESET_FULL_RECT)
		btn.flat = true
		var idx_copy: int = i
		btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			if GameState.is_capsule_unlocked(idx_copy):
				_open_gallery(idx_copy)
			else:
				_open_gallery()
		)
		stack.add_child(btn)

		_strip_slots.append({
			"slot": slot,
			"lock_bg": lock_bg,
			"accent": data.accent_color,
			"index": i,
		})

	# 3) Embedded Gallery Overlay & Settings Modal
	_gallery_overlay = GalleryOverlay.new()
	_gallery_overlay.setup(true, true)
	_gallery_overlay.visible = false
	_gallery_overlay.closed.connect(func() -> void:
		_home_layer.visible = true
		_refresh_home()
	)
	add_child(_gallery_overlay)

	_settings_modal = SettingsModal.new()
	_settings_modal.progress_reset.connect(_refresh_home)
	add_child(_settings_modal)


func _make_stat_tile(parent: HBoxContainer, title: String, accent: Color) -> Label:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color("#1A1411"), UiThemeFactory.BORDER_SUBTLE, 10, 1, 4, 10, 8)
	)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	card.add_child(vb)

	var cap := Label.new()
	cap.text = title
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_theme_font_size_override("font_size", 10)
	cap.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	vb.add_child(cap)

	var val := Label.new()
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.add_theme_font_size_override("font_size", 16)
	val.add_theme_color_override("font_color", accent)
	vb.add_child(val)
	return val


func _open_gallery(focus_idx: int = -1) -> void:
	_home_layer.visible = false
	_gallery_overlay.open_gallery(focus_idx)


func _refresh_home() -> void:
	var has_prog: bool = GameState.lifetime_points > 0.0 or GameState.get_unlocked_capsule_count() > 0
	_play_btn.text = "CONTINUE DIGGING [Enter]" if has_prog else "START DIGGING [Enter]"
	UiThemeFactory.style_primary_button(_play_btn, 12, 22, 11, 16, UiThemeFactory.ACCENT_GOLD, true)

	var found: int = GameState.get_unlocked_capsule_count()
	var total: int = GameState.get_gallery_count()
	var unseen: int = GameState.get_unseen_capsule_count()
	if unseen > 0:
		_gallery_btn.text = "GALLERY %d/%d (%d NEW)" % [found, total, unseen]
		UiThemeFactory.style_secondary_button(_gallery_btn, 12, 18, 11, 14, UiThemeFactory.ACCENT_GOLD, Color("#2E2417"))
	else:
		_gallery_btn.text = "CAPSULE GALLERY (%d/%d)" % [found, total]
		UiThemeFactory.style_secondary_button(_gallery_btn, 12, 18, 11, 14, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_CARD)

	_stat_total_pts.text = NumberFormatter.compact(GameState.lifetime_points)
	_stat_depth.text = "%.1fm" % GameState.deepest_depth_m
	_stat_shovel.text = "T%d • %s" % [GameState.shovel_tier + 1, str(GameState.get_shovel_tier_data()["name"]).split(" ")[0]]
	_stat_capsules.text = "%d / %d" % [found, total]

	_gallery_bar.max_value = float(total)
	_gallery_bar.value = float(found)
	_gallery_bar_lbl.text = "%d of %d Unearthed" % [found, total]

	for s in _strip_slots:
		var idx: int = int(s["index"])
		var is_open: bool = GameState.is_capsule_unlocked(idx)
		var slot: PanelContainer = s["slot"]
		var lock_bg: ColorRect = s["lock_bg"]
		var accent: Color = s["accent"]
		lock_bg.visible = not is_open
		var border_c: Color = accent if is_open else UiThemeFactory.BORDER_SUBTLE
		slot.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#120E0C"), border_c, 8, 2 if is_open else 1, 0, 0, 0))
