class_name DanceHighway
extends Control
## High-precision custom-drawn 4-lane arcade DDR dance highway, receptor targets,
## tap/hold/jump arrow renderer, hit shockwaves, particles, floating judgment & combo,
## micro timing precision bar, count-in overlay, and flanking beat-reactive visualizer.

signal lane_clicked(lane: int, pressed: bool)

const LANE_COUNT := 4
const MAX_HIT_WINDOW := 0.160

# Arrow base orientation radians when pointing UP = -PI/2 -> wait, local shape points UP (0, -1):
# LEFT = -PI/2, DOWN = PI, UP = 0.0, RIGHT = PI/2
const LANE_ANGLES := [-PI * 0.5, PI, 0.0, PI * 0.5]

# DDR Beat-Snap Color Mode: 4th Red, 8th Blue, 12th Emerald, 16th Gold
const SNAP_COLORS := {
	4: Color("#FF4668"),
	8: Color("#38B6FF"),
	12: Color("#3CE88A"),
	16: Color("#FFD644"),
}

# Runtime state driven by DanceGame each frame
var song_time: float = 0.0
var bpm: float = 120.0
var spb: float = 0.5
var offset_sec: float = 0.0
var scroll_speed_px: float = 420.0
var up_scroll: bool = true
var beat_snap_colors: bool = false
var primary_color: Color = UiThemeFactory.ACCENT_PINK
var secondary_color: Color = UiThemeFactory.ACCENT_CYAN
var beat_pulse: float = 0.0
var section_energy: float = 0.5
var fever_amount: float = 0.0
var combo: int = 0
var multiplier: int = 1
var auto_play: bool = false
var countin_text: String = ""
var countin_sub: String = ""
var countin_alpha: float = 0.0
var countin_scale: float = 1.0
var banner_text: String = ""
var banner_color: Color = Color.WHITE
var banner_timer: float = 0.0

var notes: Array[Dictionary] = []

# Lane feedback state
var lane_held: Array[bool] = [false, false, false, false]
var lane_press_flash: Array[float] = [0.0, 0.0, 0.0, 0.0]
var lane_hit_flash: Array[float] = [0.0, 0.0, 0.0, 0.0]
var lane_hit_color: Array[Color] = [
	UiThemeFactory.LANE_COLORS[0],
	UiThemeFactory.LANE_COLORS[1],
	UiThemeFactory.LANE_COLORS[2],
	UiThemeFactory.LANE_COLORS[3],
]
var lane_recoil: Array[float] = [0.0, 0.0, 0.0, 0.0]

# Floating judgment state
var _judge_text: String = ""
var _judge_color: Color = Color.WHITE
var _judge_sub: String = ""
var _judge_sub_color: Color = UiThemeFactory.TEXT_SECONDARY
var _judge_timer: float = 0.0
var _judge_max_timer: float = 0.58
var _combo_pop: float = 0.0

# Hold-OK micro lane tags
var _lane_tags: Array[Dictionary] = [] # {lane, text, color, life, max_life}

# Visual FX pools
var _rings: Array[Dictionary] = []     # {x, y, r, max_r, color, life, max_life}
var _particles: Array[Dictionary] = [] # {x, y, vx, vy, sz, color, life, max_life, diamond}
var _timing_ticks: Array[Dictionary] = [] # {delta_sec, color, age}
var _vis_bars: PackedFloat32Array = PackedFloat32Array()
var _anim_clock: float = 0.0
var _mouse_lane: int = -1


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_vis_bars.resize(14)
	for i in range(14):
		_vis_bars[i] = 0.08


func reset_visuals() -> void:
	for i in range(LANE_COUNT):
		lane_held[i] = false
		lane_press_flash[i] = 0.0
		lane_hit_flash[i] = 0.0
		lane_recoil[i] = 0.0
	_judge_timer = 0.0
	_judge_text = ""
	_judge_sub = ""
	_combo_pop = 0.0
	_lane_tags.clear()
	_rings.clear()
	_particles.clear()
	_timing_ticks.clear()
	countin_text = ""
	countin_alpha = 0.0
	banner_timer = 0.0
	queue_redraw()


func set_lane_pressed(lane: int, pressed: bool) -> void:
	if lane < 0 or lane >= LANE_COUNT:
		return
	lane_held[lane] = pressed
	if pressed:
		lane_press_flash[lane] = 1.0
		lane_recoil[lane] = 1.0


func trigger_hit_fx(
	lane: int,
	grade_label: String,
	grade_color: Color,
	delta_sec: float,
	show_offset: bool,
	new_combo: int,
	new_mult: int
) -> void:
	combo = new_combo
	multiplier = new_mult
	_judge_text = grade_label
	_judge_color = grade_color
	_judge_timer = _judge_max_timer
	if new_combo > 0:
		_combo_pop = 1.0

	if show_offset and absf(delta_sec) > 0.042:
		var ms: int = int(round(delta_sec * 1000.0))
		if ms < 0:
			_judge_sub = "FAST  %dms" % ms
			_judge_sub_color = Color("#6BE8FF")
		else:
			_judge_sub = "SLOW  +%dms" % ms
			_judge_sub_color = Color("#FF9C6B")
	elif grade_label == "MARVELOUS!":
		_judge_sub = "★ EXACT ★"
		_judge_sub_color = Color("#FFF4B2")
	else:
		_judge_sub = ""

	if lane >= 0 and lane < LANE_COUNT:
		lane_hit_flash[lane] = 1.0
		lane_hit_color[lane] = grade_color
		lane_recoil[lane] = 1.0

		var g: Dictionary = _get_geometry()
		var rx: float = float(g["x0"]) + (float(lane) + 0.5) * float(g["lane_w"])
		var ry: float = float(g["receptor_y"])
		var big: bool = (grade_label == "MARVELOUS!" or grade_label == "PERFECT!")
		_rings.append({
			"x": rx,
			"y": ry,
			"r": float(g["arrow_r"]) * 0.72,
			"max_r": float(g["arrow_r"]) * (2.25 if big else 1.75),
			"color": grade_color,
			"life": 0.30 if big else 0.24,
			"max_life": 0.30 if big else 0.24,
		})
		if GameState.particles_enabled:
			var count: int = 16 if grade_label == "MARVELOUS!" else (11 if grade_label == "PERFECT!" else 7)
			for i in range(count):
				var ang: float = randf() * TAU
				var spd: float = randf_range(95.0, 310.0 if big else 215.0)
				_particles.append({
					"x": rx + randf_range(-10.0, 10.0),
					"y": ry + randf_range(-10.0, 10.0),
					"vx": cos(ang) * spd,
					"vy": sin(ang) * spd - (45.0 if up_scroll else -45.0),
					"sz": randf_range(2.8, 6.4 if big else 4.8),
					"color": grade_color.lerp(Color.WHITE, randf_range(0.0, 0.45)),
					"life": randf_range(0.24, 0.48),
					"max_life": 0.48,
					"diamond": i % 2 == 0,
				})

	# Record micro timing tick
	if absf(delta_sec) <= MAX_HIT_WINDOW + 0.01:
		_timing_ticks.append({
			"delta_sec": clampf(delta_sec, -MAX_HIT_WINDOW, MAX_HIT_WINDOW),
			"color": grade_color,
			"age": 0.0,
		})
		if _timing_ticks.size() > 16:
			_timing_ticks.remove_at(0)

	# Boost visualizer kick
	for i in range(_vis_bars.size()):
		_vis_bars[i] = minf(1.0, _vis_bars[i] + randf_range(0.06, 0.22))


func trigger_hold_spark(lane: int) -> void:
	if lane < 0 or lane >= LANE_COUNT:
		return
	lane_hit_flash[lane] = maxf(lane_hit_flash[lane], 0.55)
	lane_hit_color[lane] = UiThemeFactory.LANE_COLORS[lane]
	if not GameState.particles_enabled:
		return
	var g: Dictionary = _get_geometry()
	var rx: float = float(g["x0"]) + (float(lane) + 0.5) * float(g["lane_w"])
	var ry: float = float(g["receptor_y"])
	for i in range(3):
		var ang: float = randf() * TAU
		var spd: float = randf_range(60.0, 165.0)
		_particles.append({
			"x": rx + randf_range(-16.0, 16.0),
			"y": ry + randf_range(-8.0, 8.0),
			"vx": cos(ang) * spd,
			"vy": sin(ang) * spd,
			"sz": randf_range(2.4, 4.6),
			"color": UiThemeFactory.LANE_COLORS[lane].lerp(Color.WHITE, 0.4),
			"life": 0.22,
			"max_life": 0.22,
			"diamond": true,
		})


func trigger_lane_tag(lane: int, text: String, col: Color) -> void:
	_lane_tags.append({
		"lane": lane,
		"text": text,
		"color": col,
		"life": 0.46,
		"max_life": 0.46,
	})


func trigger_miss_fx(lane: int) -> void:
	combo = 0
	multiplier = 1
	_judge_text = "MISS"
	_judge_color = UiThemeFactory.ACCENT_CORAL
	_judge_sub = ""
	_judge_timer = _judge_max_timer
	if lane >= 0 and lane < LANE_COUNT:
		lane_hit_flash[lane] = 0.45
		lane_hit_color[lane] = UiThemeFactory.ACCENT_CORAL


func show_banner(text: String, col: Color, dur: float = 1.65) -> void:
	banner_text = text
	banner_color = col
	banner_timer = dur


func step_fx(delta: float) -> void:
	_anim_clock += delta
	for i in range(LANE_COUNT):
		lane_press_flash[i] = maxf(0.0, lane_press_flash[i] - delta * 6.5)
		lane_hit_flash[i] = maxf(0.0, lane_hit_flash[i] - delta * 4.8)
		lane_recoil[i] = maxf(0.0, lane_recoil[i] - delta * 9.0)

	if _judge_timer > 0.0:
		_judge_timer = maxf(0.0, _judge_timer - delta)
	if _combo_pop > 0.0:
		_combo_pop = maxf(0.0, _combo_pop - delta * 5.8)
	if banner_timer > 0.0:
		banner_timer = maxf(0.0, banner_timer - delta)

	for i in range(_rings.size() - 1, -1, -1):
		var r: Dictionary = _rings[i]
		r["life"] = float(r["life"]) - delta
		if float(r["life"]) <= 0.0:
			_rings.remove_at(i)

	for i in range(_particles.size() - 1, -1, -1):
		var p: Dictionary = _particles[i]
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			_particles.remove_at(i)
		else:
			p["x"] = float(p["x"]) + float(p["vx"]) * delta
			p["y"] = float(p["y"]) + float(p["vy"]) * delta
			p["vx"] = float(p["vx"]) * (1.0 - minf(0.9, delta * 3.2))
			p["vy"] = float(p["vy"]) * (1.0 - minf(0.9, delta * 2.4))

	for i in range(_lane_tags.size() - 1, -1, -1):
		var lt: Dictionary = _lane_tags[i]
		lt["life"] = float(lt["life"]) - delta
		if float(lt["life"]) <= 0.0:
			_lane_tags.remove_at(i)

	for i in range(_timing_ticks.size() - 1, -1, -1):
		var tk: Dictionary = _timing_ticks[i]
		tk["age"] = float(tk["age"]) + delta
		if float(tk["age"]) > 4.5:
			_timing_ticks.remove_at(i)

	# Smooth organic beat-reactive visualizer bars
	for i in range(_vis_bars.size()):
		var fi: float = float(i) / float(_vis_bars.size())
		var wave: float = 0.5 + 0.5 * sin(_anim_clock * (4.2 + float(i) * 0.55) + float(i) * 0.9)
		var bass_bias: float = 1.0 - fi * 0.58
		var target: float = (0.10 + section_energy * 0.34 * wave + beat_pulse * 0.54 * bass_bias) * (1.0 + fever_amount * 0.25)
		target = clampf(target, 0.05, 1.0)
		if target > _vis_bars[i]:
			_vis_bars[i] = lerpf(_vis_bars[i], target, minf(1.0, delta * 18.0))
		else:
			_vis_bars[i] = lerpf(_vis_bars[i], target, minf(1.0, delta * 5.2))

	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			var g: Dictionary = _get_geometry()
			var x0: float = float(g["x0"])
			var hw: float = float(g["highway_w"])
			if mb.pressed:
				if mb.position.x >= x0 and mb.position.x <= x0 + hw:
					var lane: int = clampi(int((mb.position.x - x0) / float(g["lane_w"])), 0, LANE_COUNT - 1)
					_mouse_lane = lane
					lane_clicked.emit(lane, true)
			else:
				if _mouse_lane >= 0:
					lane_clicked.emit(_mouse_lane, false)
					_mouse_lane = -1


func _get_geometry() -> Dictionary:
	var lane_w: float = clampf(minf(size.x * 0.080, size.y * 0.140), 74.0, 106.0)
	var hw: float = lane_w * float(LANE_COUNT)
	var x0: float = (size.x - hw) * 0.5
	var top_y: float = 68.0
	var bot_y: float = size.y - 18.0
	var receptor_y: float = (top_y + 92.0) if up_scroll else (bot_y - 92.0)
	var arrow_r: float = lane_w * 0.375
	return {
		"lane_w": lane_w,
		"highway_w": hw,
		"x0": x0,
		"top_y": top_y,
		"bot_y": bot_y,
		"receptor_y": receptor_y,
		"arrow_r": arrow_r,
	}


func _time_to_y(t_target: float, receptor_y: float) -> float:
	var dt: float = t_target - song_time
	var dir: float = 1.0 if up_scroll else -1.0
	return receptor_y + dt * scroll_speed_px * dir


func _get_note_color(lane: int, snap: int) -> Color:
	if beat_snap_colors and SNAP_COLORS.has(snap):
		return SNAP_COLORS[snap] as Color
	return UiThemeFactory.LANE_COLORS[clampi(lane, 0, 3)]


func _draw() -> void:
	if size.x < 100.0 or size.y < 100.0:
		return
	var g: Dictionary = _get_geometry()
	var lane_w: float = float(g["lane_w"])
	var hw: float = float(g["highway_w"])
	var x0: float = float(g["x0"])
	var top_y: float = float(g["top_y"])
	var bot_y: float = float(g["bot_y"])
	var receptor_y: float = float(g["receptor_y"])
	var arrow_r: float = float(g["arrow_r"])
	var font: Font = ThemeDB.fallback_font

	# 1) Subtle flanking beat-reactive visualizer bars (outer wings, grounded at bottom)
	_draw_flank_visualizer(x0, hw)

	# 2) Sleek translucent frosted-glass center dance highway
	var h_rect := Rect2(x0, top_y, hw, bot_y - top_y)
	draw_rect(h_rect, Color(0.024, 0.035, 0.085, 0.60), true)

	# Soft inner vertical alternating lane tint
	for i in range(LANE_COUNT):
		var lx: float = x0 + float(i) * lane_w
		if i % 2 == 1:
			draw_rect(Rect2(lx, top_y, lane_w, bot_y - top_y), Color(1.0, 1.0, 1.0, 0.022), true)

	# Horizontal receptor target band highlight
	var band_h: float = arrow_r * 2.28
	var band_col: Color = primary_color.lerp(secondary_color, 0.5)
	draw_rect(
		Rect2(x0, receptor_y - band_h * 0.5, hw, band_h),
		Color(band_col.r, band_col.g, band_col.b, 0.08 + beat_pulse * 0.08 + fever_amount * 0.06),
		true
	)
	draw_line(
		Vector2(x0, receptor_y - band_h * 0.5),
		Vector2(x0 + hw, receptor_y - band_h * 0.5),
		Color(1.0, 1.0, 1.0, 0.16 + beat_pulse * 0.16),
		1.2
	)
	draw_line(
		Vector2(x0, receptor_y + band_h * 0.5),
		Vector2(x0 + hw, receptor_y + band_h * 0.5),
		Color(1.0, 1.0, 1.0, 0.16 + beat_pulse * 0.16),
		1.2
	)

	# Scrolling beat & bar measure lines locked to BPM
	if spb > 0.05:
		var visible_sec: float = (bot_y - top_y) / maxf(100.0, scroll_speed_px)
		var min_beat: int = int(floor((song_time - 0.6 - offset_sec) / spb))
		var max_beat: int = int(ceil((song_time + visible_sec + 0.6 - offset_sec) / spb))
		for b in range(maxi(0, min_beat), max_beat + 1):
			var bt: float = offset_sec + float(b) * spb
			var by: float = _time_to_y(bt, receptor_y)
			if by < top_y + 4.0 or by > bot_y - 4.0:
				continue
			var is_bar: bool = (b % 4 == 0)
			var alpha: float = (0.28 if is_bar else 0.095)
			var col: Color = Color(1.0, 1.0, 1.0, alpha) if is_bar else Color(0.76, 0.85, 1.0, alpha)
			draw_line(Vector2(x0 + 4.0, by), Vector2(x0 + hw - 4.0, by), col, 2.0 if is_bar else 1.0)

	# Lane dividers
	for i in range(1, LANE_COUNT):
		var lx: float = x0 + float(i) * lane_w
		draw_line(Vector2(lx, top_y), Vector2(lx, bot_y), Color(1.0, 1.0, 1.0, 0.10), 1.0)

	# Lane key-press vertical glow beams
	for i in range(LANE_COUNT):
		var strength: float = maxf(0.45 if lane_held[i] else 0.0, maxf(lane_press_flash[i] * 0.72, lane_hit_flash[i]))
		if strength > 0.01:
			var lx: float = x0 + float(i) * lane_w
			var bc: Color = UiThemeFactory.LANE_COLORS[i].lerp(lane_hit_color[i], lane_hit_flash[i] * 0.65)
			var beam_len: float = (bot_y - top_y) * 0.58
			var steps: int = 8
			for s in range(steps):
				var u0: float = float(s) / float(steps)
				var u1: float = float(s + 1) / float(steps)
				var seg_a: float = pow(1.0 - u0, 1.8) * strength * 0.24
				var sy0: float = receptor_y + (u0 * beam_len if up_scroll else -u1 * beam_len)
				var sy_h: float = (u1 - u0) * beam_len
				var clamped_top: float = maxf(top_y, sy0)
				var clamped_bot: float = minf(bot_y, sy0 + sy_h)
				if clamped_bot > clamped_top:
					draw_rect(Rect2(lx + 1.0, clamped_top, lane_w - 2.0, clamped_bot - clamped_top), Color(bc.r, bc.g, bc.b, seg_a), true)

	# Glowing outer highway rails (prismatic in FEVER mode!)
	var rail_l: Color = primary_color.lerp(Color.WHITE, beat_pulse * 0.35)
	var rail_r: Color = secondary_color.lerp(Color.WHITE, beat_pulse * 0.35)
	if fever_amount > 0.05:
		var prism_l: Color = Color.from_hsv(fmod(_anim_clock * 0.45, 1.0), 0.78, 1.0)
		var prism_r: Color = Color.from_hsv(fmod(_anim_clock * 0.45 + 0.33, 1.0), 0.78, 1.0)
		rail_l = rail_l.lerp(prism_l, fever_amount)
		rail_r = rail_r.lerp(prism_r, fever_amount)

	var glow_w: float = 10.0 + beat_pulse * 8.0 + fever_amount * 8.0
	draw_line(Vector2(x0, top_y), Vector2(x0, bot_y), Color(rail_l.r, rail_l.g, rail_l.b, 0.24), glow_w)
	draw_line(Vector2(x0 + hw, top_y), Vector2(x0 + hw, bot_y), Color(rail_r.r, rail_r.g, rail_r.b, 0.24), glow_w)
	draw_line(Vector2(x0, top_y), Vector2(x0, bot_y), rail_l, 2.8)
	draw_line(Vector2(x0 + hw, top_y), Vector2(x0 + hw, bot_y), rail_r, 2.8)
	draw_line(Vector2(x0, top_y), Vector2(x0 + hw, top_y), Color(1.0, 1.0, 1.0, 0.26), 1.5)
	draw_line(Vector2(x0, bot_y), Vector2(x0 + hw, bot_y), Color(1.0, 1.0, 1.0, 0.22), 1.5)

	# 3) Static 4-Lane Receptor Targets + Subtle Keycap Indicators
	for i in range(LANE_COUNT):
		var cx: float = x0 + (float(i) + 0.5) * lane_w
		var held: bool = lane_held[i]
		var rec_scale: float = 1.0 + beat_pulse * 0.055 - lane_recoil[i] * 0.13 + lane_hit_flash[i] * 0.12
		var base_c: Color = UiThemeFactory.LANE_COLORS[i]
		var rec_fill: Color = Color(base_c.r, base_c.g, base_c.b, 0.16 + (0.28 if held else 0.0) + lane_hit_flash[i] * 0.45)
		var rec_outline: Color = base_c.lerp(Color.WHITE, (0.55 if held else 0.12) + lane_hit_flash[i] * 0.65)
		_draw_receptor_arrow(Vector2(cx, receptor_y), arrow_r * rec_scale, LANE_ANGLES[i], rec_fill, rec_outline, held or lane_hit_flash[i] > 0.2)

		# Small crisp arrow-key keycap right behind receptor row
		var cap_y: float = (receptor_y - arrow_r - 22.0) if up_scroll else (receptor_y + arrow_r + 22.0)
		var cap_rect := Rect2(cx - 17.0, cap_y - 11.0, 34.0, 22.0)
		var cap_bg: Color = base_c if held else Color(0.08, 0.11, 0.23, 0.88)
		var cap_bd: Color = Color.WHITE if held else Color(base_c.r, base_c.g, base_c.b, 0.58)
		draw_rect(cap_rect, cap_bg, true)
		draw_rect(cap_rect, cap_bd, false, 1.4)
		var glyph: String = UiThemeFactory.LANE_GLYPHS[i]
		var g_col: Color = Color("#070C19") if held else Color("#EAF1FF")
		draw_string(font, Vector2(cx - 17.0, cap_y + 5.0), glyph, HORIZONTAL_ALIGNMENT_CENTER, 34.0, 14, g_col)

	# 4) Freeze / Hold Note Tails (drawn underneath arrow heads)
	var min_vis_y: float = top_y - 42.0
	var max_vis_y: float = bot_y + 42.0
	var tail_w: float = arrow_r * 0.68

	for n in notes:
		var state: int = int(n["state"])
		if state == ChartGenerator.NOTE_HIT:
			continue
		var h_dur: float = float(n["hold_dur"])
		if h_dur <= 0.001:
			continue
		var lane: int = int(n["lane"])
		var head_y: float = receptor_y if state == ChartGenerator.NOTE_HOLDING else _time_to_y(float(n["time"]), receptor_y)
		var end_y: float = _time_to_y(float(n["end_time"]), receptor_y)
		var y_lo: float = minf(head_y, end_y)
		var y_hi: float = maxf(head_y, end_y)
		if y_hi < min_vis_y or y_lo > max_vis_y:
			continue
		var cy_lo: float = maxf(top_y, y_lo)
		var cy_hi: float = minf(bot_y, y_hi)
		if cy_hi <= cy_lo:
			continue

		var cx: float = x0 + (float(lane) + 0.5) * lane_w
		var ncol: Color = _get_note_color(lane, int(n["snap"]))
		var missed: bool = (state == ChartGenerator.NOTE_MISSED)
		var active_hold: bool = (state == ChartGenerator.NOTE_HOLDING)
		var alpha_mul: float = 0.28 if missed else (1.0 if active_hold else 0.86)

		# Outer glow ribbon
		draw_rect(
			Rect2(cx - tail_w * 0.68, cy_lo, tail_w * 1.36, cy_hi - cy_lo),
			Color(ncol.r, ncol.g, ncol.b, 0.22 * alpha_mul),
			true
		)
		# Main freeze ribbon
		var body_c: Color = ncol.darkened(0.28) if not active_hold else ncol.lightened(0.12)
		draw_rect(
			Rect2(cx - tail_w * 0.5, cy_lo, tail_w, cy_hi - cy_lo),
			Color(body_c.r, body_c.g, body_c.b, 0.82 * alpha_mul),
			true
		)
		# Bright neon center spine
		draw_rect(
			Rect2(cx - tail_w * 0.14, cy_lo, tail_w * 0.28, cy_hi - cy_lo),
			Color(1.0, 1.0, 1.0, (0.85 if active_hold else 0.52) * alpha_mul),
			true
		)
		# Crisp side borders
		var bd_c: Color = Color(ncol.r, ncol.g, ncol.b, 0.96 * alpha_mul)
		draw_line(Vector2(cx - tail_w * 0.5, cy_lo), Vector2(cx - tail_w * 0.5, cy_hi), bd_c, 2.0)
		draw_line(Vector2(cx + tail_w * 0.5, cy_lo), Vector2(cx + tail_w * 0.5, cy_hi), bd_c, 2.0)
		# Rounded end cap if visible
		if end_y >= top_y and end_y <= bot_y:
			draw_circle(Vector2(cx, end_y), tail_w * 0.5, Color(ncol.r, ncol.g, ncol.b, 0.95 * alpha_mul))
			draw_circle(Vector2(cx, end_y), tail_w * 0.22, Color(1.0, 1.0, 1.0, 0.85 * alpha_mul))

	# 5) Jump Chord Connecting Sync Bars
	var drawn_groups: Dictionary = {}
	for n in notes:
		if int(n["state"]) != ChartGenerator.NOTE_PENDING or not bool(n["is_jump"]):
			continue
		var grp: int = int(n["jump_group"])
		if drawn_groups.has(grp):
			continue
		var ny: float = _time_to_y(float(n["time"]), receptor_y)
		if ny < top_y or ny > bot_y:
			continue
		drawn_groups[grp] = true
		var min_lane: int = int(n["lane"])
		var max_lane: int = min_lane
		for m in notes:
			if int(m["jump_group"]) == grp and int(m["state"]) == ChartGenerator.NOTE_PENDING:
				min_lane = mini(min_lane, int(m["lane"]))
				max_lane = maxi(max_lane, int(m["lane"]))
		if max_lane > min_lane:
			var ax: float = x0 + (float(min_lane) + 0.5) * lane_w
			var bx: float = x0 + (float(max_lane) + 0.5) * lane_w
			draw_line(Vector2(ax, ny), Vector2(bx, ny), Color(1.0, 1.0, 1.0, 0.24), 10.0)
			draw_line(Vector2(ax, ny), Vector2(bx, ny), Color(1.0, 0.97, 0.86, 0.78), 3.0)

	# 6) Incoming & Active Hold Arrow Heads
	for n in notes:
		var state: int = int(n["state"])
		if state == ChartGenerator.NOTE_HIT:
			continue
		if state == ChartGenerator.NOTE_MISSED and float(n["hold_dur"]) <= 0.0:
			var miss_y: float = _time_to_y(float(n["time"]), receptor_y)
			if miss_y < top_y - 30.0 or miss_y > bot_y + 30.0:
				continue
			var m_lane: int = int(n["lane"])
			var m_cx: float = x0 + (float(m_lane) + 0.5) * lane_w
			var fade: float = clampf(1.0 - absf(song_time - float(n["time"])) * 2.8, 0.0, 0.35)
			if fade > 0.02:
				var mc: Color = Color(0.55, 0.38, 0.44, fade)
				_draw_note_arrow(Vector2(m_cx, miss_y), arrow_r * 0.94, LANE_ANGLES[m_lane], mc, fade, false)
			continue

		var lane: int = int(n["lane"])
		var ny: float = receptor_y if state == ChartGenerator.NOTE_HOLDING else _time_to_y(float(n["time"]), receptor_y)
		if ny < top_y - 26.0 or ny > bot_y + 26.0:
			continue
		# Smooth entrance fade at far end of highway
		var entry_alpha: float = 1.0
		if up_scroll and ny > bot_y - 42.0:
			entry_alpha = clampf((bot_y - ny) / 42.0, 0.0, 1.0)
		elif not up_scroll and ny < top_y + 42.0:
			entry_alpha = clampf((ny - top_y) / 42.0, 0.0, 1.0)
		if entry_alpha <= 0.02:
			continue

		var cx: float = x0 + (float(lane) + 0.5) * lane_w
		var ncol: Color = _get_note_color(lane, int(n["snap"]))
		var sc: float = (1.08 + beat_pulse * 0.08) if state == ChartGenerator.NOTE_HOLDING else (1.0 + beat_pulse * 0.045)
		_draw_note_arrow(Vector2(cx, ny), arrow_r * sc, LANE_ANGLES[lane], ncol, entry_alpha, state == ChartGenerator.NOTE_HOLDING)

	# 7) Hit Shockwave Rings & Neon Particles
	for r in _rings:
		var t: float = 1.0 - float(r["life"]) / float(r["max_life"])
		var rad: float = lerpf(float(r["r"]), float(r["max_r"]), 1.0 - pow(1.0 - t, 2.5))
		var rc: Color = r["color"] as Color
		var a: float = pow(1.0 - t, 1.6) * 0.92
		draw_arc(Vector2(float(r["x"]), float(r["y"])), rad, 0.0, TAU, 36, Color(rc.r, rc.g, rc.b, a), lerpf(4.2, 1.0, t), true)

	for p in _particles:
		var life_t: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var pc: Color = p["color"] as Color
		var px: float = float(p["x"])
		var py: float = float(p["y"])
		var sz: float = float(p["sz"]) * (0.35 + 0.65 * life_t)
		var draw_c: Color = Color(pc.r, pc.g, pc.b, life_t * 0.95)
		if bool(p["diamond"]):
			var pts := PackedVector2Array([
				Vector2(px, py - sz),
				Vector2(px + sz * 0.85, py),
				Vector2(px, py + sz),
				Vector2(px - sz * 0.85, py),
			])
			draw_colored_polygon(pts, draw_c)
		else:
			draw_circle(Vector2(px, py), sz * 0.65, draw_c)

	# 8) Per-lane micro tags (HOLD OK! / NG)
	for lt in _lane_tags:
		var lane: int = int(lt["lane"])
		var prog: float = 1.0 - float(lt["life"]) / float(lt["max_life"])
		var cx: float = x0 + (float(lane) + 0.5) * lane_w
		var dir_y: float = 1.0 if up_scroll else -1.0
		var ty: float = receptor_y + dir_y * (arrow_r + 22.0 + prog * 18.0)
		var c: Color = lt["color"] as Color
		var a: float = clampf(1.0 - prog * 1.15, 0.0, 1.0)
		_draw_outlined_text(font, Vector2(cx - 44.0, ty), String(lt["text"]), 88.0, 13, Color(c.r, c.g, c.b, a))

	# 9) Floating Judgment, FAST/SLOW, Combo & Multiplier Callout
	var center_y: float = size.y * (0.48 if up_scroll else 0.44)
	if combo >= 2:
		var c_size: int = int(round(lerpf(48.0, 58.0, _combo_pop)))
		var c_col: Color = Color("#FFF4B8") if fever_amount > 0.35 else Color("#FFFFFF")
		_draw_outlined_text(font, Vector2(x0, center_y + 24.0), str(combo), hw, c_size, c_col)
		var tag_str: String = "COMBO  •  %d×" % multiplier
		if fever_amount > 0.35:
			tag_str = "★ HYPER FEVER  •  %d× ★" % multiplier
		var tag_col: Color = Color.from_hsv(fmod(_anim_clock * 0.5, 1.0), 0.55, 1.0) if fever_amount > 0.35 else secondary_color.lightened(0.22)
		_draw_outlined_text(font, Vector2(x0, center_y + 46.0), tag_str, hw, 12, tag_col)

	if _judge_timer > 0.0 and not _judge_text.is_empty():
		var jt: float = 1.0 - (_judge_timer / _judge_max_timer)
		var j_alpha: float = 1.0 if jt < 0.65 else clampf(1.0 - (jt - 0.65) / 0.35, 0.0, 1.0)
		var pop: float = 1.0 + exp(-jt * 16.0) * 0.28
		var fsize: int = int(round(27.0 * pop))
		var jy: float = center_y - 32.0 - jt * 10.0
		var jc: Color = Color(_judge_color.r, _judge_color.g, _judge_color.b, j_alpha)
		_draw_outlined_text(font, Vector2(x0, jy), _judge_text, hw, fsize, jc)
		if not _judge_sub.is_empty():
			var sc_col: Color = Color(_judge_sub_color.r, _judge_sub_color.g, _judge_sub_color.b, j_alpha * 0.92)
			_draw_outlined_text(font, Vector2(x0, jy + 19.0), _judge_sub, hw, 11, sc_col)

	# 10) Live Micro Timing Precision Bar
	if GameState.show_timing_bar:
		_draw_timing_bar(x0 + hw * 0.5, center_y + 68.0)

	# 11) Section / Fever Milestone Toast Banner
	if banner_timer > 0.0 and not banner_text.is_empty():
		var ba: float = clampf(minf(banner_timer * 2.5, 1.0), 0.0, 1.0)
		var by: float = (bot_y - 44.0) if up_scroll else (top_y + 42.0)
		var bw: float = hw - 36.0
		draw_rect(Rect2(x0 + 18.0, by - 16.0, bw, 28.0), Color(0.04, 0.06, 0.14, 0.72 * ba), true)
		draw_rect(Rect2(x0 + 18.0, by - 16.0, bw, 28.0), Color(banner_color.r, banner_color.g, banner_color.b, 0.85 * ba), false, 1.5)
		_draw_outlined_text(font, Vector2(x0 + 18.0, by + 3.0), banner_text, bw, 13, Color(banner_color.r, banner_color.g, banner_color.b, ba))

	# 12) Auto-Play indicator chip
	if auto_play:
		var ay: float = (bot_y - 16.0) if up_scroll else (top_y + 18.0)
		_draw_outlined_text(font, Vector2(x0, ay), "AUTO-PLAY SHOWCASE  •  PRESS F8 TO PLAY", hw, 11, Color("#FFD24A"))

	# 13) Dramatic Beat Count-In Overlay (4 - 3 - 2 - 1 - DANCE!)
	if countin_alpha > 0.02 and not countin_text.is_empty():
		var cy: float = size.y * 0.50
		var csz: int = int(round(78.0 * countin_scale))
		var cc: Color = secondary_color.lerp(Color.WHITE, 0.65)
		cc.a = countin_alpha
		_draw_outlined_text(font, Vector2(x0 - 80.0, cy), countin_text, hw + 160.0, csz, cc)
		if not countin_sub.is_empty():
			var sc2 := Color(0.92, 0.96, 1.0, countin_alpha * 0.88)
			_draw_outlined_text(font, Vector2(x0 - 80.0, cy + 32.0), countin_sub, hw + 160.0, 14, sc2)


func _draw_flank_visualizer(x0: float, hw: float) -> void:
	var n: int = _vis_bars.size()
	var avail_w: float = x0 - 34.0
	if avail_w < 80.0:
		return
	var max_span: float = minf(avail_w, 290.0)
	var gap: float = 5.0
	var bar_w: float = maxf(4.0, (max_span - gap * float(n - 1)) / float(n))
	var max_h: float = minf(size.y * 0.24, 172.0)
	var base_y: float = size.y - 18.0

	for i in range(n):
		var fi: float = float(i) / float(maxi(1, n - 1))
		var h: float = maxf(5.0, _vis_bars[i] * max_h * (1.0 - fi * 0.36))
		var fade: float = (1.0 - fi * 0.62) * (0.48 + fever_amount * 0.28)
		var col_l: Color = primary_color.lerp(secondary_color, fi)
		var col_r: Color = secondary_color.lerp(primary_color, fi)
		var lx: float = x0 - 16.0 - float(i + 1) * bar_w - float(i) * gap
		var rx: float = x0 + hw + 16.0 + float(i) * (bar_w + gap)
		draw_rect(Rect2(lx, base_y - h, bar_w, h), Color(col_l.r, col_l.g, col_l.b, fade), true)
		draw_rect(Rect2(lx, base_y - h - 3.0, bar_w, 2.5), Color(1.0, 1.0, 1.0, fade * 1.15), true)
		draw_rect(Rect2(rx, base_y - h, bar_w, h), Color(col_r.r, col_r.g, col_r.b, fade), true)
		draw_rect(Rect2(rx, base_y - h - 3.0, bar_w, 2.5), Color(1.0, 1.0, 1.0, fade * 1.15), true)


func _draw_timing_bar(cx: float, cy: float) -> void:
	var half_w: float = 92.0
	var bh: float = 5.0
	draw_rect(Rect2(cx - half_w, cy - bh * 0.5, half_w * 2.0, bh), Color(0.05, 0.07, 0.14, 0.68), true)
	# Color zones matching timing windows: 42ms, 80ms, 120ms, 160ms
	var w_good: float = half_w
	var w_great: float = half_w * (0.120 / MAX_HIT_WINDOW)
	var w_perf: float = half_w * (0.080 / MAX_HIT_WINDOW)
	var w_marv: float = half_w * (0.042 / MAX_HIT_WINDOW)
	draw_rect(Rect2(cx - w_good, cy - 1.5, w_good * 2.0, 3.0), Color(0.24, 0.84, 1.0, 0.30), true)
	draw_rect(Rect2(cx - w_great, cy - 1.5, w_great * 2.0, 3.0), Color(0.26, 0.96, 0.55, 0.40), true)
	draw_rect(Rect2(cx - w_perf, cy - 1.5, w_perf * 2.0, 3.0), Color(1.0, 0.82, 0.29, 0.55), true)
	draw_rect(Rect2(cx - w_marv, cy - 2.0, w_marv * 2.0, 4.0), Color(1.0, 0.97, 0.78, 0.82), true)
	draw_line(Vector2(cx, cy - 7.0), Vector2(cx, cy + 7.0), Color(1.0, 1.0, 1.0, 0.85), 1.6)
	for tk in _timing_ticks:
		var a: float = clampf(1.0 - float(tk["age"]) / 4.5, 0.0, 1.0)
		var tx: float = cx + (float(tk["delta_sec"]) / MAX_HIT_WINDOW) * half_w
		var c: Color = tk["color"] as Color
		draw_line(Vector2(tx, cy - 5.5), Vector2(tx, cy + 5.5), Color(c.r, c.g, c.b, a * 0.92), 2.0)


func _build_arrow_poly(center: Vector2, r: float, angle: float) -> PackedVector2Array:
	# Iconic chunky arcade DDR arrow pointing UP (negative Y) in local space
	var base := [
		Vector2(0.0, -1.00),     # Tip
		Vector2(0.95, -0.02),    # Right wing tip
		Vector2(0.68, 0.26),     # Right wing underside
		Vector2(0.32, -0.10),    # Right inner notch
		Vector2(0.32, 0.92),     # Right stem bottom
		Vector2(-0.32, 0.92),    # Left stem bottom
		Vector2(-0.32, -0.10),   # Left inner notch
		Vector2(-0.68, 0.26),    # Left wing underside
		Vector2(-0.95, -0.02),   # Left wing tip
	]
	var ca: float = cos(angle)
	var sa: float = sin(angle)
	var out := PackedVector2Array()
	out.resize(base.size())
	for i in range(base.size()):
		var p: Vector2 = base[i] * r
		out[i] = center + Vector2(p.x * ca - p.y * sa, p.x * sa + p.y * ca)
	return out


func _draw_receptor_arrow(center: Vector2, r: float, angle: float, fill: Color, outline: Color, glow: bool) -> void:
	if glow:
		var outer: PackedVector2Array = _build_arrow_poly(center, r * 1.16, angle)
		draw_colored_polygon(outer, Color(outline.r, outline.g, outline.b, 0.24))
	var poly: PackedVector2Array = _build_arrow_poly(center, r, angle)
	draw_colored_polygon(poly, fill)
	var closed := PackedVector2Array(poly)
	closed.append(poly[0])
	draw_polyline(closed, Color(0.01, 0.02, 0.06, 0.65), 4.4, true)
	draw_polyline(closed, outline, 2.4, true)


func _draw_note_arrow(center: Vector2, r: float, angle: float, col: Color, alpha: float, holding: bool) -> void:
	# Soft outer neon aura
	var aura: PackedVector2Array = _build_arrow_poly(center, r * (1.22 if holding else 1.14), angle)
	draw_colored_polygon(aura, Color(col.r, col.g, col.b, (0.36 if holding else 0.22) * alpha))

	# Dark contrast rim behind arrow body so it pops over ANY custom image
	var rim: PackedVector2Array = _build_arrow_poly(center, r * 1.05, angle)
	draw_colored_polygon(rim, Color(0.02, 0.03, 0.08, 0.88 * alpha))

	# Vibrant filled body
	var body_c: Color = col.lightened(0.18 if holding else 0.0)
	var poly: PackedVector2Array = _build_arrow_poly(center, r, angle)
	draw_colored_polygon(poly, Color(body_c.r, body_c.g, body_c.b, alpha))

	# Bright glossy inner chevron highlight
	var inner: PackedVector2Array = _build_arrow_poly(center, r * 0.56, angle)
	var hl_c: Color = col.lerp(Color.WHITE, 0.72 + beat_pulse * 0.20)
	draw_colored_polygon(inner, Color(hl_c.r, hl_c.g, hl_c.b, 0.86 * alpha))

	# Crisp specular outline
	var closed := PackedVector2Array(poly)
	closed.append(poly[0])
	draw_polyline(closed, Color(1.0, 1.0, 1.0, 0.82 * alpha), 1.8, true)


func _draw_outlined_text(font: Font, pos: Vector2, text: String, width: float, fsize: int, col: Color) -> void:
	var sh := Color(0.01, 0.02, 0.06, col.a * 0.86)
	draw_string(font, pos + Vector2(-2.0, 2.0), text, HORIZONTAL_ALIGNMENT_CENTER, width, fsize, sh)
	draw_string(font, pos + Vector2(2.0, 2.0), text, HORIZONTAL_ALIGNMENT_CENTER, width, fsize, sh)
	draw_string(font, pos + Vector2(0.0, -1.5), text, HORIZONTAL_ALIGNMENT_CENTER, width, fsize, sh)
	draw_string(font, pos + Vector2(0.0, 3.0), text, HORIZONTAL_ALIGNMENT_CENTER, width, fsize, sh)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, width, fsize, col)
