extends PathFollow3D

@export var speed := 6.0

func _physics_process(delta: float) -> void:
	progress += speed * delta
