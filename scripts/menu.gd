extends Control

## Title screen: carry on, play, read what the keys do, or leave.
##
## "Continuar" is only there when there is a saved game to continue, and then it
## is the button with the keyboard on it - coming back is the common case - while
## "Jugar" becomes "Nueva partida" to say what it does next to it. Starting a new
## game does not throw the old ones away; only saving over one does. It opens the
## list of saved games (`Slots`), and the game starts on the one picked.
##
## The overlays are the same pattern as the quit dialog and reuse it: a
## self-contained scene that knows how to show and hide itself, so the menu only
## has to say which button opens which.

const GAME := "res://scenes/main.tscn"

@onready var _continue: Button = $Center/Box/Card/Inner/Continue
@onready var _play: Button = $Center/Box/Card/Inner/Play
@onready var _help: Button = $Center/Box/Card/Inner/Help
@onready var _quit: Button = $Center/Box/Card/Inner/Quit
@onready var _instructions: CanvasLayer = $Instructions
@onready var _quit_dialog: CanvasLayer = $QuitDialog
@onready var _slots: Slots = $Slots
@onready var _jukebox: Jukebox = $Jukebox


func _ready() -> void:
	_play.pressed.connect(_on_play_pressed)
	_continue.pressed.connect(_slots.open_to_load)
	_slots.chosen.connect(_on_slot_chosen)
	var play_text := _play.text
	# Every game thrown away from the list: nothing left to continue.
	_slots.closed.connect(func() -> void:
		if not SaveGame.exists() and _continue.visible:
			_continue.visible = false
			_play.text = play_text
			_play.grab_focus())
	_continue.visible = SaveGame.exists()
	if _continue.visible:
		_play.text = "Nueva partida"
	_help.pressed.connect(_instructions.open)
	# The same dialog Escape opens, so leaving by mouse and leaving by keyboard
	# ask the same question.
	_quit.pressed.connect(_quit_dialog.open)
	# Focus it so the keyboard works without touching the mouse first.
	(_continue if _continue.visible else _play).grab_focus()
	_jukebox.play(&"menu")


func _on_slot_chosen(slot: int, _title: String) -> void:
	SaveGame.resume = slot
	get_tree().change_scene_to_file(GAME)


func _on_play_pressed() -> void:
	# Nothing fades: changing the scene frees this jukebox with everything else in
	# it, and the field's own comes up under its own crossfade from silence. A
	# fade-out here would only delay the cut by two seconds and then cut anyway.
	get_tree().change_scene_to_file(GAME)
