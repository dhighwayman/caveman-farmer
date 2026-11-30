class_name Crop
extends Node2D

## What grows in a furrow: four crops, one scene and one table.
##
## They are the founder crops - wheat, barley, lentils and peas, the first four
## anybody sowed on purpose - and they differ in three numbers, so this is
## `Harvestable.KINDS` again with different columns. A kind's number is its *row*
## in crop.png, and a row is the sprout, the stalk and the ripe plant swaying, so
## a plant's frame is its kind's row plus how grown it is and there is nothing to
## keep in sync.
##
## **The grain is the seed.** You sow one and a ripe plant hands several back,
## which is how a field actually worked before anybody sold anything, and which
## saves the game a second set of counters: there is no "wheat seed" that is a
## different thing from "wheat". It is also the whole economy - a crop that gave
## back one would be a way to pass the time, and one that gives back four is a
## reason to clear ground.

## Emitted when the last stage is reached, so the field can say so without being
## asked every frame.
signal ripened

const TRIGO := 0
const CEBADA := 1
const LENTEJA := 2
const GUISANTE := 3

## No seed chosen. What `_sowing` holds before you have ever found one.
const NONE := -1

## How many stages of growth each crop is drawn in.
const STAGES := 3

## The ripe stage is not one picture but a sway, PixelLab's, of this many frames
## at this rate - which is what tells a field that is ready from one that is
## nearly ready at a glance, without a sparkle on top. Slower than the trees,
## because ears of grain are heavier than leaves, and it reads that way.
const SWAY := 9
const SWAY_FPS := 5.0

## Everything the four differ in: how many days it takes from sowing to ripe,
## and how many grains the ripe plant gives back for the one that went in.
##
## Fast and thin against slow and fat, which is the only decision a seed has to
## offer: barley is ready in two days, lentils take twice that and pay nearly
## double. Days of the game's clock (`Clock.DAY`), not seconds of yours: a field
## is something you come back to, and a night slept through is a night it grew.
## `name` is what the workshop calls it.
##
## `tint` is the colour of its grain in the quick bar, and it is a column here for
## the same reason `chart` is a column in `World.ZONES`: a crop you add is a row,
## and a crop with no colour is a slot you cannot tell from the one beside it.
## Four grains drawn in four colours rather than four tiny pictures, because at 22
## pixels the four plants are four green smudges - which is the same finding that
## put a word in the HUD instead of an icon.
const KINDS := {
	TRIGO: {"name": "Trigo", "days": 3.0, "gives": 3,
		"tint": Color(0.90, 0.74, 0.34)},
	CEBADA: {"name": "Cebada", "days": 2.0, "gives": 3,
		"tint": Color(0.82, 0.80, 0.56)},
	LENTEJA: {"name": "Lentejas", "days": 4.0, "gives": 5,
		"tint": Color(0.76, 0.45, 0.28)},
	GUISANTE: {"name": "Guisantes", "days": 3.5, "gives": 4,
		"tint": Color(0.54, 0.70, 0.36)},
}

## How many grains a slot draws, and where each sits in the box as a fraction of
## it. Three rather than one, because one grain reads as a bug and a little heap
## reads as a handful of seed - and they are placed by hand rather than on a line,
## for the same reason the campfire's stones are.
const GRAINS := [
	{"at": Vector2(0.32, 0.36), "size": 1.00},
	{"at": Vector2(0.64, 0.46), "size": 0.92},
	{"at": Vector2(0.44, 0.68), "size": 1.06},
]

## How big one grain is, in pixels, and how much darker its crease is.
const GRAIN := Vector2(5.0, 7.0)
const CREASE := 0.62

## What a thing looks like when the action key is aimed at it, at the top and the
## bottom of its pulse.
##
## Warm rather than white: white washes the colour out of a sprite this small, and
## the point is to say "this one", not "this one, faded".
##
## And it pulses, because a steady tint on a tree in a wood full of trees is a
## tree that is slightly the wrong colour. The same reasoning the ripples on the
## water and the cross on the map were built on: at this size, movement is found
## before colour is.
const LIT := Color(1.55, 1.45, 1.10)
const LIT_LOW := Color(1.12, 1.08, 0.96)

## How long one breath of that pulse takes, one way.
const PULSE := 0.75

## Which of the four this is. Set it before adding the node to the tree.
@export var kind := TRIGO

@onready var _sprite: Sprite2D = $Sprite2D

## The clock it grows by, handed in by `main.gd`, and when on it this was sown.
## Its age is the difference, worked out each frame rather than counted up, so
## it cannot drift and the night `Clock.skip_to_dawn` jumps over counts.
var clock: Clock
var sown := 0.0

var _stage := 0
var _swaying := 0.0
var _pulse: Tween


func _ready() -> void:
	_show()


func _process(delta: float) -> void:
	if ripe():
		_swaying += delta
		_show()
		return
	if not clock:
		return
	var grown: float = (clock.now() - sown) / (KINDS[kind]["days"] * Clock.DAY)
	var stage := mini(int(grown * (STAGES - 1)), STAGES - 1)
	if stage == _stage:
		return
	_stage = stage
	_show()
	if ripe():
		ripened.emit()


## Brightens it, or puts it back. What `E` is about to work is the one thing on
## screen worth pointing at, and the cell box used to point at the ground instead.
##
## A tint on the sprite rather than an outline behind it: `modulate` multiplies,
## so lightening is the one thing it can do well and flattening to a silhouette is
## the one thing it cannot.
func highlight(on: bool) -> void:
	if _pulse:
		_pulse.kill()
		_pulse = null
	if not on:
		_sprite.modulate = Color.WHITE
		return
	_sprite.modulate = LIT
	_pulse = create_tween().set_loops()
	_pulse.tween_property(_sprite, "modulate", LIT_LOW, PULSE)
	_pulse.tween_property(_sprite, "modulate", LIT, PULSE)


## Whether there is anything to pull up. The field asks this before it charges
## for the effort, the same way a stripped bush is free to poke at.
func ripe() -> bool:
	return _stage >= STAGES - 1


## What a saved game needs to know about it: when it was sown.
func growth() -> Array:
	return [sown]


## What pulling it up hands over, in grains of itself.
func harvest() -> int:
	return KINDS[kind]["gives"]


func _show() -> void:
	var sway := int(_swaying * SWAY_FPS) % SWAY if ripe() else 0
	_sprite.frame = kind * _sprite.hframes + _stage + sway


## Draws a little heap of one crop's grain into `box`, for whoever is drawing a
## slot. The mirror of `Toolkit.draw_icon`, and here rather than in the slot for
## the same reason: what a crop looks like is the crop's business.
##
## `faint` is how solid to draw it, so a slot for a crop you have no grain of can
## still show what belongs there.
static func draw_seeds(canvas: CanvasItem, crop: int, box: Rect2,
		faint := 1.0) -> void:
	var tint: Color = KINDS[crop]["tint"]
	tint.a *= faint
	var dark := Color(tint.r * CREASE, tint.g * CREASE, tint.b * CREASE, tint.a)
	for grain: Dictionary in GRAINS:
		var span: Vector2 = GRAIN * grain["size"]
		# Rounded, because a grain drawn on a half pixel is a grain with a soft
		# edge, and nothing else on this screen has one.
		var at: Vector2 = (box.position + box.size * grain["at"] - span * 0.5).round()
		# An oval built out of three courses rather than a polygon: at five pixels
		# across, a circle and a rounded rectangle are the same shape, and this one
		# lands on whole pixels by construction.
		canvas.draw_rect(Rect2(at + Vector2(1.0, 0.0),
			Vector2(span.x - 2.0, span.y)), tint)
		canvas.draw_rect(Rect2(at + Vector2(0.0, 1.0),
			Vector2(span.x, span.y - 2.0)), tint)
		# The crease down the middle, which is what makes it a seed and not a bead.
		canvas.draw_rect(Rect2(at + Vector2(roundf(span.x * 0.5) - 1.0, 2.0),
			Vector2(1.0, span.y - 4.0)), dark)
