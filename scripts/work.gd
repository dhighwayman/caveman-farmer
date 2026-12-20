class_name Work
extends Node2D

## Something Ruma taught you to make and you set down yourself: a fence, a sign,
## a bench. The fourteenth table, and the same bargain: a work is a row, its
## picture a row of `works.png` and its icon a row of `ui/works_icons.png`.
##
## They are made at Ruma's bench once his workshop is up, carried (`Bag.works`)
## and put down from the inventory - picked off its shelf, they are in your
## hands, and the action key sets one on the cell you face. With the axe in your
## hands it takes one down again, back into the bag.
##
## `costs` is what making one takes, `solid` whether it stops you, `verb` what
## the action key says beside one (nothing for a fence, which only stands
## there), and `row` its picture. A fence has two: across, and running up the
## screen (`across`), and stands on any of its cell's four sides (`flip` is the
## far one: north, or west), chosen by whoever sets it down - turned in the
## hands with `rotate` or the wheel, and shown where it would go by its shadow
## (`ghost`).

const FENCE := 0
const SIGN := 1
const BENCH := 2
## Dako's trap, for his bear: made only while the hunt is on, and set down only
## at the bear's den (`Bear.AT_DEN`).
const TRAP := 3

const KINDS := {
	FENCE: {"name": "Valla", "costs": {&"wood": 2}, "solid": true, "verb": "", "row": 0},
	SIGN: {"name": "Cartel", "costs": {&"wood": 2, &"stone": 1}, "solid": true,
		"verb": "Leer", "row": 2},
	BENCH: {"name": "Banco", "costs": {&"wood": 4, &"stone": 1}, "solid": true,
		"verb": "Descansar", "row": 3},
	TRAP: {"name": "Trampa", "costs": {&"wood": 4, &"stone": 2, &"herb": 4}, "solid": false,
		"verb": "", "row": 4},
}

## A bench's rest: what sitting on one gives back, and the time it takes - a
## moment of the day, so it is a rest and not a night.
const REST := 25

## A work's row on a bench, past every tool's number, so the two never collide
## in the bench's rows.
const ROW := 100

## The pictures, every cell the same size and standing on the same base
## (`pixellab.py objects` prints the offset), and the icons.
const SHEET := preload("res://assets/works.png")
const CELL := Vector2(44.0, 46.0)
const OFFSET := Vector2(0.0, -22.0)
const ICONS := preload("res://assets/ui/works_icons.png")
const ICON_CELL := Vector2(20.0, 20.0)
## Where in its cell it stands - its foot, low in the cell, the way a prop's is -
## and how much of the cell a solid one stops: a low box along that foot.
const STANDS := Vector2(0.0, 12.0)
const FOOT := Rect2(-14.0, -8.0, 28.0, 10.0)
## A fence running up the screen stands along its cell's east or west edge,
## its foot at the bottom of it and the box it stops along the whole edge.
const UP_STANDS := Vector2(12.0, 14.0)
const UP_FOOT := Rect2(-4.0, -30.0, 8.0, 32.0)

var kind := FENCE
var cell := Vector2i.ZERO
## A shadow of one, where the one in your hands would go: drawn, see-through,
## and stopping nobody.
var ghost := false
## For a fence: whether it runs across the screen (the default) or up it.
var across := true:
	set(value):
		across = value
		if _sprite:
			_sprite.region_rect = _region()

## For a fence: whether it stands on the far side of its cell - the north edge
## if it runs across, the west one if it runs up - rather than the near one.
var flip := false

## For a trap: whether the bear is in it, drawn standing in the ring of stakes
## and tugging at the noose.
var caught := false:
	set(value):
		caught = value
		if _bear:
			_bear.visible = caught
			set_process(caught)

var _sprite: Sprite2D
var _bear: Sprite2D
var _time := 0.0


func _ready() -> void:
	set_process(false)
	_sprite = Sprite2D.new()
	_sprite.texture = SHEET
	_sprite.region_enabled = true
	_sprite.region_rect = _region()
	_sprite.offset = OFFSET
	add_child(_sprite)
	if kind == TRAP:
		_bear = Sprite2D.new()
		_bear.texture = Critter.KINDS[Critter.BEAR]["sheet"]
		_bear.hframes = Critter.FRAMES
		_bear.vframes = Player.HEADINGS * 2
		_bear.frame_coords = Vector2i(0, Player.SOUTH)
		Critter.pin(_bear, Critter.BEAR)
		add_child(_bear)
		caught = caught
	if KINDS[kind]["solid"] and not ghost:
		var body := StaticBody2D.new()
		body.add_child(Grid.box(UP_FOOT if _up() else FOOT))
		add_child(body)


func _process(delta: float) -> void:
	# A tug at the rope every so often, turned a different way each time.
	_time += delta
	var beat := fmod(_time, 1.6)
	_bear.position.x = roundf(sin(beat * 40.0) * 2.0) if beat < 0.3 else 0.0
	if beat < delta:
		_bear.frame_coords = Vector2i(0, [Player.SOUTH, Player.SOUTH_WEST,
			Player.SOUTH_EAST][randi() % 3])
		Critter.pin(_bear, Critter.BEAR)


## A shadow marks the cell it would take, under the work: tinted with the
## rest of it, green or red, so where it goes reads on any ground.
func _draw() -> void:
	if ghost:
		draw_rect(Rect2(-Grid.TILE_SIZE * 0.5 - stands(), Grid.TILE_SIZE),
			Color(1.0, 1.0, 1.0, 0.45))


## Where it stands from the middle of its cell: low in it, the way a prop does,
## or along the side of it a fence was turned to.
func stands() -> Vector2:
	if kind != FENCE:
		return STANDS
	if _up():
		return Vector2(-UP_STANDS.x if flip else UP_STANDS.x, UP_STANDS.y)
	return Vector2(0.0, -STANDS.y if flip else STANDS.y)


## A fence running up the screen; nothing else ever does.
func _up() -> bool:
	return kind == FENCE and not across


func _region() -> Rect2:
	var row: int = KINDS[kind]["row"] + (1 if _up() else 0)
	return Rect2(Vector2(0.0, row * CELL.y), CELL)


## A work's icon, cut from its row.
static func icon(of: int) -> AtlasTexture:
	var out := AtlasTexture.new()
	out.atlas = ICONS
	out.region = Rect2(Vector2(0.0, of * ICON_CELL.y), ICON_CELL)
	return out


## Every work's icon, in table order: the inventory's shelf.
static func icons() -> Array:
	return KINDS.keys().map(func(of: int) -> AtlasTexture: return icon(of))
