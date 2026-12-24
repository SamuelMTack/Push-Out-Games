extends Node3D
## Main Root Orchestrator for BLACK POWDER BEHEMOTHS.
## Wires the 3D Gothic DungeonWorld, VfxManager, Dual-Wield PlayerController,
## and animated 2D Pixel-Art HudWeapons + Title/Pause/Death/Victory flow.

enum GameState { TITLE, PLAYING, PAUSED, DEAD, VICTORY }

const SPAWN_POS := Vector3(0.0, 0.2, 2.0)
const SPAWN_YAW := 0.0

var state: int = GameState.TITLE
var _run_time: float = 0.0

var vfx: VfxManager
var player: PlayerController
var dungeon: DungeonWorld
var hud: HudWeapons


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	vfx = VfxManager.new()
	vfx.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(vfx)

	player = PlayerController.new()
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.vfx = vfx
	add_child(player)

	dungeon = DungeonWorld.new()
	dungeon.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(dungeon)
	player.dungeon_ref = dungeon

	hud = HudWeapons.new()
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud)
	hud.bind_player(player)

	# Wire PlayerController signals
	player.hud_updated.connect(hud.refresh_hud)
	player.combat_callout.connect(hud.show_callout)
	player.screen_flash.connect(hud.trigger_screen_flash)
	player.weapon_event.connect(hud.trigger_weapon_event)
	player.player_died.connect(_on_player_died)

	# Wire DungeonWorld signals
	dungeon.zone_changed.connect(hud.set_zone_banner)
	dungeon.boss_awakened.connect(_on_boss_awakened)
	dungeon.boss_defeated.connect(_on_boss_defeated)

	# Wire HUD menu signals
	hud.start_requested.connect(_start_new_run)
	hud.resume_requested.connect(_resume_game)
	hud.restart_requested.connect(_start_new_run)
	hud.mute_toggled.connect(_toggle_mute)
	hud.fullscreen_toggled.connect(_toggle_fullscreen)

	# Build the live 3D Gothic dungeon immediately behind the title screen!
	dungeon.build_dungeon(player, vfx)
	player.reset_for_run(SPAWN_POS, SPAWN_YAW)
	player.controls_enabled = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	hud.show_title()


func _process(delta: float) -> void:
	if state == GameState.PLAYING:
		_run_time += delta
	elif state == GameState.TITLE:
		# Atmospheric subtle camera sway down the torchlit Stone Crypt on the title screen
		if player != null and player.head != null:
			player.rotation.y = sin(Time.get_ticks_msec() * 0.00035) * 0.14
			player.head.rotation.x = -0.04 + sin(Time.get_ticks_msec() * 0.0005) * 0.025


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var ke: InputEventKey = event as InputEventKey
		match ke.keycode:
			KEY_ESCAPE:
				if state == GameState.PLAYING:
					_pause_game()
				elif state == GameState.PAUSED:
					_resume_game()
			KEY_M:
				_toggle_mute()
			KEY_F11:
				_toggle_fullscreen()
			KEY_ENTER, KEY_KP_ENTER:
				if state == GameState.TITLE or state == GameState.DEAD or state == GameState.VICTORY:
					_start_new_run()


func _start_new_run() -> void:
	get_tree().paused = false
	state = GameState.PLAYING
	_run_time = 0.0
	vfx.clear_all()
	dungeon.build_dungeon(player, vfx)
	player.reset_for_run(SPAWN_POS, SPAWN_YAW)
	player.controls_enabled = true
	hud.hide_boss_bar()
	hud.show_playing()
	hud.set_zone_banner("WING I · THE DAMP STONE CRYPT")
	hud.show_callout("⚔ LMB SWORD · F PARRY · RMB BLUNDERBUSS · [1-4] SHELLS", Color(1.0, 0.86, 0.42))
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	AudioEngine.play("reload_click", 1.0, 0.85)


func _pause_game() -> void:
	state = GameState.PAUSED
	player.controls_enabled = false
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	hud.show_pause(AudioEngine.muted)


func _resume_game() -> void:
	get_tree().paused = false
	state = GameState.PLAYING
	player.controls_enabled = true
	hud.hide_pause()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _toggle_mute() -> void:
	AudioEngine.set_muted(not AudioEngine.muted)
	hud.update_mute_label(AudioEngine.muted)
	if state == GameState.PLAYING:
		hud.show_callout("AUDIO MUTED" if AudioEngine.muted else "AUDIO ENABLED", Color(0.86, 0.82, 0.70))


func _toggle_fullscreen() -> void:
	var mode: int = DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _on_boss_awakened(boss: EnemyBillboard) -> void:
	if boss != null and is_instance_valid(boss):
		hud.show_boss_bar(boss.hp, boss.max_hp, 1)
		if not boss.boss_hp_changed.is_connected(hud.update_boss_bar):
			boss.boss_hp_changed.connect(hud.update_boss_bar)
	hud.trigger_screen_flash(Color(1.0, 0.48, 0.16), 0.36)
	hud.show_callout("🔔 THE IRON BELFRY BEHEMOTH AWAKENS! PARRY ITS BELL-FLAIL & DROP CHANDELIERS!", Color(1.0, 0.78, 0.32))


func _on_boss_defeated() -> void:
	if state != GameState.PLAYING:
		return
	state = GameState.VICTORY
	player.controls_enabled = false
	hud.hide_boss_bar()
	hud.trigger_screen_flash(Color(1.0, 0.88, 0.38), 0.55)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	hud.show_end_screen(true, _run_time)


func _on_player_died() -> void:
	if state != GameState.PLAYING:
		return
	state = GameState.DEAD
	player.controls_enabled = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	hud.show_end_screen(false, _run_time)
