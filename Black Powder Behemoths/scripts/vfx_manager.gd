class_name VfxManager
extends Node3D
## Retro 2D Billboard Particle & Dynamic Muzzle/Firelight VFX Engine for Black Powder Behemoths.
## Renders lingering white black-powder smoke clouds catching the torchlight, showers of bright
## orange steel sparks, wooden shield splinters, silver salt bursts, and roaring Dragon's Breath cones!

var _particles: Array[Dictionary] = []
var _flashes: Array[Dictionary] = []

var _tex_smoke: Texture2D
var _tex_spark: Texture2D
var _tex_fire: Texture2D


func _ready() -> void:
	_tex_smoke = SpriteLoader.tex("res://assets/sprites/smoke_puff.png")
	_tex_spark = SpriteLoader.tex("res://assets/sprites/spark_particle.png")
	_tex_fire = SpriteLoader.tex("res://assets/sprites/fire_puff.png")


func clear_all() -> void:
	for p in _particles:
		var sp: Node = p.get("node", null)
		if is_instance_valid(sp):
			sp.queue_free()
	_particles.clear()
	for fl in _flashes:
		var lt: Node = fl.get("node", null)
		if is_instance_valid(lt):
			lt.queue_free()
	_flashes.clear()


func spawn_gunsmoke(origin: Vector3, forward: Vector3, count: int = 10, tint: Color = Color(0.95, 0.94, 0.92, 0.86)) -> void:
	## Thick billowing clouds of white black-powder smoke that linger in torchlight!
	for _i in range(count):
		var sp := Sprite3D.new()
		sp.texture = _tex_smoke
		sp.pixel_size = randf_range(0.018, 0.032)
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.shaded = true  # Catches dynamic orange torchlight & moonlight beams!
		sp.modulate = tint
		sp.position = origin + forward * randf_range(0.15, 0.55) + Vector3(randf_range(-0.22, 0.22), randf_range(-0.14, 0.18), randf_range(-0.22, 0.22))
		add_child(sp)
		var vel: Vector3 = forward * randf_range(1.2, 3.6) + Vector3(randf_range(-0.9, 0.9), randf_range(0.25, 0.95), randf_range(-0.9, 0.9))
		_particles.append({
			"node": sp,
			"vel": vel,
			"drag": 2.4,
			"grav": -0.18,  # Gently rises and curls toward vaulted stone ceiling
			"grow": randf_range(0.9, 1.55),
			"age": 0.0,
			"life": randf_range(1.8, 3.2),
			"base_a": tint.a,
		})


func spawn_sparks(origin: Vector3, count: int = 16, col: Color = Color(1.0, 0.68, 0.22, 1.0), speed: float = 5.5) -> void:
	## Bright orange steel-on-stone / steel-on-armor / Parry spark showers!
	for _i in range(count):
		var sp := Sprite3D.new()
		sp.texture = _tex_spark
		sp.pixel_size = randf_range(0.010, 0.018)
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.shaded = false
		sp.modulate = col.lerp(Color(1.0, 0.96, 0.80, 1.0), randf() * 0.45)
		sp.position = origin + Vector3(randf_range(-0.08, 0.08), randf_range(-0.08, 0.08), randf_range(-0.08, 0.08))
		add_child(sp)
		var vel := Vector3(randf_range(-1.0, 1.0), randf_range(0.25, 1.15), randf_range(-1.0, 1.0)).normalized() * randf_range(speed * 0.45, speed)
		_particles.append({
			"node": sp,
			"vel": vel,
			"drag": 1.6,
			"grav": 11.5,
			"grow": -0.45,
			"age": 0.0,
			"life": randf_range(0.28, 0.65),
			"base_a": 1.0,
		})


func spawn_splinters(origin: Vector3, count: int = 16, col: Color = Color(0.56, 0.36, 0.20, 1.0)) -> void:
	## Flying wood splinters (shattered tower shields) or stone rubble (cracked masonry)!
	for _i in range(count):
		var sp := Sprite3D.new()
		sp.texture = _tex_spark
		sp.pixel_size = randf_range(0.016, 0.028)
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.shaded = true
		sp.modulate = col.darkened(randf() * 0.35)
		sp.position = origin + Vector3(randf_range(-0.35, 0.35), randf_range(-0.25, 0.45), randf_range(-0.35, 0.35))
		add_child(sp)
		var vel := Vector3(randf_range(-1.0, 1.0), randf_range(0.3, 1.1), randf_range(-1.0, 1.0)).normalized() * randf_range(2.8, 6.2)
		_particles.append({
			"node": sp,
			"vel": vel,
			"drag": 1.2,
			"grav": 13.0,
			"grow": -0.15,
			"age": 0.0,
			"life": randf_range(0.45, 0.95),
			"base_a": 1.0,
		})


func spawn_flame_cone(origin: Vector3, forward: Vector3, count: int = 18) -> void:
	## Dragon's Breath Pitch blazing cone that lights up pitch-black corridors!
	for _i in range(count):
		var sp := Sprite3D.new()
		sp.texture = _tex_fire
		sp.pixel_size = randf_range(0.018, 0.032)
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.shaded = false
		sp.modulate = Color(1.0, randf_range(0.55, 0.92), randf_range(0.18, 0.40), 0.95)
		sp.position = origin + forward * randf_range(0.2, 0.7)
		add_child(sp)
		var spread := Vector3(randf_range(-0.42, 0.42), randf_range(-0.22, 0.28), randf_range(-0.42, 0.42))
		var vel: Vector3 = (forward + spread).normalized() * randf_range(5.0, 10.5)
		_particles.append({
			"node": sp,
			"vel": vel,
			"drag": 2.6,
			"grav": -1.2,
			"grow": 1.35,
			"age": 0.0,
			"life": randf_range(0.45, 0.95),
			"base_a": 0.95,
		})
	# Traveling fiery corridor light illuminating pitch-black crypt halls!
	spawn_light_flash(origin + forward * 2.8, Color(1.0, 0.56, 0.16), 7.5, 13.0, 1.35, forward * 4.5)


func spawn_light_flash(pos: Vector3, col: Color, energy: float, rng: float, dur: float, vel: Vector3 = Vector3.ZERO) -> void:
	var lt := OmniLight3D.new()
	lt.position = pos
	lt.light_color = col
	lt.light_energy = energy
	lt.omni_range = rng
	lt.omni_attenuation = 1.4
	lt.shadow_enabled = false
	add_child(lt)
	_flashes.append({
		"node": lt,
		"base_e": energy,
		"vel": vel,
		"age": 0.0,
		"life": dur,
	})


func _process(delta: float) -> void:
	var i: int = _particles.size() - 1
	while i >= 0:
		var p: Dictionary = _particles[i]
		p["age"] = float(p["age"]) + delta
		var life: float = float(p["life"])
		var sp: Sprite3D = p["node"]
		if float(p["age"]) >= life or not is_instance_valid(sp):
			if is_instance_valid(sp):
				sp.queue_free()
			_particles.remove_at(i)
		else:
			var vel: Vector3 = p["vel"]
			vel.y -= float(p["grav"]) * delta
			vel *= maxf(0.0, 1.0 - float(p["drag"]) * delta)
			p["vel"] = vel
			sp.position += vel * delta
			if sp.position.y < 0.08:
				sp.position.y = 0.08
				vel.y = absf(vel.y) * 0.35
				p["vel"] = vel
			var u: float = float(p["age"]) / life
			var sc: float = maxf(0.15, 1.0 + float(p["grow"]) * u)
			sp.scale = Vector3.ONE * sc
			sp.modulate.a = float(p["base_a"]) * (1.0 - u * u)
		i -= 1

	var j: int = _flashes.size() - 1
	while j >= 0:
		var fl: Dictionary = _flashes[j]
		fl["age"] = float(fl["age"]) + delta
		var lt: OmniLight3D = fl["node"]
		if float(fl["age"]) >= float(fl["life"]) or not is_instance_valid(lt):
			if is_instance_valid(lt):
				lt.queue_free()
			_flashes.remove_at(j)
		else:
			var u2: float = float(fl["age"]) / float(fl["life"])
			lt.position += (fl["vel"] as Vector3) * delta
			lt.light_energy = float(fl["base_e"]) * (1.0 - u2) * (1.0 - u2)
		j -= 1
