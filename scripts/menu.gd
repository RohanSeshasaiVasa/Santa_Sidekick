extends Node3D

@export_file(".tscn") var game_scene := "res://scenes/main.tscn"

const HOW_TO := "Walk into a parcel to pick it up
Hold left mouse to aim, release to throw it into the van.
Hold 2 seconds for aim assist (green dots).

WASD move   Shift sprint
Space jump (hold for super jump, press again in air)
Hold right mouse to web swing, release to fly
Walk into a wall in the air to climb
R restart when time is up."

const ABOUT := "Sleigh the delivery

It's chrsitmas night and the van won't stop.
Swing through the city and get every parcel in !"

@onready var buttons: VBoxContainer = $UI/Buttons
@onready var info_panel: PanelContainer= $UI/InfoPanel
@onready var info_text: Label = $UI/InfoPanel/Box/InfoText

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	info_panel.hide()
	$UI/Buttons/PlayButton.pressed.connect(_play)
	$UI/Buttons/HowButton.pressed.connect(_show_info.bind(HOW_TO))
	$UI/Buttons/AboutButton.pressed.connect(_show_info.bind(ABOUT))
	$UI/Buttons/QuitButton.pressed.connect(get_tree().quit)
	$UI/InfoPanel/Box/BackButton.pressed.connect(_back)
	$UI/Buttons/PlayButton.grab_focus()
	
func _play() -> void:
	get_tree().change_scene_to_file(game_scene)
	
func _show_info(text: String) -> void:
	info_text.text = text
	buttons.hide()
	info_panel.show()
	$UI/InfoPanel/Box/BackButton.grab_focus()
	
func _back() -> void:
	info_panel.hide()
	buttons.show()
	$UI/Buttons/PlayButton.grab_focus()
