class_name Rod
extends Node2D

## The fishing rod, the line and the float, drawn rather than imported.
##
## PixelLab was asked three times for a caveman holding one rod and drew two, or
## one with stray threads, or one from the front and none from behind - a long
## thin stick is the thing it draws worst. And a drawn rod could never have done
## the other half of the job anyway: the line has to end on the water you cast
## at, which moves with you and is not in any picture. So the sheet holds a man
## gripping nothing, and this puts the stick in his fists.
##
## `Player` drives it: where the fists are, how far through the cast he is, and
## where the float lands. It knows nothing about fish.

## Where his fists are in the gripping pose, from his feet, one per heading in
## `Player`'s clockwise order. Read off the `grip_wait` frames by eye: the hands
## move a pixel or two as he breathes, which a rod held in them hides.
const HANDS := [Vector2(9, -20), Vector2(-1, -12), Vector2(0, -19), Vector2(-14, -21),
	Vector2(-10, -18), Vector2(-15, -23), Vector2(0, -20), Vector2(14, -24)]

## The three that face away from the camera, where the rod is in front of him
## and so behind him on screen.
const AWAY := [Player.NORTH_WEST, Player.NORTH, Player.NORTH_EAST]

const LENGTH := 24.0
## How much the line hangs between the tip and the float, in pixels at its middle.
const SAG := 5.0
## How far through the cast the line leaves the tip: before this he is still
## swinging the rod forward and there is nothing to throw yet.
const LET_GO := 0.55

const WOOD := Color(0.62, 0.42, 0.22)
const WOOD_EDGE := Color(0.18, 0.10, 0.05)
const LINE := Color(0.92, 0.92, 0.86, 0.75)
const FLOAT_TOP := Color(0.90, 0.22, 0.18)
const FLOAT_BOTTOM := Color(0.96, 0.94, 0.88)

var heading := Player.SOUTH
## Where the float goes, relative to his feet.
var target := Vector2.ZERO
## 0 with the rod over his shoulder, 1 with it out and the float on the water.
var cast := 0.0

var _time := 0.0


func _process(delta: float) -> void:
	if visible:
		_time += delta
		queue_redraw()


func _draw() -> void:
	var hand: Vector2 = HANDS[heading]
	var toward := (target - hand).normalized()
	if toward == Vector2.ZERO:
		toward = Vector2.DOWN
	var up := Vector2.UP
	# Out over the water and a little up, and back over his shoulder at the start
	# of the cast: one angle swung into the other.
	var out := (toward + up * 0.6).normalized()
	var back := (-toward * 0.5 + up).normalized()
	var swing := clampf(cast / LET_GO, 0.0, 1.0)
	var aim := back.slerp(out, swing * swing)
	var tip := (hand + aim * LENGTH).round()

	draw_line(hand, tip, WOOD_EDGE, 3.0)
	draw_line(hand, tip, WOOD, 1.0)

	if cast <= LET_GO:
		return
	# The float flies from the tip to the water on a little arc, then bobs.
	var flight := clampf((cast - LET_GO) / (1.0 - LET_GO), 0.0, 1.0)
	var bob := roundf(sin(_time * 3.0)) if flight >= 1.0 else 0.0
	var lands := target + Vector2(0.0, bob)
	var float_at := tip.lerp(lands, flight) + Vector2(0.0, -10.0 * sin(flight * PI))
	_line(tip, float_at, SAG * flight)
	draw_rect(Rect2(float_at.round() + Vector2(-1, -2), Vector2(3, 2)), FLOAT_TOP)
	draw_rect(Rect2(float_at.round() + Vector2(-1, 0), Vector2(3, 1)), FLOAT_BOTTOM)


## The line from the tip to the float, hanging: a curve through a point `sag`
## below the middle, in short straight pieces.
func _line(from: Vector2, to: Vector2, sag: float) -> void:
	var middle := (from + to) * 0.5 + Vector2(0.0, sag)
	var points := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		points.append(from.lerp(middle, t).lerp(middle.lerp(to, t), t).round())
	draw_polyline(points, LINE, 1.0)
