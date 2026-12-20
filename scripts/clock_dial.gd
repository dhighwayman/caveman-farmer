extends Control

## The eight moments drawn as a ring of strokes, like the hours on a dial, with
## the sun or the moon inside; the moment it is now is longer and lit.
##
## Drawn rather than a sprite, for the same reason the energy bar is: it is
## eight lines and two circles, and a script that draws them cannot go out of
## step with `Clock.PHASES` the way a hand-made image would.

## Each stroke runs out from `RADIUS` (its middle) along its own spoke: `TICK`
## long, `TICK_NOW` for now, both `TICK_WIDE` thick.
const RADIUS := 13.0
const TICK := 4.0
const TICK_NOW := 7.0
const TICK_WIDE := 2.0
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
		var half := (TICK_NOW if i == _phase else TICK) * 0.5
		var spoke := Vector2(cos(angle), sin(angle))
		# Whole pixels at both ends, or a stroke lands on half a pixel and
		# comes out grey and blurred.
		draw_line((middle + spoke * (RADIUS - half)).round(),
			(middle + spoke * (RADIUS + half)).round(),
			STONE_NOW if i == _phase else STONE, TICK_WIDE)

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
