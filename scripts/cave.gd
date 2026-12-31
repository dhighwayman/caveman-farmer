class_name Cave
extends Node2D

## A cave: through a mouth in the crags (`MOUTHS`) and into a maze of rock,
## somewhere far off the map like the rooms are, with stone and obsidian to
## quarry in its dead ends.
##
## A cave is worked out, not drawn: a maze of `MAZE` cells dug by a seeded
## depth-first walk, with a few walls knocked through so there is more than
## one way round. Each of its cells is a `BLOCK` of rock or floor two cells
## of the grid a side, which is what makes the corridors two cells wide, and
## it is drawn with PixelLab's Wang tileset on a grid offset by half a block
## (the dual grid): each tile sits where four blocks meet, and its four
## corners are those four blocks, rock or floor. Nothing about it is saved,
## because the same seed digs the same cave; what you quarried in it is in
## `main.gd`'s `_worked` like anything else, under cells nothing else has.

## The cave tileset: PixelLab's own sheet of sixteen 64-px tiles, a corner
## each rock (`upper`) or floor (`lower`), in the order its metadata gives.
const TILES := preload("res://assets/tileset_cave.png")
## The tile for each set of rock corners: NW 1, NE 2, SW 4, SE 8.
const WANG := {0: 6, 1: 5, 2: 2, 3: 3, 4: 10, 5: 1, 6: 4, 7: 13,
	8: 7, 9: 14, 10: 11, 11: 0, 12: 9, 13: 8, 14: 15, 15: 12}
const TILE := 64
const ROW := 4

## The cave mouths, each a cell of open ground at the foot of a crag, rock
## right above it: one per massif of `World.CRAGS`. A cave's number is its
## place here.
const MOUTHS: Array[Vector2i] = [Vector2i(152, 208), Vector2i(225, 52), Vector2i(58, 259)]
## The mouth's picture (PixelLab), standing on its cell with its foot this far
## below the cell's middle, and how close to that foot walking in takes you.
const MOUTH := preload("res://assets/cave_mouth.png")
const MOUTH_BASE := 43.0
const MOUTH_FOOT := 10.0
const ENTER := 12.0
## The rock either side of the opening, as boxes this size, this far from the
## middle: the opening between is the way in.
const MOUTH_SIDE := Vector2(30.0, 22.0)
const MOUTH_GAP := 12.0

## Where the caves are: a column of their own beside the rooms' (`Interior.AT`),
## one every `SPACING`, so none of them is anywhere the world is.
const AT := Vector2(-12288.0, -4096.0)
const SPACING := Vector2(0.0, -4096.0)
## The maze, in maze cells (each a block, with a block of wall or passage
## between two), a block in grid cells, and how many walls in a hundred are
## knocked through.
const MAZE := Vector2i(15, 11)
const BLOCK := 2
const LOOPS := 12
## What is in a dead end, in a hundred: obsidian, else a boulder; and how
## often a boulder is in a passage too.
const OBSIDIAN := 45
const BOULDERS := 6
## How long a quarried rock takes to be there again: the cave is still
## rock, and what was in the end of a passage comes back to be found.
const REGROWS := Clock.DAY * 3.0
## How far the rock face under a wall comes down, in pixels, and how dark.
const FACE := 18.0
const FACE_TINT := Color(0.55, 0.50, 0.48)
const FOOT := Color(0.0, 0.0, 0.0, 0.45)
## How dark it is in a cave, over whatever the hour's tint is (`Clock`), and
## the light he can see by: a fire's, but wider, carried with him, and the
## daylight at the way out.
const DARK := Color(0.34, 0.33, 0.40)
const SEES := 250.0
const DAYLIGHT := 140.0

## The cave being drawn, if he is in one, for `Clock` to darken the world by.
static var shade := Color.WHITE

var index := 0
## Rock (1) or floor (0) per block, a row at a time.
var _rock := PackedByteArray()
var _size := Vector2i.ZERO
## Cell -> the `Harvestable` kind standing there as the cave was dug.
var _rocks := {}
var _exit := Vector2i.ZERO
var _walls: StaticBody2D
var _lamp: NightLight
var player: Node2D


## The cave of the mouth with this number, dug and drawn, its walls up.
static func dig(number: int) -> Cave:
	var cave := Cave.new()
	cave.index = number
	cave.position = AT + SPACING * number
	cave._carve()
	cave._wall_in()
	return cave


## Which cave a cell is in, or -1: every cave's cells are far from the
## world's and from each other's.
static func holding(cell: Vector2i) -> int:
	# Every cell of the world, and of the rooms, is east of the caves: the
	# question is asked of every cell a villager's path looks at.
	if cell.x >= int(AT.x) / Grid.TILE_SIZE.x + (MAZE.x * 2 + 1) * BLOCK:
		return -1
	var size := (MAZE * 2 + Vector2i.ONE) * BLOCK
	for number in MOUTHS.size():
		var first := Grid.world_to_cell(AT + SPACING * number)
		if Rect2i(first, size).has_point(cell):
			return number
	return -1


## The mouth with its foot on this cell, if any.
static func mouth_at(cell: Vector2i) -> int:
	return MOUTHS.find(cell)


## The mouth with this number as it stands in the world: its picture, and
## its rocks either side of the opening as solid as they look.
static func mouth(number: int) -> Node2D:
	var stand := Node2D.new()
	stand.position = mouth_spot(number)
	var picture := Sprite2D.new()
	picture.texture = MOUTH
	picture.offset = Vector2(0.0, -MOUTH_BASE)
	stand.add_child(picture)
	var rocks := StaticBody2D.new()
	for x: float in [-MOUTH_SIDE.x - MOUTH_GAP, MOUTH_GAP]:
		rocks.add_child(Grid.box(Rect2(Vector2(x, -MOUTH_SIDE.y), MOUTH_SIDE)))
	stand.add_child(rocks)
	return stand


## Whether a cell is too near a mouth for anything to grow on it.
static func by_mouth(cell: Vector2i) -> bool:
	for at in MOUTHS:
		var off := cell - at
		if absi(off.x) <= 2 and off.y >= -1 and off.y <= 1:
			return true
	return false


## Where its picture stands, and the point walking up to which takes you in.
static func mouth_spot(number: int) -> Vector2:
	return Grid.cell_to_world(MOUTHS[number]) + Vector2(0.0, MOUTH_FOOT)


## And where you come back out: a step below it, facing away.
static func outside(number: int) -> Vector2:
	return Grid.cell_to_world(MOUTHS[number] + Vector2i.DOWN)


func _carve() -> void:
	_size = MAZE * 2 + Vector2i.ONE
	_rock.resize(_size.x * _size.y)
	_rock.fill(1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * (index + 1)
	# A depth-first dig from the maze cell over the way in: the walk goes on
	# from wherever it last got to, so the passages are long and wind.
	var start := Vector2i(MAZE.x / 2, MAZE.y - 1)
	var seen := {start: true}
	var stack: Array[Vector2i] = [start]
	_open(_block(start))
	var steps: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
	while not stack.is_empty():
		var here: Vector2i = stack[stack.size() - 1]
		var ways: Array[Vector2i] = []
		for step in steps:
			var next := here + step
			if Rect2i(Vector2i.ZERO, MAZE).has_point(next) and not seen.has(next):
				ways.append(next)
		if ways.is_empty():
			stack.pop_back()
			continue
		var next: Vector2i = ways[rng.randi() % ways.size()]
		seen[next] = true
		_open(_block(here) + (next - here))
		_open(_block(next))
		stack.append(next)
	# A few walls between two passages knocked through, so that a dead end is
	# not the only way to find out you went wrong.
	for y in range(1, _size.y - 1):
		for x in range(1, _size.x - 1):
			var wall := Vector2i(x, y)
			if (x + y) % 2 == 1 and _is_rock(wall) and rng.randi() % 100 < LOOPS:
				var across := not _is_rock(wall + Vector2i.LEFT) and not _is_rock(wall + Vector2i.RIGHT)
				var down := not _is_rock(wall + Vector2i.UP) and not _is_rock(wall + Vector2i.DOWN)
				if across or down:
					_open(wall)
	# The way out, through the south wall under the first passage.
	_exit = _block(start) + Vector2i.DOWN
	_open(_exit)
	# Rock to quarry: in every dead end but the one you came in by, and now
	# and then in a passage, always in a corner of its block so the passage
	# stays open past it.
	for y in MAZE.y:
		for x in MAZE.x:
			var block := _block(Vector2i(x, y))
			var open := 0
			for step in steps:
				open += 0 if _is_rock(block + step) else 1
			var kind := Harvestable.GONE
			if Vector2i(x, y) == start:
				continue
			if open == 1:
				kind = Harvestable.OBSIDIAN if rng.randi() % 100 < OBSIDIAN else Harvestable.ORE
			elif rng.randi() % 100 < BOULDERS:
				kind = Harvestable.ORE
			if kind != Harvestable.GONE:
				var corner := Vector2i(rng.randi() % BLOCK, rng.randi() % BLOCK)
				_rocks[first_cell() + block * BLOCK + corner] = kind


func _block(maze: Vector2i) -> Vector2i:
	return maze * 2 + Vector2i.ONE


func _open(block: Vector2i) -> void:
	_rock[block.y * _size.x + block.x] = 0


func _is_rock(block: Vector2i) -> bool:
	if not Rect2i(Vector2i.ZERO, _size).has_point(block):
		return true
	return _rock[block.y * _size.x + block.x] == 1


## The grid cell of the cave's top-left corner.
func first_cell() -> Vector2i:
	return Grid.world_to_cell(position)


## Whether feet can be on a cell of it.
func walkable(cell: Vector2i) -> bool:
	return not _is_rock(_block_of(cell))


func _block_of(cell: Vector2i) -> Vector2i:
	var local := cell - first_cell()
	return Vector2i(floori(local.x / float(BLOCK)), floori(local.y / float(BLOCK)))


## What the cave put on a cell when it was dug.
func rock_at(cell: Vector2i) -> int:
	return _rocks.get(cell, Harvestable.GONE)


## Every cell with rock to quarry, for `main.gd` to stand them up.
func rocks() -> Array:
	return _rocks.keys()


## The whole cave in world pixels, for the camera to stop at.
func view() -> Rect2:
	var half := Grid.TILE_SIZE * 0.5
	return Rect2(position - half, Vector2(_size * BLOCK) * Grid.TILE_SIZE)


## Where you stand coming in: inside, just over the way out.
func arrival() -> Vector2:
	var cell := first_cell() + (_exit + Vector2i.UP) * BLOCK + Vector2i(0, 1)
	return Grid.cell_to_world(cell) + Vector2(Grid.TILE_SIZE.x * 0.5, 0.0)


## Whether he has walked down into the way out.
func leaving(at: Vector2) -> bool:
	return _block_of(Grid.world_to_cell(at)) == _exit


func _ready() -> void:
	# The daylight at the way out, so that it is found again from inside.
	var day := NightLight.lamp(DAYLIGHT, Color(0.95, 0.92, 0.80))
	day.position = to_local(Grid.cell_to_world(first_cell() + _exit * BLOCK + Vector2i.ONE)) \
		- Grid.TILE_SIZE * 0.5
	add_child(day)
	_lamp = NightLight.lamp(SEES, Color(1.0, 0.82, 0.62))
	add_child(_lamp)


## Dark while he is in it, and the light he sees by goes with him.
func enter(walker: Node2D) -> void:
	player = walker
	shade = DARK


func leave() -> void:
	player = null
	shade = Color.WHITE


func _process(_delta: float) -> void:
	if player:
		_lamp.position = to_local(player.position)


## The walls: a box per run of rock in each row of blocks, down to the foot
## of the rock face drawn under it, so you stop where the rock is seen to
## stand.
func _wall_in() -> void:
	_walls = StaticBody2D.new()
	add_child(_walls)
	var side := Vector2(Grid.TILE_SIZE) * BLOCK
	var corner := -Grid.TILE_SIZE * 0.5
	for y in _size.y:
		var run := -1
		for x in _size.x + 1:
			var rock := x < _size.x and _is_rock(Vector2i(x, y))
			if rock and run < 0:
				run = x
			elif not rock and run >= 0:
				var rect := Rect2(corner + Vector2(run, y) * side,
					Vector2((x - run) * side.x, side.y + FACE))
				_walls.add_child(Grid.box(rect))
				run = -1


func _draw() -> void:
	var side := Vector2(Grid.TILE_SIZE) * BLOCK
	# Block (0, 0) covers the first two cells each way, so its middle is a
	# half-cell in from the corner; a tile goes between four middles.
	var middle := Grid.TILE_SIZE * 0.5
	for y in _size.y + 1:
		for x in _size.x + 1:
			var mask := 0
			if _is_rock(Vector2i(x - 1, y - 1)):
				mask |= 1
			if _is_rock(Vector2i(x, y - 1)):
				mask |= 2
			if _is_rock(Vector2i(x - 1, y)):
				mask |= 4
			if _is_rock(Vector2i(x, y)):
				mask |= 8
			var slot: int = WANG[mask]
			var source := Rect2(Vector2(slot % ROW, slot / ROW) * TILE, Vector2(TILE, TILE))
			draw_texture_rect_region(TILES, Rect2(middle + Vector2(x - 1, y - 1) * side, side),
				source)
	# The rock's face, wherever a wall stands over a passage: a strip of the
	# rock itself, darkened, hanging from the edge, and a shadow at its foot.
	var rock := Rect2(Vector2(WANG[15] % ROW, WANG[15] / ROW) * TILE, Vector2(TILE, FACE))
	var corner := -Grid.TILE_SIZE * 0.5
	for y in _size.y - 1:
		for x in _size.x:
			if _is_rock(Vector2i(x, y)) and not _is_rock(Vector2i(x, y + 1)):
				var top := corner + Vector2(x, y + 1) * side
				draw_texture_rect_region(TILES, Rect2(top, Vector2(side.x, FACE)), rock, FACE_TINT)
				draw_rect(Rect2(top + Vector2(0.0, FACE), Vector2(side.x, 3.0)), FOOT)
