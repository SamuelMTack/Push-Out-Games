extends "res://enemy.gd"

const CHEST_SCENE := preload("res://pickups/Chest.tscn")


func _ready() -> void:
	max_health = 1800.0
	speed = 65.0
	contact_damage = 18.0
	super._ready()
	scale = Vector2(2.6, 2.6)


func die() -> void:
	if is_dead:
		return

	var parent_node := get_parent()
	if parent_node and CHEST_SCENE:
		var chest := CHEST_SCENE.instantiate()
		chest.position = global_position
		chest.coins_amount = 200
		parent_node.call_deferred("add_child", chest)

		# Burst of bonus experience orbs around the defeated boss
		if experience_scene:
			for i in range(6):
				var orb := experience_scene.instantiate()
				var ang := float(i) * TAU / 6.0
				orb.position = global_position + Vector2(cos(ang), sin(ang)) * 34.0
				parent_node.call_deferred("add_child", orb)

	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_method("record_boss_defeat"):
		gm.record_boss_defeat()

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("explosion", 0.05, 1.0)

	super.die()
