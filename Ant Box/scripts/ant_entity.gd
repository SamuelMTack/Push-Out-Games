class_name AntEntity
extends RefCounted
## Individual Tamagotchi-like Ant with live needs (Hunger, Energy, Fun),
## expressive thought bubbles, foraging/napping AI, and swarm combat.

var uid: int = 0
var ant_name: String = "Pip"
var type_id: String = "worker"

var pos: Vector2 = Vector2.ZERO
var vel: Vector2 = Vector2.ZERO
var knockback_vel: Vector2 = Vector2.ZERO
var facing: float = 0.0
var leg_phase: float = 0.0
var hop_z: float = 0.0
var hop_vz: float = 0.0

var hp: float = 42.0
var max_hp: float = 42.0
var damage: float = 7.5
var attack_cd: float = 0.68
var attack_timer: float = 0.0
var attack_range: float = 24.0
var speed: float = 96.0
var radius: float = 10.5
var body_color: Color = Color("#8A3D22")
var accent_color: Color = Color("#C96F44")

var forage_bonus: int = 8
var acid_ranged: bool = false
var burn_dps: float = 0.0
var inspire_aura: bool = false

# Tamagotchi needs (0..100)
var hunger: float = 82.0
var energy: float = 88.0
var fun: float = 76.0
var hunger_rate: float = 1.0
var energy_rate: float = 1.0
var fun_rate: float = 1.0

var is_napping: bool = false
var sugar_rush_timer: float = 0.0
var slow_timer: float = 0.0
var hit_flash: float = 0.0
var lunge_anim: float = 0.0
var pet_heart_timer: float = 0.0

var kills: int = 0
var snacks_eaten: int = 0
var age_sec: float = 0.0
var alive: bool = true

# AI navigation
var wander_target: Vector2 = Vector2.ZERO
var wander_timer: float = 0.0
var eat_cooldown: float = 0.0

# Expressive Thought Bubble
var react_kind: String = ""
var react_text: String = ""
var react_timer: float = 0.0
var bubble_phase: float = 0.0


static func create(id_num: int, caste_id: String, spawn_pos: Vector2) -> AntEntity:
	var ant := AntEntity.new()
	var def: Dictionary = GameState.get_ant_def(caste_id)
	ant.uid = id_num
	ant.ant_name = GameState.random_ant_name()
	ant.type_id = String(def["id"])
	ant.pos = spawn_pos
	ant.facing = randf_range(0.0, TAU)
	ant.leg_phase = randf_range(0.0, TAU)
	ant.bubble_phase = randf_range(0.0, TAU)

	ant.max_hp = float(def["max_hp"])
	ant.hp = ant.max_hp
	ant.damage = float(def["damage"])
	ant.attack_cd = float(def["attack_cd"])
	ant.attack_range = float(def["attack_range"])
	ant.speed = float(def["speed"])
	ant.radius = float(def["radius"])
	ant.body_color = def["color"]
	ant.accent_color = def["accent"]
	ant.forage_bonus = int(def["forage_bonus"])
	ant.acid_ranged = bool(def["acid_ranged"])
	ant.burn_dps = float(def["burn_dps"])
	ant.inspire_aura = bool(def["inspire_aura"])
	ant.hunger_rate = float(def["hunger_rate"])
	ant.energy_rate = float(def["energy_rate"])
	ant.fun_rate = float(def["fun_rate"])

	# Slight personality variance so ants naturally stagger their thought bubbles!
	ant.hunger = randf_range(58.0, 92.0)
	ant.energy = randf_range(64.0, 96.0)
	ant.fun = randf_range(52.0, 88.0)
	ant.hop_vz = randf_range(85.0, 125.0)
	return ant


func is_happy() -> bool:
	return hunger >= 62.0 and energy >= 62.0 and fun >= 62.0


func is_hungry() -> bool:
	return hunger < 38.0


func is_tired() -> bool:
	return energy < 32.0


func is_bored() -> bool:
	return fun < 36.0


func set_reaction(kind: String, text_val: String, dur: float = 2.0) -> void:
	react_kind = kind
	react_text = text_val
	react_timer = dur


func pet() -> void:
	fun = minf(100.0, fun + 26.0)
	energy = minf(100.0, energy + 8.0)
	hp = minf(max_hp, hp + max_hp * 0.12)
	is_napping = false
	hop_vz = 115.0
	pet_heart_timer = 1.4
	set_reaction("love", "Happy!", 2.2)


func get_effective_speed() -> float:
	var mult: float = 1.0
	if is_happy():
		mult *= 1.18
	if is_hungry():
		mult *= 0.80
	if is_tired():
		mult *= 0.68
	if sugar_rush_timer > 0.0:
		mult *= 1.38
	if slow_timer > 0.0:
		mult *= 0.45
	return speed * mult


func get_effective_damage() -> float:
	var mult: float = 1.0
	if is_happy():
		mult *= 1.24
	if is_hungry():
		mult *= 0.72
	if is_tired():
		mult *= 0.75
	if is_bored():
		mult *= 0.88
	if sugar_rush_timer > 0.0:
		mult *= 1.15
	return damage * mult


func get_effective_attack_cd() -> float:
	var mult: float = 1.0
	if is_happy():
		mult *= 0.82
	if sugar_rush_timer > 0.0:
		mult *= 0.78
	if is_tired():
		mult *= 1.25
	return attack_cd * mult


func get_mood_label() -> String:
	if is_napping:
		return "Napping (Zzz)"
	if hunger < 22.0:
		return "Starving!"
	if energy < 22.0:
		return "Exhausted"
	if is_hungry():
		return "Hungry"
	if is_tired():
		return "Tired"
	if is_bored():
		return "Bored"
	if sugar_rush_timer > 0.0:
		return "Sugar Rush!"
	if is_happy():
		return "Happy & Thriving"
	return "Content"


func get_active_bubble() -> Dictionary:
	# Priority 1: Explicit short-lived reaction (e.g. Yum!, <3, Ouch!, Attack!)
	if react_timer > 0.0 and react_kind != "":
		return {"kind": react_kind, "text": react_text, "priority": 3}

	# Priority 2: Napping Zzz
	if is_napping:
		return {"kind": "zzz", "text": "Zzz...", "priority": 2}

	# Priority 3: Urgent Tamagotchi need (lowest stat wins)
	var worst_kind: String = ""
	var worst_text: String = ""
	var worst_val: float = 999.0

	if is_hungry() and hunger < worst_val:
		worst_val = hunger
		worst_kind = "hungry"
		worst_text = "Hungry!" if hunger < 22.0 else "Hungry"
	if is_tired() and energy < worst_val:
		worst_val = energy
		worst_kind = "tired"
		worst_text = "Tired..." if energy < 20.0 else "Tired"
	if is_bored() and fun < worst_val:
		worst_val = fun
		worst_kind = "bored"
		worst_text = "Bored..."

	if worst_kind != "":
		return {"kind": worst_kind, "text": worst_text, "priority": 2 if worst_val < 24.0 else 1}

	# Priority 4: Occasional happy sparkle when thriving
	if is_happy() and sin(age_sec * 0.9 + bubble_phase) > 0.86:
		return {"kind": "happy", "text": "Happy!", "priority": 0}

	return {}


func update_needs(dt: float, in_combat: bool, near_flower: bool, near_royal: bool) -> void:
	age_sec += dt
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - dt * 4.5)
	if lunge_anim > 0.0:
		lunge_anim = maxf(0.0, lunge_anim - dt * 5.0)
	if react_timer > 0.0:
		react_timer = maxf(0.0, react_timer - dt)
	if pet_heart_timer > 0.0:
		pet_heart_timer = maxf(0.0, pet_heart_timer - dt)
	if sugar_rush_timer > 0.0:
		sugar_rush_timer = maxf(0.0, sugar_rush_timer - dt)
	if slow_timer > 0.0:
		slow_timer = maxf(0.0, slow_timer - dt)
	if attack_timer > 0.0:
		attack_timer = maxf(0.0, attack_timer - dt)
	if eat_cooldown > 0.0:
		eat_cooldown = maxf(0.0, eat_cooldown - dt)

	# Vertical hop physics
	if hop_z > 0.0 or hop_vz != 0.0:
		hop_z += hop_vz * dt
		hop_vz -= 440.0 * dt
		if hop_z <= 0.0:
			hop_z = 0.0
			hop_vz = 0.0

	# Hunger decay
	var h_decay: float = (1.65 if in_combat else 0.92) * hunger_rate
	if is_napping:
		h_decay *= 0.45
	hunger = maxf(0.0, hunger - h_decay * dt)

	# Energy decay / nap recovery
	if is_napping:
		energy = minf(100.0, energy + 14.5 * dt)
		hp = minf(max_hp, hp + max_hp * 0.035 * dt)
		if energy >= 86.0:
			is_napping = false
			set_reaction("happy", "Refreshed!", 1.8)
	else:
		var e_decay: float = (2.15 if in_combat else 0.72) * energy_rate
		if near_royal:
			e_decay *= 0.65
		energy = maxf(0.0, energy - e_decay * dt)

	# Fun / Boredom decay
	if in_combat:
		fun = minf(100.0, fun + 4.8 * dt)
	elif near_flower:
		fun = minf(100.0, fun + 9.5 * dt)
		energy = minf(100.0, energy + 2.4 * dt)
	elif not is_napping:
		var f_decay: float = 1.25 * fun_rate
		if near_royal:
			f_decay *= 0.55
		fun = maxf(0.0, fun - f_decay * dt)

	# Gentle passive regen when well-fed & happy
	if is_happy() and hp < max_hp:
		hp = minf(max_hp, hp + max_hp * 0.025 * dt)
