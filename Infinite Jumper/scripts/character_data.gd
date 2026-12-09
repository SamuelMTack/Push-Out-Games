class_name CharacterData
extends Resource
## Defines a playable unlockable character and its ordered evolution image stages.
## As the player climbs higher and satisfies each stage's points & platforms passed
## requirements, the character automatically transforms into that stage's image.

@export var character_id: String = "pip"
@export var display_name: String = "Hopper Pip"
@export var subtitle: String = "Sky Slime"
@export_multiline var bio: String = ""
@export var rarity_tag: String = "STARTER"
@export var accent_color: Color = Color(0.22, 0.92, 0.85, 1.0)

@export_group("Unlock Conditions")
@export var unlocked_by_default: bool = false
@export_range(0, 1000000, 25) var unlock_cost_points: int = 0
## Optional skill shortcut: reaching this many platforms in a single run ALSO unlocks automatically (0 = disabled).
@export_range(0, 5000, 1) var unlock_alt_platforms: int = 0

@export_group("Passive Perk")
@export var perk_title: String = "Balanced Bounce"
@export var perk_description: String = "Smooth all-around jump control & fast air-hop recharge."
@export_range(0.85, 1.35, 0.01) var jump_multiplier: float = 1.0
@export_range(0.85, 1.35, 0.01) var speed_multiplier: float = 1.0
@export_range(0.85, 2.00, 0.05) var points_multiplier: float = 1.0
@export_range(0, 3, 1) var bonus_air_hops: int = 0
@export_range(1.0, 2.5, 0.1) var magnet_radius_mult: float = 1.0
@export var start_with_shield: bool = false

@export_group("Evolution Image Stages (Ordered Lowest -> Highest)")
## Drop textures here for quick Inspector replacement without expanding each stage resource!
@export var quick_stage_textures: Array[Texture2D] = []
## Full per-stage configuration (you can add MORE than 6 stages if desired!).
@export var stages: Array[CharacterStageData] = []


func get_stage_count() -> int:
	return maxi(1, stages.size())


func get_stage(index: int) -> CharacterStageData:
	if stages.is_empty():
		var fb := CharacterStageData.new()
		fb.stage_name = "Base Form"
		fb.tier_tag = "FORM I"
		fb.aura_color = accent_color
		return fb
	var clamped: int = clampi(index, 0, stages.size() - 1)
	var st: CharacterStageData = stages[clamped]
	if st == null:
		st = CharacterStageData.new()
		st.stage_name = "Form %d" % (clamped + 1)
		st.tier_tag = "FORM %d" % (clamped + 1)
		st.aura_color = accent_color
	return st


func get_default_stage_texture(index: int) -> Texture2D:
	if index >= 0 and index < quick_stage_textures.size() and quick_stage_textures[index] != null:
		return quick_stage_textures[index]
	var st: CharacterStageData = get_stage(index)
	return st.stage_texture
