extends Node2D
## Main controller for Spiders Web.
## Manages the 4K-scalable arena, seamless tiled brick backdrop, corner webs,
## silk web weaving, bug spawning & catching, upgrades shop, audio, and responsive HUD.

const BUG_SCENE := preload("res://bug.tscn")
const BRICK_TILES_TEX := preload("res://Assets/BrickTiles.png")
const CORNER_WEB_TL_TEX := preload("res://Assets/webs/cornerweb_tl.png")
const CORNER_WEB_BL_TEX := preload("res://Assets/webs/cornerweb_bl.png")
const SPIDER_ICON_TEX := preload("res://tarantella.png")
const OPTIONS_MODAL_SCRIPT := preload("res://options_modal.gd")

const BASE_ANCHORS_PER_LEVEL := 8
const MAX_ANCHORS_PER_LEVEL := 14
const WEB_CATCH_DISTANCE := 20.0
const ANCHOR_CLICK_RADIUS := 20.0
const STRAND_SNIP_RADIUS := 12.0
const POINTS_PER_LEVEL := 300
const BONUS_BUG_SPAWN_INTERVAL := 8.5
const AUTO_COLLECT_INTERVALS: Array[float] = [3.0, 2.0, 1.2]
const AUTO_COLLECT_COSTS: Array[int] = [150, 200, 300]

const COST_CONNECTIONS := 50
const COST_ANCHOR := 100
const COST_BUG_VALUE := 75
const COST_BUG_SPEED := 60
const COST_MAX_BUGS := 80

const TOP_HUD_HEIGHT := 64.0
const BOTTOM_HUD_MARGIN := 52.0
const PLAYFIELD_SIDE_MARGIN := 68.0
const BRICK_PIXEL_SCALE := 4.0

# Scene nodes
@onready var music_player: AudioStreamPlayer = $MusicPlayer

# Background & decoration nodes (dynamically fitted to any viewport up to 4K+)
var _bg_brick_sprite: Sprite2D
var _bg_vignette_sprite: Sprite2D
var _corner_tl: Sprite2D
var _corner_tr: Sprite2D
var _corner_bl: Sprite2D
var _corner_br: Sprite2D

# Responsive playfield bounds in logical viewport coordinates
var _playfield_rect: Rect2 = Rect2(68.0, 88.0, 1144.0, 560.0)

# Anchor & web state (stored by normalized playfield coords & IDs for resize resilience)
var _next_anchor_id: int = 1
var _next_strand_id: int = 1
var _anchors: Array[Dictionary] = []
var _web_strands: Array[Dictionary] = []

var _is_dragging: bool = false
var _drag_anchor_id: int = -1
var _hovered_anchor_id: int = -1
var _hovered_strand_id: int = -1
var _max_connections_per_anchor: int = 3

# Placeable anchors
var _placeable_anchors_count: int = 0
var _is_placing_anchor: bool = false

# Bugs & timers
var _bugs: Array[WebBug] = []
var _bug_spawn_timer: float = 0.0
var _bug_spawn_interval: float = 2.0
var _bonus_bug_spawn_timer: float = 0.0

# Auto-collect
var _auto_collect_tier: int = 0  # 0 = off, 1..3 = active tiers
var _auto_collect_timer: float = 0.0

# Progression & upgrades
var _score: int = 0
var _total_score: int = 0
var _level: int = 1
var _level_progress: int = 0
var _bug_point_value: int = 10
var _bug_speed_multiplier: float = 1.0
var _max_bugs_on_screen: int = 5

# Transient visual FX (floating popups, silk burst particles, level banner)
var _floating_texts: Array[Dictionary] = []
var _particles: Array[Dictionary] = []
var _level_banner_text: String = ""
var _level_banner_timer: float = 0.0
var _toast_text: String = ""
var _toast_timer: float = 0.0

# UI & modal state
var _game_started: bool = false
var _shop_btn_highlight_state: int = -1
var _place_pin_btn_state: int = -1
var _last_auto_collect_tenths: int = -1
var _ui_layer: CanvasLayer
var _hud_root: Control
var _score_label: Label
var _level_label: Label
var _progress_bar: ProgressBar
var _progress_label: Label
var _trapped_label: Label
var _auto_collect_label: Label
var _place_pin_btn: Button
var _shop_btn: Button
var _fullscreen_btn: Button
var _options_btn: Button
var _status_label: Label

# Shop modal UI references
var _shop_overlay: Control
var _shop_panel: PanelContainer
var _shop_points_lbl: Label
var _btn_connections: Button
var _btn_anchor: Button
var _btn_bug_value: Button
var _btn_bug_speed: Button
var _btn_max_bugs: Button
var _btn_auto_collect: Button

# Start overlay & options modal
var _title_overlay: Control
var _title_card: PanelContainer
var _title_best_lbl: Label
var _options_modal: Control = null


func _ready() -> void:
	randomize()
	z_index = 1

	_setup_background()
	_setup_music()
	_setup_ui()

	get_viewport().size_changed.connect(_on_viewport_resized)
	DisplaySettings.display_changed.connect(_on_display_changed)
	DisplaySettings.audio_changed.connect(_sync_music_volume)
	DisplaySettings.track_changed.connect(_on_music_track_changed)

	_on_viewport_resized()
	_spawn_level_anchors()
	_set_gameplay_paused(true)
	_refresh_hud()


func _exit_tree() -> void:
	if DisplaySettings.display_changed.is_connected(_on_display_changed):
		DisplaySettings.display_changed.disconnect(_on_display_changed)
	if DisplaySettings.audio_changed.is_connected(_sync_music_volume):
		DisplaySettings.audio_changed.disconnect(_sync_music_volume)
	if DisplaySettings.track_changed.is_connected(_on_music_track_changed):
		DisplaySettings.track_changed.disconnect(_on_music_track_changed)


# ==============================================================================
# BACKGROUND, BRICK WALL TILE & VIEWPORT-PINNED CORNER WEBS
# ==============================================================================

func _setup_background() -> void:
	var tile_tex: ImageTexture = _build_seamless_brick_texture()

	_bg_brick_sprite = Sprite2D.new()
	_bg_brick_sprite.name = "TiledBrickWall"
	_bg_brick_sprite.z_index = -10
	_bg_brick_sprite.centered = false
	_bg_brick_sprite.texture = tile_tex
	_bg_brick_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bg_brick_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_bg_brick_sprite.region_enabled = true
	_bg_brick_sprite.scale = Vector2(BRICK_PIXEL_SCALE, BRICK_PIXEL_SCALE)
	add_child(_bg_brick_sprite)

	_bg_vignette_sprite = Sprite2D.new()
	_bg_vignette_sprite.name = "DungeonVignette"
	_bg_vignette_sprite.z_index = -5
	_bg_vignette_sprite.centered = false
	_bg_vignette_sprite.texture = _build_vignette_texture()
	_bg_vignette_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_bg_vignette_sprite)

	_corner_tl = _make_corner_web_sprite("CornerWebTL", CORNER_WEB_TL_TEX, false)
	_corner_tr = _make_corner_web_sprite("CornerWebTR", CORNER_WEB_TL_TEX, true)
	_corner_bl = _make_corner_web_sprite("CornerWebBL", CORNER_WEB_BL_TEX, false)
	_corner_br = _make_corner_web_sprite("CornerWebBR", CORNER_WEB_BL_TEX, true)


func _make_corner_web_sprite(node_name: String, tex: Texture2D, flip_x: bool) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.name = node_name
	sp.z_index = -3
	sp.centered = false
	sp.flip_h = flip_x
	sp.texture = tex
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sp.modulate = Color(0.88, 0.94, 1.0, 0.30)
	add_child(sp)
	return sp


func _build_seamless_brick_texture() -> ImageTexture:
	# Sample the authentic dark mossy stone brick palette directly from BrickTiles.png
	# and build a clean 20x12 seamless repeating tile (eliminating the spritesheet guide text).
	var mortar := Color(0.125, 0.133, 0.129, 1.0)
	var stone_light := Color(0.263, 0.294, 0.271, 1.0)
	var stone_moss := Color(0.204, 0.278, 0.208, 1.0)

	if BRICK_TILES_TEX != null:
		var src: Image = BRICK_TILES_TEX.get_image()
		if src != null and src.get_width() >= 4 and src.get_height() >= 4:
			mortar = src.get_pixel(0, 0)
			stone_light = src.get_pixel(1, 1)
			stone_moss = src.get_pixel(2, 1)

	var tile_w: int = 20
	var tile_h: int = 12
	var img: Image = Image.create_empty(tile_w, tile_h, false, Image.FORMAT_RGBA8)
	img.fill(mortar)

	# 4 brick courses across 12px height (each course = 1px mortar + 2px brick)
	for course in range(4):
		var y0: int = course * 3 + 1
		var x_offset: int = 0 if (course % 2 == 0) else 2
		for bx in range(4):
			var start_x: int = bx * 5 + x_offset
			for dy in range(2):
				for dx in range(4):
					var px: int = (start_x + dx) % tile_w
					var py: int = y0 + dy
					var is_light: bool = ((dx + dy + bx + course) % 2 == 0)
					var col: Color = stone_light if is_light else stone_moss
					# Subtle tonal variation so huge 4K walls feel rich rather than flat
					if (bx + course) % 3 == 0:
						col = col.darkened(0.08)
					img.set_pixel(px, py, col)

	return ImageTexture.create_from_image(img)


func _build_vignette_texture() -> ImageTexture:
	var size: int = 128
	var img: Image = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var half: float = float(size - 1) * 0.5
	for y in range(size):
		for x in range(size):
			var nx: float = (float(x) - half) / half
			var ny: float = (float(y) - half) / half
			var dist: float = clampf(Vector2(nx, ny).length() / 1.38, 0.0, 1.0)
			var alpha: float = lerpf(0.14, 0.58, dist * dist)
			img.set_pixel(x, y, Color(0.02, 0.03, 0.04, alpha))
	return ImageTexture.create_from_image(img)


func _on_viewport_resized() -> void:
	var vp: Vector2 = get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return

	# Tile seamless brick wall edge-to-edge across any resolution / aspect ratio (including 4K & 21:9)
	if _bg_brick_sprite != null:
		_bg_brick_sprite.position = Vector2.ZERO
		_bg_brick_sprite.region_rect = Rect2(
			0.0,
			0.0,
			ceilf(vp.x / BRICK_PIXEL_SCALE) + 2.0,
			ceilf(vp.y / BRICK_PIXEL_SCALE) + 2.0
		)

	# Stretch smooth radial dungeon vignette across entire viewport
	if _bg_vignette_sprite != null and _bg_vignette_sprite.texture != null:
		var vtex_size: Vector2 = _bg_vignette_sprite.texture.get_size()
		_bg_vignette_sprite.position = Vector2.ZERO
		_bg_vignette_sprite.scale = Vector2(vp.x / maxf(1.0, vtex_size.x), vp.y / maxf(1.0, vtex_size.y))

	# Pin all 4 decorative corner webs flush to viewport corners
	var target_web_h: float = clampf(minf(vp.x, vp.y) * 0.34, 150.0, 310.0)
	if _corner_tl != null and CORNER_WEB_TL_TEX != null:
		var s_tl: float = target_web_h / float(CORNER_WEB_TL_TEX.get_height())
		var w_tl: float = float(CORNER_WEB_TL_TEX.get_width()) * s_tl
		_corner_tl.scale = Vector2(s_tl, s_tl)
		_corner_tl.position = Vector2(0.0, 0.0)
		_corner_tr.scale = Vector2(s_tl, s_tl)
		_corner_tr.position = Vector2(vp.x - w_tl, 0.0)

	if _corner_bl != null and CORNER_WEB_BL_TEX != null:
		var s_bl: float = target_web_h / float(CORNER_WEB_BL_TEX.get_height())
		var w_bl: float = float(CORNER_WEB_BL_TEX.get_width()) * s_bl
		var h_bl: float = float(CORNER_WEB_BL_TEX.get_height()) * s_bl
		_corner_bl.scale = Vector2(s_bl, s_bl)
		_corner_bl.position = Vector2(0.0, vp.y - h_bl)
		_corner_br.scale = Vector2(s_bl, s_bl)
		_corner_br.position = Vector2(vp.x - w_bl, vp.y - h_bl)

	# Recompute safe playfield rectangle and smoothly re-project anchors & caught bugs
	var old_rect: Rect2 = _playfield_rect
	var side_m: float = clampf(vp.x * 0.055, 48.0, PLAYFIELD_SIDE_MARGIN)
	var top_m: float = TOP_HUD_HEIGHT + 28.0
	var bot_m: float = BOTTOM_HUD_MARGIN + 22.0
	_playfield_rect = Rect2(
		side_m,
		top_m,
		maxf(200.0, vp.x - side_m * 2.0),
		maxf(160.0, vp.y - top_m - bot_m)
	)

	_reproject_anchors()
	_reproject_bugs(old_rect)
	_update_modal_sizes()
	_update_fullscreen_button_text()
	queue_redraw()


func _reproject_anchors() -> void:
	for i in range(_anchors.size()):
		var norm: Vector2 = _anchors[i]["norm_pos"]
		_anchors[i]["pos"] = Vector2(
			_playfield_rect.position.x + norm.x * _playfield_rect.size.x,
			_playfield_rect.position.y + norm.y * _playfield_rect.size.y
		)


func _reproject_bugs(old_rect: Rect2) -> void:
	for bug in _bugs:
		if not is_instance_valid(bug):
			continue
		if bug.is_caught and bug.caught_strand_id != -1:
			var strand: Dictionary = _get_strand_by_id(bug.caught_strand_id)
			if not strand.is_empty():
				var p_a: Vector2 = _get_anchor_pos(int(strand["a"]))
				var p_b: Vector2 = _get_anchor_pos(int(strand["b"]))
				bug.position = p_a.lerp(p_b, bug.caught_strand_t)
				continue
		# Remap free-flying bugs proportionally only if playfield bounds actually changed
		if not old_rect.is_equal_approx(_playfield_rect) and old_rect.size.x > 1.0 and old_rect.size.y > 1.0:
			var rx: float = (bug.position.x - old_rect.position.x) / old_rect.size.x
			var ry: float = (bug.position.y - old_rect.position.y) / old_rect.size.y
			bug.position = Vector2(
				_playfield_rect.position.x + rx * _playfield_rect.size.x,
				_playfield_rect.position.y + ry * _playfield_rect.size.y
			)
			var tx: float = (bug.target.x - old_rect.position.x) / old_rect.size.x
			var ty: float = (bug.target.y - old_rect.position.y) / old_rect.size.y
			bug.target = Vector2(
				_playfield_rect.position.x + tx * _playfield_rect.size.x,
				_playfield_rect.position.y + ty * _playfield_rect.size.y
			)


func _on_display_changed() -> void:
	_update_fullscreen_button_text()
	call_deferred("_on_viewport_resized")


# ==============================================================================
# MUSIC & AUDIO
# ==============================================================================

func _setup_music() -> void:
	if music_player == null:
		return
	music_player.bus = &"Master"
	if not music_player.finished.is_connected(_on_music_finished):
		music_player.finished.connect(_on_music_finished)
	_load_selected_music_track()
	_sync_music_volume()


func _load_selected_music_track() -> void:
	if music_player == null:
		return
	var path: String = DisplaySettings.get_current_music_path()
	var stream: Resource = load(path)
	if stream is AudioStream:
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		music_player.stream = stream as AudioStream
		if DisplayServer.get_name() != "headless":
			music_player.play()


func _on_music_finished() -> void:
	if music_player != null and music_player.stream != null:
		music_player.play()


func _on_music_track_changed(_track_index: int) -> void:
	_load_selected_music_track()
	_sync_music_volume()


func _sync_music_volume() -> void:
	DisplaySettings.apply_volume_to_player(music_player, DisplaySettings.music_volume)


# ==============================================================================
# RESPONSIVE HUD, SHOP MODAL & START OVERLAY
# ==============================================================================

func _setup_ui() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.name = "UILayer"
	_ui_layer.layer = 10
	add_child(_ui_layer)

	_hud_root = Control.new()
	_hud_root.name = "HUDRoot"
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_hud_root)

	_build_top_hud()
	_build_bottom_status_bar()
	_build_shop_modal()
	_build_title_overlay()


func _build_top_hud() -> void:
	var top_bar := PanelContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_bottom = TOP_HUD_HEIGHT
	top_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	top_bar.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_HUD, UiTheme.BORDER_SLATE, 0, 1, 6, 16, 8
	))
	_hud_root.add_child(top_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	top_bar.add_child(hbox)

	# Spider emblem
	var icon_rect := TextureRect.new()
	icon_rect.texture = SPIDER_ICON_TEX
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_rect.custom_minimum_size = Vector2(32, 32)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hbox.add_child(icon_rect)

	# Level + Progress Bar block
	var level_v := VBoxContainer.new()
	level_v.add_theme_constant_override("separation", 3)
	level_v.custom_minimum_size = Vector2(138, 0)
	hbox.add_child(level_v)

	var level_hdr := HBoxContainer.new()
	level_v.add_child(level_hdr)

	_level_label = UiTheme.make_label("LV 1", 15, UiTheme.ACCENT_PURPLE, true)
	_level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_hdr.add_child(_level_label)

	_progress_label = UiTheme.make_label("0 / 300", 12, UiTheme.TEXT_SOFT)
	level_hdr.add_child(_progress_label)

	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = float(POINTS_PER_LEVEL)
	_progress_bar.value = 0.0
	_progress_bar.show_percentage = false
	_progress_bar.custom_minimum_size = Vector2(134, 10)
	var bg_bar := StyleBoxFlat.new()
	bg_bar.bg_color = Color(0.06, 0.08, 0.10, 0.95)
	bg_bar.set_corner_radius_all(5)
	var fill_bar := StyleBoxFlat.new()
	fill_bar.bg_color = UiTheme.ACCENT_PURPLE
	fill_bar.set_corner_radius_all(5)
	_progress_bar.add_theme_stylebox_override("background", bg_bar)
	_progress_bar.add_theme_stylebox_override("fill", fill_bar)
	level_v.add_child(_progress_bar)

	# Points pill
	var pts_panel := PanelContainer.new()
	pts_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_CARD, UiTheme.BORDER_GOLD, 8, 1, 0, 10, 5
	))
	hbox.add_child(pts_panel)
	_score_label = UiTheme.make_label("Pts: 0", 16, UiTheme.ACCENT_GOLD, true)
	pts_panel.add_child(_score_label)

	# Trapped & Auto-Collect readout
	_trapped_label = UiTheme.make_label("Trapped: 0", 13, UiTheme.ACCENT_EMERALD)
	hbox.add_child(_trapped_label)

	_auto_collect_label = UiTheme.make_label("Auto: OFF", 13, UiTheme.ACCENT_CYAN)
	_auto_collect_label.visible = false
	hbox.add_child(_auto_collect_label)

	# Flexible spacer pushes action buttons cleanly to the right edge at every aspect ratio
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(spacer)

	# Banked placeable anchor button (shown when player owns pins)
	_place_pin_btn = Button.new()
	_place_pin_btn.text = "PIN (0)"
	_place_pin_btn.visible = false
	UiTheme.style_button(_place_pin_btn, UiTheme.ACCENT_EMERALD, 13, true, 8, 10, 6)
	_place_pin_btn.pressed.connect(_on_toggle_place_anchor_pressed)
	hbox.add_child(_place_pin_btn)

	# Shop button
	_shop_btn = Button.new()
	_shop_btn.text = "SHOP [S]"
	_shop_btn.custom_minimum_size = Vector2(92, 36)
	UiTheme.style_button(_shop_btn, UiTheme.BORDER_PURPLE, 13, true, 8, 12, 6)
	_shop_btn.pressed.connect(_on_shop_button_pressed)
	hbox.add_child(_shop_btn)

	# Fullscreen toggle button
	_fullscreen_btn = Button.new()
	_fullscreen_btn.text = "FULLSCREEN"
	_fullscreen_btn.tooltip_text = "Toggle Fullscreen (F11 / Alt+Enter)"
	_fullscreen_btn.custom_minimum_size = Vector2(88, 36)
	UiTheme.style_button(_fullscreen_btn, UiTheme.BORDER_SLATE, 13, false, 8, 10, 6)
	_fullscreen_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		DisplaySettings.toggle_fullscreen()
	)
	hbox.add_child(_fullscreen_btn)

	# Options button
	_options_btn = Button.new()
	_options_btn.text = "OPTIONS"
	_options_btn.tooltip_text = "Display, 4K Resolution & Audio Settings (Esc)"
	_options_btn.custom_minimum_size = Vector2(86, 36)
	UiTheme.style_button(_options_btn, UiTheme.BORDER_SLATE, 13, false, 8, 10, 6)
	_options_btn.pressed.connect(_on_options_button_pressed)
	hbox.add_child(_options_btn)


func _build_bottom_status_bar() -> void:
	var bottom_margin := MarginContainer.new()
	bottom_margin.anchor_left = 0.0
	bottom_margin.anchor_right = 1.0
	bottom_margin.anchor_top = 1.0
	bottom_margin.anchor_bottom = 1.0
	bottom_margin.offset_top = -46.0
	bottom_margin.offset_bottom = -8.0
	bottom_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(bottom_margin)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_margin.add_child(center)

	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.06, 0.08, 0.10, 0.80), UiTheme.BORDER_SLATE, 16, 1, 0, 18, 5
	))
	center.add_child(pill)

	_status_label = UiTheme.make_label(
		"Drag between two pins to weave silk  •  Click trapped bugs to collect  •  Right-Click strand to snip",
		13, UiTheme.TEXT_SOFT
	)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill.add_child(_status_label)


func _build_shop_modal() -> void:
	_shop_overlay = Control.new()
	_shop_overlay.name = "ShopOverlay"
	_shop_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shop_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_shop_overlay.visible = false
	_hud_root.add_child(_shop_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.04, 0.76)
	_shop_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shop_overlay.add_child(center)

	_shop_panel = PanelContainer.new()
	_shop_panel.custom_minimum_size = Vector2(540, 560)
	_shop_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_PANEL, UiTheme.BORDER_GOLD, 14, 2, 16, 22, 18
	))
	center.add_child(_shop_panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	_shop_panel.add_child(root_v)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	root_v.add_child(hdr)

	var title := UiTheme.make_label("WEB UPGRADE SHOP", 22, UiTheme.ACCENT_GOLD, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	_shop_points_lbl = UiTheme.make_label("Points: 0", 16, UiTheme.ACCENT_EMERALD, true)
	hdr.add_child(_shop_points_lbl)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	close_btn.custom_minimum_size = Vector2(92, 36)
	UiTheme.style_button(close_btn, UiTheme.BORDER_SLATE, 13, false)
	close_btn.pressed.connect(_close_shop)
	hdr.add_child(close_btn)

	# Scrollable upgrade buttons so modal never clips on small windows or high UI scale
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 9)
	scroll.add_child(list)

	_btn_connections = _create_shop_button(list, _on_buy_connections)
	_btn_anchor = _create_shop_button(list, _on_buy_anchor)
	_btn_bug_value = _create_shop_button(list, _on_buy_bug_value)
	_btn_bug_speed = _create_shop_button(list, _on_buy_bug_speed)
	_btn_max_bugs = _create_shop_button(list, _on_buy_max_bugs)
	_btn_auto_collect = _create_shop_button(list, _on_buy_auto_collect)

	var tip := UiTheme.make_label(
		"Tip: Spending points never reduces your Level progress bar!",
		12, UiTheme.TEXT_MUTED
	)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_v.add_child(tip)


func _create_shop_button(parent: VBoxContainer, callback: Callable) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 62)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	UiTheme.style_button(btn, UiTheme.BORDER_PURPLE, 14, false, 10, 16, 10)
	btn.pressed.connect(callback)
	parent.add_child(btn)
	return btn


func _build_title_overlay() -> void:
	_title_overlay = Control.new()
	_title_overlay.name = "TitleOverlay"
	_title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_root.add_child(_title_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.04, 0.64)
	_title_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_overlay.add_child(center)

	_title_card = PanelContainer.new()
	_title_card.custom_minimum_size = Vector2(460, 420)
	_title_card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_PANEL, UiTheme.BORDER_PURPLE, 18, 2, 20, 32, 28
	))
	center.add_child(_title_card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_card.add_child(v)

	# Mascot icon
	var mascot_center := CenterContainer.new()
	v.add_child(mascot_center)
	var mascot := TextureRect.new()
	mascot.texture = SPIDER_ICON_TEX
	mascot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mascot.custom_minimum_size = Vector2(72, 72)
	mascot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mascot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mascot_center.add_child(mascot)

	var title := UiTheme.make_label("SPIDERS WEB", 38, UiTheme.TEXT_PRIMARY, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	var subtitle := UiTheme.make_label(
		"Spin silk between pins, trap scurrying bugs & golden beetles,\nand upgrade your web across endless dungeon levels.",
		14, UiTheme.TEXT_SOFT
	)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(subtitle)

	_title_best_lbl = UiTheme.make_label("", 13, UiTheme.ACCENT_GOLD)
	_title_best_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_title_best_lbl)

	var play_btn := Button.new()
	play_btn.text = "PLAY"
	play_btn.custom_minimum_size = Vector2(0, 50)
	UiTheme.style_button(play_btn, UiTheme.ACCENT_PURPLE, 18, true, 10, 16, 10)
	play_btn.pressed.connect(_on_play_pressed)
	v.add_child(play_btn)

	var opt_btn := Button.new()
	opt_btn.text = "OPTIONS & 4K DISPLAY"
	opt_btn.custom_minimum_size = Vector2(0, 44)
	UiTheme.style_button(opt_btn, UiTheme.BORDER_GOLD, 15, false, 10, 14, 8)
	opt_btn.pressed.connect(_on_options_button_pressed)
	v.add_child(opt_btn)

	if not OS.has_feature("web"):
		var quit_btn := Button.new()
		quit_btn.text = "QUIT"
		quit_btn.custom_minimum_size = Vector2(0, 40)
		UiTheme.style_button(quit_btn, UiTheme.BORDER_SLATE, 14, false, 10, 14, 6)
		quit_btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			get_tree().quit()
		)
		v.add_child(quit_btn)

	var fs_hint := UiTheme.make_label("Press F11 or Alt+Enter anytime for 4K Fullscreen", 12, UiTheme.TEXT_MUTED)
	fs_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(fs_hint)

	_refresh_title_best()


func _refresh_title_best() -> void:
	if _title_best_lbl == null:
		return
	if DisplaySettings.best_score > 0 or DisplaySettings.best_level > 1:
		_title_best_lbl.text = "Best Record: Level %d  •  %d Total Points" % [
			DisplaySettings.best_level, DisplaySettings.best_score
		]
		_title_best_lbl.visible = true
	else:
		_title_best_lbl.visible = false


func _update_modal_sizes() -> void:
	var vp: Vector2 = get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	if _shop_panel != null:
		var max_w: float = maxf(340.0, vp.x - 40.0)
		var max_h: float = maxf(320.0, vp.y - 40.0)
		_shop_panel.custom_minimum_size = Vector2(
			clampf(vp.x * 0.46, minf(500.0, max_w), minf(600.0, max_w)),
			clampf(vp.y * 0.82, minf(480.0, max_h), minf(620.0, max_h))
		)
	if _title_card != null:
		var max_w: float = maxf(340.0, vp.x - 48.0)
		_title_card.custom_minimum_size = Vector2(
			clampf(vp.x * 0.40, minf(440.0, max_w), minf(520.0, max_w)),
			0.0
		)


func _update_fullscreen_button_text() -> void:
	if _fullscreen_btn == null:
		return
	var mode: int = DisplaySettings.get_synced_display_mode()
	var is_fs: bool = (mode != DisplaySettings.DisplayMode.WINDOWED)
	var compact: bool = get_viewport_rect().size.x < 1040.0
	if compact:
		_fullscreen_btn.text = "WIN" if is_fs else "FS"
		_fullscreen_btn.custom_minimum_size = Vector2(52, 36)
	else:
		_fullscreen_btn.text = "WINDOWED" if is_fs else "FULLSCREEN"
		_fullscreen_btn.custom_minimum_size = Vector2(104, 36)


# ==============================================================================
# MODAL & FLOW CONTROLS
# ==============================================================================

func _is_gameplay_blocked() -> bool:
	return (not _game_started) or _shop_overlay.visible or is_instance_valid(_options_modal)


func _set_gameplay_paused(paused: bool) -> void:
	for bug in _bugs:
		if is_instance_valid(bug):
			bug.is_paused = paused


func _on_play_pressed() -> void:
	SfxPlayer.play_ui_click()
	_game_started = true
	_title_overlay.visible = false
	_set_gameplay_paused(false)
	_refresh_hud()


func _on_shop_button_pressed() -> void:
	if not _game_started:
		return
	SfxPlayer.play_ui_click()
	if _shop_overlay.visible:
		_close_shop()
	else:
		_cancel_active_actions()
		_shop_overlay.visible = true
		_set_gameplay_paused(true)
		_update_shop_buttons()


func _close_shop() -> void:
	if not _shop_overlay.visible:
		return
	SfxPlayer.play_ui_click()
	_shop_overlay.visible = false
	_set_gameplay_paused(_is_gameplay_blocked())
	_refresh_hud()


func _on_options_button_pressed() -> void:
	SfxPlayer.play_ui_click()
	if is_instance_valid(_options_modal):
		return
	_cancel_active_actions()
	if _shop_overlay.visible:
		_shop_overlay.visible = false

	var modal: OptionsModal = OPTIONS_MODAL_SCRIPT.new()
	modal.show_restart_button = _game_started
	modal.closed.connect(_on_options_closed)
	modal.restart_requested.connect(_restart_game)
	_hud_root.add_child(modal)
	_options_modal = modal
	_set_gameplay_paused(true)


func _on_options_closed() -> void:
	_options_modal = null
	_set_gameplay_paused(_is_gameplay_blocked())
	_refresh_hud()


func _restart_game() -> void:
	_cancel_active_actions()
	for bug in _bugs:
		if is_instance_valid(bug):
			bug.queue_free()
	_bugs.clear()
	_web_strands.clear()
	_floating_texts.clear()
	_particles.clear()

	_score = 0
	_total_score = 0
	_level = 1
	_level_progress = 0
	_max_connections_per_anchor = 3
	_placeable_anchors_count = 0
	_bug_point_value = 10
	_bug_speed_multiplier = 1.0
	_max_bugs_on_screen = 5
	_auto_collect_tier = 0
	_auto_collect_timer = 0.0
	_last_auto_collect_tenths = -1
	_bug_spawn_timer = 0.0
	_bug_spawn_interval = 2.0
	_bonus_bug_spawn_timer = 0.0

	_spawn_level_anchors()
	_show_toast("Run reset — fresh dungeon!", 2.5)
	_refresh_hud()
	queue_redraw()


func _cancel_active_actions() -> void:
	_is_dragging = false
	_drag_anchor_id = -1
	_is_placing_anchor = false
	queue_redraw()


# ==============================================================================
# SHOP UPGRADES
# ==============================================================================

func _get_auto_collect_interval() -> float:
	if _auto_collect_tier <= 0:
		return 0.0
	var idx: int = clampi(_auto_collect_tier - 1, 0, AUTO_COLLECT_INTERVALS.size() - 1)
	return AUTO_COLLECT_INTERVALS[idx]


func _get_next_auto_collect_cost() -> int:
	if _auto_collect_tier >= AUTO_COLLECT_COSTS.size():
		return -1
	return AUTO_COLLECT_COSTS[_auto_collect_tier]


func _can_afford_any_upgrade() -> bool:
	if _score >= COST_CONNECTIONS or _score >= COST_BUG_SPEED or _score >= COST_BUG_VALUE or _score >= COST_MAX_BUGS or _score >= COST_ANCHOR:
		return true
	var ac_cost: int = _get_next_auto_collect_cost()
	return ac_cost > 0 and _score >= ac_cost


func _on_buy_connections() -> void:
	if _score < COST_CONNECTIONS:
		SfxPlayer.play_error()
		return
	_score -= COST_CONNECTIONS
	_max_connections_per_anchor += 1
	SfxPlayer.play_shop_buy()
	_show_toast("Max Web Connections per pin increased to %d!" % _max_connections_per_anchor, 2.4)
	_update_shop_buttons()
	_refresh_hud()
	queue_redraw()


func _on_buy_anchor() -> void:
	if _score < COST_ANCHOR:
		SfxPlayer.play_error()
		return
	_score -= COST_ANCHOR
	_placeable_anchors_count += 1
	SfxPlayer.play_shop_buy()
	_shop_overlay.visible = false
	_is_placing_anchor = true
	_set_gameplay_paused(false)
	_show_toast("Left-click in the arena to place your new anchor pin (Right-Click to bank)", 3.0)
	_refresh_hud()
	queue_redraw()


func _on_toggle_place_anchor_pressed() -> void:
	if not _game_started or _placeable_anchors_count <= 0:
		return
	SfxPlayer.play_ui_click()
	_is_dragging = false
	_drag_anchor_id = -1
	_is_placing_anchor = not _is_placing_anchor
	_refresh_hud()
	queue_redraw()


func _on_buy_bug_value() -> void:
	if _score < COST_BUG_VALUE:
		SfxPlayer.play_error()
		return
	_score -= COST_BUG_VALUE
	_bug_point_value += 5
	SfxPlayer.play_shop_buy()
	_show_toast("Bug Point Value upgraded to %d pts!" % _bug_point_value, 2.4)
	_update_shop_buttons()
	_refresh_hud()


func _on_buy_bug_speed() -> void:
	if _score < COST_BUG_SPEED:
		SfxPlayer.play_error()
		return
	_score -= COST_BUG_SPEED
	_bug_speed_multiplier = snappedf(_bug_speed_multiplier + 0.2, 0.1)
	_bug_spawn_interval = maxf(0.65, 2.0 / sqrt(_bug_speed_multiplier))
	SfxPlayer.play_shop_buy()
	_show_toast("Bug Speed increased to %.1fx!" % _bug_speed_multiplier, 2.4)
	_update_shop_buttons()
	_refresh_hud()


func _on_buy_max_bugs() -> void:
	if _score < COST_MAX_BUGS:
		SfxPlayer.play_error()
		return
	_score -= COST_MAX_BUGS
	_max_bugs_on_screen += 2
	SfxPlayer.play_shop_buy()
	_show_toast("Max Bugs on screen increased to %d!" % _max_bugs_on_screen, 2.4)
	_update_shop_buttons()
	_refresh_hud()


func _on_buy_auto_collect() -> void:
	var cost: int = _get_next_auto_collect_cost()
	if cost <= 0 or _score < cost:
		SfxPlayer.play_error()
		return
	_score -= cost
	_auto_collect_tier += 1
	_auto_collect_timer = 0.0
	SfxPlayer.play_shop_buy()
	_show_toast("Auto-Collect active every %.1fs!" % _get_auto_collect_interval(), 2.6)
	_update_shop_buttons()
	_refresh_hud()


func _update_shop_buttons() -> void:
	if _shop_points_lbl != null:
		_shop_points_lbl.text = "Points: %d" % _score

	_set_shop_btn_state(
		_btn_connections,
		"Increase Web Connections (+1 per pin)\nCost: %d pts  •  Current Max: %d" % [COST_CONNECTIONS, _max_connections_per_anchor],
		_score >= COST_CONNECTIONS
	)
	_set_shop_btn_state(
		_btn_anchor,
		"Buy Placeable Anchor Pin\nCost: %d pts  •  Banked Pins: %d" % [COST_ANCHOR, _placeable_anchors_count],
		_score >= COST_ANCHOR
	)
	_set_shop_btn_state(
		_btn_bug_value,
		"Increase Bug Point Value (+5 pts)\nCost: %d pts  •  Current Value: %d pts" % [COST_BUG_VALUE, _bug_point_value],
		_score >= COST_BUG_VALUE
	)
	_set_shop_btn_state(
		_btn_bug_speed,
		"Increase Bug Activity (+20% Speed & Spawns)\nCost: %d pts  •  Multiplier: %.1fx" % [COST_BUG_SPEED, _bug_speed_multiplier],
		_score >= COST_BUG_SPEED
	)
	_set_shop_btn_state(
		_btn_max_bugs,
		"Increase Max Bugs On Screen (+2 max)\nCost: %d pts  •  Current Cap: %d" % [COST_MAX_BUGS, _max_bugs_on_screen],
		_score >= COST_MAX_BUGS
	)

	var ac_cost: int = _get_next_auto_collect_cost()
	if ac_cost <= 0:
		_set_shop_btn_state(
			_btn_auto_collect,
			"Auto-Collect Timer: MAX TIER\nCollects trapped bugs every %.1fs" % _get_auto_collect_interval(),
			false,
			true
		)
	elif _auto_collect_tier == 0:
		_set_shop_btn_state(
			_btn_auto_collect,
			"Enable Auto-Collect Timer (Every %.1fs)\nCost: %d pts" % [AUTO_COLLECT_INTERVALS[0], ac_cost],
			_score >= ac_cost
		)
	else:
		var next_interval: float = AUTO_COLLECT_INTERVALS[_auto_collect_tier]
		_set_shop_btn_state(
			_btn_auto_collect,
			"Upgrade Auto-Collect Speed (%.1fs → %.1fs)\nCost: %d pts" % [_get_auto_collect_interval(), next_interval, ac_cost],
			_score >= ac_cost
		)


func _set_shop_btn_state(btn: Button, label_text: String, affordable: bool, maxed: bool = false) -> void:
	if btn == null:
		return
	btn.text = label_text
	btn.disabled = not affordable
	if maxed:
		UiTheme.style_button(btn, UiTheme.ACCENT_CYAN, 14, false, 10, 16, 10)
	elif affordable:
		UiTheme.style_button(btn, UiTheme.ACCENT_EMERALD, 14, true, 10, 16, 10)
	else:
		UiTheme.style_button(btn, UiTheme.BORDER_SLATE, 14, false, 10, 16, 10)


# ==============================================================================
# HUD REFRESH & TOASTS
# ==============================================================================

func _show_toast(msg: String, duration: float = 2.4) -> void:
	_toast_text = msg
	_toast_timer = duration
	_refresh_status_bar()


func _refresh_hud() -> void:
	if _score_label == null:
		return

	var target_pts: int = _get_level_target()
	_score_label.text = "Pts: %d" % _score
	_level_label.text = "LV %d" % _level
	_progress_label.text = "%d / %d" % [mini(_level_progress, target_pts), target_pts]
	_progress_bar.max_value = float(target_pts)
	_progress_bar.value = float(mini(_level_progress, target_pts))

	var trapped_count: int = 0
	for bug in _bugs:
		if is_instance_valid(bug) and bug.is_caught:
			trapped_count += 1
	_trapped_label.text = "Trapped: %d" % trapped_count

	if _auto_collect_tier > 0:
		var remain: float = maxf(0.0, _get_auto_collect_interval() - _auto_collect_timer)
		_auto_collect_label.text = "Auto: %.1fs" % remain
		_auto_collect_label.visible = true
	else:
		_auto_collect_label.visible = false

	if _place_pin_btn != null:
		_place_pin_btn.visible = _placeable_anchors_count > 0
		var next_pin_state: int = 1 if _is_placing_anchor else 0
		_place_pin_btn.text = ("CANCEL (%d)" if _is_placing_anchor else "PIN (%d)") % _placeable_anchors_count
		if next_pin_state != _place_pin_btn_state:
			_place_pin_btn_state = next_pin_state
			UiTheme.style_button(
				_place_pin_btn,
				UiTheme.ACCENT_GOLD if _is_placing_anchor else UiTheme.ACCENT_EMERALD,
				13, true, 8, 10, 6
			)

	if _shop_btn != null:
		var can_afford: bool = _can_afford_any_upgrade()
		var next_shop_state: int = 1 if can_afford else 0
		_shop_btn.text = "SHOP ★ [S]" if can_afford else "SHOP [S]"
		if next_shop_state != _shop_btn_highlight_state:
			_shop_btn_highlight_state = next_shop_state
			UiTheme.style_button(
				_shop_btn,
				UiTheme.BORDER_GOLD if can_afford else UiTheme.BORDER_PURPLE,
				13, true, 8, 12, 6
			)

	_refresh_status_bar()


func _refresh_status_bar() -> void:
	if _status_label == null:
		return
	if _toast_timer > 0.0 and not _toast_text.is_empty():
		_status_label.text = _toast_text
		_status_label.add_theme_color_override("font_color", UiTheme.ACCENT_GOLD)
	elif _is_placing_anchor:
		_status_label.text = "PIN PLACEMENT MODE — Left-Click inside arena to place pin  •  Right-Click or Esc to cancel"
		_status_label.add_theme_color_override("font_color", UiTheme.ACCENT_EMERALD)
	elif _is_dragging:
		_status_label.text = "Release on another pin to connect silk  •  Right-Click to cancel"
		_status_label.add_theme_color_override("font_color", UiTheme.ACCENT_CYAN)
	elif _web_strands.is_empty():
		_status_label.text = "Drag from one pin to another to spin your first silk strand  •  Click trapped bugs to score!"
		_status_label.add_theme_color_override("font_color", UiTheme.TEXT_PRIMARY)
	else:
		_status_label.text = "Drag pin-to-pin to weave  •  Click trapped bugs  •  Right-Click strand to snip  •  S = Shop  •  F11 = Fullscreen"
		_status_label.add_theme_color_override("font_color", UiTheme.TEXT_SOFT)


# ==============================================================================
# ANCHORS & WEB STRAND HELPERS
# ==============================================================================

func _spawn_level_anchors() -> void:
	_anchors.clear()
	_web_strands.clear()
	_is_dragging = false
	_drag_anchor_id = -1
	_hovered_anchor_id = -1
	_hovered_strand_id = -1

	var count: int = mini(BASE_ANCHORS_PER_LEVEL + floori(float(_level - 1) * 0.5), MAX_ANCHORS_PER_LEVEL)
	var min_dist: float = clampf(minf(_playfield_rect.size.x, _playfield_rect.size.y) * 0.19, 85.0, 140.0)

	for _i in range(count):
		var chosen_norm := Vector2(randf_range(0.05, 0.95), randf_range(0.06, 0.94))
		var best_norm: Vector2 = chosen_norm
		var best_min_d: float = -1.0

		for _attempt in range(32):
			var cand_norm := Vector2(randf_range(0.05, 0.95), randf_range(0.06, 0.94))
			var cand_pos := Vector2(
				_playfield_rect.position.x + cand_norm.x * _playfield_rect.size.x,
				_playfield_rect.position.y + cand_norm.y * _playfield_rect.size.y
			)
			var nearest: float = INF
			for existing in _anchors:
				var d: float = cand_pos.distance_to(existing["pos"])
				if d < nearest:
					nearest = d
			if nearest >= min_dist:
				best_norm = cand_norm
				break
			if nearest > best_min_d:
				best_min_d = nearest
				best_norm = cand_norm

		_add_anchor_from_norm(best_norm, false)


func _add_anchor_from_norm(norm_pos: Vector2, is_placed: bool) -> int:
	var clamped := Vector2(clampf(norm_pos.x, 0.02, 0.98), clampf(norm_pos.y, 0.02, 0.98))
	var pos := Vector2(
		_playfield_rect.position.x + clamped.x * _playfield_rect.size.x,
		_playfield_rect.position.y + clamped.y * _playfield_rect.size.y
	)
	var aid: int = _next_anchor_id
	_next_anchor_id += 1
	_anchors.append({
		"id": aid,
		"norm_pos": clamped,
		"pos": pos,
		"connections": 0,
		"is_placed": is_placed,
	})
	return aid


func _get_anchor_index(aid: int) -> int:
	for i in range(_anchors.size()):
		if int(_anchors[i]["id"]) == aid:
			return i
	return -1


func _get_anchor_pos(aid: int) -> Vector2:
	var idx: int = _get_anchor_index(aid)
	if idx == -1:
		return Vector2.ZERO
	return _anchors[idx]["pos"]


func _get_strand_by_id(sid: int) -> Dictionary:
	for s in _web_strands:
		if int(s["id"]) == sid:
			return s
	return {}


func _strand_exists(aid_a: int, aid_b: int) -> bool:
	for s in _web_strands:
		var sa: int = int(s["a"])
		var sb: int = int(s["b"])
		if (sa == aid_a and sb == aid_b) or (sa == aid_b and sb == aid_a):
			return true
	return false


func _find_anchor_at(world_pos: Vector2) -> int:
	var best_id: int = -1
	var best_dist: float = ANCHOR_CLICK_RADIUS
	for a in _anchors:
		var d: float = (a["pos"] as Vector2).distance_to(world_pos)
		if d < best_dist:
			best_dist = d
			best_id = int(a["id"])
	return best_id


func _find_strand_at(world_pos: Vector2) -> int:
	var best_id: int = -1
	var best_dist: float = STRAND_SNIP_RADIUS
	for s in _web_strands:
		var p_a: Vector2 = _get_anchor_pos(int(s["a"]))
		var p_b: Vector2 = _get_anchor_pos(int(s["b"]))
		var res: Vector2 = _point_to_segment_info(world_pos, p_a, p_b)
		if res.x < best_dist:
			best_dist = res.x
			best_id = int(s["id"])
	return best_id


func _try_connect_anchors(aid_a: int, aid_b: int) -> bool:
	if aid_a == aid_b:
		return false
	var idx_a: int = _get_anchor_index(aid_a)
	var idx_b: int = _get_anchor_index(aid_b)
	if idx_a == -1 or idx_b == -1:
		return false
	if _strand_exists(aid_a, aid_b):
		SfxPlayer.play_error()
		_show_toast("Those two pins are already connected!", 1.8)
		return false
	if int(_anchors[idx_a]["connections"]) >= _max_connections_per_anchor or int(_anchors[idx_b]["connections"]) >= _max_connections_per_anchor:
		SfxPlayer.play_error()
		_show_toast("Anchor pin is at max web connections! Upgrade in Shop.", 2.2)
		return false

	var sid: int = _next_strand_id
	_next_strand_id += 1
	_web_strands.append({
		"id": sid,
		"a": aid_a,
		"b": aid_b,
		"twang": 1.0,
		"catch_flash": 0.0,
	})
	_anchors[idx_a]["connections"] = int(_anchors[idx_a]["connections"]) + 1
	_anchors[idx_b]["connections"] = int(_anchors[idx_b]["connections"]) + 1

	var p_a: Vector2 = _anchors[idx_a]["pos"]
	var p_b: Vector2 = _anchors[idx_b]["pos"]
	var diag: float = maxf(1.0, _playfield_rect.size.length())
	SfxPlayer.play_web_connect(p_a.distance_to(p_b) / diag)
	_spawn_silk_burst(p_a.lerp(p_b, 0.5), Color(0.92, 0.96, 1.0), 6)
	_refresh_status_bar()
	return true


func _snip_strand(sid: int) -> void:
	for i in range(_web_strands.size()):
		if int(_web_strands[i]["id"]) == sid:
			var s: Dictionary = _web_strands[i]
			var idx_a: int = _get_anchor_index(int(s["a"]))
			var idx_b: int = _get_anchor_index(int(s["b"]))
			var mid: Vector2 = Vector2.ZERO
			if idx_a != -1 and idx_b != -1:
				mid = (_anchors[idx_a]["pos"] as Vector2).lerp(_anchors[idx_b]["pos"], 0.5)
			if idx_a != -1:
				_anchors[idx_a]["connections"] = maxi(0, int(_anchors[idx_a]["connections"]) - 1)
			if idx_b != -1:
				_anchors[idx_b]["connections"] = maxi(0, int(_anchors[idx_b]["connections"]) - 1)

			# Release any bug still attached to the snipped strand
			for bug in _bugs:
				if is_instance_valid(bug) and bug.is_caught and bug.caught_strand_id == sid:
					bug.is_caught = false
					bug.caught_strand_id = -1
					bug.speed = randf_range(105.0, 145.0) * _bug_speed_multiplier

			_web_strands.remove_at(i)
			SfxPlayer.play_web_snip()
			_spawn_silk_burst(mid, Color(0.85, 0.90, 0.95), 7)
			_show_toast("Snipped silk strand — pin connections freed!", 1.8)
			_refresh_hud()
			queue_redraw()
			return


# ==============================================================================
# INPUT HANDLING (_unhandled_input prevents clicks leaking through HUD & Modals)
# ==============================================================================

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if _shop_overlay.visible:
				_close_shop()
				get_viewport().set_input_as_handled()
				return
			if _is_placing_anchor or _is_dragging:
				SfxPlayer.play_ui_click()
				_cancel_active_actions()
				_refresh_hud()
				get_viewport().set_input_as_handled()
				return
			if not is_instance_valid(_options_modal):
				_on_options_button_pressed()
				get_viewport().set_input_as_handled()
				return

		if event.keycode == KEY_S and _game_started and not is_instance_valid(_options_modal):
			_on_shop_button_pressed()
			get_viewport().set_input_as_handled()
			return

	if _is_gameplay_blocked():
		return

	var mouse_pos: Vector2 = get_local_mouse_position()

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			if _is_placing_anchor or _is_dragging:
				SfxPlayer.play_ui_click()
				_cancel_active_actions()
				_refresh_hud()
				get_viewport().set_input_as_handled()
				return
			var strand_id: int = _find_strand_at(mouse_pos)
			if strand_id != -1:
				_snip_strand(strand_id)
				get_viewport().set_input_as_handled()
				return

		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				# 1. Anchor placement mode
				if _is_placing_anchor:
					if mouse_pos.y < TOP_HUD_HEIGHT + 12.0:
						SfxPlayer.play_error()
						return
					var norm := Vector2(
						(mouse_pos.x - _playfield_rect.position.x) / maxf(1.0, _playfield_rect.size.x),
						(mouse_pos.y - _playfield_rect.position.y) / maxf(1.0, _playfield_rect.size.y)
					)
					var placed_id: int = _add_anchor_from_norm(norm, true)
					_placeable_anchors_count = maxi(0, _placeable_anchors_count - 1)
					_is_placing_anchor = false
					SfxPlayer.play_anchor_place()
					_spawn_silk_burst(_get_anchor_pos(placed_id), UiTheme.ACCENT_EMERALD, 10)
					_show_toast("Anchor pin placed!", 1.8)
					_refresh_hud()
					queue_redraw()
					get_viewport().set_input_as_handled()
					return

				# 2. Priority check: click any trapped bug to collect it cleanly
				if _try_collect_bug_at(mouse_pos):
					get_viewport().set_input_as_handled()
					return

				# 3. Begin dragging silk strand from an anchor pin
				var aid: int = _find_anchor_at(mouse_pos)
				if aid != -1:
					var idx: int = _get_anchor_index(aid)
					if idx != -1 and int(_anchors[idx]["connections"]) < _max_connections_per_anchor:
						_drag_anchor_id = aid
						_is_dragging = true
						SfxPlayer.play_drag_start()
						_refresh_status_bar()
						queue_redraw()
					else:
						SfxPlayer.play_error()
						_show_toast("Pin is full! Upgrade max connections in Shop or Right-Click a strand to snip.", 2.2)
					get_viewport().set_input_as_handled()
			else:
				# Mouse button released: finish web drag
				if _is_dragging and _drag_anchor_id != -1:
					var target_id: int = _find_anchor_at(mouse_pos)
					if target_id != -1 and target_id != _drag_anchor_id:
						_try_connect_anchors(_drag_anchor_id, target_id)
					_is_dragging = false
					_drag_anchor_id = -1
					_refresh_status_bar()
					queue_redraw()

	elif event is InputEventMouseMotion:
		var prev_hover_a: int = _hovered_anchor_id
		var prev_hover_s: int = _hovered_strand_id
		_hovered_anchor_id = _find_anchor_at(mouse_pos)
		_hovered_strand_id = -1 if (_hovered_anchor_id != -1 or _is_dragging or _is_placing_anchor) else _find_strand_at(mouse_pos)
		if _is_dragging or _is_placing_anchor or _hovered_anchor_id != prev_hover_a or _hovered_strand_id != prev_hover_s:
			queue_redraw()


func _try_collect_bug_at(world_pos: Vector2) -> bool:
	var best_bug: WebBug = null
	var best_dist: float = INF
	for bug in _bugs:
		if is_instance_valid(bug) and bug.is_caught and bug.is_point_inside(world_pos):
			var d: float = bug.global_position.distance_to(world_pos)
			if d < best_dist:
				best_dist = d
				best_bug = bug
	if best_bug == null:
		return false
	_collect_single_bug(best_bug)
	return true


# ==============================================================================
# MAIN SIMULATION LOOP
# ==============================================================================

func _process(delta: float) -> void:
	var needs_redraw: bool = false

	# Update transient visual FX even smoothly
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer == 0.0:
			_refresh_status_bar()

	if _level_banner_timer > 0.0:
		_level_banner_timer = maxf(0.0, _level_banner_timer - delta)
		needs_redraw = true

	for i in range(_web_strands.size()):
		var tw: float = float(_web_strands[i]["twang"])
		var cf: float = float(_web_strands[i]["catch_flash"])
		if tw > 0.0:
			_web_strands[i]["twang"] = maxf(0.0, tw - delta * 2.4)
			needs_redraw = true
		if cf > 0.0:
			_web_strands[i]["catch_flash"] = maxf(0.0, cf - delta * 2.0)
			needs_redraw = true

	for i in range(_floating_texts.size() - 1, -1, -1):
		var ft: Dictionary = _floating_texts[i]
		ft["age"] = float(ft["age"]) + delta
		ft["pos"] = (ft["pos"] as Vector2) + Vector2(0.0, -34.0 * delta)
		if float(ft["age"]) >= float(ft["life"]):
			_floating_texts.remove_at(i)
		needs_redraw = true

	for i in range(_particles.size() - 1, -1, -1):
		var p: Dictionary = _particles[i]
		p["age"] = float(p["age"]) + delta
		p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
		p["vel"] = (p["vel"] as Vector2) * pow(0.08, delta)
		if float(p["age"]) >= float(p["life"]):
			_particles.remove_at(i)
		needs_redraw = true

	if _is_gameplay_blocked():
		if needs_redraw:
			queue_redraw()
		return

	# Auto-collect timer
	if _auto_collect_tier > 0:
		_auto_collect_timer += delta
		var interval: float = _get_auto_collect_interval()
		if _auto_collect_timer >= interval:
			_auto_collect_timer = 0.0
			_collect_all_caught_bugs()
		var remain: float = maxf(0.0, interval - _auto_collect_timer)
		var tenths: int = int(round(remain * 10.0))
		if tenths != _last_auto_collect_tenths and _auto_collect_label != null:
			_last_auto_collect_tenths = tenths
			_auto_collect_label.text = "Auto: %.1fs" % (float(tenths) * 0.1)
			_auto_collect_label.visible = true

	# Clean up freed bugs and count active regular bugs
	var active_regular_count: int = 0
	for i in range(_bugs.size() - 1, -1, -1):
		var bug: WebBug = _bugs[i]
		if not is_instance_valid(bug):
			_bugs.remove_at(i)
			continue
		if not bug.is_bonus:
			active_regular_count += 1

	# Spawn regular bugs
	if active_regular_count < _max_bugs_on_screen:
		_bug_spawn_timer += delta
		if _bug_spawn_timer >= _bug_spawn_interval:
			_bug_spawn_timer = 0.0
			_spawn_bug(false)

	# Spawn golden bonus beetles
	_bonus_bug_spawn_timer += delta
	if _bonus_bug_spawn_timer >= BONUS_BUG_SPAWN_INTERVAL:
		_bonus_bug_spawn_timer = 0.0
		_spawn_bug(true)

	# Check bug-to-web strand collisions
	for bug in _bugs:
		if not is_instance_valid(bug) or not bug.is_alive or bug.is_caught:
			continue
		var hit: Dictionary = _find_web_catch(bug.position)
		if not hit.is_empty():
			var sid: int = int(hit["strand_id"])
			var t_val: float = float(hit["t"])
			bug.catch_in_web(sid, t_val)
			_trigger_strand_catch_fx(sid, bug.position, bug.is_bonus)
			_refresh_hud()
			needs_redraw = true

	if needs_redraw:
		queue_redraw()


func _spawn_bug(is_bonus: bool) -> void:
	var vp: Vector2 = get_viewport_rect().size
	var bug: WebBug = BUG_SCENE.instantiate() as WebBug
	var pf: Rect2 = _playfield_rect

	if is_bonus:
		bug.position = Vector2(
			randf_range(pf.position.x + 24.0, pf.end.x - 24.0),
			randf_range(pf.position.y + 24.0, pf.end.y - 24.0)
		)
		var angle: float = randf() * TAU
		var dist: float = randf_range(200.0, 340.0)
		var dest := bug.position + Vector2(cos(angle), sin(angle)) * dist
		dest = Vector2(clampf(dest.x, pf.position.x, pf.end.x), clampf(dest.y, pf.position.y, pf.end.y))
		if bug.position.distance_to(dest) < 140.0:
			dest = bug.position - Vector2(cos(angle), sin(angle)) * dist
			dest = Vector2(clampf(dest.x, pf.position.x, pf.end.x), clampf(dest.y, pf.position.y, pf.end.y))
		bug.target = dest
		bug.is_bonus = true
		bug.point_value = 50 + (_bug_point_value - 10) * 2
		bug.speed = randf_range(170.0, 215.0) * _bug_speed_multiplier
	else:
		var side: int = randi() % 4
		match side:
			0:  # Top edge
				bug.position = Vector2(randf_range(pf.position.x, pf.end.x), -24.0)
				bug.target = Vector2(randf_range(pf.position.x, pf.end.x), vp.y + 60.0)
			1:  # Right edge
				bug.position = Vector2(vp.x + 24.0, randf_range(pf.position.y, pf.end.y))
				bug.target = Vector2(-60.0, randf_range(pf.position.y, pf.end.y))
			2:  # Bottom edge
				bug.position = Vector2(randf_range(pf.position.x, pf.end.x), vp.y + 24.0)
				bug.target = Vector2(randf_range(pf.position.x, pf.end.x), -60.0)
			_:  # Left edge
				bug.position = Vector2(-24.0, randf_range(pf.position.y, pf.end.y))
				bug.target = Vector2(vp.x + 60.0, randf_range(pf.position.y, pf.end.y))
		bug.is_bonus = false
		bug.point_value = _bug_point_value
		bug.speed = randf_range(98.0, 148.0) * _bug_speed_multiplier

	add_child(bug)
	_bugs.append(bug)


func _find_web_catch(bug_pos: Vector2) -> Dictionary:
	for s in _web_strands:
		var p_a: Vector2 = _get_anchor_pos(int(s["a"]))
		var p_b: Vector2 = _get_anchor_pos(int(s["b"]))
		var info: Vector2 = _point_to_segment_info(bug_pos, p_a, p_b)
		if info.x < WEB_CATCH_DISTANCE:
			return {"strand_id": int(s["id"]), "t": info.y}
	return {}


func _point_to_segment_info(point: Vector2, seg_a: Vector2, seg_b: Vector2) -> Vector2:
	# Returns Vector2(distance, projected_t)
	var ab: Vector2 = seg_b - seg_a
	var len_sq: float = ab.length_squared()
	if len_sq <= 0.0001:
		return Vector2(point.distance_to(seg_a), 0.0)
	var t: float = clampf((point - seg_a).dot(ab) / len_sq, 0.0, 1.0)
	var proj: Vector2 = seg_a + ab * t
	return Vector2(point.distance_to(proj), t)


func _trigger_strand_catch_fx(strand_id: int, pos: Vector2, is_bonus: bool) -> void:
	for i in range(_web_strands.size()):
		if int(_web_strands[i]["id"]) == strand_id:
			_web_strands[i]["twang"] = 1.0
			_web_strands[i]["catch_flash"] = 1.0
			break
	SfxPlayer.play_bug_catch()
	_spawn_silk_burst(pos, UiTheme.ACCENT_GOLD if is_bonus else Color(0.94, 0.98, 1.0), 8)


func _collect_single_bug(bug: WebBug) -> void:
	if not is_instance_valid(bug) or not bug.is_caught:
		return
	var pts: int = bug.point_value
	var pos: Vector2 = bug.position
	var bonus: bool = bug.is_bonus

	_bugs.erase(bug)
	bug.queue_free()

	_award_points(pts, pos, bonus)
	SfxPlayer.play_bug_collect(bonus)
	_check_level_up()
	_refresh_hud()
	queue_redraw()


func _collect_all_caught_bugs() -> void:
	var collected_any: bool = false
	var any_bonus: bool = false
	for i in range(_bugs.size() - 1, -1, -1):
		var bug: WebBug = _bugs[i]
		if is_instance_valid(bug) and bug.is_caught:
			var pts: int = bug.point_value
			var pos: Vector2 = bug.position
			var bonus: bool = bug.is_bonus
			_bugs.remove_at(i)
			bug.queue_free()
			_award_points(pts, pos, bonus)
			collected_any = true
			if bonus:
				any_bonus = true

	if collected_any:
		SfxPlayer.play_bug_collect(any_bonus)
		_check_level_up()
		_refresh_hud()
		queue_redraw()


func _award_points(pts: int, pos: Vector2, is_bonus: bool) -> void:
	_score += pts
	_total_score += pts
	_level_progress += pts
	DisplaySettings.record_best(_level, _total_score)

	var col: Color = UiTheme.ACCENT_GOLD if is_bonus else UiTheme.ACCENT_EMERALD
	_floating_texts.append({
		"text": "+%d" % pts,
		"pos": pos + Vector2(0.0, -10.0),
		"color": col,
		"age": 0.0,
		"life": 0.95,
		"size": 22 if is_bonus else 17,
	})
	_spawn_silk_burst(pos, col, 14 if is_bonus else 9)


func _spawn_silk_burst(origin: Vector2, col: Color, count: int) -> void:
	for i in range(count):
		var angle: float = (float(i) / float(maxi(1, count))) * TAU + randf_range(-0.25, 0.25)
		var spd: float = randf_range(45.0, 125.0)
		_particles.append({
			"pos": origin,
			"vel": Vector2(cos(angle), sin(angle)) * spd,
			"color": col,
			"radius": randf_range(2.0, 4.2),
			"age": 0.0,
			"life": randf_range(0.32, 0.58),
		})


func _get_level_target() -> int:
	return _level * POINTS_PER_LEVEL


func _check_level_up() -> void:
	var target: int = _get_level_target()
	if _level_progress < target:
		return

	_level_progress -= target
	_level += 1
	DisplaySettings.record_best(_level, _total_score)
	SfxPlayer.play_level_up()

	_cancel_active_actions()
	for bug in _bugs:
		if is_instance_valid(bug):
			bug.queue_free()
	_bugs.clear()
	_web_strands.clear()

	_spawn_level_anchors()
	_level_banner_text = "LEVEL %d!" % _level
	_level_banner_timer = 2.0
	_show_toast("Reached Level %d — weave a brand new web!" % _level, 2.8)
	_refresh_hud()
	queue_redraw()


# ==============================================================================
# CRISP 4K VECTOR DRAWING (SILK STRANDS, ANCHOR PINS, PREVIEWS, FX)
# ==============================================================================

func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	var mouse_pos: Vector2 = get_local_mouse_position()

	# 1. Draw spun web strands with subtle silk glow & catch twang vibration
	for s in _web_strands:
		var sid: int = int(s["id"])
		var p_a: Vector2 = _get_anchor_pos(int(s["a"]))
		var p_b: Vector2 = _get_anchor_pos(int(s["b"]))
		var twang: float = float(s["twang"])
		var flash: float = float(s["catch_flash"])
		var is_snip_hover: bool = (sid == _hovered_strand_id and not _is_gameplay_blocked())

		var glow_col: Color = Color(0.95, 0.36, 0.40, 0.42) if is_snip_hover else Color(0.84, 0.94, 1.0, 0.24 + flash * 0.40)
		var core_col: Color = Color(1.0, 0.54, 0.56, 0.96) if is_snip_hover else Color(0.96, 0.98, 1.0, 0.94)

		if twang > 0.01:
			var mid: Vector2 = p_a.lerp(p_b, 0.5)
			var dir: Vector2 = (p_b - p_a).normalized()
			var perp := Vector2(-dir.y, dir.x)
			var amp: float = sin(twang * TAU * 4.0) * twang * 7.5
			var ctrl: Vector2 = mid + perp * amp
			var pts := PackedVector2Array()
			var segs: int = 12
			for k in range(segs + 1):
				var u: float = float(k) / float(segs)
				var q0: Vector2 = p_a.lerp(ctrl, u)
				var q1: Vector2 = ctrl.lerp(p_b, u)
				pts.append(q0.lerp(q1, u))
			draw_polyline(pts, glow_col, 6.0, true)
			draw_polyline(pts, core_col, 2.2, true)
		else:
			draw_line(p_a, p_b, glow_col, 6.0, true)
			draw_line(p_a, p_b, core_col, 2.2, true)

	# 2. Draw live drag preview strand
	if _is_dragging and _drag_anchor_id != -1:
		var start_p: Vector2 = _get_anchor_pos(_drag_anchor_id)
		var end_p: Vector2 = mouse_pos
		var preview_col := Color(0.86, 0.96, 1.0, 0.62)

		var hover_id: int = _find_anchor_at(mouse_pos)
		if hover_id != -1 and hover_id != _drag_anchor_id:
			var h_idx: int = _get_anchor_index(hover_id)
			end_p = _anchors[h_idx]["pos"]
			var valid_target: bool = (
				not _strand_exists(_drag_anchor_id, hover_id)
				and int(_anchors[h_idx]["connections"]) < _max_connections_per_anchor
			)
			preview_col = Color(0.42, 0.96, 0.64, 0.92) if valid_target else Color(0.96, 0.34, 0.38, 0.85)
			draw_arc(end_p, 16.0, 0.0, TAU, 28, preview_col, 2.5, true)

		draw_line(start_p, end_p, Color(preview_col.r, preview_col.g, preview_col.b, 0.25), 6.5, true)
		draw_line(start_p, end_p, preview_col, 2.4, true)

	# 3. Draw anchor pins & crisp connection badges
	for a in _anchors:
		var aid: int = int(a["id"])
		var pos: Vector2 = a["pos"]
		var conns: int = int(a["connections"])
		var is_full: bool = conns >= _max_connections_per_anchor
		var is_hover: bool = (aid == _hovered_anchor_id and not _is_gameplay_blocked())
		var is_drag_src: bool = (_is_dragging and aid == _drag_anchor_id)
		var is_placed_pin: bool = bool(a["is_placed"])

		# Drop shadow
		draw_circle(pos + Vector2(2.0, 3.0), 10.5, Color(0.0, 0.0, 0.0, 0.42))

		# Hover / active ring
		if is_hover or is_drag_src:
			var ring_col: Color = UiTheme.ACCENT_CRIMSON if is_full else UiTheme.ACCENT_CYAN
			draw_arc(pos, 15.0, 0.0, TAU, 28, ring_col, 2.2, true)

		# Outer metallic rim
		var rim_col: Color = Color(0.20, 0.24, 0.28) if not is_placed_pin else Color(0.18, 0.42, 0.30)
		draw_circle(pos, 10.0, rim_col)

		# Inner pin core
		var core_col: Color
		if is_full:
			core_col = UiTheme.ACCENT_CRIMSON
		elif conns > 0:
			core_col = UiTheme.ACCENT_CYAN
		else:
			core_col = Color(0.76, 0.82, 0.88)
		draw_circle(pos, 6.8, core_col)
		draw_circle(pos + Vector2(-2.0, -2.0), 2.2, Color(1.0, 1.0, 1.0, 0.55))

		# Connection count pill below pin
		var txt: String = "%d/%d" % [conns, _max_connections_per_anchor]
		var txt_size: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 12)
		var pill_rect := Rect2(pos.x - txt_size.x * 0.5 - 5.0, pos.y + 12.0, txt_size.x + 10.0, 16.0)
		draw_rect(pill_rect, Color(0.05, 0.07, 0.09, 0.78), true)
		var txt_col: Color = UiTheme.ACCENT_CRIMSON if is_full else Color(0.95, 0.97, 1.0)
		draw_string(font, Vector2(pos.x - txt_size.x * 0.5, pos.y + 24.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, txt_col)

	# 4. Draw anchor placement preview cursor
	if _is_placing_anchor and not _is_gameplay_blocked():
		var valid_y: bool = mouse_pos.y >= TOP_HUD_HEIGHT + 12.0
		var col: Color = UiTheme.ACCENT_EMERALD if valid_y else UiTheme.ACCENT_CRIMSON
		draw_circle(mouse_pos, 11.0, Color(col.r, col.g, col.b, 0.35))
		draw_arc(mouse_pos, 15.0, 0.0, TAU, 28, col, 2.2, true)
		draw_circle(mouse_pos, 5.0, col)

	# 5. Draw silk burst particles
	for p in _particles:
		var t: float = clampf(float(p["age"]) / maxf(0.01, float(p["life"])), 0.0, 1.0)
		var c: Color = p["color"]
		draw_circle(p["pos"], float(p["radius"]) * (1.0 - t * 0.65), Color(c.r, c.g, c.b, (1.0 - t) * 0.90))

	# 6. Draw floating +score popups
	for ft in _floating_texts:
		var t: float = clampf(float(ft["age"]) / maxf(0.01, float(ft["life"])), 0.0, 1.0)
		var c: Color = ft["color"]
		var alpha: float = 1.0 - t * t
		var fsize: int = int(ft["size"])
		var txt: String = String(ft["text"])
		var pos: Vector2 = ft["pos"]
		var tsz: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
		var draw_p := Vector2(pos.x - tsz.x * 0.5, pos.y)
		draw_string(font, draw_p + Vector2(1.5, 1.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.0, 0.0, 0.0, alpha * 0.80))
		draw_string(font, draw_p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(c.r, c.g, c.b, alpha))

	# 7. Draw Level-Up announcement banner
	if _level_banner_timer > 0.0 and not _level_banner_text.is_empty():
		var vp: Vector2 = get_viewport_rect().size
		var alpha: float = minf(1.0, _level_banner_timer * 1.4)
		var fsize: int = 44
		var sz: Vector2 = font.get_string_size(_level_banner_text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
		var center_pos := Vector2((vp.x - sz.x) * 0.5, vp.y * 0.46)
		draw_string(font, center_pos + Vector2(3.0, 3.0), _level_banner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.0, 0.0, 0.0, alpha * 0.85))
		draw_string(font, center_pos, _level_banner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(1.0, 0.85, 0.28, alpha))
