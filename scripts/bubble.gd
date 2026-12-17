class_name Bubble
extends Control

## The thought bubble: a slab of rock with a row of pictures on it and three
## dots trailing down towards whoever is thinking it.
##
## Drawn, like the rest of the small interface: the slab has to be exactly as
## wide as the row it holds, and a panel that measures its own contents cannot be
## a stretched nine-patch without lying about one or the other.
##
## The control itself covers the whole screen and does its own centring inside
## `_draw`, which is why there is no layout here at all - a bubble that changes
## size every time it speaks would otherwise spend its life fighting a container.
##
## It arrives rather than appearing. `pop` runs from 0 to 1 while it does, and
## everything about the arrival is read off that one number: the box floats up
## the last few pixels from the caveman's side of the screen, the three dots come
## in one after the other from the bottom, and the frame flares pale and settles.
## Nothing here scales - the pop is whole pixels and colour only, because pixel
## art tweened through fractional scales goes to mush.

## How far below the top of the screen the box sits: clear of the top edge,
## and above the caveman, who is in the middle.
const FROM_TOP := 62.0

## The box around the pictures, and the dots under it.
const PAD := Vector2(9.0, 7.0)
const NOTCH := 3.0
const DOTS := 3
const DOT_STEP := 7.0

const BACK := Color(0.09, 0.08, 0.06, 0.90)
const FRAME := Color(0.72, 0.62, 0.44)

## What the frame flares to on the way in, and how far below its place the box
## starts. Five pixels is enough to read as movement.
const FLARE := Color(1.00, 0.93, 0.70)
const RISE := 5.0

## Pictures, because there are no words yet: what he works out - that he wants a
## roof, what it takes, where it goes - is thought in the drawings of his time: ochre and charcoal on a slab of rock, the way they were painted on cave
## walls. The drawings are PixelLab's (`assets/ui/glyphs.png`, through
## `pixellab.py objects`, one column each in `GLYPHS` order), drawn at their own
## size like every other picture in the game. `arrow` reads as "makes" and
## `plus` as "and".
const SIGNS := preload("res://assets/ui/glyphs.png")
const GLYPHS := [&"house", &"wood", &"stone", &"herb", &"plot", &"arrow", &"plus",
	&"axe", &"pick", &"hoe", &"rod", &"fire", &"sleep", &"energy", &"full", &"tired",
	&"spear", &"meat", &"hello", &"bag", &"store", &"fist", &"oak", &"obsidian", &"flax", &"resin",
	&"yew"]
const GLYPH := Vector2(28.0, 30.0)
const GLYPH_GAP := 6.0
const ROCK := Color(0.80, 0.71, 0.55, 0.96)

var _signs: Array = []

## How far into its arrival the bubble is: 0 the instant it is given something to
## say, 1 once it has settled. `thought.gd` tweens it.
var pop := 1.0:
	set(value):
		pop = value
		queue_redraw()


## One pictogram centred in `box`, cut down to it where its cell is bigger: the
## drawing sits in the middle of its canvas, so only empty canvas is lost. For
## the places that show one outside a balloon, like the hands' slot in the
## quick bar, at its own size like every other picture.
static func draw_glyph(canvas: CanvasItem, name: StringName, box: Rect2) -> void:
	var size := GLYPH.min(box.size)
	var cell := Rect2((Vector2(GLYPHS.find(name) * GLYPH.x, 0.0) + (GLYPH - size) * 0.5).round(), size)
	canvas.draw_texture_rect_region(SIGNS,
		Rect2((box.position + (box.size - size) * 0.5).round(), size), cell)


## Thinks a row of pictures: names from `GLYPHS`, left to right.
func show_signs(signs: Array) -> void:
	_signs = signs
	queue_redraw()


func _draw() -> void:
	if not _signs.is_empty():
		_draw_signs()


## A row of glyphs on a slab of rock, framed, with the dots under it.
func _draw_signs() -> void:
	var row := Vector2(_signs.size() * GLYPH.x + (_signs.size() - 1) * GLYPH_GAP, GLYPH.y)
	var box := Rect2(
		Vector2(roundf((size.x - row.x) * 0.5 - PAD.x),
			FROM_TOP + roundf((1.0 - pop) * RISE)),
		(row + PAD * 2.0).ceil())
	_panel(box, ROCK)
	var at := box.position + PAD
	for name: StringName in _signs:
		draw_texture_rect_region(SIGNS, Rect2(at, GLYPH),
			Rect2(Vector2(GLYPHS.find(name) * GLYPH.x, 0.0), GLYPH))
		at.x += GLYPH.x + GLYPH_GAP
	_dots(box, ROCK)


## The panel: a rectangle with its four corner pixels taken off. Rounding a
## corner at this scale is not a curve, it is a missing pixel, and drawing three
## rectangles instead of one is the cheapest way to say so.
func _panel(box: Rect2, back := BACK) -> void:
	var frame := FRAME.lerp(FLARE, 1.0 - pop)
	draw_rect(Rect2(box.position + Vector2(0.0, NOTCH),
		Vector2(box.size.x, box.size.y - NOTCH * 2.0)), back)
	draw_rect(Rect2(box.position + Vector2(NOTCH, 0.0),
		Vector2(box.size.x - NOTCH * 2.0, box.size.y)), back)
	# The frame, as four lines rather than an outlined rect, so it follows the
	# notches instead of squaring them off again.
	var left := box.position.x
	var right := box.end.x
	var top := box.position.y
	var bottom := box.end.y
	draw_line(Vector2(left + NOTCH, top), Vector2(right - NOTCH, top), frame, 1.0)
	draw_line(Vector2(left + NOTCH, bottom), Vector2(right - NOTCH, bottom),
		frame, 1.0)
	draw_line(Vector2(left, top + NOTCH), Vector2(left, bottom - NOTCH), frame, 1.0)
	draw_line(Vector2(right, top + NOTCH), Vector2(right, bottom - NOTCH),
		frame, 1.0)


## The three dots, getting smaller as they go down, so the bubble reads as
## thinking rather than as speech. They hang from the middle of the box, pointing
## at the caveman, who is always in the middle of the screen.
##
## On the way in they arrive from him upwards, the furthest one first, which is
## the order that reads as a thought travelling rather than as a panel switching
## on. `DOTS + 1` steps rather than `DOTS`, so the last dot lands before the pop
## is over instead of exactly on it.
func _dots(box: Rect2, back := BACK) -> void:
	for i in DOTS:
		if pop * (DOTS + 1) < DOTS - i:
			continue
		var radius := 3.0 - i * 0.7
		var at := Vector2(box.get_center().x - 14.0,
			box.end.y + 4.0 + i * DOT_STEP)
		draw_circle(at, radius + 1.0, FRAME.lerp(FLARE, 1.0 - pop))
		draw_circle(at, radius, back)
