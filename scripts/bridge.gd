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
## A bridge is a span, and a span is however long it needs to be: there is no
## sprite that is fourteen cells wide and also four. So it is built the way a
## bridge is - one piece of deck per cell, laid end to end. The pieces are
## PixelLab's, drawn to join seamlessly with their handrails running on from one
## to the next, and there are two of them, with the post at a different place, so
## a long span is not one plank pattern repeated.

## What one cell of deck takes out of your bag and out of you.
const WOOD_PER_CELL := 3
const ENERGY_PER_CELL := 2

## The widest water it can reach over. Beyond this the river is too wide to
## bridge and you walk to a ford, which is what keeps the fords worth knowing.
const MAX_SPAN := 14

## The two pieces, side by side, drawn running east to west. A span that runs
## north to south lays them turned a quarter: a quarter turn of pixel art is
## exact, so it needs no second drawing.
const DECK := preload("res://assets/bridge.png")
const PIECES := 2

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
	var size := Grid.TILE_SIZE
	var turn := 0.0 if step.y == 0 else PI * 0.5
	for i in cells.size():
		var cell: Vector2i = cells[i]
		var piece := World.roll(cell, 3571) % PIECES
		draw_set_transform(Grid.cell_to_world(cell), turn)
		draw_texture_rect_region(DECK, Rect2(-size * 0.5, size),
			Rect2(Vector2(piece * size.x, 0.0), size))
	draw_set_transform(Vector2.ZERO)
