extends Weapon

@onready var area_2d: Area2D = $Area2D
@onready var sprite: Sprite2D = $Sprite2D

var _pulse: float = 0.0
var _aura_radius: float = 68.0


func _ready() -> void:
	super._ready()
	if area_2d:
		area_2d.collision_layer = 0
		area_2d.collision_mask = 2
		var col := area_2d.get_node_or_null("CollisionShape2D")
		if col and col.shape is CircleShape2D:
			_aura_radius = col.shape.radius
	update_visuals()


func attack() -> void:
	super.attack()
	tick_damage()


func tick_damage() -> void:
	if area_2d == null:
		return
	var bodies := area_2d.get_overlapping_bodies()
	for body in bodies:
		deal_damage_to(body)

	_pulse = 1.0
	queue_redraw()


func _process(delta: float) -> void:
	super._process(delta)
	if _pulse > 0.0:
		_pulse = maxf(0.0, _pulse - delta * 3.5)
		queue_redraw()


func update_stats(player_ref) -> void:
	super.update_stats(player_ref)
	update_visuals()


func update_visuals() -> void:
	if sprite:
		# Base sprite texture is 1024x1024; scale locally to fit inside the aura circle
		# (Parent node `scale` already applies area multiplier!)
		var target_px := _aura_radius * 0.95
		var s := target_px / 1024.0
		sprite.scale = Vector2(s, s)
		sprite.modulate = Color(0.65, 0.35, 1.0, 0.35) if is_evolved else Color(1.0, 1.0, 1.0, 0.25)
	queue_redraw()


func _draw() -> void:
	var base_col := Color(0.55, 0.18, 0.95, 0.18 + _pulse * 0.16) if is_evolved else Color(0.95, 0.92, 0.72, 0.14 + _pulse * 0.14)
	var ring_col := Color(0.85, 0.45, 1.0, 0.55 + _pulse * 0.35) if is_evolved else Color(1.0, 0.96, 0.78, 0.45 + _pulse * 0.35)
	draw_circle(Vector2.ZERO, _aura_radius, base_col)
	draw_arc(Vector2.ZERO, _aura_radius, 0.0, TAU, 48, ring_col, 2.5, true)
