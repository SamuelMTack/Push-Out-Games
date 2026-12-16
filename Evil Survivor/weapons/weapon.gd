extends Node2D
class_name Weapon

@export var weapon_name: String = "Weapon"
@export var weapon_id: String = ""
@export var is_evolved: bool = false
@export var icon: Texture2D
@export var damage: float = 10.0
@export var cooldown: float = 1.0
@export var level: int = 1
@export var crit_chance: float = 0.05
@export var crit_multiplier: float = 2.0

var current_cooldown: float = 0.0
var player: CharacterBody2D

var _base_initialized: bool = false
var _base_damage: float = 10.0
var _base_cooldown: float = 1.0
var _base_scale: Vector2 = Vector2.ONE
var _base_speed: float = 0.0


func _ready() -> void:
	_init_base_stats()
	_resolve_player()
	if weapon_id == "":
		weapon_id = _infer_weapon_id()


func _init_base_stats() -> void:
	if _base_initialized:
		return
	_base_initialized = true
	_base_damage = damage
	_base_cooldown = cooldown
	_base_scale = scale
	if "speed" in self:
		_base_speed = float(self.get("speed"))
	elif "projectile_speed" in self:
		_base_speed = float(self.get("projectile_speed"))


func _infer_weapon_id() -> String:
	var n := name.to_lower()
	if "evolved" in n:
		is_evolved = true
	if "wand" in n:
		return "weapon_wand"
	if "sword" in n:
		return "weapon_sword"
	if "bomb" in n:
		return "weapon_bomb"
	if "boomerang" in n:
		return "weapon_boomerang"
	if "orbit" in n:
		return "weapon_orbit"
	if "knife" in n:
		return "weapon_knife"
	if "axe" in n:
		return "weapon_axe"
	if "garlic" in n:
		return "weapon_garlic"
	if "lightning" in n:
		return "weapon_lightning"
	if "holywater" in n or "holy_water" in n:
		return "weapon_holy_water"
	return "weapon_" + n


func _resolve_player() -> CharacterBody2D:
	if is_instance_valid(player):
		return player
	var p := get_parent()
	while p != null:
		if p is CharacterBody2D and p.is_in_group("player"):
			player = p
			return player
		p = p.get_parent()
	if is_inside_tree():
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty() and players[0] is CharacterBody2D:
			player = players[0]
	return player


func _process(delta: float) -> void:
	if cooldown <= 0.0:
		return
	if current_cooldown > 0.0:
		current_cooldown -= delta
	else:
		attack()


func attack() -> void:
	current_cooldown = maxf(0.08, cooldown)


func upgrade() -> void:
	_init_base_stats()
	level += 1
	_base_damage *= 1.18
	if _base_cooldown > 0.0:
		_base_cooldown = maxf(0.10, _base_cooldown * 0.92)
	update_stats(_resolve_player())


func get_all_targets() -> Array:
	var targets: Array = []
	if not is_inside_tree():
		return targets
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.is_queued_for_deletion():
			if "is_dead" in e and e.is_dead:
				continue
			targets.append(e)
	for b in get_tree().get_nodes_in_group("breakables"):
		if is_instance_valid(b) and not b.is_queued_for_deletion():
			targets.append(b)
	return targets


func get_nearest_enemy() -> Node2D:
	var targets := get_all_targets()
	if targets.is_empty():
		return null

	var nearest: Node2D = targets[0]
	var min_dist_sq := global_position.distance_squared_to(nearest.global_position)
	for t in targets:
		var d_sq := global_position.distance_squared_to(t.global_position)
		if d_sq < min_dist_sq:
			min_dist_sq = d_sq
			nearest = t
	return nearest


func get_player_facing() -> Vector2:
	var p := _resolve_player()
	if is_instance_valid(p):
		if "velocity" in p and p.velocity.length_squared() > 1.0:
			return p.velocity.normalized()
		if "last_facing_dir" in p and p.last_facing_dir.length_squared() > 0.01:
			return p.last_facing_dir.normalized()
	return Vector2.RIGHT


func get_effective_amount(base_count: int = 1) -> int:
	var p := _resolve_player()
	var bonus := int(p.amount) if is_instance_valid(p) and "amount" in p else 0
	return maxi(1, base_count + bonus)


func get_effective_area() -> float:
	var p := _resolve_player()
	return float(p.area) if is_instance_valid(p) and "area" in p else 1.0


func get_effective_speed_mult() -> float:
	var p := _resolve_player()
	return float(p.speed_mult) if is_instance_valid(p) and "speed_mult" in p else 1.0


func roll_damage() -> Dictionary:
	var is_crit := randf() < get_crit_chance()
	var final_dmg := damage * (crit_multiplier if is_crit else 1.0)
	return {"damage": final_dmg, "is_crit": is_crit}


func deal_damage_to(body: Node, dmg_override: float = -1.0) -> bool:
	if not is_instance_valid(body) or body.is_in_group("player"):
		return false
	if not (body.is_in_group("enemies") or body.is_in_group("breakables")):
		return false
	if not body.has_method("take_damage"):
		return false
	var roll := roll_damage()
	var dmg: float = float(roll["damage"]) if dmg_override < 0.0 else dmg_override
	var is_crit: bool = bool(roll["is_crit"]) if dmg_override < 0.0 else false
	if body.is_in_group("enemies"):
		body.take_damage(dmg, is_crit)
	else:
		body.take_damage(dmg)
	return true


func apply_upgrade(upgrade_name: String) -> void:
	_init_base_stats()
	match upgrade_name:
		"projectile_damage":
			level += 1
			_base_damage += 5.0
		"attack_speed":
			level += 1
			if _base_cooldown > 0.0:
				_base_cooldown = maxf(0.10, _base_cooldown * 0.90)
		"projectile_size":
			level += 1
			_base_scale *= 1.12
		"projectile_speed":
			level += 1
			if _base_speed > 0.0:
				_base_speed += 75.0
		"projectile_count":
			level += 1
	update_stats(_resolve_player())


func update_stats(player_ref) -> void:
	_init_base_stats()
	if is_instance_valid(player_ref):
		player = player_ref
	var p := _resolve_player()
	if not is_instance_valid(p):
		return

	damage = _base_damage * p.might
	if _base_cooldown > 0.0:
		cooldown = maxf(0.08, _base_cooldown * p.cooldown_mult)
	scale = _base_scale * p.area

	if "speed" in self and _base_speed > 0.0:
		self.set("speed", _base_speed * p.speed_mult)
	elif "projectile_speed" in self and _base_speed > 0.0:
		self.set("projectile_speed", _base_speed * p.speed_mult)


func get_crit_chance() -> float:
	var p := _resolve_player()
	if is_instance_valid(p):
		return clampf(crit_chance * p.get_luck(), 0.0, 0.75)
	return crit_chance


func get_crit_multiplier() -> float:
	return crit_multiplier
