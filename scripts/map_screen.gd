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

## How much turning is one level of zoom, and the least time between two.
## `PAN_SHARE`, `PINCH_SHARE`: a pan gesture's pixels and a pinch's stretch
## in the same units as a wheel's notch.
const WHEEL_STEP := 1.0
const WHEEL_REST := 150
const PAN_SHARE := 0.25
const PINCH_SHARE := 8.0
var _wheel := 0.0
var _turned_at := -WHEEL_REST


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


## The wheel is heard here, before the GUI: `Dim` stops the mouse so a click
## cannot reach the game under the map, and so it would swallow the wheel too
## before `_unhandled_input` ever saw it.
##
## A notch is not one event everywhere. A smooth wheel on a Mac sends a run of
## small ones, each with its share in `factor`, and a Magic Mouse or a trackpad
## sends pan gestures instead, or pinches: so what turns is added up in `_wheel`
## and every `WHEEL_STEP` of it is one level, at most one every `WHEEL_REST`
## milliseconds, or one flick of the wheel ran straight to the last level and
## looked like nothing at all.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	var turned := 0.0
	if event is InputEventMouseButton and event.pressed:
		var way: int = {MOUSE_BUTTON_WHEEL_UP: 1, MOUSE_BUTTON_WHEEL_DOWN: -1}.get(event.button_index, 0)
		turned = way * (event.factor if event.factor > 0.0 else 1.0)
	elif event is InputEventPanGesture:
		turned = -event.delta.y * PAN_SHARE
	elif event is InputEventMagnifyGesture:
		turned = (event.factor - 1.0) * PINCH_SHARE
	if turned == 0.0:
		return
	get_viewport().set_input_as_handled()
	if signf(turned) != signf(_wheel):
		_wheel = 0.0
	_wheel += turned
	var now := Time.get_ticks_msec()
	if absf(_wheel) >= WHEEL_STEP and now - _turned_at >= WHEEL_REST:
		_chart.zoom(int(signf(_wheel)))
		_wheel = 0.0
		_turned_at = now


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
	Cursor.point(&"")  # the arrowhead: whatever the pointer showed is under this now


func close() -> void:
	visible = false
	# Stop him bobbing behind a screen nobody is looking at.
	_chart.rest()
	get_tree().paused = false
	if _was_focused:
		_was_focused.grab_focus()
