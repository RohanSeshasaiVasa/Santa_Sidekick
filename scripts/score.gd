extends CanvasLayer

var delivered := 0

@onready var score_label: Label = $ScoreLabel
@onready var van: Node3D = $"../VanPath/VanFollow/Van"
@onready var cargo: Area3D = $"../VanPath/VanFollow/Van/Cargo"

func _physics_process(delta: float) -> void:
	for body in cargo.get_overlapping_bodies():
		_try_deliver(body)
	
func _try_deliver(body: Node3D) -> void:
	if not body is RigidBody3D or body.freeze or not body.has_meta("thrown_at"):
		return
	if Time.get_ticks_msec() - body.get_meta("thrown_at") > 3000:
		return
	body.remove_meta("thrown_at")
	delivered += 1
	score_label.text = "Delivered: %d" % delivered
	_load_parcel.call_deferred(body, delivered - 1)
	
func _load_parcel(parcel: RigidBody3D, index: int) -> void:
	parcel.freeze = true
	parcel.collision_layer = 0
	parcel.collision_mask = 0
	parcel.reparent(van)
	var column := index % 3
	var row := floori(index / 3.0) % 4
	var level := floori(index/ 12.0)
	parcel.position = Vector3((column - 1) * 0.65, 1.1 + level * 0.6, -0.55 + row * 0.65)
	parcel.rotation = Vector3.ZERO
