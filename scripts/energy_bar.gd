class_name EnergyBar
extends Control

## How much work is left in you, as a bar that empties, behind the bolt the
## thoughts use for strength (`Bubble.GLYPHS`' `energy`): when he thinks that
## sleeping by the fire gives it back, this is the thing it gives back to.

const BORDER := Color(0.48, 0.40, 0.29)
const BACK := Color(0.16, 0.13, 0.10)
const FULL := Color(0.44, 0.76, 0.36)
const LOW := Color(0.82, 0.28, 0.24)

## Below this fraction the bar turns red, before you run out rather than after.
##
## `main.gd` reads it as the line where you are *tired*, rather than keeping a
## number of its own: a bar that goes red at one threshold while your legs give
## out at another would be a bar that lies.
const WARN := 0.12

## The bar's own height, centred beside the glyph, and the gap between them.
const BAR := 7.0
const GAP := 4.0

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
	var glyph := Bubble.GLYPH
	draw_texture_rect_region(Bubble.SIGNS, Rect2(Vector2(0.0, roundf((size.y - glyph.y) * 0.5)), glyph),
		Rect2(Vector2(Bubble.GLYPHS.find(&"energy") * glyph.x, 0.0), glyph))
	var bar := Rect2(glyph.x + GAP, roundf((size.y - BAR) * 0.5),
		size.x - glyph.x - GAP, BAR)
	draw_rect(bar, BACK)
	# Floor the width so a nearly-full bar never spills over its own border.
	var inner := bar.size - Vector2(2.0, 2.0)
	draw_rect(Rect2(bar.position + Vector2.ONE, Vector2(floorf(inner.x * _level), inner.y)),
		LOW if _level <= WARN else FULL)
	draw_rect(bar, BORDER, false, 1.0)
