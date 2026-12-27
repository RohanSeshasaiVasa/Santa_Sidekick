extends CharacterBody3D

@export var walk_speed := 9.0
@export var sprint_speed := 16.0
@export var ground_acceleration := 70.0
@export var momentum_drag := 14.0
@export var jump_velocity := 6.0
@export var turn_speed := 12.0
@export var super_jump_height := 12.0
@export var charge_time := 0.7
@export var charge_delay := 0.15
@export var double_jump_height := 3.0
@export var climb_speed := 5.0
@export var wall_jump_push := 8.0
@export var air_acceleration := 14.0
@export var air_gravity := 0.8

var charging := false
var held_time := 0.0
var can_double_jump := true
var climbing := false
var wall_normal := Vector3.ZERO
var wall_cooldown := 0.0
var flying := false

@onready var visual: Node3D = $Visual
@onready var camera_rig: Node3D = $CameraRig
@onready var web: Node3D = $Web
@onready var jump_bar: ProgressBar = $"../Hud/JumpBar"

func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, camera_rig.rotation.y)
	wall_cooldown = maxf(wall_cooldown - delta, 0.0)
	
	if Input.is_action_just_pressed("web") and web.try_attach():
		climbing = false
		charging = false
		can_double_jump = true
		jump_bar.hide()
		
	if web.swinging:
		flying = true
		web.swing(direction, delta)
		move_and_slide()
		_face(velocity, delta)
		_try_grab_wall(direction)
		if climbing:
			web.swinging = false
		return
	
	if climbing:
		_climb(input)
		move_and_slide()
		_check_wall(input)
		return
	
	visual.rotation.y = lerp_angle(visual.rotation.y, camera_rig.rotation.y, turn_speed * delta)
	
	if not is_on_floor():
		var gravity_scale := air_gravity if flying else 1.0
		velocity += get_gravity() * gravity_scale * delta
		charging = false
		jump_bar.hide()
		if Input.is_action_just_pressed("jump") and can_double_jump:
			can_double_jump = false
			velocity.y = maxf(velocity.y, _jump_speed(double_jump_height))
	else:
		can_double_jump = true
		_handle_jump(delta)
	
	if is_on_floor():
		flying = false
	
	if wall_cooldown == 0.0:
		var speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
		var flat := Vector3(velocity.x, 0.0, velocity.z)
		if not is_on_floor() and (flying or flat.length() > speed + 0.5):
			var limit := maxf(flat.length(), speed)
			flat = (flat + direction * air_acceleration * delta).limit_length(limit)
		elif is_on_floor():
			var wanted := direction * speed
			var keeping := flat.length() > speed and direction.dot(flat) > 0.0
			var rate := momentum_drag if keeping else ground_acceleration
			flat = flat.move_toward(wanted, rate * delta)
		else:
			flat = direction * speed
		velocity.x = flat.x
		velocity.z = flat.z
	
	move_and_slide()
	_try_grab_wall(direction)

func _face(direction: Vector3, delta: float) -> void:
	if Vector2(direction.x, direction.z).length() > 0.1:
		var target := atan2(-direction.x, -direction.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, target, turn_speed * delta)

func _jump_speed(height: float) -> float:
	return sqrt(2.0 * get_gravity().length() * height)

func _handle_jump(delta: float) -> void:
	if Input.is_action_just_pressed("jump"):
		charging = true
		held_time = 0.0
	
	if not charging:
		return
		
	held_time += delta
	var power := clampf((held_time - charge_delay) / charge_time, 0.0, 1.0)
	jump_bar.value = power * 100.0
	jump_bar.visible = power > 0.0
	
	if not Input.is_action_pressed("jump"):
		velocity.y = lerpf(jump_velocity, _jump_speed(super_jump_height), power)
		charging = false
		jump_bar.hide()

func _try_grab_wall(direction: Vector3) -> void:
	if is_on_floor() or not is_on_wall() or wall_cooldown > 0.0 or velocity.y > 4.0:
		return
	if direction.dot(-get_wall_normal()) > 0.5:
		climbing = true
		wall_normal = get_wall_normal()
		can_double_jump = true

func _climb(input: Vector2) -> void:
	visual.rotation.y = atan2(wall_normal.x, wall_normal.z)
	
	if Input.is_action_just_pressed("jump"):
		velocity = wall_normal * wall_jump_push + Vector3.UP * _jump_speed(double_jump_height)
		visual.rotation.y += PI
		climbing = false
		wall_cooldown = 0.25
		return
		
	var side := wall_normal.cross(Vector3.DOWN).normalized()
	velocity = Vector3.UP * -input.y * climb_speed + side * input.x * climb_speed
	velocity -= wall_normal * 2.0

func _check_wall(input: Vector2) -> void:
	if not climbing:
		return
	if is_on_floor() and input.y > 0.0:
		climbing = false
	elif is_on_wall():
		wall_normal = get_wall_normal()
	else:
		climbing = false
		wall_cooldown = 0.25
		if input.y < 0.0:
			velocity = -wall_normal * 2.0 + Vector3.UP * 4.0
