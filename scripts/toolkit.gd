class_name Toolkit
extends RefCounted

## The four things you can make, what they cost and how they are drawn.
##
## Same shape as `Harvestable.KINDS`: the tools differ only in what they take out
## of the bag, how many jobs they survive and which job they make cheaper, so one
## table covers all four and there is nothing to keep in sync. A kind's number is
## also its place in the quick bar, which is what makes `1`-`4` work without a
## lookup table of its own.

## No tool: an empty pair of hands.
const NONE := -1

const FIRE := 0
const AXE := 1
const PICK := 2
const ROD := 3

## What the right tool takes off the price of a job. Half, because energy is the
## only real currency in the game: halving it is reason enough to carry an axe,
## and still leaves bare hands as a way to work.
const DISCOUNT := 0.5

## Everything the four differ in. `costs` is what making one takes out of your
## bag, `uses` how many jobs it survives before it breaks, `helps` which
## harvestable it halves the energy of — `Harvestable.GONE` for the two whose job
## is not in the game yet — and `acts` how the caveman moves while using it.
##
## `acts` is the whole reason a tool is visible at all. The axe still does not know
## how to chop: it knows that a `TREE` costs half and that it is swung *like this*,
## and `Player` owns what that looks like. `Player.NONE` is the same "matches
## nothing" value `helps` uses, for the one tool with no job of its own yet.
const KINDS := {
	FIRE: {"name": "Hoguera", "costs": {&"wood": 1, &"herb": 1},
		"uses": 20, "helps": Harvestable.GONE, "acts": Player.NONE},
	AXE: {"name": "Hacha", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.TREE, "acts": Player.CHOP},
	PICK: {"name": "Pico", "costs": {&"wood": 1, &"stone": 2},
		"uses": 30, "helps": Harvestable.ORE, "acts": Player.MINE},
	ROD: {"name": "Caña", "costs": {&"wood": 1, &"herb": 1},
		"uses": 25, "helps": Harvestable.GONE, "acts": Player.CAST},
}

## What to call each resource when a recipe is read out.
const RESOURCES := {&"wood": "madera", &"stone": "piedra", &"herb": "hierba"}

## The tones the four are drawn in.
const HANDLE := Color(0.55, 0.38, 0.22)
const HEAD := Color(0.70, 0.70, 0.66)
const FLAME := Color(0.94, 0.52, 0.18)
const EMBER := Color(1.00, 0.84, 0.36)
const CORD := Color(0.86, 0.87, 0.80)


## A bill of materials as one line of text: "1 madera + 2 piedra". Takes the costs
## rather than a kind, because the house's building stages are priced in the same
## materials and there is no reason for them to be read out differently.
static func bill(costs: Dictionary) -> String:
	var parts := PackedStringArray()
	for resource in costs:
		parts.append("%d %s" % [costs[resource], RESOURCES[resource]])
	return " + ".join(parts)


## Whether a bag holds enough. Lives here rather than in each of the places that
## ask, so a greyed-out button and the refusal behind it can never disagree.
static func can_pay(carried: Dictionary, costs: Dictionary) -> bool:
	for resource in costs:
		if carried.get(resource, 0) < costs[resource]:
			return false
	return true


static func cost_text(kind: int) -> String:
	return bill(KINDS[kind]["costs"])


static func affordable(carried: Dictionary, kind: int) -> bool:
	return can_pay(carried, KINDS[kind]["costs"])


## Draws a tool inside `box`, faded by `alpha`.
##
## Drawn rather than a sprite sheet for the same reason the clock dial is: four
## shapes made of lines and triangles cannot fall out of step with `KINDS` the
## way four hand-made images could. Every coordinate is a fraction of the box, so
## the same code draws the icon at whatever size the quick bar and the workshop
## ask for, and `alpha` is what lets an empty slot show a ghost of the tool it is
## waiting for.
static func draw_icon(canvas: CanvasItem, kind: int, box: Rect2,
		alpha := 1.0) -> void:
	match kind:
		FIRE:
			_line(canvas, box, Vector2(0.15, 0.86), Vector2(0.85, 0.70),
				HANDLE, 2.0, alpha)
			_line(canvas, box, Vector2(0.15, 0.70), Vector2(0.85, 0.86),
				HANDLE, 2.0, alpha)
			_poly(canvas, box, [Vector2(0.50, 0.10), Vector2(0.74, 0.44),
				Vector2(0.50, 0.66), Vector2(0.26, 0.44)], FLAME, alpha)
			_poly(canvas, box, [Vector2(0.50, 0.28), Vector2(0.63, 0.46),
				Vector2(0.50, 0.58), Vector2(0.37, 0.46)], EMBER, alpha)
		AXE:
			_line(canvas, box, Vector2(0.24, 0.90), Vector2(0.64, 0.26),
				HANDLE, 2.0, alpha)
			_poly(canvas, box, [Vector2(0.54, 0.34), Vector2(0.68, 0.08),
				Vector2(0.94, 0.22), Vector2(0.82, 0.46)], HEAD, alpha)
		PICK:
			_line(canvas, box, Vector2(0.30, 0.92), Vector2(0.58, 0.24),
				HANDLE, 2.0, alpha)
			# The head as two strokes meeting in the middle rather than a
			# polygon: a pick is a bar bent over the handle, and bending a line
			# is one point.
			_line(canvas, box, Vector2(0.12, 0.36), Vector2(0.56, 0.16),
				HEAD, 3.0, alpha)
			_line(canvas, box, Vector2(0.56, 0.16), Vector2(0.94, 0.34),
				HEAD, 3.0, alpha)
		ROD:
			_line(canvas, box, Vector2(0.14, 0.90), Vector2(0.82, 0.16),
				HANDLE, 2.0, alpha)
			_line(canvas, box, Vector2(0.82, 0.16), Vector2(0.70, 0.60),
				CORD, 1.0, alpha)
			canvas.draw_circle(
				(box.position + Vector2(0.70, 0.68) * box.size).round(),
				2.0, Color(CORD, CORD.a * alpha))


static func _line(canvas: CanvasItem, box: Rect2, from: Vector2, to: Vector2,
		colour: Color, width: float, alpha: float) -> void:
	# Rounded to whole pixels for the same reason the clock's stones are: a line
	# that lands on half a pixel comes out grey and a pixel wider.
	canvas.draw_line((box.position + from * box.size).round(),
		(box.position + to * box.size).round(),
		Color(colour, colour.a * alpha), width)


static func _poly(canvas: CanvasItem, box: Rect2, points: Array,
		colour: Color, alpha: float) -> void:
	var scaled := PackedVector2Array()
	for point in points:
		scaled.append((box.position + point * box.size).round())
	canvas.draw_colored_polygon(scaled, Color(colour, colour.a * alpha))
