extends CharacterBody3D

@export var walk_speed := 5.0
@export var sprint_speed := 9.0
@export var jump_velocity := 6.0
@export var turn_speed := 12.0

@onready var visual: Node3D = $Visual
@onready var camera_rig: Node3D = $CameraRig

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity
		
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, camera_rig.rotation.y)
	var speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	
	if direction != Vector3.ZERO:
		var target := atan2(-direction.x, -direction.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, target, turn_speed * delta)
		
	move_and_slide()
