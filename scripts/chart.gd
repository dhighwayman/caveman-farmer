class_name Chart
extends Control

## The world, small enough to see all of, with you on it.
##
## It used to *sample* the world: `World.zone_at` every `STEP` cells and the
## zone's `chart` colour, which was free, always correct, and honestly rather
## ugly - flat blocks of colour with stepped edges. It is a painting now, and that
## is a trade worth stating plainly rather than quietly:
##
## **What was lost.** The map was the same function the ground is, asked more
## coarsely, so moving the river moved the map. A painting is a second description
## of the world, and a second description can disagree with the first: change the
## geography and this is now a picture of a place that no longer exists. The
## appendix keeps the recipe for regenerating the reference the painting was made
## from, which turns redrawing it into a repeatable job rather than a guess.
##
## **What was kept, and it is the part that mattered.** Nothing on top of the map
## is in the painting. You, the house, the fires and the bridges are placed from
## world coordinates, so they stay exactly right however the map is drawn - which
## is also why the painting had to fill its square edge to edge, with no frame and
## no margin of its own. A decorative border would have shifted every cell inwards
## and put the cross in the wrong place.

## The painting, and the two numbers that place things on it.
##
## `STEP` and `ZOOM` no longer decide what the map looks like - they decide where
## a cell lands on it. Two and three means a cell is 1.5 pixels of map, so the
## whole 280 cell world is the 420 pixel square the painting was imported at. The
## painting is drawn at exactly its own size and never scaled: it is the one piece
## of art in this game that is not pixel art, and resampling a painting at draw
## time is how it goes soft.
const MAP := preload("res://assets/ui/map.png")
const STEP := 2
const ZOOM := 3

## What you have put on the map yourself, drawn over the terrain, and how far its
## dark outline sticks out past it.
##
## Everything drawn on top of the map got bigger and got an outline when the map
## became a painting. A three pixel brown square was perfectly findable on flat
## blocks of colour and disappears completely into painted grass - it is the same
## brown. The outline is what makes a mark a mark rather than a speck of terrain,
## whatever it happens to be sitting on.
const MARK := 4.0
const EDGE := 1.0

## The cross, in half-arms: six long, one and a half thick. The thickness has to
## be more than one, and that is not a taste: drawn a single pixel thick, the
## outline eats it from both sides and the whole marker comes out black.
const ARM := Vector2(6.0, 1.5)

const BACK := Color(0.09, 0.08, 0.06, 0.94)
const FRAME := Color(0.72, 0.62, 0.44)
const INK := Color(0.97, 0.94, 0.86)
const FADED := Color(0.97, 0.94, 0.86, 0.55)
const YOU := Color(1.00, 0.87, 0.55)
const OUTLINE := Color(0.07, 0.06, 0.05)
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
	set_process(true)
	queue_redraw()


func rest() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var span := MAP.get_size()
	var panel := Rect2(((size - span) * 0.5).round()
		- Vector2(PAD, PAD), span + Vector2(PAD * 2.0, PAD * 2.0 + FOOTER))
	draw_rect(panel, BACK)
	draw_rect(panel, FRAME, false, 1.0)

	var at := panel.position + Vector2(PAD, PAD)
	draw_texture(MAP, at)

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
	var box := Rect2(at + Vector2(cell / STEP) * ZOOM
		- Vector2(MARK, MARK) * 0.5, Vector2(MARK, MARK))
	draw_rect(box.grow(EDGE), OUTLINE)
	draw_rect(box, tone)


## You, as a blinking cross rather than a dot. A dot the size of the house is the
## house; a cross is the one shape on the map that nothing in the world draws.
##
## Both arms are outlined first and filled second, rather than filled inside an
## outline. Growing the dark rectangle outwards cannot eat the bright one however
## thin the arm is; insetting the bright one inside the dark one can, and did.
func _mark_you(at: Vector2) -> void:
	if sin(_time * BLINK) < -0.4:
		return
	var middle := at + Vector2(_you / STEP) * ZOOM
	for arm in [ARM, Vector2(ARM.y, ARM.x)]:
		var box := Rect2(middle - arm, arm * 2.0)
		draw_rect(box.grow(EDGE), OUTLINE)
	for arm in [ARM, Vector2(ARM.y, ARM.x)]:
		draw_rect(Rect2(middle - arm, arm * 2.0), YOU)
