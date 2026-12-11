class_name HeroFighterView
extends Control
## Foreground Translucent Hero Renderer!
## Renders an articulated rear-view anime/cyber-fantasy duelist inside a dedicated
## SubViewport, then composites it through hero_ghost.gdshader at uniform slight opacity
## so the Villain behind is clearly visible with zero ugly overlapping-limb artifacts.

const VIEWPORT_SIZE := 560

var _subviewport: SubViewport
var _figure: _HeroFigureCanvas
var _display: TextureRect
var _mat: ShaderMaterial

var _time: float = 0.0
var _pose_type: int = 0 # 0=Idle, 1=Attack, 2=Block, 3=Counter, 4=Hurt
var _pose_timer: float = 0.0
var _pose_dur: float = 0.30
var _target_dir: Vector2 = Vector2.ZERO
var _action_flash: float = 0.0
var _hurt_flash: float = 0.0
var _rim_color: Color = Color("#38E8FF")
var _flash_color: Color = Color("#FFD54F")
var _override_opacity: float = -1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_subviewport = SubViewport.new()
	_subviewport.size = Vector2i(VIEWPORT_SIZE, VIEWPORT_SIZE)
	_subviewport.transparent_bg = true
	_subviewport.msaa_2d = Viewport.MSAA_2X
	_subviewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_subviewport)

	_figure = _HeroFigureCanvas.new()
	_figure.custom_minimum_size = Vector2(VIEWPORT_SIZE, VIEWPORT_SIZE)
	_figure.size = Vector2(VIEWPORT_SIZE, VIEWPORT_SIZE)
	_subviewport.add_child(_figure)

	_display = TextureRect.new()
	_display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_display.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_display.texture = _subviewport.get_texture()

	var sh: Shader = load("res://shaders/hero_ghost.gdshader") as Shader
	if sh != null:
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_display.material = _mat
	add_child(_display)
	_sync_shader()


func set_preview_opacity(op: float) -> void:
	_override_opacity = op
	_sync_shader()


func trigger_attack(rel_dir: Vector2, is_perfect: bool) -> void:
	_pose_type = 1
	_pose_dur = 0.30 if is_perfect else 0.24
	_pose_timer = _pose_dur
	_target_dir = rel_dir.limit_length(1.0)
	_action_flash = 1.0 if is_perfect else 0.65
	_rim_color = UiThemeFactory.ACCENT_ATTACK
	_flash_color = UiThemeFactory.ACCENT_ORANGE if is_perfect else UiThemeFactory.ACCENT_ATTACK


func trigger_block(rel_dir: Vector2, is_parry: bool) -> void:
	_pose_type = 2
	_pose_dur = 0.36 if is_parry else 0.28
	_pose_timer = _pose_dur
	_target_dir = rel_dir.limit_length(1.0)
	_action_flash = 1.0 if is_parry else 0.68
	_rim_color = UiThemeFactory.ACCENT_BLOCK
	_flash_color = Color("#E8FFFF") if is_parry else UiThemeFactory.ACCENT_BLOCK


func trigger_counter(rel_dir: Vector2, is_perfect: bool) -> void:
	_pose_type = 3
	_pose_dur = 0.44 if is_perfect else 0.34
	_pose_timer = _pose_dur
	_target_dir = rel_dir.limit_length(1.0)
	_action_flash = 1.0
	_rim_color = UiThemeFactory.ACCENT_COUNTER
	_flash_color = Color("#FFF4B8")


func trigger_hurt() -> void:
	_pose_type = 4
	_pose_dur = 0.34
	_pose_timer = _pose_dur
	_target_dir = Vector2(randf_range(-0.4, 0.4), 0.7)
	_hurt_flash = 1.0
	_rim_color = UiThemeFactory.ACCENT_CRIMSON


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_time += dt
	if _pose_timer > 0.0:
		_pose_timer = maxf(0.0, _pose_timer - dt)
		if _pose_timer <= 0.0:
			_pose_type = 0
	_action_flash = maxf(0.0, _action_flash - dt * 3.4)
	_hurt_flash = maxf(0.0, _hurt_flash - dt * 3.0)
	if _pose_type == 0:
		_rim_color = _rim_color.lerp(Color("#4DE6FF"), dt * 5.0)

	var pose_p: float = 0.0
	if _pose_dur > 0.001 and _pose_timer > 0.0:
		pose_p = _pose_timer / _pose_dur

	if _figure != null:
		_figure.set_anim_state(_time, _pose_type, pose_p, _target_dir)
		_figure.queue_redraw()
	_sync_shader()


func _sync_shader() -> void:
	if _mat == null:
		return
	var op: float = _override_opacity if _override_opacity >= 0.0 else GameState.hero_opacity
	_mat.set_shader_parameter("hero_opacity", clampf(op, 0.15, 0.95))
	_mat.set_shader_parameter("rim_color", _rim_color)
	_mat.set_shader_parameter("rim_boost", 0.65 + _action_flash * 1.15)
	_mat.set_shader_parameter("action_flash", _action_flash)
	_mat.set_shader_parameter("flash_color", _flash_color)
	_mat.set_shader_parameter("hurt_flash", _hurt_flash)


class _HeroFigureCanvas extends Control:
	var t: float = 0.0
	var pose: int = 0
	var pose_p: float = 0.0
	var dir: Vector2 = Vector2.ZERO

	func set_anim_state(time_val: float, pose_type: int, progress: float, target_dir: Vector2) -> void:
		t = time_val
		pose = pose_type
		pose_p = progress
		dir = target_dir

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var cx: float = w * 0.50
		var base_y: float = h * 0.96

		# Dynamic stance displacement from idle breathing + combat lunge/guard/recoil
		var breath: float = sin(t * 3.2) * 5.0
		var sway_x: float = sin(t * 1.7) * 4.5
		var lean: float = sin(t * 1.7) * 0.025
		var lunge_x: float = 0.0
		var lunge_y: float = 0.0
		var scale_mul: float = 1.0

		var snap: float = sin(pose_p * PI) # smooth out-and-back impulse curve
		if pose == 1: # Attack lunge toward spot
			lunge_x = dir.x * 58.0 * snap
			lunge_y = (-42.0 + dir.y * 22.0) * snap
			lean = dir.x * 0.18 * snap + 0.08 * snap
			scale_mul = 1.0 + 0.08 * snap
		elif pose == 2: # Block guard shift & crouch brace
			lunge_x = dir.x * 46.0 * snap
			lunge_y = 14.0 * snap
			lean = -0.10 * snap + dir.x * 0.10 * snap
		elif pose == 3: # Counter golden dash riposte
			lunge_x = dir.x * 70.0 * snap
			lunge_y = -58.0 * snap
			lean = dir.x * 0.22 * snap
			scale_mul = 1.0 + 0.13 * snap
		elif pose == 4: # Hurt stagger back
			lunge_x = dir.x * 36.0 * snap
			lunge_y = 32.0 * snap
			lean = -dir.x * 0.20 * snap

		var root := Vector2(cx + sway_x + lunge_x, base_y + breath + lunge_y)

		# Color palette for our rear-view cyber-fantasy Duelist Hero
		var c_outline := Color("#080B18")
		var c_armor_dark := Color("#161D36")
		var c_armor_mid := Color("#26345C")
		var c_armor_hi := Color("#4C66A6")
		var c_trim := Color("#7CEBFF")
		var c_scarf_a := Color("#1FB8E8")
		var c_scarf_b := Color("#4FF4FF")
		var c_blade := Color("#5EF2FF")
		if pose == 1:
			c_blade = Color("#FF6B7E")
			c_trim = Color("#FF8A5C")
		elif pose == 3:
			c_blade = Color("#FFE066")
			c_trim = Color("#FFD54F")
			c_scarf_b = Color("#FFE375")

		draw_set_transform(root, lean, Vector2(scale_mul, scale_mul))

		# 1. Flowing Two-Tail Luminous Scarf / Cape (behind back)
		var wave1: float = sin(t * 5.2) * 18.0 + lunge_x * -0.45
		var wave2: float = cos(t * 4.4 + 0.9) * 14.0 + lunge_x * -0.35
		var cape_main := PackedVector2Array([
			Vector2(-44, -278),
			Vector2(44, -278),
			Vector2(88 + wave1 * 0.4, -140),
			Vector2(118 + wave1, -18),
			Vector2(34 + wave2 * 0.5, -42),
			Vector2(-10 + wave1 * 0.35, -8),
			Vector2(-96 + wave2, -26),
			Vector2(-78 + wave2 * 0.45, -150),
		])
		draw_colored_polygon(cape_main, Color("#111A34"))
		draw_polyline(_close_poly(cape_main), c_outline, 4.0, true)

		# Animated glowing ribbon tails on scarf
		var tail_l := PackedVector2Array([
			Vector2(-32, -284),
			Vector2(-8, -280),
			Vector2(-52 + wave1 * 0.6, -185),
			Vector2(-118 + wave1 * 1.15, -102),
			Vector2(-132 + wave1 * 1.2, -124),
			Vector2(-74 + wave1 * 0.55, -206),
		])
		draw_colored_polygon(tail_l, c_scarf_a)
		draw_polyline(_close_poly(tail_l), c_scarf_b, 2.5, true)

		var tail_r := PackedVector2Array([
			Vector2(8, -284),
			Vector2(34, -280),
			Vector2(78 + wave2 * 0.65, -202),
			Vector2(138 + wave2 * 1.15, -138),
			Vector2(124 + wave2 * 1.1, -112),
			Vector2(58 + wave2 * 0.5, -184),
		])
		draw_colored_polygon(tail_r, c_scarf_a.darkened(0.12))
		draw_polyline(_close_poly(tail_r), c_scarf_b, 2.2, true)

		# 2. Lower Torso / Armored Waist & Coat Tails (rear three-quarter stance)
		var waist := PackedVector2Array([
			Vector2(-68, -148),
			Vector2(68, -148),
			Vector2(86, 4),
			Vector2(-86, 4),
		])
		draw_colored_polygon(waist, c_armor_dark)
		draw_polyline(_close_poly(waist), c_outline, 4.5, true)

		# Belt sash & spine energy conduit
		var belt := PackedVector2Array([
			Vector2(-66, -158),
			Vector2(66, -158),
			Vector2(72, -134),
			Vector2(-72, -134),
		])
		draw_colored_polygon(belt, c_armor_hi)
		draw_line(Vector2(-62, -146), Vector2(62, -146), c_trim, 3.0, true)

		# 3. Back Torso & Layered Shoulder Plate Armor
		var torso := PackedVector2Array([
			Vector2(-86, -268),
			Vector2(86, -268),
			Vector2(66, -148),
			Vector2(-66, -148),
		])
		draw_colored_polygon(torso, c_armor_mid)
		draw_polyline(_close_poly(torso), c_outline, 4.5, true)

		# Stylized V-backplate & glowing spine core
		var backplate := PackedVector2Array([
			Vector2(-58, -262),
			Vector2(58, -262),
			Vector2(36, -172),
			Vector2(0, -156),
			Vector2(-36, -172),
		])
		draw_colored_polygon(backplate, c_armor_dark.lightened(0.08))
		draw_polyline(_close_poly(backplate), c_armor_hi, 3.0, true)
		draw_line(Vector2(0, -254), Vector2(0, -166), c_trim, 5.0, true)
		draw_circle(Vector2(0, -222), 11.0, c_trim)
		draw_circle(Vector2(0, -222), 5.5, Color("#FFFFFF"))

		# 4. Left Arm + Forearm Aegis Buckler (snaps upward & forward on BLOCK!)
		var l_sh := Vector2(-88, -252)
		var l_elbow := Vector2(-132, -196)
		var l_hand := Vector2(-118, -248)
		if pose == 2: # Raised Aegis Shield Guard!
			l_elbow = Vector2(-118, -242)
			l_hand = Vector2(-42 + dir.x * 48.0, -312 + dir.y * 28.0)
		elif pose == 1:
			l_elbow = Vector2(-146, -194)
			l_hand = Vector2(-150, -236)
		elif pose == 3:
			l_elbow = Vector2(-128, -222)
			l_hand = Vector2(-95, -284)

		_draw_arm_limb(l_sh, l_elbow, l_hand, c_armor_dark, c_armor_hi, c_outline)

		# Left Pauldron
		var l_pauldron := PackedVector2Array([
			Vector2(-56, -282),
			Vector2(-118, -264),
			Vector2(-126, -220),
			Vector2(-74, -226),
		])
		draw_colored_polygon(l_pauldron, c_armor_mid)
		draw_polyline(_close_poly(l_pauldron), c_outline, 4.0, true)
		draw_line(Vector2(-68, -272), Vector2(-114, -246), c_trim, 3.0, true)

		# Compact Forearm Buckler (expands into glowing Hexagonal Aegis Shield on BLOCK!)
		var shield_radius: float = 34.0
		var shield_col := Color("#38E8FF")
		if pose == 2:
			shield_radius = lerpf(42.0, 96.0, snap)
			shield_col = Color("#6DF6FF")
		_draw_hex_shield(l_hand, shield_radius, shield_col, pose == 2, snap)

		# 5. Right Arm + Glowing Energy Katana (swings boldly on ATTACK / COUNTER!)
		var r_sh := Vector2(88, -252)
		var r_elbow := Vector2(138, -196)
		var r_hand := Vector2(132, -238)
		var blade_angle: float = -0.82 + sin(t * 2.4) * 0.06
		var blade_len: float = 215.0

		if pose == 1: # Diagonal Attack slash swing!
			var swing_dir: float = -1.0 if dir.x < 0.0 else 1.0
			r_elbow = Vector2(126 + dir.x * 24.0, -230)
			r_hand = Vector2(72 + dir.x * 64.0, -296 + dir.y * 28.0)
			blade_angle = lerpf(-2.35 * swing_dir, 0.35 * swing_dir, 1.0 - pose_p) - 0.8
			blade_len = 250.0
		elif pose == 2: # Guard blade tucked ready
			r_elbow = Vector2(136, -182)
			r_hand = Vector2(118, -214)
			blade_angle = -0.45
		elif pose == 3: # Overdrive Counter Cross-Slash!
			r_elbow = Vector2(120, -256)
			r_hand = Vector2(28 + dir.x * 50.0, -328)
			blade_angle = lerpf(-2.6, 0.5, 1.0 - pose_p)
			blade_len = 278.0

		_draw_arm_limb(r_sh, r_elbow, r_hand, c_armor_dark, c_armor_hi, c_outline)

		# Right Pauldron
		var r_pauldron := PackedVector2Array([
			Vector2(56, -282),
			Vector2(118, -264),
			Vector2(126, -220),
			Vector2(74, -226),
		])
		draw_colored_polygon(r_pauldron, c_armor_mid)
		draw_polyline(_close_poly(r_pauldron), c_outline, 4.0, true)
		draw_line(Vector2(68, -272), Vector2(114, -246), c_trim, 3.0, true)

		# Energy Katana / Duelist Blade
		_draw_energy_blade(r_hand, blade_angle, blade_len, c_blade, pose == 1 or pose == 3, snap)

		# 6. High Collar & Stylized Rear-View Head / Warrior Helm + Spiky Hair
		var collar := PackedVector2Array([
			Vector2(-48, -268),
			Vector2(-58, -304),
			Vector2(0, -292),
			Vector2(58, -304),
			Vector2(48, -268),
		])
		draw_colored_polygon(collar, c_scarf_a.darkened(0.22))
		draw_polyline(_close_poly(collar), c_outline, 3.8, true)
		draw_line(Vector2(-52, -296), Vector2(0, -286), c_scarf_b, 2.6, true)
		draw_line(Vector2(0, -286), Vector2(52, -296), c_scarf_b, 2.6, true)

		# Head silhouette (rear-view helmeted cyber-samurai / anime warrior)
		var head_c := Vector2(0, -334)
		draw_circle(head_c, 48.0, c_outline)
		draw_circle(head_c, 43.5, c_armor_dark)

		# Rear armor crest & glowing cyber-fin accents
		var crest := PackedVector2Array([
			Vector2(-14, -376),
			Vector2(0, -404),
			Vector2(14, -376),
			Vector2(24, -326),
			Vector2(0, -308),
			Vector2(-24, -326),
		])
		draw_colored_polygon(crest, c_armor_mid)
		draw_polyline(_close_poly(crest), c_outline, 3.5, true)
		draw_line(Vector2(0, -396), Vector2(0, -318), c_trim, 4.0, true)

		# Stylish windswept anime hair/crest spikes flanking the helm
		var spikes_l := PackedVector2Array([
			Vector2(-38, -342), Vector2(-68, -360), Vector2(-46, -326),
			Vector2(-74, -318), Vector2(-42, -304),
		])
		draw_colored_polygon(spikes_l, Color("#1D2646"))
		draw_polyline(spikes_l, c_outline, 3.0, true)

		var spikes_r := PackedVector2Array([
			Vector2(38, -342), Vector2(68, -360), Vector2(46, -326),
			Vector2(74, -318), Vector2(42, -304),
		])
		draw_colored_polygon(spikes_r, Color("#1D2646"))
		draw_polyline(spikes_r, c_outline, 3.0, true)

		# Ear-piece glowing sensors
		draw_circle(Vector2(-43, -332), 7.0, c_trim)
		draw_circle(Vector2(43, -332), 7.0, c_trim)

		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_arm_limb(p0: Vector2, p1: Vector2, p2: Vector2, c_dark: Color, c_hi: Color, c_out: Color) -> void:
		draw_line(p0, p1, c_out, 36.0, true)
		draw_line(p0, p1, c_dark, 27.0, true)
		draw_line(p1, p2, c_out, 32.0, true)
		draw_line(p1, p2, c_hi, 23.0, true)
		draw_circle(p1, 16.0, c_out)
		draw_circle(p1, 12.0, c_hi)
		draw_circle(p2, 14.0, c_out)
		draw_circle(p2, 10.5, c_dark.lightened(0.25))

	func _draw_hex_shield(center: Vector2, rad: float, col: Color, blocking: bool, snap: float) -> void:
		var pts := PackedVector2Array()
		for i in range(6):
			var a: float = float(i) * TAU / 6.0 - PI * 0.5
			pts.append(center + Vector2(cos(a), sin(a)) * rad)
		var fill_c := Color(col.r, col.g, col.b, 0.72 if blocking else 0.42)
		draw_colored_polygon(pts, fill_c)
		draw_polyline(_close_poly(pts), Color("#FFFFFF") if blocking else col, 5.0 if blocking else 3.2, true)
		# Inner hex lattice
		var inner := PackedVector2Array()
		for i in range(6):
			var a: float = float(i) * TAU / 6.0 - PI * 0.5
			inner.append(center + Vector2(cos(a), sin(a)) * (rad * 0.58))
		draw_polyline(_close_poly(inner), Color(1.0, 1.0, 1.0, 0.65), 2.2, true)
		if blocking and snap > 0.1:
			draw_arc(center, rad * (1.12 + (1.0 - snap) * 0.25), 0.0, TAU, 32, Color(col.r, col.g, col.b, snap * 0.85), 4.0, true)

	func _draw_energy_blade(hand: Vector2, angle: float, length: float, col: Color, swinging: bool, snap: float) -> void:
		var dir_v := Vector2(cos(angle), sin(angle))
		var perp := Vector2(-dir_v.y, dir_v.x)
		var pommel: Vector2 = hand - dir_v * 34.0
		var guard: Vector2 = hand + dir_v * 14.0
		var tip: Vector2 = hand + dir_v * length

		# Hilt & crossguard
		draw_line(pommel, guard, Color("#0A0D18"), 12.0, true)
		draw_line(pommel, guard, Color("#60729C"), 7.0, true)
		draw_line(guard - perp * 20.0, guard + perp * 20.0, Color("#D8E6FF"), 6.5, true)

		# Glowing energy blade polygon
		var blade_outer := PackedVector2Array([
			guard - perp * 11.0,
			guard + dir_v * (length * 0.76) - perp * 9.0,
			tip,
			guard + dir_v * (length * 0.76) + perp * 7.5,
			guard + perp * 9.5,
		])
		draw_colored_polygon(blade_outer, col)
		draw_polyline(_close_poly(blade_outer), Color("#FFFFFF"), 2.4, true)
		# Hot white core
		draw_line(guard + dir_v * 8.0, tip - dir_v * 14.0, Color("#FFFFFF"), 4.2, true)

		# Kinetic swing smear trail when attacking or countering
		if swinging and snap > 0.05:
			var arc_col := Color(col.r, col.g, col.b, snap * 0.55)
			draw_arc(hand, length * 0.86, angle - 0.95, angle + 0.15, 20, arc_col, 18.0 * snap, true)

	func _close_poly(pts: PackedVector2Array) -> PackedVector2Array:
		var out: PackedVector2Array = pts.duplicate()
		if not out.is_empty():
			out.append(out[0])
		return out
