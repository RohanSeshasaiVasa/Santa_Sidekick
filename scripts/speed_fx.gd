extends Node3D

@export var min_speed := 13.0
@export var ribbon_points := 16
@export var ribbon_width := 0.1
@export var burst_size := 4.5
@export var burst_time := 0.35

@onready var player: CharacterBody3D = get_parent()
@onready var web: Node3D = $"../Web"
@onready var visual: Node3D = $"../Visual"
@onready var camera: Camera3D = $"../CameraRig/SpringArm3D/Camera3D"
@onready var ribbons: MeshInstance3D = $Ribbons
@onready var burst: MeshInstance3D = $Burst

var trails: Array = [[], []]
var was_swinging := false
var burst_age := 0.0
var burst_way := Vector3.FORWARD

func _ready() -> void:
	ribbons.top_level = true
	ribbons.global_transform = Transform3D.IDENTITY
	burst.top_level = true
	burst.hide()

func _physics_process(_delta: float) -> void:
	var fast := player.velocity.length() > min_speed
	if was_swinging and not web.swinging and fast:
		_start_burst()
	was_swinging = web.swinging
	
	for i in 2:
		var trail: Array = trails[i]
		if fast:
			var side := visual.global_basis.x * (0.45 if i == 0 else -0.45)
			trail.append(player.global_position + Vector3.UP * 0.9 + side)
		elif not trail.is_empty():
			trail.pop_front()
		while trail.size() > ribbon_points:
			trail.pop_front()

func _start_burst() -> void:
	burst_age = 0.0
	burst_way = player.velocity.normalized()
	burst.global_position = player.global_position + Vector3.UP
	burst.show()
	camera.fov += 8.0
	
func _process(delta: float) -> void:
	_draw_ribbons()
	if not burst.visible:
		return
	burst_age += delta
	var t := burst_age / burst_time
	if t >= 1.0:
		burst.hide()
		return
	var x := burst_way.cross(Vector3.RIGHT if absf(burst_way.x) < 0.9 else Vector3.UP).normalized()
	var turn := Basis(x, burst_way, x.cross(burst_way))
	burst.global_basis = turn.scaled_local(Vector3.ONE * lerpf(1.0, burst_size, t))
	var material := burst.get_active_material(0) as StandardMaterial3D
	material.albedo_color.a = 1.0 - t

func _draw_ribbons() -> void:
	var mesh := ribbons.mesh as ImmediateMesh
	mesh.clear_surfaces()
	for trail: Array in trails:
		var count := trail.size()
		if count < 3:
			continue
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in count:
			var point: Vector3 = trail[i]
			var along: Vector3 = trail[mini(i + 1, count - 1)] - trail[maxi(i - 1, 0)]
			var strength := float(i) / (count - 1)
			var side := along.cross(camera.global_position - point).normalized() * ribbon_width * strength
			mesh.surface_set_color(Color(1.0, 1.0, 1.0, strength * 0.7))
			mesh.surface_add_vertex(point + side)
			mesh.surface_add_vertex(point - side)
		mesh.surface_end()
