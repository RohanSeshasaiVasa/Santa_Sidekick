extends Node3D

@export var mouse_sensitivity := 0.003
@export var max_look_down := 80.0
@export var max_look_up := 75.0

@export_group("Speed feel")
@export var follow_speed := 18.0
@export var normal_fov := 75.0
@export var fast_fov := 95.0
@export var slow_speed := 9.0
@export var fast_speed := 26.0

@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D
@onready var player: CharacterBody3D = get_parent()
@onready var trail: GPUParticles3D = $"../Trail"
@onready var speed_lines: ColorRect = $"../../Hud/SpeedLines"
@onready var height := position.y

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	top_level = true
	global_position = player.global_position + Vector3.UP * height
	
func _physics_process(delta: float) -> void:
	var goal := player.global_position + Vector3.UP * height
	global_position = global_position.lerp(goal, 1.0 - exp(-follow_speed * delta))
	var amount := clampf(inverse_lerp(slow_speed, fast_speed, player.velocity.length()), 0.0, 1.0)
	camera.fov = lerpf(camera.fov, lerpf(normal_fov, fast_fov, amount), 1.0 - exp(-6.0 * delta))
	trail.emitting = amount > 0.2
	var shown := inverse_lerp(normal_fov, fast_fov, camera.fov)
	speed_lines.material.set_shader_parameter("strength", clampf(shown, 0.0, 1.0))
	
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation.y -= event.relative.x * mouse_sensitivity
		spring_arm.rotation.x -= event.relative.y * mouse_sensitivity
		spring_arm.rotation.x = clampf(spring_arm.rotation.x, deg_to_rad(-max_look_down), deg_to_rad(max_look_up))
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
