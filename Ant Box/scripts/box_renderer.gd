class_name BoxRenderer
extends RefCounted
## High-craft procedural 2D renderer for Ant Box:
## Sunlit glass-and-mahogany terrarium, ant mound, articulated 6-legged ants,
## multi-segment giant bugs, droppable flowers & snacks, and Tamagotchi thought bubbles.

const FLOWER_PALETTES: Array[Array] = [
	[Color("#FF7CA3"), Color("#FFC2D4"), Color("#FFE066")], # Sakura Pink
	[Color("#FFA938"), Color("#FFD57A"), Color("#7A3E18")], # Sunny Marigold
	[Color("#B287F5"), Color("#DEC7FF"), Color("#FFE570")], # Lavender Blossom
	[Color("#5EC8F2"), Color("#B8EBFF"), Color("#FFE066")]  # Sky Forget-Me-Not
]


static func draw_terrarium(
	c: CanvasItem,
	rect: Rect2,
	mound_pos: Vector2,
	decor_pebbles: Array[Dictionary],
	memorials: Array[Dictionary],
	time_sec: float,
	mound_glow: float
) -> void:
	var frame_t: float = 12.0
	var inner := rect.grow(-frame_t)

	# Outer mahogany shadow & wooden casing
	c.draw_rect(rect.grow(4.0), Color(0.04, 0.02, 0.01, 0.55), true)
	c.draw_rect(rect, Color("#3B2416"), true)
	c.draw_rect(rect.grow(-2.0), Color("#593722"), false, 2.0)

	# Warm sunlit sand floor base
	c.draw_rect(inner, Color("#DFC496"), true)

	# Soft sand contour dunes & warm depth shading
	var sand_mid := Color(0.82, 0.68, 0.48, 0.52)
	var sand_light := Color(0.95, 0.87, 0.70, 0.45)
	var sand_shade := Color(0.58, 0.43, 0.28, 0.26)
	c.draw_circle(inner.position + Vector2(inner.size.x * 0.22, inner.size.y * 0.30), inner.size.y * 0.44, sand_light)
	c.draw_circle(inner.position + Vector2(inner.size.x * 0.78, inner.size.y * 0.68), inner.size.y * 0.46, sand_mid)
	c.draw_rect(Rect2(inner.position, Vector2(inner.size.x, 18.0)), sand_shade, true)
	c.draw_rect(Rect2(inner.position, Vector2(14.0, inner.size.y)), sand_shade, true)

	# Mossy terrarium corners (upper-right & lower-left organic patches)
	var moss_spots: Array[Vector3] = [
		Vector3(inner.end.x - 36.0, inner.position.y + 28.0, 28.0),
		Vector3(inner.end.x - 66.0, inner.position.y + 18.0, 18.0),
		Vector3(inner.position.x + 38.0, inner.end.y - 26.0, 26.0),
		Vector3(inner.position.x + 70.0, inner.end.y - 18.0, 16.0)
	]
	for ms in moss_spots:
		var mp := Vector2(ms.x, ms.y)
		var mr: float = ms.z
		c.draw_circle(mp + Vector2(2.0, 3.0), mr, Color(0.18, 0.24, 0.12, 0.30))
		c.draw_circle(mp, mr, Color("#4D7D3B"))
		c.draw_circle(mp + Vector2(-mr * 0.22, -mr * 0.18), mr * 0.65, Color("#6EA44F"))
		c.draw_circle(mp + Vector2(mr * 0.24, -mr * 0.10), mr * 0.42, Color("#8CC262"))

	# Sand grain speckles, twigs, and river pebbles
	for p in decor_pebbles:
		var ppos: Vector2 = p["pos"]
		var kind: String = String(p["kind"])
		var r: float = float(p["r"])
		var col: Color = p["col"]
		if kind == "speck":
			c.draw_circle(ppos, r, col)
		elif kind == "pebble":
			c.draw_circle(ppos + Vector2(1.5, 2.5), r, Color(0.24, 0.16, 0.10, 0.28))
			c.draw_circle(ppos, r, col)
			c.draw_circle(ppos + Vector2(-r * 0.28, -r * 0.28), r * 0.38, col.lightened(0.28))
		elif kind == "twig":
			var end_p: Vector2 = ppos + Vector2.from_angle(float(p["ang"])) * r
			c.draw_line(ppos + Vector2(1.0, 3.0), end_p + Vector2(1.0, 3.0), Color(0.18, 0.11, 0.06, 0.30), 4.0, true)
			c.draw_line(ppos, end_p, Color("#6D4A2E"), 3.6, true)
			c.draw_line(ppos, end_p, Color("#8F6441"), 1.4, true)

	# Fallen-ant tiny leaf memorials (poignant fade-out)
	for m in memorials:
		var alpha: float = clampf(float(m["life"]) / float(m["max_life"]), 0.0, 1.0)
		var mpos: Vector2 = m["pos"]
		c.draw_circle(mpos, 5.5, Color(0.50, 0.42, 0.34, 0.35 * alpha))
		c.draw_line(mpos + Vector2(-4.0, 0.0), mpos + Vector2(4.0, 0.0), Color(0.95, 0.90, 0.78, 0.55 * alpha), 1.4)
		c.draw_line(mpos + Vector2(0.0, -4.0), mpos + Vector2(0.0, 4.0), Color(0.95, 0.90, 0.78, 0.55 * alpha), 1.4)

	# Queen's Ant Mound / Burrow Nest
	_draw_ant_mound(c, mound_pos, time_sec, mound_glow)

	# Glass inner bevel & sunlit diagonal reflection streaks
	c.draw_rect(inner, Color(0.78, 0.94, 0.96, 0.28), false, 2.0)
	var shine_a: Vector2 = inner.position + Vector2(26.0, 14.0)
	var shine_b: Vector2 = inner.position + Vector2(14.0, 92.0)
	c.draw_line(shine_a, shine_b, Color(1.0, 1.0, 1.0, 0.22), 3.0, true)
	var shine_c: Vector2 = inner.position + Vector2(56.0, 12.0)
	var shine_d: Vector2 = inner.position + Vector2(16.0, 148.0)
	c.draw_line(shine_c, shine_d, Color(1.0, 1.0, 1.0, 0.11), 2.0, true)

	# Brass corner brackets on mahogany frame
	var corners: Array[Vector2] = [
		rect.position + Vector2(6.0, 6.0),
		Vector2(rect.end.x - 6.0, rect.position.y + 6.0),
		Vector2(rect.position.x + 6.0, rect.end.y - 6.0),
		rect.end - Vector2(6.0, 6.0)
	]
	for cp in corners:
		c.draw_circle(cp, 4.5, Color("#D19E4B"))
		c.draw_circle(cp + Vector2(-1.0, -1.0), 1.8, Color("#FFE299"))


static func _draw_ant_mound(c: CanvasItem, pos: Vector2, time_sec: float, glow: float) -> void:
	# Soft outer mound shadow
	c.draw_circle(pos + Vector2(3.0, 5.0), 46.0, Color(0.28, 0.18, 0.09, 0.28))
	# Layered sandy earth rings
	c.draw_circle(pos, 44.0, Color("#B98952"))
	c.draw_circle(pos + Vector2(-2.0, -2.0), 34.0, Color("#C99A61"))
	c.draw_circle(pos + Vector2(-3.0, -3.0), 23.0, Color("#D6AA72"))

	# Subtle organic soil granules around mound rim
	for i in range(10):
		var ang: float = float(i) * TAU / 10.0 + 0.3
		var gp: Vector2 = pos + Vector2.from_angle(ang) * 32.0
		c.draw_circle(gp, 3.2, Color("#9F6E3D"))

	# Warm summon glow inside burrow
	if glow > 0.01:
		c.draw_circle(pos, 26.0 + glow * 14.0, Color(1.0, 0.85, 0.42, glow * 0.36))

	# Dark cozy burrow tunnel opening
	c.draw_circle(pos, 14.5, Color("#4A2C18"))
	c.draw_circle(pos + Vector2(1.0, 1.5), 10.5, Color("#241309"))

	# Gentle label badge beneath mound
	var pulse: float = 0.72 + 0.18 * sin(time_sec * 1.8)
	var font: Font = ThemeDB.fallback_font
	c.draw_string(
		font,
		pos + Vector2(-28.0, 56.0),
		"ANT NEST",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		10,
		Color(0.32, 0.21, 0.12, pulse)
	)


static func draw_treat(c: CanvasItem, t: TreatEntity, time_sec: float) -> void:
	var p: Vector2 = t.pos
	var draw_p: Vector2 = p - Vector2(0.0, t.drop_z)
	var bite_ratio: float = clampf(float(t.bites_left) / float(maxi(1, t.max_bites)), 0.35, 1.0)
	var sc: float = (0.55 + 0.45 * bite_ratio) * (1.0 + sin(t.wobble * PI * 3.0) * t.wobble * 0.14)

	# Ground shadow
	var sh_scale: float = clampf(1.0 - t.drop_z / 130.0, 0.35, 1.0)
	c.draw_circle(p + Vector2(2.0, 4.0), 15.0 * sc * sh_scale, Color(0.24, 0.16, 0.08, 0.28 * sh_scale))

	# Fragrant aroma pulse ring when landed
	if t.is_landed():
		var ring_t: float = fmod(t.aroma_phase, 1.0)
		var ring_r: float = lerpf(14.0, t.aura_radius * 0.55, ring_t)
		var ring_a: float = (1.0 - ring_t) * (0.28 if t.is_flower() else 0.18)
		c.draw_arc(p, ring_r, 0.0, TAU, 28, Color(t.color.r, t.color.g, t.color.b, ring_a), 1.6, true)

	if t.type_id == "flower":
		var pal: Array = FLOWER_PALETTES[t.variant % FLOWER_PALETTES.size()]
		var petal_outer: Color = pal[0]
		var petal_inner: Color = pal[1]
		var center_col: Color = pal[2]
		# Little green leaves underneath
		for li in range(2):
			var la: float = t.rotation_angle + float(li) * 2.4 + 0.5
			var lp: Vector2 = draw_p + Vector2.from_angle(la) * (13.0 * sc)
			c.draw_circle(lp, 5.5 * sc, Color("#4D9442"))
		# 6 blooming petals
		var sway: float = sin(time_sec * 2.2 + t.aroma_phase) * 0.08
		for pi in range(6):
			var pa: float = t.rotation_angle + sway + float(pi) * (TAU / 6.0)
			var pp: Vector2 = draw_p + Vector2.from_angle(pa) * (9.5 * sc)
			c.draw_circle(pp, 7.2 * sc, petal_outer)
			c.draw_circle(pp - Vector2.from_angle(pa) * (1.8 * sc), 4.2 * sc, petal_inner)
		c.draw_circle(draw_p, 5.8 * sc, center_col)
		c.draw_circle(draw_p + Vector2(-1.4, -1.4) * sc, 2.2 * sc, Color(1.0, 1.0, 1.0, 0.55))

	elif t.type_id == "cookie":
		# Crunchy golden cookie crumb with chocolate chips
		c.draw_circle(draw_p, 13.5 * sc, Color("#B87936"))
		c.draw_circle(draw_p + Vector2(-1.0, -1.0), 11.8 * sc, Color("#E3A857"))
		var chip_offsets: Array[Vector2] = [
			Vector2(-4.5, -3.5), Vector2(4.2, -2.5), Vector2(-1.8, 4.2),
			Vector2(5.0, 3.8), Vector2(0.0, -0.5)
		]
		for co in chip_offsets:
			var rot_co: Vector2 = co.rotated(t.rotation_angle) * sc
			c.draw_circle(draw_p + rot_co, 2.2 * sc, Color("#4D2A16"))

	elif t.type_id == "honey":
		# Glossy amber honeycomb cluster
		var hex_offsets: Array[Vector2] = [
			Vector2.ZERO, Vector2(8.0, 0.0), Vector2(-8.0, 0.0),
			Vector2(4.0, 7.0), Vector2(-4.0, 7.0), Vector2(4.0, -7.0), Vector2(-4.0, -7.0)
		]
		for ho in hex_offsets:
			var hp: Vector2 = draw_p + ho * sc
			c.draw_circle(hp, 5.2 * sc, Color("#C97B12"))
			c.draw_circle(hp, 3.9 * sc, Color("#FFD24C"))
		c.draw_circle(draw_p + Vector2(-3.0, -3.0) * sc, 2.6 * sc, Color(1.0, 1.0, 0.86, 0.72))

	elif t.type_id == "berry":
		# Plump juicy berry with leafy crown
		var drupes: Array[Vector2] = [
			Vector2(0.0, 4.0), Vector2(-5.5, 1.5), Vector2(5.5, 1.5),
			Vector2(-4.2, -4.2), Vector2(4.2, -4.2), Vector2(0.0, -2.0)
		]
		for d in drupes:
			var dp: Vector2 = draw_p + d * sc
			c.draw_circle(dp, 5.5 * sc, Color("#B51D44"))
			c.draw_circle(dp + Vector2(-1.2, -1.2) * sc, 3.3 * sc, Color("#F24C74"))
		# Leafy top
		c.draw_circle(draw_p + Vector2(-4.0, -9.0) * sc, 3.8 * sc, Color("#56A844"))
		c.draw_circle(draw_p + Vector2(4.0, -9.0) * sc, 3.8 * sc, Color("#6CC257"))

	else:
		# Bug feast protein chunk
		c.draw_circle(draw_p, 10.5 * sc, Color("#5F9E4A"))
		c.draw_circle(draw_p + Vector2(-1.2, -1.2), 7.8 * sc, Color("#9FE37B"))
		c.draw_circle(draw_p + Vector2(-2.5, -2.5), 3.0 * sc, Color("#EBFCA8"))


static func draw_ant(c: CanvasItem, ant: AntEntity, is_selected: bool, time_sec: float) -> void:
	var p: Vector2 = ant.pos
	var draw_p: Vector2 = p - Vector2(0.0, ant.hop_z)
	var fwd: Vector2 = Vector2.from_angle(ant.facing)
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var sc: float = ant.radius / 10.5

	# Lunge offset during bite
	draw_p += fwd * (ant.lunge_anim * 5.5)

	# Selection ring
	if is_selected:
		var pulse_r: float = ant.radius + 7.5 + sin(time_sec * 5.0) * 1.5
		c.draw_arc(p, pulse_r, 0.0, TAU, 28, Color("#FFE066"), 2.2, true)
		c.draw_circle(p, ant.radius + 5.0, Color(1.0, 0.88, 0.35, 0.16))

	# Royal Guard golden aura
	if ant.inspire_aura:
		c.draw_arc(p, 52.0, 0.0, TAU, 32, Color(0.98, 0.82, 0.30, 0.18), 1.5, true)

	# Contact shadow
	var sh_sc: float = clampf(1.0 - ant.hop_z / 90.0, 0.4, 1.0)
	c.draw_circle(p + Vector2(1.5, 3.0), 10.0 * sc * sh_sc, Color(0.22, 0.14, 0.07, 0.30 * sh_sc))

	# Determine body colors with hit-flash & slow tint
	var body_col: Color = ant.body_color
	var acc_col: Color = ant.accent_color
	if ant.slow_timer > 0.0:
		body_col = body_col.lerp(Color("#9BE3FF"), 0.42)
	if ant.hit_flash > 0.01:
		body_col = body_col.lerp(Color("#FFFFFF"), ant.hit_flash * 0.82)
		acc_col = acc_col.lerp(Color("#FFFFFF"), ant.hit_flash * 0.82)

	# 6 Animated jointed legs
	var leg_col: Color = body_col.darkened(0.32)
	var leg_anchors: Array[float] = [-3.2, 0.4, 3.8]
	for side in [-1.0, 1.0]:
		for li in range(3):
			var swing: float = sin(ant.leg_phase + float(li) * 2.1 + (0.0 if side > 0.0 else PI)) * (0.2 if ant.is_napping else 3.2)
			var base: Vector2 = draw_p + fwd * (leg_anchors[li] * sc) + right * (side * 3.0 * sc)
			var knee: Vector2 = base + right * (side * 6.0 * sc) + fwd * ((float(li - 1) * 2.4 + swing * 0.5) * sc)
			var foot: Vector2 = knee + right * (side * 3.5 * sc) + fwd * ((float(li - 1) * 3.5 + swing) * sc)
			c.draw_line(base, knee, leg_col, 1.6 * sc, true)
			c.draw_line(knee, foot, leg_col, 1.3 * sc, true)

	# Gaster (abdomen)
	var gaster_p: Vector2 = draw_p - fwd * (7.2 * sc)
	c.draw_circle(gaster_p, 5.8 * sc, body_col)
	c.draw_circle(gaster_p - fwd * (1.2 * sc) - right * (1.2 * sc), 2.6 * sc, acc_col)
	if ant.acid_ranged:
		c.draw_circle(gaster_p, 3.8 * sc, Color(0.50, 0.98, 0.36, 0.82))
	elif ant.inspire_aura:
		c.draw_line(gaster_p - right * (4.0 * sc), gaster_p + right * (4.0 * sc), Color("#F5C443"), 1.8 * sc)

	# Thorax
	c.draw_circle(draw_p, 4.0 * sc, body_col.lightened(0.08))

	# Head
	var head_p: Vector2 = draw_p + fwd * (6.2 * sc)
	var head_r: float = (5.4 if (ant.type_id == "soldier" or ant.type_id == "royal") else 4.5) * sc
	c.draw_circle(head_p, head_r, body_col.lightened(0.04))

	# Royal Guard mini gold crown
	if ant.inspire_aura:
		var crown_p: Vector2 = head_p - fwd * (1.5 * sc)
		c.draw_circle(crown_p, 2.8 * sc, Color("#FFD84D"))

	# Mandibles (larger for Soldier & Royal Guard)
	var mand_len: float = (6.4 if (ant.type_id == "soldier" or ant.type_id == "royal") else 3.6) * sc
	var pinch: float = 0.26 - ant.lunge_anim * 0.18
	for side in [-1.0, 1.0]:
		var m_base: Vector2 = head_p + fwd * (head_r * 0.72) + right * (side * 2.1 * sc)
		var m_tip: Vector2 = m_base + fwd.rotated(side * pinch) * mand_len
		c.draw_line(m_base, m_tip, acc_col.lightened(0.15), (2.2 if mand_len > 5.0 else 1.5) * sc, true)

	# Twitching curved antennae
	var ant_wiggle: float = sin(time_sec * 6.5 + ant.bubble_phase) * 0.14
	for side in [-1.0, 1.0]:
		var a_base: Vector2 = head_p + fwd * (head_r * 0.65) + right * (side * 2.2 * sc)
		var a_mid: Vector2 = a_base + fwd.rotated(side * (0.55 + ant_wiggle)) * (5.2 * sc)
		var a_tip: Vector2 = a_mid + fwd.rotated(side * (0.95 + ant_wiggle * 1.4)) * (4.0 * sc)
		c.draw_line(a_base, a_mid, leg_col, 1.1 * sc, true)
		c.draw_line(a_mid, a_tip, leg_col, 1.0 * sc, true)

	# Cute expressive eyes (closed lines when napping, bright glossy eyes when awake!)
	for side in [-1.0, 1.0]:
		var ep: Vector2 = head_p + fwd * (1.8 * sc) + right * (side * 2.4 * sc)
		if ant.is_napping:
			c.draw_line(ep - right * 1.2, ep + right * 1.2, Color("#1A100C"), 1.2)
		else:
			c.draw_circle(ep, 1.55 * sc, Color("#160E0A"))
			c.draw_circle(ep + Vector2(-0.4, -0.4), 0.55 * sc, Color("#FFFFFF"))

	# Sugar-rush sparkles
	if ant.sugar_rush_timer > 0.0:
		var sp: Vector2 = draw_p + Vector2(sin(time_sec * 12.0 + ant.uid), cos(time_sec * 10.0 + ant.uid)) * 11.0
		c.draw_circle(sp, 2.0, Color("#FFF08A"))

	# Tiny HP bar only when hurt
	if ant.hp < ant.max_hp - 0.5:
		var bw: float = 20.0
		var bp: Vector2 = draw_p + Vector2(-bw * 0.5, -ant.radius - 8.0)
		var ratio: float = clampf(ant.hp / ant.max_hp, 0.0, 1.0)
		c.draw_rect(Rect2(bp, Vector2(bw, 3.5)), Color(0.10, 0.07, 0.05, 0.85), true)
		var hp_col: Color = Color("#6CE665") if ratio > 0.45 else Color("#FF594F")
		c.draw_rect(Rect2(bp + Vector2(0.5, 0.5), Vector2((bw - 1.0) * ratio, 2.5)), hp_col, true)


static func draw_bug(c: CanvasItem, bug: BugEntity, time_sec: float) -> void:
	var p: Vector2 = bug.pos
	var draw_p: Vector2 = p - Vector2(0.0, bug.hop_z)
	var fwd: Vector2 = Vector2.from_angle(bug.facing)
	var right: Vector2 = Vector2(-fwd.y, fwd.x)

	# Telegraph indicators (charge arrow for Beetle, slam ring for Goliath)
	if bug.telegraph_timer > 0.0:
		var pulse: float = 0.5 + 0.5 * sin(time_sec * 22.0)
		if bug.telegraph_kind == "charge":
			var end_pt: Vector2 = p + bug.charge_dir * 165.0
			c.draw_line(p, end_pt, Color(1.0, 0.28, 0.22, 0.45 + 0.35 * pulse), 6.0, true)
			c.draw_circle(end_pt, 8.0, Color(1.0, 0.32, 0.25, 0.7))
		elif bug.telegraph_kind == "slam":
			c.draw_arc(p, 96.0, 0.0, TAU, 36, Color(1.0, 0.78, 0.22, 0.55 + 0.35 * pulse), 3.2, true)
			c.draw_circle(p, 96.0, Color(1.0, 0.45, 0.16, 0.12 + 0.10 * pulse))

	# Expanding shockwave animation after Goliath slam
	if bug.shockwave_anim > 0.01:
		var t_sw: float = 1.0 - bug.shockwave_anim
		var sr: float = lerpf(24.0, 128.0, t_sw)
		c.draw_arc(p, sr, 0.0, TAU, 36, Color(1.0, 0.84, 0.38, bug.shockwave_anim * 0.85), 4.5, true)

	# Determine flash / acid / burn tint
	var base_col: Color = bug.body_color
	var acc_col: Color = bug.accent_color
	if bug.acid_timer > 0.0:
		base_col = base_col.lerp(Color("#47D14E"), 0.32)
	if bug.hit_flash > 0.01:
		base_col = base_col.lerp(Color("#FFFFFF"), bug.hit_flash * 0.75)
		acc_col = acc_col.lerp(Color("#FFFFFF"), bug.hit_flash * 0.75)

	if bug.type_id == "centipede":
		_draw_centipede(c, bug, base_col, acc_col, time_sec)
	elif bug.type_id == "cockroach":
		_draw_cockroach(c, bug, draw_p, fwd, right, base_col, acc_col, time_sec)
	elif bug.type_id == "beetle":
		_draw_horned_beetle(c, bug, draw_p, fwd, right, base_col, acc_col)
	elif bug.type_id == "mantis":
		_draw_mantis(c, bug, draw_p, fwd, right, base_col, acc_col)
	elif bug.type_id == "spider":
		_draw_spider(c, bug, draw_p, fwd, right, base_col, acc_col)
	else:
		_draw_goliath(c, bug, draw_p, fwd, right, base_col, acc_col)

	# Burn / Acid status icons on bug
	if bug.burn_timer > 0.0:
		for fi in range(3):
			var fp: Vector2 = draw_p + Vector2(sin(time_sec * 10.0 + float(fi) * 2.1), -0.8 - 0.3 * sin(time_sec * 13.0 + float(fi))) * (bug.radius * 0.65)
			c.draw_circle(fp, 4.0, Color("#FF7A1A"))
			c.draw_circle(fp + Vector2(0.0, -1.5), 2.2, Color("#FFF073"))
	if bug.acid_timer > 0.0:
		for ai in range(2):
			var ap: Vector2 = draw_p + Vector2(cos(time_sec * 7.0 + float(ai) * 3.1), sin(time_sec * 6.0 + float(ai) * 2.0)) * (bug.radius * 0.55)
			c.draw_circle(ap, 3.2, Color(0.55, 1.0, 0.36, 0.85))

	# Overhead Bug HP Bar + Nameplate
	var bw: float = 54.0 if bug.threat >= 5 else 42.0
	var bp: Vector2 = draw_p + Vector2(-bw * 0.5, -bug.radius - 16.0)
	var ratio: float = clampf(bug.hp / bug.max_hp, 0.0, 1.0)
	c.draw_rect(Rect2(bp - Vector2(1.0, 1.0), Vector2(bw + 2.0, 7.0)), Color(0.10, 0.06, 0.04, 0.90), true)
	var bar_col: Color = Color("#F5C443") if bug.threat >= 5 else Color("#EB4B4B")
	c.draw_rect(Rect2(bp, Vector2(bw * ratio, 5.0)), bar_col, true)
	var font: Font = ThemeDB.fallback_font
	c.draw_string(
		font,
		bp + Vector2(-6.0, -4.0),
		bug.bug_name,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		10,
		Color("#FFF5DE")
	)


static func _draw_cockroach(c: CanvasItem, bug: BugEntity, dp: Vector2, fwd: Vector2, right: Vector2, base_col: Color, acc_col: Color, time_sec: float) -> void:
	c.draw_circle(bug.pos + Vector2(3.0, 5.0), 22.0, Color(0.18, 0.10, 0.05, 0.30))
	# 6 spiny legs
	for side in [-1.0, 1.0]:
		for li in range(3):
			var sw: float = sin(bug.leg_phase * 1.4 + float(li) * 2.0 + (0.0 if side > 0.0 else PI)) * 5.0
			var b: Vector2 = dp + fwd * float(li - 1) * 9.0 + right * (side * 10.0)
			var k: Vector2 = b + right * (side * 12.0) + fwd * (float(li - 1) * 5.0 + sw * 0.6)
			var f: Vector2 = k + right * (side * 6.0) + fwd * (float(li - 1) * 6.0 + sw)
			c.draw_line(b, k, base_col.darkened(0.35), 2.6, true)
			c.draw_line(k, f, base_col.darkened(0.45), 1.9, true)
	# Glossy oval wing-case body
	for seg in [-10.0, -2.0, 6.0]:
		var sr: float = 15.0 - absf(seg) * 0.25
		c.draw_circle(dp + fwd * seg, sr, base_col)
	# Pronotum shield & wing center line
	c.draw_circle(dp + fwd * 12.0, 11.5, acc_col)
	c.draw_line(dp - fwd * 22.0, dp + fwd * 8.0, base_col.darkened(0.42), 1.8)
	# Gloss specular highlight
	c.draw_line(dp - fwd * 12.0 - right * 4.5, dp + fwd * 4.0 - right * 4.5, Color(1.0, 0.90, 0.78, 0.32), 3.0, true)
	# Long whipping antennae
	var whip: float = sin(time_sec * 11.0 + bug.uid) * 0.24
	for side in [-1.0, 1.0]:
		var a0: Vector2 = dp + fwd * 18.0 + right * (side * 4.0)
		var a1: Vector2 = a0 + fwd.rotated(side * (0.45 + whip)) * 16.0
		var a2: Vector2 = a1 + fwd.rotated(side * (0.85 - whip)) * 15.0
		c.draw_line(a0, a1, acc_col, 1.5, true)
		c.draw_line(a1, a2, acc_col, 1.1, true)


static func _draw_centipede(c: CanvasItem, bug: BugEntity, base_col: Color, acc_col: Color, time_sec: float) -> void:
	# Draw segments from tail to head so each armored plate overlaps naturally!
	var count: int = bug.segments.size()
	for i in range(count - 1, -1, -1):
		var sp: Vector2 = bug.segments[i]
		var prev_p: Vector2 = bug.pos if i == 0 else bug.segments[i - 1]
		var dir: Vector2 = (prev_p - sp).normalized()
		if dir.length_squared() < 0.01:
			dir = Vector2.from_angle(bug.facing)
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		var seg_r: float = lerpf(11.5, 7.0, float(i) / float(maxi(1, count)))
		# Shadow
		c.draw_circle(sp + Vector2(2.0, 4.0), seg_r, Color(0.18, 0.10, 0.05, 0.24))
		# Rippling orange centipede legs
		for side in [-1.0, 1.0]:
			var wave: float = sin(bug.leg_phase * 1.5 - float(i) * 0.8 + (0.0 if side > 0.0 else PI)) * 5.0
			var l0: Vector2 = sp + perp * (side * seg_r * 0.75)
			var l1: Vector2 = l0 + perp * (side * 10.5) + dir * wave
			var l2: Vector2 = l1 + perp * (side * 5.5) - dir * (3.0 - wave * 0.5)
			c.draw_line(l0, l1, acc_col, 2.4, true)
			c.draw_line(l1, l2, acc_col.darkened(0.2), 1.8, true)
		# Armored body plate
		c.draw_circle(sp, seg_r, base_col)
		c.draw_circle(sp, seg_r * 0.65, base_col.lightened(0.14))
		c.draw_circle(sp - dir * 1.5, seg_r * 0.28, acc_col)

	# Tail feelers on last segment
	if count > 0:
		var tail_p: Vector2 = bug.segments[count - 1]
		var t_dir: Vector2 = (tail_p - (bug.segments[count - 2] if count > 1 else bug.pos)).normalized()
		for side in [-1.0, 1.0]:
			c.draw_line(tail_p, tail_p + t_dir.rotated(side * 0.45) * 14.0, acc_col, 2.0, true)

	# Head & venomous curved forcipules
	var hp: Vector2 = bug.pos
	var fwd: Vector2 = Vector2.from_angle(bug.facing)
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	c.draw_circle(hp + Vector2(2.0, 4.0), 13.0, Color(0.18, 0.10, 0.05, 0.28))
	c.draw_circle(hp, 13.0, base_col.darkened(0.12))
	var snap: float = 0.42 - bug.attack_anim * 0.25
	for side in [-1.0, 1.0]:
		var p0: Vector2 = hp + fwd * 9.0 + right * (side * 6.0)
		var p1: Vector2 = p0 + fwd.rotated(side * snap) * 12.0
		var p2: Vector2 = p1 + fwd.rotated(-side * 0.45) * 7.0
		c.draw_line(p0, p1, acc_col, 3.2, true)
		c.draw_line(p1, p2, Color("#240E0C"), 2.4, true)
		# Antennae
		var aw: float = sin(time_sec * 8.0 + float(bug.uid)) * 0.15
		c.draw_line(hp + fwd * 10.0 + right * (side * 4.0), hp + fwd.rotated(side * (0.6 + aw)) * 22.0, acc_col, 1.8, true)
		# Eyes
		c.draw_circle(hp + fwd * 6.0 + right * (side * 5.0), 2.4, Color("#FFE266"))


static func _draw_horned_beetle(c: CanvasItem, bug: BugEntity, dp: Vector2, fwd: Vector2, right: Vector2, base_col: Color, acc_col: Color) -> void:
	c.draw_circle(bug.pos + Vector2(4.0, 6.0), 29.0, Color(0.14, 0.09, 0.05, 0.34))
	# Heavy armored legs
	for side in [-1.0, 1.0]:
		for li in range(3):
			var sw: float = sin(bug.leg_phase + float(li) * 2.1 + (0.0 if side > 0.0 else PI)) * 4.0
			var b: Vector2 = dp + fwd * float(li - 1) * 11.0 + right * (side * 15.0)
			var f: Vector2 = b + right * (side * 14.0) + fwd * (float(li - 1) * 7.0 + sw)
			c.draw_line(b, f, base_col.darkened(0.4), 4.0, true)
	# Bulky gleaming carapace
	c.draw_circle(dp - fwd * 6.0, 23.0, base_col)
	c.draw_circle(dp + fwd * 11.0, 17.5, base_col.lightened(0.08))
	c.draw_line(dp - fwd * 27.0, dp + fwd * 2.0, base_col.darkened(0.55), 2.5)
	# Iridescent cobalt armor glint
	c.draw_arc(dp - fwd * 6.0, 17.0, bug.facing + 1.6, bug.facing + 3.0, 16, acc_col, 4.2, true)
	c.draw_circle(dp - fwd * 8.0 - right * 8.0, 5.2, Color(0.75, 0.88, 1.0, 0.32))
	# Iconic curved Rhinoceros Horn!
	var h0: Vector2 = dp + fwd * 22.0
	var h1: Vector2 = h0 + fwd * 16.0 - right * 2.0
	var h2: Vector2 = h1 + fwd * 10.0 + right * 3.0
	c.draw_line(h0 - right * 3.5, h1, base_col.darkened(0.2), 6.2, true)
	c.draw_line(h0 + right * 3.5, h1, acc_col, 4.0, true)
	c.draw_line(h1, h2, Color("#D8E6FF"), 3.6, true)
	# Eyes
	for side in [-1.0, 1.0]:
		c.draw_circle(dp + fwd * 20.0 + right * (side * 9.0), 2.6, Color("#FF7545"))


static func _draw_mantis(c: CanvasItem, bug: BugEntity, dp: Vector2, fwd: Vector2, right: Vector2, base_col: Color, acc_col: Color) -> void:
	c.draw_circle(bug.pos + Vector2(3.0, 5.0), 24.0, Color(0.14, 0.09, 0.05, 0.28))
	# Slender rear legs
	for side in [-1.0, 1.0]:
		for li in range(2):
			var sw: float = sin(bug.leg_phase + float(li) * 2.4 + (0.0 if side > 0.0 else PI)) * 5.0
			var b: Vector2 = dp - fwd * (4.0 + float(li) * 10.0) + right * (side * 8.0)
			var k: Vector2 = b + right * (side * 16.0) - fwd * (4.0 - sw * 0.5)
			var f: Vector2 = k + right * (side * 8.0) - fwd * (10.0 - sw)
			c.draw_line(b, k, base_col.darkened(0.2), 2.8, true)
			c.draw_line(k, f, base_col.darkened(0.3), 2.0, true)
	# Leafy abdomen & long thorax
	c.draw_circle(dp - fwd * 14.0, 14.0, base_col)
	c.draw_circle(dp - fwd * 14.0, 9.5, acc_col)
	c.draw_line(dp - fwd * 6.0, dp + fwd * 14.0, base_col, 9.5, true)
	c.draw_line(dp - fwd * 4.0, dp + fwd * 14.0, acc_col, 4.0, true)
	# Sweeping raptorial scythe forelegs!
	var slash: float = bug.attack_anim * 0.65
	for side in [-1.0, 1.0]:
		var s0: Vector2 = dp + fwd * 12.0 + right * (side * 5.0)
		var s1: Vector2 = s0 + fwd.rotated(side * (0.72 - slash)) * 18.0
		var s2: Vector2 = s1 + fwd.rotated(-side * (0.45 - slash * 0.5)) * 15.0
		c.draw_line(s0, s1, acc_col, 4.2, true)
		c.draw_line(s1, s2, Color("#E7FFAE"), 3.2, true)
	# Triangular mantis head + big compound eyes
	var hp: Vector2 = dp + fwd * 19.0
	c.draw_circle(hp, 7.5, base_col.lightened(0.1))
	for side in [-1.0, 1.0]:
		var ep: Vector2 = hp + right * (side * 6.5) + fwd * 1.5
		c.draw_circle(ep, 4.2, Color("#D8FF6B"))
		c.draw_circle(ep + fwd * 1.2, 1.6, Color("#18240E"))


static func _draw_spider(c: CanvasItem, bug: BugEntity, dp: Vector2, fwd: Vector2, right: Vector2, base_col: Color, acc_col: Color) -> void:
	var sh_sc: float = clampf(1.0 - bug.hop_z / 120.0, 0.45, 1.0)
	c.draw_circle(bug.pos + Vector2(3.0, 6.0), 26.0 * sh_sc, Color(0.14, 0.09, 0.05, 0.34 * sh_sc))
	# 8 articulated spider legs
	for side in [-1.0, 1.0]:
		for li in range(4):
			var sw: float = sin(bug.leg_phase * 1.3 + float(li) * 1.65 + (0.0 if side > 0.0 else PI)) * 5.5
			var spread: float = (float(li) - 1.5) * 0.46
			var b: Vector2 = dp + fwd * 3.0 + right * (side * 9.0)
			var k: Vector2 = b + right.rotated(side * spread) * (side * 15.0) + fwd * (sw * 0.5)
			var f: Vector2 = k + right.rotated(side * spread * 1.35) * (side * 13.0) + fwd * sw
			c.draw_line(b, k, base_col.darkened(0.25), 3.4, true)
			c.draw_line(k, f, acc_col.darkened(0.2), 2.4, true)
	# Bulbous striped abdomen
	var abd: Vector2 = dp - fwd * 13.0
	c.draw_circle(abd, 16.5, base_col)
	c.draw_circle(abd - fwd * 2.0, 10.0, acc_col)
	c.draw_circle(abd + fwd * 1.0, 5.5, base_col.darkened(0.2))
	# Cephalothorax & cluster of gleaming eyes
	var head: Vector2 = dp + fwd * 8.0
	c.draw_circle(head, 12.0, base_col.lightened(0.08))
	for ei in [-1.5, -0.5, 0.5, 1.5]:
		var ep: Vector2 = head + fwd * 9.0 + right * (ei * 3.4)
		c.draw_circle(ep, 2.0 if absf(ei) < 1.0 else 1.4, Color("#FF4A4A"))


static func _draw_goliath(c: CanvasItem, bug: BugEntity, dp: Vector2, fwd: Vector2, right: Vector2, base_col: Color, acc_col: Color) -> void:
	c.draw_circle(bug.pos + Vector2(5.0, 8.0), 38.0, Color(0.12, 0.06, 0.03, 0.38))
	# Golden boss halo
	c.draw_arc(bug.pos, 42.0, 0.0, TAU, 36, Color(0.96, 0.74, 0.24, 0.28), 2.5, true)
	# 6 heavy gilded legs
	for side in [-1.0, 1.0]:
		for li in range(3):
			var sw: float = sin(bug.leg_phase + float(li) * 2.0 + (0.0 if side > 0.0 else PI)) * 5.0
			var b: Vector2 = dp + fwd * float(li - 1) * 14.0 + right * (side * 18.0)
			var f: Vector2 = b + right * (side * 19.0) + fwd * (float(li - 1) * 9.0 + sw)
			c.draw_line(b, f, base_col.darkened(0.3), 5.5, true)
			c.draw_line(b, f, acc_col, 2.0, true)
	# Massive armored shell
	c.draw_circle(dp - fwd * 8.0, 29.0, base_col)
	c.draw_circle(dp + fwd * 14.0, 21.0, base_col.lightened(0.08))
	c.draw_arc(dp - fwd * 8.0, 22.0, bug.facing + 1.4, bug.facing + 3.2, 20, acc_col, 5.0, true)
	c.draw_line(dp - fwd * 35.0, dp + fwd * 4.0, acc_col, 2.6)
	# Colossal branching golden stag jaws!
	var jaw_snap: float = 0.52 - bug.attack_anim * 0.32
	for side in [-1.0, 1.0]:
		var j0: Vector2 = dp + fwd * 28.0 + right * (side * 9.0)
		var j1: Vector2 = j0 + fwd.rotated(side * jaw_snap) * 19.0
		var j2: Vector2 = j1 + fwd.rotated(-side * 0.35) * 12.0
		c.draw_line(j0, j1, acc_col, 6.0, true)
		c.draw_line(j1, j2, Color("#FFF0A6"), 4.2, true)
		c.draw_line(j1, j1 + fwd.rotated(-side * 0.85) * 7.0, acc_col, 3.0, true)
		c.draw_circle(dp + fwd * 24.0 + right * (side * 11.0), 3.4, Color("#FF4038"))


static func draw_thought_bubble(c: CanvasItem, ant: AntEntity, bubble: Dictionary, time_sec: float) -> void:
	var kind: String = String(bubble.get("kind", ""))
	var text_val: String = String(bubble.get("text", ""))
	if kind == "":
		return

	var bob: float = sin(time_sec * 3.4 + ant.bubble_phase) * 2.2
	var anchor: Vector2 = ant.pos - Vector2(0.0, ant.hop_z + ant.radius + 14.0)
	var center: Vector2 = anchor + Vector2(0.0, -18.0 + bob)

	var accent: Color = Color("#6D5541")
	var bg: Color = Color(1.0, 0.985, 0.945, 0.95)
	if kind == "hungry":
		accent = Color("#E87A24")
	elif kind == "tired" or kind == "zzz":
		accent = Color("#5A7BE0")
	elif kind == "bored":
		accent = Color("#9B6BD4")
	elif kind == "happy" or kind == "love" or kind == "flower":
		accent = Color("#EB5D8B")
	elif kind == "yum":
		accent = Color("#E5A31A")
	elif kind == "fight" or kind == "ouch":
		accent = Color("#DE3E3E")

	# Two tiny cloud thought-dots leading up from the ant's head
	c.draw_circle(anchor + Vector2(1.0, -1.0), 2.2, bg)
	c.draw_arc(anchor + Vector2(1.0, -1.0), 2.2, 0.0, TAU, 10, accent, 1.0, true)
	c.draw_circle(anchor + Vector2(2.0, -6.5), 3.2, bg)
	c.draw_arc(anchor + Vector2(2.0, -6.5), 3.2, 0.0, TAU, 10, accent, 1.1, true)

	# Puffy pill cloud shape
	var font: Font = ThemeDB.fallback_font
	var text_size: Vector2 = font.get_string_size(text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
	var bw: float = maxf(54.0, text_size.x + 26.0)
	var bh: float = 20.0
	var r: float = bh * 0.5
	var left_c := Vector2(center.x - bw * 0.5 + r, center.y)
	var right_c := Vector2(center.x + bw * 0.5 - r, center.y)

	# Soft drop shadow
	var sh_col := Color(0.12, 0.07, 0.03, 0.24)
	c.draw_circle(left_c + Vector2(1.0, 2.0), r, sh_col)
	c.draw_circle(right_c + Vector2(1.0, 2.0), r, sh_col)
	c.draw_rect(Rect2(Vector2(left_c.x, center.y - r) + Vector2(1.0, 2.0), Vector2(right_c.x - left_c.x, bh)), sh_col, true)

	# Colored outline + creamy cloud fill
	c.draw_circle(left_c, r + 1.5, accent)
	c.draw_circle(right_c, r + 1.5, accent)
	c.draw_rect(Rect2(Vector2(left_c.x, center.y - r - 1.5), Vector2(right_c.x - left_c.x, bh + 3.0)), accent, true)
	c.draw_circle(left_c, r, bg)
	c.draw_circle(right_c, r, bg)
	c.draw_rect(Rect2(Vector2(left_c.x, center.y - r), Vector2(right_c.x - left_c.x, bh)), bg, true)

	# Expressive bespoke Tamagotchi mini-icon on the left inside the bubble
	var icon_p := Vector2(center.x - bw * 0.5 + 11.0, center.y)
	_draw_bubble_icon(c, icon_p, kind, accent)

	# Crisp dark ink text
	c.draw_string(
		font,
		Vector2(center.x - bw * 0.5 + 19.0, center.y + 3.8),
		text_val,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		10,
		Color("#2E1D12")
	)


static func _draw_bubble_icon(c: CanvasItem, p: Vector2, kind: String, col: Color) -> void:
	if kind == "hungry":
		# Mini cookie icon
		c.draw_circle(p, 5.2, Color("#D99443"))
		c.draw_circle(p + Vector2(-1.6, -1.2), 1.2, Color("#4D2A16"))
		c.draw_circle(p + Vector2(1.8, 0.8), 1.2, Color("#4D2A16"))
		c.draw_circle(p + Vector2(-0.5, 2.0), 1.0, Color("#4D2A16"))
	elif kind == "tired" or kind == "zzz":
		# Cozy crescent moon
		c.draw_circle(p, 4.8, col)
		c.draw_circle(p + Vector2(2.2, -1.4), 4.0, Color(1.0, 0.985, 0.945, 1.0))
	elif kind == "bored":
		# Spiral sigh swirl
		c.draw_arc(p, 4.4, 0.2, TAU * 0.85, 14, col, 1.5, true)
		c.draw_arc(p + Vector2(0.5, 0.3), 2.1, 0.4, TAU * 0.8, 10, col, 1.3, true)
	elif kind == "love" or kind == "happy":
		# Cute little heart
		c.draw_circle(p + Vector2(-2.2, -1.2), 2.6, col)
		c.draw_circle(p + Vector2(2.2, -1.2), 2.6, col)
		c.draw_polygon(PackedVector2Array([
			p + Vector2(-4.5, -0.5),
			p + Vector2(4.5, -0.5),
			p + Vector2(0.0, 4.8)
		]), PackedColorArray([col, col, col]))
	elif kind == "flower":
		for i in range(5):
			c.draw_circle(p + Vector2.from_angle(float(i) * TAU / 5.0) * 3.0, 2.0, col)
		c.draw_circle(p, 1.8, Color("#FFE066"))
	elif kind == "yum":
		c.draw_circle(p, 4.2, Color("#FFD24C"))
		c.draw_circle(p + Vector2(-1.2, -1.2), 1.4, Color("#FFFFFF"))
	else:
		# Fight / Ouch star burst
		for i in range(4):
			var a: float = float(i) * PI * 0.25
			c.draw_line(p - Vector2.from_angle(a) * 4.5, p + Vector2.from_angle(a) * 4.5, col, 1.5)
