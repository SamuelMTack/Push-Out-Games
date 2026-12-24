extends CharacterBody2D

@export var speed: float = 200.0
@export var max_health: float = 100.0

var health: float = 100.0
var experience: float = 0.0
var exp_to_next_level: float = 30.0
var current_level: int = 1

# Player stats
var pickup_range: float = 65.0
var health_regen: float = 0.0
var armor: float = 0.0
var might: float = 1.0 # Damage multiplier
var area: float = 1.0 # Area/Size multiplier
var speed_mult: float = 1.0 # Projectile speed multiplier
var cooldown_mult: float = 1.0 # Cooldown reduction multiplier (lower is better)
var amount: int = 0 # Extra projectiles
var luck: float = 1.0 # Luck multiplier for crits/drops

var last_facing_dir: Vector2 = Vector2.RIGHT
var is_dead: bool = false
var invuln_timer: float = 0.0

var passives: Dictionary = {} # {"passive_id": level}
var weapons_container: Node2D
var camera_shake: Node
var _damage_tween: Tween

@onready var sprite: Sprite2D = $Sprite2D

signal player_died


func _ready() -> void:
	add_to_group("player")
	health = max_health

	# Create weapons container
	weapons_container = Node2D.new()
	weapons_container.name = "Weapons"
	add_child(weapons_container)

	# Attach camera shake controller
	if has_node("Camera2D"):
		var cam := get_node("Camera2D")
		var shake_script := load("res://utils/camera_shake.gd")
		if shake_script:
			camera_shake = shake_script.new()
			cam.add_child(camera_shake)

	# Load selected character data & starting weapon
	var gm: Node = get_node_or_null("/root/GameManager")
	if gm != null and "selected_character" in gm and "characters" in gm:
		var char_id: String = gm.selected_character
		if not gm.characters.has(char_id):
			char_id = "knight"
		var char_data: Dictionary = gm.characters[char_id]
		var stats: Dictionary = char_data["stats"]

		max_health = float(stats["max_health"])
		health = max_health
		speed = float(stats["speed"])
		might = float(stats["might"])
		cooldown_mult = float(stats["cooldown_mult"])

		# Apply character sprite
		var sprite_path: String = String(char_data.get("sprite", ""))
		if sprite != null and sprite_path != "" and ResourceLoader.exists(sprite_path):
			sprite.texture = load(sprite_path)

		# Apply permanent shop upgrades BEFORE adding starting weapon so weapon inherits them
		_apply_permanent_upgrades(gm)

		var weapon_path: String = String(char_data.get("weapon", ""))
		if weapon_path != "" and ResourceLoader.exists(weapon_path):
			var weapon_scene: PackedScene = load(weapon_path)
			if weapon_scene:
				add_weapon(weapon_scene.instantiate())
		else:
			var wand := preload("res://weapons/Wand.tscn").instantiate()
			add_weapon(wand)
	else:
		var wand := preload("res://weapons/Wand.tscn").instantiate()
		add_weapon(wand)

	call_deferred("_sync_hud")


func _apply_permanent_upgrades(gm: Node) -> void:
	var might_level: int = gm.get_upgrade_level("might")
	if might_level > 0:
		might += might_level * 0.10

	var speed_level: int = gm.get_upgrade_level("speed")
	if speed_level > 0:
		speed += speed_level * 12.0

	var health_level: int = gm.get_upgrade_level("max_health")
	if health_level > 0:
		max_health += health_level * 15.0
		health = max_health

	var cooldown_level: int = gm.get_upgrade_level("cooldown")
	if cooldown_level > 0:
		cooldown_mult *= pow(0.95, cooldown_level)

	var amount_level: int = gm.get_upgrade_level("amount")
	if amount_level > 0:
		amount += amount_level

	var magnet_level: int = gm.get_upgrade_level("magnet")
	if magnet_level > 0:
		pickup_range += magnet_level * 15.0

	var regen_level: int = gm.get_upgrade_level("regen")
	if regen_level > 0:
		health_regen += regen_level * 0.35


func _sync_hud() -> void:
	get_tree().call_group("ui", "update_health", health, max_health)
	get_tree().call_group("ui", "update_experience", experience, exp_to_next_level)
	get_tree().call_group("ui", "update_loadout", self)


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - delta)

	# Movement (WASD + Arrows + Gamepad Left Stick & D-Pad via InputMap + safe fallback)
	var move_x := Input.get_axis("move_left", "move_right") if InputMap.has_action("move_left") else Input.get_axis("ui_left", "ui_right")
	var move_y := Input.get_axis("move_up", "move_down") if InputMap.has_action("move_up") else Input.get_axis("ui_up", "ui_down")
	if not InputMap.has_action("move_left"):
		if Input.is_key_pressed(KEY_A):
			move_x -= 1.0
		if Input.is_key_pressed(KEY_D):
			move_x += 1.0
		if Input.is_key_pressed(KEY_W):
			move_y -= 1.0
		if Input.is_key_pressed(KEY_S):
			move_y += 1.0

	var input_vector := Vector2(clampf(move_x, -1.0, 1.0), clampf(move_y, -1.0, 1.0))
	if input_vector.length_squared() > 0.001:
		input_vector = input_vector.normalized()
		last_facing_dir = input_vector
		velocity = input_vector * speed
		if sprite != null and absf(input_vector.x) > 0.05:
			sprite.flip_h = input_vector.x < 0.0
	else:
		velocity = Vector2.ZERO

	move_and_slide()

	# Health regeneration
	if health_regen > 0.0 and health < max_health:
		health = minf(max_health, health + health_regen * delta)
		get_tree().call_group("ui", "update_health", health, max_health)


func add_weapon(weapon_instance: Node) -> void:
	if weapon_instance == null:
		return
	if "player" in weapon_instance:
		weapon_instance.player = self
	weapons_container.add_child(weapon_instance)
	if weapon_instance.has_method("update_stats"):
		weapon_instance.update_stats(self)
	elif weapon_instance is Weapon:
		weapon_instance.damage *= might
		weapon_instance.scale *= area
		weapon_instance.cooldown *= cooldown_mult
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_method("record_weapon_count") and weapons_container != null:
		var w_cnt := 0
		for w in weapons_container.get_children():
			if is_instance_valid(w) and not w.is_queued_for_deletion() and w is Weapon:
				w_cnt += 1
		gm.record_weapon_count(w_cnt)
	get_tree().call_group("ui", "update_loadout", self)


func update_all_weapons() -> void:
	if weapons_container == null:
		return
	for weapon in weapons_container.get_children():
		if is_instance_valid(weapon) and not weapon.is_queued_for_deletion():
			if "player" in weapon:
				weapon.player = self
			if weapon.has_method("update_stats"):
				weapon.update_stats(self)


func add_experience(xp_amount: float) -> void:
	if is_dead:
		return
	experience += xp_amount

	var main := get_tree().current_scene
	if main and main.has_method("register_experience_gain"):
		main.register_experience_gain(xp_amount)

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("xp", 0.10, 0.55)

	get_tree().call_group("ui", "update_experience", experience, exp_to_next_level)

	if experience >= exp_to_next_level:
		level_up()


func check_pending_level_up() -> void:
	if not is_dead and experience >= exp_to_next_level:
		level_up()


func level_up() -> void:
	if is_dead:
		return
	current_level += 1

	# Carry over overflow XP cleanly
	experience = maxf(0.0, experience - exp_to_next_level)
	exp_to_next_level = roundf(exp_to_next_level + 10.0 + 6.0 * current_level)

	# Full heal on level up
	health = max_health
	get_tree().call_group("ui", "update_health", health, max_health)
	get_tree().call_group("ui", "update_experience", experience, exp_to_next_level)

	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_method("record_run_level"):
		gm.record_run_level(current_level)

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("level_up", 0.03, 0.90)

	# Special new weapon reward every 10 levels (and also at level 5 so players experience multiple weapons sooner)
	if current_level % 10 == 0 or current_level == 5:
		get_tree().call_group("ui", "show_special_reward_panel", current_level)
	else:
		get_tree().call_group("ui", "show_level_up_panel", current_level)


func take_damage(raw_amount: float) -> void:
	if is_dead or invuln_timer > 0.0:
		return

	var mitigated := maxf(1.0, float(raw_amount) - armor)
	health = maxf(0.0, health - mitigated)
	invuln_timer = 0.25

	if camera_shake and camera_shake.has_method("add_trauma"):
		camera_shake.add_trauma(0.45)

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("player_hurt", 0.08, 0.85)

	# Visual hit flash
	if sprite != null:
		if _damage_tween and _damage_tween.is_valid():
			_damage_tween.kill()
		sprite.modulate = Color(1.0, 0.35, 0.35, 1.0)
		_damage_tween = create_tween()
		_damage_tween.tween_property(sprite, "modulate", Color.WHITE, 0.20)

	get_tree().call_group("ui", "update_health", health, max_health)

	if health <= 0.0:
		die()


func die() -> void:
	if is_dead:
		return
	is_dead = true
	velocity = Vector2.ZERO
	player_died.emit()

	var main := get_tree().current_scene
	if main and main.has_method("_on_player_died"):
		main._on_player_died()
	else:
		get_tree().paused = false
		get_tree().reload_current_scene()


func apply_upgrade(upgrade_name: String) -> void:
	if upgrade_name.begins_with("passive_"):
		apply_passive(upgrade_name)
		return

	match upgrade_name:
		"player_speed":
			speed += 25.0
		"max_health":
			max_health += 20.0
			health = minf(max_health, health + 20.0)
			get_tree().call_group("ui", "update_health", health, max_health)
		"health_regen":
			health_regen += 1.0
		"pickup_range":
			pickup_range += 25.0
		_:
			for weapon in weapons_container.get_children():
				if is_instance_valid(weapon) and not weapon.is_queued_for_deletion():
					if weapon.has_method("apply_upgrade"):
						weapon.apply_upgrade(upgrade_name)
					elif weapon is Weapon:
						weapon.level += 1
						if upgrade_name == "projectile_damage":
							weapon.damage += 5.0
						elif upgrade_name == "attack_speed":
							weapon.cooldown = maxf(0.12, weapon.cooldown * 0.9)

	get_tree().call_group("ui", "update_loadout", self)


func apply_passive(passive_id: String) -> void:
	if passive_id not in passives:
		passives[passive_id] = 0
	passives[passive_id] += 1

	match passive_id:
		"passive_might":
			might += 0.12
		"passive_haste":
			cooldown_mult = maxf(0.25, cooldown_mult * 0.90)
		"passive_armor":
			armor += 2.0
		"passive_area":
			area += 0.12
		"passive_velocity":
			speed_mult += 0.12
		"passive_multishot":
			amount += 1
		"passive_regen":
			health_regen += 0.75
		"passive_luck":
			luck += 0.15

	update_all_weapons()
	get_tree().call_group("ui", "update_loadout", self)


func get_luck() -> float:
	return luck
