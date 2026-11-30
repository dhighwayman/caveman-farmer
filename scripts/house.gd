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
## in, with more in them than the drawing ever had, and `SIZE` had been three since
## the day it was written. So the stages are pictures now, one per row of
## `house.png`, and the finished house has smoke coming out of it, which is the
## one thing that says somebody lives there. The house grew to five cells, and
## PixelLab drew it again, bigger, with the small hut as its style reference -
## but its smoke came out as white sticks, so the smoke is drawn here instead,
## the way the fire's glow is: a few puffs that rise, drift and thin out.

## How many cells on a side. Odd, so it can be centred on the cell you are
## standing on when you found it — you build the house around yourself. Five,
## where it was three: a house for a family in the middle of a clearing for a
## village, and big enough that walking round it to build it is a walk.
const SIZE := 5

const FLOOR := 0
const WALLS := 1
const ROOF := 2
## Nothing left to build.
const DONE := 3

## What each stage takes out of your bag and out of you. The materials are the
## obvious ones — stones underfoot, logs standing up, straw overhead — which is
## what lets you read the costs without a legend, and the energy is priced so that
## no stage fits in a single tired afternoon.
##
## `acts` is the gesture he works it with and `chips` what flies off each time -
## stones are set down crouching, logs are knocked in with both fists, and thatch
## is bent over and tucked - so that walking round the plot raising a stage looks
## like the stage it is.
const STAGES := [
	{"name": "Suelo", "costs": {&"stone": 8, &"wood": 2}, "energy": 10,
		"acts": Player.PLANT, "chips": Puff.STONE},
	{"name": "Paredes", "costs": {&"wood": 14}, "energy": 14,
		"acts": Player.SWING, "chips": Puff.WOOD},
	{"name": "Tejado", "costs": {&"herb": 10, &"wood": 4}, "energy": 12,
		"acts": Player.PICK, "chips": Puff.LEAVES},
]

## Where he goes to work on it, in cells from the middle, in the order he goes:
## round it clockwise from the front, one step outside the plot, stopping to work
## at the middle of each side (`true`) and only passing the corners (`false`),
## so he walks round the house rather than through it.
const ROUND := [
	[Vector2i(0, 3), true], [Vector2i(-3, 3), false], [Vector2i(-3, 0), true],
	[Vector2i(-3, -3), false], [Vector2i(0, -3), true], [Vector2i(3, -3), false],
	[Vector2i(3, 0), true], [Vector2i(3, 3), false], [Vector2i(0, 3), false],
]

## The three stages, from PixelLab through `pixellab.py objects`: the floor, the
## walls, and the finished house with its smoke, standing on their base `BASE`
## pixels down the cell. The base goes on the near edge of the plot, which is
## where the front of the house meets the ground.
const SHEET := preload("res://assets/house.png")
const BASE := 133.0

## Where the smoke comes out, from the top left of the picture: a gap in the
## thatch two thirds of the way along the ridge, read off the sheet by eye.
const CHIMNEY := Vector2(100.0, 18.0)
## How many puffs are in the air at once, how long each one lasts, how high it
## gets and how far the wind takes it.
const PUFFS := 4
const PUFF_LIFE := 3.2
const PUFF_RISE := 30.0
const PUFF_DRIFT := 9.0
const SMOKE := Color(0.86, 0.85, 0.82)

## How much of the hut is left standing while you are inside it, so you can see
## yourself indoors, and how long it takes to get out of the way.
const ROOF_INSIDE := 0.25
const FADE := 0.18

## Which cell the house is centred on. Set it before adding the node to the tree.
var origin := Vector2i.ZERO

var _built := 0
## How much of the next stage is up, while he is building it: 0 is none of it,
## and it rises from the ground as he works.
var _rising := 0.0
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
	# A plot with nothing on it: the floor is the first thing that is built, and
	# it is built the way the other two are.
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
	_rising = 0.0
	set_process(finished())
	queue_redraw()


## Raises the stage being built to `part` of the way up, while he works on it.
func rise(part: float) -> void:
	_rising = part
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
## hide you - the floor has nothing to see through - and over it, the next one as
## far up as he has got with it: its picture cut off at that height, so a wall
## climbs out of the floor and the thatch is laid from the eaves to the ridge.
func _draw() -> void:
	var size := SHEET.get_size() / Vector2(1, STAGES.size())
	var front := SIZE * Grid.TILE_SIZE.y * 0.5
	var at := Vector2(-size.x * 0.5, front - BASE)
	if _built > 0:
		var tone := Color(1.0, 1.0, 1.0, _roof if _built > 1 else 1.0)
		draw_texture_rect_region(SHEET, Rect2(at, size),
			Rect2(Vector2(0, _built - 1) * size, size), tone)
	if _rising > 0.0 and not finished():
		var tall := roundf(size.y * _rising)
		var cut := Vector2(0.0, size.y - tall)
		draw_texture_rect_region(SHEET, Rect2(at + cut, Vector2(size.x, tall)),
			Rect2(Vector2(0, _built) * size + cut, Vector2(size.x, tall)))
	if finished():
		_smoke(at + CHIMNEY)


## Puffs on a staggered loop: each one is born small at the chimney, swells,
## leans with the wind and fades, and the next one is already on its way. Whole
## pixels, like everything else drawn over the art.
func _smoke(from: Vector2) -> void:
	var tone := Color(SMOKE, SMOKE.a * _roof)
	for i in PUFFS:
		var age := fmod(_time / PUFF_LIFE + float(i) / PUFFS, 1.0)
		var where := from + Vector2(sin(age * 4.0 + i) * 2.0 + age * PUFF_DRIFT,
			-age * PUFF_RISE)
		draw_circle(where.round(), roundf(2.0 + age * 3.5),
			Color(tone, tone.a * 0.8 * (1.0 - age)))
