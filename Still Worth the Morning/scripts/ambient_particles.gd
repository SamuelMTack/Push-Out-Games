class_name AmbientParticles
extends Control
## Crisp 4K procedural atmospheric particle layer driven by scene mood:
## 0 = dawn dust motes, 1 = sunlit breeze sparkles, 2 = greenhouse rain & amber motes,
## 3 = lighthouse candlelight embers, 4 = floating golden paper lanterns & sparks.

var mood_mode: int = 0
var _particles: Array[Dictionary] = []
var _time: float = 0.0

const PARTICLE_COUNT := 34


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seed_particles()


func set_mood(mode: int) -> void:
	if mood_mode == mode:
		return
	mood_mode = mode
	_seed_particles()


func _seed_particles() -> void:
	_particles.clear()
	for i in range(PARTICLE_COUNT):
		_particles.append({
			"x": randf(),
			"y": randf(),
			"size": randf_range(2.2, 6.8),
			"speed": randf_range(0.014, 0.048),
			"phase": randf_range(0.0, TAU),
			"alpha": randf_range(0.28, 0.82),
			"kind": i % 3,
		})


func _process(delta: float) -> void:
	if GameSettings.reduced_motion:
		_time += delta * 0.2
		queue_redraw()
		return
	_time += delta
	for p in _particles:
		var spd: float = float(p["speed"])
		if mood_mode == 2 and int(p["kind"]) != 0:
			# Soft falling raindrop shimmer
			p["y"] = float(p["y"]) + spd * 5.2 * delta
			p["x"] = float(p["x"]) - spd * 1.1 * delta
			if float(p["y"]) > 1.06:
				p["y"] = -0.05
				p["x"] = randf()
			if float(p["x"]) < -0.05:
				p["x"] = 1.04
		elif mood_mode == 4:
			# Floating golden lanterns & sparks rising upward
			p["y"] = float(p["y"]) - spd * 0.85 * delta
			p["x"] = float(p["x"]) + sin(_time * 0.7 + float(p["phase"])) * 0.006 * delta
			if float(p["y"]) < -0.08:
				p["y"] = 1.08
				p["x"] = randf()
		else:
			# Gentle upward floating dust / candle embers
			p["y"] = float(p["y"]) - spd * 0.55 * delta
			p["x"] = float(p["x"]) + sin(_time * 0.9 + float(p["phase"])) * 0.008 * delta
			if float(p["y"]) < -0.06:
				p["y"] = 1.06
				p["x"] = randf()
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 1.0 or h <= 1.0:
		return

	for p in _particles:
		var px: float = float(p["x"]) * w
		var py: float = float(p["y"]) * h
		var r: float = float(p["size"]) * (h / 720.0)
		var ph: float = float(p["phase"])
		var pulse: float = 0.65 + 0.35 * sin(_time * 2.1 + ph)
		var a: float = float(p["alpha"]) * pulse

		if mood_mode == 2 and int(p["kind"]) != 0:
			# Delicate falling rain streak
			var col_rain := Color(0.88, 0.95, 1.0, a * 0.42)
			draw_line(Vector2(px, py), Vector2(px - r * 0.8, py + r * 3.8), col_rain, maxf(1.0, r * 0.25), true)
		elif mood_mode == 4 and int(p["kind"]) == 0:
			# Miniature glowing golden paper lantern silhouette
			var lw: float = r * 2.1
			var lh: float = r * 2.7
			var glow_col := Color(1.0, 0.78, 0.38, a * 0.25)
			draw_circle(Vector2(px, py), lh * 1.15, glow_col)
			var body_col := Color(1.0, 0.82, 0.45, a * 0.78)
			draw_rect(Rect2(px - lw * 0.5, py - lh * 0.5, lw, lh), body_col, true)
			var core_col := Color(1.0, 0.97, 0.82, a * 0.92)
			draw_circle(Vector2(px, py + lh * 0.12), lw * 0.36, core_col)
		else:
			# Warm golden sunlit mote / candle ember / sea sparkle
			var base_col := Color(1.0, 0.90, 0.62, a)
			if mood_mode == 1:
				base_col = Color(1.0, 0.96, 0.82, a * 0.85)
			elif mood_mode == 3:
				base_col = Color(1.0, 0.80, 0.44, a * 0.90) if int(p["kind"]) != 2 else Color(0.76, 0.86, 1.0, a * 0.72)
			elif mood_mode == 4:
				base_col = Color(1.0, 0.84, 0.48, a * 0.90)
			draw_circle(Vector2(px, py), r * 2.1, Color(base_col.r, base_col.g, base_col.b, base_col.a * 0.22))
			draw_circle(Vector2(px, py), r * 0.68, base_col)
