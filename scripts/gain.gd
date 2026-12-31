class_name Gain
extends Node2D

## What you just picked up, said where you picked it up: "+3" and its picture,
## rising off the tree, the rock, the water or the furrow and fading.
##
## The corner used to count the bag, and its numbers going up were the news
## that a blow had paid. Once the inventory held everything carried, the
## corner was a second copy of it to read while walking; this is the one part
## of it worth keeping, and it is better here: the number is next to what gave
## it, not across the screen. Like `Handover`, it changes nothing - the bag is
## already settled - and frees itself.

## How far it rises, how long it is up, and when in that it starts to fade.
const RISE := 20.0
const UP_FOR := 1.1
const FADE_FROM := 0.55
## From the cell's middle, where it starts: above the thing, not on it.
const ABOVE := Vector2(0.0, -26.0)
## From his feet, for what came from under them: clear of his head.
const OVERHEAD := Vector2(0.0, -36.0)
## How far up each next gain of the same blow starts (a herb and its seed),
## so the two read as two lines rather than one smudge.
const LINE := 24.0
## The words: the interface's pixel font, pale with a dark rim so it reads on
## grass, sand and snow alike.
const INK := Color(1.0, 0.95, 0.80)
const RIM := Color(0.16, 0.11, 0.07)
const GAP := 2.0
## The box grain is drawn in, the size of the materials' pictures.
const SEEDS := Vector2(24.0, 24.0)

var amount := 0
## What it is a picture of: a texture, or, for grain (which has no picture of
## its own), the crop whose seeds `Crop.draw_seeds` draws.
var picture: Texture2D = null
var crop := Crop.NONE


## `amount` of `picture` (or of `crop`'s grain) gained at `at`; `line` lifts
## the second and later gains of one blow above the first. Nothing for nought.
static func pop(parent: Node, at: Vector2, how_many: int, icon: Texture2D,
		grain := Crop.NONE, line := 0) -> void:
	if how_many <= 0:
		return
	var gain := Gain.new()
	gain.amount = how_many
	gain.picture = icon
	gain.crop = grain
	gain.position = (at + ABOVE + Vector2(0.0, -LINE * line)).round()
	parent.add_child(gain)


func _ready() -> void:
	# Over everything, like a balloon or a piece in flight.
	z_as_relative = false
	z_index = 90
	var start := position
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		position = (start + Vector2(0.0, -RISE * t)).round()
		modulate.a = 1.0 - clampf((t - FADE_FROM) / (1.0 - FADE_FROM), 0.0, 1.0),
		0.0, 1.0, UP_FOR).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(queue_free)


func _draw() -> void:
	var text := "+%d" % amount
	var font := Speech.FONT
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		Speech.FONT_SIZE).x
	var box := picture.get_size() if picture else SEEDS
	var left := -roundf((width + GAP + box.x) * 0.5)
	var base := roundf(font.get_ascent(Speech.FONT_SIZE) * 0.5)
	var spot := Vector2(left, base)
	draw_string_outline(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		Speech.FONT_SIZE, 2, RIM)
	draw_string(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, Speech.FONT_SIZE, INK)
	var corner := Vector2(left + width + GAP, -roundf(box.y * 0.5))
	if picture:
		draw_texture(picture, corner)
	elif crop != Crop.NONE:
		Crop.draw_seeds(self, crop, Rect2(corner, box))
