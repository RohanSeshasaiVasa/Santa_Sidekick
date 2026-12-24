extends Node3D

@export var min_power := 12.0
@export var max_power := 30.0
@export var charge_time := 1.2
@export var lift := 0.35
@export var dot_time := 0.05

@export_group("Aim assist")
@export var assist_start := 2.0
@export var assist_end := 5.0
@export var assist_range := 35.0

@onready var player: CharacterBody3D = get_parent()
@onready var visual: Node3D = $"../Visual"
@onready var hold_point: Marker3D = $"../Visual/HoldPoint"
@onready var camera_rig: Node3D = $"../CameraRig"
@onready var camera: Camera3D = $"../CameraRig/SpringArm3D/Camera3D"
@onready var pickup_area: Area3D = $"../PickupArea"
@onready var aim_dots: Node3D = $AimDots
@onready var van_path: Path3D = $"../../VanPath"
@onready var van_follow: PathFollow3D = $"../../VanPath/VanFollow"

var held: RigidBody3D
var charging := false
var charge := 0.0
var aim_time := 0.0
var cooldown := 0.0

func _ready() -> void:
	aim_dots.visible = false
	
func _physics_process(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)
	
	if held == null:
		if cooldown == 0.0:
			_pick_up()
		return
	held.global_transform = hold_point.global_transform
	
	if Input.is_action_just_pressed("throw"):
		charging = true
		charge = 0.0
		aim_time = 0.0
	
	if not charging:
		return
		
	aim_time += delta
	charge = minf(charge + delta / charge_time, 1.0)
	visual.rotation.y = camera_rig.rotation.y
	
	var throw_velocity := Vector3.ZERO
	var locked := false
	if aim_time >= assist_start and aim_time < assist_end:
		var target := _van_target(0.0)
		if hold_point.global_position.distance_to(target) <= assist_range:
			throw_velocity = _assist_velocity()
			locked = true
			
	if not locked:
		var aim := -camera.global_basis.z + Vector3.UP * lift
		throw_velocity = aim.normalized() * lerpf(min_power, max_power, charge)
		
	_set_dot_color(Color.GREEN if locked else Color.YELLOW)
	_draw_curve(throw_velocity)
	
	if Input.is_action_just_released("throw"):
		_throw(throw_velocity)
		
func _pick_up() -> void:
	for body in pickup_area.get_overlapping_bodies():
		if body is RigidBody3D:
			held = body
			held.freeze = true
			return
	
func _van_target(seconds: float) -> Vector3:
	var curve := van_path.curve
	var length := curve.get_baked_length()
	var offset := fposmod(van_follow.progress + van_follow.speed * seconds, length)
	var here := van_path.to_global(curve.sample_baked(offset))
	var ahead := van_path.to_global(curve.sample_baked(fposmod(offset + 0.5, length)))
	var forward := (ahead - here).normalized()
	return here - forward * 0.7 + Vector3.UP * 1.4
	
func _assist_velocity() -> Vector3:
	var target := _van_target(0.0)
	var flight := 1.0
	for i in 4:
		var start := _start_toward(target)
		flight = clampf(start.distance_to(target) / 18.0, 0.5, 1.4)
		target = _van_target(flight)
	var origin := _start_toward(target)
	return (target - origin - 0.5 * player.get_gravity() * flight * flight) / flight
	
func _start_toward(target: Vector3) -> Vector3:
	var to_target := target - player.global_position
	visual.rotation.y = atan2(-to_target.x, -to_target.z)
	return hold_point.global_position
	
func _set_dot_color(color: Color) -> void:
	var dot: MeshInstance3D = aim_dots.get_child(0)
	var material: StandardMaterial3D = dot.mesh.material
	material.albedo_color = color
	
func _draw_curve(throw_velocity: Vector3) -> void:
	aim_dots.visible = true
	var space := get_world_3d().direct_space_state
	var start := hold_point.global_position
	var previous := start
	var blocked := false
	
	for i in aim_dots.get_child_count():
		var dot: Node3D = aim_dots.get_child(i)
		dot.visible = not blocked
		if blocked:
			continue
		var t := (i + 1) * dot_time
		var point := start + throw_velocity * t + 0.5 * player.get_gravity() * t * t
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(previous, point, 1))
		if hit:
			point = hit.position
			blocked = true
		dot.global_position = point
		previous = point
	
func _throw(throw_velocity: Vector3) -> void:
	held.global_position = hold_point.global_position
	held.freeze = false
	held.linear_velocity = throw_velocity
	held.set_meta("thrown_at", Time.get_ticks_msec())
	held = null
	charging = false
	cooldown = 1.0
	aim_dots.visible = false
