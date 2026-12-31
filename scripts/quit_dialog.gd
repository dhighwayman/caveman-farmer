extends CanvasLayer

## Asks for confirmation before leaving, and pauses the game while it is open.
##
## The same dialog serves both screens: from the menu, leaving means closing the
## game; from the field it means going back to the menu. That is one property and
## two words of text, not two scenes.
##
## In the field it is also where you save, because it is already the screen that
## stops the game and asks you something: one more button, shown only there - on
## the title screen there is nothing to save. The dialog does not know what a game
## is; it asks, and `main.gd`, which owns every piece of state, answers with `say`.
##
## The keys are there too, for the same reason: the menu's list of them, opened
## over the stopped game, so you need not leave it to look one up.

signal save_requested
signal help_requested

## Where "yes" goes. Empty closes the game; a scene path leaves for that scene.
@export_file("*.tscn") var leaves_to := ""

const ASK_QUIT := "¿Quieres salir?"
const ASK_LEAVE := "¿Volver al menú?"

@onready var _question: Label = $Center/Panel/Box/Question
@onready var _yes: Button = $Center/Panel/Box/Buttons/Yes
@onready var _no: Button = $Center/Panel/Box/Buttons/No
@onready var _save: Button = $Center/Panel/Box/Save
@onready var _help: Button = $Center/Panel/Box/Help
@onready var _said: Label = $Center/Panel/Box/Said

var _was_focused: Control = null


func _ready() -> void:
	visible = false
	_question.text = ASK_QUIT if leaves_to.is_empty() else ASK_LEAVE
	_yes.pressed.connect(_on_yes_pressed)
	_no.pressed.connect(close)
	_save.visible = not leaves_to.is_empty()
	_save.pressed.connect(save_requested.emit)
	_help.visible = not leaves_to.is_empty()
	_help.pressed.connect(help_requested.emit)
	_said.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if visible:
		close()
	else:
		open()
	# Consume the event so nothing else reacts to the same Escape.
	get_viewport().set_input_as_handled()


func open() -> void:
	# Remember what had the keyboard. Without this, cancelling out of the dialog
	# on a menu leaves the focus on a button nobody can see any more, and the
	# arrows stop working.
	_was_focused = get_viewport().gui_get_focus_owner()
	visible = true
	_said.visible = false
	get_tree().paused = true
	Cursor.point(&"")  # the arrowhead: whatever the pointer showed is under this now
	# Focus "No" so a reflexive Enter cannot quit the game by accident.
	_no.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	if _was_focused:
		_was_focused.grab_focus()


## A line under the buttons: whether the save took.
func say(text: String) -> void:
	_said.text = text
	_said.visible = true


func _on_yes_pressed() -> void:
	if leaves_to.is_empty():
		get_tree().quit()
		return
	# Unpause *before* leaving. `paused` belongs to the tree, not to the scene,
	# so it would still be set when the menu arrived - and a paused menu is a
	# menu whose buttons do nothing.
	get_tree().paused = false
	get_tree().change_scene_to_file(leaves_to)
