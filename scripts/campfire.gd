class_name Campfire
extends Node2D

## A fire, lit where you put it, and the only place you can sleep.
##
## Drawn rather than sprited, for the reason the shoals are: a fire is not a
## shape, it is a movement. A four-frame sprite of a flame loops, and a loop you
## can see the period of stops looking like fire; three tongues each breathing on
## a different beat never repeat. The stones and the logs around it are shapes and
## are drawn as shapes, and they are what say where the fire *is* when the flames
## are low.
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

## The hearth, in pixels out from the cell centre.
const STONES := 7
const RING := 11.0
const STONE_SIZE := Vector2(5.0, 4.0)

## The flames: how many tongues, how tall the tallest gets, how much of that is
## the flicker, and how fast each one breathes.
const TONGUES := 3
const FLAME_H := 17.0
const FLICKER := 5.0
const BEAT := [3.1, 4.3, 5.7]

const STONE := Color(0.62, 0.60, 0.58)
const STONE_DARK := Color(0.34, 0.33, 0.32)
const LOG := Color(0.36, 0.24, 0.15)
const LOG_LIT := Color(0.58, 0.36, 0.18)
const EMBER := Color(1.00, 0.52, 0.16)
const FLAME := Color(1.00, 0.76, 0.26)
const FLAME_CORE := Color(1.00, 0.95, 0.70)
const GLOW := Color(1.00, 0.63, 0.25, 0.13)

## How far the glow reaches, and how much it breathes with the flames.
const GLOW_REACH := 26.0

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


func _draw() -> void:
	# The light it throws, under everything else so the flames sit in it.
	var breath := 1.0 + sin(_time * 2.7) * 0.06
	draw_circle(Vector2.ZERO, GLOW_REACH * breath, GLOW)

	# The two logs, crossed, drawn before the stones so the ring holds them in.
	draw_rect(Rect2(Vector2(-9.0, -2.0), Vector2(18.0, 3.0)), LOG)
	draw_rect(Rect2(Vector2(-3.0, -6.0), Vector2(5.0, 10.0)), LOG)
	draw_rect(Rect2(Vector2(-9.0, -2.0), Vector2(18.0, 1.0)), LOG_LIT)

	# The embers under the flames. They are what stays bright when a tongue is at
	# the bottom of its breath, so the fire never goes dark between beats.
	draw_rect(Rect2(Vector2(-5.0, -3.0), Vector2(10.0, 3.0)), EMBER)

	for i in TONGUES:
		_draw_tongue(i)

	# The hearth stones, last: they overlap the base of the flames, which is what
	# makes the fire read as burning *inside* the ring rather than on top of it.
	for i in STONES:
		var angle := TAU * i / STONES
		var at := Vector2(cos(angle) * RING, sin(angle) * RING * 0.55 + 2.0)
		draw_rect(Rect2(at - STONE_SIZE * 0.5, STONE_SIZE), STONE)
		draw_rect(Rect2(at + Vector2(-STONE_SIZE.x * 0.5, STONE_SIZE.y * 0.5 - 1.0),
			Vector2(STONE_SIZE.x, 1.0)), STONE_DARK)


## One tongue of flame: a triangle whose tip breathes, leaning the way the last
## one did not. Two of them would pulse together; three on prime-ish periods do
## not come back into step for long enough that it never reads as a loop.
func _draw_tongue(i: int) -> void:
	var lean := (float(i) / (TONGUES - 1) - 0.5) * 9.0
	var tall: float = FLAME_H - absf(lean) * 0.5 + sin(_time * BEAT[i] + i) * FLICKER
	var base := Vector2(lean, -1.0)
	var wide := 4.0 - absf(lean) * 0.15
	draw_colored_polygon(PackedVector2Array([
		base + Vector2(-wide, 0.0),
		base + Vector2(wide, 0.0),
		base + Vector2(lean * 0.4, -tall)]), FLAME)
	# A pale core, half as tall, so the flame has a hot middle instead of one
	# flat gold.
	draw_colored_polygon(PackedVector2Array([
		base + Vector2(-wide * 0.45, 0.0),
		base + Vector2(wide * 0.45, 0.0),
		base + Vector2(lean * 0.2, -tall * 0.5)]), FLAME_CORE)
