extends Area2D

enum PickupType { HEALTH, COIN, MAGNET, FREEZE }
@export var type: PickupType = PickupType.HEALTH
@export var value: float = 20.0

const TEX_HEALTH := preload("res://Assets/Sprites/chicken.png")
const TEX_COIN := preload("res://Assets/Sprites/coin.png")
const TEX_MAGNET := preload("res://Assets/Sprites/magnet.png")
const TEX_FREEZE := preload("res://Assets/Sprites/freeze.png")

var _collected: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	update_visuals()


func update_visuals() -> void:
	var sprite := get_node_or_null("Sprite2D")
	if sprite == null:
		return
	sprite.modulate = Color.WHITE
	match type:
		PickupType.HEALTH:
			sprite.texture = TEX_HEALTH
		PickupType.COIN:
			sprite.texture = TEX_COIN
		PickupType.MAGNET:
			sprite.texture = TEX_MAGNET
		PickupType.FREEZE:
			sprite.texture = TEX_FREEZE


func _on_body_entered(body: Node) -> void:
	if _collected or not is_instance_valid(body):
		return
	if body.is_in_group("player"):
		_collected = true
		apply_effect(body)
		queue_free()


func apply_effect(player: Node) -> void:
	var am := get_node_or_null("/root/AudioManager")
	match type:
		PickupType.HEALTH:
			var heal_amt := maxf(20.0, value)
			player.health = minf(player.health + heal_amt, player.max_health)
			get_tree().call_group("ui", "update_health", player.health, player.max_health)
			if am:
				am.play_sfx("powerup", 0.06, 0.85)
		PickupType.COIN:
			var coin_amt := maxi(1, int(round(value)))
			var gm := get_node_or_null("/root/GameManager")
			if gm:
				gm.add_coins(coin_amt)
			var main := get_tree().current_scene
			if main and main.has_method("register_coins_collected"):
				main.register_coins_collected(coin_amt)
			if am:
				am.play_sfx("coin", 0.08, 0.75)
		PickupType.MAGNET:
			var exps := get_tree().get_nodes_in_group("experience")
			for exp_orb in exps:
				if is_instance_valid(exp_orb) and exp_orb.has_method("magnetize"):
					exp_orb.magnetize(player)
			get_tree().call_group("ui", "show_banner_message", "MAGNET! Pulling all Experience!", Color(0.45, 0.92, 1.0, 1.0))
			if am:
				am.play_sfx("powerup", 0.04, 0.90)
		PickupType.FREEZE:
			get_tree().call_group("enemies", "freeze", 5.0)
			get_tree().call_group("ui", "show_banner_message", "TIME FREEZE! Enemies frozen for 5s!", Color(0.55, 0.88, 1.0, 1.0))
			if am:
				am.play_sfx("powerup", 0.04, 0.90)
