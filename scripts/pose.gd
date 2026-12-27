extends Node

@export var blend_speed := 12.0
@export var stride := 0.9
@export var hand_length := 0.95

@onready var player: CharacterBody3D= get_parent()
@onready var web: Node3D = $"../Web"
@onready var thrower: Node3D = $"../Thrower"
@onready var hold_point: Marker3D = $"../Visual/HoldPoint"
@onready var visual: Node3D = $"../Visual"
@onready var leg_left: Node3D = $"../Visual/LegL"
@onready var leg_right: Node3D = $"../Visual/LegR"
@onready var arm_right: Node3D = $"../Visual/ArmR"

var phase := 0.0
var was_holding := false
var flick := 0.0

func _physics_process(delta: float) -> void:
	var velocity := player.velocity
	var speed := Vector2(velocity.x, velocity.z).length()
	var left := 0.0
	var right := 0.0
	var arm := Vector3(0.0, 0.0, 0.1)
	var roll := 0.0
	
	if web.swinging:
		var rise := clampf(velocity.y / 12.0, -1.0, 1.0)
		left = -0.4 + rise * 1.1
		right = left - 0.45
		arm = Vector3(-0.9, 0.0, 0.7)
		roll = clampf(-velocity.dot(visual.global_basis.x) * 0.05, -0.5, 0.5)
	elif player.climbing:
		phase += velocity.length() * delta * 2.0
		left = 0.7 + sin(phase) * 0.6
		right = 0.7 - sin(phase) * 0.6
		arm = Vector3(2.6 - sin(phase) * 0.4, 0.0, 0.2)
	elif not player.is_on_floor():
		left = 0.9
		right = -0.35
		arm = Vector3(0.3, 0.0, 1.3)
	elif speed > 0.5:
		phase += speed * delta * stride
		var step := sin(phase) * clampf(speed / 12.0, 0.4, 1.1)
		left = step
		right = -step
		arm = Vector3(step, 0.0, 0.15)
		
	var holding: bool = thrower.held != null
	if was_holding and not holding:
		flick = 0.25
	was_holding = holding
	flick = maxf(flick - delta, 0.0)
		
	if holding:
		var raise: float = thrower.charge if thrower.charging else 0.0
		arm = Vector3(lerpf(1.2, 2.6, raise), 0.0, 0.1)
	elif flick > 0.0:
		arm = Vector3(1.9, 0.0, -0.2)
		
	var weight := 1.0 - exp(-blend_speed * delta)
	leg_left.rotation.x = lerpf(leg_left.rotation.x, left, weight)
	leg_right.rotation.x = lerpf(leg_right.rotation.x, right, weight)
	arm_right.rotation = arm_right.rotation.lerp(arm, weight)
	visual.rotation.z = lerpf(visual.rotation.z, roll, weight)
	hold_point.global_position = arm_right.to_global(Vector3.DOWN * hand_length)
