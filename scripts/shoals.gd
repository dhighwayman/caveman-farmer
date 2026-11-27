extends Node2D

## Where the fish are, as bubbles coming up through the water.
##
## This is the one thing on screen that has to say "something is alive under
## there" without ever showing a fish, and it is also what stops fishing from
## being a key you press anywhere along the bank: the river tells you where. It
## used to be rings drawn spreading on the water; it is PixelLab's bubbles now,
## the last row of `fx.png`, looped rather than played once - one node drawing
## every shoal in sight, because there can be dozens.

## How fast the bubbles come up. Slow, because a shoal is a fish idling.
const FPS := 7.0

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
		# Staggered by shoal so the whole river does not bubble in time.
		var frame := int(_time * FPS + i * 3.7) % Puff.FRAMES
		Puff.draw_frame(self, Puff.BUBBLES, frame,
			_spots[i] + Vector2(0.0, Puff.BASE * 0.5))
