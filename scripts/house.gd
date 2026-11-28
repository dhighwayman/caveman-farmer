class_name House
extends Node2D

## The shelter, put up in three goes: a stone floor, log walls, a thatch roof.
##
## Same shape as the props and the tools — the three stages are one behaviour with
## three sets of numbers, so `STAGES` is the whole design and how far down it you
## are is a single integer. Only a finished house is worth sleeping in, which is
## what makes the last stage feel like arriving somewhere.
##
## It used to be drawn - log walls rising up the screen from their ground lines, a
## thatch roof in courses, a ridge pole - because a hut is a box and a pitched
## roof and drawing it meant it would fit whatever `SIZE` was. PixelLab drew all
## three stages of it in the same three-quarter view the rest of the game is seen
## in, with more in them than the drawing ever had, and `SIZE` has been three since
## the day it was written. So the stages are pictures now, one per row of
## `hut.png`, and the finished hut has smoke coming out of it, which is the one
## thing that says somebody lives there.

## How many cells on a side. Odd, so it can be centred on the cell you are
## standing on when you found it — you build the house around yourself.
const SIZE := 3

const FLOOR := 0
const WALLS := 1
const ROOF := 2
## Nothing left to build.
const DONE := 3

## What each stage takes out of your bag and out of you. The materials are the
## obvious ones — stones underfoot, logs standing up, straw overhead — which is
## what lets you read the costs without a legend, and the energy is priced so that
## no stage fits in a single tired afternoon.
const STAGES := [
	{"name": "Suelo", "costs": {&"stone": 8, &"wood": 2}, "energy": 10},
	{"name": "Paredes", "costs": {&"wood": 14}, "energy": 14},
	{"name": "Tejado", "costs": {&"herb": 10, &"wood": 4}, "energy": 12},
]

## The three stages, from PixelLab through `pixellab.py objects`: the floor, the
## walls, and the finished hut with its smoke, standing on their base `BASE`
## pixels down the cell. The base goes on the near edge of the plot, which is
## where the front of the hut meets the ground.
const SHEET := preload("res://assets/hut.png")
const FRAMES := 9
const SMOKE_FPS := 6.0
const BASE := 111.0

## How much of the hut is left standing while you are inside it, so you can see
## yourself indoors, and how long it takes to get out of the way.
const ROOF_INSIDE := 0.25
const FADE := 0.18

## Which cell the house is centred on. Set it before adding the node to the tree.
var origin := Vector2i.ZERO

var _built := 0
var _time := 0.0
var _roof := 1.0
var _roof_wanted := 1.0
var _fade: Tween


## Every cell a house centred here would cover. Static because the check for
## whether there is room has to happen *before* there is a house to ask.
static func footprint(centre: Vector2i) -> Array:
	var cells := []
	var reach := SIZE / 2
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			cells.append(centre + Vector2i(x, y))
	return cells


func _ready() -> void:
	# Founding the house *is* laying its floor, so it arrives with one stage done.
	_built = 1
	set_process(false)


## Only for the smoke, so only once there is a roof for it to come out of.
func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## Which stage comes next, or `DONE`.
func next_stage() -> int:
	return _built if _built < STAGES.size() else DONE


func finished() -> bool:
	return _built >= STAGES.size()


## How many stages are up, for a saved game.
func built() -> int:
	return _built


func advance() -> void:
	_built += 1
	set_process(finished())
	queue_redraw()


func covers(cell: Vector2i) -> bool:
	var away := cell - origin
	var reach := SIZE / 2
	return absi(away.x) <= reach and absi(away.y) <= reach


## Fades the roof while you are under it. Without this the house would be a place
## you can only be told you are inside of.
func show_inside(inside: bool) -> void:
	var wanted := ROOF_INSIDE if inside else 1.0
	if is_equal_approx(_roof_wanted, wanted):
		return
	_roof_wanted = wanted
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_method(_set_roof, _roof, wanted, FADE)


func _set_roof(value: float) -> void:
	_roof = value
	queue_redraw()


## The stage that is built, faded while you are inside it once it has walls to
## hide you - the floor has nothing to see through.
func _draw() -> void:
	var size := SHEET.get_size() / Vector2(FRAMES, STAGES.size())
	var row := _built - 1
	var frame := int(_time * SMOKE_FPS) % FRAMES if finished() else 0
	var front := SIZE * Grid.TILE_SIZE.y * 0.5
	var tone := Color(1.0, 1.0, 1.0, _roof if _built > 1 else 1.0)
	draw_texture_rect_region(SHEET,
		Rect2(Vector2(-size.x * 0.5, front - BASE), size),
		Rect2(Vector2(frame, row) * size, size), tone)
