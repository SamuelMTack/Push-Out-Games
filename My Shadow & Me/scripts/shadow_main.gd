extends Control
## Master Scene Controller for My Shadow & Me: Grow Your Own Shadow.
## Connects ShadowState, ShadowStage (aging silhouette & shadow puppets + mini-games),
## ShadowHud, SfxPlayer, and MusicManager with full offline persistence.

var state: ShadowState
var stage: ShadowStage
var hud: ShadowHud
var _save_accum: float = 0.0
var _ui_accum: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	state = ShadowState.new()
	var offline: Dictionary = state.load_game()

	stage = ShadowStage.new()
	stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.state = state
	add_child(stage)

	hud = ShadowHud.new()
	hud.state = state
	add_child(hud)

	MusicManager.set_napping(state.is_napping)
	_connect_signals()
	hud.refresh_hud(0.0)

	if not offline.is_empty():
		var mins: int = maxi(1, int(round(float(offline["elapsed_min"]))))
		var aged: float = float(offline["aged"])
		var motes: int = int(offline["motes"])
		if aged >= 0.5:
			stage.show_shadow_bubble("Welcome back! We grew %.1f years older while you were away — I saved you ✦ %d Motes!" % [aged, motes], 6.0)
		else:
			stage.show_shadow_bubble("Welcome back! After %d minutes apart, I saved you ✦ %d Motes!" % [mins, motes], 5.0)
	else:
		stage.show_shadow_bubble("Hi! I'm %s, your shadow! Click me to pet, or Feed, Train, Talk & Play below!" % state.shadow_name, 6.2)


func _connect_signals() -> void:
	state.stage_changed.connect(func(st: Dictionary) -> void:
		SfxPlayer.play("age_milestone", 1.0, 0.85)
		stage.trigger_happy_bounce()
		stage.show_shadow_bubble("We entered %s together! %s" % [String(st["title"]), String(st["milestone"])], 6.2)
		hud.show_toast("✦ New Life Chapter: %s (Age %d)" % [String(st["title"]), int(floor(state.age_years))], 5.0)
		state.save_game()
	)
	state.trick_unlocked.connect(func(tr: Dictionary) -> void:
		SfxPlayer.play("train_complete", 1.0, 0.85)
		stage.trigger_happy_bounce()
		stage.show_shadow_bubble("Look!! I learned %s!" % String(tr["name"]), 5.0)
		hud.show_toast("✨ Learned New Shadow Form: %s!" % String(tr["name"]), 4.6)
	)

	stage.shadow_petted.connect(func(_pos: Vector2) -> void:
		state.pet_shadow()
	)
	stage.activity_status_changed.connect(func(txt: String) -> void:
		hud.set_activity_status(txt)
	)
	stage.training_finished.connect(func(hits: int) -> void:
		var tr_res: Dictionary = state.apply_training_result(hits)
		SfxPlayer.play("train_complete", 1.0, 0.72)
		if (tr_res["unlocked"] as Dictionary).is_empty():
			stage.show_shadow_bubble("Good practice! +%d XP & ✦ +%d Motes!" % [int(tr_res["xp"]), int(tr_res["motes"])], 4.2)
		state.save_game()
	)
	stage.firefly_game_finished.connect(func(score: int) -> void:
		var ff_res: Dictionary = state.apply_play_reward(score, "Firefly Tag")
		SfxPlayer.play("train_complete", 1.08, 0.70)
		stage.show_shadow_bubble("That was so fun! Caught %d fireflies! (+✦ %d Motes, +%d Joy)" % [score, int(ff_res["motes"]), int(ff_res["joy"])], 4.8)
		state.save_game()
	)
	stage.mirror_game_finished.connect(func(score: int) -> void:
		var mr_res: Dictionary = state.apply_play_reward(score, "Mirror Dance")
		SfxPlayer.play("train_complete", 1.04, 0.70)
		stage.show_shadow_bubble("We're totally in sync! (+✦ %d Motes, ♥ +%d Bond)" % [int(mr_res["motes"]), int(mr_res["bond"])], 4.8)
		state.save_game()
	)

	hud.feed_requested.connect(func(tid: String) -> void:
		if state.is_napping:
			state.is_napping = false
			MusicManager.set_napping(false)
		var fd_res: Dictionary = state.feed(tid)
		if bool(fd_res["ok"]):
			stage.toss_treat(fd_res["treat"])
			state.save_game()
		else:
			hud.show_toast(String(fd_res["msg"]))
	)
	hud.train_start_requested.connect(func() -> void:
		stage.start_training()
	)
	hud.form_selected.connect(func(fid: String) -> void:
		state.active_form = fid
		stage.trigger_happy_bounce()
		SfxPlayer.play("train_hit", 1.05, 0.72)
		stage.show_shadow_bubble("Ta-da! How do I look?", 3.2)
		state.save_game()
	)
	hud.talk_choice_made.connect(func(ch: Dictionary) -> void:
		state.apply_talk_choice(ch)
		stage.trigger_happy_bounce()
		SfxPlayer.play("talk_voice", randf_range(0.94, 1.08), 0.75)
		stage.show_shadow_bubble(String(ch["reply"]), 5.2)
		state.save_game()
	)
	hud.play_firefly_requested.connect(func() -> void:
		stage.start_firefly_game()
	)
	hud.play_mirror_requested.connect(func() -> void:
		stage.start_mirror_game()
	)
	hud.nap_toggled.connect(func() -> void:
		if stage.mode != ShadowStage.Mode.NORMAL:
			return
		state.is_napping = not state.is_napping
		MusicManager.set_napping(state.is_napping)
		SfxPlayer.play("lamp_click", 0.92 if state.is_napping else 1.12, 0.75)
		if state.is_napping:
			stage.show_shadow_bubble("Mmm... let's curl up in the twilight together for a little while...", 4.5)
		else:
			stage.trigger_happy_bounce()
			stage.show_shadow_bubble("Good morning! Look how bright the floorboards are!", 3.8)
		state.save_game()
	)
	hud.pace_cycled.connect(func() -> void:
		state.time_pace = (state.time_pace + 1) % 4
		state.save_game()
	)
	hud.sun_angle_changed.connect(func(v: float) -> void:
		state.sun_angle = clampf(v, -1.0, 1.0)
	)
	hud.rename_requested.connect(func(nn: String) -> void:
		state.shadow_name = nn
		stage.trigger_happy_bounce()
		stage.show_shadow_bubble("I love the name %s!" % nn, 3.8)
		state.save_game()
	)
	hud.next_generation_requested.connect(func() -> void:
		state.start_next_generation()
		SfxPlayer.play("age_milestone", 1.05, 0.85)
		stage.trigger_happy_bounce()
		stage.show_shadow_bubble("A brand new sunny morning begins — and I still remember all our old tricks!", 5.6)
	)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var ke: InputEventKey = event as InputEventKey
		if ke.keycode == KEY_SPACE and stage.mode == ShadowStage.Mode.TRAINING:
			stage.handle_training_tap()
			get_viewport().set_input_as_handled()
		elif stage.mode == ShadowStage.Mode.MIRROR:
			match ke.keycode:
				KEY_UP, KEY_W:
					stage.handle_mirror_pose_input(0)
					get_viewport().set_input_as_handled()
				KEY_LEFT, KEY_A:
					stage.handle_mirror_pose_input(1)
					get_viewport().set_input_as_handled()
				KEY_RIGHT, KEY_D:
					stage.handle_mirror_pose_input(2)
					get_viewport().set_input_as_handled()
				KEY_DOWN, KEY_S:
					stage.handle_mirror_pose_input(3)
					get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_ESCAPE and hud.has_open_panel():
			hud.close_panel()
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if state != null:
			state.save_game()


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.08)
	state.step(dt)

	_ui_accum += dt
	if _ui_accum >= 0.08:
		hud.refresh_hud(_ui_accum)
		_ui_accum = 0.0

	_save_accum += dt
	if _save_accum >= 15.0:
		_save_accum = 0.0
		state.save_game()
