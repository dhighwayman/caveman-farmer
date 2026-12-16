class_name ClickMark
extends Node2D

## Where a click sent him: a ring lying on the ground that closes in on the
## point and goes out. Drawn, not imported - like the other small things that
## answer the player - and gone by itself, so `main.gd` only makes it.
##
## Flattened to `FLAT` because it lies on the ground the camera sees from above
## and in front, as the fires' pools of light do; worked out point by point and
## rounded, since a scaled line of one pixel smears across two.

const FROM := 10.0
const TO := 3.0
const FLAT := 0.5
const CLOSES := 0.3
const LASTS := 0.55
const LIGHT := Color(0.92, 0.88, 0.76)
const DARK := Color(0.16, 0.13, 0.11, 0.8)

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	if _time >= LASTS:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var closed := minf(_time / CLOSES, 1.0)
	var radius := lerpf(FROM, TO, ease(closed, 0.4))
	var fade := 1.0 - maxf(_time - CLOSES, 0.0) / (LASTS - CLOSES)
	var ring := PackedVector2Array()
	for step in 17:
		var angle := TAU * step / 16.0
		ring.append(Vector2(cos(angle) * radius, sin(angle) * radius * FLAT).round())
	draw_polyline(ring, Color(DARK, DARK.a * fade), 3.0)
	draw_polyline(ring, Color(LIGHT, fade), 1.0)
