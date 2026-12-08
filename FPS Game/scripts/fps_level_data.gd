class_name FpsLevelData
extends Resource
## Inspector-configurable data for a single procedural FPS level (1..10).
## Supports swapping wall, accent, floor, and ceiling textures directly in Godot.

@export_group("Identity")
@export var level_number: int = 1
@export var level_title: String = "Industrial Hangar"
@export var theme_tag: String = "RUST & STEEL"
@export_multiline var briefing: String = "Clear riveted cargo bays and unlock the sector exit portal."
@export var accent_color: Color = Color("#FF9D2E")

@export_group("Biome Textures")
@export var wall_texture: Texture2D
@export var accent_texture: Texture2D
@export var floor_texture: Texture2D
@export var ceiling_texture: Texture2D
@export var wall_texture_path: String = "res://assets/textures/level_01/wall.png"
@export var accent_texture_path: String = "res://assets/textures/level_01/accent.png"
@export var floor_texture_path: String = "res://assets/textures/level_01/floor.png"
@export var ceiling_texture_path: String = "res://assets/textures/level_01/ceiling.png"
@export var crate_tint: Color = Color("#9EA6B2")

@export_group("Atmosphere & Lighting")
@export var ambient_color: Color = Color("#2D3440")
@export var ambient_energy: float = 0.82
@export var light_color: Color = Color("#FFD6A0")
@export var light_energy: float = 2.6
@export var fog_color: Color = Color("#131720")
@export var fog_density: float = 0.022
@export var wall_roughness: float = 0.72
@export var floor_roughness: float = 0.68
@export var wall_metallic: float = 0.18
@export var accent_emission_energy: float = 0.32
@export var has_hazard_tiles: bool = false
@export var hazard_color: Color = Color("#6CE61E")
@export var hazard_dps: float = 12.0

@export_group("Procedural Layout")
@export_range(21, 55, 2) var grid_size: int = 27
@export_range(5, 16, 1) var target_rooms: int = 6
@export_range(3.6, 5.6, 0.1) var wall_height: float = 4.0
@export_range(1, 5, 1) var loop_corridors: int = 2
@export_range(0.0, 0.5, 0.05) var accent_wall_chance: float = 0.24
@export_range(0.0, 1.0, 0.05) var cover_density: float = 0.45

@export_group("Combat & Drops")
@export var enemy_count: int = 10
@export var enemy_slots: PackedInt32Array = PackedInt32Array([0])
@export var flagship_enemy_slot: int = 0
@export var has_boss: bool = false
@export var boss_enemy_slot: int = 0
@export var boss_title: String = ""
@export var weapon_drop_ids: PackedStringArray = PackedStringArray(["shotgun"])
@export var powerup_count: int = 4
@export var music_bpm: float = 112.0
@export var music_root_hz: float = 55.0
@export var par_time_sec: float = 75.0
