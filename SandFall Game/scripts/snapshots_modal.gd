class_name SnapshotsModal
extends Control
## 4-slot persistent Quick-Save / Load World Snapshot modal with mini thumbnails & HD PNG export.

signal closed
signal snapshot_loaded(slot: int)

var _canvas_ref: SandCanvas
var _grid: GridContainer
var _status_lbl: Label


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.03, 0.07, 0.78)
	backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			close_modal()
	)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(720, 470)
	card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.ACCENT_VIOLET, 14, 2, 24, 22, 18
	))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	vbox.add_child(hdr)

	var tbox := VBoxContainer.new()
	tbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(tbox)

	var title := Label.new()
	title.text = "WORLD SNAPSHOTS"
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", UiThemeFactory.ACCENT_VIOLET)
	tbox.add_child(title)

	var sub := Label.new()
	sub.text = "Save up to 4 full pixel-physics worlds locally, or capture a crisp 4x PNG screenshot."
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	tbox.add_child(sub)

	var png_btn := Button.new()
	png_btn.text = "EXPORT PNG"
	UiThemeFactory.style_primary_button(png_btn, 8, 14, 7, 12, UiThemeFactory.ACCENT_EMERALD)
	png_btn.pressed.connect(_on_export_png)
	hdr.add_child(png_btn)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	UiThemeFactory.style_secondary_button(close_btn, 8, 14, 7, 12)
	close_btn.pressed.connect(close_modal)
	hdr.add_child(close_btn)

	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	vbox.add_child(_grid)

	_status_lbl = Label.new()
	_status_lbl.text = ""
	_status_lbl.add_theme_font_size_override("font_size", 11)
	_status_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_status_lbl)


func open_modal(canvas: SandCanvas) -> void:
	_canvas_ref = canvas
	_status_lbl.text = ""
	SfxPlayer.play_ui()
	_refresh()
	visible = true


func close_modal() -> void:
	if visible:
		SfxPlayer.play_ui()
		visible = false
		closed.emit()


func _refresh() -> void:
	for ch in _grid.get_children():
		ch.queue_free()

	for slot in range(GameState.SNAPSHOT_SLOTS):
		var info: Dictionary = GameState.get_snapshot_info(slot)
		var exists: bool = bool(info.get("exists", false))

		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.size_flags_vertical = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
			Color(0.07, 0.10, 0.19, 0.94),
			UiThemeFactory.ACCENT_VIOLET if exists else UiThemeFactory.BORDER_SUBTLE,
			10, 1, 4, 12, 10
		))
		_grid.add_child(p)

		var pv := VBoxContainer.new()
		pv.add_theme_constant_override("separation", 8)
		p.add_child(pv)

		var top := HBoxContainer.new()
		pv.add_child(top)
		var slbl := Label.new()
		slbl.text = "SLOT %d" % (slot + 1)
		slbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slbl.add_theme_font_size_override("font_size", 13)
		slbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
		top.add_child(slbl)

		var meta := Label.new()
		meta.text = String(info.get("meta", "Empty Slot")) if exists else "Empty Slot"
		meta.add_theme_font_size_override("font_size", 11)
		meta.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
		top.add_child(meta)

		var thumb_wrap := PanelContainer.new()
		thumb_wrap.custom_minimum_size = Vector2(0, 96)
		thumb_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		thumb_wrap.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#060912"), UiThemeFactory.BORDER_SUBTLE, 7, 1, 0, 2, 2))
		pv.add_child(thumb_wrap)

		if exists and info.get("thumb", null) != null:
			var tr := TextureRect.new()
			tr.texture = info["thumb"] as Texture2D
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			thumb_wrap.add_child(tr)
		else:
			var empty_l := Label.new()
			empty_l.text = "No World Saved"
			empty_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			empty_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			empty_l.add_theme_font_size_override("font_size", 12)
			empty_l.add_theme_color_override("font_color", Color("#475B82"))
			thumb_wrap.add_child(empty_l)

		var brow := HBoxContainer.new()
		brow.add_theme_constant_override("separation", 6)
		pv.add_child(brow)

		var save_btn := Button.new()
		save_btn.text = "OVERWRITE" if exists else "SAVE HERE"
		save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiThemeFactory.style_primary_button(save_btn, 7, 8, 5, 11, UiThemeFactory.ACCENT_VIOLET)
		save_btn.pressed.connect(func() -> void:
			if _canvas_ref != null and _canvas_ref.sim != null:
				if GameState.save_snapshot(slot, _canvas_ref.sim):
					SfxPlayer.play_snapshot()
					_status_lbl.text = "Saved world to Slot %d!" % (slot + 1)
					_refresh()
		)
		brow.add_child(save_btn)

		var load_btn := Button.new()
		load_btn.text = "LOAD"
		load_btn.disabled = not exists
		load_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiThemeFactory.style_secondary_button(load_btn, 7, 8, 5, 11, UiThemeFactory.ACCENT_CYAN)
		load_btn.pressed.connect(func() -> void:
			if _canvas_ref != null and _canvas_ref.sim != null:
				var snap: Dictionary = GameState.load_snapshot(slot)
				if not snap.is_empty() and _canvas_ref.sim.import_snapshot(snap, true):
					_canvas_ref.refresh_after_snapshot()
					SfxPlayer.play_ui()
					snapshot_loaded.emit(slot)
					visible = false
					closed.emit()
		)
		brow.add_child(load_btn)

		if exists:
			var del_btn := Button.new()
			del_btn.text = "✕"
			UiThemeFactory.style_secondary_button(del_btn, 7, 9, 5, 11, UiThemeFactory.ACCENT_CORAL)
			del_btn.pressed.connect(func() -> void:
				SfxPlayer.play_ui()
				GameState.delete_snapshot(slot)
				_status_lbl.text = "Cleared Slot %d." % (slot + 1)
				_refresh()
			)
			brow.add_child(del_btn)


func _on_export_png() -> void:
	if _canvas_ref == null:
		return
	var saved_path: String = GameState.export_canvas_png(_canvas_ref)
	if not saved_path.is_empty():
		SfxPlayer.play_snapshot()
		_status_lbl.text = "Exported PNG -> %s" % saved_path
	else:
		_status_lbl.text = "Could not export PNG."
