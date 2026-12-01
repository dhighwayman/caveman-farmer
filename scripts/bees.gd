class_name Bees
extends Node2D

## A bee or two round a flower, now and then.
##
## Drawn, not imported, like the rest of the small things: a bee on this screen
## is a few pixels of body and a flicker of wing, and a PixelLab sprite of that
## would be a picture of a dozen pixels. It is a child of the flower it visits, so
## it is made and freed with the flower (`ground.gd`'s `_show_flowers`) and costs
## nothing anywhere you are not looking.
##
## Only some flowers ever get one (`SHARE`), and those only for part of a visit
## (`STAY` of every `VISIT`): the bees fly in from off to one side, wander round
## the flower head and fly off again. Each flower is at its own point in that
## cycle (`salt`), so a meadow has a bee here and a bee there and never all at
## once.

## How many flowers in a hundred have bees at all.
const SHARE := 10
## Seconds from one visit to the next, and the part of it they are there for.
const VISIT := 16.0
const STAY := 0.4
## How long, as a share of the stay, coming in and going off take.
const FLIGHT := 0.18
## How far round the flower a bee wanders, and how high over its base it
## hovers: over the flower heads rather than on them, because an amber bee on a
## dandelion is a bee nobody sees.
const ORBIT := Vector2(10.0, 4.0)
const HOVER := 33.0
## How far away it comes in from.
const AWAY := Vector2(70.0, -40.0)

const BODY := Color(0.86, 0.55, 0.10)
const STRIPE := Color(0.10, 0.07, 0.05)
const WING := Color(0.96, 0.98, 1.0, 0.95)

## No bees at night. Written by `main.gd` when the phase changes, because it is
## the clock's to know and there may be hundreds of these.
static var out := true

## Where this flower's visit is in the cycle, 0 to 1, and how many come.
var salt := 0.0
var count := 1

var _time := 0.0
var _was_showing := true


func _process(delta: float) -> void:
	_time += delta
	# Redrawn only while there is a bee to draw, or on the frame the last one
	# leaves: most of a visit, and all night, there is nothing here.
	var showing := out and fmod(_time / VISIT + salt, 1.0) <= STAY
	if showing or _was_showing:
		queue_redraw()
	_was_showing = showing


func _draw() -> void:
	if not out:
		return
	var cycle := fmod(_time / VISIT + salt, 1.0)
	if cycle > STAY:
		return
	# 0 while flying in or off, 1 once there: the swirl round the flower is the
	# same throughout and the distance is laid on top of it.
	var there := clampf(minf(cycle, STAY - cycle) / (STAY * FLIGHT), 0.0, 1.0)
	var coming := cycle < STAY * 0.5
	for i in count:
		var turn := _time * (2.6 + i * 0.9) + i * 2.4 + salt * 40.0
		var at := Vector2(cos(turn), sin(turn * 1.7)) * ORBIT + Vector2(0.0, -HOVER)
		var off := AWAY * Vector2(-1.0 if coming else 1.0, 1.0)
		at += off * (1.0 - there) * (1.0 - there)
		at = at.round()
		# Four pixels by three, head to one side: amber with two dark bands, and
		# the head the way it is going, roughly.
		var left := sin(turn) > 0.0
		draw_rect(Rect2(at, Vector2(4.0, 3.0)), BODY)
		draw_rect(Rect2(at + Vector2(1.0, 0.0), Vector2(1.0, 3.0)), STRIPE)
		draw_rect(Rect2(at + Vector2(3.0, 0.0), Vector2(1.0, 3.0)), STRIPE)
		draw_rect(Rect2(at + Vector2(0.0 if left else 3.0, 1.0), Vector2(1.0, 1.0)),
			STRIPE)
		# The wings beat too fast to see, so they are drawn as a blur that is up
		# one frame and spread the next.
		if int(_time * 24.0 + i) % 2 == 0:
			draw_rect(Rect2(at + Vector2(0.0, -2.0), Vector2(2.0, 2.0)), WING)
			draw_rect(Rect2(at + Vector2(2.0, -2.0), Vector2(2.0, 2.0)), WING)
		else:
			draw_rect(Rect2(at + Vector2(1.0, -1.0), Vector2(2.0, 1.0)), WING)
