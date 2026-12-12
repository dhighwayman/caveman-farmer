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
## `Player` drives it: where the fists are, how far through the cast he is,
## where the float lands, and how the wait ended (`reel`). It knows nothing
## about fish but what the float shows: the nibbles before a bite, and the one
## on the end of the line coming up out of the water.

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

## Seconds after the float lands that something down there tries it: each one a
## dip of the float and a ring on the water. The bite itself is the end of the
## wait, when `main.gd` says how it went.
const NIBBLES := [1.3, 1.9, 2.4]
const NIBBLE := 0.16
## How long a ring takes to spread and fade, and how wide it gets.
const RIPPLE := 0.9
const RIPPLE_SIZE := Vector2(9.0, 4.0)
const RIPPLE_TONE := Color(0.90, 0.96, 1.0)
## How long a fish takes to come up the line to his hands, and how high it swings.
const REEL := 0.4
const REEL_HIGH := 14.0

var heading := Player.SOUTH
## Where the float goes, relative to his feet.
var target := Vector2.ZERO
## 0 with the rod over his shoulder, 1 with it out and the float on the water.
var cast := 0.0:
	set(value):
		cast = value
		if cast < 1.0:
			_wet = 0.0
			_reeled = -1.0

var _time := 0.0
## How long the float has been on the water.
var _wet := 0.0
## How long since the wait ended, or -1 while it has not; and whether there was
## a fish.
var _reeled := -1.0
var _caught := false


## The wait is over: with `caught`, the fish comes up out of the water on the
## line; without, the float bobs up on a slack line.
func reel(caught: bool) -> void:
	_reeled = 0.0
	_caught = caught


func _process(delta: float) -> void:
	if visible:
		_time += delta
		if cast >= 1.0:
			_wet += delta
		if _reeled >= 0.0:
			_reeled += delta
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
	# A fish on: the rod jerks up and back, bent with the weight, as it comes in.
	var hooked := _caught and _reeled >= 0.0
	if hooked:
		aim = aim.slerp(back, 0.45 * sin(minf(_reeled / REEL, 1.0) * PI * 0.5))
	var tip := (hand + aim * LENGTH).round()

	draw_line(hand, tip, WOOD_EDGE, 3.0)
	draw_line(hand, tip, WOOD, 1.0)

	if cast <= LET_GO:
		return
	if hooked:
		_fish_on(tip, hand + toward * 8.0)
		return
	# The float flies from the tip to the water on a little arc, then bobs; dips
	# when something tries it, and bobs up high when the wait comes up empty.
	var flight := clampf((cast - LET_GO) / (1.0 - LET_GO), 0.0, 1.0)
	var bob := roundf(sin(_time * 3.0)) if flight >= 1.0 else 0.0
	var dip := 0.0
	for at: float in NIBBLES:
		if _wet >= at and _wet < at + NIBBLE:
			dip = 2.0
	if _reeled >= 0.0:
		dip = -2.0 * maxf(0.0, 1.0 - _reeled * 3.0)
	var lands := target + Vector2(0.0, bob + dip)
	var float_at := tip.lerp(lands, flight) + Vector2(0.0, -10.0 * sin(flight * PI))
	if flight >= 1.0:
		for at: float in [0.0] + NIBBLES:
			_ripple(target, _wet - at)
	_line(tip, float_at, SAG * flight * (2.0 if _reeled >= 0.0 else 1.0))
	draw_rect(Rect2(float_at.round() + Vector2(-1, -2), Vector2(3, 2)), FLOAT_TOP)
	draw_rect(Rect2(float_at.round() + Vector2(-1, 0), Vector2(3, 1)), FLOAT_BOTTOM)


## The fish on the end of a tight line: up out of the water on an arc to `to`,
## by his hands, wriggling all the way.
func _fish_on(tip: Vector2, to: Vector2) -> void:
	var part := minf(_reeled / REEL, 1.0)
	var at := target.lerp(to, part) + Vector2(0.0, -REEL_HIGH * sin(part * PI))
	_ripple(target, _reeled)
	_line(tip, at, 0.0)
	# Hung by the mouth, which is at the top of the picture.
	School.draw_fish(self, at.round() + Vector2(0.0, 22.0), int(_time * School.FPS) % School.FRAMES,
		to.x < target.x)


## A ring spreading on the water round `at`, `age` seconds old.
func _ripple(at: Vector2, age: float) -> void:
	if age < 0.0 or age >= RIPPLE:
		return
	var part := age / RIPPLE
	var size := RIPPLE_SIZE * (0.3 + 0.7 * part)
	var points := PackedVector2Array()
	for i in 17:
		var a := TAU * i / 16.0
		points.append((at + Vector2(0.0, 1.0) + Vector2(cos(a) * size.x, sin(a) * size.y)).round())
	draw_polyline(points, Color(RIPPLE_TONE, 0.7 * (1.0 - part)), 1.0)


## The line from the tip to the float, hanging: a curve through a point `sag`
## below the middle, in short straight pieces.
func _line(from: Vector2, to: Vector2, sag: float) -> void:
	var middle := (from + to) * 0.5 + Vector2(0.0, sag)
	var points := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		points.append(from.lerp(middle, t).lerp(middle.lerp(to, t), t).round())
	draw_polyline(points, LINE, 1.0)
