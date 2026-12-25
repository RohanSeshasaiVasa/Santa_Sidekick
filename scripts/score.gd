extends CanvasLayer

@export var round_time := 120.0

var delivered := 0
var time_left := 0.0

@onready var score_label: Label = $ScoreLabel
@onready var time_label: Label = $TimeLabel
@onready var game_over_label: Label = $GameOverLabel
@onready var van: Node3D = $"../VanPath/VanFollow/Van"
@onready var cargo: Area3D = $"../VanPath/VanFollow/Van/Cargo"

func _ready() -> void:
	time_left = round_time
	game_over_label.hide()

func _physics_process(delta: float) -> void:
	if get_tree().paused:
		if Input.is_action_just_pressed("restart"):
			get_tree().paused = false
			get_tree().reload_current_scene()
		return
	
	for body in cargo.get_overlapping_bodies():
		_try_deliver(body)
		
	_update_timer(delta)
	
func _update_timer(delta: float) -> void:
	time_left = maxf(time_left - delta, 0.0)
	var seconds := ceili(time_left)
	time_label.text = "Time: %d:%02d" % [floori(seconds/ 60.0), seconds % 60]
	if time_left == 0.0:
		_end_round()
	
func _end_round() -> void:
	game_over_label.text = "TIME'S UP !\nDelivered: %d\nPress R to play again" % delivered
	game_over_label.show()
	get_tree().paused = true
	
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
