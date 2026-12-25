class_name OceanArena
extends Node2D
## Core Gameplay Engine for "Sea Babes Gravity Catcher" (Isekai Fisher).
## Handles the enchanted fishing boat drop, gravity-accelerated net dive,
## streamline tuck, slipstream boost rings, bubble jet currents, graze bonuses,
## 5 distinct ocean hazards, anime speed-lines, and the Sea Babe seabed catch finale!

signal hud_updated(data: Dictionary)
signal dive_succeeded(result: Dictionary)
signal dive_failed(reason: String, stats: Dictionary)
signal callout_triggered(text: String, col: Color)

enum Mode { IDLE_PREVIEW, PRE_DROP, DIVING, CATCH_ANIM, ENDED }

const VIEW_W := 1280.0
const VIEW_H := 720.0
const PLAY_LEFT := 150.0
const PLAY_RIGHT := 1130.0
const SURFACE_Y := 210.0
const PX_PER_METER := 14.0

var mode: int = Mode.IDLE_PREVIEW
var current_level_idx: int = 0
var lvl_cfg: Dictionary = {}
var babe_cfg: Dictionary = {}

# Camera & Animation timers
var cam_y: float = 0.0
var seabed_y: float = 9000.0
var _time: float = 0.0
var _shake: float = 0.0
var _flash_alpha: float = 0.0
var _flash_col: Color = Color.WHITE
var _catch_anim_t: float = 0.0
var _pending_result: Dictionary = {}

# Player Boat & Enchanted Gravity Net state
var boat_x: float = 640.0
var net_pos := Vector2(640.0, 225.0)
var net_vx: float = 0.0
var net_vy: float = 0.0
var net_hp: int = 3
var max_hp: int = 3
var is_tucking: bool = false
var _invuln_t: float = 0.0
var _jet_sound_cd: float = 0.0
var _using_mouse: bool = false
var _mouse_target_x: float = 640.0

# Score, Speed & Telemetry
var peak_speed: float = 0.0
var speed_combo: int = 0
var rings_hit: int = 0
var pearls_collected: int = 0
var grazes_count: int = 0
var hits_taken: int = 0
var score: int = 0

# Swimming Sea Babe target at the ocean floor
var babe_x: float = 640.0
var babe_dir: float = 1.0
var _babe_sprite: Sprite2D
var _babe_shader_mat: ShaderMaterial

# World Entities & Particles
var _hazards: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _jets: Array[Dictionary] = []
var _pearls: Array[Dictionary] = []
var _hearts: Array[Dictionary] = []
var _bubbles: Array[Dictionary] = []
var _particles: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _trail: Array[Dictionary] = []
var _bg_fish: Array[Dictionary] = []

# Preloaded Gameplay Sprites
var _tex_net_open: Texture2D
var _tex_net_tuck: Texture2D
var _tex_boat: Texture2D
var _tex_puffer: Texture2D
var _tex_jelly: Texture2D
var _tex_mine: Texture2D
var _tex_shark: Texture2D
var _tex_coral: Texture2D
var _tex_ring: Texture2D
var _tex_pearl: Texture2D
var _tex_heart: Texture2D


func _ready() -> void:
	_tex_net_open = TextureLoader.tex("res://assets/sprites/net_open.png")
	_tex_net_tuck = TextureLoader.tex("res://assets/sprites/net_tuck.png")
	_tex_boat = TextureLoader.tex("res://assets/sprites/boat_fisher.png")
	_tex_puffer = TextureLoader.tex("res://assets/sprites/pufferfish.png")
	_tex_jelly = TextureLoader.tex("res://assets/sprites/jellyfish.png")
	_tex_mine = TextureLoader.tex("res://assets/sprites/sea_mine.png")
	_tex_shark = TextureLoader.tex("res://assets/sprites/shark.png")
	_tex_coral = TextureLoader.tex("res://assets/sprites/coral_spire.png")
	_tex_ring = TextureLoader.tex("res://assets/sprites/boost_ring.png")
	_tex_pearl = TextureLoader.tex("res://assets/sprites/pearl.png")
	_tex_heart = TextureLoader.tex("res://assets/sprites/heart_bubble.png")

	_setup_babe_portrait_node()
	_init_ambient_life()
	set_preview_scene(0)


func _setup_babe_portrait_node() -> void:
	## Circular-masked high-res Sea Babe portrait sprite rendered right on the seabed!
	_babe_sprite = Sprite2D.new()
	_babe_sprite.z_index = 4
	_babe_sprite.visible = false
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform vec4 rim_col : source_color = vec4(1.0, 0.88, 0.42, 1.0);
uniform float pulse = 0.0;
void fragment() {
	// Square center-upper portrait crop from 16:9 Gallery CG
	vec2 uv = UV;
	vec2 d = uv - vec2(0.5);
	float dist = length(d);
	if (dist > 0.5) {
		discard;
	}
	vec2 sample_uv = vec2(0.5 + d.x * 0.54, 0.43 + d.y * 0.86);
	vec4 tex_c = texture(TEXTURE, clamp(sample_uv, vec2(0.0), vec2(1.0)));
	float rim = smoothstep(0.41, 0.48, dist);
	vec4 glow_rim = mix(rim_col, vec4(1.0, 0.98, 0.86, 1.0), 0.35 + 0.35 * sin(pulse * 5.0));
	COLOR = mix(tex_c, glow_rim, rim);
	COLOR.a = smoothstep(0.50, 0.485, dist);
}
"""
	_babe_shader_mat = ShaderMaterial.new()
	_babe_shader_mat.shader = sh
	_babe_sprite.material = _babe_shader_mat
	add_child(_babe_sprite)


func _init_ambient_life() -> void:
	_bubbles.clear()
	for _i in range(42):
		_bubbles.append({
			"x": randf_range(40.0, VIEW_W - 40.0),
			"y": randf_range(0.0, VIEW_H),
			"r": randf_range(2.5, 9.5),
			"spd": randf_range(22.0, 72.0),
			"ph": randf_range(0.0, TAU),
		})
	_bg_fish.clear()
	for _j in range(16):
		_bg_fish.append({
			"x": randf_range(0.0, VIEW_W),
			"y": randf_range(240.0, VIEW_H - 60.0),
			"spd": randf_range(28.0, 70.0) * (1.0 if randf() < 0.5 else -1.0),
			"sz": randf_range(6.0, 14.0),
		})


func set_preview_scene(level_idx: int) -> void:
	current_level_idx = clampi(level_idx, 0, GameData.LEVELS.size() - 1)
	lvl_cfg = GameData.LEVELS[current_level_idx]
	babe_cfg = GameData.get_gallery_item(String(lvl_cfg["babe_gallery_id"]))
	mode = Mode.IDLE_PREVIEW
	cam_y = 0.0
	boat_x = VIEW_W * 0.5
	net_pos = Vector2(boat_x, SURFACE_Y + 34.0)
	_babe_sprite.visible = false
	queue_redraw()


func start_level(level_idx: int) -> void:
	current_level_idx = clampi(level_idx, 0, GameData.LEVELS.size() - 1)
	lvl_cfg = GameData.LEVELS[current_level_idx]
	babe_cfg = GameData.get_gallery_item(String(lvl_cfg["babe_gallery_id"]))

	seabed_y = SURFACE_Y + float(lvl_cfg["depth_m"]) * PX_PER_METER
	cam_y = 0.0
	boat_x = VIEW_W * 0.5
	_mouse_target_x = boat_x
	_using_mouse = false
	net_pos = Vector2(boat_x, SURFACE_Y + 26.0)
	net_vx = 0.0
	net_vy = 0.0
	net_hp = max_hp
	is_tucking = false
	_invuln_t = 0.0
	_shake = 0.0
	_flash_alpha = 0.0
	_catch_anim_t = 0.0
	_pending_result.clear()

	peak_speed = 0.0
	speed_combo = 0
	rings_hit = 0
	pearls_collected = 0
	grazes_count = 0
	hits_taken = 0
	score = 0

	babe_x = VIEW_W * 0.5
	babe_dir = 1.0 if randf() < 0.5 else -1.0

	var b_tex: Texture2D = TextureLoader.tex(String(babe_cfg["image"]))
	_babe_sprite.texture = b_tex
	if b_tex != null:
		var tw: float = maxf(1.0, float(b_tex.get_width()))
		var th: float = maxf(1.0, float(b_tex.get_height()))
		var target_sz: float = float(lvl_cfg["babe_radius"]) * 2.15
		_babe_sprite.scale = Vector2(target_sz / tw, target_sz / th)
	_babe_shader_mat.set_shader_parameter("rim_col", lvl_cfg["accent_col"])
	_babe_sprite.visible = true

	_generate_ocean_course()
	_particles.clear()
	_popups.clear()
	_trail.clear()

	mode = Mode.PRE_DROP
	_emit_hud()
	callout_triggered.emit("AIM YOUR BOAT & CLICK OR PRESS [SPACE] TO DROP THE NET!", Color(1.0, 0.90, 0.44))
	queue_redraw()


func _generate_ocean_course() -> void:
	_hazards.clear()
	_rings.clear()
	_jets.clear()
	_pearls.clear()
	_hearts.clear()

	var density: float = float(lvl_cfg["hazard_density"])
	var allowed: Array = lvl_cfg["hazards"]
	var start_y: float = SURFACE_Y + 420.0
	var end_y: float = seabed_y - 540.0
	var cur_y: float = start_y
	var safe_lane_x: float = VIEW_W * 0.5
	var row_idx: int = 0

	while cur_y < end_y:
		row_idx += 1
		# Smoothly meander a guaranteed navigable safe/boost flow line down the ocean!
		safe_lane_x = clampf(safe_lane_x + randf_range(-250.0, 250.0), PLAY_LEFT + 120.0, PLAY_RIGHT - 120.0)

		# 1. Place Golden Slipstream Boost Ring or Bubble Jet Stream along the rewarding flow line
		if row_idx % 3 == 1:
			_rings.append({
				"x": safe_lane_x,
				"y": cur_y,
				"r_x": 74.0,
				"r_y": 32.0,
				"hit": false,
				"pulse": randf_range(0.0, TAU),
			})
			# Add a sparkly trail of 3 pearls below every other ring!
			if row_idx % 2 == 1:
				for pk in range(3):
					_pearls.append({
						"x": clampf(safe_lane_x + float(pk - 1) * 18.0, PLAY_LEFT + 60.0, PLAY_RIGHT - 60.0),
						"y": cur_y + 85.0 + float(pk) * 62.0,
						"r": 22.0,
						"taken": false,
						"ph": randf_range(0.0, TAU),
					})
		elif row_idx % 5 == 0:
			_jets.append({
				"x": safe_lane_x,
				"y": cur_y,
				"w": 84.0,
				"h": 410.0,
				"ph": randf_range(0.0, TAU),
			})
		elif row_idx % 4 == 2:
			# Bonus pearl arc
			for pk2 in range(4):
				var px: float = clampf(safe_lane_x + sin(float(pk2) * 0.9) * 85.0, PLAY_LEFT + 65.0, PLAY_RIGHT - 65.0)
				_pearls.append({
					"x": px,
					"y": cur_y + float(pk2) * 56.0,
					"r": 22.0,
					"taken": false,
					"ph": float(pk2) * 0.7,
				})

		# Occasional Heart Bubble for comebacks on deeper runs
		if row_idx > 4 and row_idx % 11 == 0:
			var hx_heart: float = clampf(safe_lane_x + (160.0 if safe_lane_x < 640.0 else -160.0), PLAY_LEFT + 90.0, PLAY_RIGHT - 90.0)
			_hearts.append({
				"x": hx_heart,
				"y": cur_y + 40.0,
				"r": 28.0,
				"taken": false,
				"ph": randf_range(0.0, TAU),
			})

		# 2. Spawn 1–3 Hazards flanking or patrolling around the safe flow lane!
		var count: int = 1 + (1 if randf() < 0.55 * density else 0) + (1 if randf() < 0.28 * density else 0)
		for _h in range(count):
			var h_kind: String = String(allowed[randi() % allowed.size()])
			var hx: float = randf_range(PLAY_LEFT + 70.0, PLAY_RIGHT - 70.0)
			# Ensure static hazards never completely plug the safe boost ring opening
			if absf(hx - safe_lane_x) < 135.0:
				hx = safe_lane_x + (165.0 if hx >= safe_lane_x else -165.0)
				hx = clampf(hx, PLAY_LEFT + 65.0, PLAY_RIGHT - 65.0)

			var hy: float = cur_y + randf_range(-55.0, 95.0)
			var h_entry := {
				"kind": h_kind,
				"x": hx,
				"y": hy,
				"base_x": hx,
				"base_y": hy,
				"r": 34.0,
				"vx": 0.0,
				"ph": randf_range(0.0, TAU),
				"hit": false,
				"grazed": false,
				"warned": false,
			}
			match h_kind:
				"puffer":
					h_entry["r"] = 35.0
					h_entry["vx"] = randf_range(95.0, 165.0) * (1.0 if randf() < 0.5 else -1.0)
				"jelly":
					h_entry["r"] = 33.0
					h_entry["vx"] = randf_range(40.0, 85.0) * (1.0 if randf() < 0.5 else -1.0)
				"mine":
					h_entry["r"] = 38.0
				"coral":
					h_entry["r"] = 42.0
					# Attach coral spires neatly near left/right walls or reef ledges
					if randf() < 0.65:
						var on_left: bool = (safe_lane_x > VIEW_W * 0.5)
						h_entry["x"] = PLAY_LEFT + 54.0 if on_left else PLAY_RIGHT - 54.0
						h_entry["base_x"] = h_entry["x"]
				"shark":
					h_entry["r"] = 34.0
					var from_left: bool = randf() < 0.5
					h_entry["x"] = PLAY_LEFT - 110.0 if from_left else PLAY_RIGHT + 110.0
					h_entry["vx"] = randf_range(290.0, 410.0) * (1.0 if from_left else -1.0)
					h_entry["active"] = false
			_hazards.append(h_entry)

		# Spacing tightens slightly on harder deeper levels
		cur_y += randf_range(250.0, 340.0) / clampf(density, 0.85, 1.35)


func _unhandled_input(event: InputEvent) -> void:
	if mode == Mode.PRE_DROP:
		if event is InputEventMouseMotion:
			_using_mouse = true
			_mouse_target_x = clampf(get_local_mouse_position().x, PLAY_LEFT + 80.0, PLAY_RIGHT - 80.0)
		elif event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_drop_net()
		elif event is InputEventKey and event.pressed and not event.echo:
			var kc: int = (event as InputEventKey).keycode
			if kc == KEY_SPACE or kc == KEY_DOWN or kc == KEY_S or kc == KEY_ENTER:
				_drop_net()
	elif mode == Mode.DIVING:
		if event is InputEventMouseMotion:
			_using_mouse = true
			_mouse_target_x = clampf(get_local_mouse_position().x, PLAY_LEFT + 44.0, PLAY_RIGHT - 44.0)


func _drop_net() -> void:
	if mode != Mode.PRE_DROP:
		return
	mode = Mode.DIVING
	net_pos = Vector2(boat_x, SURFACE_Y + 34.0)
	net_vy = 230.0
	net_vx = 0.0
	AudioEngine.play("splash", 1.0, 1.0)
	_spawn_burst(net_pos, 22, Color(0.75, 0.96, 1.0), 180.0)
	callout_triggered.emit("DIVE! DODGE HAZARDS · HIT RINGS · HOLD [SPACE / CLICK] TO STREAMLINE!", Color(0.58, 0.96, 1.0))
	_emit_hud()


func _process(delta: float) -> void:
	_time += delta
	_update_ambient(delta)
	_update_particles_and_popups(delta)

	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 28.0)
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 2.2)
	if _invuln_t > 0.0:
		_invuln_t = maxf(0.0, _invuln_t - delta)
	if _jet_sound_cd > 0.0:
		_jet_sound_cd = maxf(0.0, _jet_sound_cd - delta)

	match mode:
		Mode.IDLE_PREVIEW:
			boat_x = VIEW_W * 0.5 + sin(_time * 0.9) * 140.0
			net_pos = Vector2(boat_x, SURFACE_Y + 34.0 + sin(_time * 2.2) * 5.0)
		Mode.PRE_DROP:
			_process_pre_drop(delta)
		Mode.DIVING:
			_process_diving(delta)
		Mode.CATCH_ANIM:
			_process_catch_anim(delta)

	_update_babe_sprite_transform()
	queue_redraw()


func _process_pre_drop(delta: float) -> void:
	var dir: float = 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir -= 1.0; _using_mouse = false
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir += 1.0; _using_mouse = false
	if _using_mouse:
		boat_x = lerpf(boat_x, _mouse_target_x, minf(1.0, delta * 12.0))
	else:
		boat_x = clampf(boat_x + dir * 560.0 * delta, PLAY_LEFT + 80.0, PLAY_RIGHT - 80.0)
	net_pos = Vector2(boat_x, SURFACE_Y + 34.0 + sin(_time * 3.0) * 5.0)
	_move_seabed_babe(delta)


func _move_seabed_babe(delta: float) -> void:
	var b_spd: float = float(lvl_cfg.get("babe_speed", 160.0))
	babe_x += babe_dir * b_spd * delta
	if babe_x < PLAY_LEFT + 115.0:
		babe_x = PLAY_LEFT + 115.0
		babe_dir = 1.0
	elif babe_x > PLAY_RIGHT - 115.0:
		babe_x = PLAY_RIGHT - 115.0
		babe_dir = -1.0


func _process_diving(delta: float) -> void:
	# 1. Horizontal steering (Keyboard OR seamless Mouse follow!)
	var dir: float = 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir -= 1.0; _using_mouse = false
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir += 1.0; _using_mouse = false

	is_tucking = Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)

	var max_lat: float = 690.0 if not is_tucking else 590.0
	if _using_mouse:
		var dx: float = _mouse_target_x - net_pos.x
		net_vx = clampf(dx * 11.0, -max_lat, max_lat)
	else:
		var wish_vx: float = dir * max_lat
		net_vx = lerpf(net_vx, wish_vx, minf(1.0, delta * 15.0))

	# 2. Gravity Acceleration + Natural Drag + Bubble Jet Streams
	var in_jet: bool = false
	for jt in _jets:
		var jx: float = float(jt["x"])
		var jy: float = float(jt["y"])
		var jw: float = float(jt["w"]) * 0.5 + 16.0
		var jh: float = float(jt["h"])
		if absf(net_pos.x - jx) <= jw and net_pos.y >= jy and net_pos.y <= jy + jh:
			in_jet = true
			break

	var grav: float = 345.0 if is_tucking else 175.0
	var soft_cap: float = 840.0 if is_tucking else 670.0
	if in_jet:
		grav += 460.0
		soft_cap = 1150.0
		score += int(round(220.0 * delta))
		if _jet_sound_cd <= 0.0:
			_jet_sound_cd = 0.36
			AudioEngine.play("jet_whoosh", randf_range(0.96, 1.15), 0.72)
			_spawn_popup(net_pos + Vector2(0.0, -34.0), "JET STREAM!!", Color(0.45, 0.96, 1.0))

	if net_vy < soft_cap:
		net_vy = minf(soft_cap, net_vy + grav * delta)
	else:
		# High overdrive velocity decays gently so chained rings stay blazing fast!
		net_vy = maxf(soft_cap, net_vy - 68.0 * delta)
	net_vy = clampf(net_vy, 175.0, 1260.0)
	peak_speed = maxf(peak_speed, net_vy)

	# Move net & keep inside reef canyon
	net_pos.x = clampf(net_pos.x + net_vx * delta, PLAY_LEFT + 40.0, PLAY_RIGHT - 40.0)
	net_pos.y += net_vy * delta
	score += int(round(net_vy * delta * 0.14))

	# Smooth afterimage speed trail when diving fast
	if net_vy > 440.0 or is_tucking:
		_trail.append({"pos": net_pos, "age": 0.0, "life": 0.24, "tuck": is_tucking})

	# Camera tracks net with gentle velocity look-ahead and locks gracefully onto the seabed floor
	var look_ahead: float = clampf((net_vy - 250.0) * 0.12, 0.0, 75.0)
	var target_cam: float = net_pos.y - (210.0 - look_ahead)
	var max_cam: float = maxf(0.0, seabed_y - VIEW_H + 55.0)
	cam_y = lerpf(cam_y, clampf(target_cam, 0.0, max_cam), minf(1.0, delta * 12.0))

	# 3. Update Boost Rings, Pearls, Hearts & Hazards
	var net_r: float = 22.0 if is_tucking else 28.0

	for rg in _rings:
		if bool(rg["hit"]):
			continue
		var rx: float = float(rg["x"])
		var ry: float = float(rg["y"])
		if absf(net_pos.x - rx) <= float(rg["r_x"]) + 18.0 and absf(net_pos.y - ry) <= float(rg["r_y"]) + 24.0:
			rg["hit"] = true
			rings_hit += 1
			speed_combo += 1
			var boost_amt: float = 155.0 + minf(90.0, float(speed_combo) * 14.0)
			net_vy = minf(1260.0, net_vy + boost_amt)
			peak_speed = maxf(peak_speed, net_vy)
			_invuln_t = maxf(_invuln_t, 0.34)
			score += 250 + speed_combo * 75
			AudioEngine.play("boost_ring", 0.94 + minf(0.55, float(speed_combo) * 0.07), 0.95)
			_flash_col = Color(0.45, 0.96, 1.0)
			_flash_alpha = 0.22
			_spawn_burst(Vector2(rx, ry), 18, Color(1.0, 0.88, 0.36), 230.0)
			_spawn_popup(Vector2(rx, ry - 20.0), "SPEED SURGE! +%d (x%d)" % [int(boost_amt), speed_combo], Color(1.0, 0.90, 0.36))

	for pr in _pearls:
		if bool(pr["taken"]):
			continue
		var p_pos := Vector2(float(pr["x"]), float(pr["y"]))
		if net_pos.distance_to(p_pos) <= net_r + float(pr["r"]) + 10.0:
			pr["taken"] = true
			pearls_collected += 1
			net_vy = minf(1260.0, net_vy + 24.0)
			score += 100
			AudioEngine.play("pearl", randf_range(0.95, 1.18), 0.78)
			_spawn_burst(p_pos, 9, Color(1.0, 0.82, 0.94), 130.0)
			_spawn_popup(p_pos, "+100 PEARL", Color(1.0, 0.84, 0.95))

	for ht in _hearts:
		if bool(ht["taken"]):
			continue
		var h_pos := Vector2(float(ht["x"]), float(ht["y"]))
		if net_pos.distance_to(h_pos) <= net_r + float(ht["r"]) + 8.0:
			ht["taken"] = true
			net_hp = mini(max_hp, net_hp + 1)
			score += 150
			AudioEngine.play("heal", 1.05, 0.92)
			_spawn_burst(h_pos, 14, Color(1.0, 0.44, 0.68), 160.0)
			_spawn_popup(h_pos, "+1 NET HEART!", Color(1.0, 0.48, 0.72))

	# Hazards movement, collision & near-miss GRAZE!
	for hz in _hazards:
		var hy: float = float(hz["y"])
		# Only simulate hazards near the camera
		if absf(hy - net_pos.y) > 950.0:
			continue
		var k: String = String(hz["kind"])
		var hx: float = float(hz["x"])
		var ph: float = float(hz["ph"])

		if k == "puffer":
			hx += float(hz["vx"]) * delta
			if hx < PLAY_LEFT + 55.0:
				hx = PLAY_LEFT + 55.0; hz["vx"] = absf(float(hz["vx"]))
			elif hx > PLAY_RIGHT - 55.0:
				hx = PLAY_RIGHT - 55.0; hz["vx"] = -absf(float(hz["vx"]))
			hz["x"] = hx
			hz["y"] = float(hz["base_y"]) + sin(_time * 3.0 + ph) * 14.0
		elif k == "jelly":
			hx += float(hz["vx"]) * delta
			if hx < PLAY_LEFT + 60.0 or hx > PLAY_RIGHT - 60.0:
				hz["vx"] = -float(hz["vx"])
			hz["x"] = clampf(hx, PLAY_LEFT + 60.0, PLAY_RIGHT - 60.0)
			hz["y"] = float(hz["base_y"]) + sin(_time * 2.4 + ph) * 26.0
		elif k == "shark":
			if not bool(hz.get("active", false)):
				if hy - net_pos.y < 640.0 and hy > net_pos.y - 120.0:
					hz["active"] = true
					if not bool(hz["warned"]):
						hz["warned"] = true
						AudioEngine.play("warn", 1.05, 0.72)
			else:
				hx += float(hz["vx"]) * delta
				hz["x"] = hx

		if bool(hz["hit"]):
			continue

		var h_pos := Vector2(float(hz["x"]), float(hz["y"]))
		var hr: float = float(hz["r"])
		if k == "puffer":
			hr *= 0.88 + 0.18 * (0.5 + 0.5 * sin(_time * 4.2 + ph))
		var dist: float = net_pos.distance_to(h_pos)

		if dist < net_r + hr - 4.0:
			if _invuln_t <= 0.0:
				hz["hit"] = true
				hits_taken += 1
				net_hp -= 1
				speed_combo = 0
				net_vy = maxf(210.0, net_vy * 0.56)
				net_vx = (320.0 if net_pos.x >= h_pos.x else -320.0)
				_invuln_t = 0.85
				_shake = 16.0
				_flash_col = Color(1.0, 0.24, 0.34)
				_flash_alpha = 0.42
				AudioEngine.play("hit", randf_range(0.92, 1.08), 0.98)
				_spawn_burst(h_pos, 20, Color(1.0, 0.46, 0.32), 210.0)
				_spawn_popup(net_pos + Vector2(0.0, -28.0), "OUCH! SPEED LOST!", Color(1.0, 0.38, 0.38))
				if net_hp <= 0:
					mode = Mode.ENDED
					AudioEngine.play("miss_fail", 1.0, 0.92)
					dive_failed.emit("Your Gravity Net tore in the ocean hazards! Weave past spikes & jellies to reach %s!" % String(babe_cfg["name"]), _build_stats("F", false))
					_emit_hud()
					return
		elif not bool(hz["grazed"]) and dist < net_r + hr + 36.0 and net_pos.y > h_pos.y + 8.0:
			hz["grazed"] = true
			grazes_count += 1
			net_vy = minf(1260.0, net_vy + 52.0)
			peak_speed = maxf(peak_speed, net_vy)
			score += 120
			AudioEngine.play("graze", randf_range(1.0, 1.2), 0.72)
			_spawn_burst(net_pos, 8, Color(1.0, 0.94, 0.54), 140.0)
			_spawn_popup(net_pos + Vector2(0.0, -24.0), "GRAZE! +52 SPD", Color(1.0, 0.92, 0.46))

	# 4. Seabed Sea Babe Finale Check!
	_move_seabed_babe(delta)
	var babe_y: float = seabed_y - 122.0
	if net_pos.y >= babe_y - 12.0:
		var catch_rad: float = float(lvl_cfg["babe_radius"]) + (32.0 if is_tucking else 44.0)
		var dx_babe: float = absf(net_pos.x - babe_x)
		var req_spd: float = float(lvl_cfg["target_speed"])
		var s_spd: float = float(lvl_cfg["s_rank_speed"])

		if dx_babe <= catch_rad:
			if net_vy >= req_spd * 0.72:
				# GOLDEN SEA BABE CATCH!!
				var rank: String = "C"
				if net_vy >= s_spd and hits_taken <= 1:
					rank = "S"
				elif net_vy >= req_spd * 1.15:
					rank = "A"
				elif net_vy >= req_spd:
					rank = "B"
				score += int(round(net_vy * 2.5)) + (500 if rank == "S" else (300 if rank == "A" else 150))
				net_pos = Vector2(babe_x, babe_y)
				mode = Mode.CATCH_ANIM
				_catch_anim_t = 0.0
				_pending_result = _build_stats(rank, true)
				_shake = 14.0
				_flash_col = Color(1.0, 0.92, 0.50)
				_flash_alpha = 0.58
				AudioEngine.play("catch_fanfare", 1.0, 1.0)
				_spawn_burst(Vector2(babe_x, babe_y), 46, Color(1.0, 0.88, 0.36), 340.0)
				_spawn_burst(Vector2(babe_x, babe_y), 32, Color(1.0, 0.54, 0.78), 260.0)
				callout_triggered.emit("★ CAUGHT %s!! (%s-RANK · %d KTS) ★" % [String(babe_cfg["name"]).to_upper(), rank, int(net_vy)], Color(1.0, 0.90, 0.36))
			else:
				mode = Mode.ENDED
				AudioEngine.play("miss_fail", 1.0, 0.92)
				_spawn_burst(Vector2(babe_x, babe_y), 20, Color(0.65, 0.92, 1.0), 190.0)
				dive_failed.emit("%s slipped out of your net! You hit %d kts — dive through Boost Rings & hold [Space/Click] to reach %d+ kts!" % [String(babe_cfg["name"]), int(net_vy), int(req_spd)], _build_stats("F", false))
		elif net_pos.y >= seabed_y - 42.0:
			mode = Mode.ENDED
			AudioEngine.play("deep_splash", 0.92, 0.92)
			AudioEngine.play("miss_fail", 1.0, 0.88)
			_spawn_burst(net_pos, 26, Color(0.86, 0.76, 0.58), 200.0)
			dive_failed.emit("Missed %s on the ocean floor! Steer into her golden spotlight ring at the bottom!" % String(babe_cfg["name"]), _build_stats("F", false))

	_emit_hud()


func _process_catch_anim(delta: float) -> void:
	_catch_anim_t += delta
	if randf() < 0.45:
		_spawn_burst(Vector2(babe_x, seabed_y - 122.0) + Vector2(randf_range(-48.0, 48.0), randf_range(-48.0, 48.0)), 3, Color(1.0, 0.92, 0.45), 110.0)
	if _catch_anim_t >= 1.15:
		mode = Mode.ENDED
		dive_succeeded.emit(_pending_result)


func _build_stats(rank: String, caught: bool) -> Dictionary:
	return {
		"level_idx": current_level_idx,
		"caught": caught,
		"rank": rank,
		"impact_speed": net_vy,
		"peak_speed": peak_speed,
		"score": score,
		"pearls": pearls_collected,
		"rings": rings_hit,
		"grazes": grazes_count,
		"hits_taken": hits_taken,
		"babe_id": String(lvl_cfg.get("babe_gallery_id", "babe_01")),
	}


func _emit_hud() -> void:
	var depth_now: float = clampf((net_pos.y - SURFACE_Y) / PX_PER_METER, 0.0, float(lvl_cfg.get("depth_m", 650.0)))
	hud_updated.emit({
		"mode": mode,
		"level_name": String(lvl_cfg.get("name", "")),
		"level_sub": String(lvl_cfg.get("subtitle", "")),
		"babe_name": String(babe_cfg.get("name", "")),
		"depth_m": depth_now,
		"max_depth_m": float(lvl_cfg.get("depth_m", 650.0)),
		"speed": net_vy,
		"target_speed": float(lvl_cfg.get("target_speed", 450.0)),
		"s_rank_speed": float(lvl_cfg.get("s_rank_speed", 650.0)),
		"hp": net_hp,
		"max_hp": max_hp,
		"combo": speed_combo,
		"pearls": pearls_collected,
		"score": score,
		"is_tucking": is_tucking,
	})


func _update_ambient(delta: float) -> void:
	for b in _bubbles:
		b["y"] = float(b["y"]) - (float(b["spd"]) + net_vy * 0.28) * delta
		if float(b["y"]) < -16.0:
			b["y"] = VIEW_H + 16.0
			b["x"] = randf_range(40.0, VIEW_W - 40.0)
	for f in _bg_fish:
		f["x"] = float(f["x"]) + float(f["spd"]) * delta
		if float(f["x"]) < -40.0:
			f["x"] = VIEW_W + 40.0
		elif float(f["x"]) > VIEW_W + 40.0:
			f["x"] = -40.0


func _update_particles_and_popups(delta: float) -> void:
	var pi: int = _particles.size() - 1
	while pi >= 0:
		var p: Dictionary = _particles[pi]
		p["age"] = float(p["age"]) + delta
		if float(p["age"]) >= float(p["life"]):
			_particles.remove_at(pi)
		else:
			p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
			p["vel"] = (p["vel"] as Vector2) * maxf(0.0, 1.0 - 2.6 * delta)
		pi -= 1

	var ti: int = _trail.size() - 1
	while ti >= 0:
		var tr: Dictionary = _trail[ti]
		tr["age"] = float(tr["age"]) + delta
		if float(tr["age"]) >= float(tr["life"]):
			_trail.remove_at(ti)
		ti -= 1

	var qi: int = _popups.size() - 1
	while qi >= 0:
		var po: Dictionary = _popups[qi]
		po["age"] = float(po["age"]) + delta
		po["pos"] = (po["pos"] as Vector2) + Vector2(0.0, -58.0 * delta)
		if float(po["age"]) >= float(po["life"]):
			_popups.remove_at(qi)
		qi -= 1


func _spawn_burst(pos: Vector2, count: int, col: Color, speed: float) -> void:
	for _i in range(count):
		var ang: float = randf_range(0.0, TAU)
		var spd: float = randf_range(speed * 0.35, speed)
		_particles.append({
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"r": randf_range(3.0, 8.5),
			"col": col,
			"age": 0.0,
			"life": randf_range(0.32, 0.78),
		})


func _spawn_popup(pos: Vector2, text: String, col: Color) -> void:
	_popups.append({
		"pos": pos,
		"text": text,
		"col": col,
		"age": 0.0,
		"life": 0.95,
	})


func _update_babe_sprite_transform() -> void:
	if _babe_sprite == null or not _babe_sprite.visible:
		return
	var shake_off := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
	var babe_screen_y: float = (seabed_y - 122.0) - cam_y + sin(_time * 3.4) * 10.0
	_babe_sprite.position = Vector2(babe_x, babe_screen_y) + shake_off
	_babe_shader_mat.set_shader_parameter("pulse", _time)


# =============================================================================
# VIBRANT ANIME OCEAN RENDERING (_draw)
# =============================================================================
func _draw() -> void:
	var shake_off := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
	var depth_frac: float = clampf(cam_y / maxf(1.0, seabed_y - VIEW_H), 0.0, 1.0)
	var top_c: Color = lvl_cfg.get("top_col", Color(0.08, 0.54, 0.78))
	var mid_c: Color = lvl_cfg.get("mid_col", Color(0.04, 0.34, 0.58))
	var bot_c: Color = lvl_cfg.get("bot_col", Color(0.03, 0.22, 0.44))
	var acc_c: Color = lvl_cfg.get("accent_col", Color(1.0, 0.72, 0.36))

	# 1. Dynamic Depth-Shifted Ocean Gradient Backdrop
	var bg_upper: Color = top_c.lerp(mid_c, depth_frac)
	var bg_lower: Color = mid_c.lerp(bot_c, depth_frac)
	for band in range(18):
		var u: float = float(band) / 18.0
		var y0: float = u * VIEW_H
		draw_rect(Rect2(0.0, y0, VIEW_W, VIEW_H / 18.0 + 2.0), bg_upper.lerp(bg_lower, u))

	# 2. Sunlit Sky + Sparkling Surface Waves (visible near top of dive)
	var surf_sy: float = SURFACE_Y - cam_y + shake_off.y
	if surf_sy > -60.0:
		# Vibrant isekai azure-to-peach anime sky above water
		draw_rect(Rect2(0.0, 0.0, VIEW_W, maxf(0.0, surf_sy)), Color(0.32, 0.74, 0.98))
		draw_rect(Rect2(0.0, maxf(0.0, surf_sy - 95.0), VIEW_W, minf(95.0, maxf(0.0, surf_sy))), Color(0.76, 0.94, 1.0, 0.65))
		# Soft fluffy anime clouds
		for cx_c in [220.0, 560.0, 960.0]:
			var cxm: float = fmod(cx_c + _time * 12.0, VIEW_W + 180.0) - 90.0
			draw_circle(Vector2(cxm, surf_sy - 115.0), 34.0, Color(1.0, 1.0, 1.0, 0.78))
			draw_circle(Vector2(cxm + 28.0, surf_sy - 122.0), 40.0, Color(1.0, 1.0, 1.0, 0.85))
			draw_circle(Vector2(cxm + 58.0, surf_sy - 114.0), 30.0, Color(1.0, 1.0, 1.0, 0.78))

		# Animated translucent wave crests
		var wave_pts := PackedVector2Array()
		wave_pts.append(Vector2(0.0, surf_sy + 40.0))
		for wx in range(0, int(VIEW_W) + 32, 32):
			var wy: float = surf_sy + sin(float(wx) * 0.025 + _time * 3.4) * 8.0
			wave_pts.append(Vector2(float(wx), wy))
		wave_pts.append(Vector2(VIEW_W, surf_sy + 40.0))
		draw_colored_polygon(wave_pts, Color(0.55, 0.94, 1.0, 0.42))

	# 3. Shimmering Underwater Sunbeam God-Rays (fading smoothly with depth)
	var ray_alpha: float = maxf(0.03, 0.16 * (1.0 - depth_frac * 0.75))
	for r_i in range(6):
		var rx: float = 160.0 + float(r_i) * 200.0 + sin(_time * 0.7 + float(r_i)) * 28.0
		var poly := PackedVector2Array([
			Vector2(rx - 32.0, maxf(0.0, surf_sy)),
			Vector2(rx + 36.0, maxf(0.0, surf_sy)),
			Vector2(rx + 125.0, VIEW_H),
			Vector2(rx - 15.0, VIEW_H),
		])
		draw_colored_polygon(poly, Color(0.75, 0.96, 1.0, ray_alpha))

	# 4. Distant Schooling Background Fish & Parallax Bubbles
	for f in _bg_fish:
		var fx: float = float(f["x"])
		var fy: float = float(f["y"])
		var sz: float = float(f["sz"])
		var sgn: float = 1.0 if float(f["spd"]) >= 0.0 else -1.0
		var fc := Color(0.65, 0.90, 1.0, 0.18)
		draw_circle(Vector2(fx, fy), sz * 0.65, fc)
		draw_colored_polygon(PackedVector2Array([
			Vector2(fx - sgn * sz * 0.5, fy),
			Vector2(fx - sgn * sz * 1.4, fy - sz * 0.6),
			Vector2(fx - sgn * sz * 1.4, fy + sz * 0.6),
		]), fc)

	for b in _bubbles:
		var bp := Vector2(float(b["x"]) + sin(_time * 2.4 + float(b["ph"])) * 6.0, float(b["y"]))
		if bp.y > surf_sy:
			draw_arc(bp, float(b["r"]), 0.0, TAU, 12, Color(0.78, 0.97, 1.0, 0.36), 1.6)

	# 5. Scenic Left & Right Underwater Reef Canyon Walls + Swaying Kelp
	var wall_col: Color = bot_c.darkened(0.45)
	var wall_edge: Color = acc_c.lerp(Color(0.35, 0.78, 0.92), 0.65)
	var wall_top: float = maxf(0.0, surf_sy)
	draw_rect(Rect2(0.0, wall_top, PLAY_LEFT - 14.0, VIEW_H - wall_top), wall_col)
	draw_rect(Rect2(PLAY_RIGHT + 14.0, wall_top, VIEW_W - PLAY_RIGHT, VIEW_H - wall_top), wall_col)
	draw_line(Vector2(PLAY_LEFT - 14.0, wall_top), Vector2(PLAY_LEFT - 14.0, VIEW_H), Color(wall_edge.r, wall_edge.g, wall_edge.b, 0.45), 3.0)
	draw_line(Vector2(PLAY_RIGHT + 14.0, wall_top), Vector2(PLAY_RIGHT + 14.0, VIEW_H), Color(wall_edge.r, wall_edge.g, wall_edge.b, 0.45), 3.0)

	# Depth tick markers along the left reef wall every 100m
	var font: Font = ThemeDB.fallback_font
	var first_m: int = maxi(100, (int(cam_y / PX_PER_METER) / 100) * 100)
	for dm in range(first_m, int(lvl_cfg.get("depth_m", 650.0)) + 1, 100):
		var my: float = SURFACE_Y + float(dm) * PX_PER_METER - cam_y + shake_off.y
		if my >= -20.0 and my <= VIEW_H + 20.0:
			draw_line(Vector2(PLAY_LEFT - 32.0, my), Vector2(PLAY_LEFT - 10.0, my), Color(0.85, 0.96, 1.0, 0.55), 2.0)
			if font != null:
				draw_string(font, Vector2(36.0, my + 5.0), "%dm" % dm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.82, 0.94, 1.0, 0.65))

	# 6. Bubble Jet Streams (Downward Speed Current Ribbons)
	for jt in _jets:
		var jy: float = float(jt["y"]) - cam_y + shake_off.y
		var jh: float = float(jt["h"])
		if jy + jh < -60.0 or jy > VIEW_H + 60.0:
			continue
		var jx: float = float(jt["x"]) + shake_off.x
		var jw: float = float(jt["w"])
		draw_rect(Rect2(jx - jw * 0.5, jy, jw, jh), Color(0.32, 0.94, 1.0, 0.20))
		draw_rect(Rect2(jx - jw * 0.25, jy, jw * 0.5, jh), Color(0.66, 0.98, 1.0, 0.22))
		# Animated downward speed chevrons inside jet stream
		var chev_off: float = fmod(_time * 340.0, 64.0)
		var cy: float = jy + chev_off
		while cy < jy + jh - 24.0:
			draw_line(Vector2(jx - 22.0, cy), Vector2(jx, cy + 16.0), Color(0.86, 1.0, 1.0, 0.72), 3.0)
			draw_line(Vector2(jx, cy + 16.0), Vector2(jx + 22.0, cy), Color(0.86, 1.0, 1.0, 0.72), 3.0)
			cy += 64.0

	# 7. Golden Slipstream Boost Rings, Star Pearls & Heart Bubbles
	for rg in _rings:
		if bool(rg["hit"]):
			continue
		var sy: float = float(rg["y"]) - cam_y + shake_off.y
		if sy < -90.0 or sy > VIEW_H + 90.0:
			continue
		var sx: float = float(rg["x"]) + shake_off.x
		var sc: float = 1.0 + 0.06 * sin(_time * 6.0 + float(rg["pulse"]))
		if _tex_ring != null:
			var rsz := Vector2(168.0, 88.0) * sc
			draw_texture_rect(_tex_ring, Rect2(Vector2(sx, sy) - rsz * 0.5, rsz), false)

	for pr in _pearls:
		if bool(pr["taken"]):
			continue
		var sy2: float = float(pr["y"]) - cam_y + shake_off.y
		if sy2 < -60.0 or sy2 > VIEW_H + 60.0:
			continue
		var sx2: float = float(pr["x"]) + shake_off.x
		var bob: float = sin(_time * 4.5 + float(pr["ph"])) * 5.0
		if _tex_pearl != null:
			draw_texture_rect(_tex_pearl, Rect2(Vector2(sx2 - 24.0, sy2 - 24.0 + bob), Vector2(48.0, 48.0)), false)

	for ht in _hearts:
		if bool(ht["taken"]):
			continue
		var sy3: float = float(ht["y"]) - cam_y + shake_off.y
		if sy3 < -60.0 or sy3 > VIEW_H + 60.0:
			continue
		var sx3: float = float(ht["x"]) + shake_off.x
		var bob2: float = sin(_time * 3.8 + float(ht["ph"])) * 6.0
		if _tex_heart != null:
			draw_texture_rect(_tex_heart, Rect2(Vector2(sx3 - 30.0, sy3 - 30.0 + bob2), Vector2(60.0, 60.0)), false)

	# 8. Ocean Hazards (Pufferfish, Electric Jellyfish, Sea Mines, Coral Spires, Sharks!)
	for hz in _hazards:
		if bool(hz["hit"]):
			continue
		var hy: float = float(hz["y"]) - cam_y + shake_off.y
		if hy < -110.0 or hy > VIEW_H + 110.0:
			continue
		var hx: float = float(hz["x"]) + shake_off.x
		var k: String = String(hz["kind"])
		var ph: float = float(hz["ph"])

		if k == "puffer" and _tex_puffer != null:
			var psc: float = 0.88 + 0.18 * (0.5 + 0.5 * sin(_time * 4.2 + ph))
			var sz := Vector2(88.0, 88.0) * psc
			draw_texture_rect(_tex_puffer, Rect2(Vector2(hx, hy) - sz * 0.5, sz), false)
		elif k == "jelly" and _tex_jelly != null:
			draw_circle(Vector2(hx, hy - 8.0), 42.0, Color(0.84, 0.36, 1.0, 0.16 + 0.08 * sin(_time * 6.0 + ph)))
			draw_texture_rect(_tex_jelly, Rect2(Vector2(hx - 44.0, hy - 52.0), Vector2(88.0, 104.0)), false)
		elif k == "mine" and _tex_mine != null:
			# Chain anchoring mine downward
			draw_line(Vector2(hx, hy + 36.0), Vector2(hx, hy + 180.0), Color(0.24, 0.28, 0.36, 0.45), 4.0)
			draw_texture_rect(_tex_mine, Rect2(Vector2(hx - 46.0, hy - 46.0), Vector2(92.0, 92.0)), false)
		elif k == "coral" and _tex_coral != null:
			draw_texture_rect(_tex_coral, Rect2(Vector2(hx - 60.0, hy - 45.0), Vector2(120.0, 90.0)), false)
		elif k == "shark" and _tex_shark != null:
			var facing_right: bool = float(hz["vx"]) >= 0.0
			# Show flashing warning badge at canyon edge right before shark dashes in!
			if hx < PLAY_LEFT or hx > PLAY_RIGHT:
				var wx_edge: float = PLAY_LEFT + 34.0 if hx < PLAY_LEFT else PLAY_RIGHT - 34.0
				var blink: float = 0.5 + 0.5 * sin(_time * 24.0)
				draw_circle(Vector2(wx_edge, hy), 20.0, Color(1.0, 0.22, 0.26, 0.55 + 0.35 * blink))
				if font != null:
					draw_string(font, Vector2(wx_edge - 6.0, hy + 7.0), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
			else:
				var rect_s := Rect2(Vector2(hx - 68.0, hy - 34.0), Vector2(136.0, 68.0))
				if not facing_right:
					draw_set_transform(Vector2(hx, hy), 0.0, Vector2(-1.0, 1.0))
					draw_texture_rect(_tex_shark, Rect2(Vector2(-68.0, -34.0), Vector2(136.0, 68.0)), false)
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				else:
					draw_texture_rect(_tex_shark, rect_s, false)

	# 9. Golden Seabed Floor & Sea Babe Target Aura Spotlight!
	var bed_sy: float = seabed_y - cam_y + shake_off.y
	if bed_sy < VIEW_H + 260.0:
		# Glowing sandy ocean floor & decorative shells
		draw_rect(Rect2(0.0, bed_sy - 48.0, VIEW_W, 240.0), Color(0.86, 0.74, 0.52))
		draw_rect(Rect2(0.0, bed_sy - 56.0, VIEW_W, 18.0), acc_c.lerp(Color(1.0, 0.90, 0.62), 0.55))

		# Dramatic vertical spotlight column rising from the Sea Babe so you can line up early!
		var bsx: float = babe_x + shake_off.x
		var bsy: float = (seabed_y - 122.0) - cam_y + shake_off.y + sin(_time * 3.4) * 10.0
		var speed_ok: bool = (net_vy >= float(lvl_cfg.get("target_speed", 450.0)))
		var beam_c: Color = Color(1.0, 0.88, 0.36, 0.22) if speed_ok else Color(acc_c.r, acc_c.g, acc_c.b, 0.16)
		draw_colored_polygon(PackedVector2Array([
			Vector2(bsx - 42.0, bsy - 520.0),
			Vector2(bsx + 42.0, bsy - 520.0),
			Vector2(bsx + 92.0, bed_sy - 40.0),
			Vector2(bsx - 92.0, bed_sy - 40.0),
		]), beam_c)

		# Animated shimmering mermaid tail fins & glowing catch target halo behind _babe_sprite!
		var fin_wag: float = sin(_time * 7.5) * 14.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(bsx - 56.0, bsy),
			Vector2(bsx - 98.0, bsy - 28.0 + fin_wag),
			Vector2(bsx - 84.0, bsy + 14.0),
			Vector2(bsx - 96.0, bsy + 36.0 - fin_wag),
		]), Color(acc_c.r, acc_c.g, acc_c.b, 0.84))
		draw_colored_polygon(PackedVector2Array([
			Vector2(bsx + 56.0, bsy),
			Vector2(bsx + 98.0, bsy - 28.0 - fin_wag),
			Vector2(bsx + 84.0, bsy + 14.0),
			Vector2(bsx + 96.0, bsy + 36.0 + fin_wag),
		]), Color(acc_c.r, acc_c.g, acc_c.b, 0.84))

		var ring_r: float = float(lvl_cfg.get("babe_radius", 62.0)) + 16.0 + sin(_time * 7.0) * 5.0
		var ring_c: Color = Color(1.0, 0.92, 0.34, 0.95) if speed_ok else Color(0.55, 0.96, 1.0, 0.82)
		draw_arc(Vector2(bsx, bsy), ring_r, 0.0, TAU, 36, ring_c, 4.5)
		if font != null:
			var tag: String = "★ CATCH %s! ★" % String(babe_cfg.get("name", "")).to_upper() if speed_ok else "BUILD SPEED (%d kts)!" % int(lvl_cfg.get("target_speed", 450.0))
			draw_string(font, Vector2(bsx - 92.0, bsy - ring_r - 12.0), tag, HORIZONTAL_ALIGNMENT_CENTER, 184.0, 15, ring_c)

	# 10. Isekai Fisher Boat at the surface + Magic Fishing Line connecting down to the Net!
	var n_screen := Vector2(net_pos.x, net_pos.y - cam_y) + shake_off
	var rod_tip := Vector2(boat_x + 68.0, SURFACE_Y - 56.0 - cam_y) + shake_off
	if mode != Mode.IDLE_PREVIEW:
		draw_line(Vector2(rod_tip.x, maxf(-40.0, rod_tip.y)), n_screen + Vector2(0.0, -34.0), Color(0.95, 0.96, 0.82, 0.52), 2.2)

	if surf_sy > -140.0 and _tex_boat != null:
		var boat_bob: float = sin(_time * 3.1) * 5.0
		draw_texture_rect(_tex_boat, Rect2(Vector2(boat_x - 92.0 + shake_off.x, surf_sy - 96.0 + boat_bob), Vector2(184.0, 118.0)), false)
		if mode == Mode.PRE_DROP:
			# Sparkling vertical drop preview sightline
			for dy in range(55, 390, 28):
				draw_circle(Vector2(boat_x + shake_off.x, surf_sy + float(dy)), 3.2, Color(1.0, 0.92, 0.45, 0.65 - float(dy) * 0.0014))

	# 11. Speed Afterimage Trail & Enchanted Gravity Net
	for tr in _trail:
		var tu: float = 1.0 - float(tr["age"]) / float(tr["life"])
		var tp := Vector2((tr["pos"] as Vector2).x, (tr["pos"] as Vector2).y - cam_y) + shake_off
		var t_tex: Texture2D = _tex_net_tuck if bool(tr["tuck"]) else _tex_net_open
		if t_tex != null:
			var tsz := Vector2(88.0, 104.0) if bool(tr["tuck"]) else Vector2(102.0, 102.0)
			draw_texture_rect(t_tex, Rect2(tp - tsz * 0.5, tsz), false, Color(0.45, 0.96, 1.0, tu * 0.38))

	var blink_hide: bool = (_invuln_t > 0.0 and int(_time * 24.0) % 2 == 0)
	if not blink_hide:
		var cur_tex: Texture2D = _tex_net_tuck if (is_tucking and mode == Mode.DIVING) else _tex_net_open
		if cur_tex != null:
			var nsz := Vector2(92.0, 108.0) if (is_tucking and mode == Mode.DIVING) else Vector2(108.0, 108.0)
			var tilt: float = clampf(net_vx * 0.00055, -0.35, 0.35)
			draw_set_transform(n_screen, tilt, Vector2.ONE)
			draw_texture_rect(cur_tex, Rect2(-nsz * 0.5, nsz), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			# Supersonic aura ring around net when above Stage Target Speed!
			if mode == Mode.DIVING and net_vy >= float(lvl_cfg.get("target_speed", 450.0)):
				var aura_col := Color(1.0, 0.88, 0.34, 0.72) if net_vy >= float(lvl_cfg.get("s_rank_speed", 650.0)) else Color(0.45, 0.98, 1.0, 0.62)
				draw_arc(n_screen, 48.0 + sin(_time * 16.0) * 4.0, 0.0, TAU, 24, aura_col, 3.0)

	# 12. Burst Particles & Floating Score/Graze Popups
	for p in _particles:
		var pu: float = 1.0 - float(p["age"]) / float(p["life"])
		var pp := Vector2((p["pos"] as Vector2).x, (p["pos"] as Vector2).y - cam_y) + shake_off
		var pc: Color = p["col"]
		draw_circle(pp, float(p["r"]) * pu, Color(pc.r, pc.g, pc.b, pu))

	if font != null:
		for po in _popups:
			var qu: float = 1.0 - float(po["age"]) / float(po["life"])
			var qp := Vector2((po["pos"] as Vector2).x, (po["pos"] as Vector2).y - cam_y) + shake_off
			var qc: Color = po["col"]
			draw_string(font, qp + Vector2(-78.0, 2.0), String(po["text"]), HORIZONTAL_ALIGNMENT_CENTER, 156.0, 16, Color(0.02, 0.04, 0.08, qu * 0.85))
			draw_string(font, qp + Vector2(-80.0, 0.0), String(po["text"]), HORIZONTAL_ALIGNMENT_CENTER, 160.0, 16, Color(qc.r, qc.g, qc.b, qu))

	# 13. Anime Radial Speed Lines when diving fast!
	if mode == Mode.DIVING and net_vy > 470.0:
		var intensity: float = clampf((net_vy - 470.0) / 480.0, 0.0, 1.0)
		var l_col := Color(1.0, 0.94, 0.56, intensity * 0.42) if net_vy >= float(lvl_cfg.get("s_rank_speed", 650.0)) else Color(0.75, 0.97, 1.0, intensity * 0.36)
		for si in range(22):
			var lane_off: float = fmod(float(si) * 43.7 + 12.0, 132.0)
			var side_x: float = lane_off if si % 2 == 0 else (VIEW_W - lane_off)
			var ly: float = fmod(float(si) * 97.0 + _time * (950.0 + net_vy), VIEW_H + 140.0) - 70.0
			draw_line(Vector2(side_x, ly), Vector2(side_x, ly + 85.0 + intensity * 65.0), l_col, 2.2)

	# 14. Screen Flash overlay
	if _flash_alpha > 0.005:
		draw_rect(Rect2(0.0, 0.0, VIEW_W, VIEW_H), Color(_flash_col.r, _flash_col.g, _flash_col.b, _flash_alpha))
