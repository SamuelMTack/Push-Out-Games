extends Control
## Main Menu for Geode Smasher.
## Features the procedural 4K crystal grotto backdrop shader, live orbiting mouse-lit
## faceted showcase crystals in 6 different shapes, studio icon emblem, Codex summary,
## and direct access to Play, Gem Vault, and 4K Display Settings.

const ICON_TEX := preload("res://assets/branding/geode_smasher_icon.png")
const BACKDROP_SHADER := preload("res://shaders/cavern_backdrop.gdshader")
const SHIMMER_SHADER := preload("res://shaders/gem_sparkle.gdshader")
const SETTINGS_MODAL_SCRIPT := preload("res://scripts/settings_modal.gd")
const VAULT_MODAL_SCRIPT := preload("res://scripts/vault_modal.gd")

var _bg_mat: ShaderMaterial
var _crystal_stage: Control
var _card: PanelContainer
var _stats_lbl: Label
var _play_btn: Button
var _time: float = 0.0
var _light_dir: Vector2 = Vector2(-0.45, -0.82)
var _modal: Control = null

var _showcase_gems: Array[Dictionary] = [
	{"mineral_id": "astral_prismite", "shape_id": "starburst", "luster_id": "prismatic", "seed": 11, "ax": 0.13, "ay": 0.24, "r": 54.0, "spd": 1.1},
	{"mineral_id": "amethyst", "shape_id": "prism", "luster_id": "radiant", "seed": 22, "ax": 0.87, "ay": 0.25, "r": 50.0, "spd": 0.9},
	{"mineral_id": "ruby", "shape_id": "heart", "luster_id": "flawless", "seed": 33, "ax": 0.11, "ay": 0.62, "r": 46.0, "spd": 1.25},
	{"mineral_id": "aquamarine", "shape_id": "teardrop", "luster_id": "radiant", "seed": 44, "ax": 0.89, "ay": 0.60, "r": 48.0, "spd": 1.05},
	{"mineral_id": "emerald", "shape_id": "emerald_cut", "luster_id": "flawless", "seed": 55, "ax": 0.20, "ay": 0.85, "r": 40.0, "spd": 0.85},
	{"mineral_id": "moonstone", "shape_id": "crescent", "luster_id": "radiant", "seed": 66, "ax": 0.81, "ay": 0.84, "r": 42.0, "spd": 1.15},
]
var _motes: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for _i in range(38):
		_motes.append({
			"nx": randf(),
			"ny": randf(),
			"r": randf_range(1.5, 4.0),
			"spd": randf_range(0.014, 0.036),
			"phase": randf() * TAU,
			"col": [UiTheme.ACCENT_AMETHYST, UiTheme.ACCENT_CYAN, UiTheme.ACCENT_GOLD][randi() % 3],
		})
	_build_ui()
	_refresh_summary()
	_update_card_size()
	resized.connect(_update_card_size)


func _process(delta: float) -> void:
	_time += delta
	if _bg_mat != null:
		_bg_mat.set_shader_parameter("time_sec", _time)
		var cycle_h: float = fposmod(0.72 + sin(_time * 0.16) * 0.14, 1.0)
		_bg_mat.set_shader_parameter("gem_aura_col", Color.from_hsv(cycle_h, 0.62, 1.0, 1.0))

	if size.x > 10.0 and size.y > 10.0:
		var m := get_local_mouse_position()
		var rel := (m - size * 0.5) / maxf(80.0, minf(size.x, size.y) * 0.5)
		var target := Vector2(clampf(rel.x, -1.0, 1.0), clampf(rel.y, -1.0, 1.0))
		if target.length() < 0.15:
			target = Vector2(-0.45, -0.82)
		_light_dir = _light_dir.lerp(target.normalized(), minf(1.0, delta * 8.0))

	for pt in _motes:
		pt["ny"] = float(pt["ny"]) - float(pt["spd"]) * delta
		if float(pt["ny"]) < -0.05:
			pt["ny"] = 1.05
			pt["nx"] = randf()

	if _crystal_stage != null:
		_crystal_stage.queue_redraw()


func _draw_crystal_stage() -> void:
	var w: float = _crystal_stage.size.x
	var h: float = _crystal_stage.size.y
	if w <= 10.0 or h <= 10.0:
		return

	# Drifting cavern dust & crystal glints
	for pt in _motes:
		var px: float = float(pt["nx"]) * w + sin(_time * 1.4 + float(pt["phase"])) * 16.0
		var py: float = float(pt["ny"]) * h
		var c: Color = pt["col"]
		var al: float = 0.18 + 0.42 * (0.5 + 0.5 * sin(_time * 2.5 + float(pt["phase"])))
		_crystal_stage.draw_circle(Vector2(px, py), float(pt["r"]) * 1.6, Color(c.r, c.g, c.b, al * 0.24))
		_crystal_stage.draw_circle(Vector2(px, py), float(pt["r"]), Color(c.r, c.g, c.b, al))

	# 6 Live Orbiting Faceted Showcase Gems reacting to mouse tilt!
	var scale_k: float = clampf(minf(w / 1280.0, h / 720.0), 0.72, 1.65)
	for g in _showcase_gems:
		var spd: float = float(g["spd"])
		var seed_i: int = int(g["seed"])
		var gx: float = float(g["ax"]) * w + sin(_time * 0.65 * spd + float(seed_i)) * 16.0
		var gy: float = float(g["ay"]) * h + cos(_time * 0.90 * spd + float(seed_i)) * 14.0
		var rot: float = sin(_time * 0.75 * spd + float(seed_i)) * 0.18
		GemRenderer.draw_gem(_crystal_stage, Vector2(gx, gy), float(g["r"]) * scale_k, g, _time, _light_dir, 0.92, true, rot)


func _build_ui() -> void:
	# 1. Procedural 4K Subterranean Crystal Grotto Shader Backdrop
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_mat = ShaderMaterial.new()
	_bg_mat.shader = BACKDROP_SHADER
	_bg_mat.set_shader_parameter("focus_uv", Vector2(0.5, 0.5))
	_bg_mat.set_shader_parameter("aura_strength", 0.34)
	bg.material = _bg_mat
	add_child(bg)

	# 2. Live Animated Showcase Crystals Layer
	_crystal_stage = Control.new()
	_crystal_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crystal_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crystal_stage.draw.connect(_draw_crystal_stage)
	add_child(_crystal_stage)

	# 3. Centered Lapidary Title Card
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(520, 520)
	_card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.08, 0.07, 0.15, 0.91), UiTheme.BORDER_GOLD, 20, 2, 26, 34, 26
	))
	center.add_child(_card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_child(v)

	# Icon
	var ico_c := CenterContainer.new()
	v.add_child(ico_c)
	var ico := TextureRect.new()
	ico.texture = ICON_TEX
	ico.custom_minimum_size = Vector2(126, 126)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico_c.add_child(ico)

	# Title & tagline
	var title := UiTheme.make_label("GEODE SMASHER", 36, UiTheme.ACCENT_GOLD, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	var subtitle := UiTheme.make_label(
		"Fracture volcanic stone by click location & resonance to unearth 18 shiny minerals across 12 faceted gem cuts",
		13, UiTheme.TEXT_SOFT
	)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(subtitle)

	_stats_lbl = UiTheme.make_label("", 12, UiTheme.ACCENT_CYAN)
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_stats_lbl)

	# Primary Play / Continue Button with prismatic sheen sweep!
	_play_btn = Button.new()
	_play_btn.text = "SMASH GEODES"
	_play_btn.custom_minimum_size = Vector2(0, 52)
	_play_btn.clip_contents = true
	UiTheme.style_button(_play_btn, UiTheme.BORDER_GOLD, 18, true, 12)
	_play_btn.pressed.connect(_on_play_pressed)
	v.add_child(_play_btn)

	var sheen := ColorRect.new()
	sheen.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var smat := ShaderMaterial.new()
	smat.shader = SHIMMER_SHADER
	smat.set_shader_parameter("rainbow_mode", true)
	smat.set_shader_parameter("intensity", 0.24)
	sheen.material = smat
	_play_btn.add_child(sheen)

	# Secondary row: Vault + Settings
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	v.add_child(btn_row)

	var vault_btn := Button.new()
	vault_btn.text = "GEM VAULT & CODEX"
	vault_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vault_btn.custom_minimum_size = Vector2(0, 42)
	UiTheme.style_button(vault_btn, UiTheme.BORDER_AMETHYST, 13, false, 10)
	vault_btn.pressed.connect(_open_vault)
	btn_row.add_child(vault_btn)

	var set_btn := Button.new()
	set_btn.text = "SETTINGS & 4K"
	set_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_btn.custom_minimum_size = Vector2(0, 42)
	UiTheme.style_button(set_btn, UiTheme.BORDER_CYAN, 13, false, 10)
	set_btn.pressed.connect(_open_settings)
	btn_row.add_child(set_btn)

	if not OS.has_feature("web"):
		var quit_btn := Button.new()
		quit_btn.text = "QUIT"
		quit_btn.custom_minimum_size = Vector2(0, 36)
		UiTheme.style_button(quit_btn, UiTheme.BORDER_SLATE, 13, false, 9)
		quit_btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			get_tree().quit()
		)
		v.add_child(quit_btn)

	var foot := UiTheme.make_label("Push-Out Games  •  Godot 4.8  •  Tip: Strike Core, Crown, Flanks, Base & Glowing Veins for different gem shapes!", 11, UiTheme.TEXT_MUTED)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(foot)


func _refresh_summary() -> void:
	if GameState.has_existing_save:
		var prog := GameState.get_codex_progress()
		_play_btn.text = "CONTINUE SMASHING"
		_stats_lbl.text = "Coins: %s   •   Geodes: %s   •   Minerals: %d/%d   •   Shapes: %d/%d" % [
			GemData.format_number(float(GameState.coins)),
			GemData.format_number(float(GameState.geodes_smashed)),
			int(prog["minerals_found"]), int(prog["minerals_total"]),
			int(prog["shapes_found"]), int(prog["shapes_total"]),
		]
	else:
		_play_btn.text = "START SMASHING GEODES"
		_stats_lbl.text = "18 Shiny Minerals  •  12 Faceted Shapes  •  6 Geode Tiers  •  Interactive Facet Lighting"


func _update_card_size() -> void:
	if _card == null:
		return
	var vp := get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	_card.custom_minimum_size = Vector2(
		clampf(vp.x * 0.42, 460.0, 580.0),
		clampf(vp.y * 0.72, 470.0, 590.0)
	)


func _on_play_pressed() -> void:
	SfxPlayer.play_vein_crit(2)
	get_tree().change_scene_to_file("res://scenes/game_world.tscn")


func _open_vault() -> void:
	if _modal != null:
		return
	SfxPlayer.play_ui_click()
	var m: VaultModal = VAULT_MODAL_SCRIPT.new() as VaultModal
	m.closed.connect(func() -> void:
		_modal = null
		_refresh_summary()
	)
	_modal = m
	add_child(m)


func _open_settings() -> void:
	if _modal != null:
		return
	SfxPlayer.play_ui_click()
	var m: SettingsModal = SETTINGS_MODAL_SCRIPT.new() as SettingsModal
	m.show_reset_button = GameState.has_existing_save
	m.closed.connect(func() -> void:
		_modal = null
		_refresh_summary()
	)
	m.reset_requested.connect(_refresh_summary)
	_modal = m
	add_child(m)
