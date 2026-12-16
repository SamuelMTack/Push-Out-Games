class_name BattlerPackConfig
extends Resource
## Reusable enemy roster pack for Click Battler.
## Edit config/battler_pack.tres in the Godot Inspector to swap default Villain art,
## names, colors, HP, or combat tempo without touching code.

@export var pack_name: String = "Click Battler — Core Roster"
@export var villains: Array[VillainData] = []
