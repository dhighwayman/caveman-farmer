class_name Chart
extends Control

## The world, drawn small: one pixel for every few cells, with you on it.
##
## This is where the whole design pays for itself. The world is a *function*, so
## a map of it is that same function asked more coarsely - `World.zone_at` every
## `STEP` cells and `World.ZONES[…]["chart"]` for the colour. There is nothing to
## generate, nothing to keep in step with the terrain, and no second description
## of the map that could disagree with the first one. Add a zone and it is on the
## map, because it is a row and the row has a colour in it.
##
## The sampling happens once, into an `Image`, and never again: the geography
## cannot change, so a map that rebuilt itself every time you opened it would be
## doing 19600 hashes to arrive at the same picture.

## How many cells go into one pixel of the map, and how many screen pixels that
## pixel is drawn as. Two and three: 280 cells become 140 pixels become a 420
## pixel square, which on a 960x540 screen is as big as a map can be and still
## leave room for its frame and a line of text under it.
##
## `ZOOM` is a whole number and has to stay one. The sampled map is pixel art like
## everything else, and three times is three times; at 3.1 the river would be two
## pixels wide in some places and three in others, which is the one thing that
## makes a map look broken rather than coarse.
const STEP := 2
const ZOOM := 3

## What you have put on the map yourself, drawn over the terrain. Three pixels
## square, which is the smallest a thing can be and still be found.
const MARK := 3.0

const BACK := Color(0.09, 0.08, 0.06, 0.94)
const FRAME := Color(0.72, 0.62, 0.44)
const INK := Color(0.97, 0.94, 0.86)
const FADED := Color(0.97, 0.94, 0.86, 0.55)
const YOU := Color(1.00, 0.87, 0.55)
const HOUSE := Color(0.85, 0.55, 0.30)
const FIRE := Color(1.00, 0.52, 0.16)
const BRIDGE := Color(0.62, 0.45, 0.27)

## The margin round the map inside its panel, and the room left under it for the
## two lines of text.
const PAD := 10.0
const FOOTER := 26.0

## How fast the marker blinks. A dot that does not move is hard to find on a map
## with this much detail in it; one that comes and goes is the only thing on the
## screen doing anything.
const BLINK := 3.4

var _world: ImageTexture
var _you := Vector2i.ZERO
var _house_at := []
var _fires := []
var _decks := []
var _time := 0.0


func _ready() -> void:
	set_process(false)


## Everything that is yours, handed over when the map is opened. Nothing is kept
## between openings, because `main.gd` is where all of it lives.
func show_world(you: Vector2i, house: Array, fires: Array, decks: Array) -> void:
	_you = you
	_house_at = house
	_fires = fires
	_decks = decks
	if not _world:
		_world = ImageTexture.create_from_image(_survey())
	set_process(true)
	queue_redraw()


func rest() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## Walks the whole world once, at one pixel per `STEP` cells. Nineteen thousand
## hashes, which is a lot to do every frame and nothing at all to do once.
func _survey() -> Image:
	var size := World.SIZE / STEP
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			var zone := World.zone_at(Vector2i(x, y) * STEP)
			image.set_pixel(x, y, World.ZONES[zone]["chart"])
	return image


func _draw() -> void:
	var span := Vector2(World.SIZE / STEP) * ZOOM
	var panel := Rect2(((size - span) * 0.5).round()
		- Vector2(PAD, PAD), span + Vector2(PAD * 2.0, PAD * 2.0 + FOOTER))
	draw_rect(panel, BACK)
	draw_rect(panel, FRAME, false, 1.0)

	var at := panel.position + Vector2(PAD, PAD)
	draw_texture_rect(_world, Rect2(at, span), false)

	for deck: Vector2i in _decks:
		_mark(at, deck, BRIDGE)
	for fire: Vector2i in _fires:
		_mark(at, fire, FIRE)
	for cell: Vector2i in _house_at:
		_mark(at, cell, HOUSE)
	_mark_you(at)

	var font := get_theme_default_font()
	var font_size := get_theme_default_font_size()
	var line := at + Vector2(0.0, span.y + 9.0 + font.get_ascent(font_size))
	draw_string(font, line, "Estoy en %s"
		% World.ZONES[World.zone_at(_you)]["name"],
		HORIZONTAL_ALIGNMENT_LEFT, span.x, font_size, INK)
	draw_string(font, line, "M o Esc para cerrar",
		HORIZONTAL_ALIGNMENT_RIGHT, span.x, font_size, FADED)


func _mark(at: Vector2, cell: Vector2i, tone: Color) -> void:
	draw_rect(Rect2(at + Vector2(cell / STEP) * ZOOM
		- Vector2(MARK, MARK) * 0.5, Vector2(MARK, MARK)), tone)


## You, as a blinking cross rather than a dot. A dot the size of the house is the
## house; a cross is the one shape on the map that nothing in the world draws.
func _mark_you(at: Vector2) -> void:
	if sin(_time * BLINK) < -0.4:
		return
	var middle := at + Vector2(_you / STEP) * ZOOM
	for arm in [Vector2(5.0, 1.0), Vector2(1.0, 5.0)]:
		draw_rect(Rect2(middle - arm, arm * 2.0), Color(0.09, 0.08, 0.06))
		draw_rect(Rect2(middle - arm + Vector2.ONE,
			arm * 2.0 - Vector2.ONE * 2.0), YOU)
