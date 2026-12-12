extends Node2D

## Where the fish are, as bubbles coming up through the water.
##
## This is the one thing on screen that has to say "something is alive under
## there" without ever showing a fish, and it is also what stops fishing from
## being a key you press anywhere along the bank: the river tells you where. It
## used to be rings drawn spreading on the water; it is PixelLab's bubbles now,
## the last row of `fx.png`, looped rather than played once - one node drawing
## every shoal in sight, because there can be dozens. Under the bubbles are the
## fish themselves, as shadows that now and then leap (`School`).

## How fast the bubbles come up. Slow, because a shoal is a fish idling.
const FPS := 7.0

var _spots: Array[Vector2] = []
var _time := 0.0
## The shoals a cast from where you stand would reach, ringed. Empty unless the
## rod is in your hands: without it there is nothing to reach with.
var _reach: Array[Vector2] = []
## The fish swimming to your float, if a line is out: see `School.draw`.
var _lure := {}

## The ring round a shoal you can reach: how wide, and how it breathes. Wider than
## the bubbles, so it reads as "this one" around them rather than on top of them.
const RING := Vector2(13.0, 6.0)
const RING_TONE := Color(1.0, 0.95, 0.70)


## Rings the shoals in reach, or none. The answer to "can I fish from here", put on
## the water rather than in a corner, because the water is where you are looking.
func show_reach(spots: Array) -> void:
	_reach.assign(spots)
	queue_redraw()


func show_spots(spots: Array) -> void:
	_spots.assign(spots)
	if not _lure.is_empty() and not _spots.has(_lure["at"]):
		_lure = {}
	set_process(not _spots.is_empty())
	queue_redraw()


## A line has gone out at the shoal at `at`, and its float will land on it:
## one of its fish goes over to look.
func lure(at: Vector2) -> void:
	_lure = {"at": at, "since": _time, "fled": -1.0}


## The hook came up empty: the fish that was at the float bolts.
func scare() -> void:
	if not _lure.is_empty():
		_lure["fled"] = _time


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var breath := 0.6 + 0.4 * sin(_time * 4.0)
	for at: Vector2 in _reach:
		_ring(at + Vector2(0.0, 4.0), Color(RING_TONE, 0.85 * breath))
	School.draw(self, _spots, _time, _lure)
	for i in _spots.size():
		# Staggered by shoal so the whole river does not bubble in time.
		var frame := int(_time * FPS + i * 3.7) % Puff.FRAMES
		Puff.draw_frame(self, Puff.BUBBLES, frame,
			_spots[i] + Vector2(0.0, Puff.BASE * 0.5))


## An ellipse, because the water is seen from above at a slant and a circle on it
## would stand up off the surface.
func _ring(centre: Vector2, tone: Color) -> void:
	var points := PackedVector2Array()
	for i in 25:
		var a := TAU * i / 24.0
		points.append(centre + Vector2(cos(a) * RING.x, sin(a) * RING.y))
	draw_polyline(points, tone, 1.0)
