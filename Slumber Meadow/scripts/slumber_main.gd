extends Control
## Master Scene Controller for Slumber Meadow: A Sleep-Inducing Idle Game.
## Connects SleepState, MeadowCanvas, SleepHud, 5-Channel SoundscapeManager,
## Velocity-Sensitive Stillness Aura, Circadian Warmth Overlay, Bedtime Sleep Timer,
## and Overnight Offline Save/Load.

var state: SleepState
var meadow: MeadowCanvas
var hud: SleepHud

# Fullscreen Circadian Warmth & Sleep-Timer Gradual Fade Overlay (top CanvasLayer 20)
var _filter_layer: CanvasLayer
var _filter_rect: ColorRect
var _filter_mat: ShaderMaterial

# Sleep Timer (gradual 3-minute smooth audio + visual dim fade-out into darkness!)
var _timer_active: bool = false
var _timer_remaining: float = 0.0
var _timer_fade_mult: float = 1.0  # 1.0 = normal, 0.0 = peacefully asleep in silence/darkness

var _save_accum: float = 0.0
var _ui_accum: float = 0.0
var _last_mouse_pos := Vector2.ZERO


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	state = SleepState.new()
	var offline_info: Dictionary = state.load_game()

	# 1. Living Hypnotic Storybook Meadow Canvas (full 4K viewport)
	meadow = MeadowCanvas.new()
	meadow.set_anchors_preset(Control.PRESET_FULL_RECT)
	meadow.state = state
	add_child(meadow)

	# 2. Minimalist Collapsible Bedtime HUD
	hud = SleepHud.new()
	hud.state = state
	add_child(hud)

	# 3. Fullscreen Circadian Warmth & Sleep-Timer Dimming Filter
	_filter_layer = CanvasLayer.new()
	_filter_layer.layer = 20
	add_child(_filter_layer)

	_filter_mat = ShaderMaterial.new()
	_filter_mat.shader = load("res://shaders/warmth_filter.gdshader")
	_filter_rect = ColorRect.new()
	_filter_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_filter_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_filter_rect.material = _filter_mat
	_filter_layer.add_child(_filter_rect)

	_connect_signals()

	if not offline_info.is_empty():
		hud.show_good_morning_summary(
			float(offline_info["elapsed"]),
			float(offline_info["earned"]),
			int(offline_info["sheep_bonus"])
		)
	else:
		hud.show_toast("Rest your hands & breathe with the moon — Stillness gathers more Dream Dew.", 5.5)


func _connect_signals() -> void:
	meadow.sheep_leaped.connect(_on_sheep_leaped)
	meadow.gentle_click_at.connect(_on_gentle_click)
	meadow.breath_cycle_completed.connect(_on_breath_cycle_completed)

	hud.buy_companion_requested.connect(_on_buy_companion)
	hud.buy_comfort_requested.connect(_on_buy_comfort)
	hud.rem_drift_requested.connect(_on_rem_drift)
	hud.sleep_timer_selected.connect(_on_sleep_timer_selected)


func _on_sheep_leaped(world_pos: Vector2) -> void:
	state.sheep_counted += 1
	var reward: float = state.get_sheep_leap_reward()
	state.add_dew(reward)
	meadow.spawn_floater(world_pos + Vector2(0.0, -4.0), "+%s" % SleepData.format_num(reward), Color(0.96, 0.85, 0.58, 0.82), 13)
	# Ultra-soft occasional wool poof (never spammy if many sheep!)
	if state.sheep_counted % maxi(1, mini(3, state.get_companion_count("meadow_sheep") / 2 + 1)) == 0:
		SfxPlayer.play("sheep_hop", 0.08, 0.52)


func _on_gentle_click(world_pos: Vector2, hit_moon: bool) -> void:
	if _timer_active and _timer_remaining <= 0.0:
		# Gently wake screen & audio if user clicks after timer finished
		_timer_active = false
		_timer_fade_mult = 1.0
		hud.show_toast("Welcome back — sleep timer cleared.")
		return

	if hit_moon:
		state.trigger_breath_harmony()
		var moon_rew: float = state.get_gentle_click_reward() * 2.2
		state.add_dew(moon_rew)
		meadow.spawn_floater(world_pos + Vector2(0.0, -18.0), "☾ Deep Breath +%s" % SleepData.format_num(moon_rew), Color(0.98, 0.90, 0.66, 0.92), 15)
		SfxPlayer.play("breath_chime", 0.03, 0.68)
	else:
		state.on_mouse_activity(true)
		var rew: float = state.get_gentle_click_reward()
		state.add_dew(rew)
		meadow.spawn_floater(world_pos + Vector2(0.0, -12.0), "✦ +%s" % SleepData.format_num(rew), Color(0.92, 0.86, 0.72, 0.78), 14)
		SfxPlayer.play("dew_gather", 0.05, 0.45)


func _on_breath_cycle_completed() -> void:
	# Pure hands-free breathing reward: simply watching one 4-7-8 breath cycle grants gentle Breath Harmony!
	state.trigger_breath_harmony()
	var mc: Vector2 = meadow.get_moon_center()
	meadow.spawn_floater(mc + Vector2(0.0, -64.0), "☾ Calm Breath", Color(0.78, 0.92, 0.84, 0.76), 14)
	SfxPlayer.play("music_box_ping", 0.03, 0.36)


func _on_buy_companion(cid: String) -> void:
	if state.buy_companion(cid):
		SfxPlayer.play("upgrade_soft", 0.03, 0.65)
		state.save_game()
		for c in SleepData.COMPANIONS:
			if String(c["id"]) == cid:
				hud.show_toast("Welcomed %s %s to your meadow." % [String(c["icon"]), String(c["name"])])
				break


func _on_buy_comfort(uid: String) -> void:
	if state.buy_comfort(uid):
		SfxPlayer.play("breath_chime", 0.02, 0.65)
		state.save_game()
		for u in SleepData.COMFORTS:
			if String(u["id"]) == uid:
				hud.show_toast("Tucked in: %s." % String(u["name"]))
				break


func _on_rem_drift() -> void:
	var gained: int = state.perform_rem_drift()
	if gained > 0:
		SfxPlayer.play("rem_drift", 0.01, 0.85)
		meadow.spawn_ripple(meadow.get_moon_center(), 460.0, Color(0.98, 0.88, 0.62))
		hud.show_toast("Drifted into %s · +%d Lucid Pearls ☾" % [state.get_rem_stage_title(), gained], 5.0)


func _on_sleep_timer_selected(minutes: int) -> void:
	if minutes <= 0:
		_timer_active = false
		_timer_remaining = 0.0
		_timer_fade_mult = 1.0
		hud.set_timer_readout(0.0)
		hud.show_toast("Sleep timer turned off.")
	else:
		_timer_active = true
		_timer_remaining = float(minutes) * 60.0
		_timer_fade_mult = 1.0
		hud.show_toast("Sleep timer set for %d minutes — sound & sky will gently fade to dark." % minutes, 4.5)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var ke: InputEventKey = event as InputEventKey
		if ke.keycode == KEY_H:
			SfxPlayer.play("ui_soft")
			hud.set_zen_hidden(not hud.is_zen_hidden())
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_ESCAPE and hud.is_zen_hidden():
			hud.set_zen_hidden(false)
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if state != null:
			state.save_game()


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.08)

	# Detect gentle mouse stillness vs active cursor movement
	var mp: Vector2 = get_viewport().get_mouse_position()
	if mp.distance_squared_to(_last_mouse_pos) > 36.0:
		state.on_mouse_activity(false)
		_last_mouse_pos = mp

	state.step(dt)

	# Update Bedtime Sleep Timer & Smooth Final 3-Minute Fade-to-Slumber
	if _timer_active:
		_timer_remaining = maxf(0.0, _timer_remaining - dt)
		hud.set_timer_readout(_timer_remaining)
		if _timer_remaining < 180.0:
			var f_u: float = clampf(_timer_remaining / 180.0, 0.0, 1.0)
			_timer_fade_mult = f_u * f_u * (3.0 - 2.0 * f_u)
		else:
			_timer_fade_mult = 1.0
	else:
		_timer_fade_mult = lerpf(_timer_fade_mult, 1.0, minf(1.0, dt * 2.0))

	SoundscapeManager.set_sleep_timer_fade(_timer_fade_mult)
	SfxPlayer.set_sleep_timer_fade(_timer_fade_mult)

	# Combine manual Screen Dimmer + Sleep Timer gradual fade into darkness
	var timer_dark: float = (1.0 - _timer_fade_mult) * 0.94
	var total_dim: float = maxf(GameSettings.screen_dim, timer_dark)
	_filter_mat.set_shader_parameter("warmth", GameSettings.warmth_filter)
	_filter_mat.set_shader_parameter("dim_amount", total_dim)

	# Refresh HUD gently at ~12 Hz (calm & CPU-light!)
	_ui_accum += dt
	if _ui_accum >= 0.08:
		hud.refresh_state(_ui_accum)
		_ui_accum = 0.0

	# Auto-save every 20 seconds for rock-solid overnight offline progress
	_save_accum += dt
	if _save_accum >= 20.0:
		_save_accum = 0.0
		state.save_game()
