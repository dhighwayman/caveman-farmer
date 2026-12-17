class_name Cursor
extends RefCounted

## The mouse pointer: a knapped flint arrowhead on a stub of shaft, pointing up
## and to the left like any pointer, its tip the hot spot. PixelLab's art
## rather than the system's arrow, which is the one thing on screen that would
## otherwise not belong to the game.
##
## A custom cursor is drawn in the screen's pixels, not the game's: the viewport
## is scaled up to the window but the cursor is not. So it is blown up here by
## half the same factor, and again whenever the window changes size. Half,
## because at the game's own scale it would be a twentieth of the screen high,
## far bigger than any pointer; a whole factor still, so its pixels stay square.

const PICTURE := "res://assets/ui/cursor.png"
## The window height the game is drawn for, as in project.godot.
const HEIGHT := 540.0
## The most a cursor image may measure, Godot's limit.
const LARGEST := 256
## A mouse with its right button lit, at the pictogram's bottom right:
## the pictogram says what would be done, and this which button does it. Drawn
## here a row a pixel, like the font, in the rope's ochre and the balloons'
## bone and charcoal.
const MOUSE := [
	".ooooo.",
	"owwoRRo",
	"owwoRRo",
	"ooooooo",
	"owwwwwo",
	"owwwwwo",
	"owwwwwo",
	".owwwo.",
	"..ooo..",
]
const MOUSE_INK := {"o": Color(0.12, 0.1, 0.09), "w": Color(0.93, 0.89, 0.8),
	"R": Color(0.85, 0.53, 0.25)}

## What it is now: the arrowhead (`&""`), or a pictogram of `Bubble.GLYPHS` -
## what a right click would do to whatever it is over, worn instead of the
## arrowhead, with a mouse beside it to say so.
static var _sign := &""
## Each picture as it was last blown up, with its hot spot, so pointing at a tree
## a frame at a time is not an image resized a frame at a time.
static var _made := {}


## Puts it on, for good: a cursor outlives the scene that set it.
static func wear(tree: SceneTree) -> void:
	_fit()
	if not tree.root.size_changed.is_connected(_fit):
		tree.root.size_changed.connect(_fit)


## Points with `sign` (`&""` for the arrowhead). Cheap to call every frame: only
## a change reaches the display server.
static func point(sign: StringName) -> void:
	if sign == _sign:
		return
	_sign = sign
	_fit(false)


static func _fit(resized := true) -> void:
	if resized:
		_made.clear()
	if not _made.has(_sign):
		_made[_sign] = _blown_up(_sign)
	var made: Array = _made[_sign]
	Input.set_custom_mouse_cursor(made[0], Input.CURSOR_ARROW, made[1])


## A picture at the window's scale, and its hot spot: the flint's tip, or a
## pictogram's middle, since it stands for what it is held over.
static func _blown_up(sign: StringName) -> Array:
	var head: Image
	if sign == &"":
		head = (load(PICTURE) as Texture2D).get_image()
	else:
		head = Bubble.SIGNS.get_image().get_region(Rect2i(
			Vector2i(Bubble.GLYPHS.find(sign) * int(Bubble.GLYPH.x), 0), Vector2i(Bubble.GLYPH)))
	head = head.get_region(head.get_used_rect())
	var tip := _tip(head) if sign == &"" else head.get_size() / 2
	if sign != &"":
		head = _with_mouse(head)
	var scale := maxi(1, floori(DisplayServer.window_get_size().y / HEIGHT / 2.0))
	scale = mini(scale, LARGEST / maxi(head.get_width(), head.get_height()))
	head.resize(head.get_width() * scale, head.get_height() * scale,
		Image.INTERPOLATE_NEAREST)
	return [head, tip * scale]


## A pictogram with `MOUSE` at its bottom right, just clear of it, the canvas
## grown to hold it.
static func _with_mouse(picture: Image) -> Image:
	var mouse := Vector2i(MOUSE[0].length(), MOUSE.size())
	var at := Vector2i(picture.get_width() + 1, picture.get_height() - mouse.y)
	var out := Image.create(maxi(picture.get_width(), at.x + mouse.x),
		maxi(picture.get_height(), at.y + mouse.y), false, Image.FORMAT_RGBA8)
	picture.convert(Image.FORMAT_RGBA8)
	out.blit_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()), Vector2i.ZERO)
	for y in mouse.y:
		for x in mouse.x:
			var ink: String = MOUSE[y][x]
			if MOUSE_INK.has(ink):
				out.set_pixel(at.x + x, at.y + y, MOUSE_INK[ink])
	return out


## The opaque pixel nearest the top-left corner: where the flint ends.
static func _tip(picture: Image) -> Vector2i:
	for reach in picture.get_width() + picture.get_height():
		for x in reach + 1:
			var y := reach - x
			if x < picture.get_width() and y < picture.get_height() \
					and picture.get_pixel(x, y).a > 0.5:
				return Vector2i(x, y)
	return Vector2i.ZERO
