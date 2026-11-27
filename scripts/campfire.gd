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
## Three rows, each a moment of a fire's life: catching, burning, and down to the
## embers on its last night - so a fire tells you it is nearly out without a
## number over it.
##
## It is a node in `Entities` like the hut and the props, so the Y sort puts you
## behind it when you are north of it, and it holds one number: how many more
## nights it will burn.

## Emitted when the last night burns out and the node is about to go away.
signal died

## How many nights one fire lasts. Three, so a fire is a small camp rather than a
## permanent address: enough to work a corner of the map out and come back, not
## enough to forget you ever built one.
const NIGHTS := 3

## The fire, from PixelLab through `pixellab.py objects`: catching, burning and
## embers, nine frames each, standing on its base `BASE` pixels down the cell.
const SHEET := preload("res://assets/campfire.png")
const CATCHING := 0
const BURNING := 1
const EMBERS := 2
const FRAMES := 9
const FPS := 9.0
const BASE := 43.0

## The light it throws: how far it reaches, how strong it is at the middle, and in
## how many rings it fades out. Six is enough that the banding is invisible at
## this alpha and few enough to be free.
const GLOW_REACH := 30.0
const GLOW := Color(1.00, 0.60, 0.22)
const GLOW_ALPHA := 0.15
const GLOW_RINGS := 6

## Which cell it stands on. Set it before adding the node to the tree.
var cell := Vector2i.ZERO

var _nights := NIGHTS
var _time := 0.0


func _ready() -> void:
	# Always, so a fire keeps flickering behind the workshop screen. It costs
	# nothing and a frozen fire under a paused menu looks broken.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## How many nights are left in it. Zero never happens: the fire frees itself.
func nights() -> int:
	return _nights


## Burns one night. The fire is what makes sleeping possible, so it is also what
## makes sleeping cost something other than the night itself.
func burn() -> void:
	_nights -= 1
	if _nights <= 0:
		died.emit()
		queue_free()


## Back to front, which is the whole of why it reads as a hearth: the light, the
## stones behind it, what is burning, and then the stones in front of it.
func _draw() -> void:
	_glow(1.0 + sin(_time * 2.7) * 0.05)
	var row := BURNING
	var frame := int(_time * FPS)
	if frame < FRAMES:
		row = CATCHING
	elif _nights <= 1:
		row = EMBERS
	var size := SHEET.get_size() / Vector2(FRAMES, 3)
	draw_texture_rect_region(SHEET, Rect2(Vector2(-size.x * 0.5, -BASE), size),
		Rect2(Vector2(frame % FRAMES, row) * size, size))


func _glow(breath: float) -> void:
	for i in GLOW_RINGS:
		var at := float(GLOW_RINGS - i) / GLOW_RINGS
		draw_circle(Vector2(0.0, -2.0), GLOW_REACH * at * breath,
			Color(GLOW, GLOW_ALPHA * (1.0 - at) * (1.0 - at)))
