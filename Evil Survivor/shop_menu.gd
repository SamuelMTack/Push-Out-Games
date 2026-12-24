extends Control

@onready var coin_label: Label = %CoinLabel
@onready var grid_container: GridContainer = %GridContainer
@onready var back_button: Button = %BackButton

var upgrade_items := [
	{"id": "might", "name": "Might", "description": "+10% base weapon damage per rank", "base_cost": 100, "cost_mult": 1.5, "max_level": 5},
	{"id": "speed", "name": "Swiftness", "description": "+12 movement speed per rank", "base_cost": 80, "cost_mult": 1.25, "max_level": 5},
	{"id": "max_health", "name": "Vitality", "description": "+15 max health per rank", "base_cost": 150, "cost_mult": 1.5, "max_level": 5},
	{"id": "cooldown", "name": "Haste", "description": "-5% weapon cooldowns per rank", "base_cost": 200, "cost_mult": 1.75, "max_level": 5},
	{"id": "amount", "name": "Echo Volley", "description": "+1 extra projectile to all weapons", "base_cost": 1000, "cost_mult": 2.0, "max_level": 2},
	{"id": "magnet", "name": "Magnet", "description": "+15 experience pickup radius per rank", "base_cost": 50, "cost_mult": 1.25, "max_level": 5},
	{"id": "regen", "name": "Recovery", "description": "+0.35 HP regenerated per second per rank", "base_cost": 100, "cost_mult": 1.5, "max_level": 5},
]


func _ready() -> void:
	back_button.pressed.connect(_on_back_pressed)
	resized.connect(_update_grid_columns)
	_update_grid_columns()
	update_coin_display()
	populate_shop()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu_back") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE):
		_on_back_pressed()
		get_viewport().set_input_as_handled()


func _update_grid_columns() -> void:
	if grid_container == null:
		return
	var w := get_viewport_rect().size.x
	if w >= 1520.0:
		grid_container.columns = 4
	elif w >= 920.0:
		grid_container.columns = 3
	else:
		grid_container.columns = 2


func update_coin_display() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		coin_label.text = "Coins: %d" % int(gm.coins)


func populate_shop() -> void:
	for child in grid_container.get_children():
		child.queue_free()

	var gm := get_node_or_null("/root/GameManager")
	if gm == null:
		return

	for item in upgrade_items:
		var current_level: int = gm.get_upgrade_level(item["id"])
		var max_lvl: int = int(item["max_level"])
		var cost: int = int(round(float(item["base_cost"]) * pow(float(item["cost_mult"]), current_level)))

		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.custom_minimum_size = Vector2(220, 148)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 8)
		panel.add_child(vbox)

		var name_label := Label.new()
		name_label.text = "%s  (Lv.%d / %d)" % [item["name"], current_level, max_lvl]
		name_label.add_theme_font_size_override("font_size", 17)
		name_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45, 1.0))
		vbox.add_child(name_label)

		var desc_label := Label.new()
		desc_label.text = String(item["description"])
		desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc_label.add_theme_font_size_override("font_size", 14)
		desc_label.add_theme_color_override("font_color", Color(0.88, 0.84, 0.88, 1.0))
		vbox.add_child(desc_label)

		var buy_button := Button.new()
		buy_button.custom_minimum_size = Vector2(0, 42)
		if current_level >= max_lvl:
			buy_button.text = "MAXED"
			buy_button.disabled = true
		else:
			buy_button.text = "Buy — %d Coins" % cost
			buy_button.disabled = gm.coins < cost
			buy_button.pressed.connect(_on_buy_pressed.bind(item["id"], cost, max_lvl))

		vbox.add_child(buy_button)
		grid_container.add_child(panel)

	if not grid_container.get_children().is_empty():
		for child in grid_container.get_children():
			for sub in child.get_children():
				for leaf in sub.get_children():
					if leaf is Button and not leaf.disabled:
						leaf.grab_focus()
						return
		if back_button != null:
			back_button.grab_focus()
	elif back_button != null:
		back_button.grab_focus()


func _on_buy_pressed(id: String, cost: int, max_lvl: int) -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.purchase_upgrade(id, cost, max_lvl):
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.play_sfx("coin", 0.05, 0.90)
		update_coin_display()
		populate_shop()


func _on_back_pressed() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("ui_cancel", 0.04, 0.80)
	get_tree().change_scene_to_file("res://title_screen.tscn")
