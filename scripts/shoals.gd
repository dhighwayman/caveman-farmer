extends Node2D

## Where the fish are, drawn as rings spreading on the water.
##
## Drawn rather than sprited because a shoal is not a shape, it is a movement —
## and because this is the one thing on screen that has to say "something is alive
## under there" without ever showing a fish. It is also what stops fishing from
## being a key you press anywhere along the bank: the river tells you where.

## Seconds a ring takes to spread out and fade, how many are spreading at once,
## and how far they get.
const PERIOD := 2.4
const RINGS := 3
const REACH := 11.0

const TONE := Color(0.80, 0.91, 0.96)

var _spots: Array[Vector2] = []
var _time := 0.0


func show_spots(spots: Array) -> void:
	_spots.assign(spots)
	set_process(not _spots.is_empty())
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	for i in _spots.size():
		for ring in RINGS:
			# Stagger by ring so each shoal always has one ring on its way out,
			# and by shoal so the whole river does not pulse in time.
			var age := fmod(_time / PERIOD + float(ring) / RINGS + i * 0.37, 1.0)
			draw_arc(_spots[i], REACH * age, 0.0, TAU, 16,
				Color(TONE, (1.0 - age) * 0.5), 1.0)
