class_name CapsuleRevealModal
extends Control
## Celebratory animated Capsule Crack-Open & Gallery Image Reveal Modal.
## Plays a tactile capsule shake -> crack -> burst-open animation, then unveils
## the unearthed Gallery Image, discovery depth, caption, and coin bounty!

signal open_in_gallery_requested(capsule_index: int)
signal closed()

const CRACK_DUR := 0.92

var _capsule_index: int = -1
var _first_time: bool = true
var _bounty: float = 0.0
var _depth_m: float = 0.0
var _accent: Color = UiThemeFactory.ACCENT_GOLD

var _anim_t: float = 0.0
var _cracked: bool = false
var _confetti: Array[Dictionary] = []

var _anim_stage: Control
var _reveal_card: PanelContainer
var _badge_row: HBoxContainer
var _status_badge: PanelContainer
var _rarity_badge: PanelContainer
var _bounty_badge: PanelContainer
var _art_tex: TextureRect
var _title_lbl: Label
var _meta_lbl: Label
var _caption_lbl: Label
var _btn_gallery: Button
var _btn_continue: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		if k.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			if not _cracked:
				_finish_crack_now()
			else:
				SfxPlayer.play_ui_click()
				close_modal()
			get_viewport().set_input_as_handled()


func open_reveal(capsule_index: int, first_time: bool, bounty: float, depth_m: float) -> void:
	_capsule_index = capsule_index
	_first_time = first_time
	_bounty = bounty
	_depth_m = depth_m
	_anim_t = 0.0
	_cracked = false
	_confetti.clear()

	var data: GalleryImageData = GameState.get_gallery_data(capsule_index)
	_accent = data.accent_color
	_art_tex.texture = GameState.get_gallery_texture(capsule_index)
	_title_lbl.text = data.image_title
	_meta_lbl.text = "Capsule #%02d  •  %s  •  Excavated at %.1fm" % [capsule_index + 1, data.stratum_subtitle, depth_m]
	_caption_lbl.text = data.caption

	# Rebuild header badges cleanly
	for ch in _badge_row.get_children():
		ch.queue_free()
	var tag_txt: String = "NEW GALLERY PRINT!" if first_time else "DUPLICATE RELIC JACKPOT!"
	var tag_bg: Color = UiThemeFactory.ACCENT_GOLD if first_time else UiThemeFactory.ACCENT_EMERALD
	_status_badge = UiThemeFactory.make_badge(tag_txt, tag_bg, UiThemeFactory.TEXT_DARK, 11, 12, 4)
	_badge_row.add_child(_status_badge)

	_rarity_badge = UiThemeFactory.make_badge(data.rarity_tag, Color("#2E2520"), _accent, 11, 10, 4)
	_badge_row.add_child(_rarity_badge)

	_bounty_badge = UiThemeFactory.make_badge("+%s PTS BOUNTY" % NumberFormatter.compact(bounty), Color("#2B2416"), UiThemeFactory.ACCENT_GOLD, 11, 10, 4)
	_badge_row.add_child(_bounty_badge)

	_reveal_card.visible = false
	_reveal_card.modulate.a = 0.0
	_anim_stage.visible = true
	visible = true
	SfxPlayer.play_capsule_free()


func close_modal() -> void:
	visible = false
	_confetti.clear()
	closed.emit()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.04, 0.03, 0.86)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not _cracked:
				_finish_crack_now()
	)
	add_child(dim)

	# Custom-drawn capsule animation + confetti layer
	_anim_stage = Control.new()
	_anim_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_anim_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anim_stage.draw.connect(_draw_anim_stage)
	add_child(_anim_stage)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_reveal_card = PanelContainer.new()
	_reveal_card.custom_minimum_size = Vector2(650.0, 0.0)
	_reveal_card.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color("#1F1916"), UiThemeFactory.ACCENT_GOLD, 18, 2, 30, 26, 22)
	)
	center.add_child(_reveal_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_reveal_card.add_child(vb)

	_badge_row = HBoxContainer.new()
	_badge_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_badge_row.add_theme_constant_override("separation", 8)
	vb.add_child(_badge_row)

	var art_frame := PanelContainer.new()
	art_frame.custom_minimum_size = Vector2(590.0, 340.0)
	art_frame.clip_contents = true
	art_frame.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color("#0E0B0A"), UiThemeFactory.BORDER_STRONG, 12, 1, 14, 4, 4)
	)
	vb.add_child(art_frame)

	_art_tex = TextureRect.new()
	_art_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art_frame.add_child(_art_tex)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 24)
	_title_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	vb.add_child(_title_lbl)

	_meta_lbl = Label.new()
	_meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_meta_lbl.add_theme_font_size_override("font_size", 12)
	_meta_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	vb.add_child(_meta_lbl)

	_caption_lbl = Label.new()
	_caption_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption_lbl.add_theme_font_size_override("font_size", 13)
	_caption_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	vb.add_child(_caption_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(btn_row)

	_btn_gallery = Button.new()
	_btn_gallery.text = "VIEW IN GALLERY"
	UiThemeFactory.style_secondary_button(_btn_gallery, 10, 18, 9, 13, UiThemeFactory.ACCENT_GOLD, Color("#2E241A"))
	_btn_gallery.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		var idx: int = _capsule_index
		close_modal()
		open_in_gallery_requested.emit(idx)
	)
	btn_row.add_child(_btn_gallery)

	_btn_continue = Button.new()
	_btn_continue.text = "KEEP DIGGING! [Space]"
	UiThemeFactory.style_primary_button(_btn_continue, 10, 22, 9, 14, UiThemeFactory.ACCENT_GOLD, true)
	_btn_continue.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	btn_row.add_child(_btn_continue)


func _finish_crack_now() -> void:
	if _cracked:
		return
	_cracked = true
	_anim_t = CRACK_DUR
	SfxPlayer.play_capsule_crack()
	_spawn_confetti()
	_reveal_card.visible = true
	_reveal_card.modulate.a = 0.0


func _spawn_confetti() -> void:
	var c := size * 0.5
	var palette: Array[Color] = [
		_accent,
		UiThemeFactory.ACCENT_GOLD,
		UiThemeFactory.ACCENT_EMERALD,
		UiThemeFactory.ACCENT_CYAN,
		UiThemeFactory.ACCENT_ROSE,
		Color("#FFFFFF"),
	]
	for i in range(65):
		var ang: float = randf_range(0.0, TAU)
		var spd: float = randf_range(160.0, 560.0)
		_confetti.append({
			"pos": c + Vector2(randf_range(-24.0, 24.0), randf_range(-24.0, 24.0)),
			"vel": Vector2(cos(ang), sin(ang)) * spd + Vector2(0.0, -140.0),
			"rot": randf_range(0.0, TAU),
			"ang_vel": randf_range(-9.0, 9.0),
			"size": randf_range(5.0, 11.0),
			"col": palette[i % palette.size()],
			"life": randf_range(1.2, 2.4),
		})


func _process(delta: float) -> void:
	if not visible:
		return
	var dt: float = minf(delta, 0.05)
	_anim_t += dt

	if not _cracked and _anim_t >= CRACK_DUR:
		_finish_crack_now()

	if _cracked and _reveal_card.visible:
		_reveal_card.modulate.a = minf(1.0, _reveal_card.modulate.a + dt * 4.5)

	for i in range(_confetti.size() - 1, -1, -1):
		var cf: Dictionary = _confetti[i]
		var life: float = float(cf["life"]) - dt
		if life <= 0.0:
			_confetti.remove_at(i)
			continue
		cf["life"] = life
		var vel: Vector2 = cf["vel"]
		vel.y += 420.0 * dt
		vel *= exp(-1.2 * dt)
		cf["pos"] = (cf["pos"] as Vector2) + vel * dt
		cf["vel"] = vel
		cf["rot"] = float(cf["rot"]) + float(cf["ang_vel"]) * dt

	_anim_stage.queue_redraw()


func _draw_anim_stage() -> void:
	var c: Vector2 = size * 0.5
	var rad: float = 78.0

	if not _cracked:
		var prog: float = clampf(_anim_t / CRACK_DUR, 0.0, 1.0)
		var shake_mag: float = (2.0 + prog * 13.0) * sin(_anim_t * 54.0)
		var pos := c + Vector2(shake_mag, cos(_anim_t * 42.0) * prog * 4.0)

		# Radiant bursting rays behind shaking capsule
		var rays: int = 14
		for i in range(rays):
			var a: float = TAU * float(i) / float(rays) + _anim_t * 1.4
			var r_len: float = rad + 36.0 + prog * 145.0
			var col := Color(_accent.r, _accent.g, _accent.b, 0.14 + prog * 0.34)
			_anim_stage.draw_line(pos, pos + Vector2(cos(a), sin(a)) * r_len, col, 6.0 + prog * 8.0)

		_anim_stage.draw_circle(pos, rad + 18.0 + prog * 36.0, Color(1.0, 0.88, 0.45, 0.24 + prog * 0.35))

		# Splitting halves pull slightly apart right before pop!
		var split: float = maxf(0.0, (prog - 0.55) / 0.45) * 16.0
		_draw_capsule_half(pos + Vector2(0.0, -split), rad, true, _accent)
		_draw_capsule_half(pos + Vector2(0.0, split), rad, false, _accent)

		# Glowing seam flash
		if prog > 0.35:
			var glow_a: float = clampf((prog - 0.35) / 0.65, 0.0, 1.0)
			_anim_stage.draw_line(pos + Vector2(-rad, 0.0), pos + Vector2(rad, 0.0), Color(1.0, 0.98, 0.80, glow_a), 5.0 + glow_a * 10.0)

		var font: Font = ThemeDB.fallback_font
		_anim_stage.draw_string(font, c + Vector2(-95.0, rad + 52.0), "CRACKING OPEN CAPSULE...", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UiThemeFactory.ACCENT_GOLD)
	else:
		# Soft radiant halo behind the revealed gallery card
		var burst_t: float = clampf((_anim_t - CRACK_DUR) / 0.45, 0.0, 1.0)
		if burst_t < 1.0:
			var flash_r: float = lerpf(60.0, 420.0, burst_t)
			_anim_stage.draw_circle(c, flash_r, Color(1.0, 0.94, 0.72, (1.0 - burst_t) * 0.38))

	# Confetti particles
	for cf in _confetti:
		var p: Vector2 = cf["pos"]
		var s: float = float(cf["size"])
		var r: float = float(cf["rot"])
		var col: Color = cf["col"]
		col.a = clampf(float(cf["life"]), 0.0, 1.0)
		var pts := PackedVector2Array([
			p + Vector2(-s, -s * 0.45).rotated(r),
			p + Vector2(s, -s * 0.45).rotated(r),
			p + Vector2(s, s * 0.45).rotated(r),
			p + Vector2(-s, s * 0.45).rotated(r),
		])
		_anim_stage.draw_colored_polygon(pts, col)


func _draw_capsule_half(pos: Vector2, rad: float, is_top: bool, accent: Color) -> void:
	var pts := PackedVector2Array()
	var start_a: float = PI if is_top else 0.0
	var end_a: float = TAU if is_top else PI
	for i in range(21):
		var a: float = lerpf(start_a, end_a, float(i) / 20.0)
		pts.append(pos + Vector2(cos(a), sin(a)) * rad)
	var col: Color = accent if is_top else Color("#F6EFE0")
	_anim_stage.draw_colored_polygon(pts, col)
	var rim := pts.duplicate()
	rim.append(pts[0])
	_anim_stage.draw_polyline(rim, Color("#241A13"), 4.0, true)
	if is_top:
		_anim_stage.draw_circle(pos + Vector2(-rad * 0.34, -rad * 0.38), rad * 0.18, Color(1.0, 1.0, 1.0, 0.52))
	_anim_stage.draw_line(pos + Vector2(-rad + 2.0, 0.0), pos + Vector2(rad - 2.0, 0.0), UiThemeFactory.ACCENT_GOLD, 6.0)
