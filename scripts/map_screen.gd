extends CanvasLayer

## The map screen: `M` opens it, `M` or `Esc` closes it.
##
## The fourth overlay, and it follows the same four rules the other three learned
## the hard way. It is a self-contained `CanvasLayer` that knows how to show and
## hide itself, so whoever opens it only has to say which. It pauses the tree
## while it is up, because reading a map is not something to do while the day
## turns - and therefore it has to close *itself*, since a paused node hears no
## keyboard, which is why `process_mode` is `ALWAYS` here and the opening lives in
## `main.gd` while the closing lives here. It consumes the key, because Godot
## hands `_unhandled_input` out bottom-up and an unconsumed `Esc` would carry on
## to the quit dialog. And it hands the keyboard back on the way out.
##
## It holds no state of its own at all: `main.gd` passes what is on the map when
## it opens it, because everything on the map belongs to `main.gd`.

@onready var _chart: Chart = $Chart

var _was_focused: Control = null


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


## The wheel is heard here, before the GUI: `Dim` stops the mouse so a click
## cannot reach the game under the map, and so it would swallow the wheel too
## before `_unhandled_input` ever saw it.
func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventMouseButton and event.pressed):
		return
	var by: int = {MOUSE_BUTTON_WHEEL_UP: 1, MOUSE_BUTTON_WHEEL_DOWN: -1}.get(event.button_index, 0)
	if by != 0:
		_chart.zoom(by)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# `Z` goes closer, `X` further out (and the wheel, in `_input`).
	var by := 0
	if event is InputEventKey and event.pressed and not event.echo:
		by = {KEY_Z: 1, KEY_X: -1}.get(event.physical_keycode, 0)
	if by != 0:
		_chart.zoom(by)
		get_viewport().set_input_as_handled()
		return
	if not (event.is_action_pressed("map") or event.is_action_pressed("ui_cancel")):
		return
	close()
	get_viewport().set_input_as_handled()


func open(you: Vector2i, buildings: Array, fires: Array, decks: Array, people: Dictionary,
		seen := PackedByteArray(), mission := {}, beckoning := []) -> void:
	_was_focused = get_viewport().gui_get_focus_owner()
	_chart.show_world(you, buildings, fires, decks, people, seen, mission, beckoning)
	visible = true
	get_tree().paused = true


func close() -> void:
	visible = false
	# Stop him bobbing behind a screen nobody is looking at.
	_chart.rest()
	get_tree().paused = false
	if _was_focused:
		_was_focused.grab_focus()
