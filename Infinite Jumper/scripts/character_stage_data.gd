class_name CharacterStageData
extends Resource
## Defines a single altitude evolution image stage for a playable character.
## Edit these directly inside config/jumper_pack.tres in the Godot Inspector,
## or swap images & thresholds live inside the in-game Character Image Customizer.

@export var stage_name: String = "Stage I"
@export var tier_tag: String = "FORM I"
@export_multiline var caption: String = ""
@export var stage_texture: Texture2D
@export var fallback_image_path: String = ""
@export_range(0, 1000000, 10) var min_points: int = 0
@export_range(0, 10000, 1) var min_platforms: int = 0
@export var aura_color: Color = Color(0.28, 0.92, 0.98, 1.0)
@export_range(0.65, 1.65, 0.05) var visual_scale: float = 1.0
