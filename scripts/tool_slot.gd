class_name ToolSlot
extends Control

## One thing you can reach for, drawn: the key that reaches for it, its picture,
## and a strip underneath saying how much of it you have.
##
## The slot always knows what it is for, whether or not you own any, and draws a
## ghost of it when you do not — so the quick bar tells you what `3` will hold
## before you have a pick to put there.
##
## It holds a **tool**, the **seed** or the empty **hands**, which is one widget
## with a branch in it rather than three widgets, and that is deliberate: the
## whole point of putting seed and bare hands in the quick bar is that taking
## them up should look exactly like taking up an axe. Three widgets would drift
## apart, and the first thing to drift would be the thing that matters.
##
## There is one seed slot, not one per crop: which crop is a setting, chosen in
## the inventory, and having seed in your hands is the choice you make while
## working. Four boxes of grain beside the tools were four keys for one job.

## Emitted when the slot is clicked with something in it.
signal picked(kind: int)

const FRAME := Color(0.42, 0.35, 0.25)
const FRAME_HELD := Color(1.00, 0.87, 0.55)
const BACK := Color(0.09, 0.08, 0.06, 0.88)
const BACK_HELD := Color(0.24, 0.20, 0.14, 0.92)
const KEY := Color(0.95, 0.92, 0.84, 0.45)
const WEAR_BACK := Color(0.16, 0.13, 0.10)
const WEAR_FULL := Color(0.44, 0.76, 0.36)
const WEAR_LOW := Color(0.82, 0.28, 0.24)

## How faint the picture of a tool you have not made yet is.
const GHOST := 0.22

## Below this fraction of its life a tool's bar turns red, so it warns you before
## it breaks rather than after.
const WARN := 0.35

## The slot read from the top down: the key number, the box the thing sits in, and
## the band underneath that says how much of it you have.
##
## `FOOT_HEIGHT` is tall enough for a digit rather than for the wear bar it mostly
## holds, so that a slot of seed and a slot of tool come out exactly the same
## height. Nine slots in a row that did not agree on that would step up and down
## along the bottom of the screen.
const WIDTH := 28.0
const KEY_HEIGHT := 10.0
const BOX_HEIGHT := 26.0
const FOOT_HEIGHT := 10.0
const BAR_HEIGHT := 3.0
const PADDING := 3.0

## What this slot reads: `Toolkit.KINDS`, nothing at all, or `Crop.KINDS`.
const TOOL := 0
const HANDS := 1
const SEED := 2
## Or just a picture with a count under it, set in `picture`: what you harvested
## and what you have to eat, on the inventory's shelves.
const PICTURE := 3

## The hands' key: the tenth, written `0` the way the keyboard has it, at the
## start of the row - putting everything down is where you begin.
const HANDS_KEY := 10
## The seed's, after the tools: six tools take `1` to `6`, so it is `7`. It is
## the key of whatever you carry to use up (`Bag.item`): seed, a dish, a work.
const SEED_KEY := 7

## What this slot is for, and which table that means. Set both before adding the
## node to the tree; the seed slot's `kind` changes with the crop chosen.
var kind := Toolkit.NONE
var holds := TOOL
var picture: Texture2D = null

## Whether this is a place in the quick bar — which is what puts a key number
## over it and a wear bar under it — or just the picture beside a recipe.
var in_bar := true
## Whether the key goes over it. Not on the inventory's seed shelf: a box per
## crop with one key between them, so a `7` over each would be wrong for three.
var keyed := true

## How many jobs the tool has left, or how many grains of the crop are in the bag
## (and one for the hands, which never run out). One number either way, which is
## what lets one slot draw them all.
var _uses := 0
var _held := false
## Whether the tool is its master's version (`Toolkit.MASTERS`), drawn as that.
var _master := false


func _ready() -> void:
	var height := BOX_HEIGHT
	if in_bar:
		height += FOOT_HEIGHT + 1.0
		if keyed:
			height += KEY_HEIGHT
	custom_minimum_size = Vector2(WIDTH, height)


## `uses` is how many jobs the tool has left, zero for one you have not made;
## `master`, whether it is the master's.
func show_tool(uses: int, held: bool, master := false) -> void:
	_uses = uses
	_held = held
	_master = master
	queue_redraw()


## The key this slot answers to: a tool's number counted from one, or the hands'
## or the seed's own.
func key() -> int:
	if holds == HANDS:
		return HANDS_KEY
	if holds == SEED:
		return SEED_KEY
	return kind + 1


func _gui_input(event: InputEvent) -> void:
	if _uses > 0 and event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		picked.emit(kind)
		accept_event()


func _draw() -> void:
	var top := 0.0
	if in_bar and keyed:
		top = KEY_HEIGHT
		var font := get_theme_default_font()
		var font_size := get_theme_default_font_size()
		draw_string(font, Vector2(0.0, font.get_ascent(font_size)),
			str(key() % 10), HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size,
			FRAME_HELD if _held else KEY)

	var box := Rect2(0.0, top, WIDTH, BOX_HEIGHT)
	draw_rect(box, BACK_HELD if _held else BACK)
	draw_rect(box, FRAME_HELD if _held else FRAME, false, 1.0)
	var faint := 1.0 if _uses > 0 or not in_bar else GHOST
	match holds:
		HANDS:
			Bubble.draw_glyph(self, &"fist", box)
		PICTURE:
			# An empty place in the inventory's row has no picture.
			if picture:
				_draw_picture(box, faint)
		SEED:
			# The quick bar's last slot holds a dish or a work as a picture.
			if picture:
				_draw_picture(box, faint)
			# No seed yet: an empty box, the key still over it.
			elif kind != Crop.NONE:
				Crop.draw_seeds(self, kind, box.grow(-PADDING), faint)
		_:
			Toolkit.draw_icon(self, kind, box.grow(-PADDING), faint, _master)

	if not in_bar or _uses <= 0 or holds == HANDS:
		return

	# What is left, under the box. A tool gets a bar and a seed gets a number, and
	# the difference is not a style choice: a tool's life is a fraction of a known
	# whole, which a bar says at a glance, and a handful of grain has no maximum to
	# be a fraction of - a bar would need one invented.
	if holds == SEED or holds == PICTURE:
		var font := get_theme_default_font()
		var font_size := get_theme_default_font_size()
		draw_string(font, Vector2(0.0, box.end.y + font.get_ascent(font_size) - 1.0),
			str(_uses), HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size,
			FRAME_HELD if _held else KEY)
		return

	# The wear bar, the same shape as the energy bar and for the same reason:
	# a number would make you read, where a bar you take in while walking.
	var most: int = Toolkit.KINDS[kind]["uses"]
	var left := float(_uses) / most
	var bar := Rect2(1.0, box.end.y + 1.0, WIDTH - 2.0, BAR_HEIGHT)
	draw_rect(bar, WEAR_BACK)
	draw_rect(Rect2(bar.position, Vector2(floorf(bar.size.x * left), bar.size.y)),
		WEAR_LOW if left <= WARN else WEAR_FULL)


func _draw_picture(box: Rect2, faint: float) -> void:
	var inner := box.grow(-1.0)
	draw_texture(picture, (inner.position + (inner.size - picture.get_size()) * 0.5).round(),
		Color(1.0, 1.0, 1.0, faint))
