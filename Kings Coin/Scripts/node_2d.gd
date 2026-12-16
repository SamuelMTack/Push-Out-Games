extends Control
## Main clicker gameplay controller for Kings Coin:
## Coin mining, upgrades, 6 royal quests, 16 treasure vault backgrounds,
## persistent saves, particle coin rain, responsive 4K layout, and Options access.

const SAVE_PATH := "user://clicker_save.json"
const OptionsModal := preload("res://Scripts/options_modal.gd")

const BACKGROUND_THRESHOLDS: Array[int] = [
	0, 100, 500, 1000, 3000, 6000, 10000, 15000,
	30000, 35000, 40000, 45000, 50000, 60000, 70000, 80000,
]

# Game state
@export var points: float = 0.0
var points_per_click: float = 1.0
var idle_clickers: int = 0
var idle_click_rate: float = 1.0

# Shop prices & levels
var clicker_base_price: int = 10
var clicker_price: int = 10

var click_multiplier_level: int = 0
var click_multiplier_price: int = 50
var click_multiplier_bonus: float = 1.0

var auto_clicker_level: int = 0
var auto_clicker_price: int = 100
var auto_clicker_bonus: int = 0

var golden_touch_level: int = 0
var golden_touch_price: int = 250
var golden_touch_bonus: float = 1.0

var mega_factory_level: int = 0
var mega_factory_price: int = 500
var mega_factory_multiplier: float = 1.0

# Quest & background state
var current_quest_index: int = 0
var quests: Array[Dictionary] = []
var current_background_tier: int = 0

# Runtime visual state
var _particles_decaying: bool = false
var _click_tween: Tween = null
var _bg_tween: Tween = null
var _status_tween: Tween = null
var _options_modal: Control = null

# Audio & Timer references
@onready var music_player: AudioStreamPlayer = %MusicPlayer
@onready var button_click_sfx_coin_button: AudioStreamPlayer = %ButtonClickSFXCoinButton
@onready var timer_last_click: Timer = %TimerLastClick

# UI references
@onready var clickarea: Control = %Clickarea
@onready var backgroundarea: TextureRect = %Backgroundarea
@onready var gpu_particles_2d: GPUParticles2D = %GPUParticles2D
@onready var points_label: Label = %PointsLabel
@onready var points_per_sec_label: Label = %PointsPerSecLabel
@onready var click_button: TextureButton = %ClickButton
@onready var save_button: Button = %SaveButton
@onready var load_button: Button = %LoadButton
@onready var options_button: Button = %OptionsButton
@onready var menu_button: Button = %MenuButton
@onready var save_status_label: Label = %SaveStatusLabel

@onready var clicker_price_label: Label = %PriceLabel
@onready var clickers_owned_label: Label = %ClickersOwnedLabel

@onready var quest_title_label: Label = %QuestTitleLabel
@onready var quest_description_label: Label = %QuestDescriptionLabel
@onready var quest_progress_label: Label = %QuestProgressLabel
@onready var complete_quest_button: Button = %CompleteQuestButton
@onready var quest_cost_label: Label = %CostLabel

@onready var quest_popup: Control = %QuestCompletionPopup
@onready var popup_card: PanelContainer = %PopupCard
@onready var popup_title: Label = %PopupTitle
@onready var popup_message: Label = %PopupMessage
@onready var popup_reward: Label = %PopupReward
@onready var popup_close_button: Button = %CloseButton


func _ready() -> void:
	initialize_quests()

	click_button.pressed.connect(_on_click_button_pressed)
	%BuyClickerButton.pressed.connect(_on_buy_clicker_pressed)
	%BuyClickMultiplierButton.pressed.connect(_on_buy_click_multiplier_pressed)
	%BuyAutoClickerButton.pressed.connect(_on_buy_auto_clicker_pressed)
	%BuyGoldenTouchButton.pressed.connect(_on_buy_golden_touch_pressed)
	%BuyMegaFactoryButton.pressed.connect(_on_buy_mega_factory_pressed)
	save_button.pressed.connect(_on_save_button_pressed)
	load_button.pressed.connect(_on_load_button_pressed)
	options_button.pressed.connect(_on_options_button_pressed)
	menu_button.pressed.connect(_on_menu_button_pressed)
	complete_quest_button.pressed.connect(_on_complete_quest_pressed)
	popup_close_button.pressed.connect(_on_popup_close_pressed)

	resized.connect(_update_responsive_layout)
	clickarea.resized.connect(_update_clickarea_layout)
	click_button.resized.connect(_update_clickarea_layout)
	DisplaySettings.audio_changed.connect(_sync_audio_volumes)

	quest_popup.visible = false
	save_status_label.text = ""
	_sync_audio_volumes()

	# Start idle production timer (10 ticks per second)
	var idle_timer := Timer.new()
	idle_timer.wait_time = 0.1
	idle_timer.timeout.connect(_on_idle_timer_timeout)
	add_child(idle_timer)
	idle_timer.start()

	if FileAccess.file_exists(SAVE_PATH):
		load_game()

	update_ui()
	update_background()
	update_quest_ui()
	call_deferred("_update_responsive_layout")


func _exit_tree() -> void:
	if DisplaySettings.audio_changed.is_connected(_sync_audio_volumes):
		DisplaySettings.audio_changed.disconnect(_sync_audio_volumes)


func _process(delta: float) -> void:
	if _particles_decaying and gpu_particles_2d != null:
		if gpu_particles_2d.amount_ratio > 0.0:
			gpu_particles_2d.amount_ratio = maxf(0.0, gpu_particles_2d.amount_ratio - delta * 0.015)
		else:
			_particles_decaying = false


func _sync_audio_volumes() -> void:
	DisplaySettings.apply_volume_to_player(music_player, DisplaySettings.music_volume)
	DisplaySettings.apply_volume_to_player(button_click_sfx_coin_button, DisplaySettings.sfx_volume)


func _update_responsive_layout() -> void:
	_update_clickarea_layout()
	if popup_card != null:
		var vp := get_viewport_rect().size
		if vp.x > 1.0 and vp.y > 1.0:
			var max_w := maxf(320.0, vp.x - 48.0)
			var max_h := maxf(240.0, vp.y - 48.0)
			var w := clampf(vp.x * 0.42, minf(440.0, max_w), minf(600.0, max_w))
			var h := clampf(vp.y * 0.42, minf(280.0, max_h), minf(380.0, max_h))
			popup_card.custom_minimum_size = Vector2(w, h)


func _update_clickarea_layout() -> void:
	if click_button != null:
		click_button.pivot_offset = click_button.size * 0.5
	if clickarea != null and gpu_particles_2d != null and clickarea.size.x > 1.0:
		var p_scale := clampf(clickarea.size.x / 84.0, 4.0, 14.0)
		gpu_particles_2d.position = Vector2(clickarea.size.x * 0.5, 16.0)
		gpu_particles_2d.scale = Vector2(p_scale, p_scale)


func initialize_quests() -> void:
	quests = [
		{
			"title": "The King's Tax",
			"description": "The King requires you to mine Gold Coins and pay his tax.",
			"cost": 50,
			"reward": "Unlocked: Click Efficiency +10%",
			"reward_type": "click_bonus",
			"reward_value": 0.1,
		},
		{
			"title": "A Paltry Amount",
			"description": "The King is displeased with the small amount of Gold you have given. Mine more and pay up!",
			"cost": 200,
			"reward": "Unlocked: Idle Speed Boost +25%",
			"reward_type": "idle_bonus",
			"reward_value": 0.25,
		},
		{
			"title": "Chump Change",
			"description": "This amount will barely pay for the King's lunch! Mine more!",
			"cost": 750,
			"reward": "Unlocked: +3 Free Idle Clickers",
			"reward_type": "free_clickers",
			"reward_value": 3,
		},
		{
			"title": "Barely a Tip",
			"description": "So you think this is enough to pay for the King's lunch? Hardly! Mine more for the Realm!",
			"cost": 2000,
			"reward": "Unlocked: Click Power x2",
			"reward_type": "click_multiplier",
			"reward_value": 2.0,
		},
		{
			"title": "A Scratch on the Realm's Taxes",
			"description": "You think this is enough to pay the taxes? HAHA! It's barely a scratch!",
			"cost": 5000,
			"reward": "Unlocked: All Production x1.5",
			"reward_type": "global_multiplier",
			"reward_value": 1.5,
		},
		{
			"title": "The King's Greed",
			"description": "Mine MORE!!! The King wants more Gold!",
			"cost": 15000,
			"reward": "Victory! You've mastered the clicker realm!",
			"reward_type": "victory",
			"reward_value": 0,
		},
	]


func _on_click_button_pressed() -> void:
	var click_value := points_per_click * click_multiplier_bonus * golden_touch_bonus
	points += click_value

	if DisplaySettings.sfx_volume > 0.005:
		button_click_sfx_coin_button.pitch_scale = randf_range(0.95, 1.06)
		button_click_sfx_coin_button.play()

	_particles_decaying = false
	timer_last_click.start()
	gpu_particles_2d.amount_ratio = minf(1.0, gpu_particles_2d.amount_ratio + (1.0 - gpu_particles_2d.amount_ratio) * 0.004)

	update_ui()
	update_background()
	update_quest_ui()

	# Tactile coin pop-and-return animation around dead-center pivot
	click_button.pivot_offset = click_button.size * 0.5
	if _click_tween != null and _click_tween.is_valid():
		_click_tween.kill()
	click_button.scale = Vector2.ONE
	_click_tween = create_tween()
	_click_tween.tween_property(click_button, "scale", Vector2(1.10, 1.10), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_click_tween.tween_property(click_button, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


func _on_timer_last_click_timeout() -> void:
	_particles_decaying = true


func _on_buy_clicker_pressed() -> void:
	if points >= clicker_price:
		points -= clicker_price
		idle_clickers += 1
		clicker_price = int(clicker_base_price * pow(1.15, idle_clickers))
		update_ui()
		update_quest_ui()


func _on_buy_click_multiplier_pressed() -> void:
	if points >= click_multiplier_price:
		points -= click_multiplier_price
		click_multiplier_level += 1
		click_multiplier_bonus = 1.0 + (click_multiplier_level * 0.5)
		click_multiplier_price = int(50 * pow(2, click_multiplier_level))
		update_ui()
		update_quest_ui()


func _on_buy_auto_clicker_pressed() -> void:
	if points >= auto_clicker_price:
		points -= auto_clicker_price
		auto_clicker_level += 1
		auto_clicker_bonus = auto_clicker_level * 5
		auto_clicker_price = int(100 * pow(2.5, auto_clicker_level))
		update_ui()
		update_quest_ui()


func _on_buy_golden_touch_pressed() -> void:
	if points >= golden_touch_price:
		points -= golden_touch_price
		golden_touch_level += 1
		golden_touch_bonus = 1.0 + (golden_touch_level * 1.0)
		golden_touch_price = int(250 * pow(3, golden_touch_level))
		update_ui()
		update_quest_ui()


func _on_buy_mega_factory_pressed() -> void:
	if points >= mega_factory_price:
		points -= mega_factory_price
		mega_factory_level += 1
		mega_factory_multiplier = 1.0 + (mega_factory_level * 0.25)
		mega_factory_price = int(500 * pow(4, mega_factory_level))
		update_ui()
		update_quest_ui()


func _on_complete_quest_pressed() -> void:
	if current_quest_index >= quests.size():
		return

	var quest: Dictionary = quests[current_quest_index]
	var cost: int = int(quest["cost"])
	if points >= cost:
		points -= cost
		apply_quest_reward(quest)
		show_quest_completion_popup(quest)
		current_quest_index += 1
		update_ui()
		update_background()
		update_quest_ui()


func apply_quest_reward(quest: Dictionary) -> void:
	match String(quest["reward_type"]):
		"click_bonus":
			points_per_click += float(quest["reward_value"])
		"idle_bonus":
			idle_click_rate += float(quest["reward_value"])
		"free_clickers":
			idle_clickers += int(quest["reward_value"])
		"click_multiplier":
			click_multiplier_bonus *= float(quest["reward_value"])
		"global_multiplier":
			idle_click_rate *= float(quest["reward_value"])
			mega_factory_multiplier *= float(quest["reward_value"])


func show_quest_completion_popup(quest: Dictionary) -> void:
	popup_title.text = "Quest Complete!"
	popup_message.text = "%s — Completed!" % String(quest["title"])
	popup_reward.text = String(quest["reward"])
	quest_popup.visible = true
	_update_responsive_layout()


func _on_popup_close_pressed() -> void:
	quest_popup.visible = false


func update_quest_ui() -> void:
	if current_quest_index >= quests.size():
		quest_title_label.text = "All Quests Complete!"
		quest_description_label.text = "You've conquered every challenge for the Realm!"
		quest_progress_label.text = "Master of the Royal Vault!"
		quest_cost_label.visible = false
		complete_quest_button.visible = false
		return

	var quest: Dictionary = quests[current_quest_index]
	var cost: int = int(quest["cost"])
	quest_title_label.text = "Quest %d: %s" % [current_quest_index + 1, String(quest["title"])]
	quest_description_label.text = String(quest["description"])
	quest_progress_label.text = "Progress: %d / %d pts" % [int(points), cost]
	quest_cost_label.text = "%d pts" % cost
	quest_cost_label.visible = true
	complete_quest_button.visible = true
	complete_quest_button.disabled = points < cost


func _on_idle_timer_timeout() -> void:
	if idle_clickers > 0 or auto_clicker_bonus > 0:
		var idle_points := ((idle_clickers * idle_click_rate) + auto_clicker_bonus) * mega_factory_multiplier
		points += idle_points / 10.0
		update_ui()
		update_background()
		update_quest_ui()


func update_background() -> void:
	var new_tier := get_background_tier()
	if new_tier == current_background_tier:
		return
	current_background_tier = new_tier
	var background_path := "res://backgrounds/background_%d.png" % current_background_tier

	if ResourceLoader.exists(background_path):
		backgroundarea.texture = load(background_path)
		backgroundarea.modulate = Color(1.0, 1.0, 1.0, 0.25)
		if _bg_tween != null and _bg_tween.is_valid():
			_bg_tween.kill()
		_bg_tween = create_tween()
		_bg_tween.tween_property(backgroundarea, "modulate:a", 1.0, 0.65)
	else:
		set_fallback_background(current_background_tier)


func get_background_tier() -> int:
	for i in range(BACKGROUND_THRESHOLDS.size() - 1, -1, -1):
		if points >= BACKGROUND_THRESHOLDS[i]:
			return i
	return 0


func set_fallback_background(tier: int) -> void:
	var color: Color
	match tier:
		0: color = Color(0.7, 0.8, 0.9)
		1: color = Color(0.8, 0.9, 0.6)
		2: color = Color(0.4, 0.7, 0.4)
		3: color = Color(0.6, 0.7, 0.8)
		4: color = Color(0.5, 0.5, 0.6)
		5: color = Color(0.9, 0.8, 0.4)
		6: color = Color(0.1, 0.1, 0.3)
		_: color = Color.WHITE
	backgroundarea.modulate = color


func _on_save_button_pressed() -> void:
	save_game()


func _on_load_button_pressed() -> void:
	load_game()


func _on_options_button_pressed() -> void:
	if _options_modal != null and is_instance_valid(_options_modal):
		return
	_options_modal = OptionsModal.new()
	_options_modal.closed.connect(func() -> void:
		_options_modal = null
	)
	add_child(_options_modal)


func _on_menu_button_pressed() -> void:
	save_game()
	get_tree().change_scene_to_file("res://main_ui.tscn")


func save_game() -> void:
	var save_data := {
		"points": points,
		"points_per_click": points_per_click,
		"idle_clickers": idle_clickers,
		"idle_click_rate": idle_click_rate,
		"clicker_price": clicker_price,
		"click_multiplier_level": click_multiplier_level,
		"click_multiplier_price": click_multiplier_price,
		"click_multiplier_bonus": click_multiplier_bonus,
		"auto_clicker_level": auto_clicker_level,
		"auto_clicker_price": auto_clicker_price,
		"auto_clicker_bonus": auto_clicker_bonus,
		"golden_touch_level": golden_touch_level,
		"golden_touch_price": golden_touch_price,
		"golden_touch_bonus": golden_touch_bonus,
		"mega_factory_level": mega_factory_level,
		"mega_factory_price": mega_factory_price,
		"mega_factory_multiplier": mega_factory_multiplier,
		"current_quest_index": current_quest_index,
	}

	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_line(JSON.stringify(save_data))
		file.close()
		show_save_status("Game Saved!", Color("#6BE88D"))
	else:
		show_save_status("Save Failed!", Color("#FF6B6B"))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		show_save_status("No save file found!", Color("#FFB85C"))
		return

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		show_save_status("Load Failed!", Color("#FF6B6B"))
		return

	var json_string := file.get_line()
	file.close()

	var json := JSON.new()
	if json.parse(json_string) != OK or typeof(json.data) != TYPE_DICTIONARY:
		show_save_status("Load Failed!", Color("#FF6B6B"))
		return

	var save_data: Dictionary = json.data
	points = float(save_data.get("points", 0.0))
	points_per_click = float(save_data.get("points_per_click", 1.0))
	idle_clickers = int(save_data.get("idle_clickers", 0))
	idle_click_rate = float(save_data.get("idle_click_rate", 1.0))
	clicker_price = int(save_data.get("clicker_price", clicker_base_price))
	click_multiplier_level = int(save_data.get("click_multiplier_level", 0))
	click_multiplier_price = int(save_data.get("click_multiplier_price", 50))
	click_multiplier_bonus = float(save_data.get("click_multiplier_bonus", 1.0))
	auto_clicker_level = int(save_data.get("auto_clicker_level", 0))
	auto_clicker_price = int(save_data.get("auto_clicker_price", 100))
	auto_clicker_bonus = int(save_data.get("auto_clicker_bonus", 0))
	golden_touch_level = int(save_data.get("golden_touch_level", 0))
	golden_touch_price = int(save_data.get("golden_touch_price", 250))
	golden_touch_bonus = float(save_data.get("golden_touch_bonus", 1.0))
	mega_factory_level = int(save_data.get("mega_factory_level", 0))
	mega_factory_price = int(save_data.get("mega_factory_price", 500))
	mega_factory_multiplier = float(save_data.get("mega_factory_multiplier", 1.0))
	current_quest_index = clampi(int(save_data.get("current_quest_index", 0)), 0, quests.size())

	current_background_tier = -1
	update_ui()
	update_background()
	update_quest_ui()
	show_save_status("Game Loaded!", Color("#6BE88D"))


func show_save_status(message: String, color: Color) -> void:
	save_status_label.text = message
	save_status_label.modulate = color
	if _status_tween != null and _status_tween.is_valid():
		_status_tween.kill()
	_status_tween = create_tween()
	_status_tween.tween_property(save_status_label, "modulate:a", 0.0, 1.0).set_delay(2.0)
	_status_tween.tween_callback(func() -> void:
		save_status_label.text = ""
	)


func update_ui() -> void:
	points_label.text = "Points: %d" % int(points)
	var total_per_sec := ((idle_clickers * idle_click_rate) + auto_clicker_bonus) * mega_factory_multiplier
	points_per_sec_label.text = "Per second: %.1f" % total_per_sec

	# Idle Clickers
	clicker_price_label.text = "%d pts" % clicker_price
	clickers_owned_label.text = str(idle_clickers)
	%BuyClickerButton.disabled = points < clicker_price

	# Click Multiplier
	%PriceLabelMulti.text = "%d pts" % click_multiplier_price
	%ClickMultiplierLevel.text = "(Lv %d) %.1fx per click" % [click_multiplier_level, click_multiplier_bonus]
	%BuyClickMultiplierButton.disabled = points < click_multiplier_price

	# Auto Clicker
	%PriceLabelAuto.text = "%d pts" % auto_clicker_price
	%AutoClickerLevel.text = "(Lv %d) +%d pts/sec" % [auto_clicker_level, auto_clicker_bonus]
	%BuyAutoClickerButton.disabled = points < auto_clicker_price

	# Golden Touch
	%PriceLabelGoldenTouch.text = "%d pts" % golden_touch_price
	%GoldenTouchLevel.text = "(Lv %d) %.1fx click value" % [golden_touch_level, golden_touch_bonus]
	%BuyGoldenTouchButton.disabled = points < golden_touch_price

	# Mega Factory
	%PriceLabelFactory.text = "%d pts" % mega_factory_price
	%MegaFactoryLevel.text = "(Lv %d) %.2fx idle production" % [mega_factory_level, mega_factory_multiplier]
	%BuyMegaFactoryButton.disabled = points < mega_factory_price
