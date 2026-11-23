class_name Player
extends CharacterBody2D

signal plant_requested
signal gather_requested
## Emitted on the frame the hands land, so what the action does happens when it
## looks like it should. For an action that runs into another one - a cast into
## the wait that follows it - this fires at the end of the last, which is what
## makes the fish arrive after the waiting rather than before it.
signal action_hit
## Emitted when a foot lands. The player knows *when* a step happens and nothing
## at all about what it happens on, so the noise is chosen by `main.gd`, which
## knows which zone you are in.
signal stepped

## Pixels per second.
##
## Slower than it was, so the walk is something you watch rather than a blur.
## It moves together with `walk_fps`: what decides whether his feet skate is how
## far he travels per frame of the cycle, about nine pixels, and lowering one
## without the other is a man moonwalking or a man running on the spot.
@export var speed := 84.0
## What is left of that pace once you are worn out.
@export var tired_pace := 0.6
## Walk cycle frames per second.
@export var walk_fps := 9.0
## Seconds per eighth of a turn. Turning round is four of them, so he comes about
## through the directions in between instead of snapping from one to its opposite.
@export var turn_step := 0.05

## Which frames of the eight-frame cycle a foot lands on. Two of eight, half a
## cycle apart, because he has two feet.
const FOOTFALLS := [0, 4]

## Which frame of each row he stands on when he is not going anywhere, one per
## heading, in the order below.
##
## Frame zero is the *contact* pose - one leg forward, heel down - so standing on
## it left him frozen halfway through a stride, which is the stiffest a character
## can look. The right frame is the *pass*, where the legs come together, and it
## is not in the same place in every row: the generator animated each direction
## on its own and put the pass where it liked.
##
## These were picked by eye, which earlier sheets got wrong and measuring got
## right - and this time it is the other way round. The measure was how far apart
## the feet are in the bottom rows of a frame, and at full size this sheet lifts a
## foot clear of those rows for half the cycle: one foot in the air measures as
## feet together. So it is the frame with both soles on the floor line and the
## legs closest, looked at with the floor line drawn in.
const STANDING := [4, 7, 0, 7, 4, 7, 2, 7]

## How fast he breathes standing still, in radians a second.
##
## The walk sheet has no idle frame and the character used to freeze solid the
## instant you let go of the key, which is the stiffest thing on the screen - more
## than the cycle itself, because a still image reads as a bug and a plain cycle
## only reads as plain. One pixel up and down is enough to fix it and costs no art.
@export var breath := 2.1

## The eight ways he can face, clockwise from east - which is also the order of
## the walk sheet's rows, one heading per row.
##
## Eight rows and no mirroring. There used to be three, with the side row flipped
## for left, and the diagonals are why that stopped: a diagonal mirrored is the
## hide slung over the other shoulder, the same reason the front and back were
## never flipped. Every direction is drawn, so none has to be borrowed.
##
## Clockwise is load-bearing. Turning is adding or taking one, modulo eight, and
## the angle of the input divided by an eighth of a turn *is* the heading,
## because Godot's y points down the screen and so its angles already run
## clockwise from east.
const EAST := 0
const SOUTH_EAST := 1
const SOUTH := 2
const SOUTH_WEST := 3
const WEST := 4
const NORTH_WEST := 5
const NORTH := 6
const NORTH_EAST := 7
const HEADINGS := 8

## The eight actions: three bare-handed, three with a tool in his hands, and two
## that are not blows at all.
const SWING := 0
const PICK := 1
const PLANT := 2
const CHOP := 3
const MINE := 4
const CAST := 5
const REST := 6
const WAIT := 7

## Which of the three sheets a row is drawn on.
const BARE := 0
const TOOL := 1
const LONG := 2

## Frames per row of every sheet, and how many frames into a row the hands land.
const ACTION_FRAMES := 4
const IMPACT := 2

## No hold: the action ends on the last frame of its last loop.
const NO_HOLD := 0

## Everything an action differs in.
##
## `sheet` and `row` are where it is drawn; `fps` how fast it plays, `loops` how
## many times the row repeats, `holds` how long the last frame stays up after
## that, `lands` which frame of the last loop is the one that counts, and `then`
## what it runs into when it is over.
##
## `loops` and `holds` are the difference between a row that is a cycle and a row
## that is a story, and getting them the wrong way round shows immediately. The
## wait for a bite is four frames of him breathing, drawn to lead back into the
## first, so it repeats. Sitting down to sleep is four frames of *going* to sleep:
## repeating it stands him back up and sits him down again, three times. It plays
## once and then holds the last frame, which is a man asleep.
##
## Three sheets rather than one because the generator's canvas is what caps how
## tall the character can be drawn: twelve frames of him fit on a sheet and
## twenty-four come back at half the detail. They also came back with different
## cell heights, which is why each is its own sprite with its own offset.
##
## The last three columns are what the two slow actions needed. Every row of the
## first two sheets is four frames of a blow landing, and four frames at ten a
## second is the right length for a blow. Resting and waiting for a bite are four
## frames of *time passing*: played at a third of the speed, repeated, and landing
## at the end rather than in the middle. `then` is what turns a cast into a cast
## followed by a wait - one action as far as everything else is concerned, because
## exactly one `action_hit` still comes out of it.
const ACTIONS := {
	SWING: {"sheet": BARE, "row": 0, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": IMPACT, "then": -1},
	PICK: {"sheet": BARE, "row": 1, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": IMPACT, "then": -1},
	PLANT: {"sheet": BARE, "row": 2, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": IMPACT, "then": -1},
	CHOP: {"sheet": TOOL, "row": 0, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": IMPACT, "then": -1},
	MINE: {"sheet": TOOL, "row": 1, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": IMPACT, "then": -1},
	CAST: {"sheet": TOOL, "row": 2, "fps": 10.0, "loops": 1, "holds": NO_HOLD,
		"lands": ACTION_FRAMES, "then": WAIT},
	REST: {"sheet": LONG, "row": 0, "fps": 3.5, "loops": 1, "holds": 6,
		"lands": ACTION_FRAMES, "then": -1},
	WAIT: {"sheet": LONG, "row": 1, "fps": 5.0, "loops": 3, "holds": NO_HOLD,
		"lands": ACTION_FRAMES, "then": -1},
}

## Not doing anything in particular. Also what a tool with no gesture of its own
## puts in `Toolkit.KINDS[…]["acts"]`, and what `ACTIONS[…]["then"]` holds for an
## action that runs into nothing.
const NONE := -1

## Set from `main.gd` when the energy bar goes red. All it does here is slow you
## down; what you can no longer *do* while tired is priced where the prices are.
var tired := false

@onready var _walk: Sprite2D = $Walk
@onready var _sheets: Array[Sprite2D] = [$Act, $ActTool, $ActLong]

var _walk_time := 0.0
var _breath_time := 0.0
var _last_step := -1
var _action := NONE
var _action_time := 0.0
var _landed := false
## Where he is facing on screen, where the keys want him to face, and the last
## way he turned sideways. Three, because they answer three questions. `_want`
## jumps the moment the keys change and `_heading` follows it an eighth at a time.
## `_facing_left` is the last heading that had any left or right in it, which is
## what the actions use, since they are only drawn turned.
var _heading := SOUTH
var _want := SOUTH
var _turn_time := 0.0
var _facing_left := false
## Whichever of the three action sheets the current action is playing on.
var _sheet: Sprite2D = null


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

	if input != Vector2.ZERO:
		_want = wrapi(roundi(input.angle() / (TAU / HEADINGS)), 0, HEADINGS)
	_turn(delta)

	if input == Vector2.ZERO:
		_walk_time = 0.0
		_last_step = -1
		_walk.frame = _heading * _walk.hframes + STANDING[_heading]
		_breath_time += delta
		# A whole pixel or none. At this scale half a pixel is not a smaller
		# movement, it is a blurred sprite - which is the same reason the game is
		# set to integer scaling in the first place.
		_walk.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)
	else:
		_breath_time = 0.0
		_walk.position.y = 0.0
		# Wind the cycle down with the pace, or a tired caveman would trudge
		# along scrubbing his legs at full speed.
		_walk_time += delta * walk_fps * (pace / speed)
		var step := int(_walk_time) % _walk.hframes
		_walk.frame = _heading * _walk.hframes + step
		# Only on the frame it *changes* to a footfall, or a slow tired walk would
		# fire the same step several frames running.
		if step != _last_step and step in FOOTFALLS:
			stepped.emit()
		_last_step = step


## Starts a one-shot action, or returns false if one is already playing.
##
## That refusal does two jobs. Every action that starts runs to the end and emits
## exactly one `action_hit` - counting whatever it runs into as part of itself -
## so whoever waits on it is never left hanging; and chopping cannot be sped up by
## hammering the key, because the animation is what sets the pace.
func act(action: int) -> bool:
	if _action != NONE:
		return false
	_begin(action)
	return true


## How long an action will take, in seconds, chain and all. `main.gd` asks so that
## the screen can start fading at the moment he actually falls asleep instead of
## at the moment he sits down.
static func length_of(action: int) -> float:
	var total := 0.0
	while action != NONE:
		var step: Dictionary = ACTIONS[action]
		total += (ACTION_FRAMES * step["loops"] + step["holds"]) / step["fps"]
		action = step["then"]
	return total


func _begin(action: int) -> void:
	_action = action
	_breath_time = 0.0
	_walk.position.y = 0.0
	_action_time = 0.0
	_landed = false
	_walk.visible = false
	for sheet in _sheets:
		sheet.visible = false
	_sheet = _sheets[ACTIONS[action]["sheet"]]
	_sheet.visible = true
	_sheet.frame = ACTIONS[action]["row"] * ACTION_FRAMES


func _animate_action(delta: float) -> void:
	var step: Dictionary = ACTIONS[_action]
	_action_time += delta * step["fps"]
	var frame := int(_action_time)
	var playing: int = ACTION_FRAMES * step["loops"]
	var total: int = playing + int(step["holds"])

	# The frame that counts, measured from the start of the last loop - so it is
	# the moment the row ends and the hold begins, not the end of the hold. He
	# falls asleep and *then* the night passes. Only the end of a chain lands: a
	# cast is not the moment anything is caught.
	if step["then"] == NONE and not _landed \
			and frame >= playing - ACTION_FRAMES + int(step["lands"]):
		_landed = true
		action_hit.emit()

	if frame >= total:
		if step["then"] != NONE:
			_begin(step["then"])
			return
		_action = NONE
		_sheet.visible = false
		_walk.visible = true
		_walk.frame = 0
		return

	# Every sheet is four columns wide and `frame` counts across then down, so a
	# row starts at its number times four - and a loop is the frame modulo four.
	# Clamped first, or the hold would wrap round to the start of the row and he
	# would stand back up to sleep.
	_sheet.frame = int(step["row"]) * ACTION_FRAMES \
		+ mini(frame, playing - 1) % ACTION_FRAMES


## Which way he is looking, as a step to the next cell.
##
## This is what a solid tree made necessary. The active cell used to be the one
## under his feet, full stop, and that worked because you could stand in
## everything; you cannot stand in a tree any more, so the thing he is about to
## work is the cell he is **facing**.
##
## A diagonal counts as sideways. It has to count as something, and sideways is
## the one that agrees with the actions, which are only drawn turned left or
## right: facing down and to the right, the axe lands to the right, so the tree
## it fells had better be the one on the right. It also means he cannot fell a
## tree he is only touching at the corner.
func facing_step() -> Vector2i:
	if _heading == SOUTH:
		return Vector2i.DOWN
	if _heading == NORTH:
		return Vector2i.UP
	return Vector2i.LEFT if _facing_left else Vector2i.RIGHT


## Brings the heading one eighth of a turn closer to where the keys point.
##
## The first eighth is immediate and each one after it waits `turn_step`, so a
## small correction costs nothing and only a real about-face is seen to happen.
## A half turn has two ways round and takes the one past the camera: from east to
## west he turns to face you on the way, rather than showing you his back.
func _turn(delta: float) -> void:
	if _heading == _want:
		_turn_time = 0.0
		return
	_turn_time -= delta
	if _turn_time > 0.0:
		return
	_turn_time = turn_step
	var ahead := posmod(_want - _heading, HEADINGS)
	var way := 1 if ahead * 2 < HEADINGS else -1
	if ahead * 2 == HEADINGS:
		way = 1 if posmod(SOUTH - _heading, HEADINGS) * 2 < HEADINGS else -1
	_heading = posmod(_heading + way, HEADINGS)
	if _heading in [SOUTH_WEST, WEST, NORTH_WEST]:
		_face(true)
	elif _heading in [SOUTH_EAST, EAST, NORTH_EAST]:
		_face(false)


## Remembers the last way he turned sideways, and points the action sheets that
## way. Only those: the walk sheet has every heading drawn and is never mirrored.
func _face(left: bool) -> void:
	_facing_left = left
	for sheet in _sheets:
		sheet.flip_h = left


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("plant"):
		plant_requested.emit()
	elif event.is_action_pressed("gather"):
		gather_requested.emit()
