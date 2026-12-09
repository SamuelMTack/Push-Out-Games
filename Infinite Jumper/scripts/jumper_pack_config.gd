class_name JumperPackConfig
extends Resource
## Master Inspector-editable pack for Sky Ascend (Infinite Jumper).
## Open res://config/jumper_pack.tres in Godot to tweak characters, swap evolution images,
## add extra characters or extra evolution stages, or tune unlock costs & thresholds.

@export var pack_id: String = "sky_ascend_v1"
@export var pack_title: String = "SKY ASCEND"
@export var pack_subtitle: String = "Infinite Evolution Jumper"

## Default rule controlling when a character changes to the next evolution image:
## 0 = BOTH (Points AND Platforms Passed), 1 = EITHER (Points OR Platforms),
## 2 = POINTS only, 3 = PLATFORMS only.
@export_enum("Both (Points & Platforms)", "Either (Points or Platforms)", "Points Only", "Platforms Only") var default_evolution_mode: int = 0

## Starting frame style for sprites (0 = Cutout, 1 = Circle, 2 = Neon Card, 3 = Fit Full).
@export_enum("Cutout", "Circle", "Neon Card", "Fit Full") var default_frame_style: int = 0

@export var characters: Array[CharacterData] = []


func get_character_count() -> int:
	return characters.size()


func get_character(index: int) -> CharacterData:
	if characters.is_empty():
		var fb := CharacterData.new()
		fb.unlocked_by_default = true
		return fb
	var clamped: int = clampi(index, 0, characters.size() - 1)
	var c: CharacterData = characters[clamped]
	if c == null:
		c = CharacterData.new()
		c.unlocked_by_default = (clamped == 0)
	return c
