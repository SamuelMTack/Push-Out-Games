class_name DoorStage
extends Control
## Interactive animated Royal Chamber Doorway, Brass Keyhole, Brazier Torches,
## Diegetic Tumbler Fate Dial, Key Insertion Animation, Sparks, and Floating Popups.

signal keyhole_clicked()
signal attempt_animation_finished()

enum AnimPhase {
	IDLE,
	INSERTING,
	ROLLING,
	RESOLVED_OPEN,
	RESOLVED_SNAP,
	RESOLVED_SAVED,
	DOOR_ENTERING,
}

var door_data: Dictionary = {}
var preview_key: Dictionary = {}
var preview_chance: int = 0
var preview_double: bool = false

var _phase: AnimPhase = AnimPhase.IDLE
var _phase_t: float = 0.0
var _time: float = 0.0

# Attempt animation state
var _anim_key: Dictionary = {}
var _anim_chance: int = 50
var _anim_will_succeed: bool = false
var _anim_roll_a: float = 0.5
var _anim_roll_b: float = 0.5
var _anim_is_double: bool = false
var _anim_saved: bool = false
var _anim_resonant: bool = false
var _anim_bolt_only: bool = false
var _anim_needle_a: float = 0.0
var _anim_needle_b: float = 0.0
var _last_tick_step: int = -1

# Door open & entrance visual interpolation
var _door_open_amount: float = 0.0
var _door_enter_scale: float = 1.0
var _shake_mag: float = 0.0
var _flash_alpha: float = 0.0
var _flash_color: Color = Color.GOLD
var _hover_keyhole: bool = false

# Particles & floating texts
var _embers: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _snapped_halves: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	for i in range(18):
		_embers.append({
			"side": -1 if i % 2 == 0 else 1,
			"x": randf_range(-14.0, 14.0),
			"y": randf_range(-120.0, 0.0),
			"vy": randf_range(26.0, 58.0),
			"r": randf_range(1.6, 3.6),
			"phase": randf_range(0.0, TAU),
		})


func is_animating() -> bool:
	return _phase != AnimPhase.IDLE


func set_door(data: Dictionary, animate_enter: bool = true) -> void:
	door_data = data.duplicate(true)
	_door_open_amount = 0.0
	_snapped_halves.clear()
	if animate_enter:
		_phase = AnimPhase.DOOR_ENTERING
		_phase_t = 0.0
		_door_enter_scale = 0.86
	else:
		_phase = AnimPhase.IDLE
		_door_enter_scale = 1.0
	queue_redraw()


func set_preview_key(key_data: Dictionary, chance_pct: int, is_double: bool) -> void:
	preview_key = key_data.duplicate(true)
	preview_chance = chance_pct
	preview_double = is_double
	queue_redraw()


func play_attempt(
	key_data: Dictionary,
	chance_pct: int,
	will_succeed: bool,
	roll_a_01: float,
	roll_b_01: float,
	is_double: bool,
	key_saved: bool,
	is_resonant: bool,
	is_bolt_only: bool
) -> void:
	_anim_key = key_data.duplicate(true)
	_anim_chance = clampi(chance_pct, 5, 99)
	_anim_will_succeed = will_succeed
	_anim_roll_a = clampf(roll_a_01, 0.005, 0.995)
	_anim_roll_b = clampf(roll_b_01, 0.005, 0.995)
	_anim_is_double = is_double
	_anim_saved = key_saved
	_anim_resonant = is_resonant
	_anim_bolt_only = is_bolt_only
	_anim_needle_a = 0.0
	_anim_needle_b = 0.0
	_last_tick_step = -1
	_phase = AnimPhase.INSERTING
	_phase_t = 0.0
	SfxPlayer.play_key_select()


func spawn_floating_text(txt: String, col: Color, offset: Vector2 = Vector2.ZERO) -> void:
	_popups.append({
		"text": txt,
		"color": col,
		"pos": _get_keyhole_center() + Vector2(0.0, -56.0) + offset,
		"vy": -46.0,
		"life": 1.45,
		"max_life": 1.45,
	})


func trigger_buff_burst(col: Color) -> void:
	_spawn_spark_burst(_get_keyhole_center(), col, 18, 170.0)
	_flash_color = col
	_flash_alpha = 0.22


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var kc := _get_keyhole_center()
		var over: bool = kc.distance_to(event.position) < 92.0
		if over != _hover_keyhole:
			_hover_keyhole = over
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if (over and not is_animating()) else Control.CURSOR_ARROW
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not is_animating() and _get_keyhole_center().distance_to(event.position) < 115.0:
			keyhole_clicked.emit()


func _process(delta: float) -> void:
	_time += delta
	var speed_mul: float = 1.65 if GameState.fast_rolls else 1.0

	# Update brazier embers
	for e in _embers:
		e["y"] = float(e["y"]) - float(e["vy"]) * delta
		if float(e["y"]) < -135.0:
			e["y"] = 0.0
			e["x"] = randf_range(-14.0, 14.0)

	# Update sparks
	for i in range(_sparks.size() - 1, -1, -1):
		var s: Dictionary = _sparks[i]
		s["life"] = float(s["life"]) - delta
		if float(s["life"]) <= 0.0:
			_sparks.remove_at(i)
			continue
		var vel: Vector2 = s["vel"]
		vel.y += 380.0 * delta
		s["vel"] = vel
		s["pos"] = Vector2(s["pos"]) + vel * delta

	# Update snapped key halves
	for i in range(_snapped_halves.size() - 1, -1, -1):
		var h: Dictionary = _snapped_halves[i]
		h["life"] = float(h["life"]) - delta
		if float(h["life"]) <= 0.0:
			_snapped_halves.remove_at(i)
			continue
		var vel: Vector2 = h["vel"]
		vel.y += 540.0 * delta
		h["vel"] = vel
		h["pos"] = Vector2(h["pos"]) + vel * delta
		h["rot"] = float(h["rot"]) + float(h["vrot"]) * delta

	# Update floating popups
	for i in range(_popups.size() - 1, -1, -1):
		var p: Dictionary = _popups[i]
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			_popups.remove_at(i)
			continue
		p["pos"] = Vector2(p["pos"]) + Vector2(0.0, float(p["vy"]) * delta)
		p["vy"] = float(p["vy"]) * (1.0 - delta * 1.4)

	# Decay shake & flash
	_shake_mag = maxf(0.0, _shake_mag - delta * 32.0)
	_flash_alpha = maxf(0.0, _flash_alpha - delta * 1.6)

	# Advance animation phases
	if _phase == AnimPhase.DOOR_ENTERING:
		_phase_t += delta * 3.0
		_door_enter_scale = lerpf(0.86, 1.0, ease(clampf(_phase_t, 0.0, 1.0), 0.35))
		if _phase_t >= 1.0:
			_door_enter_scale = 1.0
			_phase = AnimPhase.IDLE
	elif _phase == AnimPhase.INSERTING:
		_phase_t += delta * speed_mul
		if _phase_t >= 0.36:
			_phase = AnimPhase.ROLLING
			_phase_t = 0.0
	elif _phase == AnimPhase.ROLLING:
		_phase_t += delta * speed_mul
		var roll_dur: float = 0.92
		var u: float = clampf(_phase_t / roll_dur, 0.0, 1.0)
		var eased: float = 1.0 - pow(1.0 - u, 3.0)
		# Needle whips 2 full turns plus final roll angle
		_anim_needle_a = (2.0 + _anim_roll_a) * eased
		_anim_needle_b = (2.0 + _anim_roll_b) * eased
		var tick_step: int = int(floor(_anim_needle_a * 16.0))
		if tick_step != _last_tick_step:
			_last_tick_step = tick_step
			SfxPlayer.play_tumbler_tick(0.85 + u * 0.55)
		if u >= 1.0:
			_resolve_attempt_visuals()
	elif _phase == AnimPhase.RESOLVED_OPEN:
		_phase_t += delta * speed_mul
		if not _anim_bolt_only:
			_door_open_amount = ease(clampf(_phase_t / 0.62, 0.0, 1.0), 0.45)
		if _phase_t >= (0.85 if not _anim_bolt_only else 0.68):
			_phase = AnimPhase.IDLE
			attempt_animation_finished.emit()
	elif _phase == AnimPhase.RESOLVED_SNAP or _phase == AnimPhase.RESOLVED_SAVED:
		_phase_t += delta * speed_mul
		if _phase_t >= 0.72:
			_phase = AnimPhase.IDLE
			attempt_animation_finished.emit()

	queue_redraw()


func _resolve_attempt_visuals() -> void:
	var kc := _get_keyhole_center()
	_phase_t = 0.0
	if _anim_will_succeed:
		_phase = AnimPhase.RESOLVED_OPEN
		_flash_color = Color("#FFE066") if not _anim_resonant else Color("#FFF3A6")
		_flash_alpha = 0.48
		if not GameState.reduce_shake:
			_shake_mag = 9.0
		_spawn_spark_burst(kc, Color("#FFD85C"), 34, 280.0)
		_spawn_spark_burst(kc, Color("#5CE69A"), 18, 220.0)
		if _anim_resonant:
			SfxPlayer.play_resonance()
			spawn_floating_text("TRUE RESONANCE!", Color("#FFE566"), Vector2(0.0, -24.0))
		else:
			SfxPlayer.play_unlock()
		if _anim_bolt_only:
			spawn_floating_text("BOLT 1 UNLOCKED!", Color("#5CE69A"), Vector2(0.0, 14.0))
		else:
			spawn_floating_text("DOOR UNLOCKED!", Color("#5CE69A"), Vector2(0.0, 14.0))
	elif _anim_saved:
		_phase = AnimPhase.RESOLVED_SAVED
		_flash_color = Color("#63D9F5")
		_flash_alpha = 0.34
		if not GameState.reduce_shake:
			_shake_mag = 6.0
		_spawn_spark_burst(kc, Color("#7EC2E6"), 24, 210.0)
		SfxPlayer.play_shield_save()
		spawn_floating_text("KEY SAVED!", Color("#7EDBFF"))
	else:
		_phase = AnimPhase.RESOLVED_SNAP
		_flash_color = Color("#F0485C")
		_flash_alpha = 0.42
		if not GameState.reduce_shake:
			_shake_mag = 13.0
		_spawn_spark_burst(kc, Color("#FF6B7A"), 28, 260.0)
		_spawn_spark_burst(kc, Color("#FFBE5C"), 14, 190.0)
		SfxPlayer.play_key_snap()
		spawn_floating_text("KEY SNAPPED!", Color("#FF6B7A"))
		var km: Color = _anim_key.get("color_main", Color("#B89882"))
		_snapped_halves.append({
			"pos": kc + Vector2(-12.0, 0.0),
			"vel": Vector2(randf_range(-170.0, -90.0), randf_range(-210.0, -110.0)),
			"rot": -0.3,
			"vrot": randf_range(-8.0, -4.0),
			"color": km,
			"is_bow": true,
			"life": 0.9,
		})
		_snapped_halves.append({
			"pos": kc + Vector2(14.0, 0.0),
			"vel": Vector2(randf_range(90.0, 175.0), randf_range(-210.0, -110.0)),
			"rot": 0.2,
			"vrot": randf_range(4.0, 8.0),
			"color": km,
			"is_bow": false,
			"life": 0.9,
		})


func _spawn_spark_burst(origin: Vector2, col: Color, count: int, max_speed: float) -> void:
	for _i in range(count):
		var a := randf_range(0.0, TAU)
		var spd := randf_range(max_speed * 0.25, max_speed)
		_sparks.append({
			"pos": origin,
			"vel": Vector2(cos(a), sin(a)) * spd,
			"color": col.lightened(randf_range(-0.1, 0.28)),
			"r": randf_range(2.0, 4.6),
			"life": randf_range(0.32, 0.72),
			"max_life": 0.72,
		})


func _get_door_rect() -> Rect2:
	var w := minf(size.x * 0.44, 248.0) * _door_enter_scale
	var h := minf(size.y * 0.84, 305.0) * _door_enter_scale
	var cx := size.x * 0.5
	var cy := size.y * 0.53
	return Rect2(cx - w * 0.5, cy - h * 0.5, w, h)


func _get_keyhole_center() -> Vector2:
	var dr := _get_door_rect()
	return Vector2(dr.position.x + dr.size.x * 0.5, dr.position.y + dr.size.y * 0.56)


func _draw() -> void:
	var shake := Vector2.ZERO
	if _shake_mag > 0.1:
		shake = Vector2(randf_range(-_shake_mag, _shake_mag), randf_range(-_shake_mag, _shake_mag))
	draw_set_transform(shake, 0.0, Vector2.ONE)

	var dr := _get_door_rect()
	var kc := _get_keyhole_center()
	var door_main: Color = door_data.get("door_main", Color("#3C281E"))
	var door_trim: Color = door_data.get("door_trim", Color("#D9A84E"))
	var glow_col: Color = door_data.get("glow", Color("#F5C249"))
	var is_boss: bool = bool(door_data.get("is_boss", false))
	var bolts_total: int = int(door_data.get("bolts_total", 1))
	var bolts_left: int = int(door_data.get("bolts_left", 1))

	# --- 1. BRAZIER TORCHES ON LEFT & RIGHT ---
	_draw_brazier(Vector2(dr.position.x - 62.0, dr.position.y + dr.size.y * 0.44), glow_col, -1)
	_draw_brazier(Vector2(dr.end.x + 62.0, dr.position.y + dr.size.y * 0.44), glow_col, 1)

	# --- 2. STONE VAULT ARCH FRAME ---
	var frame_pad := 18.0
	var arch_r := dr.size.x * 0.5 + frame_pad
	var arch_center := Vector2(dr.position.x + dr.size.x * 0.5, dr.position.y + dr.size.x * 0.28)
	var stone_dark := Color(0.12, 0.10, 0.16)
	var stone_mid := Color(0.20, 0.17, 0.26)
	var stone_hi := Color(0.32, 0.28, 0.40)

	# Shadow behind doorway
	draw_rect(Rect2(dr.position - Vector2(frame_pad + 6, 4), dr.size + Vector2((frame_pad + 6) * 2, 16)), Color(0.02, 0.01, 0.04, 0.65), true)

	# Outer stone piers & arch top
	draw_rect(Rect2(dr.position.x - frame_pad, arch_center.y, dr.size.x + frame_pad * 2.0, dr.end.y - arch_center.y + 8.0), stone_mid, true)
	draw_circle(arch_center, arch_r, stone_mid)
	draw_arc(arch_center, arch_r, PI, TAU, 36, stone_hi, 3.0, true)
	draw_rect(Rect2(dr.position.x - frame_pad, arch_center.y, dr.size.x + frame_pad * 2.0, dr.end.y - arch_center.y + 8.0), stone_dark, false, 3.0)

	# Boss crown crest atop arch
	if is_boss:
		var crown_c := Vector2(arch_center.x, arch_center.y - arch_r - 2.0)
		var cpts := PackedVector2Array([
			crown_c + Vector2(-28, 12),
			crown_c + Vector2(-32, -12),
			crown_c + Vector2(-12, 0),
			crown_c + Vector2(0, -22),
			crown_c + Vector2(12, 0),
			crown_c + Vector2(32, -12),
			crown_c + Vector2(28, 12),
		])
		draw_colored_polygon(cpts, Color("#F5C249"))
		draw_polyline(cpts, Color("#FFF3B8"), 2.0, true)

	# --- 3. RADIANT TREASURY BEHIND DOOR (visible as door opens) ---
	var open_w: float = dr.size.x * _door_open_amount
	draw_rect(dr, Color(0.04, 0.03, 0.06), true)
	if _door_open_amount > 0.01:
		var rad_col := Color(1.0, 0.88, 0.46, 0.88 * _door_open_amount)
		draw_rect(dr, rad_col, true)
		draw_circle(kc, dr.size.x * 0.72 * _door_open_amount, Color(1.0, 0.94, 0.68, 0.45 * _door_open_amount))

	# --- 4. HEAVY CHAMBER DOOR LEAF (slides/pivots left as it opens) ---
	var leaf_w: float = maxf(6.0, dr.size.x * (1.0 - _door_open_amount * 0.88))
	var leaf := Rect2(dr.position.x, dr.position.y, leaf_w, dr.size.y)
	draw_rect(leaf, door_main, true)

	# Vertical timber / obsidian planks
	var plank_count := 5
	for i in range(1, plank_count):
		var px := leaf.position.x + leaf.size.x * (float(i) / float(plank_count))
		draw_line(Vector2(px, leaf.position.y + 4.0), Vector2(px, leaf.end.y - 4.0), door_main.darkened(0.45), 2.0)
		draw_line(Vector2(px + 2.0, leaf.position.y + 4.0), Vector2(px + 2.0, leaf.end.y - 4.0), door_main.lightened(0.10), 1.0)

	# Horizontal riveted metal straps
	for frac_y: float in [0.18, 0.82]:
		var by: float = leaf.position.y + leaf.size.y * frac_y
		var strap := Rect2(leaf.position.x + 2.0, by - 9.0, leaf.size.x - 4.0, 18.0)
		draw_rect(strap, door_trim.darkened(0.48), true)
		draw_rect(strap, door_trim, false, 1.8)
		for ri in range(4):
			var rx := strap.position.x + strap.size.x * (0.14 + float(ri) * 0.24)
			draw_circle(Vector2(rx, by), 3.0, door_trim.lightened(0.28))

	# Decorative outer trim border on door
	draw_rect(leaf, door_trim, false, 3.0)
	if leaf_w > 40.0:
		draw_rect(leaf.grow(-9.0), Color(door_trim.r, door_trim.g, door_trim.b, 0.32), false, 1.5)

	# Boss Twin-Bolt Indicator Bars
	if bolts_total > 1 and leaf_w > 60.0:
		for bi in range(bolts_total):
			var unlocked: bool = bi < (bolts_total - bolts_left)
			var bx := leaf.position.x + leaf.size.x * (0.32 if bi == 0 else 0.68)
			var by := leaf.position.y + 28.0
			var bcol := Color("#4FD48A") if unlocked else Color("#F5C249")
			draw_circle(Vector2(bx, by), 12.0, Color(0.08, 0.06, 0.11, 0.92))
			draw_arc(Vector2(bx, by), 12.0, 0.0, TAU, 20, bcol, 2.4, true)
			if unlocked:
				draw_line(Vector2(bx - 5, by), Vector2(bx - 1, by + 4), bcol, 2.5, true)
				draw_line(Vector2(bx - 1, by + 4), Vector2(bx + 6, by - 4), bcol, 2.5, true)
			else:
				draw_circle(Vector2(bx, by), 4.0, bcol)

	# --- 5. ORNATE ESCUTCHEON PLATE & KEYHOLE ---
	if _door_open_amount < 0.45:
		var plate_c := Vector2(leaf.position.x + leaf.size.x * 0.5, kc.y)
		var hover_pulse := 1.0 + (0.06 * sin(_time * 6.0) if _hover_keyhole else 0.0)
		var plate_r := 34.0 * hover_pulse

		# Subtle glow when hovering keyhole or ready
		if _hover_keyhole and not is_animating() and not preview_key.is_empty():
			draw_circle(plate_c, plate_r + 12.0, Color(glow_col.r, glow_col.g, glow_col.b, 0.20))

		# Escutcheon octagon / shield
		draw_circle(plate_c, plate_r, door_trim.darkened(0.55))
		draw_circle(plate_c, plate_r - 3.5, door_trim.darkened(0.20))
		draw_arc(plate_c, plate_r - 1.5, 0.0, TAU, 32, door_trim.lightened(0.28), 2.4, true)

		# Keyhole silhouette
		draw_circle(plate_c + Vector2(0.0, -7.0), 9.5, Color(0.03, 0.02, 0.05))
		var slot_pts := PackedVector2Array([
			plate_c + Vector2(-4.8, -3.0),
			plate_c + Vector2(4.8, -3.0),
			plate_c + Vector2(8.0, 17.5),
			plate_c + Vector2(-8.0, 17.5),
		])
		draw_colored_polygon(slot_pts, Color(0.03, 0.02, 0.05))
		draw_arc(plate_c + Vector2(0.0, -7.0), 9.5, 0.0, TAU, 20, door_trim.lightened(0.32), 1.4, true)

		# --- 6. DIEGETIC FATE DIAL (idle odds ring + live rolling needle!) ---
		var dial_r: float = 54.0
		var show_chance: int = _anim_chance if (_phase == AnimPhase.INSERTING or _phase == AnimPhase.ROLLING or _phase == AnimPhase.RESOLVED_OPEN or _phase == AnimPhase.RESOLVED_SNAP or _phase == AnimPhase.RESOLVED_SAVED) else preview_chance
		if show_chance > 0:
			var dial_alpha: float = 0.94 if is_animating() else (0.72 if _hover_keyhole else 0.45)
			var start_ang: float = -PI * 0.5
			var win_span: float = TAU * (float(show_chance) / 100.0)
			# Fail arc (crimson)
			draw_arc(plate_c, dial_r, start_ang + win_span, start_ang + TAU, 48, Color(0.88, 0.25, 0.34, dial_alpha * 0.72), 6.0, true)
			# Success arc (emerald/gold)
			draw_arc(plate_c, dial_r, start_ang, start_ang + win_span, 48, Color(0.32, 0.88, 0.56, dial_alpha), 7.5, true)
			# Start/end golden ticks
			var p_start := plate_c + Vector2(cos(start_ang), sin(start_ang)) * dial_r
			var p_end := plate_c + Vector2(cos(start_ang + win_span), sin(start_ang + win_span)) * dial_r
			draw_circle(p_start, 3.6, Color("#FFF3B8", dial_alpha))
			draw_circle(p_end, 3.6, Color("#FFF3B8", dial_alpha))

			# Rolling fate needles
			if _phase == AnimPhase.ROLLING or _phase == AnimPhase.RESOLVED_OPEN or _phase == AnimPhase.RESOLVED_SNAP or _phase == AnimPhase.RESOLVED_SAVED:
				var ang_a: float = start_ang + fmod(_anim_needle_a, 1.0) * TAU
				var tip_a: Vector2 = plate_c + Vector2(cos(ang_a), sin(ang_a)) * (dial_r + 12.0)
				var base_a: Vector2 = plate_c + Vector2(cos(ang_a), sin(ang_a)) * (dial_r - 12.0)
				draw_line(base_a, tip_a, Color("#FFF9D6"), 4.2, true)
				draw_circle(tip_a, 5.5, Color("#F5C249"))

				if _anim_is_double:
					var ang_b: float = start_ang + fmod(_anim_needle_b, 1.0) * TAU
					var tip_b: Vector2 = plate_c + Vector2(cos(ang_b), sin(ang_b)) * (dial_r + 12.0)
					var base_b: Vector2 = plate_c + Vector2(cos(ang_b), sin(ang_b)) * (dial_r - 12.0)
					draw_line(base_b, tip_b, Color("#73FFA8"), 3.6, true)
					draw_circle(tip_b, 5.0, Color("#4FD48A"))

		# --- 7. ANIMATED KEY INSERTION / FLOATING PREVIEW KEY ---
		if _phase == AnimPhase.INSERTING or _phase == AnimPhase.ROLLING:
			var ins_u := 1.0 if _phase == AnimPhase.ROLLING else ease(clampf(_phase_t / 0.36, 0.0, 1.0), 0.4)
			var k_pos := plate_c + Vector2(lerpf(-105.0, -34.0, ins_u), lerpf(42.0, 0.0, ins_u))
			var k_rot := lerpf(-0.45, 0.0, ins_u)
			if _phase == AnimPhase.ROLLING:
				k_rot += sin(_time * 42.0) * 0.14
			KeyVisual.draw_key_icon(self, k_pos, 1.25, _anim_key, _time, k_rot, _anim_resonant, true)
		elif _phase == AnimPhase.IDLE and not preview_key.is_empty():
			var bob := sin(_time * 2.8) * 4.5
			var preview_pos := Vector2(dr.end.x + 88.0, kc.y - 26.0 + bob)
			if preview_pos.x + 56.0 < size.x:
				KeyVisual.draw_key_icon(self, preview_pos, 1.15, preview_key, _time, -0.35, false, true)

	# --- 8. SNAPPED KEY HALVES ---
	for h in _snapped_halves:
		var hp: Vector2 = h["pos"]
		var hc: Color = h["color"]
		var alpha: float = clampf(float(h["life"]) / 0.9, 0.0, 1.0)
		hc.a = alpha
		draw_set_transform(shake + hp, float(h["rot"]), Vector2.ONE)
		if bool(h["is_bow"]):
			draw_circle(Vector2(-8, 0), 10.0, hc)
			draw_line(Vector2(0, 0), Vector2(14, 0), hc, 5.0, true)
		else:
			draw_line(Vector2(-12, 0), Vector2(16, 0), hc, 5.0, true)
			draw_rect(Rect2(6, 2, 4, 10), hc, true)
			draw_rect(Rect2(12, 2, 4, 12), hc, true)
		draw_set_transform(shake, 0.0, Vector2.ONE)

	# --- 9. SPARKS & FLASH ---
	for s in _sparks:
		var sa: float = clampf(float(s["life"]) / float(s["max_life"]), 0.0, 1.0)
		var sc: Color = s["color"]
		sc.a = sa
		draw_circle(Vector2(s["pos"]), float(s["r"]) * sa, sc)

	if _flash_alpha > 0.01:
		var fc := _flash_color
		fc.a = _flash_alpha
		draw_circle(kc, 125.0 * (1.2 - _flash_alpha), fc)

	# --- 10. FLOATING POPUPS ---
	var font := ThemeDB.fallback_font
	for p in _popups:
		var pa: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var txt: String = String(p["text"])
		var ppos: Vector2 = p["pos"]
		var col: Color = p["color"]
		col.a = pa
		var fsize: int = 20
		var str_w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
		var draw_p := Vector2(ppos.x - str_w * 0.5, ppos.y)
		draw_string(font, draw_p + Vector2(2, 2), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.02, 0.01, 0.04, pa * 0.85))
		draw_string(font, draw_p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, col)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_brazier(pos: Vector2, flame_col: Color, side: int) -> void:
	if pos.x < 18.0 or pos.x > size.x - 18.0:
		return
	var flick := sin(_time * 9.0 + float(side) * 2.1) * 3.0
	var flick2 := cos(_time * 13.5 + float(side)) * 2.5

	# Soft torchlight halo
	draw_circle(pos + Vector2(0.0, -24.0), 54.0 + flick, Color(flame_col.r, flame_col.g, flame_col.b, 0.14))

	# Iron wall bracket & bowl
	draw_line(pos + Vector2(0.0, 4.0), pos + Vector2(0.0, 34.0), Color("#2A2433"), 5.5, true)
	var bowl := PackedVector2Array([
		pos + Vector2(-16.0, -6.0),
		pos + Vector2(16.0, -6.0),
		pos + Vector2(10.0, 8.0),
		pos + Vector2(-10.0, 8.0),
	])
	draw_colored_polygon(bowl, Color("#362F42"))
	draw_polyline(bowl, Color("#8F7347"), 1.8, true)

	# Outer & inner flame tongues
	var outer := PackedVector2Array([
		pos + Vector2(-11.0, -6.0),
		pos + Vector2(-4.0 + flick * 0.5, -34.0 - flick2),
		pos + Vector2(3.0 - flick * 0.4, -40.0 + flick),
		pos + Vector2(11.0, -6.0),
	])
	draw_colored_polygon(outer, flame_col)
	var inner := PackedVector2Array([
		pos + Vector2(-6.0, -6.0),
		pos + Vector2(flick * 0.3, -24.0 + flick2 * 0.6),
		pos + Vector2(6.0, -6.0),
	])
	draw_colored_polygon(inner, Color("#FFF4B8"))

	# Rising embers for this side
	for e in _embers:
		if int(e["side"]) != side:
			continue
		var ey: float = float(e["y"])
		var ex: float = float(e["x"]) + sin(_time * 3.2 + float(e["phase"])) * 7.0
		var alpha: float = clampf(1.0 + ey / 135.0, 0.0, 1.0)
		draw_circle(pos + Vector2(ex, -16.0 + ey), float(e["r"]) * alpha, Color(1.0, 0.80, 0.36, alpha * 0.85))
