class_name FpsEnemyData
extends Resource
## Inspector-configurable enemy archetype & image slot (1 of 10).
## Swap `sprite_texture` in the Inspector OR upload any custom image in-game!

enum Archetype {
	SCOUT = 0,       # Balanced shooter/pursuer
	RUSHER = 1,      # Fast melee/close-range charger
	STRAFER = 2,     # Agile side-strafing rapid plasma shooter
	BRUISER = 3,     # Armored high-HP mid-range sentinel
	CRYO = 4,        # Fast frost-bolt sniper that briefly chills player
	TANK = 5,        # Slow colossal toxic juggernaut firing spread bolts
	BOMBER = 6,      # Hurls explosive high-arc/AoE magma fireballs
	DUELIST = 7,     # Fires crisp 3-round burst & darts sideways
	EYE_SNIPER = 8,  # Hovering long-range high-velocity cosmic beam shooter
	OVERLORD = 9,    # Multi-phase final boss with radial barrages & dashes
}

@export var slot_index: int = 0
@export var enemy_name: String = "Scrap Drone"
@export var role_tag: String = "SCOUT"
@export var archetype: Archetype = Archetype.SCOUT
@export var intro_level: int = 1
@export var sprite_texture: Texture2D
@export var default_image_path: String = "res://assets/enemies/enemy_01.png"
@export var accent_color: Color = Color("#FF8833")
@export var projectile_color: Color = Color("#FF9933")

@export_group("Stats")
@export var max_hp: float = 55.0
@export var move_speed: float = 4.2
@export var attack_damage: float = 9.0
@export var fire_interval: float = 1.65
@export var projectile_speed: float = 15.0
@export var preferred_range: float = 9.0
@export var melee_only: bool = false
@export var hovering: bool = false
@export var sprite_height: float = 2.05
@export var score_value: int = 120
