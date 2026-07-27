class_name Player
extends CharacterBody2D

signal plant_requested
signal gather_requested
## Emitted on the frame the hands land, so what the action does happens when it
## looks like it should.
signal action_hit

## Pixels per second.
@export var speed := 120.0
## What is left of that pace once you are worn out.
@export var tired_pace := 0.6
## Walk cycle frames per second.
@export var walk_fps := 12.0
## Action frames per second. Four frames at 10 makes an action last 0.4 s.
@export var act_fps := 10.0

## The three actions, in the order their rows sit in player_act.png.
const SWING := 0
const PICK := 1
const PLANT := 2

## Frames per action, and which of them is the one that lands.
const ACTION_FRAMES := 4
const IMPACT := 2

## Not doing anything in particular.
const NONE := -1

## Set from `main.gd` when the energy bar goes red. All it does here is slow you
## down; what you can no longer *do* while tired is priced where the prices are.
var tired := false

@onready var _walk: Sprite2D = $Walk
@onready var _act: Sprite2D = $Act

var _walk_time := 0.0
var _action := NONE
var _action_time := 0.0
var _landed := false


func _physics_process(delta: float) -> void:
	if _action != NONE:
		# Feet planted while working. An action you can stroll out of halfway
		# through does not read as effort.
		velocity = Vector2.ZERO
		move_and_slide()
		_animate_action(delta)
		return

	var input := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	).normalized()

	var pace := speed * (tired_pace if tired else 1.0)
	velocity = input * pace
	move_and_slide()

	if not is_zero_approx(input.x):
		_face(input.x < 0.0)

	if input == Vector2.ZERO:
		_walk_time = 0.0
		_walk.frame = 0
	else:
		# Wind the cycle down with the pace, or a tired caveman would trudge
		# along scrubbing his legs at full speed.
		_walk_time += delta * walk_fps * (pace / speed)
		_walk.frame = int(_walk_time) % _walk.hframes


## Starts a one-shot action, or returns false if one is already playing.
##
## That refusal does two jobs. Every action that starts runs to the end and
## emits exactly one `action_hit`, so whoever waits on it is never left hanging;
## and chopping cannot be sped up by hammering the key, because the animation is
## what sets the pace.
func act(action: int) -> bool:
	if _action != NONE:
		return false
	_action = action
	_action_time = 0.0
	_landed = false
	_walk.visible = false
	_act.visible = true
	_act.frame = action * ACTION_FRAMES
	return true


func _animate_action(delta: float) -> void:
	_action_time += delta * act_fps
	var step := int(_action_time)

	if step >= IMPACT and not _landed:
		_landed = true
		action_hit.emit()

	if step >= ACTION_FRAMES:
		_action = NONE
		_act.visible = false
		_walk.visible = true
		_walk.frame = 0
		return

	# The sheet is four columns by three rows and `frame` counts across then
	# down, so an action's row starts at its number times four.
	_act.frame = _action * ACTION_FRAMES + step


func _face(left: bool) -> void:
	_walk.flip_h = left
	_act.flip_h = left


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("plant"):
		plant_requested.emit()
	elif event.is_action_pressed("gather"):
		gather_requested.emit()
