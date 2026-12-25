extends Node3D

@export var web_range := 32.0
@export var aim_angle := 45.0
@export var start_speed := 12.0
@export var swing_push := 14.0
@export var steer_force := 12.0
@export var reel_speed := 16.0
@export var ground_clearance := 4.5
@export var boost_speed := 18.0
@export var boost_multiplier := 1.15
@export var release_boost := 3.0
@export var max_speed := 30.0

@onready var player: CharacterBody3D = get_parent()
@onready var camera: Camera3D = $"../CameraRig/SpringArm3D/Camera3D"
@onready var visual: Node3D = $"../Visual"
@onready var line: MeshInstance3D = $Line

var swinging := false
var anchor := Vector3.ZERO
var rope_length := 0.0
var rope_goal := 0.0
var forward := Vector3.FORWARD
var swing_time := 0.0
var target: Node3D

func _ready() -> void:
	line.top_level = true
	line.hide()
	
func _physics_process(_delta: float) -> void:
	var best  := _find_point() if not swinging else target
	if target and target != best:
		target.scale = Vector3.ONE
	target = best
	if target:
		target.scale = Vector3.ONE * 1.8
	
func _find_point() -> Node3D:
	var space := get_world_3d().direct_space_state
	var best: Node3D = null
	var best_angle := deg_to_rad(aim_angle)
	for point: Node3D in get_tree().get_nodes_in_group("swing_point"):
		var where := point.global_position
		if where.y < _hand().y + 1.0 or _hand().distance_to(where) > web_range:
			continue
		var angle := (-camera.global_basis.z).angle_to(where - camera.global_position)
		if angle > best_angle:
			continue
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(_hand(), where, 1)):
			continue
		best = point
		best_angle = angle
	return best
			
func try_attach() -> bool:
	if target == null:
		return false
	anchor = target.global_position
	var flat := anchor - _hand()
	flat.y = 0.0
	forward = flat.normalized() if flat.length() > 1.0 else Vector3.FORWARD.rotated(Vector3.UP, camera.global_rotation.y)
	rope_length = _hand().distance_to(anchor)
	var below := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(anchor, anchor + Vector3.DOWN * 60.0, 1))
	var ground: float = below.position.y if below else 0.0
	rope_goal = clampf(anchor.y - ground - ground_clearance, 4.0, maxf(rope_length, 4.0))
	var speed := maxf(Vector2(player.velocity.x, player.velocity.z).length(), start_speed)
	player.velocity = forward * speed + Vector3.UP * maxf(player.velocity.y, 8.0)
	swing_time = 0.0
	swinging = true
	return true
	
func swing(direction: Vector3, delta: float) -> void:
	swing_time += delta
	if Input.is_action_just_pressed("jump") or not Input.is_action_pressed("web"):
		_boost()
		return
	if player.is_on_floor() and swing_time > 0.5:
		swinging = false
		return
		
	rope_length = move_toward(rope_length, rope_goal, reel_speed * delta)
	var offset := anchor - _hand()
	var distance := offset.length()
	var inward := offset / distance
	var side := direction - forward * direction.dot(forward)
	var tangent := (forward - inward * forward.dot(inward)).normalized()
	
	var velocity := player.velocity
	velocity += player.get_gravity() * delta
	velocity += tangent * swing_push * delta
	velocity += side * steer_force * delta
	if distance > rope_length:
		var outward_speed := velocity.dot(-inward)
		if outward_speed > 0.0:
			velocity += inward * outward_speed
		velocity += inward * minf(distance - rope_length, 3.0) * 20.0 * delta
	player.velocity = velocity.limit_length(max_speed)
	
	if swing_time > 0.3 and offset.dot(forward) < -rope_length * 0.7:
		_boost()
	
func _boost() -> void:
	swinging = false
	if player.is_on_floor():
		return
	var flat := Vector3(player.velocity.x, 0.0, player.velocity.z)
	var way := flat.normalized() if flat.length() > 1.0 else forward
	var speed := maxf(flat.length() * boost_multiplier, boost_speed)
	var up := clampf(player.velocity.y, 0.0, 4.0) + release_boost
	player.velocity = (way * speed + Vector3.UP * up).limit_length(max_speed)

func _hand() -> Vector3:
	return player.global_position + Vector3.UP * 1.4
	
func _process(delta: float) -> void:
	line.visible = swinging
	var lean := 0.0
	if swinging:
		var offset := anchor - _hand()
		var up := offset.normalized()
		var x := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.99 else Vector3.RIGHT).normalized()
		var z := x.cross(up)
		line.global_transform = Transform3D(Basis(x, up * offset.length(), z), _hand() + offset * 0.5)
		lean = -atan2(offset.dot(forward), offset.y)
	visual.rotation.x = lerp_angle(visual.rotation.x, lean, 10.0 * delta)
