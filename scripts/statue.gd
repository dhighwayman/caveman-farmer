class_name Statue
extends Node2D

## Tarsa's mammoth: a skeleton put back together on a stone plinth in the
## middle of the village, out of bones you find scattered over the world.
##
## Like Dako's bear, it happens once, so it is not a row in a table but one
## dictionary in `main.gd`, `_statue`: how many bones are on the plinth
## (`given`), how many you carry (`carried`), and where the rest still lie
## (`bones`). Tarsa, settled in her stoneyard, proposes it; the plinth goes up
## in the square there and then and the `BONES` are scattered, far apart and far
## from the village, each one a picture on the ground (`make`). Picked up, they
## are carried - not in the bag, they are not a material - and the action key
## beside the plinth puts them on it.
##
## This node is the statue: one PixelLab object drawn four times on one canvas
## (`statue.png`, `pixellab.py objects ... "mammoth_plinth&mammoth_legs&..."`) -
## the bare plinth, the legs, the body without its head, and whole. Which one is
## `picture()`, from the bones on it: the four legs first, then the spine and
## ribs, then the skull and its tusks.

## How many bones, and how many make each picture after the plinth.
const BONES := 10
const STEPS := [0, 4, 8, 10]
## Where it stands: the west of the square, between the stoneyard and the
## fishing hut, north of the main street.
const CELL := Vector2i(82, 177)
## How far from the village a bone lies, and from every other bone, in cells.
const FAR := 30.0
const APART := 22.0
## How near the plinth the key hands bones over, and its balloon asks, in pixels.
const REACH := 72.0
const ASKS := 140.0
## A mission's id: past every errand's and the bear's.
const MISSION := 210

const SHEET := preload("res://assets/statue.png")
const FRAME := Vector2(134.0, 104.0)
const OFFSET := Vector2(0.0, -51.0)
## Where in its cell it stands, as a prop does, and what of it stops you: the
## plinth's foot, three cells wide.
const STANDS := Vector2(0.0, 12.0)
const FOOT := Rect2(-50.0, -16.0, 100.0, 18.0)
## The bones on the ground (`bones.png`, two looks) and the one in a balloon.
const BONE_SHEET := preload("res://assets/bones.png")
const BONE_CELL := Vector2(40.0, 42.0)
const BONE_OFFSET := Vector2(0.0, -21.0)
const ICON := preload("res://assets/ui/icon_bone.png")
const ASK_ABOVE := 104.0

var given := 0:
	set(value):
		given = value
		if _sprite:
			_sprite.frame = picture()

var _sprite: Sprite2D
var _balloon: Speech
var _asked := -1


func _ready() -> void:
	position = Grid.cell_to_world(CELL) + STANDS
	_sprite = Sprite2D.new()
	_sprite.texture = SHEET
	_sprite.hframes = STEPS.size()
	_sprite.offset = OFFSET
	_sprite.frame = picture()
	add_child(_sprite)
	var body := StaticBody2D.new()
	body.add_child(Grid.box(FOOT))
	add_child(body)
	_balloon = Speech.new()
	_balloon.above = ASK_ABOVE
	add_child(_balloon)


## Which picture the bones on it make.
func picture() -> int:
	var at := 0
	for step in STEPS.size():
		if given >= STEPS[step]:
			at = step
	return at


func finished() -> bool:
	return given >= BONES


## Asks for the bones it still wants, while you are near enough to read it.
func ask(on: bool) -> void:
	var wanted := BONES - given if on and not finished() else 0
	if wanted == _asked:
		return
	_asked = wanted
	if wanted == 0:
		_balloon.release()
	else:
		_balloon.hold([wanted, ICON])


func say(lines: Array) -> void:
	_asked = -1
	_balloon.say(lines)


## The cells its plinth stands on, which nobody walks through and no flower
## grows in.
static func cells() -> Array:
	var out := []
	for x in range(-2, 3):
		for y in range(-1, 1):
			out.append(CELL + Vector2i(x, y))
	return out


static func blocks(cell: Vector2i) -> bool:
	return absi(cell.x - CELL.x) <= 1 and cell.y in [CELL.y - 1, CELL.y]


## Where the bones lie: `BONES` cells of open ground, far from the village and
## from each other. Empty if the world will not give that many.
static func scatter(rng: RandomNumberGenerator) -> Array:
	var out := []
	for i in Errand.TRIES:
		if out.size() == BONES:
			return out
		var cell := Vector2i(rng.randi_range(World.BORDER, World.SIZE.x - World.BORDER),
			rng.randi_range(World.BORDER, World.SIZE.y - World.BORDER))
		if Vector2(cell - World.START).length() < FAR or not World.walkable(cell):
			continue
		if World.prop_at(cell) != Harvestable.GONE or World.on_road(cell):
			continue
		if not World.SIDES.all(func(side: Vector2i) -> bool: return World.walkable(cell + side)):
			continue
		if out.any(func(other: Vector2i) -> bool: return Vector2(cell - other).length() < APART):
			continue
		out.append(cell)
	return out if out.size() == BONES else []


## A bone lying on the ground, one of the two looks, picked by its cell.
static func make(cell: Vector2i) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = BONE_SHEET
	sprite.region_enabled = true
	sprite.region_rect = Rect2(Vector2(0.0, absi(cell.x + cell.y) % 2 * BONE_CELL.y), BONE_CELL)
	sprite.offset = BONE_OFFSET
	sprite.position = Grid.cell_to_world(cell) + World.prop_offset(cell)
	return sprite
