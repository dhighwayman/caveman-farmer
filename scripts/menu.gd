extends Control

## Title screen: play, read what the keys do, or leave.
##
## The two overlays are the same pattern as the quit dialog and reuse it: a
## self-contained scene that knows how to show and hide itself, so the menu only
## has to say which button opens which.

const GAME := "res://scenes/main.tscn"

@onready var _play: Button = $Center/Box/Card/Inner/Play
@onready var _help: Button = $Center/Box/Card/Inner/Help
@onready var _quit: Button = $Center/Box/Card/Inner/Quit
@onready var _instructions: CanvasLayer = $Instructions
@onready var _quit_dialog: CanvasLayer = $QuitDialog


func _ready() -> void:
	_play.pressed.connect(_on_play_pressed)
	_help.pressed.connect(_instructions.open)
	# The same dialog Escape opens, so leaving by mouse and leaving by keyboard
	# ask the same question.
	_quit.pressed.connect(_quit_dialog.open)
	# Focus it so the keyboard works without touching the mouse first.
	_play.grab_focus()


func _on_play_pressed() -> void:
	get_tree().change_scene_to_file(GAME)
