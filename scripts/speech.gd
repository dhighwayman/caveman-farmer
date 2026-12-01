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
## of the picture after it (`Folk.signs`), painted like the pictures are.
##
## It is read, not lit: the world's tint (`Clock.tint`) is undone over it, so a
## building asking at dusk asks in the same pale rock as the thought at the top
## of the screen.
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

## The counts, painted in the plus's own red ochre with its charcoal edge (read
## off `glyphs.png`) rather than written in the interface's font: "3x [wood]"
## is one row of cave painting, not a label beside a picture. Digits are three
## dabs by five; the "x" is a smaller cross of finer dabs, so it reads as the
## word between the number and the thing.
const PAINT := Color("8c2c1d")
const EDGE := Color("0b0302")
const DAB := 4.0
const TIMES_DAB := 3.0
const KERN := 3.0
const DIGITS := {
	"0": ["###", "#.#", "#.#", "#.#", "###"],
	"1": [".#.", "##.", ".#.", ".#.", "###"],
	"2": ["###", "..#", "###", "#..", "###"],
	"3": ["###", "..#", ".##", "..#", "###"],
	"4": ["#.#", "#.#", "###", "..#", "..#"],
	"5": ["###", "#..", "###", "..#", "###"],
	"6": ["###", "#..", "###", "#.#", "###"],
	"7": ["###", "..#", ".#.", ".#.", ".#."],
	"8": ["###", "#.#", "###", "#.#", "###"],
	"9": ["###", "#.#", "###", "..#", "###"],
	"x": ["#...#", ".#.#.", "..#..", ".#.#.", "#...#"],
}

var above := ABOVE
var _fade: Tween
var _signs: Array = []
var _run := 0


func _ready() -> void:
	# Over everything in the world, whatever the Y sort makes of the speaker.
	z_as_relative = false
	z_index = 100
	modulate.a = 0.0


func _process(_delta: float) -> void:
	var tint := Clock.tint
	self_modulate = Color(1.0 / maxf(tint.r, 0.01), 1.0 / maxf(tint.g, 0.01),
		1.0 / maxf(tint.b, 0.01))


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
			_paint(_count(item), at)
		else:
			draw_texture_rect_region(Bubble.SIGNS, Rect2(at, glyph),
				Rect2(Vector2(Bubble.GLYPHS.find(item) * glyph.x, 0.0), glyph))
		at.x += _width(item) + Bubble.GLYPH_GAP


func _count(amount: int) -> String:
	return "%dx" % amount


## Paints a count from `at`, each character on the glyphs' middle line: every
## edge first and then every dab, so the strokes of one character join up.
func _paint(text: String, at: Vector2) -> void:
	for edge in [true, false]:
		var x := at.x
		for letter in text:
			var rows: Array = DIGITS[letter]
			var dab := _dab(letter)
			var top := at.y + roundf((Bubble.GLYPH.y - rows.size() * dab) * 0.5)
			for row in rows.size():
				for column in rows[row].length():
					if rows[row][column] != "#":
						continue
					var cell := Rect2(x + column * dab, top + row * dab, dab, dab)
					if edge:
						draw_rect(cell.grow(1.0), EDGE)
					else:
						draw_rect(cell, PAINT)
			x += rows[0].length() * dab + KERN


func _dab(letter: String) -> float:
	return TIMES_DAB if letter == "x" else DAB


## How wide an item of a row is: a glyph's cell, or the painted count.
func _width(item: Variant) -> float:
	if not item is int:
		return Bubble.GLYPH.x
	var width := -KERN
	for letter in _count(item):
		width += DIGITS[letter][0].length() * _dab(letter) + KERN
	return width
