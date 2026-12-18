class_name Needs
extends Node2D

## What a building still wants, on a board staked in front of it.
##
## It used to be a balloon like anybody's (`Speech`), and that was the trouble:
## the plot asking for stone and Urko asking for stone looked the same, so a
## building's list read as somebody talking. This is a plank on two stakes,
## not rock with a tail: the building's name and the stage going up, then a row
## per material of the stage - its pictogram, what has been handed over of what
## it takes, and a tick once that one is done - so it shows what is missing and
## what is not, rather than only the sum of it.
##
## Like a balloon it is read, not lit: the world's tint is undone over it.

## How far over the building's origin the stakes end; the building sets it.
var above := 50.0

const FONT := preload("res://assets/ui/font.fnt")
const FONT_SIZE := 9
const PAD := Vector2(6.0, 4.0)
## A material's row: its pictogram at its own size, then the count.
const ROW := 30.0
const COUNT_GAP := 4.0
const TITLE := 12.0
const STAKE := 6.0
const STAKE_APART := 0.3
const FADE := 0.25

const PLANK := Color(0.50, 0.34, 0.20)
const GRAIN := Color(0.43, 0.29, 0.17)
const EDGE := Color(0.18, 0.11, 0.06)
const INK := Color(0.97, 0.91, 0.76)
## A material all handed over: its count dimmed and ticked, so the eye goes to
## the ones still missing.
const DONE_INK := Color(0.72, 0.66, 0.52)
const TICK := Color(0.60, 0.82, 0.38)

var _title := ""
## [material, given, takes] per row.
var _rows: Array = []
var _fade: Tween


func _ready() -> void:
	z_as_relative = false
	z_index = 100
	light_mask = 0
	modulate.a = 0.0


func _process(_delta: float) -> void:
	var tint := Clock.tint
	self_modulate = Color(1.0 / maxf(tint.r, 0.01), 1.0 / maxf(tint.g, 0.01),
		1.0 / maxf(tint.b, 0.01))


## Puts the board up, or changes what it says - at once, with no fade, because
## it is the same list getting shorter.
func show_needs(title: String, rows: Array) -> void:
	_title = title
	_rows = rows
	queue_redraw()
	if modulate.a < 1.0 or (_fade and _fade.is_running()):
		_fade_to(1.0)


func hide_needs() -> void:
	if _rows.is_empty():
		return
	await _fade_to(0.0).finished
	if modulate.a == 0.0:
		_rows = []
		queue_redraw()


func _fade_to(alpha: float) -> Tween:
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", alpha, FADE)
	return _fade


func _count(row: Array) -> String:
	return "%d/%d" % [row[1], row[2]]


func _text_width(text: String) -> float:
	return FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x


func _draw() -> void:
	if _rows.is_empty():
		return
	var glyph := Bubble.GLYPH
	var count := 0.0
	for row: Array in _rows:
		count = maxf(count, ceilf(_text_width(_count(row))))
	# The tick sits where a count's last digit would end, a dab's width on.
	var line := glyph.x + COUNT_GAP + count + COUNT_GAP + 7.0
	var inner := Vector2(maxf(line, ceilf(_text_width(_title))),
		TITLE + _rows.size() * ROW)
	var box := Rect2(Vector2(-roundf(inner.x * 0.5) - PAD.x,
		-above - STAKE - inner.y - PAD.y * 2.0), inner + PAD * 2.0)
	# Two stakes into the ground under it, then the plank with its grain.
	for side in [-1.0, 1.0]:
		var x := roundf(side * box.size.x * STAKE_APART)
		draw_rect(Rect2(x - 2.0, box.end.y, 4.0, STAKE), EDGE)
		draw_rect(Rect2(x - 1.0, box.end.y, 2.0, STAKE - 1.0), GRAIN)
	draw_rect(box.grow(1.0), EDGE)
	draw_rect(box, PLANK)
	var grain_y := box.position.y + 3.0
	while grain_y < box.end.y - 2.0:
		draw_line(Vector2(box.position.x + 2.0, grain_y), Vector2(box.end.x - 2.0, grain_y), GRAIN)
		grain_y += 7.0
	var top := box.position.y + PAD.y
	draw_string(FONT, Vector2(roundf(-_text_width(_title) * 0.5), top + FONT.get_ascent(FONT_SIZE)),
		_title, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, INK)
	top += TITLE
	var left := roundf(-line * 0.5)
	for row: Array in _rows:
		var at := Vector2(left, top)
		var index := Bubble.GLYPHS.find(row[0])
		if index >= 0:
			draw_texture_rect_region(Bubble.SIGNS, Rect2(at, glyph),
				Rect2(Vector2(index * glyph.x, 0.0), glyph))
		var done: bool = row[1] >= row[2]
		var base := top + roundf((ROW + FONT.get_ascent(FONT_SIZE)) * 0.5) - 1.0
		draw_string(FONT, Vector2(at.x + glyph.x + COUNT_GAP, base), _count(row),
			HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, DONE_INK if done else INK)
		if done:
			var tick := Vector2(at.x + glyph.x + COUNT_GAP * 2.0 + count, base - 4.0)
			draw_polyline(PackedVector2Array([tick, tick + Vector2(2.0, 2.0),
				tick + Vector2(6.0, -3.0)]), TICK, 2.0)
		top += ROW
