class_name Climb
extends RefCounted

## Getting up and down a step in the land, for anyone who walks: the player
## and every villager hold one. The steps change nothing about where you can
## go (`World.tier_at`), and walking straight over a face of rock at the same
## pace read as gliding over a painting of one. So whoever crosses one makes
## the gesture, and each is a lift of the sprite in whole pixels, the feet
## never leaving the ground's line:
## - Up a face they climb: heaves (`PULL` long, `SCRAMBLE` of their pace on
##   average, almost still between two), the body bobbing with each, and at
##   the top they pull themselves over with a hop (`HOP_UP`).
## - Off the edge they jump: `JUMP_FOR` long at a bound (`LEAP`), the body
##   rising `HOP_DOWN` and then falling under gravity to the feet, which have
##   gone on down the face, so it reads as a drop and not a step; `landed`
##   says when they touch down, for a footfall.
## - A step seen from the side is a smaller hop (`SIDE_HOP`).
## `airborne` is true in the air, for holding a stride frame meanwhile.

const HOP_FOR := 0.22
const HOP_UP := 5.0
const SIDE_HOP := 3.0
const JUMP_FOR := 0.34
const HOP_DOWN := 5.0
const LEAP := 1.4
## About how far the feet go in a jump (a walker at `LEAP` for `JUMP_FOR`):
## what the body lags them by, at most a quarter of it.
const FALL := 40.0
const SCRAMBLE := 0.4
const PULL := 0.32
const BOB := 3.0
## How far north of the feet the top of a face is looked for: a face is
## `Ground.FACE` pixels a step, and feet that far below a higher step are on it.
const FACE_REACH := 12.0

## Point -> the step there, or -1 where no step shows (indoors, on a path or
## in water: a path is the ramp). Handed in by whoever knows; unset, nothing
## happens.
var ground := Callable()

var _was := -1
var _hop := 0.0
var _long := 0.0
var _height := 0.0
var _down := false
var _climb := 0.0
## Whether the last `step` touched down from a jump.
var landed := false


## Whether they are in the air, mid-hop or mid-jump.
func airborne() -> bool:
	return _hop > 0.0


## One frame of walking at `at` towards `way`: `x` is what to multiply the
## pace by, `y` how many pixels to lift the sprite.
func step(at: Vector2, way: Vector2, delta: float) -> Vector2:
	if not ground.is_valid():
		return Vector2(1.0, 0.0)
	var here: int = ground.call(at)
	if here >= 0 and _was >= 0 and here != _was and _hop <= 0.0:
		_down = here < _was
		var across := absf(way.x) > absf(way.y)
		if across:
			_height = SIDE_HOP
			_long = HOP_FOR
			_down = false
		elif _down:
			_height = HOP_DOWN
			_long = JUMP_FOR
		else:
			_height = HOP_UP
			_long = HOP_FOR
		_hop = _long
	_was = here
	landed = false
	if _hop > 0.0:
		_hop = maxf(_hop - delta, 0.0)
		var t := 1.0 - _hop / _long
		var lift := sin(PI * t) * _height
		if not _down:
			return Vector2(1.0, roundf(lift))
		# The feet go on down the face at `LEAP`; the body hangs over the edge
		# and then drops to them: how far the feet have come less how far a
		# falling body has, which is a parabola, t(1 - t).
		landed = _hop <= 0.0
		return Vector2(LEAP, roundf(lift + FALL * t * (1.0 - t)))
	if here >= 0 and way.y < -0.3 \
			and int(ground.call(at - Vector2(0.0, FACE_REACH))) > here:
		# Climbing: a heave, then a breath; the body rises a little ahead of
		# the feet on each heave.
		_climb += delta
		var heave := maxf(sin(TAU * _climb / PULL), 0.0)
		return Vector2(SCRAMBLE * (0.15 + 2.6 * heave), roundf(heave * BOB))
	_climb = 0.0
	return Vector2(1.0, 0.0)
