extends Weapon

@export var swing_speed: float = 0.22
@export var swing_arc: float = 135.0
@export var range_distance: float = 100.0

var sprites: Array[Sprite2D] = []
var area: Area2D
var is_swinging: bool = false
var _swing_dir: float = 1.0
var _hit_ids: Dictionary = {}


func _ready() -> void:
	super._ready()

	# Gather all sprite children (handles Sword.tscn's dual sprites cleanly)
	for child in get_children():
		if child is Sprite2D:
			sprites.append(child)
			child.hide()

	if sprites.is_empty():
		var spr := Sprite2D.new()
		spr.texture = preload("res://Assets/Sprites/Weapons/weapon_sword.png")
		spr.position = Vector2(range_distance * 0.45, 0)
		spr.scale = Vector2(0.05, 0.06)
		spr.rotation_degrees = 45.0
		add_child(spr)
		spr.hide()
		sprites.append(spr)

	if not has_node("Area2D"):
		area = Area2D.new()
		area.collision_layer = 0
		area.collision_mask = 2
		add_child(area)
		var collision := CollisionPolygon2D.new()
		var points := PackedVector2Array([Vector2.ZERO])
		var segments := 10
		for i in range(segments + 1):
			var angle := deg_to_rad(-swing_arc * 0.5 + i * (swing_arc / segments))
			points.append(Vector2(cos(angle), sin(angle)) * range_distance)
		collision.polygon = points
		area.add_child(collision)
	else:
		area = $Area2D
		area.collision_layer = 0
		area.collision_mask = 2

	if not area.body_entered.is_connected(_on_body_entered):
		area.body_entered.connect(_on_body_entered)
	area.monitoring = false


func _set_sprites_visible(vis: bool) -> void:
	for s in sprites:
		if is_instance_valid(s):
			s.visible = vis


func attack() -> void:
	if is_swinging:
		return

	super.attack()
	is_swinging = true
	_hit_ids.clear()
	_set_sprites_visible(true)
	area.monitoring = true

	var facing := get_player_facing()
	var base_angle := facing.angle()
	var arc_rad := deg_to_rad(360.0 if is_evolved else swing_arc)
	var start_angle := base_angle - arc_rad * 0.5 * _swing_dir
	var end_angle := base_angle + arc_rad * 0.5 * _swing_dir
	_swing_dir *= -1.0

	rotation = start_angle

	# Immediately hit enemies already inside the blade cone on frame 1
	call_deferred("_damage_overlapping")

	var duration := swing_speed * (1.25 if is_evolved else 1.0)
	var tween := create_tween()
	tween.tween_property(self, "rotation", end_angle, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		is_swinging = false
		_set_sprites_visible(false)
		area.monitoring = false
	)


func _damage_overlapping() -> void:
	if not is_swinging or area == null:
		return
	for body in area.get_overlapping_bodies():
		_on_body_entered(body)


func _on_body_entered(body: Node) -> void:
	if not is_swinging or not is_instance_valid(body):
		return
	var bid := body.get_instance_id()
	if _hit_ids.has(bid):
		return
	if deal_damage_to(body):
		_hit_ids[bid] = true
