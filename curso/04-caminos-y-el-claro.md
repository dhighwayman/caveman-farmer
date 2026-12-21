# 4. Caminos, arroyos y el claro

Al terminar esta lección el mundo tendrá un sitio para el pueblo —un claro
alrededor de donde despiertas—, senderos de tierra pisada que salen de él hacia el
bosque, la cantera, la marisma y la playa, y tres arroyos que bajan al río y que se
pueden vadear. Todo son cambios en `scripts/world.gd` y uno pequeño en
`scripts/ground.gd`.

## El claro y el pueblo

El claro no es una zona: es la misma llanura de siempre, con la misma hierba, sin
nada encima. Por eso no es una fila de `ZONES` sino un radio en casillas alrededor
de `START` (`CLEARING`), con el borde mellado una o dos casillas (`in_clearing`
resta un `roll` de 0 a 2) para que el bosque que lo rodea no acabe en un círculo.
De momento no hay nada que quitar de él; cuando lleguen los árboles en la lección
6, será lo que los mantenga fuera.

Junto a él van las coordenadas del pueblo, escritas como filas para que se vea que
son filas: `HEARTH`, la hoguera junto a la que despiertas, una casilla al este de
`START`; `PLOT`, donde irá tu casa, siete casillas al norte; y `VILLAGE`, las seis
parcelas en dos filas de tres a ambos lados de la plaza. Ninguna se usa todavía,
pero los caminos se trazan desde ellas.

Y el pueblo es todo hierba. En la lección 2 la llanura se pelaba a parches de
tierra donde el ruido de `_bareness` pasaba de `lush`; una plaza donde vive gente
se cuida, no se gasta hasta la tierra. Así que `_bareness` multiplica lo pelado de
cada parche por lo lejos que está del claro: cero dentro, y subiendo poco a poco
durante `KEPT` casillas más allá. Con un corte seco en el borde del claro, la
tierra de fuera acabaría en una línea recta; así se va aclarando.

<!-- código: scripts/world.gd CLEARING HEARTH PLOT KEPT VILLAGE in_clearing _bareness -->
**`scripts/world.gd`** (cambios)

```gdscript
const START := Vector2i(89, 178)

## The clearing you wake up in: open plain round `START` with nothing standing on
## it, because it is where the village is going to go, a hut at a time. A radius
## in cells and not a zone, because it is the plain - same grass, same seed - with
## the trees and boulders taken off it; and its edge is ragged a cell or two
## either way, so the woods round it do not stop on a circle.
const CLEARING := 16.0

## The hearth in the middle of it, the one fire that was there before you were:
## you wake up beside it. One cell east of where you lie, so the first thing you
## see is you and it side by side.
const HEARTH := START + Vector2i(1, 0)

## Where the house goes: the middle of a five-cell square a few steps north of
## where you wake, in the clearing and in sight from the first moment - the
## middle of the village's north row (`VILLAGE`). It is
## marked out - a square of trodden earth, a stake at each corner - from the
## start, because the first thing he wants is a roof and the first thing the
## player needs is to know where it will stand.
const PLOT := START + Vector2i(0, -7)
## How many cells past the clearing the ground takes to go from all grass to as
## bare as the plain is anywhere else.
const KEPT := 8.0

## The village: two rows of three plots either side of the square the hearth is
## in, every building facing south as PixelLab drew them. The north row looks
## onto the square - the stoneyard, your house, the carpentry - and the south
## row onto the way to the pond - the fishing hut, the smokehouse, the granary.
## Each teacher's `site` in `Folk.KINDS` is one of these; written out here so
## the rows are seen as rows, and the paths and the pond are laid round them.
const VILLAGE := {
	&"cantería": Vector2i(81, 171), &"casa": PLOT, &"carpintería": Vector2i(97, 171),
	&"pesquero": Vector2i(81, 186), &"ahumadero": Vector2i(89, 186),
	&"granero": Vector2i(97, 186),
}


static func walkable(cell: Vector2i) -> bool:
	...


## Whether a cell is in the clearing round `START`.
static func in_clearing(cell: Vector2i) -> bool:
	return Vector2(cell - START).length() <= CLEARING - roll(cell, 92821) % 3


## How bare a patch's ground is, from 0 to 1: the three lumps added up. A patch
## wears the rich face when this is under the zone's `lush`.
static func _bareness(patch: Vector2i) -> float:
	if _bare.has(patch):
		return _bare[patch]
	var sum := 0.0
	for lump: Vector3 in LUMPS:
		sum += _smooth(patch, lump.x, int(lump.z)) * lump.y
	# The village is all grass: a square people live round is kept, not worn
	# through to earth. Eased in over `KEPT` cells past the clearing rather than
	# cut at it, so the bare ground outside thins away instead of stopping in a
	# straight line.
	var away := Vector2(patch * 2 + Vector2i.ONE - START).length() - CLEARING
	sum *= clampf(away / KEPT, 0.0, 1.0)
	_bare[patch] = sum
	return sum
```
<!-- /código -->

## Caminos

Un camino tampoco es una zona. Se dibuja encima de la zona que cruza y no le
cambia nada: andar por uno no cambia la música, el bosque sigue siendo el bosque.
Lo que cambia es el aspecto del suelo y, más adelante, que en él no crece nada.

`ROADS` es una lista de polilíneas, cada una una lista de casillas: al norte por el
vado del oeste hasta el bosque, al este por el vado del este hasta la cantera, al
sur por el páramo hasta la playa, un ramal hacia la marisma, y la calle mayor del
pueblo: desde donde salen los caminos, al oeste por la plaza entre la hoguera y la
fila sur, y abajo hasta el lago pequeño del suroeste. Una casilla está en
el camino si queda a menos de `ROAD_HALF` de alguno de sus tramos, medido desde un
punto empujado por ruido (`ROAD_WANDER`, a escala `ROAD_BEND`). Así el camino se
tuerce sin motivo aparente, como hacen los caminos. Eso es `_near_line`; antes de
la cuenta de verdad descarta los tramos cuya caja no está cerca, que son casi
todos.

`on_road` añade dos condiciones: la zona tiene que ser tierra seca (`ROAD_ON`: ni
los vados, donde es el agua la que dice por dónde cruzar, ni la playa, donde la
arena ya es camino), y no tener agua alrededor. Se memoriza en `_roads`, como las
zonas.

Para dibujarlo, `ground_of` usa la cara pelada de un tileset propio,
`tileset_road.png` (`ROAD`), tierra pálida con guijarros; antes era la cara pelada
de la llanura, y un camino por la llanura parecía una calva más. Y `look_of`
devuelve `ROADED`, otro valor que no es ninguna zona, para que el borde del camino
se dibuje como cualquier frontera.

<!-- código: scripts/world.gd ROADS ROAD_HALF ROAD_WANDER ROAD_BEND ROAD_ON _roads on_road _near_road _near_line ground_of ROADED ROAD look_of -->
**`scripts/world.gd`** (cambios)

```gdscript
const VILLAGE := {
	...

## The paths: trodden earth from the village out to everywhere worth going, so
## the world has a way through it and a reason to go one way rather than another.
## Each is a line of cells, and a cell is on a path if it is within `ROAD_HALF` of
## one - measured from a point shoved about by value noise (`ROAD_WANDER`, over
## `ROAD_BEND` cells), so a path bends round nothing in particular the way a path
## does. Where they meet the river they meet it at a ford.
##
## A path is not a zone. It is drawn over whatever zone it crosses and asks
## nothing of it: walking along one does not change the music, the woods are
## still the woods. What it does change is what grows on it
## - nothing, no tree, no flower, no crop - and what the ground looks like:
## `ROAD`, trodden earth of its own, with its edges reaching ragged into the grass
## the way every frontier does (`ROADED`).
const ROADS := [
	# North, out of the east end of the square, over the western ford and into
	# the wood.
	[Vector2i(102, 178), Vector2i(104, 168), Vector2i(95, 155), Vector2i(91, 140),
		Vector2i(89, 128), Vector2i(89, 108), Vector2i(86, 98), Vector2i(78, 90),
		Vector2i(70, 82), Vector2i(60, 72)],
	# East, along the plain, over the eastern ford and up to the quarry.
	[Vector2i(104, 168), Vector2i(110, 160), Vector2i(122, 151), Vector2i(150, 146),
		Vector2i(178, 139), Vector2i(190, 130), Vector2i(191, 108), Vector2i(182, 97),
		Vector2i(168, 91), Vector2i(172, 80), Vector2i(175, 75)],
	# South, across the moor to the beach.
	[Vector2i(102, 178), Vector2i(103, 194), Vector2i(115, 212), Vector2i(145, 227),
		Vector2i(180, 236), Vector2i(215, 239), Vector2i(238, 237)],
	# A branch off the east road into the marsh.
	[Vector2i(178, 139), Vector2i(196, 141), Vector2i(206, 149), Vector2i(212, 158)],
	# The main street: from where the paths leave, west along the square between
	# the hearth and the south row, and down to the pond.
	[Vector2i(102, 178), Vector2i(99, 181), Vector2i(76, 181), Vector2i(74, 190)],
]
const ROAD_HALF := 0.9
const ROAD_WANDER := 1.6
const ROAD_BEND := 9.0
## The zones a path is drawn on: the dry land. Not the fords - it is the water
## that says where to cross - nor the beach, where the sand is path enough.
const ROAD_ON := [LLANADA, BOSQUE, CANTERA, CUMBRES, PARAMO, MARISMA, CIENAGA]


const AROUND := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

## Whether a cell is path. Remembered, like the zones, because the streamed
## square asks it of every cell each time it moves.
static var _roads := {}


static func on_road(cell: Vector2i) -> bool:
	var known: int = _roads.get(cell, -1)
	if known >= 0:
		return known == 1
	var found := zone_at(cell) in ROAD_ON and _water_ring(cell) == 0 \
		and _near_road(cell)
	_roads[cell] = 1 if found else 0
	return found


static func _near_road(cell: Vector2i) -> bool:
	return _near_line(cell, ROADS, ROAD_HALF)
```

**`scripts/world.gd`** (cambios)

```gdscript
## Whether a cell is within `half` of any of `lines` (each a list of cells),
## measured from a point shoved about by smooth noise so the line bends.
static func _near_line(cell: Vector2i, lines: Array, half: float) -> bool:
	var at := Vector2(cell) + Vector2(
		_smooth(cell, ROAD_BEND, 5501) - 0.5, _smooth(cell, ROAD_BEND, 7703) - 0.5) \
		* ROAD_WANDER * 2.0
	var reach := half + ROAD_WANDER
	for road: Array in lines:
		for i in road.size() - 1:
			var a := Vector2(road[i])
			var b := Vector2(road[i + 1])
			# The box round the segment first: almost every segment is nowhere
			# near, and this is four comparisons.
			if at.x < minf(a.x, b.x) - reach or at.x > maxf(a.x, b.x) + reach \
					or at.y < minf(a.y, b.y) - reach or at.y > maxf(a.y, b.y) + reach:
				continue
			if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) <= half:
				return true
	return false


const BLOB := {
	...


## What a cell is drawn with, as `[texture, region]`: the 32 pixels of which
## picture go there.
##
## Two things happen here. A cell with water against it is drawn as a piece of
## sand bank cut to face the water, which is what gives the river its shore and
## the sea its beach for free. Everywhere else, the cell is its quarter of its
## patch's tile. Where two zones meet the cell is still all its own zone: the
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
	if ZONES[zone]["walk"]:
		var wet := _water_ring(cell)
		if wet != 0:
			return _bank(cell, wet)
	if on_road(cell):
		var quarter := Vector2i(posmod(cell.x, 2), posmod(cell.y, 2))
		return [ROAD, Rect2(Vector2(BARE % BLOB_ROW, BARE / BLOB_ROW) * BLOB_TILE
			+ Vector2(quarter) * Grid.TILE_SIZE, Grid.TILE_SIZE)]
	return ground_as(cell, ground_zone(cell))


const BANKED := -1
## And `ROADED` for a cell of path, which looks like none of them either and
## reaches into all of them.
const ROADED := -2
## What a path is drawn with: the bare face of a tileset of its own - packed
## pale earth and pebbles - because it used to be the plain's bare face, and a
## path through the plain was then only a patch of the plain with no grass on it.
const ROAD := preload("res://assets/tileset_road.png")


static func look_of(cell: Vector2i) -> int:
	var zone := zone_at(cell)
	if ZONES[zone]["walk"] and _water_ring(cell) != 0:
		return BANKED
	if on_road(cell):
		return ROADED
	return ground_zone(cell)
```
<!-- /código -->

## Arroyos

Con un río que cruza todo el mapa de oeste a este, el mapa parecía una línea
dibujada. Los arroyos bajan del páramo y de la nieve hasta el río, y lo convierten
en el fondo de un valle. Son líneas como los caminos (`STREAMS`, con el mismo
`_near_line`), más estrechas (`STREAM_HALF`).

`ARROYO` es una zona nueva con una diferencia importante respecto al río: `walk`
vale `true`. Un arroyo que hubiera que puentear cada pocos minutos sería una
valla. Se dibuja con el agua de `SHORE`, pero sin orilla de arena: `deep` no lo
cuenta como agua honda. En `_zone_of` se decide después de la playa y antes de los
riscos y los lagos, y nunca dentro del claro.

Un cambio más en `_zone_of`: las pozas de la marisma ya no salen encima de un
camino ni a su lado (`_by_road`). Como se sortean por parejas de casillas, una
poza en mitad del camino lo cortaba en cuadros y el camino acababa contra el
agua en línea recta. `_by_road` pregunta por la casilla de verdad (`here`), no
por el punto torcido con el que se decide la tierra, porque el camino se mide
en la casilla de verdad.

<!-- código: scripts/world.gd -->
**`scripts/world.gd`** (cambios)

```gdscript
const RISCOS := 14
const ARROYO := 15
```

**`scripts/world.gd`** (cambios)

```gdscript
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
		"name": "la llanada", "ground": PLAIN, "lush": 58, "edge": 22, "walk": true,
		"step": &"paso_hierba",
	},
	BOSQUE: {
		"name": "el bosque", "ground": FOREST, "lush": 50, "edge": 20, "walk": true,
		"step": &"paso_hierba",
	},
	CANTERA: {
		"name": "la cantera", "ground": QUARRY, "lush": 45, "edge": 72, "walk": true,
		"step": &"paso_piedra",
	},
	CUMBRES: {
		"name": "las cumbres", "ground": SNOWS, "lush": 62, "walk": true,
		"step": &"paso_piedra",
	},
	PARAMO: {
		"name": "el páramo", "ground": BADLAND, "lush": 42, "edge": 78, "walk": true,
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
	# A brook: shallow enough to wade, so a line of water across the plain is
	# not a wall.
	ARROYO: {
		"name": "el arroyo", "ground": SHORE, "lush": 0, "walk": true,
		"step": &"paso_arena",
	},
	RISCOS: {
		"name": "los riscos", "ground": CRAG, "lush": 75, "walk": false,
		"step": &"paso_piedra",
	},
}
```

**`scripts/world.gd`** (cambios)

```gdscript
## The brooks: the water coming down off the moor and the snow to the river,
## so the river is the bottom of a valley that drains into it rather than a
## line drawn across the map. Each is a line of cells from its spring to where it
## runs into the river, bent like the paths (`ROAD_WANDER`, `ROAD_BEND`) but
## narrower (`STREAM_HALF`), and you can wade them (`ARROYO`): a stream you had
## to bridge every few minutes would be a fence. Where one crosses a path, the
## path stops at the water on either side, which is what a ford looks like.
const STREAMS := [
	# Off the moor, west of the village, down to the river.
	[Vector2i(62, 252), Vector2i(63, 232), Vector2i(56, 212), Vector2i(60, 194),
		Vector2i(52, 172), Vector2i(55, 150), Vector2i(49, 132), Vector2i(47, 116)],
	# Off the snow, down through the wood.
	[Vector2i(112, 30), Vector2i(114, 50), Vector2i(106, 70), Vector2i(111, 90),
		Vector2i(110, 112)],
	# Off the moor to the east, past the crag, across both roads.
	[Vector2i(172, 242), Vector2i(166, 222), Vector2i(170, 204), Vector2i(162, 184),
		Vector2i(166, 162), Vector2i(160, 142), Vector2i(158, 120)],
]
const STREAM_HALF := 0.95


const LAKES := [
	...


static func _near_road(cell: Vector2i) -> bool:
	...


## Whether a cell or one of its four sides is path, as far as the line goes
## (`_near_road`, without asking the zone, which is what is being decided).
static func _by_road(cell: Vector2i) -> bool:
	if _near_road(cell):
		return true
	for side: Vector2i in SIDES:
		if _near_road(cell + side):
			return true
	return false


static func _near_line(cell: Vector2i, lines: Array, half: float) -> bool:
	...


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

	if not in_clearing(cell) and _near_line(cell, STREAMS, STREAM_HALF):
		return ARROYO

	for crag: Array in CRAGS:
		if _in_blob(cell, crag[0], crag[1]):
			return RISCOS
	for lake: Array in LAKES:
		if _in_blob(cell, lake[0], lake[1]):
			return LAGO

	# Which side of the river is decided on the cell itself, or the wood would
	# spill over the water; where on that side, on the bent point.
	var north := cell.y < centre
	var bent := _bent(cell)
	var here := cell
	cell = Vector2i(bent.round())
	if north:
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
		# two or four and not a single tile of water in the mud. Never on a path
		# or the cell beside it: a pool cut square across the way, the path
		# stopping at its straight edge, looked like a hole in the map.
		return POZA if roll(cell / 2, 907) < POZA_CHANCE and not _by_road(here) \
			else MARISMA
	if cell.y >= PARAMO_Y + roundi(_wave(cell.x, 47, 34) * PARAMO_SWING):
		return PARAMO
	return LLANADA
```
<!-- /código -->

## Quién entra en quién

`_reaches`, en `scripts/ground.gd`, aprende las dos novedades:

- Un camino está pisado sobre lo que atraviesa y nada vuelve a crecer sobre su
  borde: entra en la tierra que tiene al lado (no en la orilla ni en el agua) y
  nada entra en él.
- Un arroyo se vadea, pero sigue siendo agua: la tierra de las orillas entra en
  él, no él en ellas, o se extendería como una marisma.

Y en `_frontier`, el borde de un camino lleva su raya, como la orilla en la lección
anterior: `PATH_LIP`, un marrón oscuro, el filo pisado donde el camino entra en la
hierba. Sin ella, un camino por la llanura era una mancha más clara; con ella se
lee como un camino. Entre dos tierras cualesquiera, dos prados que se tocan, no hay
raya.

<!-- código: scripts/ground.gd -->
**`scripts/ground.gd`** (cambios)

```gdscript
## The pieces of neighbouring ground that reach into a cell, each as
## `[texture, points, uvs, lip, line]`, ready to draw: the polygon, and the
## colour of the lip to draw along its ragged `line`, clear if it has none.
##
## A frontier used to be a dither: cells near the line swapped their whole tile
## for the neighbour's, and a field of 32-pixel squares is a frontier drawn in
## squares. Now each zone stays inside its own cells and the line is drawn: where
## a cell meets a different ground on one of its four sides, that ground reaches
## a few pixels into it along a ragged edge. Which one reaches into which is the
## zone with the higher number into the lower - any order would do, so long as
## it is always the same - and land always into water and into sand bank, which
## rounds the ponds and roughens the line where the grass meets the beach. A
## path reaches into everything it runs through.
func _frontier(cell: Vector2i) -> Array:
	var mine := World.look_of(cell)
	var out := []
	for side: Vector2i in World.SIDES:
		var theirs := World.look_of(cell + side)
		if not _reaches(theirs, mine):
			continue
		var reach := REACH * (0.5 if mine == World.BANKED else 1.0)
		var points := _ragged(cell, side, reach)
		# The neighbour's own tile, folded back over the edge the two cells
		# share: the pixel just inside this cell is the one just inside that
		# one. Asking what this cell would be as that zone was the first try,
		# and the tile that comes back can be one with the tileset's dark
		# rim on it, which drew a black line round every pond.
		var tile: Array = World.ground_of(cell + side)
		var texture: Texture2D = tile[0]
		var region: Rect2 = tile[1]
		var corner := Grid.cell_to_world(cell + side) - Grid.TILE_SIZE * 0.5
		var uvs := PackedVector2Array()
		for point in points:
			var at := point - corner
			uvs.append((region.position + Vector2(_fold(at.x), _fold(at.y))) \
				/ texture.get_size())
		var lip := Color.TRANSPARENT
		if theirs == World.ROADED:
			lip = PATH_LIP
		elif mine == World.BANKED:
			lip = BANK_LIP
		# Only where it has reached in: a lip run back onto the shared edge where
		# the piece tapers away is a hook at the cell's corner.
		var axis := Vector2(absi(side.x), absi(side.y))
		var edge := points[0].dot(axis)
		var line := PackedVector2Array()
		for point in points:
			if point.dot(axis) != edge:
				line.append(point)
		out.append([texture, points, uvs, lip, line])
	return out


## Whether ground that looks like `theirs` reaches into a cell that looks like
## `mine`. Only land reaches, and never a bank: sand is drawn against the water
## it faces and has nothing to say to the cell beside it.
func _reaches(theirs: int, mine: int) -> bool:
	if theirs == mine or theirs == World.BANKED or mine == World.ROADED:
		return false
	# A path is trodden into whatever it runs through, and nothing grows back
	# over its edge: it reaches into the land beside it and nothing reaches into
	# it.
	if theirs == World.ROADED:
		return mine != World.BANKED and World.ZONES[mine]["walk"]
	# A brook is water you can wade, but it is still water: the banks reach
	# into it, not it into them, or it would spread into a marsh.
	if theirs == World.ARROYO:
		return false
	if mine == World.ARROYO:
		return World.ZONES[theirs]["walk"]
	if not World.ZONES[theirs]["walk"]:
		return false
	if mine == World.BANKED or not World.ZONES[mine]["walk"]:
		return true
	return theirs > mine
```
<!-- /código -->

## Pruébalo

Pulsa **F5**. Despiertas en medio de un claro de hierba. Un camino de tierra clara
sale por el este de la plaza y se divide: uno sube hacia el norte y cruza el río
por el vado, otro sigue hacia el este. Otro baja al sur, y la calle mayor cruza
la plaza hacia el oeste y baja hacia el lago pequeño. Sus bordes entran mellados en la
hierba, con una raya oscura. En el pueblo no hay calvas de tierra: los parches
pelados de la llanura empiezan a aparecer a unas casillas del claro.

Camina hacia el oeste para encontrar el primer arroyo, que baja del páramo hasta el
río: se cruza andando, sin muros. El tercer arroyo, al este, corta los caminos
del este y del sur: allí el camino se detiene a cada lado del agua, que es como se
ve un vado.
