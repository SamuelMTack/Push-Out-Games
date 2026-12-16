extends CPUParticles2D

var _elapsed: float = 0.0


func _ready() -> void:
	emitting = true


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= 1.1:
		queue_free()
