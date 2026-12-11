class_name BugEntity
extends RefCounted
## Giant intruder bugs that invade the Ant Box:
## Cockroach, Giant Centipede (multi-segment undulating spine), Horned Beetle (charging tank),
## Praying Mantis (cleaving scythes), Wolf Spider (leaping silk ambush), and Stag Goliath Boss.

var uid: int = 0
var type_id: String = "cockroach"
var bug_name: String = "Cockroach"

var pos: Vector2 = Vector2.ZERO
var vel: Vector2 = Vector2.ZERO
var facing: float = PI
var leg_phase: float = 0.0
var hop_z: float = 0.0
var hop_vz: float = 0.0

var hp: float = 190.0
var max_hp: float = 190.0
var damage: float = 14.0
var attack_cd: float = 0.95
var attack_timer: float = 0.4
var speed: float = 88.0
var radius: float = 24.0
var armor: float = 0.08
var reward: int = 48
var threat: int = 1
var body_color: Color = Color("#6E381B")
var accent_color: Color = Color("#A86032")

# Status effects & animation
var burn_timer: float = 0.0
var burn_dps: float = 0.0
var acid_timer: float = 0.0
var stun_timer: float = 0.0
var hit_flash: float = 0.0
var attack_anim: float = 0.0
var alive: bool = true

# Special skill state
var special_cd: float = 4.0
var telegraph_timer: float = 0.0
var telegraph_kind: String = ""
var charge_dir: Vector2 = Vector2.ZERO
var charge_timer: float = 0.0
var shockwave_anim: float = 0.0
var wander_target: Vector2 = Vector2.ZERO
var wander_timer: float = 0.0

# Multi-segment spine for Giant Centipede
var segments: Array[Vector2] = []


static func create(id_num: int, species_id: String, spawn_pos: Vector2, wave_scale: float = 1.0) -> BugEntity:
	var b := BugEntity.new()
	var def: Dictionary = GameState.get_bug_def(species_id)
	b.uid = id_num
	b.type_id = String(def["id"])
	b.bug_name = String(def["name"])
	b.pos = spawn_pos
	b.facing = randf_range(0.0, TAU)
	b.leg_phase = randf_range(0.0, TAU)

	b.max_hp = float(def["max_hp"]) * wave_scale
	b.hp = b.max_hp
	b.damage = float(def["damage"]) * (0.85 + 0.15 * wave_scale)
	b.attack_cd = float(def["attack_cd"])
	b.speed = float(def["speed"])
	b.radius = float(def["radius"])
	b.armor = float(def["armor"])
	b.reward = int(round(float(def["reward"]) * (0.82 + 0.18 * wave_scale)))
	b.threat = int(def["threat"])
	b.body_color = def["color"]
	b.accent_color = def["accent"]
	b.special_cd = randf_range(2.6, 4.5)

	if b.type_id == "centipede":
		var seg_count: int = 8
		for i in range(seg_count):
			b.segments.append(spawn_pos + Vector2(float(i + 1) * 16.0, 0.0))

	return b


func take_damage(raw_dmg: float, from_acid: bool = false, burn_amount: float = 0.0) -> float:
	if not alive:
		return 0.0
	if from_acid:
		acid_timer = maxf(acid_timer, 5.5)
	if burn_amount > 0.0:
		burn_timer = maxf(burn_timer, 3.4)
		burn_dps = maxf(burn_dps, burn_amount)

	var eff_armor: float = armor * (0.30 if acid_timer > 0.0 else 1.0)
	var final_dmg: float = maxf(1.5, raw_dmg * (1.0 - eff_armor))
	hp -= final_dmg
	hit_flash = 1.0
	if hp <= 0.0:
		hp = 0.0
		alive = false
	return final_dmg


func update_segments(dt: float) -> void:
	if segments.is_empty():
		return
	var spacing: float = 15.5
	var prev: Vector2 = pos
	for i in range(segments.size()):
		var cur: Vector2 = segments[i]
		var diff: Vector2 = cur - prev
		var dist: float = diff.length()
		if dist > 0.001:
			var target_pos: Vector2 = prev + (diff / dist) * spacing
			# Subtle serpentine sway perpendicular to body axis
			var perp: Vector2 = Vector2(-diff.y, diff.x) / dist
			var sway: float = sin(leg_phase * 0.9 - float(i) * 0.72) * 1.4
			cur = cur.lerp(target_pos + perp * sway, minf(1.0, dt * 24.0))
			# Keep spacing taut
			var post_diff: Vector2 = cur - prev
			var post_d: float = post_diff.length()
			if post_d > 0.001:
				cur = prev + (post_diff / post_d) * spacing
		segments[i] = cur
		prev = cur
