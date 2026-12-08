class_name MinimapHud
extends Control
## Custom-drawn fog-of-war tactical minimap / radar.
## Shows explored rooms & corridors, hazard grates, weapon drops, power-ups,
## alerted/nearby enemies (or ALL enemies with Nano-Radar!), boss marker,
## locked/unlocked exit portal, and the player heading FOV cone.

var level: LevelGenerator.GeneratedLevel
var player: PlayerController
var enemies: Array[EnemyEntity] = []
var pickups: Array[PickupEntity] = []
var portal_unlocked: bool = false
var accent_color: Color = Color("#3CE8FF")
var expanded: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func bind_data(p_level: LevelGenerator.GeneratedLevel, p_player: PlayerController, p_accent: Color) -> void:
	level = p_level
	player = p_player
	accent_color = p_accent
	queue_redraw()


func update_refs(p_enemies: Array[EnemyEntity], p_pickups: Array[PickupEntity], p_portal_unlocked: bool) -> void:
	enemies = p_enemies
	pickups = p_pickups
	portal_unlocked = p_portal_unlocked
	queue_redraw()


func _draw() -> void:
	if level == null or player == null:
		return

	var rect := Rect2(Vector2.ZERO, size)
	var bg_col := Color(0.025, 0.036, 0.072, 0.84 if expanded else 0.76)
	draw_rect(rect, bg_col, true)

	var radar_on: bool = player.is_buff_active("radar")
	var pad: float = 10.0
	var inner_w: float = maxf(20.0, size.x - pad * 2.0)
	var inner_h: float = maxf(20.0, size.y - pad * 2.0)
	var cell_px: float = minf(inner_w / float(level.grid_w), inner_h / float(level.grid_h))
	var map_w: float = cell_px * float(level.grid_w)
	var map_h: float = cell_px * float(level.grid_h)
	var origin := Vector2((size.x - map_w) * 0.5, (size.y - map_h) * 0.5)

	var room_col := Color(0.18, 0.23, 0.34, 0.92).lerp(accent_color, 0.14)
	var corr_col := Color(0.12, 0.16, 0.25, 0.88)
	var haz_col := Color(0.95, 0.45, 0.15, 0.78)
	var wall_rim := Color(0.36, 0.46, 0.66, 0.45)

	# Draw explored (or radar-revealed) cells
	for gy in range(level.grid_h):
		for gx in range(level.grid_w):
			var idx: int = gy * level.grid_w + gx
			var seen: bool = radar_on or level.explored[idx] != 0
			if not seen:
				continue
			var c: int = int(level.grid[idx])
			var cr := Rect2(origin.x + float(gx) * cell_px, origin.y + float(gy) * cell_px, cell_px + 0.5, cell_px + 0.5)
			if c == LevelGenerator.CELL_ROOM:
				draw_rect(cr, room_col, true)
			elif c == LevelGenerator.CELL_CORRIDOR:
				draw_rect(cr, corr_col, true)
			elif c == LevelGenerator.CELL_HAZARD:
				draw_rect(cr, haz_col, true)
			elif c == LevelGenerator.CELL_PILLAR:
				draw_rect(cr, Color(0.05, 0.07, 0.12, 0.95), true)
			else:
				# Crisp subtle wall outline next to walkable explored cells
				if level.is_walkable(gx + 1, gy) or level.is_walkable(gx - 1, gy) or level.is_walkable(gx, gy + 1) or level.is_walkable(gx, gy - 1):
					draw_rect(cr, wall_rim, true)

	# Helper closure to map world XZ -> minimap px
	var inv_cs: float = cell_px / level.cell_size

	# Draw pickups (weapon crates & power-ups)
	for pk in pickups:
		if not is_instance_valid(pk):
			continue
		var pg: Vector2i = level.world_to_grid(pk.global_position)
		if pg.x < 0 or pg.y < 0 or pg.x >= level.grid_w or pg.y >= level.grid_h:
			continue
		if not radar_on and level.explored[pg.y * level.grid_w + pg.x] == 0:
			continue
		var mp := Vector2(origin.x + pk.global_position.x * inv_cs, origin.y + pk.global_position.z * inv_cs)
		if pk.kind == "weapon":
			var r: float = maxf(3.2, cell_px * 0.62)
			draw_rect(Rect2(mp - Vector2(r, r), Vector2(r * 2.0, r * 2.0)), pk.accent_color, true)
			draw_rect(Rect2(mp - Vector2(r, r), Vector2(r * 2.0, r * 2.0)), Color.WHITE, false, 1.0)
		else:
			var pr: float = maxf(2.2, cell_px * (0.45 if pk.is_timed_powerup else 0.34))
			draw_circle(mp, pr, pk.accent_color)

	# Draw Exit Portal marker (always shown once unlocked or radar-active or explored!)
	var eg: Vector2i = level.world_to_grid(level.portal_pos)
	var portal_seen: bool = portal_unlocked or radar_on or (eg.y >= 0 and eg.y < level.grid_h and eg.x >= 0 and eg.x < level.grid_w and level.explored[eg.y * level.grid_w + eg.x] != 0)
	if portal_seen:
		var ep := Vector2(origin.x + level.portal_pos.x * inv_cs, origin.y + level.portal_pos.z * inv_cs)
		var pulse: float = 0.88 + 0.24 * sin(Time.get_ticks_msec() * 0.008)
		var dr: float = maxf(4.6, cell_px * 0.85) * pulse
		var pcol: Color = Color("#42F58D") if portal_unlocked else Color("#FF3B5C")
		var pts := PackedVector2Array([
			ep + Vector2(0, -dr),
			ep + Vector2(dr, 0),
			ep + Vector2(0, dr),
			ep + Vector2(-dr, 0),
		])
		draw_colored_polygon(pts, pcol)
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color.WHITE, 1.3)

	# Draw Enemies
	for en in enemies:
		if not is_instance_valid(en) or not en.alive:
			continue
		var dist: float = en.global_position.distance_to(player.global_position)
		if not radar_on and not en.alerted and dist > 14.0 and not en.is_boss:
			var eg2: Vector2i = level.world_to_grid(en.global_position)
			if eg2.x < 0 or eg2.y < 0 or eg2.x >= level.grid_w or eg2.y >= level.grid_h:
				continue
			if level.explored[eg2.y * level.grid_w + eg2.x] == 0:
				continue
		var ep2 := Vector2(origin.x + en.global_position.x * inv_cs, origin.y + en.global_position.z * inv_cs)
		if en.is_boss:
			var br: float = maxf(4.5, cell_px * 0.82)
			draw_circle(ep2, br + 1.5, Color("#FFD24A"))
			draw_circle(ep2, br, Color("#FF2244"))
		else:
			var er: float = maxf(2.4, cell_px * 0.44)
			draw_circle(ep2, er, Color("#FF4058"))

	# Draw Player position & facing FOV cone
	var pp := Vector2(origin.x + player.global_position.x * inv_cs, origin.y + player.global_position.z * inv_cs)
	var fwd3: Vector3 = -player.global_transform.basis.z
	var fwd2 := Vector2(fwd3.x, fwd3.z).normalized()
	var cone_len: float = maxf(14.0, cell_px * 2.8)
	var left_v: Vector2 = fwd2.rotated(-0.46) * cone_len
	var right_v: Vector2 = fwd2.rotated(0.46) * cone_len
	draw_colored_polygon(PackedVector2Array([pp, pp + left_v, pp + right_v]), Color(0.24, 0.91, 1.0, 0.24))
	draw_circle(pp, maxf(3.2, cell_px * 0.56), Color("#FFFFFF"))
	draw_circle(pp, maxf(2.0, cell_px * 0.36), Color("#3CE8FF"))

	# Crisp radar border & subtle Nano-Radar glow pulse
	var border_c: Color = Color("#94FF3B") if radar_on else accent_color.lerp(Color.WHITE, 0.2)
	draw_rect(rect.grow(-0.5), border_c, false, 2.0 if radar_on else 1.5)
	if radar_on:
		var sweep: float = fmod(Time.get_ticks_msec() * 0.0011, 1.0)
		var sr: float = sweep * minf(size.x, size.y) * 0.48
		draw_arc(pp, sr, 0.0, TAU, 32, Color(0.58, 1.0, 0.24, (1.0 - sweep) * 0.45), 1.5)
