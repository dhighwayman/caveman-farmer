class_name EnergyBar
extends Control

## How much work is left in you, as a bar that empties.

const BORDER := Color(0.48, 0.40, 0.29)
const BACK := Color(0.16, 0.13, 0.10)
const FULL := Color(0.44, 0.76, 0.36)
const LOW := Color(0.82, 0.28, 0.24)

## Below this fraction the bar turns red, before you run out rather than after.
##
## `main.gd` reads it as the line where you are *tired*, rather than keeping a
## number of its own: a bar that goes red at one threshold while your legs give
## out at another would be a bar that lies.
const WARN := 0.35

var _level := 1.0


func show_level(amount: int, most: int) -> void:
	_level = 0.0 if most <= 0 else clampf(float(amount) / most, 0.0, 1.0)
	queue_redraw()


## Flashes red for "not enough". Nothing else on screen can explain why the axe
## did not swing, so the bar has to.
func deny() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.35).from(Color(2.0, 0.5, 0.5))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	# Floor the width so a nearly-full bar never spills over its own border.
	var inner := size - Vector2(2.0, 2.0)
	draw_rect(Rect2(Vector2.ONE, Vector2(floorf(inner.x * _level), inner.y)),
		LOW if _level <= WARN else FULL)
	draw_rect(Rect2(Vector2.ZERO, size), BORDER, false, 1.0)
