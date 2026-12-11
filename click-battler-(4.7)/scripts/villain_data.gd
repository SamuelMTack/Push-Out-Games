class_name VillainData
extends Resource
## Configuration for a single Villain slot inside BattlerPackConfig.
## You can drag any Texture2D directly into villain_texture in the Godot Inspector,
## or customize enemy images live inside the game's Enemy Image Studio!

@export var villain_id: String = "villain_01"
@export var villain_name: String = "Kurogane Ronin"
@export var villain_title: String = "Cyber-Oni Blademaster"
@export var archetype_desc: String = "Balanced sword strikes & sharp counter duels."
@export var villain_texture: Texture2D
@export var default_image_path: String = "res://assets/enemies/villain_01.png"

@export_group("Visual Theme")
@export var primary_color: Color = Color("#FF3B5C")
@export var secondary_color: Color = Color("#FF9E3D")
@export var arena_tint_top: Color = Color("#1B0816")
@export var arena_tint_bottom: Color = Color("#080B18")

@export_group("Combat Profile")
@export_range(80.0, 2000.0, 10.0) var base_hp: float = 260.0
@export_range(6.0, 60.0, 1.0) var attack_damage: float = 16.0
@export_range(0.65, 1.45, 0.05) var tempo_mult: float = 1.0
@export_range(0.20, 0.70, 0.05) var block_ratio: float = 0.40
@export_range(1, 4, 1) var max_flurry_hits: int = 2
@export var is_boss: bool = false
