# 60 - El bocadillo de piedra: los bocadillos y los pensamientos se dibujan
# sobre una losa de PixelLab (`assets/ui/balloon.png`, y su pico aparte)
# estirada a lo que dicen, en vez de un rectángulo con su triángulo.

CUTS = {
    "scripts/speech.gd": [
        cut('''const ABOVE := 50.0
const PAD := Vector2(8.0, 6.0)
const TAIL := 9.0

## The balloon is a PixelLab slab of sandstone (`assets/ui/balloon.png`, cut by
## `pixellab.py balloon`): its corners kept as drawn and the rest stretched to
## the words, `SLAB_CORNER` from the top left and `SLAB_CORNER_END` from the
## bottom right, `SLAB_OUT` outside the box the words need because its edge is
## thicker than a line. Its tail is a piece apart, laid back over the middle of
## the bottom edge `TAIL_INTO` pixels up: stretching the slab never stretches
## the tail.
const SLAB := preload("res://assets/ui/balloon.png")
const SLAB_TAIL := preload("res://assets/ui/balloon_tail.png")
const SLAB_CORNER := Vector2(16.0, 8.0)
const SLAB_CORNER_END := Vector2(16.0, 9.0)
const SLAB_OUT := 2.0
const TAIL_INTO := 4.0
## Its stone and its outline, for whatever has to match it (a thought's dots).
const STONE := Color8(226, 201, 161)
const OUTLINE := Color8(67, 56, 49)
''', '''const ABOVE := 50.0
const PAD := Vector2(6.0, 5.0)
const TAIL := 5.0
'''),
        cut('''const FADE := 0.25
''', '''const FADE := 0.25

const FRAME := Color(0.20, 0.15, 0.10)
'''),
        cut('''		-above - TAIL - inner.y - PAD.y * 2.0), inner + PAD * 2.0)
	var slab := box.grow(SLAB_OUT)
	_box = slab
	Speech.stone(get_canvas_item(), slab)
	# The tail, under the middle, pointing at the speaker.
	draw_texture(SLAB_TAIL, Vector2(-floorf(SLAB_TAIL.get_width() * 0.5),
		slab.end.y - TAIL_INTO))
''', '''		-above - TAIL - inner.y - PAD.y * 2.0), inner + PAD * 2.0)
	_box = box.grow(1.0)
	draw_rect(box.grow(1.0), FRAME)
	draw_rect(box, Bubble.ROCK)
	# The tail: a little triangle under the middle, pointing at the speaker.
	var foot := Vector2(0.0, box.end.y)
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-TAIL, -1.0),
		foot + Vector2(TAIL, -1.0), foot + Vector2(0.0, TAIL)]), Bubble.ROCK)
	draw_line(foot + Vector2(-TAIL, 0.0), foot + Vector2(0.0, TAIL), FRAME)
	draw_line(foot + Vector2(TAIL, 0.0), foot + Vector2(0.0, TAIL), FRAME)
'''),
        cut('''	return DIGITS[letter][0].length() * (X_DAB if letter == "x" else DAB)


## The slab, stretched over `rect` on a canvas item and tinted `tint`: a
## balloon's, and a thought's (`Bubble`), which flares it on the way in.
static func stone(item: RID, rect: Rect2, tint := Color.WHITE) -> void:
	RenderingServer.canvas_item_add_nine_patch(item, rect, Rect2(Vector2.ZERO, SLAB.get_size()),
		SLAB.get_rid(), SLAB_CORNER, SLAB_CORNER_END, RenderingServer.NINE_PATCH_STRETCH,
		RenderingServer.NINE_PATCH_STRETCH, true, tint)
''', '''	return DIGITS[letter][0].length() * (X_DAB if letter == "x" else DAB)
'''),
    ],
    "scripts/bubble.gd": [
        cut('''
## The box around the pictures - the balloon's slab of stone (`Speech.stone`) -
## and the dots under it, of the same stone.
''', '''
## The box around the pictures, and the dots under it.
'''),
        cut('''const PAD := Vector2(9.0, 7.0)
''', '''const PAD := Vector2(9.0, 7.0)
const NOTCH := 3.0
'''),
        cut('''
## What the slab flares to on the way in, brighter than itself, and how far
## below its place the box starts. Five pixels is enough to read as movement.
const FLARE := Color(1.30, 1.25, 1.10)
''', '''
const BACK := Color(0.09, 0.08, 0.06, 0.90)
const FRAME := Color(0.72, 0.62, 0.44)

## What the frame flares to on the way in, and how far below its place the box
## starts. Five pixels is enough to read as movement.
const FLARE := Color(1.00, 0.93, 0.70)
'''),
        cut('''const GLYPH_GAP := 6.0
''', '''const GLYPH_GAP := 6.0
const ROCK := Color(0.80, 0.71, 0.55, 0.96)
'''),
        cut('''
## A row of glyphs on the slab of stone, with the dots under it.
''', '''
## A row of glyphs on a slab of rock, framed, with the dots under it.
'''),
        cut('''		(row + PAD * 2.0).ceil())
	Speech.stone(get_canvas_item(), box, Color.WHITE.lerp(FLARE, 1.0 - pop))
''', '''		(row + PAD * 2.0).ceil())
	_panel(box, ROCK)
'''),
        cut('''		at.x += GLYPH.x + GLYPH_GAP
	_dots(box, Speech.STONE)
''', '''		at.x += GLYPH.x + GLYPH_GAP
	_dots(box, ROCK)


## The panel: a rectangle with its four corner pixels taken off. Rounding a
## corner at this scale is not a curve, it is a missing pixel, and drawing three
## rectangles instead of one is the cheapest way to say so.
func _panel(box: Rect2, back := BACK) -> void:
	var frame := FRAME.lerp(FLARE, 1.0 - pop)
	draw_rect(Rect2(box.position + Vector2(0.0, NOTCH),
		Vector2(box.size.x, box.size.y - NOTCH * 2.0)), back)
	draw_rect(Rect2(box.position + Vector2(NOTCH, 0.0),
		Vector2(box.size.x - NOTCH * 2.0, box.size.y)), back)
	# The frame, as four lines rather than an outlined rect, so it follows the
	# notches instead of squaring them off again.
	var left := box.position.x
	var right := box.end.x
	var top := box.position.y
	var bottom := box.end.y
	draw_line(Vector2(left + NOTCH, top), Vector2(right - NOTCH, top), frame, 1.0)
	draw_line(Vector2(left + NOTCH, bottom), Vector2(right - NOTCH, bottom),
		frame, 1.0)
	draw_line(Vector2(left, top + NOTCH), Vector2(left, bottom - NOTCH), frame, 1.0)
	draw_line(Vector2(right, top + NOTCH), Vector2(right, bottom - NOTCH),
		frame, 1.0)
'''),
        cut('''## is over instead of exactly on it.
func _dots(box: Rect2, back: Color) -> void:
''', '''## is over instead of exactly on it.
func _dots(box: Rect2, back := BACK) -> void:
'''),
        cut('''			box.end.y + 4.0 + i * DOT_STEP)
		draw_circle(at, radius + 1.0, Speech.OUTLINE)
''', '''			box.end.y + 4.0 + i * DOT_STEP)
		draw_circle(at, radius + 1.0, FRAME.lerp(FLARE, 1.0 - pop))
'''),
    ],
}
