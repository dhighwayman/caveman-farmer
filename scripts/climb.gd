class_name Climb
extends RefCounted

## Getting up and down a step in the land, for anyone who walks: the player
## and every villager hold one. The steps change nothing about where you can
## go (`World.tier_at`), and walking straight over a face of rock at the same
## pace read as gliding over a painting of one. So whoever crosses one makes
## the gesture: up a face they scramble (`SCRAMBLE` of their pace) and hop
## onto the top; off the edge they hop down at a bound (`LEAP`); a step seen
## from the side is a smaller hop. The hop is a lift of the sprite, an arc
## `HOP_FOR` long, in whole pixels; the feet never leave the ground's line.

const HOP_FOR := 0.26
const HOP_UP := 5.0
const HOP_DOWN := 4.0
const SIDE_HOP := 2.0
const SCRAMBLE := 0.55
const LEAP := 1.5
## How far north of the feet the top of a face is looked for: a face is
## `Ground.FACE` pixels a step, and feet that far below a higher step are on it.
const FACE_REACH := 10.0

## Point -> the step there, or -1 where no step shows (indoors, on a path or
## in water: a path is the ramp). Handed in by whoever knows; unset, nothing
## happens.
var ground := Callable()

var _was := -1
var _hop := 0.0
var _height := 0.0
var _down := false


## One frame of walking at `at` towards `way`: `x` is what to multiply the
## pace by, `y` how many pixels to lift the sprite.
func step(at: Vector2, way: Vector2, delta: float) -> Vector2:
	if not ground.is_valid():
		return Vector2(1.0, 0.0)
	var here: int = ground.call(at)
	if here >= 0 and _was >= 0 and here != _was and _hop <= 0.0:
		_down = here < _was
		var across := absf(way.x) > absf(way.y)
		_height = SIDE_HOP if across else (HOP_DOWN if _down else HOP_UP)
		_hop = HOP_FOR
	_was = here
	var pace := 1.0
	var lift := 0.0
	if _hop > 0.0:
		_hop = maxf(_hop - delta, 0.0)
		lift = roundf(sin(PI * (1.0 - _hop / HOP_FOR)) * _height)
		if _down:
			pace = LEAP
	elif here >= 0 and way.y < -0.3 \
			and int(ground.call(at - Vector2(0.0, FACE_REACH))) > here:
		pace = SCRAMBLE
	return Vector2(pace, lift)

