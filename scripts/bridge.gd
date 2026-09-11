class_name Bridge
extends Node2D

## Planks laid across the water, from the bank you are standing on to whatever is
## on the other side.
##
## The river is the map's one real wall: it separates the plain you start in from
## the forest and the quarry, and the two fords are the doors in it. A bridge is
## how you make a door of your own - so it is priced by the cell, which means the
## narrows near the spring are cheap and the mouth is not, and *where* to cross
## becomes a decision rather than a keypress.
##
## Drawn, like the hut and the fire, and for the same reason: a bridge is a span,
## and a span is however long it needs to be. There is no sprite that is fourteen
## cells wide and also four.

## What one cell of deck takes out of your bag and out of you.
const WOOD_PER_CELL := 3
const ENERGY_PER_CELL := 2

## The widest water it can reach over. Beyond this the river is too wide to
## bridge and you walk to a ford, which is what keeps the fords worth knowing.
const MAX_SPAN := 14

const DECK := Color(0.55, 0.40, 0.24)
const DECK_DARK := Color(0.40, 0.28, 0.16)
const PLANK := Color(0.33, 0.23, 0.13)
const RAIL := Color(0.46, 0.33, 0.20)
const RAIL_TOP := Color(0.66, 0.50, 0.31)

## How wide the deck is, and how thick its handrails, in pixels.
const WIDE := 26.0
const RAIL_THICK := 3.0
## How far apart the planks are laid.
const PLANK_STEP := 5.0

## The cells it covers, in order from the bank you built it from. Set it before
## adding the node to the tree.
var cells: Array = []
## Which way it runs. One of the four, never a diagonal.
var step := Vector2i.RIGHT


## The water a bridge from `bank` in direction `step` would have to cover, or an
## empty array if there is nothing there to bridge or the far side is too far.
##
## Static, because this has to be answerable before there is a bridge to ask - the
## same reason `House.footprint` is.
static func span(bank: Vector2i, step: Vector2i) -> Array:
	var cells := []
	var at := bank + step
	while cells.size() <= MAX_SPAN:
		if World.walkable(at):
			# Land on the far side. A bridge to nowhere is not a bridge.
			return cells
		if not World.watery(at):
			return []
		cells.append(at)
		at += step
	return []


## What that span costs, in the shape `main.gd` already knows how to charge for.
static func price(cells: Array) -> Dictionary:
	return {
		"name": "Puente",
		"costs": {&"wood": cells.size() * WOOD_PER_CELL},
		"energy": cells.size() * ENERGY_PER_CELL,
	}


func _draw() -> void:
	var along := Vector2(step)
	var across := Vector2(-along.y, along.x)
	for i in cells.size():
		var cell: Vector2i = cells[i]
		_deck(Grid.cell_to_world(cell), along, across)
	# The rails run the whole length in one piece, over the joins, which is what
	# makes a row of cells read as one structure.
	_rails(along, across)


## One cell of deck: the boards, then the planks laid across them. The planks run
## *across* the direction of travel, because that is how you walk on a bridge and
## because it is what makes the span read as something laid down rather than as a
## brown stripe.
func _deck(centre: Vector2, along: Vector2, across: Vector2) -> void:
	var half_long := along * (Grid.TILE_SIZE.x * 0.5)
	var half_wide := across * (WIDE * 0.5)
	draw_colored_polygon(PackedVector2Array([
		centre - half_long - half_wide, centre - half_long + half_wide,
		centre + half_long + half_wide, centre + half_long - half_wide]), DECK)

	var at := -Grid.TILE_SIZE.x * 0.5
	while at < Grid.TILE_SIZE.x * 0.5:
		var from := centre + along * at
		draw_line(from - half_wide, from + half_wide, PLANK, 1.0)
		at += PLANK_STEP
	# One dark edge along the far side of the deck, so it has a thickness.
	draw_line(centre - half_long + half_wide, centre + half_long + half_wide,
		DECK_DARK, 1.0)


func _rails(along: Vector2, across: Vector2) -> void:
	var head: Vector2i = cells[0]
	var tail: Vector2i = cells[-1]
	var first := Grid.cell_to_world(head) - along * (Grid.TILE_SIZE.x * 0.5)
	var last := Grid.cell_to_world(tail) + along * (Grid.TILE_SIZE.x * 0.5)
	for side in [-1.0, 1.0]:
		var offset: Vector2 = across * (WIDE * 0.5 * side)
		draw_line(first + offset, last + offset, RAIL, RAIL_THICK)
		draw_line(first + offset, last + offset, RAIL_TOP, 1.0)
