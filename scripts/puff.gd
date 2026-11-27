class_name Puff
extends Node2D

## A burst that plays once and goes: chips off a trunk, grit off a rock, leaves
## off a falling tree, the splash where a line goes in.
##
## One small node rather than a particle system, because these are PixelLab's
## drawings - nine frames each of a particular burst of chips - and a particle
## system would be inventing its own. It draws its row of `fx.png` and frees
## itself at the end, so whoever made it never has to clean up.

const SHEET := preload("res://assets/fx.png")

## The rows of `fx.png`, from `pixellab.py objects`, and how far down the cell
## their base is. The last row is the shoals' bubbles, which `shoals.gd` loops
## rather than playing once.
const WOOD := 0
const STONE := 1
const LEAVES := 2
const SPLASH := 3
const BUBBLES := 4
const ROWS := 5
const FRAMES := 9
const BASE := 30.0

## A burst is over in about half a second: long enough to see, short enough to be
## finished before the next blow lands.
const FPS := 16.0

## Nothing to play. What a kind with no burst of its own says.
const NONE := -1

var row := WOOD
var _time := 0.0


## A burst of `row`, ready to be added wherever it should happen.
static func of(what: int) -> Puff:
	var puff := Puff.new()
	puff.row = what
	return puff


func _process(delta: float) -> void:
	_time += delta
	if int(_time * FPS) >= FRAMES:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	draw_frame(self, row, int(_time * FPS), Vector2.ZERO)


## One frame of one row, standing on `at`. Static so the shoals can draw their
## bubbles with it without being puffs themselves.
static func draw_frame(canvas: CanvasItem, what: int, frame: int, at: Vector2) -> void:
	var size := SHEET.get_size() / Vector2(FRAMES, ROWS)
	canvas.draw_texture_rect_region(SHEET,
		Rect2(at + Vector2(-size.x * 0.5, -BASE), size),
		Rect2(Vector2(frame % FRAMES, what) * size, size))
