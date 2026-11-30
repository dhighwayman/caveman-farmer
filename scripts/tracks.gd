class_name Tracks
extends Node2D

## Footprints: where anyone has walked, pressed into the ground and fading.
##
## A child of the ground, so it is drawn over the grass and under everything
## standing on it. Each print is heel, sole and toes, a couple of pixels each, laid
## along the way its walker was going and to one side of it, left and right in
## turn - which is all a footprint is at this size. They are not saved and not
## part of the world: they are what just happened, and `LIFE` seconds later they
## are gone. `MOST` caps them, so a long walk forgets its far end first.

## How long a print lasts, in seconds, and how dark it starts.
const LIFE := 24.0
const INK := Color(0.16, 0.11, 0.06, 0.42)
const MOST := 400
## How far each foot is from the line walked, in pixels.
const STANCE := 3.0

## Each print: where, which way, and when it was made.
var _prints: Array[Array] = []
## Walker -> `[where its last print was, which foot comes next]`.
var _walkers := {}
var _time := 0.0


## A foot has just come down under `walker`.
func press(walker: Node2D) -> void:
	var at := walker.position
	var last: Array = _walkers.get(walker, [at - Vector2(0.0, 1.0), 1.0])
	var way: Vector2 = at - last[0]
	if way.length() < 1.0:
		way = Vector2(0.0, 1.0)
	way = way.normalized()
	var side: float = last[1]
	_walkers[walker] = [at, -side]
	_prints.append([at + way.orthogonal() * STANCE * side, way, _time])
	if _prints.size() > MOST:
		_prints.pop_front()


## Forgets a walker that has gone, so the next one is not walked from its prints.
func forget(walker: Node2D) -> void:
	_walkers.erase(walker)


func _process(delta: float) -> void:
	_time += delta
	while not _prints.is_empty() and _time - _prints[0][2] > LIFE:
		_prints.pop_front()
	if not _prints.is_empty():
		queue_redraw()


func _draw() -> void:
	for print: Array in _prints:
		var fade: float = 1.0 - (_time - print[2]) / LIFE
		var ink := Color(INK, INK.a * fade)
		var at: Vector2 = print[0]
		var way: Vector2 = print[1]
		# Heel, sole and toes, each a pixel-aligned square along the way he
		# went, so a print is a short dab of pixels and not a blurred smear
		# rotated off the grid. They overlap, so the middle is darker.
		for along: float in [-2.0, 0.0, 2.0]:
			draw_rect(Rect2((at + way * along).round() - Vector2.ONE,
				Vector2(2, 2)), ink)
