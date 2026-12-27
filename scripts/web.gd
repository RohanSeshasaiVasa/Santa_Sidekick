extends Node3D

@export var web_range := 32.0
@export var aim_angle := 45.0
@export var start_speed := 12.0
@export var swing_push := 14.0
@export var pump_speed := 18.0
@export var swing_gravity := 2.2
@export var rope_pull := 6.0
@export var swing_camera := 7.5
@export var steer_force := 12.0
@export var ground_clearance := 4.0
@export var boost_speed := 18.0
@export var boost_multiplier := 1.15
@export var release_boost := 3.0
@export var max_speed := 30.0
@export var shot_speed := 90.0
@export var min_shot_time := 0.12
@export var fov_kick := 10.0

@onready var player: CharacterBody3D = get_parent()
@onready var thrower: Node3D = $"../Thrower"
@onready var camera: Camera3D = $"../CameraRig/SpringArm3D/Camera3D"
@onready var visual: Node3D = $"../Visual"
@onready var spring: SpringArm3D = $"../CameraRig/SpringArm3D"
@onready var camera_length: float = spring.spring_length
@onready var line: MeshInstance3D = $Line
@onready var tip: MeshInstance3D = $Tip
@onready var arm: Node3D = $"../Visual/Arm"
@onready var web_hand: Marker3D = $"../Visual/Arm/WebHand"

var swinging := false
var anchor := Vector3.ZERO
var rope_length := 0.0
var rope_goal := 0.0
var rope_start := 0.0
var start_angle := 0.0
var forward := Vector3.FORWARD
var swing_time := 0.0
var target: Node3D
var shooting := false
var shot_progress := 0.0
var shot_time := 0.0
var flash := 0.0

func _ready() -> void:
	line.top_level = true
	line.hide()
	tip.top_level = true
	tip.hide()
	
func _physics_process(delta: float) -> void:
	if shooting:
		shot_progress += delta / shot_time
		if shot_progress >= 1.0:
			_hook()
	var best := target if swinging or shooting else _find_point()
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
	if target == null or shooting:
		return false
	anchor = target.global_position
	shot_time = maxf(_hand().distance_to(anchor) / shot_speed, min_shot_time)
	shot_progress = 0.0
	shooting  = true
	return true
	
func _hook() -> void:
	shooting = false
	var flat := anchor - _hand()
	flat.y = 0.0
	forward = flat.normalized() if flat.length() > 1.0 else Vector3.FORWARD.rotated(Vector3.UP, camera.global_rotation.y)
	rope_length = _hand().distance_to(anchor)
	var below := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(anchor, anchor + Vector3.DOWN * 60.0, 1))
	var ground: float = below.position.y if below else 0.0
	rope_goal = clampf(anchor.y - ground - ground_clearance, 4.0, maxf(rope_length, 4.0))
	rope_start = rope_length
	start_angle = maxf((_hand() - anchor).angle_to(Vector3.DOWN), 0.1)
	var speed := maxf(Vector2(player.velocity.x, player.velocity.z).length(), start_speed)
	player.velocity = forward * speed + Vector3.UP * maxf(player.velocity.y, 10.0)
	swing_time = 0.0
	swinging = true
	flash = 1.0
	camera.fov += fov_kick
	
func swing(direction: Vector3, delta: float) -> void:
	swing_time += delta
	if Input.is_action_just_pressed("jump") or not Input.is_action_pressed("web"):
		_boost()
		return
	player.wall_cooldown = 0.1
	
	var angle := (_hand() - anchor).angle_to(Vector3.DOWN)
	var bend := clampf(pow(angle / start_angle, 2.0), 0.0, 1.0)
	rope_length = minf(rope_length, lerpf(rope_goal, rope_start, bend))
	var offset := anchor - _hand()
	var distance := offset.length()
	var inward := offset / distance
	var side := direction - forward * direction.dot(forward)
	var tangent := (forward - inward * forward.dot(inward)).normalized()
	
	var velocity := player.velocity
	velocity += player.get_gravity() * swing_gravity * delta
	var heading := 1.0 if velocity.dot(tangent) >= -0.5 else -1.0
	if angle < 0.6 and velocity.length() < pump_speed:
		velocity += tangent * heading * swing_push * delta
	velocity += side * steer_force * delta
	if distance > rope_length:
		var outward_speed := velocity.dot(-inward)
		if outward_speed > 0.0:
			velocity += inward * outward_speed
		var pull := minf(distance - rope_length, 3.0) * rope_pull
		var inward_speed := velocity.dot(inward)
		if inward_speed < pull:
			velocity += inward * (pull - inward_speed)
	player.velocity = velocity.limit_length(max_speed)
	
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
	_aim_arm(delta)
	var length := swing_camera if swinging else camera_length
	spring.spring_length = lerpf(spring.spring_length, length, 1.0 - exp(-4.0 * delta))
	line.visible = swinging or shooting
	tip.visible = line.visible
	flash = maxf(flash - delta * 5.0, 0.0)
	var lean := 0.0
	if line.visible:
		var start := web_hand.global_position
		var end := start.lerp(anchor, shot_progress) if shooting else anchor
		var offset := end - start
		var up := offset.normalized()
		var x := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.99 else Vector3.RIGHT).normalized()
		var z := x.cross(up)
		line.global_transform = Transform3D(Basis(x, up * offset.length(), z), start + offset * 0.5)
		tip.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * (1.0 + flash * 8.0)), end) 
	if swinging:
		var rope := anchor - _hand()
		lean = -atan2(rope.dot(forward), rope.y)
		if not thrower.charging:
			visual.rotation.y = atan2(-forward.x, -forward.z)
	visual.rotation.x = lerp_angle(visual.rotation.x, lean, 10.0 * delta)

func _aim_arm(delta: float) -> void:
	if shooting or swinging:
		var way := (anchor - arm.global_position).normalized()
		arm.look_at(anchor, Vector3.BACK if absf(way.y) > 0.99 else Vector3.UP)
	else:
		var rest = Vector3(deg_to_rad(-90.0), 0.0, 0.0)
		arm.rotation = arm.rotation.lerp(rest, 12.0 * delta)
