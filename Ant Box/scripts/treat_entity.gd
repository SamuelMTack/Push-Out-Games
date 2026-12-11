class_name TreatEntity
extends RefCounted
## Droppable flowers, snacks, honeycombs, berries, and defeated-bug protein feasts
## inside the Ant Box terrarium.

var uid: int = 0
var type_id: String = "cookie"
var treat_name: String = "Cookie Crumb"

var pos: Vector2 = Vector2.ZERO
var drop_z: float = 55.0
var drop_vz: float = 0.0
var bites_left: int = 6
var max_bites: int = 6

var hunger_gain: float = 45.0
var energy_gain: float = 14.0
var fun_gain: float = 12.0
var heal_gain: float = 20.0
var aura_radius: float = 95.0
var color: Color = Color("#D99A4E")
var accent: Color = Color("#5E361E")

var variant: int = 0
var rotation_angle: float = 0.0
var wobble: float = 0.0
var aroma_phase: float = 0.0
var alive: bool = true


static func create(id_num: int, kind_id: String, drop_pos: Vector2) -> TreatEntity:
	var t := TreatEntity.new()
	t.uid = id_num
	t.pos = drop_pos
	t.drop_z = randf_range(44.0, 68.0)
	t.drop_vz = 28.0
	t.variant = randi() % 4
	t.rotation_angle = randf_range(0.0, TAU)
	t.aroma_phase = randf_range(0.0, TAU)

	if kind_id == "bug_meat":
		t.type_id = "bug_meat"
		t.treat_name = "Bug Feast"
		t.max_bites = 7
		t.bites_left = 7
		t.hunger_gain = 52.0
		t.energy_gain = 22.0
		t.fun_gain = 20.0
		t.heal_gain = 30.0
		t.aura_radius = 105.0
		t.color = Color("#8BD973")
		t.accent = Color("#EBF59E")
		t.drop_z = 22.0
		t.drop_vz = randf_range(95.0, 145.0)
		return t

	var def: Dictionary = GameState.get_treat_def(kind_id)
	t.type_id = String(def["id"])
	t.treat_name = String(def["name"])
	t.max_bites = int(def["bites"])
	t.bites_left = t.max_bites
	t.hunger_gain = float(def["hunger"])
	t.energy_gain = float(def["energy"])
	t.fun_gain = float(def["fun"])
	t.heal_gain = float(def["heal"])
	t.aura_radius = float(def["aura_radius"])
	t.color = def["color"]
	t.accent = def["accent"]
	return t


func update(dt: float) -> void:
	aroma_phase += dt * 2.2
	if wobble > 0.0:
		wobble = maxf(0.0, wobble - dt * 5.0)
	if drop_z > 0.0 or drop_vz != 0.0:
		drop_z += drop_vz * dt
		drop_vz -= 520.0 * dt
		if drop_z <= 0.0:
			drop_z = 0.0
			if absf(drop_vz) > 75.0:
				drop_vz = -drop_vz * 0.36
				wobble = 0.9
			else:
				drop_vz = 0.0


func is_landed() -> bool:
	return drop_z <= 2.0


func is_flower() -> bool:
	return type_id == "flower"


func take_bite() -> bool:
	if not alive or bites_left <= 0:
		return false
	bites_left -= 1
	wobble = 1.0
	if bites_left <= 0:
		alive = false
	return true
