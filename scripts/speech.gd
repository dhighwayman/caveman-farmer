class_name Speech
extends Node2D

## What somebody says to him, over their own head.
##
## Nobody here has words yet, so what people say is drawn: the same pictograms he
## thinks in (`Bubble.GLYPHS`, on the same slab of rock), in a balloon over the
## one saying them with a tail pointing down at them. A thought (`bubble.gd`) is
## his, so it sits at the top of the screen trailing dots down to him in the
## middle; this is somebody else's, so it hangs over *them*, wherever they are
## standing, and walks with them, being their child.
##
## A row can hold numbers as well as pictures: an int is drawn as "3x", the count
## of the picture after it (`Folk.signs`), in the theme's own pixel font.
##
## `say` takes several lines - each a row of pictures - and shows them one after
## the other, each for as long as a row of pictures takes to read, which is how
## something longer than one idea stays a balloon and not a page.

signal finished

## How far over the feet the tail ends: just above a 48-pixel head. A building
## sets its own `above`, over its roof.
const ABOVE := 50.0
const PAD := Vector2(6.0, 5.0)
const TAIL := 5.0

## Like a thought: a little to notice it, a second a picture to read it.
const LINGER := 1.4
const PER_SIGN := 0.8
const FADE := 0.25

const FRAME := Color(0.20, 0.15, 0.10)
## The font the counts are written in: the game's, from its theme, at twice its
## size - whole pixels still, and tall enough to sit beside a 30-pixel glyph.
const THEME := preload("res://assets/ui/theme.tres")
const COUNT_SCALE := 2
var _font: Font = THEME.default_font
var _font_size: int = THEME.default_font_size * COUNT_SCALE

var above := ABOVE
var _fade: Tween
var _signs: Array = []
var _run := 0


func _ready() -> void:
	# Over everything in the world, whatever the Y sort makes of the speaker.
	z_as_relative = false
	z_index = 100
	modulate.a = 0.0


## Says these rows of pictures, one after the other. Saying something new cuts
## off whatever was being said: the latest is the one that matters.
func say(lines: Array) -> void:
	_run += 1
	var run := _run
	for line: Array in lines:
		_signs = line
		queue_redraw()
		create_tween().tween_property(self, "modulate:a", 1.0, FADE)
		await get_tree().create_timer(LINGER + line.size() * PER_SIGN).timeout
		if run != _run:
			return
	var out := create_tween()
	out.tween_property(self, "modulate:a", 0.0, FADE)
	await out.finished
	if run == _run:
		_signs = []
		finished.emit()


## Keeps one row up until `release`, for something that goes on asking for as
## long as you are there - a building wanting its materials. A new row replaces
## the last one at once, with no fade, because it is the same request getting
## smaller.
func hold(line: Array) -> void:
	_run += 1
	_signs = line
	queue_redraw()
	if modulate.a < 1.0:
		_fade_to(1.0)


func release() -> void:
	if _signs.is_empty():
		return
	_run += 1
	var run := _run
	await _fade_to(0.0).finished
	if run == _run:
		_signs = []
		queue_redraw()


## One fade at a time: a new one stops the last, so asking again while the
## balloon is still going stops it going.
func _fade_to(alpha: float) -> Tween:
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", alpha, FADE)
	return _fade


## Whether anything is being said right now.
func busy() -> bool:
	return not _signs.is_empty()


func _draw() -> void:
	if _signs.is_empty():
		return
	var glyph := Bubble.GLYPH
	var row := Vector2(-Bubble.GLYPH_GAP, glyph.y)
	for item: Variant in _signs:
		row.x += _width(item) + Bubble.GLYPH_GAP
	var box := Rect2(Vector2(-roundf(row.x * 0.5) - PAD.x,
		-above - TAIL - row.y - PAD.y * 2.0), row + PAD * 2.0)
	draw_rect(box.grow(1.0), FRAME)
	draw_rect(box, Bubble.ROCK)
	# The tail: a little triangle under the middle, pointing at the speaker.
	var foot := Vector2(0.0, box.end.y)
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-TAIL, -1.0),
		foot + Vector2(TAIL, -1.0), foot + Vector2(0.0, TAIL)]), Bubble.ROCK)
	draw_line(foot + Vector2(-TAIL, 0.0), foot + Vector2(0.0, TAIL), FRAME)
	draw_line(foot + Vector2(TAIL, 0.0), foot + Vector2(0.0, TAIL), FRAME)
	var at := box.position + PAD
	for item: Variant in _signs:
		if item is int:
			# On the glyphs' middle line, so "3x" reads as part of the row.
			var base := at.y + roundf((glyph.y + _font.get_ascent(_font_size)
				- _font.get_descent(_font_size)) * 0.5)
			draw_string(_font, Vector2(at.x, base), _count(item),
				HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size, FRAME)
		else:
			draw_texture_rect_region(Bubble.SIGNS, Rect2(at, glyph),
				Rect2(Vector2(Bubble.GLYPHS.find(item) * glyph.x, 0.0), glyph))
		at.x += _width(item) + Bubble.GLYPH_GAP


func _count(amount: int) -> String:
	return "%dx" % amount


## How wide an item of a row is: a glyph's cell, or the written count.
func _width(item: Variant) -> float:
	if item is int:
		return _font.get_string_size(_count(item), HORIZONTAL_ALIGNMENT_LEFT, -1,
			_font_size).x
	return Bubble.GLYPH.x
