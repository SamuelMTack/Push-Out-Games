extends Control

signal modal_closed()

var is_modal_overlay: bool = false

@onready var background_rect: TextureRect = %Background
@onready var options_panel: PanelContainer = %OptionsPanel
@onready var back_button: Button = %BackButton
@onready var window_mode_button: OptionButton = %WindowModeButton
@onready var resolution_button: OptionButton = %ResolutionButton
@onready var resolution_note_label: Label = %ResolutionNoteLabel
@onready var ui_scale_label: Label = %UiScaleLabel
@onready var ui_scale_slider: HSlider = %UiScaleSlider
@onready var ui_scale_reset_button: Button = %UiScaleResetButton
@onready var output_label: Label = %OutputLabel
@onready var master_volume_label: Label = %MasterVolumeLabel
@onready var volume_slider: HSlider = %VolumeSlider
@onready var music_volume_label: Label = %MusicVolumeLabel
@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_volume_label: Label = %SfxVolumeLabel
@onready var sfx_slider: HSlider = %SfxSlider
@onready var reduce_shake_check: CheckButton = %ReduceShakeCheck
@onready var reset_section: VBoxContainer = %ResetSection
@onready var reset_button: Button = %ResetButton
@onready var confirm_reset_dialog: ConfirmationDialog = %ConfirmResetDialog

var _syncing: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if is_modal_overlay:
		if background_rect:
			background_rect.visible = false
		if reset_section:
			reset_section.visible = false

	var ds := get_node_or_null("/root/DisplaySettings")
	if ds != null:
		ds.display_mode = ds.get_synced_display_mode()

	_setup_dropdowns()
	_connect_signals()
	_update_panel_size()
	_refresh_controls()
	if window_mode_button != null:
		window_mode_button.grab_focus()


func _exit_tree() -> void:
	var ds := get_node_or_null("/root/DisplaySettings")
	if ds != null and ds.display_changed.is_connected(_on_display_changed):
		ds.display_changed.disconnect(_on_display_changed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu_back") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE):
		_on_back_pressed()
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _setup_dropdowns() -> void:
	window_mode_button.clear()
	resolution_button.clear()

	var ds := get_node_or_null("/root/DisplaySettings")
	if ds != null:
		window_mode_button.add_item("Windowed (Resizable)", ds.DisplayMode.WINDOWED)
		window_mode_button.add_item("Borderless Fullscreen", ds.DisplayMode.BORDERLESS_FULLSCREEN)
		if not OS.has_feature("web"):
			window_mode_button.add_item("Exclusive Fullscreen", ds.DisplayMode.EXCLUSIVE_FULLSCREEN)

		for i in range(ds.RESOLUTION_PRESETS.size()):
			resolution_button.add_item(String(ds.RESOLUTION_PRESETS[i]["label"]), i)

		ui_scale_slider.min_value = ds.MIN_UI_SCALE
		ui_scale_slider.max_value = ds.MAX_UI_SCALE
		ui_scale_slider.step = 0.05
	else:
		window_mode_button.add_item("Windowed", 0)
		window_mode_button.add_item("Fullscreen", 1)

	_style_option_popup(window_mode_button)
	_style_option_popup(resolution_button)


func _style_option_popup(opt: OptionButton) -> void:
	var popup := opt.get_popup()
	if popup == null:
		return
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.11, 0.04, 0.13, 0.98)
	bg.border_color = Color(0.68, 0.46, 0.58, 0.92)
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(6)
	bg.content_margin_left = 8
	bg.content_margin_right = 8
	bg.content_margin_top = 6
	bg.content_margin_bottom = 6

	var hov := StyleBoxFlat.new()
	hov.bg_color = Color(0.35, 0.16, 0.26, 0.98)
	hov.border_color = Color(1.0, 0.85, 0.35, 1.0)
	hov.set_border_width_all(1)
	hov.set_corner_radius_all(4)

	popup.add_theme_stylebox_override("panel", bg)
	popup.add_theme_stylebox_override("hover", hov)
	popup.add_theme_font_size_override("font_size", 14)
	popup.add_theme_color_override("font_color", Color(0.97, 0.93, 0.90, 1.0))
	popup.add_theme_color_override("font_hover_color", Color(1.0, 0.88, 0.42, 1.0))


func _connect_signals() -> void:
	resized.connect(_on_resized)
	window_mode_button.item_selected.connect(_on_window_mode_selected)
	resolution_button.item_selected.connect(_on_resolution_selected)
	ui_scale_slider.value_changed.connect(_on_ui_scale_changed)
	ui_scale_reset_button.pressed.connect(func() -> void:
		_play_click()
		var ds := get_node_or_null("/root/DisplaySettings")
		if ds != null:
			ds.set_ui_scale(1.0)
	)
	volume_slider.value_changed.connect(_on_master_volume_changed)
	music_slider.value_changed.connect(_on_music_volume_changed)
	sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	reduce_shake_check.toggled.connect(_on_reduce_shake_toggled)
	back_button.pressed.connect(_on_back_pressed)
	reset_button.pressed.connect(_on_reset_pressed)
	confirm_reset_dialog.confirmed.connect(_on_reset_confirmed)

	var ds := get_node_or_null("/root/DisplaySettings")
	if ds != null and not ds.display_changed.is_connected(_on_display_changed):
		ds.display_changed.connect(_on_display_changed)


func _on_resized() -> void:
	_update_panel_size()
	_refresh_output_readout()


func _on_display_changed() -> void:
	_refresh_controls()
	call_deferred("_refresh_output_readout")


func _update_panel_size() -> void:
	if options_panel == null:
		return
	var vp := get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	var max_w := maxf(380.0, vp.x - 40.0)
	var max_h := maxf(360.0, vp.y - 40.0)
	var target_w := clampf(vp.x * 0.50, minf(540.0, max_w), minf(660.0, max_w))
	var target_h := clampf(vp.y * 0.86, minf(500.0, max_h), minf(660.0, max_h))
	options_panel.custom_minimum_size = Vector2(target_w, target_h)


func _refresh_controls() -> void:
	var ds := get_node_or_null("/root/DisplaySettings")
	if ds == null:
		return

	_syncing = true

	var active_mode: int = ds.display_mode
	var mode_idx := window_mode_button.get_item_index(active_mode)
	if mode_idx != -1:
		window_mode_button.select(mode_idx)

	var preset_idx: int = ds.get_resolution_preset_index()
	if preset_idx != -1:
		resolution_button.select(preset_idx)

	var is_web := OS.has_feature("web")
	var is_windowed: bool = (active_mode == ds.DisplayMode.WINDOWED)
	resolution_button.disabled = is_web or (not is_windowed)

	if is_web:
		resolution_note_label.text = "Browser canvas scales automatically to your display."
	elif not is_windowed:
		resolution_note_label.text = "Fullscreen renders at your monitor's native resolution (up to 4K+). Press F11 or Alt+Enter anytime."
	else:
		resolution_note_label.text = "Choose a preset up to 4K (3840×2160) or drag window edges freely. Press F11 / Alt+Enter for Fullscreen."

	ui_scale_slider.set_value_no_signal(ds.ui_scale)
	ui_scale_label.text = "UI Scale: %d%%" % int(round(ds.ui_scale * 100.0))
	ui_scale_reset_button.visible = absf(ds.ui_scale - 1.0) > 0.01

	volume_slider.set_value_no_signal(ds.master_volume)
	master_volume_label.text = "Master Volume: %d%%" % int(round(ds.master_volume * 100.0))

	music_slider.set_value_no_signal(ds.music_volume)
	music_volume_label.text = "Music Volume: %d%%" % int(round(ds.music_volume * 100.0))

	sfx_slider.set_value_no_signal(ds.sfx_volume)
	sfx_volume_label.text = "SFX Volume: %d%%" % int(round(ds.sfx_volume * 100.0))

	reduce_shake_check.set_pressed_no_signal(ds.reduce_screen_shake)

	_syncing = false
	_refresh_output_readout()


func _refresh_output_readout() -> void:
	if output_label == null:
		return
	var ds := get_node_or_null("/root/DisplaySettings")
	if ds == null:
		return
	var phys: Vector2i = ds.get_active_render_resolution()
	var eff_scale: float = ds.get_effective_scale()
	var tier_tag := ""
	if phys.x >= 3840 or phys.y >= 2160:
		tier_tag = " (4K UHD)"
	elif phys.x >= 2560 or phys.y >= 1440:
		tier_tag = " (QHD)"
	elif phys.x >= 1920 or phys.y >= 1080:
		tier_tag = " (Full HD)"
	output_label.text = "Active Output: %d × %d%s  •  Render Scale: %.2f×" % [phys.x, phys.y, tier_tag, eff_scale]


func _play_click() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("ui_click", 0.04, 0.85)


func _on_window_mode_selected(index: int) -> void:
	if _syncing:
		return
	_play_click()
	var ds := get_node_or_null("/root/DisplaySettings")
	if ds != null:
		ds.set_display_mode(window_mode_button.get_item_id(index))


func _on_resolution_selected(index: int) -> void:
	if _syncing:
		return
	_play_click()
	var ds := get_node_or_null("/root/DisplaySettings")
	if ds != null and index >= 0 and index < ds.RESOLUTION_PRESETS.size():
		ds.set_resolution(ds.RESOLUTION_PRESETS[index]["size"])


func _on_ui_scale_changed(val: float) -> void:
	if _syncing:
		return
	var ds := get_node_or_null("/root/DisplaySettings")
	if ds != null:
		ds.set_ui_scale(val)


func _on_master_volume_changed(val: float) -> void:
	if _syncing:
		return
	master_volume_label.text = "Master Volume: %d%%" % int(round(val * 100.0))
	var ds := get_node_or_null("/root/DisplaySettings")
	if ds != null:
		ds.set_master_volume(val)


func _on_music_volume_changed(val: float) -> void:
	if _syncing:
		return
	music_volume_label.text = "Music Volume: %d%%" % int(round(val * 100.0))
	var ds := get_node_or_null("/root/DisplaySettings")
	if ds != null:
		ds.set_music_volume(val)


func _on_sfx_volume_changed(val: float) -> void:
	if _syncing:
		return
	sfx_volume_label.text = "SFX Volume: %d%%" % int(round(val * 100.0))
	var ds := get_node_or_null("/root/DisplaySettings")
	if ds != null:
		ds.set_sfx_volume(val)


func _on_reduce_shake_toggled(enabled: bool) -> void:
	if _syncing:
		return
	_play_click()
	var ds := get_node_or_null("/root/DisplaySettings")
	if ds != null:
		ds.set_reduce_screen_shake(enabled)


func _on_reset_pressed() -> void:
	_play_click()
	confirm_reset_dialog.popup_centered()


func _on_reset_confirmed() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		gm.reset_progress()
	reset_button.text = "Progress Cleared!"
	reset_button.disabled = true


func _on_back_pressed() -> void:
	_play_click()
	if is_modal_overlay:
		modal_closed.emit()
		queue_free()
	else:
		get_tree().change_scene_to_file("res://title_screen.tscn")
