class_name Crop
extends Node2D

## What grows in a furrow: four crops, one scene and one table.
##
## They are the founder crops - wheat, barley, lentils and peas, the first four
## anybody sowed on purpose - and they differ in three numbers, so this is
## `Harvestable.KINDS` again with different columns. A kind's number is its *row*
## in crop.png, which is three frames wide, so a plant's frame is its kind times
## three plus how grown it is and there is nothing to keep in sync.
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

## How many frames of growth each crop is drawn in, and therefore how wide
## crop.png is.
const STAGES := 3

## Everything the four differ in: how long a stage takes and how many grains the
## ripe plant gives back for the one that went in.
##
## Fast and thin against slow and fat, which is the only decision a seed has to
## offer: barley is round in a day and a half, lentils take twice that and pay
## nearly double. `name` is what the workshop calls it.
const KINDS := {
	TRIGO: {"name": "Trigo", "grows": 6.0, "gives": 3},
	CEBADA: {"name": "Cebada", "grows": 4.5, "gives": 3},
	LENTEJA: {"name": "Lentejas", "grows": 9.0, "gives": 5},
	GUISANTE: {"name": "Guisantes", "grows": 7.5, "gives": 4},
}

## Which of the four this is. Set it before adding the node to the tree.
@export var kind := TRIGO

@onready var _sprite: Sprite2D = $Sprite2D

var _stage := 0
var _elapsed := 0.0


func _ready() -> void:
	_show()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < KINDS[kind]["grows"]:
		return
	_elapsed = 0.0
	_stage += 1
	_show()
	if ripe():
		set_process(false)
		ripened.emit()


## Whether there is anything to pull up. The field asks this before it charges
## for the effort, the same way a stripped bush is free to poke at.
func ripe() -> bool:
	return _stage >= STAGES - 1


## What pulling it up hands over, in grains of itself.
func harvest() -> int:
	return KINDS[kind]["gives"]


func _show() -> void:
	_sprite.frame = kind * STAGES + _stage
