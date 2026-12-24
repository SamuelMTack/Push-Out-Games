extends CanvasLayer

const UI_THEME := preload("res://UI_Theme.tres")
const OPTIONS_SCENE := preload("res://options_menu.tscn")

@onready var health_bar: ProgressBar = %HealthBar
@onready var health_value_label: Label = %HealthValueLabel
@onready var exp_bar: ProgressBar = %ExperienceBar
@onready var level_label: Label = %LevelLabel
@onready var loadout_label: Label = %LoadoutLabel
@onready var coin_label: Label = %CoinLabel
@onready var kill_label: Label = %KillLabel
@onready var time_label: Label = %TimeLabel
@onready var stage_label: Label = %StageLabel
@onready var banner_label: Label = %BannerLabel

@onready var level_up_overlay: ColorRect = %LevelUpOverlay
@onready var level_up_panel: PanelContainer = %LevelUpPanel
@onready var modal_title_label: Label = %TitleLabel
@onready var modal_subtitle_label: Label = %SubtitleLabel
@onready var upgrade_button1: Button = %UpgradeButton1
@onready var upgrade_button2: Button = %UpgradeButton2
@onready var upgrade_button3: Button = %UpgradeButton3
@onready var confirm_button: Button = %ConfirmButton

enum ModalMode { NONE, LEVEL_UP, SPECIAL_WEAPON, CHEST }
var modal_mode: int = ModalMode.NONE

var player: CharacterBody2D
var game_time: float = 0.0
var level_duration: float = 1200.0 # 20 minutes per stage
var current_level: int = 1
var selected_upgrade: String = ""
var selected_button_index: int = 0
var upgrade_buttons: Array[Button] = []
var available_upgrades: Array = []
var level_complete: bool = false

var pause_overlay: ColorRect
var pause_continue_btn: Button
var cheat_overlay: ColorRect
var options_modal: Control
var _banner_tween: Tween
var _notified_10m_ach: bool = false

var all_upgrades := [
	{"name": "Faster Projectiles", "desc": "+75 projectile speed for ranged weapons", "id": "projectile_speed"},
	{"name": "More Damage", "desc": "+5 base damage to all weapons", "id": "projectile_damage"},
	{"name": "Extra Projectile", "desc": "+1 projectile/strike for weapons", "id": "projectile_count"},
	{"name": "Attack Speed", "desc": "10% faster attack cooldowns", "id": "attack_speed"},
	{"name": "Larger Area", "desc": "+12% weapon size and blast radius", "id": "projectile_size"},
	{"name": "Move Speed", "desc": "+25 movement speed", "id": "player_speed"},
	{"name": "Max Health", "desc": "+20 max HP and heal 20 HP", "id": "max_health"},
	{"name": "Health Regen", "desc": "+1.0 HP regenerated per second", "id": "health_regen"},
	{"name": "Pickup Range", "desc": "+25 experience magnet radius", "id": "pickup_range"},
]

var all_passives := [
	{"name": "Bloodroot Elixir (Might)", "desc": "+12% global damage (Evolves Orbit Orb)", "id": "passive_might"},
	{"name": "Arcane Codex (Cooldown)", "desc": "-10% weapon cooldowns (Evolves Wand)", "id": "passive_haste"},
	{"name": "Ironplate Ward (Defense)", "desc": "-2 incoming damage per hit (Evolves Sword)", "id": "passive_armor"},
	{"name": "Runic Brazier (Area)", "desc": "+12% weapon area (Evolves Boomerang & Axe)", "id": "passive_area"},
	{"name": "Quicksilver Vambrace (Velocity)", "desc": "+12% projectile speed (Evolves Bomb & Knife)", "id": "passive_velocity"},
	{"name": "Echo Sigil (Amount)", "desc": "+1 projectile to all weapons (Evolves Lightning)", "id": "passive_multishot"},
	{"name": "Crimson Heartstone (Regen)", "desc": "+0.75 HP/s recovery (Evolves Garlic)", "id": "passive_regen"},
	{"name": "Gilded Talisman (Luck)", "desc": "+15% critical hit & coin luck", "id": "passive_luck"},
]

var evolutions := {
	"weapon_wand": {"passive": "passive_haste", "result": "res://weapons/WandEvolved.tscn", "name": "Astral Scepter"},
	"weapon_sword": {"passive": "passive_armor", "result": "res://weapons/SwordEvolved.tscn", "name": "Seraphim Greatsword"},
	"weapon_bomb": {"passive": "passive_velocity", "result": "res://weapons/BombEvolved.tscn", "name": "Cataclysm Core"},
	"weapon_boomerang": {"passive": "passive_area", "result": "res://weapons/BoomerangEvolved.tscn", "name": "Phantom Gale"},
	"weapon_orbit": {"passive": "passive_might", "result": "res://weapons/OrbitEvolved.tscn", "name": "Solaris Halo"},
	"weapon_knife": {"passive": "passive_velocity", "result": "res://weapons/KnifeEvolved.tscn", "name": "Dagger Tempest"},
	"weapon_axe": {"passive": "passive_area", "result": "res://weapons/AxeEvolved.tscn", "name": "Reaper's Halberd"},
	"weapon_garlic": {"passive": "passive_regen", "result": "res://weapons/GarlicEvolved.tscn", "name": "Wraith Bane"},
	"weapon_lightning": {"passive": "passive_multishot", "result": "res://weapons/LightningEvolved.tscn", "name": "Tempest Crown"},
}

var special_weapons := [
	{"name": "Sword", "desc": "Sweeping close-range blade cleave", "id": "weapon_sword", "scene": "res://weapons/Sword.tscn"},
	{"name": "Wand", "desc": "Homing arcane bolts at nearest foes", "id": "weapon_wand", "scene": "res://weapons/Wand.tscn"},
	{"name": "Bomb", "desc": "High-damage explosive area blast", "id": "weapon_bomb", "scene": "res://weapons/Bomb.tscn"},
	{"name": "Boomerang", "desc": "Piercing returning throw", "id": "weapon_boomerang", "scene": "res://weapons/Boomerang.tscn"},
	{"name": "Orbit Orb", "desc": "Protective spinning barrier orbs", "id": "weapon_orbit", "scene": "res://weapons/OrbitWeapon.tscn"},
	{"name": "Knife", "desc": "Rapid blades fired in your facing direction", "id": "weapon_knife", "scene": "res://weapons/Knife.tscn"},
	{"name": "Axe", "desc": "Heavy piercing arcs tossed overhead", "id": "weapon_axe", "scene": "res://weapons/Axe.tscn"},
	{"name": "Garlic", "desc": "Continuous damaging aura around you", "id": "weapon_garlic", "scene": "res://weapons/Garlic.tscn"},
	{"name": "Lightning Ring", "desc": "Calls down lightning bolts on random foes", "id": "weapon_lightning", "scene": "res://weapons/Lightning.tscn"},
	{"name": "Holy Water", "desc": "Creates burning sacred pools on the ground", "id": "weapon_holy_water", "scene": "res://weapons/HolyWater.tscn"},
]

signal level_completed


func _ready() -> void:
	add_to_group("ui")
	# Keep CanvasLayer processing while game is paused so ESC / F1 / level-up keys always respond!
	process_mode = Node.PROCESS_MODE_ALWAYS

	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is CharacterBody2D:
		player = players[0]
		update_health(player.health, player.max_health)
		update_experience(player.experience, player.exp_to_next_level)
		update_loadout(player)

	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		if not gm.coins_updated.is_connected(_on_coins_updated):
			gm.coins_updated.connect(_on_coins_updated)
		_on_coins_updated(gm.coins)
		var stg := int(gm.current_level)
		stage_label.text = "Stage %d: %s" % [stg, gm.get_level_name(stg)]

	level_up_overlay.hide()
	upgrade_buttons = [upgrade_button1, upgrade_button2, upgrade_button3]

	upgrade_button1.pressed.connect(_on_upgrade_button_pressed.bind(0))
	upgrade_button2.pressed.connect(_on_upgrade_button_pressed.bind(1))
	upgrade_button3.pressed.connect(_on_upgrade_button_pressed.bind(2))
	confirm_button.pressed.connect(_on_confirm_pressed)
	confirm_button.disabled = true

	_setup_pause_menu()
	if OS.is_debug_build():
		_setup_cheat_menu()


func _exit_tree() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.coins_updated.is_connected(_on_coins_updated):
		gm.coins_updated.disconnect(_on_coins_updated)


func _is_end_screen_active() -> bool:
	var main := get_tree().current_scene
	return main != null and "end_screen_shown" in main and bool(main.end_screen_shown)


func close_all_modals() -> void:
	level_up_overlay.hide()
	modal_mode = ModalMode.NONE
	if pause_overlay:
		pause_overlay.hide()
	if cheat_overlay:
		cheat_overlay.hide()
	if is_instance_valid(options_modal):
		options_modal.queue_free()
		options_modal = null


func _make_centered_overlay(overlay_name: String, title_text: String, min_width: float = 340.0) -> Dictionary:
	var overlay := ColorRect.new()
	overlay.name = overlay_name
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.03, 0.01, 0.05, 0.74)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.hide()
	add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.theme = UI_THEME
	panel.custom_minimum_size = Vector2(min_width, 0)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var lbl := Label.new()
	lbl.text = title_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 24)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35, 1.0))
	vbox.add_child(lbl)

	vbox.add_child(HSeparator.new())
	return {"overlay": overlay, "vbox": vbox}


func _add_menu_button(parent: VBoxContainer, txt: String, cb: Callable) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.theme = UI_THEME
	btn.custom_minimum_size = Vector2(260, 44)
	btn.pressed.connect(func() -> void:
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.play_sfx("ui_click", 0.04, 0.85)
		cb.call()
	)
	parent.add_child(btn)
	return btn


func _setup_pause_menu() -> void:
	var built := _make_centered_overlay("PauseOverlay", "PAUSED", 340.0)
	pause_overlay = built["overlay"]
	var vbox: VBoxContainer = built["vbox"]

	pause_continue_btn = _add_menu_button(vbox, "Continue", _on_pause_continue)
	_add_menu_button(vbox, "Options (4K Display & Audio)", _on_pause_options)
	_add_menu_button(vbox, "Level Select", _on_pause_level_select)
	_add_menu_button(vbox, "Character Select", _on_pause_char_select)
	_add_menu_button(vbox, "Quit to Title", _on_pause_quit)


func _setup_cheat_menu() -> void:
	var built := _make_centered_overlay("CheatOverlay", "DEBUG / CHEAT MENU", 340.0)
	cheat_overlay = built["overlay"]
	var vbox: VBoxContainer = built["vbox"]

	_add_menu_button(vbox, "Unlock All 10 Levels", _on_cheat_unlock_levels)
	_add_menu_button(vbox, "Kill All Enemies", _on_cheat_kill_enemies)
	_add_menu_button(vbox, "Level Up", _on_cheat_level_up)
	_add_menu_button(vbox, "Grant Random Weapon", _on_cheat_add_weapon)
	_add_menu_button(vbox, "Heal (100%)", _on_cheat_heal)
	_add_menu_button(vbox, "Add 9,999 Coins", _on_cheat_add_coins)
	_add_menu_button(vbox, "Close", _on_cheat_close)


func _input(event: InputEvent) -> void:
	if event.is_echo():
		return

	if _is_end_screen_active():
		return

	var is_back: bool = event.is_action_pressed("menu_back") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE)
	var is_pause: bool = event.is_action_pressed("pause") or is_back

	# If in-game Options modal is open, let ESC / Gamepad B close it cleanly
	if is_instance_valid(options_modal):
		if is_back:
			options_modal.queue_free()
			options_modal = null
			if pause_overlay != null and pause_overlay.visible and pause_continue_btn != null:
				pause_continue_btn.grab_focus()
			get_viewport().set_input_as_handled()
		return

	# Level-up / chest modal owns keyboard + gamepad navigation while visible
	if level_up_overlay.visible:
		var is_up: bool = event.is_action_pressed("ui_up") or (event is InputEventKey and event.pressed and (event.keycode == KEY_UP or event.keycode == KEY_W))
		var is_down: bool = event.is_action_pressed("ui_down") or (event is InputEventKey and event.pressed and (event.keycode == KEY_DOWN or event.keycode == KEY_S))
		var is_confirm: bool = event.is_action_pressed("menu_confirm") or (event is InputEventKey and event.pressed and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE))
		if is_up:
			_move_upgrade_selection(-1)
			get_viewport().set_input_as_handled()
		elif is_down:
			_move_upgrade_selection(1)
			get_viewport().set_input_as_handled()
		elif is_confirm:
			_select_current_upgrade()
			_on_confirm_pressed()
			get_viewport().set_input_as_handled()
		return

	# Debug menu strictly available ONLY in editor/debug builds (disabled in Steam release exports!)
	if OS.is_debug_build() and cheat_overlay != null and event is InputEventKey and event.pressed and event.keycode == KEY_F1:
		if cheat_overlay.visible:
			_on_cheat_close()
		else:
			if pause_overlay.visible:
				pause_overlay.hide()
			cheat_overlay.show()
			get_tree().paused = true
		get_viewport().set_input_as_handled()
	elif is_pause:
		if cheat_overlay != null and cheat_overlay.visible:
			_on_cheat_close()
		elif pause_overlay.visible:
			_on_pause_continue()
		else:
			pause_overlay.show()
			get_tree().paused = true
			if pause_continue_btn != null:
				pause_continue_btn.grab_focus()
		get_viewport().set_input_as_handled()


func _on_pause_continue() -> void:
	pause_overlay.hide()
	get_tree().paused = false


func _on_pause_options() -> void:
	if is_instance_valid(options_modal):
		return
	options_modal = OPTIONS_SCENE.instantiate()
	options_modal.process_mode = Node.PROCESS_MODE_ALWAYS
	if "is_modal_overlay" in options_modal:
		options_modal.is_modal_overlay = true
	if options_modal.has_signal("modal_closed"):
		options_modal.modal_closed.connect(func() -> void:
			options_modal = null
		)
	add_child(options_modal)


func _on_pause_level_select() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://level_select.tscn")


func _on_pause_char_select() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://character_select.tscn")


func _on_pause_quit() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://title_screen.tscn")


func _on_cheat_close() -> void:
	cheat_overlay.hide()
	get_tree().paused = false


func _on_cheat_unlock_levels() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		for i in range(1, gm.MAX_LEVELS + 1):
			gm.unlock_level(i)
		show_banner_message("All 10 Stages Unlocked!", Color(0.5, 1.0, 0.65, 1.0))


func _on_cheat_kill_enemies() -> void:
	get_tree().call_group("enemies", "die")
	show_banner_message("All Enemies Eliminated!", Color(1.0, 0.55, 0.35, 1.0))


func _on_cheat_level_up() -> void:
	cheat_overlay.hide()
	if is_instance_valid(player):
		player.level_up()


func _on_cheat_add_weapon() -> void:
	if not is_instance_valid(player):
		return
	var unowned := _get_unowned_special_weapons()
	var pool := unowned if not unowned.is_empty() else special_weapons
	var pick: Dictionary = pool.pick_random()
	var w_scene: PackedScene = load(pick["scene"])
	if w_scene:
		player.add_weapon(w_scene.instantiate())
		show_banner_message("Added Weapon: %s" % pick["name"], Color(1.0, 0.85, 0.35, 1.0))


func _on_cheat_heal() -> void:
	if is_instance_valid(player):
		player.health = player.max_health
		update_health(player.health, player.max_health)
		show_banner_message("Health Restored to 100%!", Color(0.45, 1.0, 0.55, 1.0))


func _on_cheat_add_coins() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		gm.add_coins(9999)
		gm.save_game()
		show_banner_message("+9,999 Coins Added!", Color(1.0, 0.85, 0.35, 1.0))


func _process(delta: float) -> void:
	if not get_tree().paused and not level_complete and not _is_end_screen_active():
		game_time += delta
		if not _notified_10m_ach and game_time >= 600.0:
			_notified_10m_ach = true
			var gm_t := get_node_or_null("/root/GameManager")
			if gm_t != null and gm_t.has_method("record_run_time"):
				gm_t.record_run_time(game_time)
		var time_remaining := maxf(0.0, level_duration - game_time)

		if time_remaining <= 0.0:
			level_complete = true
			_on_level_complete()

		var minutes := int(time_remaining) / 60
		var seconds := int(time_remaining) % 60
		time_label.text = "%02d:%02d" % [minutes, seconds]

		if time_remaining <= 60.0:
			time_label.modulate = Color(1.0, 0.35, 0.35, 1.0)
		elif time_remaining <= 300.0:
			time_label.modulate = Color(1.0, 0.90, 0.40, 1.0)
		else:
			time_label.modulate = Color.WHITE


func _on_level_complete() -> void:
	get_tree().paused = true
	level_completed.emit()


func show_banner_message(msg: String, color: Color = Color(1.0, 0.88, 0.45, 1.0)) -> void:
	if banner_label == null:
		return
	if _banner_tween and _banner_tween.is_valid():
		_banner_tween.kill()
	banner_label.text = msg
	banner_label.modulate = Color(color.r, color.g, color.b, 1.0)
	banner_label.show()
	_banner_tween = create_tween()
	_banner_tween.tween_interval(2.0)
	_banner_tween.tween_property(banner_label, "modulate:a", 0.0, 0.65)
	_banner_tween.tween_callback(banner_label.hide)


func update_health(current: float, maximum: float) -> void:
	health_bar.max_value = maxf(1.0, maximum)
	health_bar.value = clampf(current, 0.0, maximum)
	if health_value_label:
		health_value_label.text = "%d / %d" % [int(ceil(maxf(0.0, current))), int(round(maximum))]


func update_experience(current: float, maximum: float) -> void:
	exp_bar.max_value = maxf(1.0, maximum)
	exp_bar.value = clampf(current, 0.0, maximum)


func update_kills(kills: int) -> void:
	if kill_label:
		kill_label.text = "Kills: %d" % kills


func update_loadout(player_ref: Node) -> void:
	if loadout_label == null or not is_instance_valid(player_ref):
		return
	var weapon_parts: PackedStringArray = []
	if "weapons_container" in player_ref and is_instance_valid(player_ref.weapons_container):
		for w in player_ref.weapons_container.get_children():
			if is_instance_valid(w) and not w.is_queued_for_deletion() and w is Weapon:
				var tag: String = ("%s ★" % w.weapon_name) if w.is_evolved else ("%s Lv.%d" % [w.weapon_name, w.level])
				weapon_parts.append(tag)
	var weapons_txt := ", ".join(weapon_parts) if not weapon_parts.is_empty() else "None"
	var passive_count := int(player_ref.passives.size()) if "passives" in player_ref else 0
	if passive_count > 0:
		loadout_label.text = "Weapons: %s  |  Passives: %d" % [weapons_txt, passive_count]
	else:
		loadout_label.text = "Weapons: %s" % weapons_txt


func _on_coins_updated(amount: int) -> void:
	if coin_label:
		coin_label.text = "Coins: %d" % amount


func _move_upgrade_selection(delta_idx: int) -> void:
	if available_upgrades.is_empty():
		return
	selected_button_index = posmod(selected_button_index + delta_idx, available_upgrades.size())
	_select_current_upgrade()
	_highlight_selected_button()
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("ui_click", 0.05, 0.70)


func _highlight_selected_button() -> void:
	for i in range(upgrade_buttons.size()):
		if i == selected_button_index and i < available_upgrades.size():
			upgrade_buttons[i].modulate = Color(1.0, 0.92, 0.45, 1.0)
		else:
			upgrade_buttons[i].modulate = Color.WHITE


func _select_current_upgrade() -> void:
	if selected_button_index >= 0 and selected_button_index < available_upgrades.size():
		selected_upgrade = String(available_upgrades[selected_button_index]["id"])
		confirm_button.disabled = false


func _get_owned_weapon_ids() -> Array[String]:
	var ids: Array[String] = []
	if not is_instance_valid(player) or not is_instance_valid(player.weapons_container):
		return ids
	for w in player.weapons_container.get_children():
		if is_instance_valid(w) and not w.is_queued_for_deletion() and w is Weapon:
			ids.append(w.weapon_id)
	return ids


func _get_unowned_special_weapons() -> Array:
	var owned := _get_owned_weapon_ids()
	var result: Array = []
	for w in special_weapons:
		if String(w["id"]) not in owned:
			result.append(w)
	return result


func _build_weapon_upgrade_cards() -> Array:
	var cards: Array = []
	if not is_instance_valid(player) or not is_instance_valid(player.weapons_container):
		return cards
	for w in player.weapons_container.get_children():
		if is_instance_valid(w) and not w.is_queued_for_deletion() and w is Weapon and not w.is_evolved:
			cards.append({
				"name": "Level Up: %s (Lv.%d -> %d)" % [w.weapon_name, w.level, w.level + 1],
				"desc": "+18% damage & faster cooldown (Evolves at Lv.5 with matching passive)",
				"id": "LVLUP_" + w.weapon_id,
				"weapon_ref": w,
			})
	return cards


func _pick_random_upgrades() -> void:
	available_upgrades.clear()
	var evo_option: Variant = _check_for_evolution()
	if evo_option != null:
		available_upgrades.append(evo_option)

	var pool: Array = all_upgrades + all_passives + _build_weapon_upgrade_cards()
	# Occasionally offer a new weapon in regular level-ups if player has fewer than 4 weapons
	var unowned := _get_unowned_special_weapons()
	if _get_owned_weapon_ids().size() < 4 and not unowned.is_empty():
		var w_pick: Dictionary = unowned.pick_random()
		pool.append({
			"name": "NEW WEAPON: %s" % w_pick["name"],
			"desc": w_pick["desc"],
			"id": "NEWWPN_" + String(w_pick["id"]),
			"scene": w_pick["scene"],
		})

	pool.shuffle()
	for opt in pool:
		if available_upgrades.size() >= 3:
			break
		available_upgrades.append(opt)

	_apply_options_to_buttons()


func _pick_special_rewards() -> void:
	available_upgrades.clear()
	var pool := _get_unowned_special_weapons()
	if pool.is_empty():
		# All weapons already owned -> fall back to weapon/stat upgrades
		_pick_random_upgrades()
		return

	pool.shuffle()
	for i in range(mini(3, pool.size())):
		var w: Dictionary = pool[i]
		available_upgrades.append({
			"name": "NEW WEAPON: %s" % w["name"],
			"desc": w["desc"],
			"id": w["id"],
			"scene": w["scene"],
		})

	_apply_options_to_buttons()


func _apply_options_to_buttons() -> void:
	for i in range(upgrade_buttons.size()):
		if i < available_upgrades.size():
			var item: Dictionary = available_upgrades[i]
			var desc := String(item.get("desc", ""))
			upgrade_buttons[i].text = "%s\n%s" % [item["name"], desc] if desc != "" else String(item["name"])
			upgrade_buttons[i].visible = true
		else:
			upgrade_buttons[i].visible = false


func show_level_up_panel(new_level: int = -1) -> void:
	if _is_end_screen_active():
		return
	modal_mode = ModalMode.LEVEL_UP
	current_level = new_level if new_level > 0 else (current_level + 1)
	level_label.text = "Level %d" % current_level
	modal_title_label.text = "LEVEL %d — CHOOSE AN UPGRADE" % current_level
	modal_subtitle_label.text = "Use W/S, Arrows, or D-Pad + Enter/A, or click to pick."
	_pick_random_upgrades()
	_show_panel_common()


func show_special_reward_panel(new_level: int = -1) -> void:
	if _is_end_screen_active():
		return
	modal_mode = ModalMode.SPECIAL_WEAPON
	current_level = new_level if new_level > 0 else (current_level + 1)
	level_label.text = "Level %d" % current_level
	modal_title_label.text = "LEVEL %d — NEW WEAPON REWARD!" % current_level
	modal_subtitle_label.text = "Add a new weapon to your arsenal!"
	_pick_special_rewards()
	_show_panel_common()


func show_chest_reward(coins_amount: int) -> void:
	if _is_end_screen_active():
		return
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		gm.add_coins(coins_amount)

	modal_mode = ModalMode.CHEST
	modal_title_label.text = "TREASURE CHEST FOUND!"
	modal_subtitle_label.text = "Spoils of victory from a defeated Boss."

	available_upgrades = [{
		"id": "chest_coins",
		"name": "Collect %d Gold Coins!" % coins_amount,
		"desc": "Spend gold in the Power-Up Shop for permanent upgrades."
	}]
	_apply_options_to_buttons()
	_show_panel_common()


func _show_panel_common() -> void:
	if pause_overlay:
		pause_overlay.hide()
	if cheat_overlay:
		cheat_overlay.hide()

	selected_button_index = 0
	selected_upgrade = ""
	if not available_upgrades.is_empty():
		selected_upgrade = String(available_upgrades[0]["id"])
		confirm_button.disabled = false
	else:
		confirm_button.disabled = true

	_highlight_selected_button()
	level_up_overlay.show()
	get_tree().paused = true


func _on_upgrade_button_pressed(button_index: int) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("ui_click", 0.04, 0.85)
	selected_button_index = button_index
	if button_index >= 0 and button_index < available_upgrades.size():
		selected_upgrade = String(available_upgrades[button_index]["id"])
	_highlight_selected_button()
	confirm_button.disabled = (selected_upgrade == "")


func _on_confirm_pressed() -> void:
	if selected_upgrade == "" or not is_instance_valid(player):
		return

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("ui_confirm", 0.03, 0.90)

	var chosen_data: Dictionary = {}
	for opt in available_upgrades:
		if String(opt["id"]) == selected_upgrade:
			chosen_data = opt
			break

	if modal_mode == ModalMode.CHEST or selected_upgrade == "chest_coins":
		pass
	elif modal_mode == ModalMode.SPECIAL_WEAPON or selected_upgrade.begins_with("NEWWPN_"):
		var scene_path := String(chosen_data.get("scene", ""))
		if scene_path != "" and ResourceLoader.exists(scene_path):
			var weapon_scene: PackedScene = load(scene_path)
			if weapon_scene:
				player.add_weapon(weapon_scene.instantiate())
	elif selected_upgrade.begins_with("EVO_"):
		var scene_path := String(chosen_data.get("scene", ""))
		var base_weapon: Node = chosen_data.get("base_weapon_ref", null)
		if scene_path != "" and ResourceLoader.exists(scene_path):
			if is_instance_valid(base_weapon):
				base_weapon.queue_free()
			var weapon_scene: PackedScene = load(scene_path)
			if weapon_scene:
				player.add_weapon(weapon_scene.instantiate())
				var gm_e := get_node_or_null("/root/GameManager")
				if gm_e != null and gm_e.has_method("record_evolution"):
					gm_e.record_evolution()
				show_banner_message("EVOLVED: %s!" % String(chosen_data.get("evo_name", "Weapon")), Color(1.0, 0.84, 0.25, 1.0))
	elif selected_upgrade.begins_with("LVLUP_"):
		var w_ref: Node = chosen_data.get("weapon_ref", null)
		if is_instance_valid(w_ref) and w_ref.has_method("upgrade"):
			w_ref.upgrade()
			update_loadout(player)
	else:
		player.apply_upgrade(selected_upgrade)

	level_up_overlay.hide()
	modal_mode = ModalMode.NONE
	selected_upgrade = ""
	get_tree().paused = false

	# If overflow XP qualifies for another level-up, trigger cleanly next frame
	if is_instance_valid(player) and player.has_method("check_pending_level_up"):
		player.call_deferred("check_pending_level_up")


func _check_for_evolution() -> Variant:
	if not is_instance_valid(player) or not is_instance_valid(player.weapons_container):
		return null

	for weapon in player.weapons_container.get_children():
		if not is_instance_valid(weapon) or weapon.is_queued_for_deletion():
			continue
		if not (weapon is Weapon) or weapon.is_evolved:
			continue

		if weapon.level >= 5 and evolutions.has(weapon.weapon_id):
			var recipe: Dictionary = evolutions[weapon.weapon_id]
			var required_passive := String(recipe["passive"])
			if player.passives.has(required_passive):
				return {
					"name": "★ EVOLVE: %s" % recipe["name"],
					"desc": "Evolves %s into its ultimate form!" % weapon.weapon_name,
					"id": "EVO_" + weapon.weapon_id,
					"scene": recipe["result"],
					"evo_name": recipe["name"],
					"base_weapon_ref": weapon,
				}
	return null
