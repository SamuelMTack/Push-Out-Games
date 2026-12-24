class_name HudWeapons
extends CanvasLayer
## Animated 2D Pixel-Art First-Person Weapon Rig, Gothic Dark-Fantasy HUD & Menus
## for Black Powder Behemoths.

signal start_requested
signal resume_requested
signal restart_requested
signal mute_toggled
signal fullscreen_toggled

var player_ref: PlayerController = null

# 2D Weapon Rig
var _weapon_layer: Control
var _smoke_layer: Control
var _gun_rect: TextureRect
var _sword_rect: TextureRect
var _smoke_puffs: Array[Dictionary] = []

var _tex_gun_idle: Texture2D
var _tex_gun_fire: Texture2D
var _tex_gun_reload: Texture2D
var _tex_sword_idle: Texture2D
var _tex_sword_slash: Texture2D
var _tex_sword_thrust: Texture2D
var _tex_sword_parry: Texture2D
var _tex_smoke: Texture2D

var _gun_anim: String = "idle"
var _gun_anim_t: float = 0.0
var _gun_anim_dur: float = 0.0
var _sword_anim: String = "idle"
var _sword_anim_t: float = 0.0
var _sword_anim_dur: float = 0.0
var _slash_dir: float = 1.0
var _bob_phase: float = 0.0

# Screen Flash & Low-HP Vignette
var _flash_rect: ColorRect
var _flash_alpha: float = 0.0
var _flash_col: Color = Color.WHITE
var _low_hp_border: Panel

# Live HUD Nodes
var _hud_root: Control
var _zone_panel: PanelContainer
var _zone_label: Label
var _zone_flash_t: float = 0.0

var _boss_box: PanelContainer
var _boss_title: Label
var _boss_phase_lbl: Label
var _boss_fill: ColorRect
var _boss_hp_lbl: Label

var _crosshair_root: Control
var _cross_ticks: Array[ColorRect] = []
var _cross_dot: ColorRect
var _cross_prompt: Label

var _callout_lbl: Label
var _callout_t: float = 0.0

var _hp_fill: ColorRect
var _hp_lbl: Label
var _chamber_pips: Array[ColorRect] = []
var _chamber_status_lbl: Label
var _ammo_panels: Array[PanelContainer] = []
var _ammo_count_lbls: Array[Label] = []
var _ammo_desc_lbl: Label

# Overlays
var _title_overlay: Control
var _pause_overlay: Control
var _pause_mute_btn: Button
var _end_overlay: Control
var _end_title_lbl: Label
var _end_sub_lbl: Label
var _end_stats_lbl: Label
var _end_btn: Button

var _ui_time: float = 0.0


func _ready() -> void:
	layer = 10
	_load_textures()
	_build_weapon_rig()
	_build_flash_and_vignette()
	_build_combat_hud()
	_build_title_overlay()
	_build_pause_overlay()
	_build_end_overlay()
	show_title()


func bind_player(p: PlayerController) -> void:
	player_ref = p
	refresh_hud()


func _load_textures() -> void:
	_tex_gun_idle = SpriteLoader.tex("res://assets/sprites/gun_idle.png")
	_tex_gun_fire = SpriteLoader.tex("res://assets/sprites/gun_fire.png")
	_tex_gun_reload = SpriteLoader.tex("res://assets/sprites/gun_reload.png")
	_tex_sword_idle = SpriteLoader.tex("res://assets/sprites/sword_idle.png")
	_tex_sword_slash = SpriteLoader.tex("res://assets/sprites/sword_slash.png")
	_tex_sword_thrust = SpriteLoader.tex("res://assets/sprites/sword_thrust.png")
	_tex_sword_parry = SpriteLoader.tex("res://assets/sprites/sword_parry.png")
	_tex_smoke = SpriteLoader.tex("res://assets/sprites/smoke_puff.png")


# =============================================================================
# STYLE HELPERS (WROUGHT IRON & TARNISHED BRASS GOTHIC THEME)
# =============================================================================
func _make_panel_style(bg: Color, border: Color, border_w: int = 2, corner: int = 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_right = border_w
	sb.border_width_top = border_w
	sb.border_width_bottom = border_w
	sb.corner_radius_top_left = corner
	sb.corner_radius_top_right = corner
	sb.corner_radius_bottom_left = corner
	sb.corner_radius_bottom_right = corner
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _make_gothic_btn(txt: String, accent: bool = false) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(280, 46)
	btn.add_theme_font_size_override("font_size", 18)
	btn.add_theme_color_override("font_color", Color(0.97, 0.92, 0.80))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.84))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var base_bg := Color(0.46, 0.12, 0.10, 0.96) if accent else Color(0.14, 0.13, 0.17, 0.95)
	var hov_bg := Color(0.62, 0.18, 0.12, 0.98) if accent else Color(0.24, 0.20, 0.26, 0.98)
	var brd := Color(0.92, 0.72, 0.34) if accent else Color(0.62, 0.50, 0.30)
	btn.add_theme_stylebox_override("normal", _make_panel_style(base_bg, brd, 2, 4))
	btn.add_theme_stylebox_override("hover", _make_panel_style(hov_bg, Color(1.0, 0.84, 0.42), 2, 4))
	btn.add_theme_stylebox_override("pressed", _make_panel_style(base_bg.darkened(0.25), Color(1.0, 0.84, 0.42), 2, 4))
	btn.add_theme_stylebox_override("focus", _make_panel_style(hov_bg, Color(1.0, 0.84, 0.42), 2, 4))
	return btn


func _style_outlined_label(lbl: Label, size: int, col: Color) -> void:
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.03, 0.95))
	lbl.add_theme_constant_override("outline_size", 4)


# =============================================================================
# 2D PIXEL-ART FIRST-PERSON WEAPON RIG (LEFT BLUNDERBUSS + RIGHT ARMING SWORD)
# =============================================================================
func _build_weapon_rig() -> void:
	_weapon_layer = Control.new()
	_weapon_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_weapon_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_weapon_layer)

	_smoke_layer = Control.new()
	_smoke_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_smoke_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weapon_layer.add_child(_smoke_layer)

	# Left Hand: Brass-Bound Sawed-Off Blunderbuss
	_gun_rect = TextureRect.new()
	_gun_rect.texture = _tex_gun_idle
	_gun_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_gun_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_gun_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_gun_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gun_rect.anchor_left = 0.0
	_gun_rect.anchor_right = 0.0
	_gun_rect.anchor_top = 1.0
	_gun_rect.anchor_bottom = 1.0
	_gun_rect.size = Vector2(360.0, 360.0)
	_gun_rect.pivot_offset = Vector2(140.0, 290.0)
	_weapon_layer.add_child(_gun_rect)

	# Right Hand: Heavy Steel Arming Sword
	_sword_rect = TextureRect.new()
	_sword_rect.texture = _tex_sword_idle
	_sword_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sword_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sword_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sword_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sword_rect.anchor_left = 1.0
	_sword_rect.anchor_right = 1.0
	_sword_rect.anchor_top = 1.0
	_sword_rect.anchor_bottom = 1.0
	_sword_rect.size = Vector2(390.0, 390.0)
	_sword_rect.pivot_offset = Vector2(250.0, 320.0)
	_weapon_layer.add_child(_sword_rect)


func _build_flash_and_vignette() -> void:
	_low_hp_border = Panel.new()
	_low_hp_border.set_anchors_preset(Control.PRESET_FULL_RECT)
	_low_hp_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v_sb := StyleBoxFlat.new()
	v_sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	v_sb.border_color = Color(0.85, 0.10, 0.10, 0.0)
	v_sb.border_width_left = 26
	v_sb.border_width_right = 26
	v_sb.border_width_top = 20
	v_sb.border_width_bottom = 20
	_low_hp_border.add_theme_stylebox_override("panel", v_sb)
	add_child(_low_hp_border)

	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.color = Color(1.0, 1.0, 1.0, 0.0)
	add_child(_flash_rect)


# =============================================================================
# GOTHIC DARK-FANTASY COMBAT HUD
# =============================================================================
func _build_combat_hud() -> void:
	_hud_root = Control.new()
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_root)

	# 1. Top-Center Zone Banner + Boss Health Bar
	var top_vbox := VBoxContainer.new()
	top_vbox.anchor_left = 0.5
	top_vbox.anchor_right = 0.5
	top_vbox.anchor_top = 0.0
	top_vbox.anchor_bottom = 0.0
	top_vbox.offset_left = -310
	top_vbox.offset_right = 310
	top_vbox.offset_top = 12
	top_vbox.offset_bottom = 148
	top_vbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	top_vbox.add_theme_constant_override("separation", 6)
	top_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(top_vbox)

	_zone_panel = PanelContainer.new()
	_zone_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_zone_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.055, 0.08, 0.80), Color(0.62, 0.48, 0.24, 0.85), 2, 3))
	_zone_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_vbox.add_child(_zone_panel)

	_zone_label = Label.new()
	_zone_label.text = "WING I · THE DAMP STONE CRYPT"
	_zone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_outlined_label(_zone_label, 14, Color(0.92, 0.84, 0.66))
	_zone_panel.add_child(_zone_label)

	# Iron Belfry Behemoth Boss Bar (hidden until awakened)
	_boss_box = PanelContainer.new()
	_boss_box.visible = false
	_boss_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.04, 0.05, 0.90), Color(0.88, 0.56, 0.22), 2, 4))
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_vbox.add_child(_boss_box)

	var b_vb := VBoxContainer.new()
	b_vb.add_theme_constant_override("separation", 4)
	_boss_box.add_child(b_vb)

	var b_hdr := HBoxContainer.new()
	b_vb.add_child(b_hdr)

	_boss_title = Label.new()
	_boss_title.text = "⚔ THE IRON BELFRY BEHEMOTH"
	_boss_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_outlined_label(_boss_title, 16, Color(1.0, 0.82, 0.42))
	b_hdr.add_child(_boss_title)

	_boss_phase_lbl = Label.new()
	_boss_phase_lbl.text = "PHASE I"
	_style_outlined_label(_boss_phase_lbl, 13, Color(1.0, 0.56, 0.28))
	b_hdr.add_child(_boss_phase_lbl)

	var bar_wrap := Control.new()
	bar_wrap.custom_minimum_size = Vector2(560, 20)
	b_vb.add_child(bar_wrap)

	var b_bg := ColorRect.new()
	b_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	b_bg.color = Color(0.14, 0.06, 0.06, 0.95)
	bar_wrap.add_child(b_bg)

	_boss_fill = ColorRect.new()
	_boss_fill.anchor_left = 0.0
	_boss_fill.anchor_top = 0.0
	_boss_fill.anchor_bottom = 1.0
	_boss_fill.anchor_right = 1.0
	_boss_fill.color = Color(0.88, 0.18, 0.12, 1.0)
	bar_wrap.add_child(_boss_fill)

	_boss_hp_lbl = Label.new()
	_boss_hp_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boss_hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_outlined_label(_boss_hp_lbl, 13, Color(1.0, 0.95, 0.88))
	bar_wrap.add_child(_boss_hp_lbl)

	# 2. Floating Combat Callout Banner (upper-mid screen)
	_callout_lbl = Label.new()
	_callout_lbl.anchor_left = 0.5
	_callout_lbl.anchor_right = 0.5
	_callout_lbl.anchor_top = 0.22
	_callout_lbl.anchor_bottom = 0.22
	_callout_lbl.offset_left = -380
	_callout_lbl.offset_right = 380
	_callout_lbl.offset_top = -18
	_callout_lbl.offset_bottom = 24
	_callout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_outlined_label(_callout_lbl, 20, Color(1.0, 0.88, 0.36))
	_callout_lbl.text = ""
	_hud_root.add_child(_callout_lbl)

	# 3. Center Crosshair & Contextual Prompt
	_crosshair_root = Control.new()
	_crosshair_root.anchor_left = 0.5
	_crosshair_root.anchor_right = 0.5
	_crosshair_root.anchor_top = 0.5
	_crosshair_root.anchor_bottom = 0.5
	_crosshair_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_crosshair_root)

	var tick_specs := [
		Rect2(-14, -1, 8, 2),
		Rect2(6, -1, 8, 2),
		Rect2(-1, -14, 2, 8),
		Rect2(-1, 6, 2, 8),
	]
	for r in tick_specs:
		var tk := ColorRect.new()
		tk.position = r.position
		tk.size = r.size
		tk.color = Color(0.95, 0.90, 0.78, 0.86)
		tk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_crosshair_root.add_child(tk)
		_cross_ticks.append(tk)

	_cross_dot = ColorRect.new()
	_cross_dot.position = Vector2(-2, -2)
	_cross_dot.size = Vector2(4, 4)
	_cross_dot.color = Color(1.0, 0.80, 0.34, 0.95)
	_cross_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair_root.add_child(_cross_dot)

	_cross_prompt = Label.new()
	_cross_prompt.position = Vector2(-180, 22)
	_cross_prompt.size = Vector2(360, 26)
	_cross_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_outlined_label(_cross_prompt, 13, Color(1.0, 0.86, 0.38))
	_cross_prompt.text = ""
	_crosshair_root.add_child(_cross_prompt)

	# 4. Bottom-Left Health & Twin Blunderbuss Chambers Panel
	var bl_panel := PanelContainer.new()
	bl_panel.anchor_left = 0.0
	bl_panel.anchor_right = 0.0
	bl_panel.anchor_top = 1.0
	bl_panel.anchor_bottom = 1.0
	bl_panel.offset_left = 18
	bl_panel.offset_right = 278
	bl_panel.offset_top = -126
	bl_panel.offset_bottom = -16
	bl_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.055, 0.08, 0.86), Color(0.68, 0.52, 0.26), 2, 4))
	bl_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(bl_panel)

	var bl_vb := VBoxContainer.new()
	bl_vb.add_theme_constant_override("separation", 8)
	bl_panel.add_child(bl_vb)

	# Health bar row
	var hp_wrap := Control.new()
	hp_wrap.custom_minimum_size = Vector2(232, 24)
	bl_vb.add_child(hp_wrap)

	var hp_bg := ColorRect.new()
	hp_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	hp_bg.color = Color(0.16, 0.06, 0.07, 0.96)
	hp_wrap.add_child(hp_bg)

	_hp_fill = ColorRect.new()
	_hp_fill.anchor_left = 0.0
	_hp_fill.anchor_top = 0.0
	_hp_fill.anchor_bottom = 1.0
	_hp_fill.anchor_right = 1.0
	_hp_fill.color = Color(0.84, 0.18, 0.20, 1.0)
	hp_wrap.add_child(_hp_fill)

	_hp_lbl = Label.new()
	_hp_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_outlined_label(_hp_lbl, 14, Color(1.0, 0.95, 0.90))
	_hp_lbl.text = "VITALITY  100 / 100"
	hp_wrap.add_child(_hp_lbl)

	# Twin Blunderbuss Chamber row
	var ch_hb := HBoxContainer.new()
	ch_hb.add_theme_constant_override("separation", 8)
	bl_vb.add_child(ch_hb)

	var ch_title := Label.new()
	ch_title.text = "BARRELS"
	_style_outlined_label(ch_title, 12, Color(0.84, 0.76, 0.60))
	ch_hb.add_child(ch_title)

	for _k in range(2):
		var pip_frame := PanelContainer.new()
		pip_frame.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.07, 0.10, 0.95), Color(0.74, 0.58, 0.28), 1, 2))
		pip_frame.custom_minimum_size = Vector2(36, 22)
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(22, 10)
		pip.color = Color(0.95, 0.72, 0.34)
		pip_frame.add_child(pip)
		ch_hb.add_child(pip_frame)
		_chamber_pips.append(pip)

	_chamber_status_lbl = Label.new()
	_chamber_status_lbl.text = "READY"
	_chamber_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chamber_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style_outlined_label(_chamber_status_lbl, 12, Color(1.0, 0.84, 0.42))
	ch_hb.add_child(_chamber_status_lbl)

	# 5. Bottom-Center 4 Medieval Ammo Selector Strip
	var ammo_wrap := VBoxContainer.new()
	ammo_wrap.anchor_left = 0.5
	ammo_wrap.anchor_right = 0.5
	ammo_wrap.anchor_top = 1.0
	ammo_wrap.anchor_bottom = 1.0
	ammo_wrap.offset_left = -280
	ammo_wrap.offset_right = 280
	ammo_wrap.offset_top = -102
	ammo_wrap.offset_bottom = -14
	ammo_wrap.add_theme_constant_override("separation", 5)
	ammo_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(ammo_wrap)

	var ammo_row := HBoxContainer.new()
	ammo_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ammo_row.add_theme_constant_override("separation", 8)
	ammo_wrap.add_child(ammo_row)

	for i in range(4):
		var info: Dictionary = PlayerController.AMMO_INFO[i]
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(132, 54)
		slot.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.065, 0.09, 0.84), Color(0.38, 0.34, 0.28), 2, 4))
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ammo_row.add_child(slot)
		_ammo_panels.append(slot)

		var svb := VBoxContainer.new()
		svb.add_theme_constant_override("separation", 1)
		slot.add_child(svb)

		var name_l := Label.new()
		name_l.text = "[%d] %s" % [i + 1, String(info["short"])]
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_style_outlined_label(name_l, 11, info["col"])
		svb.add_child(name_l)

		var cnt_l := Label.new()
		cnt_l.text = "18"
		cnt_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_style_outlined_label(cnt_l, 16, Color(0.96, 0.92, 0.84))
		svb.add_child(cnt_l)
		_ammo_count_lbls.append(cnt_l)

	_ammo_desc_lbl = Label.new()
	_ammo_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_outlined_label(_ammo_desc_lbl, 12, Color(0.90, 0.84, 0.72))
	ammo_wrap.add_child(_ammo_desc_lbl)

	# 6. Bottom-Right Compact Controls Strip
	var ctrl_panel := PanelContainer.new()
	ctrl_panel.anchor_left = 1.0
	ctrl_panel.anchor_right = 1.0
	ctrl_panel.anchor_top = 1.0
	ctrl_panel.anchor_bottom = 1.0
	ctrl_panel.offset_left = -286
	ctrl_panel.offset_right = -16
	ctrl_panel.offset_top = -86
	ctrl_panel.offset_bottom = -16
	ctrl_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.055, 0.08, 0.78), Color(0.45, 0.38, 0.26, 0.75), 1, 4))
	ctrl_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(ctrl_panel)

	var ctrl_lbl := Label.new()
	ctrl_lbl.text = "LMB Sword  ·  RMB Blunderbuss\nF / MMB Parry  ·  R Reload  ·  Shift Dash\n1-4 / Wheel Shells  ·  M Mute  ·  Esc Pause"
	ctrl_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style_outlined_label(ctrl_lbl, 11, Color(0.84, 0.79, 0.68))
	ctrl_panel.add_child(ctrl_lbl)


# =============================================================================
# TITLE, PAUSE & END-OF-RUN OVERLAYS
# =============================================================================
func _build_title_overlay() -> void:
	_title_overlay = ColorRect.new()
	_title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_overlay.color = Color(0.03, 0.028, 0.045, 0.80)
	add_child(_title_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(760, 0)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.065, 0.058, 0.085, 0.95), Color(0.82, 0.62, 0.28), 3, 6))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	# Title Crest flanked by pixel-art Blunderbuss & Arming Sword sprites!
	var crest := HBoxContainer.new()
	crest.alignment = BoxContainer.ALIGNMENT_CENTER
	crest.add_theme_constant_override("separation", 18)
	vb.add_child(crest)

	var icon_gun := TextureRect.new()
	icon_gun.texture = _tex_gun_idle
	icon_gun.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_gun.custom_minimum_size = Vector2(74, 74)
	icon_gun.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_gun.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest.add_child(icon_gun)

	var title_vb := VBoxContainer.new()
	title_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	crest.add_child(title_vb)

	var t_lbl := Label.new()
	t_lbl.text = "BLACK POWDER BEHEMOTHS"
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_outlined_label(t_lbl, 34, Color(1.0, 0.84, 0.40))
	title_vb.add_child(t_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "STEEL & BUCKSHOT  ·  RETRO 3D/2D GOTHIC DUNGEON CRAWLER"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_outlined_label(sub_lbl, 13, Color(0.86, 0.78, 0.64))
	title_vb.add_child(sub_lbl)

	var icon_sw := TextureRect.new()
	icon_sw.texture = _tex_sword_idle
	icon_sw.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_sw.custom_minimum_size = Vector2(74, 74)
	icon_sw.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_sw.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest.add_child(icon_sw)

	# Two-Column Combat & Medieval Ammo Primer
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 16)
	vb.add_child(cols)

	var left_p := PanelContainer.new()
	left_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_p.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.08, 0.11, 0.90), Color(0.52, 0.42, 0.25), 1, 4))
	cols.add_child(left_p)
	var left_l := Label.new()
	left_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_l.text = "THE COMBAT DANCE: STEEL & BUCKSHOT\n• LMB — 3-Hit Steel Sword Slash & Lunge\n• F / Q / MMB — Timed Steel Parry (breaks guard!)\n• RMB — Left-Hand Blunderbuss (2.6× Crit on Staggered foes!)\n• Aggressive Alchemy — Parries & 3-hit streaks auto-load ember shells into your chamber!\n• WASD Move · Space Jump · Shift Dash · R Reload"
	_style_outlined_label(left_l, 13, Color(0.92, 0.88, 0.78))
	left_p.add_child(left_l)

	var right_p := PanelContainer.new()
	right_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_p.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.08, 0.11, 0.90), Color(0.52, 0.42, 0.25), 1, 4))
	cols.add_child(right_p)
	var right_l := Label.new()
	right_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_l.text = "4 MEDIEVAL SHELLS [1-4 OR SCROLL]\n• [1] Iron Buckshot — Shatters tower shields, blasts cracked secret walls & knocks ghouls into spikes.\n• [2] Silver Rock-Salt — Pierces armor & tears apart Spectral Wraiths.\n• [3] Dragon's Breath Pitch — Burns cobweb walls, lights dark halls & ignites crypt tar pools.\n• [4] Heavy Cannon Slugs — Snaps chandelier & portcullis chains and snipes hovering cultists."
	_style_outlined_label(right_l, 13, Color(0.92, 0.88, 0.78))
	right_p.add_child(right_l)

	var goal_l := Label.new()
	goal_l.text = "Descend through the Stone Crypt, Flooded Sewer & Gothic Keep — and slay THE IRON BELFRY BEHEMOTH!"
	goal_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_outlined_label(goal_l, 14, Color(1.0, 0.76, 0.36))
	vb.add_child(goal_l)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(btn_row)

	var start_btn: Button = _make_gothic_btn("⚔  DESCEND INTO THE CRYPT  ⚔", true)
	start_btn.custom_minimum_size = Vector2(340, 52)
	start_btn.pressed.connect(func() -> void: start_requested.emit())
	btn_row.add_child(start_btn)


func _build_pause_overlay() -> void:
	_pause_overlay = ColorRect.new()
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(0.02, 0.02, 0.03, 0.76)
	_pause_overlay.visible = false
	add_child(_pause_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(360, 0)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.06, 0.09, 0.96), Color(0.80, 0.62, 0.28), 3, 6))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var hdr := Label.new()
	hdr.text = "DESCENT PAUSED"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_outlined_label(hdr, 26, Color(1.0, 0.84, 0.40))
	vb.add_child(hdr)

	var b_res: Button = _make_gothic_btn("RESUME (ESC)", true)
	b_res.pressed.connect(func() -> void: resume_requested.emit())
	vb.add_child(b_res)

	var b_rst: Button = _make_gothic_btn("RESTART CRYPT RUN", false)
	b_rst.pressed.connect(func() -> void: restart_requested.emit())
	vb.add_child(b_rst)

	_pause_mute_btn = _make_gothic_btn("AUDIO: ON (M)", false)
	_pause_mute_btn.pressed.connect(func() -> void: mute_toggled.emit())
	vb.add_child(_pause_mute_btn)

	var b_fs: Button = _make_gothic_btn("TOGGLE FULLSCREEN (F11)", false)
	b_fs.pressed.connect(func() -> void: fullscreen_toggled.emit())
	vb.add_child(b_fs)


func _build_end_overlay() -> void:
	_end_overlay = ColorRect.new()
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.color = Color(0.03, 0.02, 0.03, 0.84)
	_end_overlay.visible = false
	add_child(_end_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(520, 0)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.055, 0.08, 0.96), Color(0.88, 0.66, 0.28), 3, 6))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	_end_title_lbl = Label.new()
	_end_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_outlined_label(_end_title_lbl, 30, Color(1.0, 0.84, 0.40))
	vb.add_child(_end_title_lbl)

	_end_sub_lbl = Label.new()
	_end_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_outlined_label(_end_sub_lbl, 15, Color(0.90, 0.84, 0.74))
	vb.add_child(_end_sub_lbl)

	var stats_p := PanelContainer.new()
	stats_p.add_theme_stylebox_override("panel", _make_panel_style(Color(0.10, 0.09, 0.12, 0.92), Color(0.55, 0.44, 0.26), 1, 4))
	vb.add_child(stats_p)

	_end_stats_lbl = Label.new()
	_end_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_outlined_label(_end_stats_lbl, 15, Color(0.96, 0.90, 0.78))
	stats_p.add_child(_end_stats_lbl)

	var b_wrap := HBoxContainer.new()
	b_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(b_wrap)

	_end_btn = _make_gothic_btn("⚔  DESCEND AGAIN  ⚔", true)
	_end_btn.custom_minimum_size = Vector2(300, 48)
	_end_btn.pressed.connect(func() -> void: restart_requested.emit())
	b_wrap.add_child(_end_btn)


# =============================================================================
# PUBLIC HUD STATE & SIGNAL HANDLERS
# =============================================================================
func show_title() -> void:
	_title_overlay.visible = true
	_pause_overlay.visible = false
	_end_overlay.visible = false
	_hud_root.visible = false
	_weapon_layer.visible = false
	_boss_box.visible = false


func show_playing() -> void:
	_title_overlay.visible = false
	_pause_overlay.visible = false
	_end_overlay.visible = false
	_hud_root.visible = true
	_weapon_layer.visible = true
	refresh_hud()


func show_pause(is_muted: bool) -> void:
	_pause_overlay.visible = true
	_pause_mute_btn.text = "AUDIO: MUTED (M)" if is_muted else "AUDIO: ON (M)"


func hide_pause() -> void:
	_pause_overlay.visible = false


func update_mute_label(is_muted: bool) -> void:
	if _pause_mute_btn != null:
		_pause_mute_btn.text = "AUDIO: MUTED (M)" if is_muted else "AUDIO: ON (M)"


func show_end_screen(victory: bool, run_seconds: float) -> void:
	_pause_overlay.visible = false
	_end_overlay.visible = true
	_boss_box.visible = false
	var mins: int = int(run_seconds) / 60
	var secs: int = int(run_seconds) % 60
	if victory:
		_end_title_lbl.text = "⚔  BEHEMOTH SLAIN!  ⚔"
		_style_outlined_label(_end_title_lbl, 30, Color(1.0, 0.86, 0.36))
		_end_sub_lbl.text = "The Iron Belfry falls silent amidst drifting black-powder smoke and glowing embers."
		_end_btn.text = "⚔  DESCEND AGAIN  ⚔"
	else:
		_end_title_lbl.text = "FALLEN IN THE CRYPT"
		_style_outlined_label(_end_title_lbl, 30, Color(0.95, 0.28, 0.24))
		_end_sub_lbl.text = "Your steel slipped beneath the stones — rise, re-prime the blunderbuss, and parry their wrath."
		_end_btn.text = "⚔  RISE AGAIN  ⚔"

	if player_ref != null:
		_end_stats_lbl.text = "RUN TIME: %02d:%02d\nFOES SLAIN: %d   ·   STEEL PARRIES: %d\nSIGNATURE COMBOS: %d   ·   SHIELDS SHATTERED: %d\nSECRET RELICS FOUND: %d / 1" % [
			mins, secs,
			player_ref.stat_kills,
			player_ref.stat_parries,
			player_ref.stat_signature_combos,
			player_ref.stat_shields_broken,
			player_ref.stat_secrets_found,
		]


func set_zone_banner(zone_name: String) -> void:
	_zone_label.text = zone_name
	_zone_flash_t = 1.6


func show_boss_bar(cur_hp: int, max_hp: int, phase: int) -> void:
	_boss_box.visible = true
	update_boss_bar(cur_hp, max_hp, phase)


func update_boss_bar(cur_hp: int, max_hp: int, phase: int) -> void:
	var frac: float = clampf(float(cur_hp) / float(maxi(1, max_hp)), 0.0, 1.0)
	_boss_fill.anchor_right = frac
	_boss_hp_lbl.text = "%d / %d" % [cur_hp, max_hp]
	if phase >= 2:
		_boss_phase_lbl.text = "PHASE II · FURNACE UNLEASHED!"
		_boss_fill.color = Color(1.0, 0.38, 0.10, 1.0)
	else:
		_boss_phase_lbl.text = "PHASE I · CATHEDRAL WARDEN"
		_boss_fill.color = Color(0.86, 0.16, 0.12, 1.0)


func hide_boss_bar() -> void:
	_boss_box.visible = false


func show_callout(text: String, col: Color) -> void:
	_callout_lbl.text = text
	_style_outlined_label(_callout_lbl, 20, col)
	_callout_lbl.modulate.a = 1.0
	_callout_t = 2.6


func trigger_screen_flash(col: Color, strength: float) -> void:
	_flash_col = col
	_flash_alpha = maxf(_flash_alpha, strength)


func trigger_weapon_event(hand: String, anim: String) -> void:
	if hand == "gun":
		_gun_anim = anim
		_gun_anim_t = 0.0
		if anim == "fire":
			_gun_anim_dur = 0.34
			_spawn_2d_powder_smoke()
		elif anim == "reload":
			_gun_anim_dur = 0.56
	elif hand == "sword":
		_sword_anim = anim
		_sword_anim_t = 0.0
		if anim == "slash":
			_sword_anim_dur = 0.25
			_slash_dir = -_slash_dir
		elif anim == "thrust":
			_sword_anim_dur = 0.32
		elif anim == "parry":
			_sword_anim_dur = 0.38


func _spawn_2d_powder_smoke() -> void:
	## Thick white black-powder smoke rolling across the screen edge when the Blunderbuss fires!
	if _tex_smoke == null:
		return
	var col := Color(0.95, 0.94, 0.90, 0.62)
	if player_ref != null:
		match player_ref.active_ammo:
			PlayerController.AmmoType.SILVER_SALT:
				col = Color(0.72, 0.94, 1.0, 0.58)
			PlayerController.AmmoType.DRAGONS_BREATH:
				col = Color(1.0, 0.62, 0.24, 0.66)
			PlayerController.AmmoType.CANNON_SLUG:
				col = Color(0.92, 0.92, 0.95, 0.68)
	var vp: Vector2 = get_viewport().get_visible_rect().size
	for _i in range(6):
		var sp := TextureRect.new()
		sp.texture = _tex_smoke
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sz: float = randf_range(110.0, 190.0)
		sp.size = Vector2(sz, sz)
		sp.pivot_offset = sp.size * 0.5
		sp.position = Vector2(randf_range(40.0, vp.x * 0.36), vp.y - randf_range(140.0, 290.0))
		sp.modulate = col
		_smoke_layer.add_child(sp)
		_smoke_puffs.append({
			"node": sp,
			"vel": Vector2(randf_range(25.0, 120.0), randf_range(-135.0, -55.0)),
			"age": 0.0,
			"life": randf_range(1.1, 1.9),
			"base_a": col.a,
		})


func refresh_hud() -> void:
	if player_ref == null:
		return
	var hp_frac: float = clampf(float(player_ref.hp) / float(maxi(1, player_ref.max_hp)), 0.0, 1.0)
	_hp_fill.anchor_right = hp_frac
	_hp_lbl.text = "VITALITY  %d / %d" % [player_ref.hp, player_ref.max_hp]

	var active_info: Dictionary = PlayerController.AMMO_INFO[player_ref.active_ammo]
	var active_col: Color = active_info["col"]
	for i in range(2):
		var loaded: bool = i < player_ref.chamber_shells
		_chamber_pips[i].color = active_col if loaded else Color(0.18, 0.16, 0.20, 0.80)

	if player_ref.is_reloading():
		_chamber_status_lbl.text = "RELOADING..."
		_style_outlined_label(_chamber_status_lbl, 12, Color(1.0, 0.68, 0.28))
	elif player_ref.chamber_shells <= 0:
		_chamber_status_lbl.text = "EMPTY [R]"
		_style_outlined_label(_chamber_status_lbl, 12, Color(1.0, 0.36, 0.30))
	else:
		_chamber_status_lbl.text = String(active_info["short"])
		_style_outlined_label(_chamber_status_lbl, 12, active_col)

	for i in range(4):
		var is_sel: bool = (i == player_ref.active_ammo)
		var info: Dictionary = PlayerController.AMMO_INFO[i]
		var brd: Color = (info["col"] as Color) if is_sel else Color(0.34, 0.30, 0.26, 0.85)
		var bg: Color = Color(0.16, 0.13, 0.18, 0.94) if is_sel else Color(0.06, 0.055, 0.08, 0.80)
		_ammo_panels[i].add_theme_stylebox_override("panel", _make_panel_style(bg, brd, 3 if is_sel else 1, 4))
		var total_n: int = player_ref.reserve_ammo[i] + (player_ref.chamber_shells if is_sel else 0)
		_ammo_count_lbls[i].text = str(total_n)

	_ammo_desc_lbl.text = String(active_info["desc"])


# =============================================================================
# PER-FRAME WEAPON RIG, SMOKE, CROSSHAIR & FLASH ANIMATION
# =============================================================================
func _process(delta: float) -> void:
	_ui_time += delta

	# 1. Screen flash decay
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 1.45)
		_flash_rect.color = Color(_flash_col.r, _flash_col.g, _flash_col.b, _flash_alpha)
	else:
		_flash_rect.color.a = 0.0

	# 2. Low-HP crimson pulse border
	var low_a: float = 0.0
	if player_ref != null and not player_ref.is_dead and player_ref.hp <= 35 and _hud_root.visible:
		var pulse: float = 0.5 + 0.5 * sin(_ui_time * 7.5)
		low_a = 0.25 + 0.30 * pulse
	var v_sb: StyleBoxFlat = _low_hp_border.get_theme_stylebox("panel") as StyleBoxFlat
	if v_sb != null:
		v_sb.border_color = Color(0.85, 0.10, 0.10, low_a)

	# 3. Zone banner & Callout fade
	if _zone_flash_t > 0.0:
		_zone_flash_t = maxf(0.0, _zone_flash_t - delta)
		var zb: float = 0.72 + 0.28 * sin(_zone_flash_t * 6.0)
		_zone_panel.modulate = Color(1.0, zb + 0.2, 0.85, 1.0)
	else:
		_zone_panel.modulate = Color.WHITE

	if _callout_t > 0.0:
		_callout_t -= delta
		if _callout_t < 0.6:
			_callout_lbl.modulate.a = clampf(_callout_t / 0.6, 0.0, 1.0)
		if _callout_t <= 0.0:
			_callout_lbl.text = ""

	# 4. 2D Rolling Black-Powder Smoke Puffs
	var si: int = _smoke_puffs.size() - 1
	while si >= 0:
		var sd: Dictionary = _smoke_puffs[si]
		sd["age"] = float(sd["age"]) + delta
		var sp: TextureRect = sd["node"]
		var life: float = float(sd["life"])
		if float(sd["age"]) >= life or not is_instance_valid(sp):
			if is_instance_valid(sp):
				sp.queue_free()
			_smoke_puffs.remove_at(si)
		else:
			var u: float = float(sd["age"]) / life
			var v: Vector2 = sd["vel"]
			sp.position += v * delta * (1.0 - 0.55 * u)
			sp.scale = Vector2.ONE * (1.0 + u * 1.45)
			sp.modulate.a = float(sd["base_a"]) * (1.0 - u) * (1.0 - u)
		si -= 1

	if not _weapon_layer.visible or player_ref == null:
		return

	# 5. Crosshair Parry / Reload feedback
	var parry_on: bool = player_ref.is_parry_window_open()
	var c_col: Color = Color(1.0, 0.88, 0.32, 1.0) if parry_on else Color(0.96, 0.92, 0.82, 0.86)
	var spread_px: float = 10.0 if parry_on else 6.0
	_cross_ticks[0].position = Vector2(-spread_px - 8.0, -1.0)
	_cross_ticks[1].position = Vector2(spread_px, -1.0)
	_cross_ticks[2].position = Vector2(-1.0, -spread_px - 8.0)
	_cross_ticks[3].position = Vector2(-1.0, spread_px)
	for tk in _cross_ticks:
		tk.color = c_col
	_cross_dot.color = (PlayerController.AMMO_INFO[player_ref.active_ammo]["col"] as Color) if not parry_on else Color(1.0, 0.94, 0.45)

	if parry_on:
		_cross_prompt.text = "⚔ PARRY GUARD ACTIVE"
	elif player_ref.is_reloading():
		_cross_prompt.text = "BREAK-ACTION RELOAD..."
	else:
		_cross_prompt.text = ""

	# 6. Dual-Wield First-Person Weapon Animations
	var spd: float = Vector2(player_ref.velocity.x, player_ref.velocity.z).length()
	if player_ref.is_on_floor() and spd > 0.5 and player_ref.controls_enabled:
		_bob_phase += delta * spd * 1.35
	else:
		_bob_phase += delta * 1.6

	var walk_amp: float = 14.0 if (player_ref.is_on_floor() and spd > 0.5 and player_ref.controls_enabled) else 3.2
	var bob_x: float = cos(_bob_phase) * walk_amp
	var bob_y: float = absf(sin(_bob_phase)) * walk_amp * 0.9

	_animate_left_blunderbuss(delta, bob_x, bob_y)
	_animate_right_sword(delta, -bob_x, bob_y)


func _animate_left_blunderbuss(delta: float, bob_x: float, bob_y: float) -> void:
	var base_x: float = 52.0 + bob_x
	var base_y: float = -332.0 + bob_y
	var rot: float = 0.0
	var sc: float = 1.0

	if _gun_anim != "idle":
		_gun_anim_t += delta
		var u: float = clampf(_gun_anim_t / maxf(0.01, _gun_anim_dur), 0.0, 1.0)
		if _gun_anim == "fire":
			_gun_rect.texture = _tex_gun_fire if u < 0.36 else _tex_gun_idle
			var kick: float = sin(PI * minf(1.0, u * 1.35)) * (1.0 - u * 0.5)
			base_x -= kick * 48.0
			base_y += kick * 64.0
			rot = -kick * 0.24
			sc = 1.0 + kick * 0.10
		elif _gun_anim == "reload":
			_gun_rect.texture = _tex_gun_reload
			var dip: float = sin(PI * u)
			base_x += dip * 42.0
			base_y += dip * 92.0
			rot = dip * 0.34
		if _gun_anim_t >= _gun_anim_dur:
			_gun_anim = "idle"
			_gun_rect.texture = _tex_gun_idle
	elif player_ref != null and player_ref.is_reloading():
		_gun_rect.texture = _tex_gun_reload
		base_x += 34.0
		base_y += 72.0 + sin(_ui_time * 12.0) * 6.0
		rot = 0.26
	else:
		_gun_rect.texture = _tex_gun_idle

	_gun_rect.offset_left = base_x
	_gun_rect.offset_right = base_x + 360.0
	_gun_rect.offset_top = base_y
	_gun_rect.offset_bottom = base_y + 360.0
	_gun_rect.rotation = rot
	_gun_rect.scale = Vector2.ONE * sc


func _animate_right_sword(delta: float, bob_x: float, bob_y: float) -> void:
	var base_x: float = -442.0 + bob_x
	var base_y: float = -356.0 + bob_y
	var rot: float = 0.0
	var sc: float = 1.0
	var mod_c: Color = Color.WHITE

	if _sword_anim != "idle":
		_sword_anim_t += delta
		var u: float = clampf(_sword_anim_t / maxf(0.01, _sword_anim_dur), 0.0, 1.0)
		if _sword_anim == "slash":
			_sword_rect.texture = _tex_sword_slash
			var swing: float = sin(PI * u)
			base_x -= swing * (210.0 if _slash_dir > 0.0 else 145.0)
			base_y += swing * (55.0 if _slash_dir > 0.0 else -25.0)
			rot = -swing * (0.48 if _slash_dir > 0.0 else 0.28)
			sc = 1.0 + swing * 0.14
		elif _sword_anim == "thrust":
			_sword_rect.texture = _tex_sword_thrust
			var lunge: float = sin(PI * u)
			base_x -= lunge * 165.0
			base_y -= lunge * 68.0
			rot = -lunge * 0.14
			sc = 1.0 + lunge * 0.26
		elif _sword_anim == "parry":
			_sword_rect.texture = _tex_sword_parry
			var guard: float = sin(PI * minf(1.0, u * 1.15))
			base_x -= guard * 190.0
			base_y -= guard * 82.0
			rot = -guard * 0.18
			sc = 1.0 + guard * 0.12
			mod_c = Color(1.0, 0.94, 0.62)
		if _sword_anim_t >= _sword_anim_dur:
			_sword_anim = "idle"
			_sword_rect.texture = _tex_sword_idle
	else:
		_sword_rect.texture = _tex_sword_idle

	_sword_rect.offset_left = base_x
	_sword_rect.offset_right = base_x + 390.0
	_sword_rect.offset_top = base_y
	_sword_rect.offset_bottom = base_y + 390.0
	_sword_rect.rotation = rot
	_sword_rect.scale = Vector2.ONE * sc
	_sword_rect.modulate = mod_c
