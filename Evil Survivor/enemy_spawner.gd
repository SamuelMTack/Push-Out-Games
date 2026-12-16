extends Node2D

@export var enemy_scenes: Array[PackedScene] = [
	preload("res://enemies/Enemy_Bat.tscn"),
	preload("res://enemies/Enemy_Goblin.tscn"),
	preload("res://enemies/Enemy_Giant.tscn"),
	preload("res://enemies/Enemy_Shooter.tscn"),
	preload("res://enemies/Enemy_Charger.tscn"),
	preload("res://enemies/Enemy_Skeleton.tscn"),
	preload("res://enemies/Enemy_Ghost.tscn"),
	preload("res://enemies/Enemy_Golem.tscn"),
	preload("res://enemies/Enemy_Slime.tscn"),
	preload("res://enemies/Enemy_Werewolf.tscn"),
	preload("res://enemies/Enemy_Mummy.tscn")
]

const BOSS_SCENE := preload("res://enemies/Boss.tscn")
const BREAKABLE_SCENE := preload("res://pickups/Breakable.tscn")
const DEFAULT_ENEMY := preload("res://Enemy.tscn")

@export var spawn_interval: float = 1.8
@export var spawn_distance: float = 780.0
@export var max_enemies: int = 60
@export var max_breakables: int = 16

var spawn_timer: float = 0.5
var horde_timer: float = 30.0
var breakable_timer: float = 6.0
var next_boss_time: float = 240.0
var bosses_spawned: int = 0
var player: CharacterBody2D
var time_elapsed: float = 0.0
var stage_difficulty: float = 1.0


func _ready() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is CharacterBody2D:
		player = players[0]

	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		var lvl := maxi(1, int(gm.current_level))
		stage_difficulty = 1.0 + float(lvl - 1) * 0.18
		spawn_interval = maxf(0.45, 1.85 - float(lvl - 1) * 0.14)
		max_enemies = mini(110, 55 + (lvl - 1) * 5)


func _get_offscreen_spawn_distance(extra_margin: float = 90.0) -> float:
	var vp := get_viewport()
	if vp == null:
		return spawn_distance
	var vis_size := vp.get_visible_rect().size
	var zoom_scale := 1.0
	if is_instance_valid(player) and player.has_node("Camera2D"):
		var cam: Camera2D = player.get_node("Camera2D")
		if cam and cam.zoom.x > 0.01 and cam.zoom.y > 0.01:
			zoom_scale = minf(cam.zoom.x, cam.zoom.y)
	var world_half_diag := (vis_size * 0.5 / zoom_scale).length()
	return maxf(spawn_distance, world_half_diag + extra_margin)


func _get_difficulty_multiplier() -> float:
	return stage_difficulty * (1.0 + (time_elapsed / 60.0) * 0.12)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or ("is_dead" in player and player.is_dead):
		return

	time_elapsed += delta
	spawn_timer -= delta

	if spawn_timer <= 0.0:
		var enemy_count := get_tree().get_nodes_in_group("enemies").size()
		if enemy_count < max_enemies:
			spawn_enemy()
		spawn_timer = spawn_interval
		spawn_interval = maxf(0.35, spawn_interval * 0.996)

	if time_elapsed >= next_boss_time:
		spawn_boss()
		next_boss_time += 240.0

	horde_timer -= delta
	if horde_timer <= 0.0:
		spawn_horde()
		horde_timer = 35.0

	breakable_timer -= delta
	if breakable_timer <= 0.0:
		_cleanup_far_breakables()
		if get_tree().get_nodes_in_group("breakables").size() < max_breakables:
			spawn_breakable()
		breakable_timer = 9.0


func _cleanup_far_breakables() -> void:
	if not is_instance_valid(player):
		return
	var max_dist := _get_offscreen_spawn_distance(700.0) * 1.8
	for b in get_tree().get_nodes_in_group("breakables"):
		if is_instance_valid(b) and b.global_position.distance_to(player.global_position) > max_dist:
			b.queue_free()


func spawn_breakable() -> void:
	if not is_instance_valid(player) or not BREAKABLE_SCENE:
		return

	var breakable := BREAKABLE_SCENE.instantiate()
	get_parent().add_child(breakable)

	var angle := randf() * TAU
	var dist := _get_offscreen_spawn_distance(40.0) * randf_range(0.75, 1.05)
	breakable.global_position = player.global_position + Vector2(cos(angle), sin(angle)) * dist


func _scale_enemy(enemy: Node, mult: float) -> void:
	if "max_health" in enemy:
		enemy.max_health *= mult
		enemy.health = enemy.max_health
	if "contact_damage" in enemy:
		enemy.contact_damage *= (1.0 + (mult - 1.0) * 0.5)


func spawn_enemy() -> void:
	if not is_instance_valid(player):
		return

	var scene_to_spawn: PackedScene = DEFAULT_ENEMY
	if not enemy_scenes.is_empty():
		scene_to_spawn = enemy_scenes.pick_random()
	if not scene_to_spawn:
		return

	var enemy := scene_to_spawn.instantiate()
	get_parent().add_child(enemy)

	var angle := randf() * TAU
	var dist := _get_offscreen_spawn_distance(90.0)
	enemy.global_position = player.global_position + Vector2(cos(angle), sin(angle)) * dist
	_scale_enemy(enemy, _get_difficulty_multiplier())


func spawn_horde() -> void:
	if not is_instance_valid(player) or enemy_scenes.is_empty():
		return

	var current_count := get_tree().get_nodes_in_group("enemies").size()
	var hard_cap := max_enemies + 20
	if current_count >= hard_cap:
		return

	var horde_size := mini(hard_cap - current_count, 6 + int(time_elapsed / 60.0) * 3)
	var scene: PackedScene = enemy_scenes.pick_random()
	var angle := randf() * TAU
	var dist := _get_offscreen_spawn_distance(120.0)
	var center_pos := player.global_position + Vector2(cos(angle), sin(angle)) * dist
	var mult := _get_difficulty_multiplier()

	for i in range(horde_size):
		var enemy := scene.instantiate()
		get_parent().add_child(enemy)
		var random_offset := Vector2(randf_range(-110.0, 110.0), randf_range(-110.0, 110.0))
		enemy.global_position = center_pos + random_offset
		_scale_enemy(enemy, mult)


func spawn_boss() -> void:
	if not is_instance_valid(player) or not BOSS_SCENE:
		return

	bosses_spawned += 1
	var boss := BOSS_SCENE.instantiate()
	get_parent().add_child(boss)

	var angle := randf() * TAU
	var dist := _get_offscreen_spawn_distance(160.0)
	boss.global_position = player.global_position + Vector2(cos(angle), sin(angle)) * dist
	_scale_enemy(boss, _get_difficulty_multiplier() * (1.0 + float(bosses_spawned - 1) * 0.35))
	get_tree().call_group("ui", "show_banner_message", "A BOSS HAS APPEARED!", Color(1.0, 0.3, 0.3, 1.0))
