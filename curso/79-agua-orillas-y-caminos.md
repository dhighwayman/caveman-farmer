# 79. Agua, orillas y caminos

Esta lección repasa el mapa en los sitios donde se veía raro.
- Los árboles y las rocas de la orilla se metían en el agua.
- Los riachuelos eran una tira azul sin borde, y cortaban el camino.
- En la cantera, el camino era de tierra naranja sobre roca gris.
- Los charcos de la ciénaga parecían riachuelos, pero no se pueden cruzar.
- La playa no se veía.
- El borde del mapa era siempre bosque.
- Las zonas se tocaban en una línea, sin transición.

Ninguno de estos cambios añade mecánica nueva: todo es dibujo y geografía.

## Nada en la orilla

`prop_at` ya no pone nada en una casilla que tenga agua al lado: río, mar,
lago o riachuelo (`_by_water`). Un árbol en esa casilla extendía la copa y el
pie sobre el agua, por delante del borde irregular de la hierba.

## Riachuelos con borde y piedras para cruzar

La tierra ya se metía en el riachuelo, pero sin nada que marcase la orilla.
`_brook_edge` le pone tres líneas:
- la sombra de la orilla sobre el agua (`BROOK_SHADE`);
- el borde de la hierba, igual que en la orilla del río;
- una onda clara y cortada un poco más adentro (`RIPPLE`).

Donde un camino cruza un riachuelo, ahora sigue por encima del agua con piedras
para pasar. Son `fords.png`, dos dibujos de PixelLab: una fila de piedras
atravesada y otra a lo largo.
- `World.stones_at` elige cuál según la dirección del camino en esa casilla:
  `_road_off` da la dirección del tramo más cercano y lo lejos que queda la
  casilla de su centro.
- Sólo hay piedras en la casilla más cercana al centro del camino, para que sea
  una fila y no un empedrado.
- `ground.gd` las dibuja después de los bordes.

## Camino de piedra en la cantera

`ROCK_ROAD` es un tileset de PixelLab (lo cuenta el apéndice de arte). En las
zonas de `ROCKY`, `ground_of` dibuja el camino con él y no con la tierra
pálida.

## Charcos turbios

Los charcos de la ciénaga usan la misma agua que el río, y eran
idénticos a los riachuelos que sí se cruzan. Ahora `ground.gd` los tiñe de un
verde sucio (`POOL`). La excepción son los que tocan el mar, que siguen siendo
mar.

## Una playa que se ve

La playa tenía 4 casillas de ancho. Como una frontera pinta una casilla con el
suelo de otra que esté hasta `BLEND` casillas más allá, esas cuatro casillas
salían con la hierba de detrás. Ahora la playa (`BEACH`) tiene 10 casillas.
Además, `lush` sube a 88, así que casi toda es la arena clara del tileset. La
costa también se mete y se sale un poco cada pocas casillas (`COAST_JAGS`):
antes era una línea recta.

## El borde del mapa, según lo que hay al lado

Fuera del mundo había bosque cerrado (`FRONDA`) en todos los lados menos el del
mar. Ahora `_zone_of` mira la zona de la casilla de dentro más cercana. Si es
roca, nieve, páramo o playa (`ROCKBOUND`), fuera hay riscos; si no, bosque.

## Fronteras que se funden

Entre dos tierras (`World.BLENDS`), el suelo vecino ya no se corta en la línea
irregular. `_fade` lo prolonga `FADE` píxeles más con un polígono cuyos
vértices van de `FADE_FROM` de opacidad en la línea hasta transparente.
`draw_polygon` acepta un color por vértice y mezcla entre ellos.

Además, `BLEND` y `MINGLE` pasan de 4 a 6: las manchas de un suelo dentro del
otro, y los árboles o rocas de cada zona, llegan más lejos de la frontera.

Para terminar, el recuadro del pueblo mide al menos lo mismo que el reloj que
tiene al lado (`Hud._beside_clock`).

Como la geografía ha cambiado, vuelve a dibujar el mapa:

```
godot --headless --script res://tools/draw_map.gd
```

<!-- código: scripts/world.gd -->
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
## you cannot fell. `sow` is whether seed takes, and it is the plain's one real
## privilege: the world is fifty times bigger but the farm is still the farm.
## `fish` is the percentage of that zone's cells with a shoal in them, zero for
## dry land. `finds` is what is scattered there, as percentages of its cells, in
## exactly the shape the old field's `SCATTER` had - a zone *is* a scatter, which
## is why "the forest is where the trees are" needed no new machinery.
## The forest's trees were halved when they were redrawn at PixelLab's size: at 24
## in a hundred, trees three cells across closed over the path, and over you.
## Then everything was halved again, every zone, keeping the proportions between
## them: a screen with something on every other step is a screen you pick your way
## through rather than look across, and what you find is worth more for being
## found. The deep forest is the exception, because its trees are not finds - you
## cannot walk in there - but the wall that says where the map ends.
##
## `step` is the noise his feet make on it. Four zones of water have one anyway
## and never use it, because a column with a hole in it is a column somebody has
## to remember is special.
##
## `music` is which of the four beds plays there. Four for sixteen zones, because
## sixteen pieces would be a record rather than a game: what a place sounds like
## is coarser than what it is, and the quarry, the snowline, the badland and the crags
## are all the same kind of empty.
const ZONES := {
	LLANADA: {
		"name": "la llanada", "ground": PLAIN, "lush": 58, "edge": 22, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.TREE: 2, Harvestable.ORE: 1,
			Harvestable.BUSH: 2, Harvestable.WOOD: 1, Harvestable.STONE: 1},
		"step": &"paso_hierba", "music": &"llanura",
	},
	BOSQUE: {
		"name": "el bosque", "ground": FOREST, "lush": 50, "edge": 20, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.TREE: 6, Harvestable.WOOD: 3,
			Harvestable.BUSH: 2, Harvestable.YEW: 1, Harvestable.RESIN: 1},
		"step": &"paso_hierba", "music": &"bosque",
	},
	CANTERA: {
		"name": "la cantera", "ground": QUARRY, "lush": 45, "edge": 72, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 10, Harvestable.STONE: 6, Harvestable.OBSIDIAN: 1},
		"step": &"paso_piedra", "music": &"piedra",
	},
	CUMBRES: {
		"name": "las cumbres", "ground": SNOWS, "lush": 62, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 5, Harvestable.STONE: 3, Harvestable.RESIN: 2},
		"step": &"paso_piedra", "music": &"piedra",
	},
	PARAMO: {
		"name": "el páramo", "ground": BADLAND, "lush": 42, "edge": 78, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 3, Harvestable.STONE: 1,
			Harvestable.BUSH: 1, Harvestable.OBSIDIAN: 2},
		"step": &"paso_piedra", "music": &"piedra",
	},
	MARISMA: {
		"name": "la marisma", "ground": MARSHES, "lush": 52, "walk": true, "sow": true,
		"fish": 0, "finds": {Harvestable.BUSH: 7, Harvestable.WOOD: 2, Harvestable.FLAX: 2},
		"step": &"paso_hierba", "music": &"llanura",
	},
	CIENAGA: {
		"name": "la ciénaga", "ground": BOGS, "lush": 50, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.BUSH: 6, Harvestable.FLAX: 3},
		"step": &"paso_hierba", "music": &"bosque",
	},
	PLAYA: {
		"name": "la playa", "ground": BEACH_SAND, "lush": 88, "walk": true, "sow": false,
		"fish": 0, "finds": {Harvestable.STONE: 1},
		"step": &"paso_arena", "music": &"agua",
	},
	VADO: {
		"name": "el vado", "ground": BEACH_SAND, "lush": 40, "walk": true, "sow": false,
		"fish": 0, "finds": {},
		"step": &"paso_arena", "music": &"llanura",
	},
	RIO: {
		"name": "el río", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 6, "finds": {}, "step": &"paso_arena", "music": &"agua",
	},
	MAR: {
		"name": "el mar", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 5, "finds": {}, "step": &"paso_arena", "music": &"agua",
	},
	POZA: {
		"name": "la poza", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 9, "finds": {}, "step": &"paso_arena", "music": &"agua",
	},
	FRONDA: {
		"name": "la fronda", "ground": CANOPY, "lush": 0, "walk": false, "sow": false,
		"fish": 0, "finds": {Harvestable.TREE: 55}, "step": &"paso_hierba", "music": &"bosque",
	},
	LAGO: {
		"name": "el lago", "ground": SHORE, "lush": 0, "walk": false, "sow": false,
		"fish": 8, "finds": {}, "step": &"paso_arena", "music": &"agua",
	},
	# A brook: shallow enough to wade, so a line of water across the plain is
	# not a wall, and `quiet` so that stepping over one does not change the
	# music - the place is still the place on both sides.
	ARROYO: {
		"name": "el arroyo", "ground": SHORE, "lush": 0, "walk": true, "sow": false,
		"fish": 3, "finds": {}, "step": &"paso_arena", "music": &"llanura",
		"quiet": true,
	},
	RISCOS: {
		"name": "los riscos", "ground": CRAG, "lush": 75, "walk": false, "sow": false,
		"fish": 0, "finds": {Harvestable.ORE: 70}, "step": &"paso_piedra", "music": &"piedra",
	},
}


## How far beyond the world the scenery goes on. Only wide enough to fill the
## view once the camera stops at its limits, exactly as before - what is out
## there is open sea to the east and, everywhere else, deep forest or crags,
## whichever the land beside it is (`ROCKBOUND`).
const BORDER := 8
const ROCKBOUND := [CUMBRES, CANTERA, PARAMO, PLAYA, RISCOS]
```

**`scripts/world.gd`** (cambios)

```gdscript
## The geography, as the few numbers the map is actually made of.
##
## The coast runs down the east side and wanders by `COAST_SWING`, and in and
## out by `COAST_JAGS` over a few cells, or it was a ruled line; the beach is
## the last `BEACH` cells of land before it - wide enough to be seen, since a
## frontier draws a cell with its neighbour's ground up to `BLEND` cells off,
## and four cells of sand were drawn as the meadow behind them. The river runs west to east and
## empties into the sea, wandering by `RIVER_SWING` about `RIVER_Y` and widening
## from `RIVER_HALF` to `MOUTH_HALF` on the way down. The snowline caps the north,
## the dry páramo floors the south, and `BOSQUE_X` is where the woods give way to
## the quarry.
const COAST_X := 248


const COAST_SWING := 9
const COAST_JAGS := 2
```

**`scripts/world.gd`** (cambios)

```gdscript
const BEACH := 10


const BEACH_SWING := 4


## And how they blur. Walking out of the plain into the wood should not be one
## step from grass to forest floor, so near a frontier the two lands interleave:
## a cell is *drawn* with the ground of a cell up to `BLEND` cells away
## (`ground_zone`), in patches, and what grows on it is rolled from the finds of
## somewhere up to `MINGLE` cells away (`prop_at`), so the first trees come
## before the forest does and thin out after it. `BLENDS` are the lands that
## take part: open ground you can walk on. Water, crags, the deep border forest
## and the paths keep their own edges.
const BLEND := 6.0


const MINGLE := 6


## The bend is a shift of the whole line, across it, by noise read where the
## cell's nearest point on the line is - so the cells either side of one point
## are shifted alike, and the path is as wide everywhere. Shoving each cell
## about on its own, as the brooks do (`_near_line`), stretched a path in one
## place and pinched it in the next, which a trodden way does not do.
static func _near_road(cell: Vector2i) -> bool:
	return _road_through(cell) != Vector2.ZERO


## Which way the path runs through a cell - its segment's direction - or zero
## if no path does: `_near_road`, and the way the stones lie across a brook.
static func _road_through(cell: Vector2i, half := ROAD_HALF) -> Vector2:
	var near: Array = _road_off(cell)
	return near[0] if near[1] <= half else Vector2.ZERO


## The path nearest a cell: its direction there and how far the cell is from
## its middle, in cells (`INF` with no path near). The bend is a shift of the
## whole line across itself by noise read at the nearest point.
static func _road_off(cell: Vector2i) -> Array:
	var at := Vector2(cell)
	var reach := ROAD_HALF + ROAD_WANDER
	var best := [Vector2.ZERO, INF]
	for road: Array in ROADS:
		for i in road.size() - 1:
			var a := Vector2(road[i])
			var b := Vector2(road[i + 1])
			if at.x < minf(a.x, b.x) - reach or at.x > maxf(a.x, b.x) + reach \
					or at.y < minf(a.y, b.y) - reach or at.y > maxf(a.y, b.y) + reach:
				continue
			var near := Geometry2D.get_closest_point_to_segment(at, a, b)
			var across := (b - a).normalized().orthogonal()
			var shift := (_smooth(Vector2i(near.round()), ROAD_BEND, 5501) - 0.5) \
				* ROAD_WANDER * 2.0
			var off := at - near
			# Off the end of a segment its nearest point is the end: round it,
			# about the end shifted as the rest is, so two segments meeting at an
			# angle are joined rather than notched.
			var apart := (off - across * shift).length() \
				if absf(off.dot((b - a).normalized())) > 0.01 \
				else absf(off.dot(across) - shift)
			if apart < best[1]:
				best = [(b - a).normalized(), apart]
	return best


## Where a path crosses a brook it carries on over stepping stones, so the
## water does not cut it in two: the row of `FORDS` laid on this cell - the
## stones in a row across the screen or up it, whichever the path runs nearer
## - or -1 for none. Memoised like `on_road`.
const FORDS_SHEET := preload("res://assets/fords.png")
const FORD_CELL := Vector2(30.0, 30.0)
static var _stones := {}
static func stones_at(cell: Vector2i) -> int:
	var known: int = _stones.get(cell, -2)
	if known != -2:
		return known
	var row := -1
	if zone_at(cell) == ARROYO and not in_clearing(cell):
		# The middle of the path only, a row of stones and not a paving: the
		# cell nearer its middle than the cells either side of it across it.
		var near: Array = _road_off(cell)
		var way: Vector2 = near[0]
		if near[1] <= ROAD_HALF:
			var step := Vector2i(0, 1) if absf(way.x) >= absf(way.y) else Vector2i(1, 0)
			if _road_off(cell + step)[1] > near[1] and _road_off(cell - step)[1] >= near[1]:
				row = 0 if step == Vector2i(0, 1) else 1
	_stones[cell] = row
	return row


static func _zone_of(cell: Vector2i) -> int:
	var coast := COAST_X + roundi(_wave(cell.y, 13, 46) * COAST_SWING
		+ _wave(cell.y, 41, 7) * COAST_JAGS)
	if cell.x >= coast:
		return MAR
	if not inside(cell):
		# Past the edge, what the land beside it would grow into: crags above
		# snow, quarry, moor and beach - deep forest behind them read as a
		# hedge round the map - and deep forest everywhere else.
		var edge := _zone_of(cell.clamp(Vector2i.ZERO, SIZE - Vector2i.ONE))
		return RISCOS if edge in ROCKBOUND else FRONDA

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


## Which prop stands on a cell, or `Harvestable.GONE` for bare ground. The same
## roll for every zone, read against that zone's own scatter, so the forest and
## the plain differ by a row in the table and nothing else.
static func prop_at(cell: Vector2i) -> int:
	if in_clearing(cell) or on_road(cell):
		return Harvestable.GONE
	var zone := zone_at(cell)
	# Near a frontier, rolled against a neighbour's scatter as often as not:
	# the cell `MINGLE` cells or less away that this one's dice point at. The
	# further from the frontier, the fewer of those land across it, which is
	# what makes the trees thin out rather than stop.
	if zone in BLENDS:
		var other := zone_at(cell + Vector2i(roll(cell, 6067) % (MINGLE * 2 + 1) - MINGLE,
			roll(cell, 8111) % (MINGLE * 2 + 1) - MINGLE))
		if other in BLENDS:
			zone = other
	var finds: Dictionary = ZONES[zone]["finds"]
	if finds.is_empty():
		return Harvestable.GONE
	var noise := roll(cell, 32452843)
	var edge := 0
	for kind in finds:
		edge += finds[kind]
		if noise < edge:
			# Nothing on a bank: a tree or a rock on the cell beside the water
			# stood out over it, its foot past the turf's ragged edge.
			return Harvestable.GONE if _by_water(cell) else kind
	return Harvestable.GONE


## Whether any of a cell's eight neighbours is water - river, sea, lake or a
## brook - which is where no prop stands.
static func _by_water(cell: Vector2i) -> bool:
	for step: Vector2i in RING:
		var zone := zone_at(cell + step)
		if deep(zone) or zone == ARROYO:
			return true
	return false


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
		return [ROCK_ROAD if zone_at(cell) in ROCKY else ROAD,
			Rect2(Vector2(BARE % BLOB_ROW, BARE / BLOB_ROW) * BLOB_TILE
			+ Vector2(quarter) * Grid.TILE_SIZE, Grid.TILE_SIZE)]
	return ground_as(cell, ground_zone(cell))


const ROAD := preload("res://assets/tileset_road.png")
## And through rock, a path of stones: the quarry's ground is grey and cracked,
## and a strip of the plain's pale earth across it was a path from somewhere
## else. Only the one face (`pixellab.py face`, a PixelLab Wang set's all-stone
## tile on every tile of the layout).
const ROCK_ROAD := preload("res://assets/tileset_road_rock.png")
const ROCKY := [CANTERA]
```
<!-- /código -->

<!-- código: scripts/ground.gd -->
**`scripts/ground.gd`** (cambios)

```gdscript
const WOBBLE := 6
## How far past a frontier's ragged line between two lands the neighbour's
## ground fades out, in pixels, and how strong it is at the line (`_fade`).
const FADE := 14.0
const FADE_FROM := 0.55
## A bog's pools are the river's water, and they looked like the brooks you
## can wade - and cannot be waded. Still water is murky: this tint on them
## (not on one against the sea, which is the sea's).
const POOL := Color(0.62, 0.70, 0.45)
## A brook's edge (`_brook_edge`): the bank's shadow on the water, and the
## ripple further out, in pixels from the land.
const BROOK_SHADE := Color(0.03, 0.10, 0.16, 0.45)
const BROOK_SHADE_WIDTH := 4.0
const RIPPLE := Color(0.80, 0.92, 0.96, 0.45)
const RIPPLE_OUT := 6.0
const RIPPLE_SHARE := 40


func _draw() -> void:
	var half := Grid.TILE_SIZE * 0.5
	for y in range(_shown.position.y, _shown.end.y):
		for x in range(_shown.position.x, _shown.end.x):
			var cell := Vector2i(x, y)
			var at := Grid.cell_to_world(cell) - half
			var tile: Texture2D = _changed.get(cell)
			if tile:
				draw_texture(tile, at)
				continue
			var ground: Array = _tiles.get(cell, [])
			if ground.is_empty():
				ground = World.ground_of(cell) \
					+ [POOL if World.zone_at(cell) == World.POZA and World._water_ring(cell) == 0
						else Color.WHITE]
				_tiles[cell] = ground
			draw_texture_rect_region(ground[0],
				Rect2(at, Grid.TILE_SIZE), ground[1], ground[2])

	# The frontiers, in a pass of their own for the same reason as the flowers:
	# a neighbour's ground reaching into this cell would be drawn over by the
	# cell's own tile if it came first.
	for y in range(_shown.position.y, _shown.end.y):
		for x in range(_shown.position.x, _shown.end.x):
			var cell := Vector2i(x, y)
			if _changed.has(cell):
				continue
			var edges: Array = _edges.get(cell, [])
			if not _edges.has(cell):
				edges = _frontier(cell)
				_edges[cell] = edges
			for edge: Array in edges:
				if not edge[5].is_empty():
					draw_polygon(edge[5][0], edge[5][1], edge[5][2], edge[0])
				draw_polygon(edge[1], [Color.WHITE], edge[2], edge[0])
				for lip: Array in edge[3]:
					draw_polyline_colors(lip[0], lip[1], lip[2])
				for speck: Array in edge[4]:
					draw_rect(speck[0], speck[1])
			# A path over a brook: its stepping stones, on top of the water and
			# its edges.
			var stones := World.stones_at(cell)
			if stones >= 0:
				draw_texture_rect_region(World.FORDS_SHEET,
					Rect2((Grid.cell_to_world(cell) - World.FORD_CELL * 0.5).round(), World.FORD_CELL),
					Rect2(Vector2(0.0, stones * World.FORD_CELL.y), World.FORD_CELL))


## The pieces of neighbouring ground that reach into a cell, each as
## `[texture, points, uvs, lips, specks]`, ready to draw: the polygon, the lines
## along its ragged edge, each `[points, colours, width]` - none, the lip of a
## path or a bank, or the foam and wet sand of water on a bank - and the crumbs
## and blades that fray a path's edge, each `[rect, colour]`.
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
		if World.deep(theirs):
			reach = WASH
		elif theirs == World.ROADED:
			reach = PATH_REACH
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
		# Only where it has reached in: a lip run back onto the shared edge where
		# the piece tapers away is a hook at the cell's corner.
		var axis := Vector2(absi(side.x), absi(side.y))
		var edge := points[0].dot(axis)
		var line := PackedVector2Array()
		for point in points:
			if point.dot(axis) != edge:
				line.append(point)
		var lips := []
		if line.size() > 1:
			if World.deep(theirs):
				# Foam and wet sand only where the line is over the sand the water
				# has worn into: at a corner the tileset's own water reaches the
				# edge, and both floated on the river there.
				var own: Array = World.ground_of(cell)
				var own_corner := Grid.cell_to_world(cell) - Grid.TILE_SIZE * 0.5
				var under := _pixels(own[0])
				var wet := PackedVector2Array()
				var damp := PackedColorArray()
				var foam := PackedColorArray()
				for point in line:
					var behind := point - Vector2(side) * WET_BEHIND
					wet.append(behind)
					damp.append(WET if _ashore(under, own[1], behind - own_corner) \
						else Color.TRANSPARENT)
					var run := Vector2i((point / FOAM_RUN).floor())
					foam.append(FOAM if _ashore(under, own[1], point - own_corner) \
						and World.roll(run, 5167) < FOAM_SHARE else Color.TRANSPARENT)
				lips.append([wet, damp, WET_WIDTH])
				lips.append([line, foam, LIP])
			elif theirs == World.ROADED:
				var shade := PackedColorArray()
				for point in line:
					var run := Vector2i((point / PATH_RUN).floor())
					shade.append(PATH_LIP if World.roll(run, 6311) < PATH_SHARE \
						else Color.TRANSPARENT)
				lips.append([line, shade, LIP])
			elif mine == World.BANKED:
				lips.append([line, _lip_along(line, texture, region, corner), LIP])
			elif mine == World.ARROYO:
				lips.append_array(_brook_edge(line, side, texture, region, corner))
		var specks := []
		if theirs == World.ROADED and line.size() > 1:
			specks = _fray(cell, side, line, texture, region, corner)
		var fade := []
		if line.size() > 1 and mine in World.BLENDS and theirs in World.BLENDS:
			fade = _fade(line, side, edge, axis, texture, region, corner)
		out.append([texture, points, uvs, lips, specks, fade])
	return out


## Between two lands, the neighbour's ground does not stop at the ragged
## line: it carries on `FADE` pixels further, thinning out to nothing
## (`FADE_FROM` opaque at the line), so one ground goes over into the other
## instead of meeting it at a cut. `[points, colours, uvs]` for `draw_polygon`;
## where the line tapers back to the edge, so does the fade.
func _fade(line: PackedVector2Array, side: Vector2i, edge: float, axis: Vector2,
		texture: Texture2D, region: Rect2, corner: Vector2) -> Array:
	var inward := -Vector2(side)
	var inner := PackedVector2Array()
	for point in line:
		var depth := absf(point.dot(axis) - edge)
		inner.append(point + inward * roundf(FADE * clampf(depth / REACH.x, 0.0, 1.0)))
	var points := line.duplicate()
	var colours := PackedColorArray()
	for point in line:
		colours.append(Color(1.0, 1.0, 1.0, FADE_FROM))
	for i in range(inner.size() - 1, -1, -1):
		points.append(inner[i])
		colours.append(Color(1.0, 1.0, 1.0, 0.0))
	var uvs := PackedVector2Array()
	for point in points:
		var at := point - corner
		uvs.append((region.position + Vector2(_fold(at.x), _fold(at.y)).clamp(Vector2.ZERO,
			region.size)) / texture.get_size())
	return [points, colours, uvs]


func _lip_along(line: PackedVector2Array, texture: Texture2D, region: Rect2,
	...


## A brook's edge, as lines: the shadow the bank casts on the water
## (`BROOK_SHADE`, `BROOK_SHADE_WIDTH` wide just off the land), the turf's
## lip over it as on a bank, and a broken ripple a little further out
## (`RIPPLE`, on `RIPPLE_SHARE` percent of every `FOAM_RUN` pixels), where the
## water runs past the stones. Without them a brook was a strip of blue
## pasted between two meadows, with nothing to say which was higher.
func _brook_edge(line: PackedVector2Array, side: Vector2i, texture: Texture2D,
		region: Rect2, corner: Vector2) -> Array:
	var shade := PackedVector2Array()
	var ripple := PackedVector2Array()
	var ripples := PackedColorArray()
	for point in line:
		shade.append(point - Vector2(side) * (BROOK_SHADE_WIDTH * 0.5 + 1.0))
		ripple.append(point - Vector2(side) * RIPPLE_OUT)
		var run := Vector2i((point / FOAM_RUN).floor())
		ripples.append(RIPPLE if World.roll(run, 7243) < RIPPLE_SHARE else Color.TRANSPARENT)
	var shades := PackedColorArray()
	shades.resize(line.size())
	shades.fill(BROOK_SHADE)
	return [[shade, shades, BROOK_SHADE_WIDTH], [ripple, ripples, 1.0],
		[line, _lip_along(line, texture, region, corner), LIP]]
```
<!-- /código -->

<!-- código: scripts/hud.gd -->
**`scripts/hud.gd`** (cambios)

```gdscript
## Puts the village's panel just left of the clock, level with its top and
## at least as tall, so the two read as one strip; unfolded, it grows down.
func _beside_clock() -> void:
	var size := _upkeep.get_combined_minimum_size()
	size.y = maxf(size.y, _clock.size.y)
	_upkeep.size = size
	_upkeep.position = Vector2(_clock.position.x - size.x - APART, _clock.position.y)
```
<!-- /código -->
