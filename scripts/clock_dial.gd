extends Control

## The eight moments drawn as a ring of stones, with the sun or the moon inside.
##
## Drawn rather than a sprite, for the same reason the tile highlight is: it is
## eight squares and two circles, and a script that draws them cannot go out of
## step with `Clock.PHASES` the way a hand-made image would.

const RADIUS := 13.0
const PIP := 3.0
const PIP_NOW := 5.0
const DISC := 5.0

const STONE := Color(0.36, 0.31, 0.25)
const STONE_NOW := Color(1.00, 0.93, 0.72)
const SUN := Color(1.00, 0.83, 0.32)
const MOON := Color(0.84, 0.88, 1.00)
const MOON_DARK := Color(0.33, 0.36, 0.52)

var _phase := 0
var _night := false


func show_phase(phase: int, night: bool) -> void:
	_phase = phase
	_night = night
	queue_redraw()


func _draw() -> void:
	var middle := (size * 0.5).round()

	for i in Clock.PHASES.size():
		# Start at the top and run clockwise, so the ring reads like a dial.
		var angle := TAU * i / Clock.PHASES.size() - PI * 0.5
		var side := PIP_NOW if i == _phase else PIP
		var at := middle + Vector2(cos(angle), sin(angle)) * RADIUS
		# Round to whole pixels, or a 3-pixel stone lands on half a pixel and
		# comes out grey and four wide.
		draw_rect(Rect2((at - Vector2(side, side) * 0.5).round(), Vector2(side, side)),
			STONE_NOW if i == _phase else STONE)

	if _night:
		draw_circle(middle, DISC, MOON)
		# A darker disc, offset, leaves a lit crescent. Cheaper than a mask, and
		# it does not need to know what colour the panel behind it is.
		draw_circle(middle + Vector2(2.0, -1.0), DISC - 1.0, MOON_DARK)
	else:
		draw_circle(middle, DISC, SUN)
		for i in 4:
			var angle := TAU * i / 4.0 + PI * 0.25
			var dir := Vector2(cos(angle), sin(angle))
			draw_line((middle + dir * 7.0).round(), (middle + dir * 9.0).round(),
				SUN, 1.0)
