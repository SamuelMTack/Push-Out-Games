extends Node2D

const ZONE_SCENE := preload("res://weapons/projectiles/HolyWaterZone.tscn")

var target_position: Vector2 = Vector2.ZERO
var speed: float = 420.0
var damage: float = 12.0
var duration: float = 3.5
var area_scale: float = 1.0
var crit_chance: float = 0.05
var crit_multiplier: float = 2.0

@onready var sprite: Sprite2D = $Sprite2D


func setup(target: Vector2, dmg: float, dur: float, area: float, crit_c: float, crit_m: float) -> void:
	target_position = target
	damage = dmg
	duration = dur
	area_scale = area
	crit_chance = crit_c
	crit_multiplier = crit_m


func _process(delta: float) -> void:
	var to_target := target_position - global_position
	var distance := to_target.length()
	var step := speed * delta
	if distance <= step or distance < 4.0:
		global_position = target_position
		_spawn_zone()
		queue_free()
	else:
		global_position += (to_target / distance) * step
		if sprite:
			sprite.rotation += 10.0 * delta


func _spawn_zone() -> void:
	var zone := ZONE_SCENE.instantiate()
	get_tree().current_scene.add_child(zone)
	zone.global_position = global_position
	zone.setup(damage, duration, area_scale, crit_chance, crit_multiplier)
