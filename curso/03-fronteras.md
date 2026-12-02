# 3. Fronteras

Al acabar la lección 2, donde se tocan dos zonas el suelo cambia de golpe en una
línea recta, de casilla a casilla, y las fronteras entre tierras son bandas
rectas que sólo ondulan en un eje. Al terminar esta, las tierras tendrán cabos y
ensenadas, sus suelos se mezclarán a lo largo de varias casillas, la cara pelada
de cada suelo avanzará hacia la tierra vecina y, donde una tierra entra en otra,
el borde estará dibujado a mano alzada, píxel a píxel.

## Cómo leer un bloque de cambios

Hasta ahora todos los ficheros iban enteros. A partir de aquí, cuando un fichero
largo cambia poco, verás su ruta seguida de **(cambios)**. Ese bloque no es el
fichero entero, sólo lo que cambia, y se aplica así:

- Cada función, variable o constante del bloque que **ya existe** en tu fichero se
  **sustituye entera** por la del bloque, con sus comentarios. No hay que buscar
  qué línea cambia dentro: se borra la vieja y se pega la nueva.
- Cada una que es **nueva** va **justo después** de la que tiene encima en el
  bloque. Si es la primera del bloque, va justo antes de la que tiene debajo.
- Algunas están en el bloque sólo para marcar el sitio. Una función escrita como
  su primera línea seguida de `...`, por ejemplo

  ```
  func ground_as(cell: Vector2i, zone: int) -> Array:
  	...
  ```

  no cambia: está ahí para decir «lo nuevo va pegado a esta». Lo mismo una
  variable o constante copiada tal cual, sin sus comentarios. Esas no las toques.
- A veces una función sale dos veces seguidas: entera, porque cambia, y justo
  debajo con `...`, para marcar que lo siguiente va detrás de ella. Es la misma
  función; se sustituye una vez.
- Un mismo fichero puede venir repartido en varios bloques de cambios con texto
  entre medias. Aplícalos en el orden en que aparecen.

Un fichero que cambia mucho seguirá yendo entero: entonces sustitúyelo.

## Tierras torcidas

Las fronteras de la lección 2 son líneas que ondulan a lo largo de un eje: la
nieve es una banda horizontal, el bosque acaba en una vertical, la marisma es una
caja. Vistas desde arriba parecen una costa trazada con una regla que tiembla.

La solución es no preguntar por la casilla misma, sino por un punto **empujado**
en dos dimensiones por dos capas de ruido suave: una grande (`WARP`, hasta 18
casillas, a escala `WARP_SIZE`) y otra fina encima (`RAGGED`). Eso convierte cada
frontera recta en una costa con cabos y bahías. `_bent` calcula ese punto.

Sólo se tuercen las tierras. El río, el mar, la playa y los vados se quedan donde
estaban, y de qué lado del río cae una casilla se decide con la casilla sin
empujar; si no, el bosque se derramaría por encima del agua. Por eso en
`_zone_of` se guarda `north` antes de cambiar `cell`.

En `scripts/world.gd`:

<!-- código: scripts/world.gd WARP WARP_SIZE RAGGED RAGGED_SIZE _zone_of _bent -->
**`scripts/world.gd`** (cambios)

```gdscript
const BOSQUE_X := 140

## How the land's frontiers are bent. Every frontier above is a line that wanders
## along one axis, and seen from above that is a coastline drawn with a ruler
## that wobbles: the snowline is a horizontal band, the wood ends at a vertical
## one, the marsh is a box. So the land zones are decided at a point shoved
## about in two dimensions - `WARP` cells over `WARP_SIZE`, and a finer
## `RAGGED` over `RAGGED_SIZE` on top - which turns each straight frontier into
## a coast with headlands and bays. Only the land: the river, the sea, the beach
## and the fords stay where they were, because the paths and the fords were laid
## out on them.
const WARP := 18.0
const WARP_SIZE := 22.0
const RAGGED := 5.0
const RAGGED_SIZE := 6.0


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

	# Which side of the river is decided on the cell itself, or the wood would
	# spill over the water; where on that side, on the bent point.
	var north := cell.y < centre
	var bent := _bent(cell)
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
		# two or four and not a single tile of water in the mud.
		return POZA if roll(cell / 2, 907) < POZA_CHANCE else MARISMA
	if cell.y >= PARAMO_Y + roundi(_wave(cell.x, 47, 34) * PARAMO_SWING):
		return PARAMO
	return LLANADA


## Where a cell is taken to be for deciding which land it is: itself, shoved by
## two layers of smooth noise (`WARP`, `RAGGED`).
static func _bent(cell: Vector2i) -> Vector2:
	return Vector2(cell) \
		+ Vector2(_smooth(cell, WARP_SIZE, 1301) - 0.5,
			_smooth(cell, WARP_SIZE, 2203) - 0.5) * WARP * 2.0 \
		+ Vector2(_smooth(cell, RAGGED_SIZE, 3307) - 0.5,
			_smooth(cell, RAGGED_SIZE, 4409) - 0.5) * RAGGED * 2.0
```
<!-- /código -->

## Suelos que se mezclan

Aun con bordes torcidos, salir de la llanura al bosque es un solo paso de hierba a
hojarasca. Cerca de una frontera, las dos tierras deberían entrelazarse.

`ground_zone` decide con qué suelo se **dibuja** una casilla, que no tiene por qué
ser el de su zona: mira un punto desplazado hasta `BLEND` casillas por ruido a la
escala de un parche o dos, y si ese punto es de otra tierra, usa su suelo. El
resultado son islas y entrantes de un suelo dentro del otro a lo largo de una
franja de varias casillas. Sólo participan las tierras abiertas (`BLENDS`): el
agua, los riscos y la fronda conservan su borde. `ground_of` pasa a usar
`ground_zone` en vez de `zone_at`, y `look_of` es lo que `ground.gd` consultará
para saber dónde hay una frontera que dibujar.

`MINGLE` todavía no se usa: es lo mismo para lo que crece en el suelo, y llega en
la lección 7.

<!-- código: scripts/world.gd BLEND BLEND_SIZE MINGLE BLENDS ground_of _grounds ground_zone look_of -->
**`scripts/world.gd`** (cambios)

```gdscript
const RAGGED_SIZE := 6.0

## And how they blur. Walking out of the plain into the wood should not be one
## step from grass to forest floor, so near a frontier the two lands interleave:
## a cell is *drawn* with the ground of a cell up to `BLEND` cells away
## (`ground_zone`), in patches, and what grows on it is rolled from the finds of
## somewhere up to `MINGLE` cells away (`prop_at`), so the first trees come
## before the forest does and thin out after it. `BLENDS` are the lands that
## take part: open ground you can walk on. Water, crags, the deep border forest
## and the paths keep their own edges.
const BLEND := 4.0
const BLEND_SIZE := 2.5
const MINGLE := 4
const BLENDS := [LLANADA, BOSQUE, CANTERA, CUMBRES, PARAMO, MARISMA, CIENAGA, PLAYA]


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
	return ground_as(cell, ground_zone(cell))


static var _grounds := {}


## Which land's ground a cell is drawn with: near a frontier, often the one
## across it. The point looked at is shoved by up to `BLEND` cells of noise at
## the scale of a patch or two, so the two grounds meet as islands and inlets of
## each other over a band several cells wide - each still with the ragged edge
## every frontier gets (`look_of`) - rather than along one line. Memoised like
## the zones.
static func ground_zone(cell: Vector2i) -> int:
	var known: int = _grounds.get(cell, -1)
	if known >= 0:
		return known
	var zone := zone_at(cell)
	if zone in BLENDS:
		var patch := Vector2i(floori(cell.x / 2.0), floori(cell.y / 2.0))
		var shove := Vector2(_smooth(patch, BLEND_SIZE, 5003) - 0.5,
			_smooth(patch, BLEND_SIZE, 6007) - 0.5) * BLEND * 2.0
		var other := zone_at(cell + Vector2i(shove.round()))
		if other in BLENDS:
			zone = other
	_grounds[cell] = zone
	return zone


static func ground_as(cell: Vector2i, zone: int) -> Array:
	...


## What a cell looks like, for the purpose of deciding where a frontier is
## drawn: its zone.
static func look_of(cell: Vector2i) -> int:
	return ground_zone(cell)
```
<!-- /código -->

## La cara pelada avanza

La otra mitad de una frontera progresiva está en los propios dibujos. Cada
tileset ya es un paso hacia la tierra de al lado: la cara pelada de la llanura es
tierra, la cara rica del páramo es tierra con matas. Si la llanura se va quedando
calva y el páramo va echando matas a medida que se acercan, el paso es hierba,
tierra, matas, arcilla agrietada, sin un salto entre dos de ellos.

Para eso las cuatro tierras que lo necesitan reciben una columna nueva en
`ZONES`, `edge`: el `lush` que tienen junto a la frontera. Fíjate en que la
llanura y el bosque bajan (se pelan) y la cantera y el páramo suben.

<!-- código: scripts/world.gd ZONES -->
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
	RISCOS: {
		"name": "los riscos", "ground": CRAG, "lush": 75, "walk": false,
		"step": &"paso_piedra",
	},
}
```
<!-- /código -->

`_lush` deja de devolver sin más la columna `lush`. Para cada parche mira dieciséis
puntos alrededor (los ocho de `RING` a 4 y a 8 casillas, `LOOKOUTS`) y cuenta
cuántos son de otra tierra. Con ninguno, el parche lleva el `lush` de su zona;
según se acerca a la mitad, va hacia el `edge`. El resultado se guarda en
`_nearness` por parche y zona, como el resto de memorias de `World`.

<!-- código: scripts/world.gd -->
**`scripts/world.gd`** (cambios)

```gdscript
static func look_of(cell: Vector2i) -> int:
	...


## How many of a patch's sixteen lookouts (`LOOKOUTS`) are in another land,
## memoised per patch and zone: 0 deep inside a zone, rising towards a half on
## the frontier.
static var _nearness := {}
const LOOKOUTS := [4, 8]


## A zone's `lush` where the patch is, which is its own `lush` deep inside it
## and moves towards its `edge` as another land gets near. This is the other
## half of a progressive frontier, and the half that does most of it: each
## ground's two faces are already a step towards the next land - the plain's
## bare face is earth, the moor's rich one is tufted dirt - so the plain going
## bald and the moor growing tufts as they meet is grass, then earth, then
## tufts, then cracked clay, with no one step between any two. A zone without an
## `edge` keeps its `lush` right up to its frontier.
static func _lush(patch: Vector2i, zone: int) -> int:
	var row: Dictionary = ZONES[zone]
	if not row.has("edge"):
		return row["lush"]
	var key := Vector3i(patch.x, patch.y, zone)
	var near: float = _nearness.get(key, -1.0)
	if near < 0.0:
		var centre := patch * 2 + Vector2i.ONE
		var other := 0
		for reach: int in LOOKOUTS:
			for step: Vector2i in RING:
				var there := zone_at(centre + step * reach)
				if there != zone and there in BLENDS:
					other += 1
		near = other / float(LOOKOUTS.size() * RING.size())
		_nearness[key] = near
	return roundi(lerpf(row["lush"], row["edge"], minf(1.0, near * 2.0)))
```
<!-- /código -->

## Bordes dibujados

Queda la línea misma. Cada casilla sigue siendo toda de su zona; lo que cambia es
que, donde una casilla toca otro suelo por uno de sus cuatro lados, ese suelo
entra unos píxeles en ella a lo largo de un borde irregular, dibujado encima.

`scripts/ground.gd` cambia lo bastante como para ir entero:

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

## Cell -> the pieces of neighbouring ground drawn over its edges, the same way.
var _edges := {}

## How far a neighbour's ground reaches into a cell, in pixels: at least `REACH.x`,
## at most `REACH.y`, wandering between along the edge. Into a strip of sand bank
## it reaches half as far, because the sand is only a few pixels wide before the
## water starts and grass on the water is worse than a straight line.
const REACH := Vector2(3.0, 13.0)
## How often the edge changes its mind about how far it reaches, in pixels. A
## point every `STEP` pixels and a straight line between, so the edge is a line
## drawn in pixels rather than a curve smoothed by the GPU.
const STEP := 2
const WOBBLE := 6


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
	for cache: Dictionary in [_tiles, _edges]:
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

	# The frontiers, in a pass of their own for the same reason as the flowers:
	# a neighbour's ground reaching into this cell would be drawn over by the
	# cell's own tile if it came first.
	for y in range(_shown.position.y, _shown.end.y):
		for x in range(_shown.position.x, _shown.end.x):
			var cell := Vector2i(x, y)
			var edges: Array = _edges.get(cell, [])
			if not _edges.has(cell):
				edges = _frontier(cell)
				_edges[cell] = edges
			for edge: Array in edges:
				draw_polygon(edge[1], [Color.WHITE], edge[2], edge[0])


## The pieces of neighbouring ground that reach into a cell, each as
## `[texture, points, uvs]`, ready to draw.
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
		var reach := REACH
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
		out.append([texture, points, uvs])
	return out


## Whether ground that looks like `theirs` reaches into a cell that looks like
## `mine`. Only land reaches.
func _reaches(theirs: int, mine: int) -> bool:
	if theirs == mine:
		return false
	if not World.ZONES[theirs]["walk"]:
		return false
	if not World.ZONES[mine]["walk"]:
		return true
	return theirs > mine


## The outline of the piece that reaches in from `side`: the shared edge, then
## back along it at a depth that wanders.
##
## The depth is a function of where on the map the point is, not of the cell, so
## the next cell along the same frontier picks up the edge exactly where this one
## leaves it. Where the frontier turns a corner and stops, the depth runs down to
## nothing over the last few pixels, so a point of one ground sticking into
## another comes to a point rather than ending in a square.
func _ragged(cell: Vector2i, side: Vector2i, reach: Vector2) -> PackedVector2Array:
	var size := Grid.TILE_SIZE.x
	var corner := Grid.cell_to_world(cell) - Grid.TILE_SIZE * 0.5
	var along := Vector2(absi(side.y), absi(side.x))
	var inward := -Vector2(side)
	var start := corner + (Vector2(side).clamp(Vector2.ZERO, Vector2.ONE) * size)
	var mine := World.look_of(cell)
	var theirs := World.look_of(cell + side)
	var step := Vector2i(along)
	# Whether the frontier carries on past each end of this edge. It does if the
	# cell along is the same and so is its neighbour across, or if the cell along
	# is already the other ground, which is a corner going the other way.
	var goes_back := _continues(cell - step, side, mine, theirs)
	var goes_on := _continues(cell + step, side, mine, theirs)
	var points := PackedVector2Array([start])
	for t in range(0, int(size) + 1, STEP):
		var at := start + along * t
		var depth := _depth(at.dot(along), at.dot(Vector2(absi(side.x), absi(side.y))),
			reach)
		if not goes_back:
			depth *= clampf(t / (size * 0.5), 0.0, 1.0)
		if not goes_on:
			depth *= clampf((size - t) / (size * 0.5), 0.0, 1.0)
		var point := at + inward * roundf(depth)
		# A tapered end puts a point on the corner it starts from, and a polygon
		# with the same point twice is one Godot cannot cut into triangles - it
		# draws nothing at all, without a word.
		if point != points[points.size() - 1]:
			points.append(point)
	if points[points.size() - 1] != start + along * size:
		points.append(start + along * size)
	return points


## A coordinate outside a 32-pixel tile, mirrored back into it, in pixels of the
## tile. The caller divides by the texture's size, because `draw_polygon`'s uvs
## are normalised - pixels draw nothing recognisable.
func _fold(v: float) -> float:
	var size := Grid.TILE_SIZE.x
	if v < 0.0:
		return -v
	if v > size:
		return size * 2.0 - v
	return v


func _continues(next: Vector2i, side: Vector2i, mine: int, theirs: int) -> bool:
	var there := World.look_of(next)
	return there == theirs or (there == mine and World.look_of(next + side) == theirs)


## How far in the edge is at a point `u` along a frontier line at `line`: value
## noise, a roll every `WOBBLE` pixels eased between, scaled into `reach`.
func _depth(u: float, line: float, reach: Vector2) -> float:
	var k := floori(u / WOBBLE)
	var t := u / WOBBLE - k
	t = t * t * (3.0 - 2.0 * t)
	var row := int(line)
	var a := World.roll(Vector2i(k, row), 2654435) / 100.0
	var b := World.roll(Vector2i(k + 1, row), 2654435) / 100.0
	return lerpf(reach.x, reach.y, lerpf(a, b, t))
```
<!-- /código -->

Cómo funciona:

- `_draw` hace ahora **dos pasadas**: primero todas las baldosas, luego todas las
  fronteras. Si fuera a la vez, la baldosa de la casilla siguiente taparía el
  trozo de vecino que entra en ella.
- `_frontier` mira los cuatro lados (`World.SIDES`) y, para cada vecino que tenga
  que entrar, construye un polígono. Lo que entra en qué lo decide `_reaches`:
  sólo entra la tierra que se pisa; en el agua entra siempre; entre dos tierras,
  la de número de zona mayor en la de menor. Cualquier orden valdría con tal de
  que fuera siempre el mismo.
- `_ragged` traza el contorno: el lado compartido y, de vuelta, una línea a una
  profundidad que varía entre `REACH.x` y `REACH.y` píxeles, con un punto cada
  `STEP` píxeles para que sea una línea de píxeles y no una curva suavizada.
  La profundidad (`_depth`) depende de **dónde está el punto en el mapa**, no de
  la casilla, así que la casilla siguiente de la misma frontera recoge el borde
  justo donde ésta lo deja. Donde la frontera dobla una esquina y se acaba, la
  profundidad se reduce a cero a lo largo de media casilla (`_continues`), y una punta
  de un suelo metida en otro acaba en punta y no en cuadrado.
- La textura del polígono es la baldosa del vecino **reflejada** sobre el lado
  común (`_fold`): el píxel justo dentro de esta casilla es el justo dentro de la
  otra, y no hay costura.
- `_edges` guarda los polígonos de cada casilla, como `_tiles` guarda las
  baldosas, y `_forget_far` limpia los dos.

Dos trampas de `draw_polygon` que costaron encontrar, y que el código esquiva: un
polígono con un punto repetido no se dibuja, sin ningún aviso; y sus coordenadas
de textura (`uvs`) van normalizadas de 0 a 1, no en píxeles.

Algunos comentarios hablan de flores, caminos y orillas de arena: llegan en las
lecciones 4, 5 y 8.

## Pruébalo

Pulsa **F5** y camina hacia el norte hasta el río y luego por la orilla de una
tierra a otra. Las fronteras ya no son rectas: la llanura y el bosque se meten uno
en otro en manchas, la hierba se va pelando al acercarse, y donde un suelo toca
otro hay un borde mellado de unos píxeles en vez de un corte en la rejilla. Donde
la tierra toca el agua, la hierba entra un poco en el río.
