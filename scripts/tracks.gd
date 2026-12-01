class_name Tracks
extends Node2D

## Footprints: where anyone has walked, pressed into the ground and fading.
##
## A child of the ground, so it is drawn over the grass and under everything
## standing on it. Each print is a heel and a forefoot with the arch between,
## laid along the way its walker was going and to one side of it, left and right
## in turn - which is all a footprint is at this size. They are not saved and not
## part of the world: they are what just happened, and a few seconds later they
## are gone. `MOST` caps them, so a long walk forgets its far end first.

## What each ground keeps of a foot (`World.print_of`): the dent (`ink`), the
## lip of what was pushed aside, a pixel down and to the right of it where the
## light catches (`rim`), and how many seconds it lasts. Grass springs back, a
## path keeps a dent, sand and snow keep a hollow with a bright edge for a long
## while, and rock keeps next to nothing.
const KINDS := {
	&"grass": {"ink": Color(0.11, 0.20, 0.05, 0.40), "rim": Color(0.72, 0.86, 0.45, 0.18),
		"life": 14.0},
	&"earth": {"ink": Color(0.24, 0.13, 0.05, 0.50), "rim": Color(0.95, 0.76, 0.50, 0.30),
		"life": 30.0},
	&"sand": {"ink": Color(0.50, 0.35, 0.17, 0.55), "rim": Color(1.00, 0.95, 0.80, 0.55),
		"life": 45.0},
	&"snow": {"ink": Color(0.42, 0.52, 0.72, 0.60), "rim": Color(1.00, 1.00, 1.00, 0.70),
		"life": 60.0},
	&"stone": {"ink": Color(0.20, 0.18, 0.15, 0.20), "rim": Color(0.0, 0.0, 0.0, 0.0),
		"life": 6.0},
}
const MOST := 400
## How far each foot is from the line walked, in pixels, and where the heel and
## the forefoot are along it.
const STANCE := 3.0
const HEEL := -2.5
const BALL := 1.5

## Each print: where, which way, when it was made, and which of `KINDS`.
var _prints: Array[Array] = []
## Walker -> `[where its last print was, which foot comes next]`.
var _walkers := {}
var _time := 0.0


## A foot has just come down under `walker`, on ground that keeps a print of
## `kind`.
func press(walker: Node2D, kind: StringName) -> void:
	var at := walker.position
	var last: Array = _walkers.get(walker, [at - Vector2(0.0, 1.0), 1.0])
	var way: Vector2 = at - last[0]
	if way.length() < 1.0:
		way = Vector2(0.0, 1.0)
	way = way.normalized()
	var side: float = last[1]
	_walkers[walker] = [at, -side]
	_prints.append([at + way.orthogonal() * STANCE * side, way, _time, kind])
	if _prints.size() > MOST:
		_prints.pop_front()


## Forgets a walker that has gone, so the next one is not walked from its prints.
func forget(walker: Node2D) -> void:
	_walkers.erase(walker)


func _process(delta: float) -> void:
	_time += delta
	# Not in order of dying any more - sand outlasts grass - so swept rather
	# than popped off the front.
	_prints = _prints.filter(func(print: Array) -> bool:
		return _time - print[2] < KINDS[print[3]]["life"])
	if not _prints.is_empty():
		queue_redraw()


func _draw() -> void:
	for print: Array in _prints:
		var kind: Dictionary = KINDS[print[3]]
		var fade: float = 1.0 - (_time - print[2]) / kind["life"]
		var at: Vector2 = print[0]
		var way: Vector2 = print[1]
		# The lip first, a pixel down and right, then the dent over it: what is
		# left showing of the lip is the bright edge on the far side.
		for layer in 2:
			var tone: Color = kind["rim"] if layer == 0 else kind["ink"]
			var shift := Vector2.ONE if layer == 0 else Vector2.ZERO
			tone.a *= fade
			# A small heel and a wider forefoot, pixel-aligned, with the arch
			# a gap between them.
			draw_rect(Rect2((at + way * HEEL + shift).round() - Vector2.ONE,
				Vector2(2, 2)), tone)
			draw_rect(Rect2((at + way * BALL + shift).round() - Vector2(1.5, 1.5).round(),
				Vector2(3, 3)), tone)
