extends Node
## Global game state, species/treat catalogs, colony economy, and save persistence for Ant Box.

signal state_changed
signal settings_changed

const SAVE_PATH := "user://ant_box_save.json"

# Settings
var sound_enabled: bool = true
var sfx_volume: float = 0.80
var auto_waves: bool = false
var show_all_bubbles: bool = false
var sim_speed: float = 1.0

# Current / persistent colony progression
var nectar: int = 120
var current_wave: int = 0
var highest_wave: int = 0
var total_ants_summoned: int = 0
var total_ants_lost: int = 0
var total_bugs_defeated: int = 0
var total_treats_dropped: int = 0
var bugs_defeated_by_type: Dictionary = {}

const ANT_NAMES: PackedStringArray = [
	"Pip", "Bramble", "Crumb", "Clover", "Chomp", "Nibble", "Sprout", "Pebble",
	"Maple", "Twig", "Cinder", "Honey", "Mochi", "Ziggy", "Fern", "Acorn",
	"Saffron", "Pesto", "Truffle", "Rusty", "Biscuit", "Hazel", "Wiggle", "Bumble",
	"Pepper", "Nutmeg", "Midge", "Spark", "Olive", "Raisin", "Poppy", "Dandelion",
	"Beetle", "Cinnamon", "Fennel", "Scurry", "Tango", "Gingersnap", "Mallow", "Sorrel"
]

const ANT_TYPES: Array[Dictionary] = [
	{
		"id": "worker",
		"name": "Worker Ant",
		"short": "Worker",
		"cost": 15,
		"max_hp": 42.0,
		"damage": 7.5,
		"attack_cd": 0.68,
		"attack_range": 24.0,
		"speed": 96.0,
		"radius": 10.5,
		"color": Color("#8A3D22"),
		"accent": Color("#C96F44"),
		"role": "Forages treats for bonus Nectar & swarms bugs.",
		"forage_bonus": 8,
		"acid_ranged": false,
		"burn_dps": 0.0,
		"inspire_aura": false,
		"hunger_rate": 1.15,
		"energy_rate": 0.92,
		"fun_rate": 1.05
	},
	{
		"id": "soldier",
		"name": "Soldier Ant",
		"short": "Soldier",
		"cost": 35,
		"max_hp": 96.0,
		"damage": 15.0,
		"attack_cd": 0.78,
		"attack_range": 27.0,
		"speed": 84.0,
		"radius": 13.0,
		"color": Color("#5C1919"),
		"accent": Color("#B8322A"),
		"role": "Heavy mandibles & thick chitin. Anchors the frontline.",
		"forage_bonus": 4,
		"acid_ranged": false,
		"burn_dps": 0.0,
		"inspire_aura": false,
		"hunger_rate": 1.25,
		"energy_rate": 1.08,
		"fun_rate": 1.0
	},
	{
		"id": "fire",
		"name": "Fire Ant",
		"short": "Fire",
		"cost": 45,
		"max_hp": 58.0,
		"damage": 11.5,
		"attack_cd": 0.45,
		"attack_range": 24.0,
		"speed": 124.0,
		"radius": 11.0,
		"color": Color("#D9381E"),
		"accent": Color("#FF9D3B"),
		"role": "Blazing fast bites apply burn damage. Gets bored quickly!",
		"forage_bonus": 5,
		"acid_ranged": false,
		"burn_dps": 5.5,
		"inspire_aura": false,
		"hunger_rate": 1.32,
		"energy_rate": 1.18,
		"fun_rate": 1.48
	},
	{
		"id": "acid",
		"name": "Acid Spitter",
		"short": "Acid",
		"cost": 55,
		"max_hp": 54.0,
		"damage": 13.0,
		"attack_cd": 0.95,
		"attack_range": 135.0,
		"speed": 88.0,
		"radius": 11.5,
		"color": Color("#2E6B38"),
		"accent": Color("#79F25A"),
		"role": "Launches glowing formic acid that softens beetle armor.",
		"forage_bonus": 6,
		"acid_ranged": true,
		"burn_dps": 0.0,
		"inspire_aura": false,
		"hunger_rate": 1.10,
		"energy_rate": 1.02,
		"fun_rate": 1.10
	},
	{
		"id": "royal",
		"name": "Royal Guard",
		"short": "Royal",
		"cost": 95,
		"max_hp": 175.0,
		"damage": 24.0,
		"attack_cd": 0.85,
		"attack_range": 31.0,
		"speed": 90.0,
		"radius": 15.0,
		"color": Color("#3B2818"),
		"accent": Color("#F5C443"),
		"role": "Golden champion! Heavy stun chomps & boosts nearby ant morale.",
		"forage_bonus": 10,
		"acid_ranged": false,
		"burn_dps": 0.0,
		"inspire_aura": true,
		"hunger_rate": 1.35,
		"energy_rate": 0.85,
		"fun_rate": 0.85
	}
]

const TREAT_TYPES: Array[Dictionary] = [
	{
		"id": "flower",
		"name": "Wildflower",
		"short": "Flower",
		"cost": 8,
		"bites": 7,
		"hunger": 14.0,
		"energy": 24.0,
		"fun": 46.0,
		"heal": 14.0,
		"aura_radius": 115.0,
		"color": Color("#FF7CA3"),
		"accent": Color("#FFE066"),
		"desc": "Cures Boredom in a fragrant aura & perks up tired ants!"
	},
	{
		"id": "cookie",
		"name": "Cookie Crumb",
		"short": "Snack",
		"cost": 6,
		"bites": 6,
		"hunger": 48.0,
		"energy": 14.0,
		"fun": 12.0,
		"heal": 22.0,
		"aura_radius": 95.0,
		"color": Color("#D99A4E"),
		"accent": Color("#5E361E"),
		"desc": "Crunchy food snack that fills Hungry tummies & heals bites."
	},
	{
		"id": "honey",
		"name": "Honeycomb",
		"short": "Honey",
		"cost": 14,
		"bites": 8,
		"hunger": 36.0,
		"energy": 56.0,
		"fun": 24.0,
		"heal": 26.0,
		"aura_radius": 110.0,
		"color": Color("#F5B727"),
		"accent": Color("#FFF0A6"),
		"desc": "Wakes Tired ants instantly with a sweet Sugar-Rush speed boost!"
	},
	{
		"id": "berry",
		"name": "Juicy Berry",
		"short": "Berry",
		"cost": 18,
		"bites": 10,
		"hunger": 42.0,
		"energy": 28.0,
		"fun": 32.0,
		"heal": 48.0,
		"aura_radius": 120.0,
		"color": Color("#E03A5B"),
		"accent": Color("#76C84D"),
		"desc": "Plump berry feast — big mid-battle healing & all-around care!"
	}
]

const BUG_TYPES: Array[Dictionary] = [
	{
		"id": "cockroach",
		"name": "Cockroach",
		"short": "Roach",
		"max_hp": 190.0,
		"damage": 14.0,
		"attack_cd": 0.95,
		"speed": 88.0,
		"radius": 24.0,
		"armor": 0.08,
		"reward": 48,
		"threat": 1,
		"color": Color("#6E381B"),
		"accent": Color("#A86032"),
		"desc": "Skittering pest! Snaps at ants and tries to steal dropped snacks."
	},
	{
		"id": "centipede",
		"name": "Giant Centipede",
		"short": "Centipede",
		"max_hp": 310.0,
		"damage": 21.0,
		"attack_cd": 0.85,
		"speed": 94.0,
		"radius": 25.0,
		"armor": 0.12,
		"reward": 78,
		"threat": 2,
		"color": Color("#8B2323"),
		"accent": Color("#F2A03D"),
		"desc": "Undulating multi-legged hunter with sweeping venomous pincer lunges."
	},
	{
		"id": "beetle",
		"name": "Horned Beetle",
		"short": "Beetle",
		"max_hp": 460.0,
		"damage": 28.0,
		"attack_cd": 1.30,
		"speed": 64.0,
		"radius": 31.0,
		"armor": 0.36,
		"reward": 110,
		"threat": 3,
		"color": Color("#242942"),
		"accent": Color("#5A78C4"),
		"desc": "Armored rhinoceros tank! Charges across the box flinging ants back."
	},
	{
		"id": "mantis",
		"name": "Praying Mantis",
		"short": "Mantis",
		"max_hp": 350.0,
		"damage": 34.0,
		"attack_cd": 1.05,
		"speed": 78.0,
		"radius": 28.0,
		"armor": 0.10,
		"reward": 125,
		"threat": 3,
		"color": Color("#468C3B"),
		"accent": Color("#A9E86B"),
		"desc": "Lethal scythe-armed ambush stalker capable of cleaving multiple ants."
	},
	{
		"id": "spider",
		"name": "Wolf Spider",
		"short": "Spider",
		"max_hp": 410.0,
		"damage": 25.0,
		"attack_cd": 0.90,
		"speed": 102.0,
		"radius": 29.0,
		"armor": 0.14,
		"reward": 140,
		"threat": 4,
		"color": Color("#3D322E"),
		"accent": Color("#B87B51"),
		"desc": "Eight-legged leaper that pounces on isolated ants with silk slows."
	},
	{
		"id": "goliath",
		"name": "Stag Goliath",
		"short": "BOSS",
		"max_hp": 860.0,
		"damage": 40.0,
		"attack_cd": 1.35,
		"speed": 58.0,
		"radius": 38.0,
		"armor": 0.32,
		"reward": 260,
		"threat": 5,
		"color": Color("#2E1914"),
		"accent": Color("#F0B83C"),
		"desc": "Colossal golden-jawed boss beetle! Unleashes sand shockwaves."
	}
]


func _ready() -> void:
	load_data()


func get_ant_def(type_id: String) -> Dictionary:
	for d in ANT_TYPES:
		if String(d["id"]) == type_id:
			return d
	return ANT_TYPES[0]


func get_treat_def(type_id: String) -> Dictionary:
	for d in TREAT_TYPES:
		if String(d["id"]) == type_id:
			return d
	return TREAT_TYPES[0]


func get_bug_def(type_id: String) -> Dictionary:
	for d in BUG_TYPES:
		if String(d["id"]) == type_id:
			return d
	return BUG_TYPES[0]


func random_ant_name() -> String:
	return ANT_NAMES[randi() % ANT_NAMES.size()]


func add_nectar(amount: int) -> void:
	nectar = maxi(0, nectar + amount)
	state_changed.emit()


func spend_nectar(amount: int) -> bool:
	if nectar < amount:
		return false
	nectar -= amount
	state_changed.emit()
	return true


func record_ant_summoned() -> void:
	total_ants_summoned += 1
	state_changed.emit()


func record_ant_lost() -> void:
	total_ants_lost += 1
	state_changed.emit()


func record_treat_dropped() -> void:
	total_treats_dropped += 1
	state_changed.emit()


func record_bug_defeated(bug_id: String) -> void:
	total_bugs_defeated += 1
	var prev: int = int(bugs_defeated_by_type.get(bug_id, 0))
	bugs_defeated_by_type[bug_id] = prev + 1
	save_data()
	state_changed.emit()


func set_wave(wave_num: int) -> void:
	current_wave = wave_num
	if wave_num > highest_wave:
		highest_wave = wave_num
	save_data()
	state_changed.emit()


func reset_colony_session() -> void:
	nectar = 125
	current_wave = 0
	save_data()
	state_changed.emit()


func save_data() -> void:
	var payload := {
		"sound_enabled": sound_enabled,
		"sfx_volume": sfx_volume,
		"auto_waves": auto_waves,
		"show_all_bubbles": show_all_bubbles,
		"sim_speed": sim_speed,
		"nectar": nectar,
		"current_wave": current_wave,
		"highest_wave": highest_wave,
		"total_ants_summoned": total_ants_summoned,
		"total_ants_lost": total_ants_lost,
		"total_bugs_defeated": total_bugs_defeated,
		"total_treats_dropped": total_treats_dropped,
		"bugs_defeated_by_type": bugs_defeated_by_type
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()


func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var txt: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	sound_enabled = bool(d.get("sound_enabled", sound_enabled))
	sfx_volume = clampf(float(d.get("sfx_volume", sfx_volume)), 0.0, 1.0)
	auto_waves = bool(d.get("auto_waves", auto_waves))
	show_all_bubbles = bool(d.get("show_all_bubbles", show_all_bubbles))
	sim_speed = clampf(float(d.get("sim_speed", sim_speed)), 0.5, 2.0)
	nectar = maxi(40, int(d.get("nectar", nectar)))
	current_wave = maxi(0, int(d.get("current_wave", current_wave)))
	highest_wave = maxi(0, int(d.get("highest_wave", highest_wave)))
	total_ants_summoned = maxi(0, int(d.get("total_ants_summoned", total_ants_summoned)))
	total_ants_lost = maxi(0, int(d.get("total_ants_lost", total_ants_lost)))
	total_bugs_defeated = maxi(0, int(d.get("total_bugs_defeated", total_bugs_defeated)))
	total_treats_dropped = maxi(0, int(d.get("total_treats_dropped", total_treats_dropped)))
	var by_type: Variant = d.get("bugs_defeated_by_type", {})
	if typeof(by_type) == TYPE_DICTIONARY:
		bugs_defeated_by_type = (by_type as Dictionary).duplicate()
