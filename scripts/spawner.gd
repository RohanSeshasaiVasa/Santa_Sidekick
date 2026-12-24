extends Node3D

@export var parcel_scene: PackedScene
@export var max_parcels := 5
@export var area_min := Vector2(-9, -15)
@export var area_max := Vector2(9, 7)
@export var min_player_distance := 5.0

@onready var spawn_timer: Timer = $SpawnTimer
@onready var player: Node3D = $"../Player"

func _ready() -> void:
	spawn_timer.timeout.connect(_spawn)
	await get_tree().physics_frame
	await get_tree().physics_frame
	for i in max_parcels:
		_spawn()
		
func _physics_process(delta: float) -> void:
	for child in get_children():
		if child is RigidBody3D and child.global_position.y < -10.0:
			child.queue_free()
			
func _parcel_count() -> int:
	var count := 0
	for child in get_children():
		if child is RigidBody3D:
			count += 1
	return count
	
func _spawn() -> void:
	if _parcel_count() >= max_parcels:
		return
		
	for attempt in 20:
		var x := randf_range(area_min.x, area_max.x)
		var z := randf_range(area_min.y, area_max.y)
		var query := PhysicsRayQueryParameters3D.create(Vector3(x, 20, z), Vector3(x, -5, z), 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			continue
			
		var spot: Vector3 = hit.position + Vector3.UP * 0.35
		if spot.distance_to(player.global_position) < min_player_distance:
			continue
			
		var parcel: RigidBody3D = parcel_scene.instantiate()
		parcel.position = to_local(spot)
		parcel.rotation.y = randf() * TAU
		add_child(parcel)
		return
