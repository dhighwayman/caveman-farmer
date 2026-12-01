class_name Interior
extends Node2D

## The inside of a building, which is somewhere else.
##
## The house is drawn the way the rest of the world is, from above at an angle,
## and its roof faded while you were under it so you could see yourself indoors.
## That showed a room the size of the house's floor, which is five cells by
## three - enough to stand in, not enough to live in. So the door goes to a room
## of its own, seven cells by six: about three times the floor, which is a lie
## every game tells about houses and the one that makes the inside worth going to.
##
## It is not on the map. Each room stands at `AT` plus its own `SPACING` along,
## far outside the world, and going in is moving him there behind a blink;
## nothing about the world has to know, and `main.gd` stops asking the world
## about where he is while he is in one.
##
## Every building has one now, and they are rows of `ROOMS`, keyed by
## `House.KINDS`: your hut, Urko's carpentry and Tarsa's stoneyard. Each is one
## PixelLab `create_room`, used as it came: walls, floor and furniture painted
## together. Which is why the furniture needs `blocks` - a room picture has no
## idea what can be walked through. The two workshops have two things the hut
## does not: a `store`, the heap their material is kept in - the log stack, the
## stacked blocks - which is where you put down what you carry, and a `master`
## spot, where whoever works there is standing when you come in.

## Where the rooms stand: well outside the world and its border, so the camera
## can never show the world and a room together, nor two rooms.
const AT := Vector2(-4096.0, -4096.0)
const SPACING := Vector2(0.0, -4096.0)

## The walls round a seven-by-six floor with a doorway in the middle of the
## bottom one, which all three rooms are.
const WALLS := [
	Rect2(0, 0, 256, 48), Rect2(0, 0, 16, 256), Rect2(240, 0, 16, 256),
	Rect2(0, 240, 112, 16), Rect2(144, 240, 112, 16),
]

## Everything the rooms differ in, in the picture's pixels. `blocks` are the
## feet of the furniture - only their feet, so you can stand a little behind
## them; `store` the heap you put things in, or an empty rect; `master` where
## the one who works there stands (a whole cell, so they do not walk off to the
## middle of one). The doorway and where you appear are PixelLab's own (its
## door's `trigger` and `arrive`), and the same in every room.
##
## The hut: the pots, the baskets, the ring of stones and the woodpile; the
## straw bed is left out, it is for lying on. The carpentry: the workbench, the
## sawhorse, the chopping stump and the log stack, which is its store. The
## stoneyard: the stone table, the water trough, a block to sit on, a boulder
## waiting to be split, and the stacked cut blocks, its store.
const ROOMS := {
	House.HOME: {"picture": preload("res://assets/interior/hut.png"),
		"blocks": [Rect2(144, 56, 40, 18), Rect2(18, 120, 22, 38),
			Rect2(98, 118, 60, 34), Rect2(212, 122, 28, 30)],
		"store": Rect2(), "master": Vector2.ZERO},
	House.WORKSHOP: {"picture": preload("res://assets/interior/carpentry.png"),
		"blocks": [Rect2(90, 64, 76, 24), Rect2(16, 96, 40, 68),
			Rect2(188, 100, 46, 26), Rect2(26, 204, 46, 22)],
		"store": Rect2(16, 88, 40, 78), "master": Vector2(128, 96)},
	House.STONEYARD: {"picture": preload("res://assets/interior/stoneyard.png"),
		"blocks": [Rect2(178, 48, 62, 80), Rect2(112, 128, 64, 25),
			Rect2(16, 98, 28, 76), Rect2(66, 124, 28, 20), Rect2(212, 190, 26, 22)],
		"store": Rect2(178, 40, 62, 88), "master": Vector2(128, 160)},
}

const DOOR := Rect2(112, 242, 32, 14)
const ARRIVE := Vector2(128, 224)

## How close to the store his feet have to be for the action key to reach it.
const STORE_REACH := 24.0

## What lies round the room, where the world would be.
const OUTSIDE := Color(0.05, 0.04, 0.03)

## Which room this is: a `House` kind. Set before adding it to the tree.
var kind := House.HOME


## Every room, each at its own place, ready to be added.
static func build_all() -> Dictionary:
	var rooms := {}
	for kind: int in ROOMS:
		var room := Interior.new()
		room.kind = kind
		room.position = AT + SPACING * kind
		rooms[kind] = room
	return rooms


func _ready() -> void:
	var body := StaticBody2D.new()
	for block: Rect2 in WALLS + ROOMS[kind]["blocks"]:
		var shape := RectangleShape2D.new()
		shape.size = block.size
		var hold := CollisionShape2D.new()
		hold.shape = shape
		hold.position = block.get_center()
		body.add_child(hold)
	add_child(body)


## Where he appears, coming in.
func arrival() -> Vector2:
	return position + ARRIVE


## Whether his feet are in the doorway, on the way out.
func leaving(at: Vector2) -> bool:
	return DOOR.has_point(at - position)


## Where whoever works here stands, in the world.
func master_spot() -> Vector2:
	return position + ROOMS[kind]["master"]


## Whether he is close enough to the store to put something in it.
func at_store(at: Vector2) -> bool:
	var store: Rect2 = ROOMS[kind]["store"]
	return store.has_area() and store.grow(STORE_REACH).has_point(at - position)


## The room, for the camera to sit on.
func view() -> Rect2:
	return Rect2(position, ROOMS[kind]["picture"].get_size())


func _draw() -> void:
	# Dark all round, so there is no world to see past the walls whatever size the
	# screen is.
	var picture: Texture2D = ROOMS[kind]["picture"]
	var room := picture.get_size()
	draw_rect(Rect2(-room * 4.0, room * 9.0), OUTSIDE)
	draw_texture(picture, Vector2.ZERO)
