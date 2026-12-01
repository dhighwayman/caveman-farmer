class_name ToolSlot
extends Control

## One thing you can reach for, drawn: the key that reaches for it, its picture,
## and a strip underneath saying how much of it you have.
##
## The slot always knows what it is for, whether or not you own any, and draws a
## ghost of it when you do not — so the quick bar tells you what `3` will hold
## before you have a pick to put there.
##
## It holds either a **tool** or a **seed**, which is one widget with a branch in
## it rather than two widgets, and that is deliberate: the whole point of putting
## seed in the quick bar is that choosing what to sow should look exactly like
## choosing what to swing. Two widgets would drift apart, and the first thing to
## drift would be the thing that matters.
##
## The seed half exists because the crop you were about to sow used to be chosen
## in the workshop, three keys deep, and shown as a line of text in the corner.
## That is a setting, not a choice you make while working.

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

## Which of the two tables this slot reads: `Toolkit.KINDS` or `Crop.KINDS`.
const TOOL := 0
const SEED := 1

## Where the seed keys start. Six tools take `1` to `6`, so the four crops take
## `7` to `0` - the tenth key, written `0` the way the keyboard has it - which is
## why a kind's number can still be its key with two tables sharing one row of
## keys, and why there is no eleventh of anything.
const SEED_KEY := 7

## What this slot is for, and which of the two tables that means. Set both before
## adding the node to the tree.
var kind := Toolkit.NONE
var holds := TOOL

## Whether this is a place in the quick bar — which is what puts a key number
## over it and a wear bar under it — or just the picture beside a recipe.
var in_bar := true

## How many jobs the tool has left, or how many grains of the crop are in the bag.
## One number either way, which is what lets one slot draw both.
var _uses := 0
var _held := false


func _ready() -> void:
	var height := BOX_HEIGHT
	if in_bar:
		height += KEY_HEIGHT + FOOT_HEIGHT + 1.0
	custom_minimum_size = Vector2(WIDTH, height)


## `uses` is how many jobs the tool has left, zero for one you have not made.
func show_tool(uses: int, held: bool) -> void:
	_uses = uses
	_held = held
	queue_redraw()


## The key this slot answers to. Its number in whichever table it reads, shifted
## past the tools if it is a seed.
func key() -> int:
	return kind + (SEED_KEY if holds == SEED else 1)


func _gui_input(event: InputEvent) -> void:
	if _uses > 0 and event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		picked.emit(kind)
		accept_event()


func _draw() -> void:
	var top := 0.0
	if in_bar:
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
	if holds == SEED:
		Crop.draw_seeds(self, kind, box.grow(-PADDING), faint)
	else:
		Toolkit.draw_icon(self, kind, box.grow(-PADDING), faint)

	if not in_bar or _uses <= 0:
		return

	# What is left, under the box. A tool gets a bar and a seed gets a number, and
	# the difference is not a style choice: a tool's life is a fraction of a known
	# whole, which a bar says at a glance, and a handful of grain has no maximum to
	# be a fraction of - a bar would need one invented.
	if holds == SEED:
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
