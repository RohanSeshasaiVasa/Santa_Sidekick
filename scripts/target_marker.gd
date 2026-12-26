extends Control

@onready var web: Node3D = $"../../Player/Web"
@onready var camera: Camera3D = $"../../Player/CameraRig/SpringArm3D/Camera3D"
@onready var distance_label: Label = $Distance

var time := 0.0

func _process(delta: float) -> void:
	var target: Node3D = web.target
	visible = target != null and not web.swinging and not web.shooting
	if not visible:
		return
	if camera.is_position_behind(target.global_position):
		hide()
		return
	time += delta
	position = camera.unproject_position(target.global_position)
	scale = Vector2.ONE * (1.0 + sin(time * 8.0) * 0.15)
	var metres: float = web.get_parent().global_position.distance_to(target.global_position)
	distance_label.text = "%d m" % roundi(metres)
