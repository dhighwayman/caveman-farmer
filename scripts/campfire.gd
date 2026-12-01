class_name Campfire
extends Node2D

## A fire, lit where you put it, and the only place you can sleep.
##
## It was drawn - three tongues of flame each breathing on its own beat, a ring
## of stones split so the back half went down before the fire and the front half
## after - and the reason was that a fire is a movement rather than a shape: a
## four-frame sprite of a flame loops, and a loop you can see the period of stops
## looking like fire. PixelLab's is nine frames drawn as nine different moments,
## sparks and all, and at this rate the eye does not catch it coming round. What
## the drawing did that a sprite cannot is still drawn: the **light** it throws,
## which breathes on a beat of its own, so the two never come back into step.
##
## Four rows, each a moment of a fire's life: catching, burning, down to the
## embers on its last night - so a fire tells you it is nearly out without a
## number over it - and out: a ring of blackened stones round the ash.
##
## It is a node in `Entities` like the hut and the props, so the Y sort puts you
## behind it when you are north of it, and it holds one number: how many more
## nights it will burn. Zero is not gone. A fire used to free itself on its last
## night, and the hearth you had built went with it; now it goes out and stays
## where you put it, a ring of stones that a little wood brings back.
##
## A fire is a place you made, and the stones are the part that took making. That
## is why lighting it again costs less than a new one: the ring is already there,
## and what has burned away is the wood.

## How many nights one fire lasts. Three, so a fire is a small camp rather than a
## permanent address: enough to work a corner of the map out and come back, not
## enough to forget you ever built one.
const NIGHTS := 3
## How far over its base a cold fire's balloon ends, in pixels: above the
## stones, about where the flames would be.
const ASK_ABOVE := 34.0

## The fire, from PixelLab through `pixellab.py objects`: catching, burning and
## embers, nine frames each, and the cold hearth, one; all standing on their base
## `BASE` pixels down the cell.
const SHEET := preload("res://assets/campfire.png")
const CATCHING := 0
const BURNING := 1
const EMBERS := 2
const OUT := 3
const ROWS := 4
const FRAMES := 9
const FPS := 9.0
const BASE := 43.0

## The ring of stones, which is the part of the fire that is on the ground: its
## middle from the node, and its width, which is the whole frame. The opening
## shot reads both to land its painted fire on this one. `FOOTPRINT` is what
## blocks the way, from the node: the ring's back stones down to a little past its
## front ones, wider than it is deep like the ring seen from above. A box rather
## than a rock's disc, because a disc you meet off-centre slides you round it, and
## it has to reach past the front stones or your feet slip along them and your
## body walks through the flames.
const RING := Vector2(0.0, -13.0)
const WIDTH := 42.0
const FOOTPRINT := Rect2(-18.0, -22.0, 36.0, 26.0)

## The light it throws: how far it reaches, how strong it is at the middle, and in
## how many rings it fades out. Six is enough that the banding is invisible at
## this alpha and few enough to be free.
const GLOW_REACH := 30.0
const GLOW := Color(1.00, 0.60, 0.22)
const GLOW_ALPHA := 0.15
const GLOW_RINGS := 6

## Which cell it stands on. Set it before adding the node to the tree.
var cell := Vector2i.ZERO

## The hearth in the clearing, `World.HEARTH`: it was burning before you woke
## and it never goes out, which is what makes it the middle of the place rather
## than one more camp. Set before adding the node to the tree.
var everlasting := false

var _nights := NIGHTS
var _time := 0.0
## The balloon over a cold one, asking for its wood, and what it asked last.
var _asking: Speech
var _asked := {}


func _ready() -> void:
	# Always, so a fire keeps flickering behind the workshop screen. It costs
	# nothing and a frozen fire under a paused menu looks broken.
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Already roaring: nobody saw it catch.
	if everlasting:
		_time = float(FRAMES) / FPS
	_asking = Speech.new()
	_asking.above = ASK_ABOVE
	add_child(_asking)


## Says over itself, cold, what it takes to burn again - `wants`, in pictures -
## or stops saying it. A fire asks for its own wood, the way a building asks for
## its materials. Asked every frame, so it only speaks up when that changes.
func ask(on: bool, wants: Dictionary) -> void:
	var wanted := wants if on and not lit() else {}
	if wanted == _asked:
		return
	_asked = wanted
	if wanted.is_empty():
		_asking.release()
	else:
		_asking.hold(Speech.signs(wanted) + [&"arrow", &"fire"])


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## How many nights are left in it. Zero is a cold hearth.
func nights() -> int:
	return _nights


func lit() -> bool:
	return _nights > 0


## Sets how many nights are left, for a saved game. Zero is a cold hearth, drawn
## as one from the first frame.
func resume(nights: int) -> void:
	_nights = nights
	set_process(lit())
	queue_redraw()


## Burns one night. The fire is what makes sleeping possible, so it is also what
## makes sleeping cost something other than the night itself.
func burn() -> void:
	if everlasting:
		return
	_nights -= 1
	if _nights <= 0:
		# Nothing moves on a cold hearth, so there is nothing to redraw.
		set_process(false)
		queue_redraw()


## Lights it again with a full stack of nights. From the first frame of catching,
## because a fire that comes back already roaring has skipped the part where you
## got it going.
func relight() -> void:
	_nights = NIGHTS
	_time = 0.0
	set_process(true)


## Back to front, which is the whole of why it reads as a hearth: the light, the
## stones behind it, what is burning, and then the stones in front of it.
func _draw() -> void:
	var size := SHEET.get_size() / Vector2(FRAMES, ROWS)
	if not lit():
		draw_texture_rect_region(SHEET, Rect2(Vector2(-size.x * 0.5, -BASE), size),
			Rect2(Vector2(0, OUT) * size, size))
		return
	_glow(1.0 + sin(_time * 2.7) * 0.05)
	var row := BURNING
	var frame := int(_time * FPS)
	if frame < FRAMES:
		row = CATCHING
	elif _nights <= 1:
		row = EMBERS
	draw_texture_rect_region(SHEET, Rect2(Vector2(-size.x * 0.5, -BASE), size),
		Rect2(Vector2(frame % FRAMES, row) * size, size))


func _glow(breath: float) -> void:
	for i in GLOW_RINGS:
		var at := float(GLOW_RINGS - i) / GLOW_RINGS
		draw_circle(Vector2(0.0, -2.0), GLOW_REACH * at * breath,
			Color(GLOW, GLOW_ALPHA * (1.0 - at) * (1.0 - at)))
