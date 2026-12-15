class_name MangaCoverSlab
extends PanelContainer
## Graded Collector Manga Cover Showcase Widget.
## Displays the cool Manga cover artwork inside a TMX collector slab with Issue #,
## Condition Grade, Rarity Tag, and interactive holographic foil shader sheen!

signal cover_clicked()

const HOLO_SHADER_PATH := "res://shaders/foil_card_holo.gdshader"

var _slab_style: StyleBoxFlat
var _header_bar: PanelContainer
var _issue_lbl: Label
var _grade_lbl: Label
var _cover_rect: TextureRect
var _rarity_pill_panel: PanelContainer
var _rarity_lbl: Label
var _zoom_hint: Label
var _holo_mat: ShaderMaterial

var _holo_strength: float = 0.0
var _rainbow_mix: float = 0.0
var _foil_color: Color = UiThemeFactory.ACCENT_GOLD
var _time_sec: float = 0.0
var _hover_tilt: Vector2 = Vector2.ZERO
var _is_hovered: bool = false
var _interactive: bool = true


func _init(interactive: bool = true) -> void:
	_interactive = interactive


func _ready() -> void:
	_build_ui()
	if _interactive:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func() -> void:
			_is_hovered = true
			if _zoom_hint != null:
				_zoom_hint.visible = true
		)
		mouse_exited.connect(func() -> void:
			_is_hovered = false
			_hover_tilt = Vector2.ZERO
			if _zoom_hint != null:
				_zoom_hint.visible = false
		)
		gui_input.connect(_on_gui_input)


func _on_gui_input(event: InputEvent) -> void:
	if not _interactive:
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if size.x > 1.0 and size.y > 1.0:
			var nx: float = clampf((mm.position.x / size.x) * 2.0 - 1.0, -1.0, 1.0)
			var ny: float = clampf((mm.position.y / size.y) * 2.0 - 1.0, -1.0, 1.0)
			_hover_tilt = Vector2(nx, ny)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			cover_clicked.emit()


func _build_ui() -> void:
	_slab_style = UiThemeFactory.make_panel(Color("#0D1322"), UiThemeFactory.BORDER_STRONG, 12, 2, 14, 7, 7)
	add_theme_stylebox_override("panel", _slab_style)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vb)

	# Top Graded Slab Label Strip (like a CGC/TMX comic grading header!)
	_header_bar = PanelContainer.new()
	_header_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_bar.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#151F35"), UiThemeFactory.BORDER_SUBTLE, 7, 1, 0, 7, 3))
	vb.add_child(_header_bar)

	var hhb := HBoxContainer.new()
	hhb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hhb.add_theme_constant_override("separation", 4)
	_header_bar.add_child(hhb)

	_issue_lbl = Label.new()
	_issue_lbl.text = "Vol. 1"
	_issue_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_issue_lbl.add_theme_font_size_override("font_size", 11)
	_issue_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	hhb.add_child(_issue_lbl)

	_grade_lbl = Label.new()
	_grade_lbl.text = "9.8 MINT"
	_grade_lbl.add_theme_font_size_override("font_size", 10)
	_grade_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	hhb.add_child(_grade_lbl)

	# Cover Artwork Container (with overlaid bottom rarity ribbon & zoom hint)
	var art_wrap := Control.new()
	art_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art_wrap.clip_contents = true
	art_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(art_wrap)

	_cover_rect = TextureRect.new()
	_cover_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cover_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_cover_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_wrap.add_child(_cover_rect)

	if ResourceLoader.exists(HOLO_SHADER_PATH):
		var sh: Shader = ResourceLoader.load(HOLO_SHADER_PATH) as Shader
		if sh != null:
			_holo_mat = ShaderMaterial.new()
			_holo_mat.shader = sh
			_cover_rect.material = _holo_mat

	# Bottom Rarity Ribbon Pill
	_rarity_pill_panel = PanelContainer.new()
	_rarity_pill_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rarity_pill_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.RARITY_COMMON, Color("#FFFFFF"), 6, 1, 0, 6, 2))
	vb.add_child(_rarity_pill_panel)

	_rarity_lbl = Label.new()
	_rarity_lbl.text = "COMMON"
	_rarity_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rarity_lbl.add_theme_font_size_override("font_size", 10)
	_rarity_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_DARK)
	_rarity_pill_panel.add_child(_rarity_lbl)

	# Hover Inspect Hint Overlay
	if _interactive:
		_zoom_hint = Label.new()
		_zoom_hint.text = "CLICK / [F] INSPECT"
		_zoom_hint.visible = false
		_zoom_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_zoom_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_zoom_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		_zoom_hint.offset_top = -22.0
		_zoom_hint.offset_bottom = -2.0
		_zoom_hint.add_theme_font_size_override("font_size", 10)
		_zoom_hint.add_theme_color_override("font_color", Color("#FFFFFF"))
		_zoom_hint.add_theme_stylebox_override("normal", UiThemeFactory.make_panel(Color(0.03, 0.047, 0.086, 0.85), UiThemeFactory.ACCENT_CYAN, 6, 1, 0, 4, 2))
		_zoom_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art_wrap.add_child(_zoom_hint)


func set_from_listing(listing: Dictionary) -> void:
	set_manga(
		listing["series_id"],
		str(listing.get("issue_code", "Vol. 1")),
		int(listing.get("rarity_id", 0)),
		str(listing.get("condition_grade", "9.6 NM+"))
	)


func set_manga(series_id: StringName, issue_code: String, rarity_id: int, condition_grade: String = "9.8 MINT") -> void:
	var rarity: Dictionary = MangaCatalog.get_rarity(rarity_id)
	var r_col: Color = rarity["color"] as Color
	var r_label: String = str(rarity["label"])

	_cover_rect.texture = MangaCatalog.get_cover_texture(series_id)
	_issue_lbl.text = issue_code
	_grade_lbl.text = condition_grade
	_rarity_lbl.text = r_label

	_slab_style.border_color = r_col
	_slab_style.shadow_color = Color(r_col.r, r_col.g, r_col.b, 0.34 if rarity_id >= 3 else 0.16)
	_header_bar.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#121A2E"), r_col.lerp(UiThemeFactory.BORDER_SUBTLE, 0.5), 7, 1, 0, 7, 3))

	var dark_fg: bool = r_col.get_luminance() > 0.42
	_rarity_pill_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(r_col, r_col.lightened(0.35), 6, 1, 0, 6, 2))
	_rarity_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_DARK if dark_fg else Color("#FFFFFF"))

	_holo_strength = float(rarity["holo"])
	_rainbow_mix = float(rarity["rainbow"])
	_foil_color = r_col
	_apply_shader_uniforms()


func _process(delta: float) -> void:
	_time_sec += delta
	_apply_shader_uniforms()


func _apply_shader_uniforms() -> void:
	if _holo_mat == null:
		return
	var active_strength: float = _holo_strength if GameState.show_holo_shaders else 0.0
	if _is_hovered and GameState.show_holo_shaders:
		active_strength = maxf(active_strength, 0.28)
	_holo_mat.set_shader_parameter("holo_strength", active_strength)
	_holo_mat.set_shader_parameter("rainbow_mix", _rainbow_mix)
	_holo_mat.set_shader_parameter("time_sec", _time_sec)
	_holo_mat.set_shader_parameter("tilt", _hover_tilt)
	_holo_mat.set_shader_parameter("foil_tint", Vector3(_foil_color.r, _foil_color.g, _foil_color.b))
