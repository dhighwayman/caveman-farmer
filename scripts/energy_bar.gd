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
## The width of a small icon's column.
const ICON := 14.0

## A small picture to draw beside it instead of the bolt, and the colour it
## fills with: since the stamina came (lesson 87) every bar is one of a row of
## these, each with its own 16-pixel icon (`assets/ui/bar_*.png`), the energy's
## the bolt again, so they fit together under one panel.
@export var icon: Texture2D
@export var fill := FULL

var _level := 1.0


func show_level(amount: int, most: int) -> void:
	var level := 0.0 if most <= 0 else clampf(float(amount) / most, 0.0, 1.0)
	# Asked every frame for the stamina: drawn again only when it moved.
	if level != _level:
		_level = level
		queue_redraw()


## Flashes red for "not enough". Nothing else on screen can explain why the axe
## did not swing, so the bar has to.
func deny() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.35).from(Color(2.0, 0.5, 0.5))


func _draw() -> void:
	var glyph := Bubble.GLYPH
	if icon:
		# A column of its own, as wide as the widest icon, so the bars in a
		# column start together whatever the picture beside them.
		glyph = Vector2(ICON, icon.get_height())
		draw_texture(icon, ((Vector2(ICON, size.y) - icon.get_size()) * 0.5).round())
	else:
		draw_texture_rect_region(Bubble.SIGNS, Rect2(Vector2(0.0, roundf((size.y - glyph.y) * 0.5)), glyph),
			Rect2(Vector2(Bubble.GLYPHS.find(&"energy") * glyph.x, 0.0), glyph))
	var gap := GAP * (0.5 if icon else 1.0)
	var bar := Rect2(glyph.x + gap, roundf((size.y - BAR) * 0.5),
		size.x - glyph.x - gap, BAR)
	draw_rect(bar, BACK)
	# Floor the width so a nearly-full bar never spills over its own border.
	var inner := bar.size - Vector2(2.0, 2.0)
	draw_rect(Rect2(bar.position + Vector2.ONE, Vector2(floorf(inner.x * _level), inner.y)),
		LOW if _level <= WARN else fill)
	draw_rect(bar, BORDER, false, 1.0)
