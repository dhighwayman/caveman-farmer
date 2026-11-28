class_name Plot
extends Node2D

## The cell the hoe would break, marked on the ground: green where it would take,
## red where it would not.
##
## The furrow goes where your feet are, and your feet are under him - the one cell
## on screen you cannot see. So with the hoe in your hands that cell gets a box,
## and the box says the answer before you press anything: green is open ground
## the seed would take in (or a furrow already open, waiting for one), red is
## anywhere it would not - the beach, the forest, a bush in the way. Without the
## hoe there is nothing to say, so there is no box.
##
## Drawn rather than imported for the reason every small piece of UI here is: the
## colour is the answer, and a drawn box cannot fall out of step with the rule.
## Under the entities, so he stands on it rather than behind it.

const GO := Color(0.55, 0.95, 0.45)
const NO := Color(1.00, 0.36, 0.30)
## How strongly the inside is tinted, and how strongly the edge is drawn, at the
## top of its breath. The edge is what reads; the fill only says which cell.
const FILL := 0.22
const EDGE := 0.85
## Seconds for one breath. Slower than the highlight on a prop, because this is
## a standing answer rather than a "this one".
const BREATH := 1.6

var _cell := Vector2i.ZERO
var _ok := false
var _time := 0.0


func _ready() -> void:
	visible = false


## Marks a cell, or moves the mark. Cheap to call every frame with the same
## answer, which is how `main.gd` calls it.
func show_at(cell: Vector2i, ok: bool) -> void:
	if visible and cell == _cell and ok == _ok:
		return
	_cell = cell
	_ok = ok
	visible = true
	queue_redraw()


func clear() -> void:
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	var tone := GO if _ok else NO
	var breath := 0.75 + 0.25 * sin(_time * TAU / BREATH)
	var box := Rect2(Grid.cell_to_world(_cell) - Vector2(Grid.TILE_SIZE) * 0.5,
		Vector2(Grid.TILE_SIZE))
	draw_rect(box, Color(tone, FILL * breath))
	# Inset half a pixel so a one-pixel line lands on whole pixels.
	draw_rect(box.grow(-0.5), Color(tone, EDGE * breath), false, 1.0)
