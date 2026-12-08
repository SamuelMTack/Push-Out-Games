extends Control
## Main Menu for Shatter Sector (10-Level Procedural Arcade FPS).
## Features a LIVE rotating 3D biome showcase diorama showing the selected level's
## real wall/accent/floor/ceiling textures & billboarded enemies (updating live when
## custom enemy images are uploaded!), a 5x2 10-Level Select grid with texture swatches,
## an Arsenal & Power-Up Codex, Seed Reroll, Enemy Image Customizer, and Settings.

const BILLBOARD_SHADER := preload("res://shaders/enemy_billboard.gdshader")

var _active_tab: int = GameState.MenuTab.HOME
var _selected_level: int = 0
var _custom_seed_text: String = ""

# Live 3D diorama viewport nodes
var _sub_vp: SubViewport
var _diorama_root: Node3D
var _cam_pivot: Node3D
var _diorama_cam: Camera3D
var _diorama_env: WorldEnvironment
var _diorama_light: OmniLight3D
var _wall_mat: StandardMaterial3D
var _acc_mat: StandardMaterial3D
var _floor_mat: StandardMaterial3D
var _ceil_mat: StandardMaterial3D
var _preview_enemy_mats: Array[ShaderMaterial] = []
var _preview_enemy_nodes: Array[MeshInstance3D] = []
var _preview_enemy_slots: Array[int] = [0, 0, 0]
var _preview_pickup: Node3D
var _diorama_t: float = 0.0

# Top nav & tab containers
var _tab_btns: Array[Button] = []
var _custom_enemies_btn: Button
var _home_pane: Control
var _levels_pane: Control
var _arsenal_pane: Control

# Home controls
var _home_sector_badge: Label
var _home_sector_title: Label
var _home_sector_tag: Label
var _home_sector_brief: Label
var _home_swatches: Array[TextureRect] = []
var _home_play_btn: Button
var _home_stats_score: Label
var _home_stats_rank: Label
var _home_stats_clear: Label
var _home_enemy_thumb: TextureRect
var _home_enemy_lbl: Label
var _home_seed_edit: LineEdit

# Level Select cards
var _level_cards: Array[Button] = []
var _level_enemy_thumbs: Array[TextureRect] = []
var _level_rank_lbls: Array[Label] = []
var _level_score_lbls: Array[Label] = []
var _level_lock_lbls: Array[Label] = []
var _lvl_seed_edit: LineEdit
var _lvl_launch_btn: Button

# Modals
var _enemy_modal: EnemyCustomizerModal
var _settings_modal: SettingsModal


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	SfxPlayer.stop_music()

	_selected_level = clampi(GameState.current_level_index, 0, GameState.get_level_count() - 1)
	_active_tab = GameState.pending_menu_tab
	GameState.pending_menu_tab = GameState.MenuTab.HOME

	_build_diorama_bg()
	_build_ui()

	_enemy_modal = EnemyCustomizerModal.new()
	_enemy_modal.enemies_updated.connect(_on_enemies_customized)
	_enemy_modal.closed.connect(_on_enemies_customized)
	add_child(_enemy_modal)

	_settings_modal = SettingsModal.new()
	_settings_modal.closed.connect(_refresh_all)
	add_child(_settings_modal)

	GameState.progress_changed.connect(_refresh_all)
	GameState.settings_changed.connect(_refresh_all)

	_select_level(_selected_level)
	_switch_tab(_active_tab)


func _process(delta: float) -> void:
	_diorama_t += delta
	if _cam_pivot != null:
		_cam_pivot.rotation.y = sin(_diorama_t * 0.28) * 0.42 + _diorama_t * 0.12
	for i in range(_preview_enemy_nodes.size()):
		var n: MeshInstance3D = _preview_enemy_nodes[i]
		if n != null:
			var base_y: float = 1.25 if i == 0 else 1.05
			n.position.y = base_y + sin(_diorama_t * 2.6 + float(i) * 2.1) * 0.10
	if _preview_pickup != null:
		_preview_pickup.rotate_y(delta * 1.9)
		_preview_pickup.position.y = 0.85 + sin(_diorama_t * 3.1) * 0.12


func _unhandled_input(event: InputEvent) -> void:
	if (_enemy_modal != null and _enemy_modal.visible) or (_settings_modal != null and _settings_modal.visible):
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			match k.keycode:
				KEY_LEFT:
					SfxPlayer.play_nav()
					_select_level((_selected_level + 9) % 10)
				KEY_RIGHT:
					SfxPlayer.play_nav()
					_select_level((_selected_level + 1) % 10)
				KEY_L:
					SfxPlayer.play_nav()
					_switch_tab(GameState.MenuTab.LEVELS if _active_tab != GameState.MenuTab.LEVELS else GameState.MenuTab.HOME)
				KEY_E:
					SfxPlayer.play_ui_click()
					_enemy_modal.open_modal(GameState.get_level_data(_selected_level).flagship_enemy_slot)
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
					if _active_tab != GameState.MenuTab.ARSENAL:
						_launch_level(_selected_level, false)


# ==============================================================================
# LIVE 3D BIOME SHOWCASE DIORAMA (Real Level Textures + Billboarded Enemies!)
# ==============================================================================
func _build_diorama_bg() -> void:
	var vpc := SubViewportContainer.new()
	vpc.set_anchors_preset(Control.PRESET_FULL_RECT)
	vpc.stretch = true
	vpc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vpc)

	_sub_vp = SubViewport.new()
	_sub_vp.handle_input_locally = false
	_sub_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_sub_vp.msaa_3d = Viewport.MSAA_2X
	_sub_vp.size = Vector2i(1280, 720)
	vpc.add_child(_sub_vp)

	_diorama_root = Node3D.new()
	_sub_vp.add_child(_diorama_root)

	_diorama_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0D111A")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#3A4252")
	env.ambient_light_energy = 1.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color("#101622")
	env.fog_density = 0.032
	_diorama_env.environment = env
	_diorama_root.add_child(_diorama_env)

	var dir_l := DirectionalLight3D.new()
	dir_l.rotation_degrees = Vector3(-52.0, 28.0, 0.0)
	dir_l.light_energy = 0.65
	_diorama_root.add_child(dir_l)

	_diorama_light = OmniLight3D.new()
	_diorama_light.position = Vector3(0.0, 3.6, 1.5)
	_diorama_light.omni_range = 18.0
	_diorama_light.light_energy = 3.2
	_diorama_root.add_child(_diorama_light)

	_wall_mat = _make_tiled_mat(Vector3(3.0, 1.0, 1.0), 0.65, 0.25, 0.0)
	_acc_mat = _make_tiled_mat(Vector3(1.0, 1.0, 1.0), 0.45, 0.35, 0.48)
	_floor_mat = _make_tiled_mat(Vector3(4.0, 4.0, 1.0), 0.58, 0.20, 0.06)
	_ceil_mat = _make_tiled_mat(Vector3(4.0, 4.0, 1.0), 0.80, 0.10, 0.14)

	# Build a cozy dramatic 12x12x4.4m arena room
	var room_s: float = 12.8
	var h: float = 4.4
	_add_plane(_diorama_root, Vector2(room_s, room_s), Vector3(0, 0, 0), Vector3.ZERO, _floor_mat)
	_add_plane(_diorama_root, Vector2(room_s, room_s), Vector3(0, h, 0), Vector3(180, 0, 0), _ceil_mat)
	_add_box_mesh(_diorama_root, Vector3(room_s, h, 0.4), Vector3(0, h * 0.5, -room_s * 0.5), _wall_mat)
	_add_box_mesh(_diorama_root, Vector3(room_s, h, 0.4), Vector3(0, h * 0.5, room_s * 0.5), _wall_mat)
	_add_box_mesh(_diorama_root, Vector3(0.4, h, room_s), Vector3(-room_s * 0.5, h * 0.5, 0), _wall_mat)
	_add_box_mesh(_diorama_root, Vector3(0.4, h, room_s), Vector3(room_s * 0.5, h * 0.5, 0), _wall_mat)

	# Four glowing accent pillars framing the diorama enemies
	for px in [-3.4, 3.4]:
		for pz in [-3.4, 3.4]:
			_add_box_mesh(_diorama_root, Vector3(1.15, h, 1.15), Vector3(px, h * 0.5, pz), _acc_mat)

	# Floating golden Quad/Power-Up prop crystal on left flank
	_preview_pickup = Node3D.new()
	_preview_pickup.position = Vector3(-1.9, 0.85, 1.1)
	_diorama_root.add_child(_preview_pickup)
	var pm := CylinderMesh.new()
	pm.top_radius = 0.01; pm.bottom_radius = 0.28; pm.height = 0.34; pm.radial_segments = 4
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color("#FF3B8D")
	pmat.emission_enabled = true
	pmat.emission = Color("#FF3B8D")
	pmat.emission_energy_multiplier = 2.2
	var p1 := MeshInstance3D.new(); p1.mesh = pm; p1.material_override = pmat; p1.position.y = 0.17
	var p2 := MeshInstance3D.new(); p2.mesh = pm; p2.material_override = pmat; p2.position.y = -0.17; p2.rotation.x = PI
	_preview_pickup.add_child(p1)
	_preview_pickup.add_child(p2)

	# 3 Billboarded Enemy Showcase Slots (1 hero flagship center-right + 2 flanking)
	var offsets: Array[Vector3] = [
		Vector3(0.6, 1.25, -0.4),
		Vector3(-1.9, 1.05, -2.0),
		Vector3(2.8, 1.05, -1.9),
	]
	var sizes: Array[float] = [2.45, 1.95, 1.95]
	for i in range(3):
		var sm := ShaderMaterial.new()
		sm.shader = BILLBOARD_SHADER
		sm.set_shader_parameter("light_tint", 1.12)
		sm.set_shader_parameter("fog_density", 0.020)
		sm.set_shader_parameter("boss_glow", 0.75 if i == 0 else 0.0)
		_preview_enemy_mats.append(sm)

		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(sizes[i], sizes[i])
		mi.mesh = qm
		mi.material_override = sm
		mi.position = offsets[i]
		_diorama_root.add_child(mi)
		_preview_enemy_nodes.append(mi)

	_cam_pivot = Node3D.new()
	_cam_pivot.position = Vector3(-0.7, 1.55, -0.4)
	_diorama_root.add_child(_cam_pivot)

	_diorama_cam = Camera3D.new()
	_diorama_cam.position = Vector3(0.0, 0.32, 5.2)
	_diorama_cam.fov = 58.0
	_cam_pivot.add_child(_diorama_cam)
	_diorama_cam.look_at(_cam_pivot.global_position + Vector3(0.4, -0.1, -0.5), Vector3.UP)

	# Subtle left-to-right dark gradient scrim so hero text stays razor-sharp while 3D room glows on the right!
	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scrim.color = Color(0.022, 0.030, 0.062, 0.42)
	add_child(scrim)


func _make_tiled_mat(uv_s: Vector3, rough: float, metal: float, em: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.uv1_scale = uv_s
	m.roughness = rough
	m.metallic = metal
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if em > 0.01:
		m.emission_enabled = true
		m.emission_energy_multiplier = em
	return m


func _add_plane(parent: Node3D, sz: Vector2, pos: Vector3, rot_deg: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = sz
	mi.mesh = pm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)


func _add_box_mesh(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


func _update_diorama_for_level(idx: int) -> void:
	var lv: FpsLevelData = GameState.get_level_data(idx)
	var tw: Texture2D = GameState.get_level_texture(idx, "wall")
	var ta: Texture2D = GameState.get_level_texture(idx, "accent")
	var tf: Texture2D = GameState.get_level_texture(idx, "floor")
	var tc: Texture2D = GameState.get_level_texture(idx, "ceiling")

	_wall_mat.albedo_texture = tw
	_wall_mat.roughness = lv.wall_roughness
	_wall_mat.metallic = lv.wall_metallic
	_acc_mat.albedo_texture = ta
	_acc_mat.emission_texture = ta
	_acc_mat.emission_energy_multiplier = lv.accent_emission_energy + 0.15
	_floor_mat.albedo_texture = tf
	_floor_mat.emission_texture = tf
	_floor_mat.roughness = lv.floor_roughness
	_ceil_mat.albedo_texture = tc
	_ceil_mat.emission_texture = tc

	if _diorama_env != null and _diorama_env.environment != null:
		var env: Environment = _diorama_env.environment
		env.background_color = lv.fog_color
		env.ambient_light_color = lv.ambient_color
		env.ambient_light_energy = lv.ambient_energy + 0.18
		env.fog_light_color = lv.fog_color
		env.fog_density = lv.fog_density * 1.15
	if _diorama_light != null:
		_diorama_light.light_color = lv.light_color
		_diorama_light.light_energy = lv.light_energy + 0.7

	var s0: int = clampi(lv.flagship_enemy_slot, 0, 9)
	var s1: int = (s0 + 9) % 10
	var s2: int = (s0 + 1) % 10
	if lv.enemy_slots.size() >= 2:
		for candidate in lv.enemy_slots:
			if int(candidate) != s0:
				s1 = int(candidate)
				break
	_preview_enemy_slots = [s0, s1, s2]
	_refresh_diorama_enemies(lv.fog_color)


func _refresh_diorama_enemies(fog_col: Color) -> void:
	for i in range(3):
		var sl: int = _preview_enemy_slots[i]
		var ed: FpsEnemyData = GameState.get_enemy_data(sl)
		var sm: ShaderMaterial = _preview_enemy_mats[i]
		sm.set_shader_parameter("tex", GameState.get_effective_enemy_texture(sl))
		sm.set_shader_parameter("tex_aspect", GameState.get_enemy_texture_aspect(sl))
		sm.set_shader_parameter("frame_mode", GameState.get_effective_enemy_frame_mode(sl))
		sm.set_shader_parameter("rim_color", ed.accent_color)
		sm.set_shader_parameter("fog_col", fog_col)
		var sc: float = GameState.get_effective_enemy_scale(sl)
		var base_sz: float = 2.45 if i == 0 else 1.88
		(_preview_enemy_nodes[i].mesh as QuadMesh).size = Vector2(base_sz * sc, base_sz * sc)


# ==============================================================================
# UI LAYOUT
# ==============================================================================
func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 16)
	margin.add_child(root_v)

	# TOP NAVIGATION BAR
	var nav_panel := PanelContainer.new()
	nav_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.04, 0.055, 0.105, 0.86), UiThemeFactory.BORDER_SUBTLE, 14, 1, 14, 16, 10))
	root_v.add_child(nav_panel)

	var nav_h := HBoxContainer.new()
	nav_h.add_theme_constant_override("separation", 10)
	nav_panel.add_child(nav_h)

	var logo_tex: Texture2D = ImageUploadUtil.load_texture_from_path("res://assets/branding/PushOutGames Logo.png", 128)
	if logo_tex != null:
		var lr := TextureRect.new()
		lr.texture = logo_tex
		lr.custom_minimum_size = Vector2(32, 32)
		lr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		nav_h.add_child(lr)

	var brand := UiThemeFactory.make_label(GameState.pack.game_title if GameState.pack != null else "SHATTER SECTOR", 18, UiThemeFactory.TEXT_PRIMARY, true)
	nav_h.add_child(brand)

	var vbar := ColorRect.new()
	vbar.custom_minimum_size = Vector2(1, 22)
	vbar.color = UiThemeFactory.BORDER_SUBTLE
	nav_h.add_child(vbar)

	var tab_labels: Array[String] = ["HOME", "10 LEVELS", "ARSENAL"]
	_tab_btns.clear()
	for ti in range(3):
		var tb := Button.new()
		tb.text = tab_labels[ti]
		var t_copy: int = ti
		tb.pressed.connect(func() -> void:
			SfxPlayer.play_nav()
			_switch_tab(t_copy)
		)
		nav_h.add_child(tb)
		_tab_btns.append(tb)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_h.add_child(sp)

	_custom_enemies_btn = Button.new()
	_custom_enemies_btn.text = "UPLOAD ENEMY IMAGES"
	UiThemeFactory.style_primary_button(_custom_enemies_btn, 9, 14, 7, 12, UiThemeFactory.ACCENT_VIOLET)
	_custom_enemies_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_enemy_modal.open_modal(GameState.get_level_data(_selected_level).flagship_enemy_slot)
	)
	nav_h.add_child(_custom_enemies_btn)

	var set_btn := Button.new()
	set_btn.text = "SETTINGS"
	UiThemeFactory.style_secondary_button(set_btn, 9, 14, 7, 12)
	set_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_settings_modal.open_modal()
	)
	nav_h.add_child(set_btn)

	# BODY STACK
	var body_stack := Control.new()
	body_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(body_stack)

	_home_pane = _build_home_pane()
	_levels_pane = _build_levels_pane()
	_arsenal_pane = _build_arsenal_pane()
	_levels_pane.visible = false
	_arsenal_pane.visible = false
	body_stack.add_child(_home_pane)
	body_stack.add_child(_levels_pane)
	body_stack.add_child(_arsenal_pane)


func _build_home_pane() -> Control:
	var wrap := HBoxContainer.new()
	wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	wrap.add_theme_constant_override("separation", 24)

	# Left Hero Card (sleek frosted column leaving right 56% open for the live 3D arena!)
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(490.0, 0.0)
	left_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.036, 0.050, 0.098, 0.88), UiThemeFactory.BORDER_STRONG, 18, 1, 26, 26, 24))
	wrap.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 12)
	left_panel.add_child(lv)

	var sub_kicker := UiThemeFactory.make_label("PROCEDURAL 3D ARCADE FPS  •  10 LEVELS", 11, UiThemeFactory.ACCENT_CYAN, true)
	lv.add_child(sub_kicker)

	var hero_title := UiThemeFactory.make_label("SHATTER SECTOR", 40, UiThemeFactory.TEXT_PRIMARY, true)
	lv.add_child(hero_title)

	var hero_desc := UiThemeFactory.make_label(
		"Battle through 10 randomly generated textured biomes with 7 unlockable guns, 8 glowing power-ups, epic bosses, and custom uploadable enemy images.",
		13, UiThemeFactory.TEXT_SECONDARY
	)
	hero_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lv.add_child(hero_desc)

	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0, 1)
	div.color = UiThemeFactory.BORDER_SUBTLE
	lv.add_child(div)

	# Selected Sector Preview Mini-Box
	var sec_row := HBoxContainer.new()
	sec_row.add_theme_constant_override("separation", 8)
	lv.add_child(sec_row)

	var prev_btn := Button.new()
	prev_btn.text = "◀"
	prev_btn.custom_minimum_size = Vector2(34, 34)
	UiThemeFactory.style_secondary_button(prev_btn, 8, 6, 4, 13)
	prev_btn.pressed.connect(func() -> void:
		SfxPlayer.play_nav()
		_select_level((_selected_level + 9) % 10)
	)
	sec_row.add_child(prev_btn)

	var sec_mid := VBoxContainer.new()
	sec_mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sec_mid.add_theme_constant_override("separation", 1)
	sec_row.add_child(sec_mid)

	var sec_top := HBoxContainer.new()
	sec_top.add_theme_constant_override("separation", 8)
	sec_mid.add_child(sec_top)
	_home_sector_badge = UiThemeFactory.make_label("LEVEL 01 / 10", 11, UiThemeFactory.ACCENT_ORANGE, true)
	_home_sector_tag = UiThemeFactory.make_label("RUST & STEEL", 10, UiThemeFactory.TEXT_MUTED)
	sec_top.add_child(_home_sector_badge)
	sec_top.add_child(_home_sector_tag)
	_home_sector_title = UiThemeFactory.make_label("Industrial Hangar", 20, UiThemeFactory.TEXT_PRIMARY, true)
	sec_mid.add_child(_home_sector_title)

	var next_btn := Button.new()
	next_btn.text = "▶"
	next_btn.custom_minimum_size = Vector2(34, 34)
	UiThemeFactory.style_secondary_button(next_btn, 8, 6, 4, 13)
	next_btn.pressed.connect(func() -> void:
		SfxPlayer.play_nav()
		_select_level((_selected_level + 1) % 10)
	)
	sec_row.add_child(next_btn)

	_home_sector_brief = UiThemeFactory.make_label("", 12, UiThemeFactory.TEXT_MUTED)
	_home_sector_brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lv.add_child(_home_sector_brief)

	# 4 Live Texture Swatches (Wall / Accent / Floor / Ceiling)
	var sw_row := HBoxContainer.new()
	sw_row.add_theme_constant_override("separation", 8)
	lv.add_child(sw_row)
	_home_swatches.clear()
	var sw_names: Array[String] = ["WALL", "ACCENT", "FLOOR", "CEIL"]
	for i in range(4):
		var sc := VBoxContainer.new()
		sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_theme_constant_override("separation", 3)
		sw_row.add_child(sc)
		var fr := PanelContainer.new()
		fr.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color.BLACK, UiThemeFactory.BORDER_SUBTLE, 7, 1, 0, 2, 2))
		sc.add_child(fr)
		var tr := TextureRect.new()
		tr.custom_minimum_size = Vector2(0, 44)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		fr.add_child(tr)
		_home_swatches.append(tr)
		var sl := UiThemeFactory.make_label(sw_names[i], 9, UiThemeFactory.TEXT_MUTED)
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sc.add_child(sl)

	# Seed Row
	var seed_row := HBoxContainer.new()
	seed_row.add_theme_constant_override("separation", 8)
	lv.add_child(seed_row)
	seed_row.add_child(UiThemeFactory.make_label("Seed:", 12, UiThemeFactory.TEXT_SECONDARY))
	_home_seed_edit = LineEdit.new()
	_home_seed_edit.placeholder_text = "Auto random every run"
	_home_seed_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_home_seed_edit.add_theme_stylebox_override("normal", UiThemeFactory.make_panel(Color(0.04, 0.06, 0.12, 0.92), UiThemeFactory.BORDER_SUBTLE, 7, 1, 0, 10, 5))
	_home_seed_edit.add_theme_font_size_override("font_size", 12)
	_home_seed_edit.text_changed.connect(func(t: String) -> void:
		_custom_seed_text = t
		if _lvl_seed_edit != null and _lvl_seed_edit.text != t:
			_lvl_seed_edit.text = t
	)
	seed_row.add_child(_home_seed_edit)

	var roll_btn := Button.new()
	roll_btn.text = "🎲 Roll"
	UiThemeFactory.style_secondary_button(roll_btn, 7, 10, 5, 11)
	roll_btn.pressed.connect(func() -> void:
		SfxPlayer.play_nav()
		var s: String = str(GameState.generate_fresh_seed())
		_custom_seed_text = s
		_home_seed_edit.text = s
		if _lvl_seed_edit != null:
			_lvl_seed_edit.text = s
	)
	seed_row.add_child(roll_btn)

	# Primary CTAs
	var cta_row := HBoxContainer.new()
	cta_row.add_theme_constant_override("separation", 10)
	lv.add_child(cta_row)

	_home_play_btn = Button.new()
	_home_play_btn.text = "PLAY LEVEL 01"
	_home_play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_primary_button(_home_play_btn, 11, 20, 13, 16, UiThemeFactory.ACCENT_ORANGE, true)
	_home_play_btn.pressed.connect(func() -> void:
		_launch_level(_selected_level, false)
	)
	cta_row.add_child(_home_play_btn)

	var camp_btn := Button.new()
	camp_btn.text = "10-LVL RUN"
	UiThemeFactory.style_secondary_button(camp_btn, 11, 14, 13, 13, UiThemeFactory.ACCENT_LIME)
	camp_btn.pressed.connect(func() -> void:
		_launch_level(0, true)
	)
	cta_row.add_child(camp_btn)

	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 10)
	lv.add_child(sub_row)

	var cust_btn := Button.new()
	cust_btn.text = "CUSTOMIZE ENEMIES [E]"
	cust_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_secondary_button(cust_btn, 9, 12, 8, 12, UiThemeFactory.ACCENT_VIOLET)
	cust_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_enemy_modal.open_modal(GameState.get_level_data(_selected_level).flagship_enemy_slot)
	)
	sub_row.add_child(cust_btn)

	var lvls_btn := Button.new()
	lvls_btn.text = "BROWSE ALL 10 [L]"
	lvls_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_secondary_button(lvls_btn, 9, 12, 8, 12, UiThemeFactory.ACCENT_CYAN)
	lvls_btn.pressed.connect(func() -> void:
		SfxPlayer.play_nav()
		_switch_tab(GameState.MenuTab.LEVELS)
	)
	sub_row.add_child(lvls_btn)

	# Concise Controls Footer
	var ctrl_lbl := UiThemeFactory.make_label("WASD Move • Mouse Aim • LMB Fire • RMB Zoom • Space Jump • C Dash • 1–7 Guns • Tab Map", 10, UiThemeFactory.TEXT_MUTED)
	ctrl_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ctrl_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lv.add_child(ctrl_lbl)

	# Right Open Diorama Column w/ slim floating bottom-right badge card
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(right_col)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_col.add_child(spacer)

	var bot_row := HBoxContainer.new()
	bot_row.alignment = BoxContainer.ALIGNMENT_END
	bot_row.add_theme_constant_override("separation", 12)
	right_col.add_child(bot_row)

	# Flagship enemy quick-swap card
	var enemy_card := PanelContainer.new()
	enemy_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.036, 0.050, 0.098, 0.84), UiThemeFactory.BORDER_SUBTLE, 12, 1, 14, 12, 8))
	bot_row.add_child(enemy_card)
	var ech := HBoxContainer.new()
	ech.add_theme_constant_override("separation", 10)
	enemy_card.add_child(ech)

	_home_enemy_thumb = TextureRect.new()
	_home_enemy_thumb.custom_minimum_size = Vector2(46, 46)
	_home_enemy_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_home_enemy_thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ech.add_child(_home_enemy_thumb)

	var ecv := VBoxContainer.new()
	ecv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ech.add_child(ecv)
	ecv.add_child(UiThemeFactory.make_label("FLAGSHIP ENEMY", 9, UiThemeFactory.TEXT_MUTED, true))
	_home_enemy_lbl = UiThemeFactory.make_label("Scrap Drone", 13, UiThemeFactory.TEXT_PRIMARY, true)
	ecv.add_child(_home_enemy_lbl)

	var swap_mini := Button.new()
	swap_mini.text = "Swap Image"
	UiThemeFactory.style_secondary_button(swap_mini, 7, 9, 5, 11, UiThemeFactory.ACCENT_VIOLET)
	swap_mini.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_enemy_modal.open_modal(GameState.get_level_data(_selected_level).flagship_enemy_slot)
	)
	ech.add_child(swap_mini)

	# Compact Stats Pill Card
	var stats_card := PanelContainer.new()
	stats_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.036, 0.050, 0.098, 0.84), UiThemeFactory.BORDER_SUBTLE, 12, 1, 14, 14, 8))
	bot_row.add_child(stats_card)
	var sth := HBoxContainer.new()
	sth.add_theme_constant_override("separation", 18)
	stats_card.add_child(sth)

	_home_stats_clear = _stat_col(sth, "CLEARED", "0 / 10", UiThemeFactory.ACCENT_LIME)
	_home_stats_rank = _stat_col(sth, "SECTOR RANK", "—", UiThemeFactory.ACCENT_GOLD)
	_home_stats_score = _stat_col(sth, "BEST SCORE", "0", UiThemeFactory.ACCENT_CYAN)

	return wrap


func _stat_col(parent: Control, label: String, val: String, col: Color) -> Label:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	parent.add_child(v)
	var l := UiThemeFactory.make_label(label, 9, UiThemeFactory.TEXT_MUTED, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var vl := UiThemeFactory.make_label(val, 15, col, true)
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	v.add_child(vl)
	return vl


func _build_levels_pane() -> Control:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.032, 0.044, 0.088, 0.88), UiThemeFactory.BORDER_STRONG, 16, 1, 22, 20, 16))

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	var hdr := HBoxContainer.new()
	v.add_child(hdr)
	var title := UiThemeFactory.make_label("SELECT SECTOR (10 RANDOMLY GENERATED TEXTURED LEVELS)", 18, UiThemeFactory.TEXT_PRIMARY, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)
	var diff_tag := UiThemeFactory.make_label("Click any card to preview live in 3D • Double-click or press Launch to drop in", 11, UiThemeFactory.TEXT_MUTED)
	hdr.add_child(diff_tag)

	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	v.add_child(grid)

	_level_cards.clear()
	_level_enemy_thumbs.clear()
	_level_rank_lbls.clear()
	_level_score_lbls.clear()
	_level_lock_lbls.clear()

	for i in range(10):
		var lv: FpsLevelData = GameState.get_level_data(i)
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var idx_copy: int = i
		btn.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton:
				var mb := ev as InputEventMouseButton
				if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
					if mb.double_click and GameState.is_level_unlocked(idx_copy):
						_launch_level(idx_copy, false)
					else:
						SfxPlayer.play_nav()
						_select_level(idx_copy)
		)
		grid.add_child(btn)
		_level_cards.append(btn)

		var mc := MarginContainer.new()
		mc.set_anchors_preset(Control.PRESET_FULL_RECT)
		mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mc.add_theme_constant_override("margin_left", 8)
		mc.add_theme_constant_override("margin_right", 8)
		mc.add_theme_constant_override("margin_top", 8)
		mc.add_theme_constant_override("margin_bottom", 8)
		btn.add_child(mc)

		var cv := VBoxContainer.new()
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_theme_constant_override("separation", 5)
		mc.add_child(cv)

		# Split texture banner preview (wall + accent + floor) with enemy portrait overlay!
		var banner := Control.new()
		banner.size_flags_vertical = Control.SIZE_EXPAND_FILL
		banner.custom_minimum_size = Vector2(0, 108)
		banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		banner.clip_contents = true
		cv.add_child(banner)

		var tex_hb := HBoxContainer.new()
		tex_hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex_hb.add_theme_constant_override("separation", 1)
		tex_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		banner.add_child(tex_hb)
		for tk in ["wall", "accent", "floor"]:
			var tr := TextureRect.new()
			tr.texture = GameState.get_level_texture(i, tk)
			tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tex_hb.add_child(tr)

		var b_shade := ColorRect.new()
		b_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
		b_shade.color = Color(0.02, 0.03, 0.06, 0.28)
		b_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		banner.add_child(b_shade)

		# Floating flagship enemy thumbnail in center-right of banner
		var eth := TextureRect.new()
		eth.anchor_left = 0.48; eth.anchor_right = 0.98
		eth.anchor_top = 0.06; eth.anchor_bottom = 0.96
		eth.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		eth.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		eth.mouse_filter = Control.MOUSE_FILTER_IGNORE
		banner.add_child(eth)
		_level_enemy_thumbs.append(eth)

		# Top-left level number pill (crisp dark outline for readability over bright biomes)
		var num_lbl := UiThemeFactory.make_label("LV %02d" % (i + 1), 13, Color.WHITE, true)
		num_lbl.add_theme_constant_override("outline_size", 4)
		num_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.90))
		num_lbl.position = Vector2(7, 5)
		num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		banner.add_child(num_lbl)

		if lv.has_boss:
			var bl := UiThemeFactory.make_label("★ BOSS", 10, UiThemeFactory.ACCENT_GOLD, true)
			bl.add_theme_constant_override("outline_size", 4)
			bl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.92))
			bl.position = Vector2(7, 24)
			bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			banner.add_child(bl)

		var lck := UiThemeFactory.make_label("🔒 LOCKED", 10, UiThemeFactory.ACCENT_CRIMSON, true)
		lck.position = Vector2(7, 44)
		lck.visible = false
		lck.mouse_filter = Control.MOUSE_FILTER_IGNORE
		banner.add_child(lck)
		_level_lock_lbls.append(lck)

		var nm := UiThemeFactory.make_label(lv.level_title, 13, UiThemeFactory.TEXT_PRIMARY, true)
		nm.clip_text = true
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(nm)

		var tg := UiThemeFactory.make_label(lv.theme_tag, 10, lv.accent_color, true)
		tg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(tg)

		var bot := HBoxContainer.new()
		bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(bot)

		var sc_l := UiThemeFactory.make_label("Not cleared", 10, UiThemeFactory.TEXT_MUTED)
		sc_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bot.add_child(sc_l)
		_level_score_lbls.append(sc_l)

		var rk_l := UiThemeFactory.make_label("", 11, UiThemeFactory.ACCENT_GOLD, true)
		rk_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bot.add_child(rk_l)
		_level_rank_lbls.append(rk_l)

	# Bottom Seed + Launch Bar
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	v.add_child(bar)

	bar.add_child(UiThemeFactory.make_label("Random Seed:", 12, UiThemeFactory.TEXT_SECONDARY))
	_lvl_seed_edit = LineEdit.new()
	_lvl_seed_edit.custom_minimum_size = Vector2(180, 0)
	_lvl_seed_edit.placeholder_text = "Auto fresh random"
	_lvl_seed_edit.add_theme_stylebox_override("normal", UiThemeFactory.make_panel(Color(0.04, 0.06, 0.12, 0.94), UiThemeFactory.BORDER_SUBTLE, 8, 1, 0, 10, 6))
	_lvl_seed_edit.text_changed.connect(func(t: String) -> void:
		_custom_seed_text = t
		if _home_seed_edit != null and _home_seed_edit.text != t:
			_home_seed_edit.text = t
	)
	bar.add_child(_lvl_seed_edit)

	var r_btn := Button.new()
	r_btn.text = "🎲 Roll Seed"
	UiThemeFactory.style_secondary_button(r_btn, 8, 12, 7, 12)
	r_btn.pressed.connect(func() -> void:
		SfxPlayer.play_nav()
		var s: String = str(GameState.generate_fresh_seed())
		_custom_seed_text = s
		_lvl_seed_edit.text = s
		_home_seed_edit.text = s
	)
	bar.add_child(r_btn)

	var clr_btn := Button.new()
	clr_btn.text = "Auto Random"
	UiThemeFactory.style_secondary_button(clr_btn, 8, 10, 7, 11)
	clr_btn.pressed.connect(func() -> void:
		SfxPlayer.play_nav()
		_custom_seed_text = ""
		_lvl_seed_edit.text = ""
		_home_seed_edit.text = ""
	)
	bar.add_child(clr_btn)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(sp)

	var edit_en := Button.new()
	edit_en.text = "✎ Swap Sector Enemy Image"
	UiThemeFactory.style_secondary_button(edit_en, 9, 14, 8, 12, UiThemeFactory.ACCENT_VIOLET)
	edit_en.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_enemy_modal.open_modal(GameState.get_level_data(_selected_level).flagship_enemy_slot)
	)
	bar.add_child(edit_en)

	_lvl_launch_btn = Button.new()
	_lvl_launch_btn.text = "LAUNCH LEVEL 01 →"
	UiThemeFactory.style_primary_button(_lvl_launch_btn, 10, 24, 10, 14, UiThemeFactory.ACCENT_ORANGE, true)
	_lvl_launch_btn.pressed.connect(func() -> void:
		_launch_level(_selected_level, false)
	)
	bar.add_child(_lvl_launch_btn)

	return panel


func _build_arsenal_pane() -> Control:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.032, 0.044, 0.088, 0.88), UiThemeFactory.BORDER_STRONG, 16, 1, 22, 22, 16))

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 14)
	scroll.add_child(v)

	v.add_child(UiThemeFactory.make_label("7 UNLOCKABLE 3D GUNS  (Keys 1–7 / Mouse Wheel / Q)", 16, UiThemeFactory.ACCENT_CYAN, true))
	var wgrid := GridContainer.new()
	wgrid.columns = 4
	wgrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wgrid.add_theme_constant_override("h_separation", 10)
	wgrid.add_theme_constant_override("v_separation", 10)
	v.add_child(wgrid)

	for wid in WeaponDatabase.ORDER:
		var wd: Dictionary = WeaponDatabase.get_weapon(wid)
		var col: Color = wd["color"] as Color
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, col.darkened(0.25), 11, 1, 4, 12, 10))
		wgrid.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 4)
		card.add_child(cv)

		var th := HBoxContainer.new()
		cv.add_child(th)
		var slot_l := UiThemeFactory.make_label("[%d] %s" % [int(wd["slot"]), String(wd["name"])], 14, col, true)
		slot_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		th.add_child(slot_l)
		th.add_child(UiThemeFactory.make_label("LV %d+" % int(wd["intro_level"]), 10, UiThemeFactory.TEXT_MUTED, true))

		cv.add_child(UiThemeFactory.make_label(String(wd["tag"]), 10, UiThemeFactory.TEXT_SECONDARY, true))
		var desc := UiThemeFactory.make_label(String(wd["desc"]), 11, UiThemeFactory.TEXT_MUTED)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(desc)

		var eff_dmg: float = float(wd["damage"]) * float(wd["pellets"])
		var mag_str: String = "%d / ∞" % int(wd["mag_size"]) if bool(wd["infinite_reserve"]) else "%d / %d" % [int(wd["mag_size"]), int(wd["max_reserve"])]
		cv.add_child(UiThemeFactory.make_label("DMG: %d  •  RATE: %.1f/s  •  MAG: %s" % [int(round(eff_dmg)), float(wd["fire_rate"]), mag_str], 10, UiThemeFactory.TEXT_PRIMARY))

	v.add_child(UiThemeFactory.make_label("8 GLOWING 3D POWER-UPS & PICKUPS", 16, UiThemeFactory.ACCENT_GOLD, true))
	var pgrid := GridContainer.new()
	pgrid.columns = 4
	pgrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pgrid.add_theme_constant_override("h_separation", 10)
	pgrid.add_theme_constant_override("v_separation", 10)
	v.add_child(pgrid)

	for pid in PowerupDatabase.ALL_IDS:
		var pd: Dictionary = PowerupDatabase.get_powerup(pid)
		var col: Color = pd["color"] as Color
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, col.darkened(0.25), 11, 1, 4, 12, 10))
		pgrid.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 4)
		card.add_child(cv)
		var dur_s: String = "%ds BUFF" % int(pd["duration"]) if bool(pd["timed"]) else "INSTANT"
		var th := HBoxContainer.new()
		cv.add_child(th)
		var nl := UiThemeFactory.make_label("%s  %s" % [String(pd["glyph"]), String(pd["name"])], 13, col, true)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		th.add_child(nl)
		th.add_child(UiThemeFactory.make_label(dur_s, 10, UiThemeFactory.TEXT_SECONDARY, true))
		var d_l := UiThemeFactory.make_label(String(pd["desc"]), 11, UiThemeFactory.TEXT_MUTED)
		d_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(d_l)

	return panel


func _switch_tab(tab: int) -> void:
	_active_tab = clampi(tab, 0, 2)
	_home_pane.visible = (_active_tab == GameState.MenuTab.HOME)
	_levels_pane.visible = (_active_tab == GameState.MenuTab.LEVELS)
	_arsenal_pane.visible = (_active_tab == GameState.MenuTab.ARSENAL)
	for i in range(_tab_btns.size()):
		UiThemeFactory.style_pill_toggle(_tab_btns[i], i == _active_tab, UiThemeFactory.ACCENT_CYAN, 12, 14, 6)


func _select_level(idx: int) -> void:
	_selected_level = clampi(idx, 0, GameState.get_level_count() - 1)
	GameState.current_level_index = _selected_level
	_update_diorama_for_level(_selected_level)
	_refresh_all()


func _on_enemies_customized() -> void:
	var lv: FpsLevelData = GameState.get_level_data(_selected_level)
	_refresh_diorama_enemies(lv.fog_color)
	_refresh_all()


func _refresh_all() -> void:
	var lv: FpsLevelData = GameState.get_level_data(_selected_level)
	var unlocked: bool = GameState.is_level_unlocked(_selected_level)
	var custom_cnt: int = GameState.get_custom_enemy_count()
	_custom_enemies_btn.text = "UPLOAD ENEMY IMAGES (%d CUSTOM)" % custom_cnt if custom_cnt > 0 else "UPLOAD ENEMY IMAGES"

	# Home summary
	_home_sector_badge.text = "LEVEL %02d / 10%s" % [_selected_level + 1, "  •  ★ BOSS" if lv.has_boss else ""]
	_home_sector_badge.add_theme_color_override("font_color", lv.accent_color)
	_home_sector_tag.text = lv.theme_tag
	_home_sector_title.text = lv.level_title
	_home_sector_brief.text = lv.briefing

	var kinds: Array[String] = ["wall", "accent", "floor", "ceiling"]
	for i in range(4):
		_home_swatches[i].texture = GameState.get_level_texture(_selected_level, kinds[i])

	var fslot: int = lv.flagship_enemy_slot
	_home_enemy_thumb.texture = GameState.get_effective_enemy_texture(fslot)
	_home_enemy_lbl.text = GameState.get_effective_enemy_name(fslot)

	var rec: Dictionary = GameState.get_level_record(_selected_level)
	_home_stats_clear.text = "%d / 10" % GameState.get_cleared_count()
	_home_stats_rank.text = String(rec.get("best_rank", "—")) if bool(rec.get("cleared", false)) else "—"
	_home_stats_score.text = str(int(rec.get("best_score", 0)))

	_home_play_btn.disabled = not unlocked
	_home_play_btn.text = ("PLAY LEVEL %02d" % (_selected_level + 1)) if unlocked else "🔒 LOCKED"
	UiThemeFactory.style_primary_button(_home_play_btn, 11, 20, 13, 16, lv.accent_color, lv.accent_color.get_luminance() > 0.50)

	_lvl_launch_btn.disabled = not unlocked
	_lvl_launch_btn.text = ("LAUNCH LEVEL %02d →" % (_selected_level + 1)) if unlocked else "🔒 CLEAR PREVIOUS LEVEL"
	UiThemeFactory.style_primary_button(_lvl_launch_btn, 10, 24, 10, 14, lv.accent_color, lv.accent_color.get_luminance() > 0.50)

	# 10 Level Cards
	for i in range(10):
		var clv: FpsLevelData = GameState.get_level_data(i)
		var is_sel: bool = (i == _selected_level)
		var is_unl: bool = GameState.is_level_unlocked(i)
		var border_c: Color = clv.accent_color if is_sel else (UiThemeFactory.BORDER_STRONG if is_unl else Color("#232B40"))
		var bg_c: Color = Color(0.11, 0.16, 0.29, 0.96) if is_sel else UiThemeFactory.BG_CARD
		var sb := UiThemeFactory.make_panel(bg_c, border_c, 11, 2 if is_sel else 1, 10 if is_sel else 3, 0, 0)
		var hsb := UiThemeFactory.make_panel(bg_c.lightened(0.08), clv.accent_color.lightened(0.2), 11, 2, 10, 0, 0)
		_level_cards[i].add_theme_stylebox_override("normal", sb)
		_level_cards[i].add_theme_stylebox_override("hover", hsb)
		_level_cards[i].add_theme_stylebox_override("pressed", sb)
		_level_cards[i].add_theme_stylebox_override("focus", hsb)

		_level_enemy_thumbs[i].texture = GameState.get_effective_enemy_texture(clv.flagship_enemy_slot)
		_level_lock_lbls[i].visible = not is_unl
		var crec: Dictionary = GameState.get_level_record(i)
		if bool(crec.get("cleared", false)):
			_level_score_lbls[i].text = "Best %d • %.1fs" % [int(crec.get("best_score", 0)), float(crec.get("best_time", 0.0))]
			_level_score_lbls[i].add_theme_color_override("font_color", UiThemeFactory.ACCENT_LIME)
			_level_rank_lbls[i].text = String(crec.get("best_rank", ""))
		else:
			var gun_hint: String = String(clv.weapon_drop_ids[0]).to_upper() if not clv.weapon_drop_ids.is_empty() else ""
			_level_score_lbls[i].text = ("Drop: " + gun_hint) if not gun_hint.is_empty() else "Ready"
			_level_score_lbls[i].add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
			_level_rank_lbls[i].text = ""


func _parse_seed_or_random() -> int:
	var txt: String = _custom_seed_text.strip_edges()
	if txt.is_empty():
		return GameState.generate_fresh_seed()
	if txt.is_valid_int():
		var v: int = abs(txt.to_int())
		return v if v > 0 else GameState.generate_fresh_seed()
	return abs(txt.hash()) % 9999999 + 1


func _launch_level(idx: int, is_campaign: bool) -> void:
	if not GameState.is_level_unlocked(idx) and not is_campaign:
		return
	SfxPlayer.play_ui_click()
	GameState.current_level_index = idx
	GameState.campaign_mode = is_campaign
	if is_campaign and idx == 0:
		GameState.reset_campaign_loadout()
	GameState.current_seed = _parse_seed_or_random()
	get_tree().change_scene_to_file(GameState.FPS_GAME_SCENE)
