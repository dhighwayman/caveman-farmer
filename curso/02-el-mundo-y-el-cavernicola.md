# 2. La rejilla, el mundo y el cavernícola

Al terminar esta lección tendrás un mundo de 280×280 casillas con llanura,
bosque, cantera, nieve, páramo, marisma, ciénaga, playa, lagos, riscos, un río y
el mar, y un cavernícola
que lo recorre andando en ocho direcciones con la cámara detrás. Es la lección más
larga del curso porque es la que pone los cimientos: casi todo lo que viene después
es añadir filas a tablas que se crean aquí.

Todo el arte que usa (`assets/tileset_*.png`, `assets/tile_forest*.png` y
`assets/player_walk.png`) ya está en el proyecto desde la lección 0.

## La rejilla

El juego piensa en casillas de 32×32 píxeles. La casilla `(0, 0)` está **centrada**
en el origen del mundo, no con su esquina en él: así la posición de una casilla es
simplemente su número por 32, y lo que hay que corregir es el camino de vuelta, de
píxeles a casilla, que desplaza media casilla antes de redondear hacia abajo.

Crea una carpeta `scripts/` y dentro un script nuevo (clic derecho en *FileSystem*
→ **Nuevo → Script**) llamado `grid.gd`. Sustituye su contenido por este:

<!-- código: scripts/grid.gd -->
**`scripts/grid.gd`**

```gdscript
class_name Grid
extends RefCounted

## Conversion helpers between grid cells and world positions.
## The world origin sits at the centre of cell (0, 0).

const TILE_SIZE := Vector2(32, 32)


static func cell_to_world(cell: Vector2i) -> Vector2:
	return Vector2(cell) * TILE_SIZE


static func world_to_cell(world: Vector2) -> Vector2i:
	# Tiles are centred on their cell, so shift by half before flooring.
	return Vector2i(
		floori(world.x / TILE_SIZE.x + 0.5),
		floori(world.y / TILE_SIZE.y + 0.5))


## A collision box over a rectangle of the world, ready to add to a body. Every
## wall in the game is one of these or `disc`: the river's runs, a building's
## walls, a room's furniture, a fire's ring of stones.
static func box(rect: Rect2) -> CollisionShape2D:
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var hold := CollisionShape2D.new()
	hold.shape = shape
	hold.position = rect.get_center()
	return hold


## A round one, for a trunk.
static func disc(at: Vector2, radius: float) -> CollisionShape2D:
	var shape := CircleShape2D.new()
	shape.radius = radius
	var hold := CollisionShape2D.new()
	hold.shape = shape
	hold.position = at
	return hold


static func in_bounds(cell: Vector2i, size: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size.x and cell.y < size.y
```
<!-- /código -->

`class_name Grid` hace que cualquier otro script pueda escribir
`Grid.cell_to_world(...)` sin cargar nada. Hereda de `RefCounted` y todo es
`static`: nadie crea nunca un `Grid`, sólo se le preguntan cosas.

`box` y `disc` fabrican formas de colisión. Aún no se usan; cada muro del juego
(el río, las paredes de una casa, un tronco) acabará siendo una de las dos.

## El mundo es una función

El mundo tiene 78 400 casillas. Si cada una fuera un nodo `Sprite2D`, el juego no
llegaría ni a dibujar el primer fotograma. Así que el mundo no se **construye**:
se le **pregunta**. `World.zone_at(casilla)` calcula de qué zona es una casilla a
partir de una docena de números (dónde está la costa, por dónde va el río, dónde
empieza la nieve) sin haber generado nada antes y sin guardar nada después.
Caminar diez minutos hacia el este no gasta más memoria que estarse quieto.

Crea `scripts/world.gd`:

<!-- código: scripts/world.gd -->
**`scripts/world.gd`**

```gdscript
class_name World
extends RefCounted

## The map: sixteen zones over 280 by 280 cells, and not one cell of it a node.
##
## The old field was 40x40 and was built in `_ready()`: a `Sprite2D` per tile and
## a node per prop. Fifty times the area is 78400 tiles and some eleven thousand
## props, which is not a bigger loop - it is a different design. So the world
## stopped being *built* and became something you can *ask*:
##
## - `ZONES` is the table. What a zone is called, what it is made of, whether you
##   can stand on it, sow it or fish it, and what grows there. Adding a zone is a
##   row, exactly like a prop, a tool or a moment of the day.
## - The geography is a **function**. `zone_at` works the answer out from a
##   handful of numbers - where the coast is, where the river runs, where the snow
##   starts - so nothing is generated up front, nothing is stored and nothing has
##   to be saved. Walking east for ten minutes costs no more memory than standing
##   still.
##
## Everything else follows from that. The ground is drawn from what the camera can
## see (`ground.gd`), the props and the walls exist only around you (`main.gd`),
## and both of them are free to forget, because asking again gives the same answer
## for ever. The one thing that is remembered is what *you* changed, which is a
## dictionary of the handful of cells you have actually touched.

## The grounds you walk on, one tileset each, from PixelLab (`pixellab.py
## tileset`). Each holds two faces of the same place - sparse grass and thick, leaf
## litter and moss, wet sand and dry - and every way one can sit against the other,
## which is what lets a zone be patchy rather than one tile repeated: see `BLOB`.
const PLAIN := preload("res://assets/tileset_plain.png")
const FOREST := preload("res://assets/tileset_forest.png")
const QUARRY := preload("res://assets/tileset_quarry.png")
const SNOWS := preload("res://assets/tileset_snow.png")
const BADLAND := preload("res://assets/tileset_badland.png")
const MARSHES := preload("res://assets/tileset_marsh.png")
const BOGS := preload("res://assets/tileset_bog.png")
const BEACH_SAND := preload("res://assets/tileset_beach.png")

## Water against sand, the one tileset that is not a zone's two faces but two
## zones' worth of edge. The water is its poor face, so a zone of water is simply
## a zone whose `lush` is nothing; the sand is the bank, see `_bank`.
const SHORE := preload("res://assets/tileset_shore.png")
## The crags: scree for the poor face and piled boulders for the rich one.
const CRAG := preload("res://assets/tileset_crag.png")

## The deep forest is still one tile: nobody walks on it, so nobody looks at it
## long enough to see it repeat. Its fringe is the last of the old transition
## strips, eight edges by three wanderings, built by `import_art.py edges`.
const CANOPY := preload("res://assets/tile_forest.png")
const FOREST_EDGE := preload("res://assets/tile_forest_edge.png")

## That strip holds four straight edges and four corners, each drawn this many
## ways so a long edge does not repeat every 32 pixels.
const EDGE_VARIANTS := 3

const LLANADA := 0
const BOSQUE := 1
const CANTERA := 2
const CUMBRES := 3
const PARAMO := 4
const MARISMA := 5
const CIENAGA := 6
const PLAYA := 7
const VADO := 8
const RIO := 9
const MAR := 10
const POZA := 11
const FRONDA := 12
const LAGO := 13
const RISCOS := 14

## Everything the zones differ in.
##
## `ground` is what it is made of: a tileset of two faces, or one plain tile for
## the places you never stand in. `lush` is how much of a tileset's ground wears
## its rich face - thick grass rather than bare earth, snow rather than stone, moss
## rather than leaf litter - and it is a column because it is most of what makes
## the snowfield a snowfield and the badland bare. It is not quite a percentage:
## 50 is half and half, but three waves added together bunch up in the middle, so
## the ends come fast - 42 is under a third rich, 58 is seven tenths, 62 four
## fifths. `walk` is whether your feet can be there -
## which is also what makes something scenery rather than a resource, because the
## active cell is the one under your feet, so a tree you cannot stand in is a tree
## you cannot fell.
##
## `step` is the noise his feet make on it. Four zones of water have one anyway
## and never use it, because a column with a hole in it is a column somebody has
## to remember is special.
const ZONES := {
	LLANADA: {
		"name": "la llanada", "ground": PLAIN, "lush": 58, "walk": true,
		"step": &"paso_hierba",
	},
	BOSQUE: {
		"name": "el bosque", "ground": FOREST, "lush": 50, "walk": true,
		"step": &"paso_hierba",
	},
	CANTERA: {
		"name": "la cantera", "ground": QUARRY, "lush": 45, "walk": true,
		"step": &"paso_piedra",
	},
	CUMBRES: {
		"name": "las cumbres", "ground": SNOWS, "lush": 62, "walk": true,
		"step": &"paso_piedra",
	},
	PARAMO: {
		"name": "el páramo", "ground": BADLAND, "lush": 42, "walk": true,
		"step": &"paso_piedra",
	},
	MARISMA: {
		"name": "la marisma", "ground": MARSHES, "lush": 52, "walk": true,
		"step": &"paso_hierba",
	},
	CIENAGA: {
		"name": "la ciénaga", "ground": BOGS, "lush": 50, "walk": true,
		"step": &"paso_hierba",
	},
	PLAYA: {
		"name": "la playa", "ground": BEACH_SAND, "lush": 60, "walk": true,
		"step": &"paso_arena",
	},
	VADO: {
		"name": "el vado", "ground": BEACH_SAND, "lush": 40, "walk": true,
		"step": &"paso_arena",
	},
	RIO: {
		"name": "el río", "ground": SHORE, "lush": 0, "walk": false,
		"step": &"paso_arena",
	},
	MAR: {
		"name": "el mar", "ground": SHORE, "lush": 0, "walk": false,
		"step": &"paso_arena",
	},
	POZA: {
		"name": "la poza", "ground": SHORE, "lush": 0, "walk": false,
		"step": &"paso_arena",
	},
	FRONDA: {
		"name": "la fronda", "ground": CANOPY, "lush": 0, "walk": false,
		"step": &"paso_hierba",
	},
	LAGO: {
		"name": "el lago", "ground": SHORE, "lush": 0, "walk": false,
		"step": &"paso_arena",
	},
	RISCOS: {
		"name": "los riscos", "ground": CRAG, "lush": 75, "walk": false,
		"step": &"paso_piedra",
	},
}

## The whole world, in cells. Fifty times the old field's 40x40, near enough:
## 78400 against 1600.
const SIZE := Vector2i(280, 280)

## How far beyond the world the scenery goes on. Only wide enough to fill the
## view once the camera stops at its limits, exactly as before - what is out
## there is deep forest to the north, west and south, and open sea to the east.
const BORDER := 8

## The geography, as the few numbers the map is actually made of.
##
## The coast runs down the east side and wanders by `COAST_SWING`; the beach is
## the last `BEACH` cells of land before it. The river runs west to east and
## empties into the sea, wandering by `RIVER_SWING` about `RIVER_Y` and widening
## from `RIVER_HALF` to `MOUTH_HALF` on the way down. The snowline caps the north,
## the dry páramo floors the south, and `BOSQUE_X` is where the woods give way to
## the quarry.
const COAST_X := 248
const COAST_SWING := 9
const BEACH := 4
const BEACH_SWING := 3
const RIVER_Y := 118
const RIVER_SWING := 13
const RIVER_HALF := 2
const MOUTH_HALF := 6
const SNOW_Y := 24
const SNOW_SWING := 6
const PARAMO_Y := 238
const PARAMO_SWING := 9
const BOSQUE_X := 140

## Where the river is shallow enough to walk. Each entry is a stretch of `x`, and
## there are two of them: one within sight of where you start, because a river
## that separates the plain from the forest has to be crossable before you own
## anything, and one far east for when you are coming back from the quarry.
##
## The rest of the river is a wall with two doors in it - until you learn to lay a
## bridge, which is `bridge.gd`.
const FORDS := [Vector2i(86, 92), Vector2i(188, 194)]

## The marsh: the delta the river leaves where it meets the sea, and how many of
## its cells are standing water rather than mud.
const MARISMA_X := 196
const MARISMA_DEPTH := 46
const POZA_CHANCE := 12

## The peat bog, which is simply somewhere rather than something the coast and the
## river imply - so unlike everything else here it is a shape rather than a rule.
##
## An ellipse with a wobbling edge and not a rectangle, and that is a lesson the
## map taught rather than the ground. On the ground the boundary dither hides a
## straight edge well enough that nobody notices; seen from above at one pixel per
## two cells, a perfect box is the one thing in the whole world that looks drawn
## by a machine.
const CIENAGA_AT := Vector2i(34, 48)
const CIENAGA_SIZE := Vector2(26.0, 18.0)
const CIENAGA_WOBBLE := 0.22

## The places you cannot go, which are what make the map somewhere to find
## your way round rather than an open field: lakes, and crags of piled rock.
## Each is a blob like the bog - a centre in cells and a half-size - with the same
## wobbling edge, and none of them is across a path. A lake is water with a sand
## bank, like the river, and has fish; a crag is rock you walk round.
##
## The first lake is the village's pond, a short walk south-west of the hearth:
## the river is a long way to go to learn to fish, and the fisherwoman's hut
## stands at the end of the village nearest it.
const LAKES := [
	[Vector2i(73, 196), Vector2(5.0, 3.5)],
	[Vector2i(28, 200), Vector2(9.0, 6.0)], [Vector2i(30, 90), Vector2(7.0, 5.0)],
	[Vector2i(185, 258), Vector2(8.0, 5.0)],
]
const CRAGS := [
	[Vector2i(152, 200), Vector2(8.0, 6.0)], [Vector2i(225, 45), Vector2(10.0, 7.0)],
	[Vector2i(58, 252), Vector2(8.0, 6.0)],
]
const BLOB_WOBBLE := 0.22

## Where you wake up on the first morning: in the plain, a few steps south of the
## first ford, so the river and the way across it are both the first things you
## see.
const START := Vector2i(89, 178)

## Added to a cell before it is hashed. Every scatter in the game is a hash of the
## coordinates, and a negative times an odd multiplier does not spread the same
## way a positive one does - the old border came out with a quarter as many shoals
## on its north bank as on its south for exactly this reason. The world now has
## cells outside itself, so every hash shifts first.
const SHIFT := 1024

## The four orthogonal steps. `AROUND` is the eight, and the two are not
## interchangeable: a mask of which sides have a bank wants all eight, and a
## distance to a frontier wants only the four that are actually one cell away.
const SIDES := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

## Which frame of a transition strip faces which way, for all sixteen ways water
## can surround a cell. The strips hold four straight edges and four corners, so a
## spit of land with water on three sides borrows the corner that turns its back
## on the open side. Index is the mask - 1 top, 2 right, 4 bottom, 8 left, which
## is `AROUND`'s order; the frame is the group, and the wandering within it is
## picked per cell.
const EDGE_FRAME := [
	0, 0, 1, 5, 2, 0, 6, 5, 3, 4, 1, 4, 7, 7, 6, 4,
]

## The four neighbours, in mask order, so one loop builds the mask.
const AROUND := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

## Which tile of a tileset goes where, by which of its eight neighbours wear the
## same rich face.
##
## The mask is one bit per neighbour, clockwise from the north: N 1, NE 2, E 4,
## SE 8, S 16, SW 32, W 64, NW 128. A corner only counts when both of the sides
## beside it do, because a diagonal neighbour you do not share a side with changes
## nothing you can see - that is what brings 256 masks down to the 47 a "blob"
## tileset draws. The value is the tile's place in PixelLab's Godot layout, twelve
## to a row, and it was read off the art rather than off a template: each tile
## sampled at its centre, its four sides and its four corners.
##
## Two are missing. PixelLab's layout spends three places on solid rich ground and
## none on 119 and 221, the two with notches in opposite corners, and they are
## rare enough - a crossroads of four patches - that they are built out of
## quarters of other tiles instead. See `_tile_for`.
const BLOB := {
	0: 36, 1: 24, 4: 37, 5: 25, 7: 44, 16: 0, 17: 12, 20: 1, 21: 13, 23: 28,
	28: 8, 29: 16, 31: 20, 64: 39, 65: 27, 68: 38, 69: 26, 71: 41, 80: 3,
	81: 15, 84: 2, 85: 14, 87: 7, 92: 5, 93: 43, 95: 32, 112: 11, 113: 19,
	116: 6, 117: 40, 124: 10, 125: 9, 127: 17, 193: 47, 197: 42, 199: 45,
	209: 31, 213: 4, 215: 46, 223: 29, 241: 35, 245: 23, 247: 30, 253: 18,
}
## The three places that are all rich face, picked between per patch so a field
## of thick grass is not one tile; and the one that is all poor face.
const SOLID := [21, 33, 34]
const BARE := 22
const BLOB_TILE := 64
const BLOB_ROW := 12

## The eight neighbours in mask order, and which three of them a quarter of a tile
## depends on: the quarter's own corner and the two sides beside it.
const RING := [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]
const QUARTER_BITS := {
	Vector2i(0, 0): 1 | 64 | 128, Vector2i(1, 0): 1 | 2 | 4,
	Vector2i(0, 1): 16 | 32 | 64, Vector2i(1, 1): 4 | 8 | 16,
}

## How a tileset's two faces are laid out over the ground, in patches.
##
## A patch is two cells by two, because PixelLab draws its tiles at 64 pixels and a
## cell is 32: each cell is one quarter of its patch's tile, which is also why
## nothing here is ever scaled. Which face a patch wears is three waves of
## smoothed noise laid over each other, and they are three for different reasons.
## The widest is what makes one end of the plain lush and the other worn, so two
## stretches of the same zone do not look alike; the middle one is the size of a
## clearing; the finest roughens the edges so that a clearing is not a circle.
const LUMPS := [Vector3(14.0, 0.5, 3571.0), Vector3(5.0, 0.32, 1543.0),
	Vector3(2.0, 0.18, 7919.0)]


## Which zone a cell belongs to.
##
## The one function the whole map comes out of, and it reads top to bottom like a
## description of the place: the sea first, because it is the one thing that
## carries on past the edge of the world, then everything outside, then the river,
## which cuts the land in two before the land is asked what it is.
##
## Remembered once worked out, for the reason `_bare` is: everything streamed and
## everything drawn asks this first, three sweeps of two and a half thousand cells
## each time you cross a chunk, and every answer is half a dozen waves. A memo of a
## pure function, bounded by the cells you have been near.
static var _zones := {}


static func zone_at(cell: Vector2i) -> int:
	var known: int = _zones.get(cell, -1)
	if known >= 0:
		return known
	var zone := _zone_of(cell)
	_zones[cell] = zone
	return zone


static func _zone_of(cell: Vector2i) -> int:
	var coast := COAST_X + roundi(_wave(cell.y, 13, 46) * COAST_SWING)
	if cell.x >= coast:
		return MAR
	if not inside(cell):
		return FRONDA

	# The river, taken before the beach so that it runs through it and out.
	var centre := RIVER_Y + roundi(_wave(cell.x, 7, 38) * RIVER_SWING)
	var half := RIVER_HALF + roundi((MOUTH_HALF - RIVER_HALF)
		* float(cell.x) / float(coast))
	if absi(cell.y - centre) <= half:
		for ford in FORDS:
			if cell.x >= ford.x and cell.x < ford.y:
				return VADO
		return RIO

	if cell.x >= coast - BEACH - roundi(_wave(cell.y, 29, 21) * BEACH_SWING):
		return PLAYA

	for crag: Array in CRAGS:
		if _in_blob(cell, crag[0], crag[1]):
			return RISCOS
	for lake: Array in LAKES:
		if _in_blob(cell, lake[0], lake[1]):
			return LAGO

	if cell.y < centre:
		if cell.y < SNOW_Y + roundi(_wave(cell.x, 23, 30) * SNOW_SWING):
			return CUMBRES
		if _in_cienaga(cell):
			return CIENAGA
		return BOSQUE if cell.x < BOSQUE_X + roundi(_wave(cell.y, 31, 26) * 8) \
			else CANTERA

	if cell.x >= MARISMA_X and cell.y < centre + MARISMA_DEPTH:
		# A pond is a cell of the marsh that happens to be under water, which is
		# why it is decided here with the rest of the geography rather than being
		# a column in the table: the marsh has ponds the way the north has snow.
		# Rolled per pair of cells rather than per cell, so a pond is a pool of
		# two or four and not a single tile of water in the mud.
		return POZA if roll(cell / 2, 907) < POZA_CHANCE else MARISMA
	if cell.y >= PARAMO_Y + roundi(_wave(cell.x, 47, 34) * PARAMO_SWING):
		return PARAMO
	return LLANADA


## Whether a cell is inside the bog. Two waves rather than an angle, because an
## `atan2` per cell is a real cost on a map that asks nineteen thousand of them and
## the wobble does not care where it comes from.
static func _in_cienaga(cell: Vector2i) -> bool:
	var away := Vector2(cell - CIENAGA_AT) / CIENAGA_SIZE
	var edge := 1.0 + (_wave(cell.x, 59, 13) + _wave(cell.y, 83, 11)) \
		* CIENAGA_WOBBLE
	return away.length_squared() < edge * edge


## The same, for any of the lakes and crags. The box first, because almost
## every cell is nowhere near any of them.
static func _in_blob(cell: Vector2i, at: Vector2i, size: Vector2) -> bool:
	var away := Vector2(cell - at) / size
	if absf(away.x) > 1.5 or absf(away.y) > 1.5:
		return false
	var edge := 1.0 + (_wave(cell.x, 61, 9) + _wave(cell.y, 71, 7)) * BLOB_WOBBLE
	return away.length_squared() < edge * edge


## Whether a cell is part of the world proper, as opposed to the scenery around
## it. Nothing outside is ever reachable, so this is only asked by `zone_at`.
static func inside(cell: Vector2i) -> bool:
	return Grid.in_bounds(cell, SIZE)


## Whether your feet can be there.
static func walkable(cell: Vector2i) -> bool:
	return ZONES[zone_at(cell)]["walk"]


## What a cell is drawn with, as `[texture, region]`: the 32 pixels of which
## picture go there.
##
## The cell is its quarter of its patch's tile. Where two zones meet the cell is still all its own zone: the
## ragged line between them is drawn on top, by `ground.gd`, from `look_of` and
## `ground_as`.
static func ground_of(cell: Vector2i) -> Array:
	var zone := zone_at(cell)
	if zone == FRONDA:
		var mask := _water_around(cell)
		if mask != 0:
			var frame: int = EDGE_FRAME[mask] * EDGE_VARIANTS \
				+ roll(cell, 15485863) % EDGE_VARIANTS
			return [FOREST_EDGE, Rect2(Vector2(frame, 0) * Grid.TILE_SIZE, Grid.TILE_SIZE)]
	return ground_as(cell, zone_at(cell))


## What a cell would be drawn with if it were in `zone`: the zone's own ground,
## with none of the bank. This is what lets one zone's ground reach a few pixels
## into the cell next door and meet its own ground there without a seam - the
## patch and its noise are the cell's, so the borrowed piece is the piece that
## would have been there.
static func ground_as(cell: Vector2i, zone: int) -> Array:
	var ground: Texture2D = ZONES[zone]["ground"]
	if ground.get_size() == Grid.TILE_SIZE:
		return [ground, Rect2(Vector2.ZERO, Grid.TILE_SIZE)]
	var patch := Vector2i(floori(cell.x / 2.0), floori(cell.y / 2.0))
	var quarter := cell - patch * 2
	var slot := _tile_for(patch, quarter, zone)
	var at := Vector2(slot % BLOB_ROW, slot / BLOB_ROW) * BLOB_TILE \
		+ Vector2(quarter) * Grid.TILE_SIZE
	return [ground, Rect2(at, Grid.TILE_SIZE)]


## A zone's `lush`: how much of its ground wears the rich face.
static func _lush(_patch: Vector2i, zone: int) -> int:
	return ZONES[zone]["lush"]


## Which tile of the tileset a patch wears, for the quarter of it being drawn.
##
## How rich a patch has to be is the zone of the cell asking, not of the patch, so
## two cells of one patch on either side of a frontier may disagree about it. They
## are on either side of a frontier: the ground changes there anyway.
static func _tile_for(patch: Vector2i, quarter: Vector2i, zone: int) -> int:
	if not _rich(patch, zone):
		return BARE
	var mask := 0
	for i in RING.size():
		if _rich(patch + RING[i], zone):
			mask |= 1 << i
	mask = _blob(mask)
	if mask == 255:
		return SOLID[roll(patch, 2750159) % SOLID.size()]
	if not BLOB.has(mask):
		# One of the two missing tiles. This quarter only shows its own corner and
		# the two sides beside it, so any tile that agrees on those three draws it
		# the same: keep them and fill the rest in rich, which always exists.
		mask = _blob(mask | (255 & ~QUARTER_BITS[quarter]))
		if mask == 255:
			return SOLID[0]
	return BLOB[mask]


## Whether a patch wears the rich face, as `zone` would draw it. Each patch
## against its own `_lush`, the neighbours too, so two patches either side of a
## step in `_lush` agree about each other and the edge between them is drawn.
static func _rich(patch: Vector2i, zone: int) -> bool:
	return _bareness(patch) < _lush(patch, zone) / 100.0


## Each corner bit, and the two side bits it needs.
const CORNERS := {2: 1 | 4, 8: 4 | 16, 32: 16 | 64, 128: 64 | 1}


## A mask with every corner cleared that does not have both of its sides.
static func _blob(mask: int) -> int:
	for corner: int in CORNERS:
		if mask & CORNERS[corner] != CORNERS[corner]:
			mask &= ~corner
	return mask


## Every patch's bareness worked out so far. Each cell asks after nine patches,
## its own and the eight round it, and each of those is twelve rolls: asking
## afresh took a screen of ground from 22 ms to 41, paid every time you cross a
## cell. With this it is 24. It is a
## memo and not state: a pure function's answers, which could be thrown away at
## any moment and worked out again the same. It is bounded by the world, a
## hundred and fifty patches square.
static var _bare := {}


## How bare a patch's ground is, from 0 to 1: the three lumps added up. A patch
## wears the rich face when this is under the zone's `lush`.
static func _bareness(patch: Vector2i) -> float:
	if _bare.has(patch):
		return _bare[patch]
	var sum := 0.0
	for lump: Vector3 in LUMPS:
		sum += _smooth(patch, lump.x, int(lump.z)) * lump.y
	_bare[patch] = sum
	return sum


## Value noise: a roll at every `size` patches, eased between in both directions.
static func _smooth(patch: Vector2i, size: float, salt: int) -> float:
	var at := Vector2(patch) / size
	var low := Vector2i(floori(at.x), floori(at.y))
	var t := at - Vector2(low)
	t = t * t * (Vector2(3.0, 3.0) - 2.0 * t)
	var top := lerpf(roll(low, salt), roll(low + Vector2i(1, 0), salt), t.x)
	var bottom := lerpf(roll(low + Vector2i(0, 1), salt),
		roll(low + Vector2i(1, 1), salt), t.x)
	return lerpf(top, bottom, t.y) / 100.0


## Which of a cell's eight neighbours are river or sea, in `RING`'s order.
##
## The river and the sea only. The marsh's ponds are water you can fish too, but
## they are puddles in mud, and a bank is a strip of sand - laid round a one-cell
## pond in the middle of a marsh, that draws a little beach. A bank belongs to
## something with two sides.
static func _water_ring(cell: Vector2i) -> int:
	return _water_mask(cell, RING)


## Which sides of a deep-forest cell have water against them, for the canopy
## fringe.
static func _water_around(cell: Vector2i) -> int:
	return _water_mask(cell, AROUND)


## A bit per step, in the steps' order, for each that lands in deep water.
static func _water_mask(cell: Vector2i, steps: Array) -> int:
	var mask := 0
	for i in steps.size():
		if deep(zone_at(cell + steps[i])):
			mask |= 1 << i
	return mask


## Whether a zone is water with two sides to it - river, sea or lake - and so
## something with a sandy bank; the marsh's ponds are not.
static func deep(zone: int) -> bool:
	return zone == RIO or zone == MAR or zone == LAGO


## A cell's own number from 0 to 99, for whichever scatter `salt` stands for.
## Every "roughly this fraction of the world" in the game comes through here.
static func roll(cell: Vector2i, salt: int) -> int:
	return absi(((cell.x + SHIFT) * salt) ^ ((cell.y + SHIFT) * 196613)) % 100


## A smooth wander between -1 and 1 along one axis: a hashed value every `period`
## cells, eased between them. This is what keeps the river and the coast from
## being straight lines without storing a single point of either.
static func _wave(along: int, seed: int, period: int) -> float:
	var step := floori(float(along) / period)
	var at := float(along - step * period) / period
	at = at * at * (3.0 - 2.0 * at)
	return lerpf(_hash(step, seed), _hash(step + 1, seed), at) * 2.0 - 1.0


static func _hash(i: int, seed: int) -> float:
	return float(absi(((i + SHIFT) * 73856093) ^ (seed * 19349663)) % 1024) / 1024.0
```
<!-- /código -->

Es largo, así que vamos por partes. (La cabecera del fichero y algunos
comentarios ya hablan de cosas que llegan más tarde —puentes, accesorios,
muros—: es el fichero tal como quedará al final del curso. Donde dice *sixteen
zones*, de momento son quince: la decimosexta, el arroyo, llega en la lección 5.)

### La tabla de zonas

`ZONES` es la primera de las tablas que sostienen el juego. Cada zona es una fila:
cómo se llama, de qué está hecho su suelo (`ground`), cuánto de ese suelo es la
cara rica (`lush`), si se puede pisar (`walk`) y qué ruido hacen los pies sobre
ella (`step`, que no sonará hasta la lección de la música). Añadir una zona es
añadir una fila. Las constantes `LLANADA`, `BOSQUE`... son el número de cada fila.

La columna `walk` es más importante de lo que parece: lo que no se puede pisar es
decorado. El agua, la fronda (el bosque cerrado que rodea el mundo) y los riscos
están en `false`.

### La geografía

`_zone_of` lee de arriba abajo como una descripción del sitio:

1. Primero el mar, porque es lo único que sigue más allá del borde del mundo.
2. Fuera del mundo, fronda.
3. El río, antes que la playa, para que la atraviese y desemboque. Donde cae sobre
   uno de los dos `FORDS` no es río sino **vado**, que se puede cruzar.
4. La playa, los riscos y los lagos.
5. Al norte del río: nieve, la ciénaga o bosque/cantera según `BOSQUE_X`.
6. Al sur: la marisma con sus pozas, el páramo o la llanura.

Ninguna frontera es una línea recta porque cada una se desplaza con `_wave`: un
valor pseudoaleatorio cada `period` casillas, suavizado entre uno y otro. Es así
como el río serpentea sin que se guarde un solo punto de él. La ciénaga, los lagos
y los riscos son manchas: una elipse con el borde ondulado (`_in_blob`), porque una
forma perfecta es lo único que delata que el mapa lo ha hecho una máquina.

`roll` es el otro ladrillo: da a cada casilla su propio número del 0 al 99 para un
reparto dado (`salt`). Cada «más o menos esta fracción del mundo» del juego pasa
por ahí. `SHIFT` desplaza la casilla antes de mezclarla porque las coordenadas
negativas se reparten peor que las positivas.

`zone_at` guarda en `_zones` lo que ya ha calculado. No es estado: es la memoria
de una función pura, que se podría tirar en cualquier momento y volver a calcular
igual.

### Suelos de dos caras

Cada zona transitable tiene un *tileset* de PixelLab (`tileset_plain.png` y
compañía): una hoja de 12×4 baldosas de 64 píxeles con dos caras del mismo sitio
—hierba rala y espesa, hojarasca y musgo, piedra y nieve— y todas las formas en que
una puede quedar junto a la otra. Es lo que permite que una zona tenga calvas en
vez de ser una baldosa repetida.

Funciona así:

- Las casillas se agrupan en **parches** de 2×2. Como la baldosa mide 64 y la
  casilla 32, cada casilla dibuja su cuarto de la baldosa del parche, y nada se
  escala nunca.
- Cada parche tiene una «calvicie» entre 0 y 1 (`_bareness`), que es la suma de
  tres capas de ruido (`LUMPS`): una ancha que hace que un extremo de la llanura
  sea más verde que el otro, una del tamaño de un claro y una fina que rompe los
  bordes. Si la calvicie queda por debajo del `lush` de la zona, el parche lleva la
  cara rica.
- Para elegir la baldosa, `_tile_for` mira cuáles de los ocho vecinos del parche
  son ricos y forma una máscara de 8 bits. `BLOB` dice qué baldosa de la hoja
  corresponde a cada máscara (se leyó del dibujo, no de una plantilla). Una
  esquina sólo cuenta si también lo son los dos lados que la tocan (`_blob`), y eso
  deja las 256 máscaras posibles en 47.
- A PixelLab le faltan dos de esas 47 (la 119 y la 221). Son raras, así que en vez
  de dibujarlas se construye el cuarto que hace falta con el de otra baldosa que
  coincide en lo que ese cuarto enseña.

`ground_of(casilla)` junta todo eso y devuelve `[textura, región]`: qué 32×32
píxeles de qué dibujo van en esa casilla. Las zonas de una sola baldosa (la fronda)
se reconocen por el tamaño de la textura. La fronda junto al agua usa la tira
`tile_forest_edge.png`, lo último que queda de un sistema de transiciones viejo.

`_bareness` también se memoriza en `_bare`: sin eso, una pantalla de suelo costaba
41 ms en vez de 24.

## El suelo

Con `World.ground_of` ya sabemos qué va en cada casilla. El suelo no es una
`TileMap` ni un montón de sprites: es un nodo que dibuja en `_draw()` sólo las
casillas que ve la cámara, unas seiscientas.

Crea `scripts/ground.gd`:

<!-- código: scripts/ground.gd -->
**`scripts/ground.gd`**

```gdscript
extends Node2D

## The ground, drawn one screenful at a time.
##
## There used to be a `Sprite2D` for every cell, built in `_ready()`. At 40x40
## that is 3136 nodes and nobody notices; at 280x280 it is ninety-six thousand,
## and the game never gets as far as the first frame.
##
## So the ground is not nodes any more, it is a `_draw`. `World.ground_of` can
## answer what any cell looks like without being asked first, so there is nothing
## to build and nothing to keep: this walks the cells the camera can actually see
## - about six hundred of them - and draws those. Which is the same reasoning the
## highlight, the energy bar and the hut were already drawn under, applied to the
## one thing in the game there is far too much of.
##
## It redraws when the visible rectangle changes and not otherwise, so standing
## still costs nothing and walking costs one redraw every 32 pixels. A redraw used
## to ask `World` about every cell on screen again, which is 25 milliseconds of
## patches and noise - a dropped frame every time you crossed a cell, and with the
## camera easing after you, the whole screen jumped. So each cell's answer is kept
## the first time it is asked (`_tiles`), and a redraw is only drawing:
## walking a row along asks about the one new row. That is not storing the world -
## it is remembering what you have looked at, and the world is a function, so the
## answer kept is the answer it would give again.

## How many cells beyond the view to draw. One would do; two means a redraw can
## land a frame late without a bare stripe appearing at the edge of the screen.
const MARGIN := 2

var _shown := Rect2i()
## Cell -> `World.ground_of(cell)`, for every cell that has been on screen.
var _tiles := {}

## How many cells the caches may hold before the ones far from the view are
## dropped, and how far is far, in cells. A screen is about six hundred cells,
## and the caches are only worth having for the ones you might walk back over;
## without a bound they held every cell ever seen, polygons and all.
const KEEP := 6000
const KEEP_NEAR := 24


func _process(_delta: float) -> void:
	var wanted := _in_view()
	if wanted != _shown:
		_shown = wanted
		queue_redraw()
		if _tiles.size() > KEEP:
			_forget_far()


## Lets go of what the caches hold for cells well out of view. Asking again gives
## the same answer, which is what makes them caches.
func _forget_far() -> void:
	var near := _shown.grow(KEEP_NEAR)
	for cache: Dictionary in [_tiles]:
		for cell: Vector2i in cache.keys():
			if not near.has_point(cell):
				cache.erase(cell)


## Which cells the camera can see, in cells. The canvas transform is what the
## camera does to the world, so undoing it turns the screen back into a rectangle
## of world - and this node sits at the world origin, so that is the whole sum.
func _in_view() -> Rect2i:
	var seen: Rect2 = get_viewport().get_canvas_transform().affine_inverse() \
		* get_viewport_rect()
	var from := Grid.world_to_cell(seen.position) - Vector2i.ONE * MARGIN
	var to := Grid.world_to_cell(seen.end) + Vector2i.ONE * MARGIN
	return Rect2i(from, to - from)


func _draw() -> void:
	var half := Grid.TILE_SIZE * 0.5
	for y in range(_shown.position.y, _shown.end.y):
		for x in range(_shown.position.x, _shown.end.x):
			var cell := Vector2i(x, y)
			var at := Grid.cell_to_world(cell) - half
			var ground: Array = _tiles.get(cell, [])
			if ground.is_empty():
				ground = World.ground_of(cell)
				_tiles[cell] = ground
			draw_texture_rect_region(ground[0],
				Rect2(at, Grid.TILE_SIZE), ground[1])
```
<!-- /código -->

`_in_view` deshace la transformación de la cámara para convertir la pantalla en un
rectángulo del mundo, y de ahí en casillas, con dos de margen (`MARGIN`) para que
un redibujado que llegue un fotograma tarde no deje una franja vacía en el borde.
`_process` sólo pide redibujar (`queue_redraw`) cuando ese rectángulo cambia, es
decir, una vez cada 32 píxeles andados.

Aun así, preguntar a `World` por seiscientas casillas cada vez costaba 25 ms y se
notaba como un tirón. Por eso `_tiles` guarda la respuesta de cada casilla que ya
ha salido en pantalla, y al andar sólo se calcula la fila nueva. Para que no crezca
sin fin, cuando pasa de `KEEP` entradas `_forget_far` olvida lo que queda lejos:
preguntar otra vez da la misma respuesta.

## El cavernícola

El jugador es un `CharacterBody2D`: un cuerpo que se mueve con `move_and_slide()`
y choca con lo que tenga colisión.

Crea primero `scripts/player.gd`:

<!-- código: scripts/player.gd -->
**`scripts/player.gd`**

```gdscript
class_name Player
extends CharacterBody2D

## Emitted when a foot lands. The player knows *when* a step happens and nothing
## at all about what it happens on, so the noise is chosen by `main.gd`, which
## knows which zone you are in.
signal stepped

## Pixels per second.
##
## Slower than it was, so the walk is something you watch rather than a blur.
## It moves together with `walk_fps`: what decides whether his feet skate is how
## far he travels per frame of the cycle, and lowering one without the other is a
## man moonwalking or a man running on the spot. That distance is a stride, so it
## shrinks with him: drawn at 48 instead of 64 he covers the same ground on
## shorter legs, and the cycle runs faster to keep his feet planted - about eight
## pixels a frame instead of nine. And then a quarter quicker again, both
## together, because crossing the plain had become a wait.
@export var speed := 105.0
## Walk cycle frames per second.
@export var walk_fps := 13.75
## Seconds per eighth of a turn. Turning round is four of them, so he comes about
## through the directions in between instead of snapping from one to its opposite.
@export var turn_step := 0.05

## The walk sheet's columns: him standing, then eight frames of stride.
##
## PixelLab's `walking-8-frames` template drew the far leg into the near one when
## he walked sideways, and lost whatever he carried on the far side - the axe
## going east or north was not there at all. The walks are now PixelLab's `v3`
## animation, told to keep both legs apart and the tool in his hand, which hands
## back the pose it started from as frame zero and the stride after it. So frame
## zero is the idle pose in every row (`STANDING`), and the cycle is the eight
## after it, looped without going back through the standing pose.
const WALK_FRAMES := 9
const STANDING := 0

## Which frames of the stride a foot lands on: two, half a cycle apart, because
## he has two feet.
const FOOTFALLS := [3, 7]

## How fast he breathes standing still, in radians a second.
##
## The walk sheet has no idle frame and the character used to freeze solid the
## instant you let go of the key, which is the stiffest thing on the screen - more
## than the cycle itself, because a still image reads as a bug and a plain cycle
## only reads as plain. One pixel up and down is enough to fix it and costs no art.
@export var breath := 2.1

## The eight ways he can face, clockwise from east - which is also the order of
## the walk sheet's rows, one heading per row.
##
## Eight rows and no mirroring. There used to be three, with the side row flipped
## for left, and the diagonals are why that stopped: a diagonal mirrored is the
## hide slung over the other shoulder, the same reason the front and back were
## never flipped. Every direction is drawn, so none has to be borrowed.
##
## Clockwise is load-bearing. Turning is adding or taking one, modulo eight, and
## the angle of the input divided by an eighth of a turn *is* the heading,
## because Godot's y points down the screen and so its angles already run
## clockwise from east.
const EAST := 0
const SOUTH_EAST := 1
const SOUTH := 2
const SOUTH_WEST := 3
const WEST := 4
const NORTH_WEST := 5
const NORTH := 6
const NORTH_EAST := 7
const HEADINGS := 8

## How many walks that sheet stacks: bare hands and the five tools.
const WALKS := 6

@onready var _walk: Sprite2D = $Walk

var _walk_time := 0.0
var _breath_time := 0.0
var _last_step := -1
## Where he is facing on screen, where the keys want him to face, and the last
## way he turned sideways. Three, because they answer three questions. `_want`
## jumps the moment the keys change and `_heading` follows it an eighth at a time.
## `_facing_left` is the last heading that had any left or right in it, which is
## what a diagonal counts as when it has to name a cell.
var _heading := SOUTH
var _want := SOUTH
var _turn_time := 0.0
var _facing_left := false


func _physics_process(delta: float) -> void:
	var input := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	).normalized()

	var pace := speed
	velocity = input * pace
	move_and_slide()

	if input != Vector2.ZERO:
		_want = heading_of(input)
	_turn(delta)

	if input == Vector2.ZERO:
		_walk_time = 0.0
		_last_step = -1
		_walk.frame = _walk_row() * _walk.hframes + STANDING
		_breath_time += delta
		# A whole pixel or none. At this scale half a pixel is not a smaller
		# movement, it is a blurred sprite, and the screen is scaled by any
		# fraction, so nothing downstream would round it back.
		_walk.position.y = roundf((sin(_breath_time * breath) - 1.0) * 0.5)
	else:
		_breath_time = 0.0
		_walk.position.y = 0.0
		# Wind the cycle down with the pace, or a tired caveman would trudge
		# along scrubbing his legs at full speed.
		_walk_time += delta * walk_fps * (pace / speed)
		var step := STANDING + 1 + int(_walk_time) % (WALK_FRAMES - 1)
		_walk.frame = _walk_row() * _walk.hframes + step
		# Only on the frame it *changes* to a footfall, or a slow tired walk would
		# fire the same step several frames running.
		if step != _last_step and step in FOOTFALLS:
			stepped.emit()
		_last_step = step


## Which row of the walk sheet: the heading. The sheet stacks a walk for every
## tool after this first one, bare-handed (`WALKS`).
func _walk_row() -> int:
	return _heading


## Which of the eight ways he faces, for a saved game.
func heading() -> int:
	return _heading


## How far round from straight ahead something can be and still count as in
## front of him, as a dot product: -0.2 is a little past side on. What the action
## key reaches (`main.gd`'s `_target`) and who it talks to (`Village.ahead`).
const AHEAD := -0.2


## Which of the eight headings a direction on screen is closest to. Everybody's
## sprite rows are in this order - him, the villagers, the animals - so it is the
## one sum all of them do.
static func heading_of(way: Vector2) -> int:
	return wrapi(roundi(way.angle() / (TAU / HEADINGS)), 0, HEADINGS)


## The direction he is facing, as a unit vector.
func facing() -> Vector2:
	return Vector2.from_angle(_heading * TAU / HEADINGS)


## Turns him at once to face a direction on screen, for the things he does at
## something rather than where the keys point: casting at a shoal. Both where he
## faces and where he wants to, or `_turn` would swing him straight back.
func face(toward: Vector2) -> void:
	if toward == Vector2.ZERO:
		return
	_heading = heading_of(toward)
	_want = _heading
	if toward.x != 0.0:
		_facing_left = toward.x < 0.0


## Brings the heading one eighth of a turn closer to where the keys point.
##
## The first eighth is immediate and each one after it waits `turn_step`, so a
## small correction costs nothing and only a real about-face is seen to happen.
## A half turn has two ways round and takes the one past the camera: from east to
## west he turns to face you on the way, rather than showing you his back.
func _turn(delta: float) -> void:
	if _heading == _want:
		_turn_time = 0.0
		return
	_turn_time -= delta
	if _turn_time > 0.0:
		return
	_turn_time = turn_step
	var ahead := posmod(_want - _heading, HEADINGS)
	var way := 1 if ahead * 2 < HEADINGS else -1
	if ahead * 2 == HEADINGS:
		way = 1 if posmod(SOUTH - _heading, HEADINGS) * 2 < HEADINGS else -1
	_heading = posmod(_heading + way, HEADINGS)
	if _heading in [SOUTH_WEST, WEST, NORTH_WEST]:
		_facing_left = true
	elif _heading in [SOUTH_EAST, EAST, NORTH_EAST]:
		_facing_left = false
```
<!-- /código -->

Lo importante:

- **Ocho direcciones, sin espejo.** `player_walk.png` tiene una fila por dirección,
  en sentido horario desde el este (`EAST`, `SOUTH_EAST`... `NORTH_EAST`). Como en
  Godot la `y` crece hacia abajo, los ángulos ya van en sentido horario, y el ángulo
  de la entrada dividido entre un octavo de vuelta **es** la fila: eso es todo
  `heading_of`. No se refleja ninguna fila porque una diagonal reflejada pone la
  piel sobre el otro hombro.
- **Columnas de la hoja.** Nueve por fila (`WALK_FRAMES`): la 0 es él de pie
  (`STANDING`) y las ocho siguientes el paso, en bucle. Debajo de las ocho filas de
  manos vacías vienen las mismas andando con cada herramienta; `_walk_row` de
  momento sólo usa las primeras.
- **Girar se ve.** Las teclas cambian `_want` al instante, pero `_heading` lo
  sigue de octavo en octavo cada `turn_step` segundos (`_turn`). Media vuelta pasa
  por delante de la cámara: de este a oeste te mira al girar, no te da la espalda.
- **Respira.** Parado, el sprite sube y baja un píxel. Un píxel entero o ninguno:
  medio píxel a esta escala no es un movimiento más pequeño, es un sprite borroso.
- **La velocidad y el paso van juntos.** `speed` y `walk_fps` se ajustaron a la
  vez para que los pies no patinen sobre el suelo. Si cambias uno, cambia el otro.
- `stepped` se emite cuando un pie toca el suelo (`FOOTFALLS`). Todavía nadie lo
  escucha.

Ahora la escena. **Escena → Nueva escena**, y:

1. Nodo raíz: **+ Otro nodo** → `CharacterBody2D`, renómbralo `Player`. En el
   inspector: **Ordering → Y Sort Enabled** activado y **Motion Mode** en
   `Floating` (es un juego visto desde arriba: no hay suelo ni gravedad).
   Arrastra `scripts/player.gd` sobre él para asignarle el script.
2. Hijo `Sprite2D` llamado `Walk`. **Texture**: `assets/player_walk.png`.
   **Animation → Hframes** `9`, **Vframes** `56`, **Frame** `18` (de pie, mirando
   al sur). **Offset** `(0, -26)`: sube el dibujo para que el origen del nodo quede
   en los pies, que es lo que luego decide quién tapa a quién.
3. Hijo `CollisionShape2D` con un `CircleShape2D` de radio `4`. Sólo los pies
   chocan.
4. Hijo `Camera2D`, con **Position Smoothing → Enabled** y **Speed** `8`. Al ser
   hija del jugador, le sigue; el suavizado hace que le alcance en vez de ir
   pegada.

Guárdala como `scenes/player.tscn`. Debe quedar así:

<!-- código: scenes/player.tscn -->
**`scenes/player.tscn`**

```ini
[gd_scene load_steps=4 format=3]

[ext_resource type="Script" path="res://scripts/player.gd" id="1_player"]
[ext_resource type="Texture2D" path="res://assets/player_walk.png" id="2_player_tex"]

[sub_resource type="CircleShape2D" id="CircleShape2D_1"]
radius = 4.0

[node name="Player" type="CharacterBody2D"]
y_sort_enabled = true
motion_mode = 1
script = ExtResource("1_player")

[node name="Walk" type="Sprite2D" parent="."]
texture = ExtResource("2_player_tex")
hframes = 9
vframes = 56
frame = 18
offset = Vector2(0, -26)

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("CircleShape2D_1")

[node name="Camera2D" type="Camera2D" parent="."]
zoom = Vector2(1, 1)
position_smoothing_enabled = true
position_smoothing_speed = 8.0
```
<!-- /código -->

## La escena principal

Por último, `scripts/main.gd`. A la larga será el script que manda en todo el
estado del juego (la cabecera ya lo describe así); hoy sólo coloca al cavernícola
en `World.START`, le hace mirar al este y pone límites a la cámara para que nunca
enseñe el vacío de más allá del decorado que rodea el mundo (`World.BORDER`).

<!-- código: scripts/main.gd -->
**`scripts/main.gd`**

```gdscript
extends Node2D

## Owns the world's state: what you carry, what you have made, what you have left
## in you, and everything you have changed about the map.
##
## What it no longer does is *build* the map. The field used to be 40x40 and was
## laid out cell by cell in `_ready()`; the world is now 280x280, which is fifty
## times the ground and about ninety-six thousand nodes if you keep doing that.
## So `World` answers what any cell is without being asked first, `ground.gd`
## draws the few hundred you can see, and this file keeps only two things around
## you: the props you could walk up to and the walls that stop you walking into
## water. Everything outside that square is forgotten, because asking again gives
## the same answer.
##
## The rules are unchanged, and still all here: this is the only place that spends
## energy, spends materials or mutates what you carry. Everything else reports
## upwards by signal. Two helpers it owns do sums and bookkeeping for it and
## nothing else: `Bag` (what you carry, store, have made and sow) and `Village`
## (where people are and how far each teacher's lesson has got). Neither decides
## anything that costs you.

@onready var _ground: Node2D = $Ground
@onready var _entities: Node2D = $Entities
@onready var _player: Player = $Entities/Player

func _ready() -> void:
	_player.position = Grid.cell_to_world(World.START)
	_limit_camera()
	_wake()


## The first morning: he is beside the hearth, looking at it.
func _wake() -> void:
	_player.face(Vector2.RIGHT)


func _limit_camera() -> void:
	# Stop the camera at the scenery's outer edge so the void beyond is never
	# visible, which is what lets the border stay narrow.
	var camera: Camera2D = _player.get_node("Camera2D")
	var margin := World.BORDER * Grid.TILE_SIZE
	var half := Grid.TILE_SIZE * 0.5
	var field := Rect2(Grid.cell_to_world(Vector2i.ZERO) - half,
		Vector2(World.SIZE) * Grid.TILE_SIZE)
	camera.limit_left = int(field.position.x - margin.x)
	camera.limit_top = int(field.position.y - margin.y)
	camera.limit_right = int(field.end.x + margin.x)
	camera.limit_bottom = int(field.end.y + margin.y)
```
<!-- /código -->

Crea la escena principal (**Escena → Nueva escena**):

1. Nodo raíz: `Node2D`, renómbralo `Main` y asígnale `scripts/main.gd`.
2. Hijo de `Main`: un `Node2D` llamado `Ground`, con `scripts/ground.gd`.
3. Otro hijo de `Main`, **después** de `Ground`: un `Node2D` llamado `Entities`,
   con **Y Sort Enabled** activado. Aquí irá todo lo que está de pie en el mundo,
   ordenado por su `y` para que lo que está más abajo en pantalla tape a lo de
   arriba.
4. Arrastra `scenes/player.tscn` desde *FileSystem* sobre `Entities` para
   instanciarlo dentro.

El orden importa: los hijos se dibujan en orden, así que `Ground` va primero y
queda debajo de todo. Guárdala como `scenes/main.tscn`:

<!-- código: scenes/main.tscn -->
**`scenes/main.tscn`**

```ini
[gd_scene format=3 uid="uid://cunr3b5g8jare"]

[ext_resource type="Script" uid="uid://hexjxobnbboy" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="3_player"]
[ext_resource type="Script" path="res://scripts/ground.gd" id="9_ground"]

[node name="Main" type="Node2D" unique_id=2028791780]
script = ExtResource("1_main")

[node name="Ground" type="Node2D" parent="." unique_id=530614623]
script = ExtResource("9_ground")

[node name="Entities" type="Node2D" parent="." unique_id=1318997843]
y_sort_enabled = true

[node name="Player" parent="Entities" unique_id=1660768600 instance=ExtResource("3_player")]
```
<!-- /código -->

> Si pegas los `.tscn` en vez de hacerlos a mano, los `uid` no coincidirán con
> los de tus ficheros. Godot avisa y usa la ruta (`path`), que sí coincide.

Por último, dile a Godot con qué escena arranca el juego: **Proyecto →
Configuración del proyecto → Application → Run → Main Scene**, y elige
`scenes/main.tscn`. (Si no lo haces, la primera vez que pulses F5 te lo
preguntará.)

## Pruébalo

Pulsa **F5**. Apareces en la llanura, mirando al este. El río queda unas sesenta
casillas al norte, y el primer vado está justo en línea recta hacia arriba. Muévete con `WASD` o las flechas: el cavernícola anda en ocho
direcciones, gira pasando por las intermedias y, al soltar, se queda quieto
respirando. La cámara le sigue con suavidad.

Todavía no hay nada que lo detenga: puedes caminar sobre el río y el mar. Y donde
se tocan dos zonas el cambio es una línea recta de casilla a casilla. Las dos cosas
se arreglan en las lecciones siguientes.
