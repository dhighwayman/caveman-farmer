class_name Notice
extends Control

## Where you are. A banner across the top that fades itself out.
##
## This is the third and quietest of three ways the game says something, and the
## three are separate because what they say is not the same kind of thing:
##
## - A **lesson** (`lesson.gd`) is a rule. It stops the world and waits for its
##   key, because a player who walks past "E fells a tree" cannot play.
## - A **thought** (`bubble.gd`) is something he notices. It gets the beat and
##   drifts off after a few seconds, so it is hard to miss and costs nothing to
##   miss anyway.
## - A **notice** is a place. It costs *nothing* to miss, because the place is
##   still there and you are standing in it.
##
## Arriving somewhere used to be a thought, which meant crossing into the forest
## slowed the world down and put a balloon over your head. That is a lot of
## ceremony for a caption, and in a world of thirteen zones it fires often enough
## to become the thing you are waiting to get past. So: no beat, no slow motion,
## no key, no queue. It fades in over the corner of the sky, sits there long
## enough to read, and goes.
##
## Two lines, and they carry different weight. The **name** is what you came for
## and reads in a glance. The **line** under it is what the place is good for -
## worth a sentence, and only ever shown the first time, because after that you
## know.
##
## Drawn rather than laid out, like everything else small in this game, and for
## the usual reason: it changes size with the words.

const FROM_TOP := 8.0

## How long it holds at full strength before it starts to go, and how long each
## fade takes. `LINGER` is generous on purpose - it is the one message with no
## key to press, so reading it has to be possible without stopping.
const LINGER := 3.4
const RISE := 0.22
const FALL := 0.7

## How far up it slides in from. Small: this drifts down into place rather than
## popping, which is the visual difference between an announcement and an alert.
const SLIDE := 6.0

const BACK := Color(0.07, 0.06, 0.05, 0.72)
const RULE := Color(0.86, 0.74, 0.46, 0.55)
const NAME := Color(1.00, 0.93, 0.74)
const LINE := Color(0.84, 0.82, 0.76)

const PAD := Vector2(10.0, 5.0)
const GAP := 2.0

## How wide the second line is allowed to run before it wraps.
const WRAP := 240.0

var _name := ""
var _line := ""
## Slides with the fade, driven by the same tween.
var _slide := 0.0
var _tween: Tween


## Says where you are. `line` is what the place is for, and is empty on every
## visit after the first.
func show_place(place: String, line := "") -> void:
	_name = place
	_line = line
	_slide = 1.0
	queue_redraw()
	# A new place cancels the old banner outright rather than queueing behind it.
	# Queueing is for things you have to be told; this is a caption, and a caption
	# for where you were two seconds ago is worse than no caption.
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, RISE)
	_tween.parallel().tween_property(self, "_slide", 0.0, RISE) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(LINGER)
	_tween.tween_property(self, "modulate:a", 0.0, FALL)


func _ready() -> void:
	modulate.a = 0.0


func _draw() -> void:
	if _name.is_empty():
		return
	var font := get_theme_default_font()
	var font_size := get_theme_default_font_size()
	var heading := font.get_string_size(_name, HORIZONTAL_ALIGNMENT_CENTER, -1,
		font_size)
	var words := Vector2.ZERO
	if not _line.is_empty():
		words = font.get_multiline_string_size(_line, HORIZONTAL_ALIGNMENT_CENTER,
			WRAP, font_size)

	var inner := Vector2(maxf(heading.x, words.x), heading.y + words.y)
	if not _line.is_empty():
		inner.y += GAP
	# Whole pixels, or the pixel font lands between them and goes soft.
	var box := Rect2(
		Vector2(roundf((size.x - inner.x) * 0.5 - PAD.x),
			roundf(FROM_TOP - _slide * SLIDE)),
		inner + PAD * 2.0)
	draw_rect(box, BACK)
	# A rule along the bottom instead of a border all the way round. A closed box
	# is a panel you have to dismiss; an underline is a caption.
	draw_rect(Rect2(box.position.x, box.end.y - 1.0, box.size.x, 1.0), RULE)

	var text := box.position + PAD
	draw_string(font, text + Vector2(0.0, font.get_ascent(font_size)), _name,
		HORIZONTAL_ALIGNMENT_CENTER, inner.x, font_size, NAME)
	if _line.is_empty():
		return
	draw_multiline_string(font,
		text + Vector2(0.0, heading.y + GAP + font.get_ascent(font_size)),
		_line, HORIZONTAL_ALIGNMENT_CENTER, inner.x, font_size, -1, LINE)
