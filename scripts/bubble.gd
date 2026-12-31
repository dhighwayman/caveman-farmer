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

## The box around the pictures - the balloon's slab of stone (`Speech.stone`) -
## and the dots under it, of the same stone.
const PAD := Vector2(9.0, 7.0)
const DOTS := 3
const DOT_STEP := 7.0

## What the slab flares to on the way in, brighter than itself, and how far
## below its place the box starts. Five pixels is enough to read as movement.
const FLARE := Color(1.30, 1.25, 1.10)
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
	&"yew", &"stamina", &"hunger", &"roast_meat", &"roast_fish", &"drowsy", &"paws", &"fossil"]
const GLYPH := Vector2(28.0, 30.0)
const GLYPH_GAP := 6.0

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


## A row of glyphs on the slab of stone, with the dots under it.
func _draw_signs() -> void:
	var row := Vector2(_signs.size() * GLYPH.x + (_signs.size() - 1) * GLYPH_GAP, GLYPH.y)
	var box := Rect2(
		Vector2(roundf((size.x - row.x) * 0.5 - PAD.x),
			FROM_TOP + roundf((1.0 - pop) * RISE)),
		(row + PAD * 2.0).ceil())
	Speech.stone(get_canvas_item(), box, Color.WHITE.lerp(FLARE, 1.0 - pop))
	var at := box.position + PAD
	for name: StringName in _signs:
		draw_texture_rect_region(SIGNS, Rect2(at, GLYPH),
			Rect2(Vector2(GLYPHS.find(name) * GLYPH.x, 0.0), GLYPH))
		at.x += GLYPH.x + GLYPH_GAP
	_dots(box, Speech.STONE)


## The three dots, getting smaller as they go down, so the bubble reads as
## thinking rather than as speech. They hang from the middle of the box, pointing
## at the caveman, who is always in the middle of the screen.
##
## On the way in they arrive from him upwards, the furthest one first, which is
## the order that reads as a thought travelling rather than as a panel switching
## on. `DOTS + 1` steps rather than `DOTS`, so the last dot lands before the pop
## is over instead of exactly on it.
func _dots(box: Rect2, back: Color) -> void:
	for i in DOTS:
		if pop * (DOTS + 1) < DOTS - i:
			continue
		var radius := 3.0 - i * 0.7
		var at := Vector2(box.get_center().x - 14.0,
			box.end.y + 4.0 + i * DOT_STEP)
		draw_circle(at, radius + 1.0, Speech.OUTLINE)
		draw_circle(at, radius, back)
