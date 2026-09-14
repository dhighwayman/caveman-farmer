class_name Lesson
extends Control

## A hint that teaches a key, drawn as a card in the middle of the screen with
## that key on it.
##
## The other half of `thought.gd`, and deliberately nothing like it. A thought is
## ambience: it drifts in at the top, says what a place is, and goes. A lesson is
## the game telling you how to play, once, and the old version delivered both the
## same way - a small panel at the top of the screen that faded out after three
## seconds whether you had read it or not. The thing you could afford to miss and
## the thing you could not looked identical and behaved identically.
##
## So a lesson stops the game and stays there. And what dismisses it is **the key
## it is teaching**, which is the whole trick: there is no "OK" button to click
## past, so the only way out of being told what `E` does is to press `E`. You have
## used it before you have finished reading about it.

## How wide the card is, and how much air is left round the words inside it.
const WIDTH := 330.0
const PAD := Vector2(16.0, 14.0)

## The gap between the sentence and the line that tells you how to get out.
const GAP := 14.0

## The keycap: how much bigger than its letter it is drawn, and how thick its
## shadow is. Drawn rather than written because a key you have to *find* on a
## keyboard is an object, and a letter in a sentence is not.
const CAP_PAD := Vector2(9.0, 5.0)
const CAP_LIFT := 2.0

const DIM := Color(0.0, 0.0, 0.0, 0.55)
const BACK := Color(0.11, 0.09, 0.07, 0.97)
const FRAME := Color(0.82, 0.70, 0.48)
const INK := Color(0.98, 0.96, 0.90)
const FADED := Color(0.97, 0.94, 0.86, 0.60)
const CAP := Color(0.29, 0.24, 0.17)
const CAP_EDGE := Color(0.55, 0.46, 0.32)
const CAP_INK := Color(1.00, 0.89, 0.58)

## The corner pixel taken off each corner, the same as the bubble's.
const NOTCH := 4.0

var _text := ""
var _key := ""


func show_lesson(text: String, key: String) -> void:
	_text = text
	_key = key
	queue_redraw()


func _draw() -> void:
	if _text.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), DIM)

	var font := get_theme_default_font()
	var font_size := get_theme_default_font_size()
	var wrap := WIDTH - PAD.x * 2.0
	var words := font.get_multiline_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT,
		wrap, font_size)
	var cap := _cap_size(font, font_size)

	var tall := words.y + GAP + cap.y + PAD.y * 2.0
	var box := Rect2(((size - Vector2(WIDTH, tall)) * 0.5).round(),
		Vector2(WIDTH, tall).ceil())
	_panel(box)

	draw_multiline_string(font, box.position + PAD
		+ Vector2(0.0, font.get_ascent(font_size)), _text,
		HORIZONTAL_ALIGNMENT_LEFT, wrap, font_size, -1, INK)

	# The keycap and its sentence sit on one line, centred together, so the eye
	# lands on the key rather than on the text beside it.
	var tail := " para seguir"
	var tail_wide := font.get_string_size(tail, HORIZONTAL_ALIGNMENT_LEFT, -1,
		font_size).x
	var at := Vector2(box.get_center().x - (cap.x + tail_wide) * 0.5,
		box.end.y - PAD.y - cap.y).round()
	_keycap(Rect2(at, cap), font, font_size)
	draw_string(font, at + Vector2(cap.x, cap.y * 0.5
		+ font.get_ascent(font_size) * 0.5 - 1.0), tail,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, FADED)


func _cap_size(font: Font, font_size: int) -> Vector2:
	var letters := font.get_string_size(_key, HORIZONTAL_ALIGNMENT_LEFT, -1,
		font_size)
	return (Vector2(letters.x, font.get_height(font_size)) + CAP_PAD * 2.0).ceil()


## The card: the same notched rectangle the bubble uses, so the two read as the
## same game, at a size that says this one is not decoration.
func _panel(box: Rect2) -> void:
	draw_rect(Rect2(box.position + Vector2(0.0, NOTCH),
		Vector2(box.size.x, box.size.y - NOTCH * 2.0)), BACK)
	draw_rect(Rect2(box.position + Vector2(NOTCH, 0.0),
		Vector2(box.size.x - NOTCH * 2.0, box.size.y)), BACK)
	var left := box.position.x
	var right := box.end.x
	var top := box.position.y
	var bottom := box.end.y
	draw_line(Vector2(left + NOTCH, top), Vector2(right - NOTCH, top), FRAME, 1.0)
	draw_line(Vector2(left + NOTCH, bottom), Vector2(right - NOTCH, bottom),
		FRAME, 1.0)
	draw_line(Vector2(left, top + NOTCH), Vector2(left, bottom - NOTCH), FRAME, 1.0)
	draw_line(Vector2(right, top + NOTCH), Vector2(right, bottom - NOTCH),
		FRAME, 1.0)


## A key, drawn as a key: a block with a lit top face and a body under it, so it
## reads as something that sticks up and can be pressed.
func _keycap(box: Rect2, font: Font, font_size: int) -> void:
	draw_rect(Rect2(box.position + Vector2(0.0, CAP_LIFT), box.size), CAP_EDGE)
	draw_rect(box, CAP)
	draw_rect(box, CAP_EDGE, false, 1.0)
	draw_string(font, box.position + Vector2(CAP_PAD.x,
		CAP_PAD.y + font.get_ascent(font_size)), _key,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, CAP_INK)
